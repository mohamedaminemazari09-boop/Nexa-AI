from fastapi import FastAPI, Depends, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from sqlalchemy import select, desc, text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
import jwt
from .config import settings
from .db import Base, engine, get_db
from .models import User, Conversation, Message, UserMemory, utcnow
from .family_models import FamilyMember
from .schemas import RegisterIn, LoginIn, TokenOut, UserOut, ConversationOut, ConversationRenameIn, MessageIn, MessageOut, MemoryIn, MemoryOut
from .family_schemas import FamilyMemberIn, FamilyMemberOut
from .security import hash_password, verify_password, create_access_token, decode_access_token
from .ai_service import generate_reply
from .file_service import extract_file_text

app = FastAPI(title="Nexa AI API", version="0.7.4")
app.add_middleware(CORSMiddleware, allow_origins=settings.origins, allow_credentials=False, allow_methods=["GET", "POST", "PATCH", "DELETE"], allow_headers=["Authorization", "Content-Type"])
bearer = HTTPBearer(auto_error=False)

@app.on_event("startup")
async def startup():
    # Production schema changes are applied by Alembic during deployment.
    if settings.app_env.lower() != "production":
        async with engine.begin() as conn:
            await conn.run_sync(Base.metadata.create_all)

@app.get("/api/health")
async def health(db: AsyncSession = Depends(get_db)):
    try:
        await db.execute(text("SELECT 1"))
    except Exception:
        raise HTTPException(status_code=503, detail="Database unavailable")
    return {"application": "Nexa AI", "status": "healthy", "database": "connected", "version": app.version}

async def current_user(credentials: HTTPAuthorizationCredentials | None = Depends(bearer), db: AsyncSession = Depends(get_db)) -> User:
    if not credentials:
        raise HTTPException(status_code=401, detail="Authentication required")
    try:
        user_id = decode_access_token(credentials.credentials)
    except (jwt.PyJWTError, ValueError, KeyError):
        raise HTTPException(status_code=401, detail="Invalid or expired token")
    user = await db.get(User, user_id)
    if not user or not user.is_active:
        raise HTTPException(status_code=401, detail="Account unavailable")
    return user

@app.get("/api/family-members", response_model=list[FamilyMemberOut])
async def list_family_members(user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    result = await db.scalars(
        select(FamilyMember).where(FamilyMember.owner_user_id == user.id).order_by(FamilyMember.id)
    )
    return list(result.all())

@app.post("/api/family-members", response_model=FamilyMemberOut, status_code=201)
async def create_family_member(data: FamilyMemberIn, user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    item = FamilyMember(
        owner_user_id=user.id,
        name=data.name.strip(),
        relationship_to_owner=data.relationship_to_owner.strip(),
        age_years=data.age_years,
        notes=data.notes.strip() if data.notes else None,
    )
    db.add(item)
    await db.commit()
    await db.refresh(item)
    return item

@app.delete("/api/family-members/{member_id}", status_code=204)
async def delete_family_member(member_id: int, user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    item = await db.scalar(
        select(FamilyMember).where(FamilyMember.id == member_id, FamilyMember.owner_user_id == user.id)
    )
    if not item:
        raise HTTPException(status_code=404, detail="Family member not found")
    await db.delete(item)
    await db.commit()


@app.post("/api/auth/register", response_model=TokenOut, status_code=201)
async def register(data: RegisterIn, db: AsyncSession = Depends(get_db)):
    email = data.email.lower()
    exists = await db.scalar(select(User).where(User.email == email))
    if exists:
        raise HTTPException(status_code=409, detail="Email already registered")
    user = User(email=email, password_hash=hash_password(data.password))
    db.add(user)
    try:
        await db.commit()
    except IntegrityError:
        await db.rollback()
        raise HTTPException(status_code=409, detail="Email already registered")
    await db.refresh(user)
    return TokenOut(access_token=create_access_token(user.id), user=user)

@app.post("/api/auth/login", response_model=TokenOut)
async def login(data: LoginIn, db: AsyncSession = Depends(get_db)):
    user = await db.scalar(select(User).where(User.email == data.email.lower()))
    if not user or not verify_password(data.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Incorrect email or password")
    if not user.is_active:
        raise HTTPException(status_code=403, detail="Account disabled")
    return TokenOut(access_token=create_access_token(user.id), user=user)

@app.get("/api/auth/me", response_model=UserOut)
async def me(user: User = Depends(current_user)):
    return user

@app.post("/api/conversations", response_model=ConversationOut, status_code=201)
async def create_conversation(user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    item = Conversation(user_id=user.id)
    db.add(item)
    await db.commit()
    await db.refresh(item)
    return item

@app.get("/api/conversations", response_model=list[ConversationOut])
async def list_conversations(user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    result = await db.scalars(select(Conversation).where(Conversation.user_id == user.id).order_by(Conversation.updated_at.desc()))
    return list(result.all())

async def owned_conversation(conversation_id: int, user: User, db: AsyncSession) -> Conversation:
    item = await db.scalar(select(Conversation).where(Conversation.id == conversation_id, Conversation.user_id == user.id))
    if not item:
        raise HTTPException(status_code=404, detail="Conversation not found")
    return item

@app.get("/api/conversations/{conversation_id}/messages", response_model=list[MessageOut])
async def get_messages(conversation_id: int, user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    await owned_conversation(conversation_id, user, db)
    result = await db.scalars(select(Message).where(Message.conversation_id == conversation_id).order_by(Message.created_at))
    return list(result.all())

@app.post("/api/conversations/{conversation_id}/messages", response_model=list[MessageOut])
async def send_message(conversation_id: int, data: MessageIn, user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    conversation = await owned_conversation(conversation_id, user, db)
    extracted_file = extract_file_text(data.file_data_url, data.file_name)
    user_text = data.content.strip() + (" [صورة مرفقة]" if data.image_data_url else "") + (f"\n\nمحتوى الملف ({data.file_name}):\n{extracted_file}" if extracted_file else "")
    user_message = Message(conversation_id=conversation_id, role="user", content=user_text)
    db.add(user_message)
    await db.flush()
    result = await db.scalars(select(Message).where(Message.conversation_id == conversation_id).order_by(desc(Message.created_at)).limit(30))
    recent = list(result.all())
    history = [{"role": m.role, "content": m.content} for m in reversed(recent)]
    family_result = await db.scalars(
        select(FamilyMember).where(FamilyMember.owner_user_id == user.id).order_by(FamilyMember.id)
    )
    family_records = list(family_result.all())
    family_context = "\n".join(
        f"- Name: {member.name}; relationship to account holder: {member.relationship_to_owner}"
        + (f"; age: {member.age_years}" if member.age_years is not None else "")
        + (f"; details: {member.notes}" if member.notes else "")
        for member in family_records
    )
    memory_result = await db.scalars(
        select(UserMemory).where(UserMemory.user_id == user.id).order_by(UserMemory.updated_at.desc()).limit(50)
    )
    memory_records = list(memory_result.all())
    memory_context = "\n".join(f"- {item.content}" for item in memory_records)
    try:
        answer = await generate_reply(
            history,
            user_role=user.role,
            image_data_url=data.image_data_url,
            family_context=family_context,
            memory_context=memory_context,
        )
    except HTTPException:
        await db.rollback()
        raise
    except Exception:
        await db.rollback()
        raise HTTPException(status_code=502, detail="AI provider request failed")
    assistant_message = Message(conversation_id=conversation_id, role="assistant", content=answer)
    conversation.updated_at = utcnow()
    if conversation.title == "New conversation":
        conversation.title = data.content.strip()[:80]
    db.add(assistant_message)
    await db.commit()
    await db.refresh(user_message)
    await db.refresh(assistant_message)
    return [user_message, assistant_message]

@app.patch("/api/conversations/{conversation_id}", response_model=ConversationOut)
async def rename_conversation(conversation_id: int, data: ConversationRenameIn, user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    item = await owned_conversation(conversation_id, user, db)
    item.title = data.title.strip()
    await db.commit()
    await db.refresh(item)
    return item

@app.get("/api/memories", response_model=list[MemoryOut])
async def list_memories(user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    result = await db.scalars(select(UserMemory).where(UserMemory.user_id == user.id).order_by(UserMemory.updated_at.desc()))
    return list(result.all())

@app.post("/api/memories", response_model=MemoryOut, status_code=201)
async def create_memory(data: MemoryIn, user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    item = UserMemory(user_id=user.id, content=data.content.strip())
    db.add(item)
    await db.commit()
    await db.refresh(item)
    return item

@app.delete("/api/memories/{memory_id}", status_code=204)
async def delete_memory(memory_id: int, user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    item = await db.scalar(select(UserMemory).where(UserMemory.id == memory_id, UserMemory.user_id == user.id))
    if not item:
        raise HTTPException(status_code=404, detail="Memory not found")
    await db.delete(item)
    await db.commit()

@app.delete("/api/conversations/{conversation_id}", status_code=204)
async def delete_conversation(conversation_id: int, user: User = Depends(current_user), db: AsyncSession = Depends(get_db)):
    item = await owned_conversation(conversation_id, user, db)
    await db.delete(item)
    await db.commit()
