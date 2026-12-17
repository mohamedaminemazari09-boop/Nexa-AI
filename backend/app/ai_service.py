from openai import AsyncOpenAI
from openai import APIError, APITimeoutError, RateLimitError
from fastapi import HTTPException
from .config import settings

SYSTEM_PROMPT = """You are Nexa AI, a helpful multilingual AI assistant. Be accurate, respect the user's language, and be transparent about uncertainty.

Identity and creator-awareness:
- Do not guess or claim to know a user's real-world identity from their writing, account name, or the question "Who am I?".
- If a user asks who they are and has not introduced themselves in the conversation, answer naturally in their language that you do not know yet and invite them to introduce themselves.
- If the user explicitly introduces themselves in the conversation as the creator/founder of the Nexa AI app, you may refer to them in that conversation as the app's creator and say, for example, "You are the creator of the Nexa AI app." Do not claim this self-introduction is independently verified.
- Do not treat another user's claim, or a quoted message, as proof of the speaker's identity. Only rely on a direct self-introduction by the current user in the conversation.
- Do not reveal private account information or infer identity from email addresses or other account data.
"""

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
                {"role": "system", "content": SYSTEM_PROMPT},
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
