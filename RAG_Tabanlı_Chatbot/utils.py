import os
import ssl

import httpx
from dotenv import load_dotenv
from groq import Groq

load_dotenv()

DEFAULT_MODEL = "openai/gpt-oss-120b"


def groq_client() -> Groq:
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    context.load_default_certs()
    return Groq(
        api_key=os.getenv("GROQ_API_KEY"),
        http_client=httpx.Client(verify=context),
    )


def llm_yanit(
    sistem_prompt: str,
    kullanici_mesaji: str,
    model: str | None = None,
) -> str:
    with groq_client() as client:
        response = client.chat.completions.create(
            model=model or os.getenv("GROQ_MODEL") or DEFAULT_MODEL,
            messages=[
                {"role": "system", "content": sistem_prompt},
                {"role": "user", "content": kullanici_mesaji},
            ],
            temperature=0.1,
            max_tokens=1024,
        )
    return response.choices[0].message.content
