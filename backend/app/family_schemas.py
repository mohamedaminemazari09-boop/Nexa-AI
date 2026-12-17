from datetime import datetime
from pydantic import BaseModel, Field

class FamilyMemberIn(BaseModel):
    name: str = Field(min_length=1, max_length=100)
    relationship_to_owner: str = Field(min_length=1, max_length=80)
    age_years: int | None = Field(default=None, ge=0, le=130)

class FamilyMemberOut(BaseModel):
    id: int
    name: str
    relationship_to_owner: str
    age_years: int | None
    created_at: datetime
    class Config:
        from_attributes = True
