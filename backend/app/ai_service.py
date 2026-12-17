from openai import AsyncOpenAI
from openai import APIError, APITimeoutError, RateLimitError
from fastapi import HTTPException
from .config import settings

async def generate_reply(history: list[dict[str, str]]) -> str:
    if not settings.ai_api_key or not settings.ai_model:
        raise HTTPException(status_code=503, detail="AI provider is not configured. Set AI_API_KEY and AI_MODEL.")
    client = AsyncOpenAI(
        api_key=settings.ai_api_key,
        base_url=settings.ai_base_url or None,
        timeout=45.0,
        max_retries=1,
    )
    try:
        result = await client.chat.completions.create(
            model=settings.ai_model,
            messages=[
                {"role": "system", "content": "You are Nexa AI, a helpful multilingual AI assistant. Be accurate, respect the user's language, and be transparent about uncertainty."},
                *history,
            ],
            max_tokens=1800,
        )
    except RateLimitError:
        raise HTTPException(status_code=429, detail="AI provider rate limit reached. Try again later.")
    except APITimeoutError:
        raise HTTPException(status_code=504, detail="AI provider timed out. Please retry.")
    except APIError:
        raise HTTPException(status_code=502, detail="AI provider returned an error.")
    answer = result.choices[0].message.content
    if not answer:
        raise HTTPException(status_code=502, detail="AI provider returned an empty response.")
    return answer
