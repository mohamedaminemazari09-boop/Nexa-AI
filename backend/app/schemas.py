from datetime import datetime
from pydantic import BaseModel, EmailStr, Field

class RegisterIn(BaseModel):
    email: EmailStr
    password: str = Field(min_length=10, max_length=128)

class LoginIn(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1, max_length=128)

class UserOut(BaseModel):
    id: int
    email: EmailStr
    role: str = "user"
    class Config: from_attributes = True

class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserOut

class ConversationOut(BaseModel):
    id: int
    title: str
    created_at: datetime
    updated_at: datetime
    class Config: from_attributes = True

class ConversationRenameIn(BaseModel):
    title: str = Field(min_length=1, max_length=160)

class MessageIn(BaseModel):
    content: str = Field(min_length=1, max_length=12000)

class MessageOut(BaseModel):
    id: int
    role: str
    content: str
    created_at: datetime
    class Config: from_attributes = True

class MemoryIn(BaseModel):
    content: str = Field(min_length=1, max_length=1000)

class MemoryOut(BaseModel):
    id: int
    content: str
    created_at: datetime
    updated_at: datetime
    class Config: from_attributes = True
