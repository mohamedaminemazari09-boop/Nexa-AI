from pydantic_settings import BaseSettings, SettingsConfigDict
from pydantic import model_validator

class Settings(BaseSettings):
    app_env: str = "development"
    database_url: str = "sqlite+aiosqlite:///./nexa_ai.db"
    jwt_secret: str = "development-only-change-me"
    jwt_expire_minutes: int = 30
    ai_api_key: str = ""
    ai_model: str = ""
    ai_base_url: str = ""
    # Set this only to the verified account email of the app's founder.
    founder_email: str = ""
    cors_origins: str = "http://localhost:3000"
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    @model_validator(mode="after")
    def validate_security(self):
        if self.app_env.lower() == "production":
            if len(self.jwt_secret) < 32 or self.jwt_secret == "development-only-change-me":
                raise ValueError("JWT_SECRET must be a unique secret of at least 32 characters in production")
            if self.database_url.startswith("sqlite"):
                raise ValueError("Production must use PostgreSQL, not SQLite")
            if "*" in self.cors_origins.split(","):
                raise ValueError("Wildcard CORS is not allowed in production; set explicit origins")
        return self

    @property
    def origins(self) -> list[str]:
        return [x.strip() for x in self.cors_origins.split(",") if x.strip()]

settings = Settings()
