import os
import ssl

import httpx
from dotenv import load_dotenv
from groq import Groq

load_dotenv()

DEFAULT_MODEL = "openai/gpt-oss-120b"


def groq_yanit(sistem: str, mesajlar: list, model: str | None = None) -> str:
    tls_context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    tls_context.load_default_certs()
    with Groq(
        api_key=os.getenv("GROQ_API_KEY"),
        http_client=httpx.Client(verify=tls_context),
    ) as client:
        response = client.chat.completions.create(
            model=model or os.getenv("GROQ_MODEL") or DEFAULT_MODEL,
            messages=[{"role": "system", "content": sistem}] + mesajlar,
            temperature=0.1,
            max_tokens=1024,
        )
    return response.choices[0].message.content
