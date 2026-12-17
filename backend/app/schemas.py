from datetime import datetime
from pydantic import BaseModel, EmailStr, Field, field_validator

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
    image_data_url: str | None = Field(default=None, max_length=8_500_000)\n    file_data_url: str | None = Field(default=None, max_length=7_000_000)\n    file_name: str | None = Field(default=None, max_length=180)

    @field_validator("image_data_url")
    @classmethod
    def validate_image_data_url(cls, value):
        if value is not None and not value.startswith(("data:image/jpeg;base64,", "data:image/png;base64,", "data:image/webp;base64,")):
            raise ValueError("Only JPEG, PNG, and WebP images are supported.")
        return value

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
