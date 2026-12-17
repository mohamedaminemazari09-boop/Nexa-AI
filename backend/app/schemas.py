from datetime import datetime
from pydantic import BaseModel, EmailStr, Field, field_validator, model_validator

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
    image_data_url: str | None = Field(default=None, max_length=8_500_000)
    file_data_url: str | None = Field(default=None, max_length=7_000_000)
    file_name: str | None = Field(default=None, max_length=180)

    @field_validator("image_data_url")
    @classmethod
    def validate_image_data_url(cls, value):
        if value is not None and not value.startswith(("data:image/jpeg;base64,", "data:image/png;base64,", "data:image/webp;base64,")):
            raise ValueError("Only JPEG, PNG, and WebP images are supported.")
        return value

    @field_validator("file_data_url")
    @classmethod
    def validate_file_data_url(cls, value):
        if value is not None and not value.startswith("data:application/octet-stream;base64,"):
            raise ValueError("Invalid file data format.")
        return value

    @field_validator("file_name")
    @classmethod
    def validate_file_name(cls, value):
        if value is not None:
            # Keep Unicode names (including Arabic), but reject paths and control characters.
            if not value.strip() or len(value) > 180 or any(
                ord(char) < 32 or char in "/\\\\:" for char in value
            ):
                raise ValueError("Invalid file name.")
            if "." not in value or value.rsplit(".", 1)[-1].lower() not in {
                "txt", "md", "csv", "json", "xml", "pdf", "docx", "xlsx"
            }:
                raise ValueError("Unsupported file extension.")
        return value

    @model_validator(mode="after")
    def validate_file_pair(self):
        if (self.file_data_url is None) != (self.file_name is None):
            raise ValueError("File data and file name must be provided together.")
        return self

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
