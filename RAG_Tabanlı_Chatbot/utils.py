import os

from dotenv import load_dotenv
from groq import Groq

load_dotenv()


def groq_client() -> Groq:
    return Groq(api_key=os.getenv("GROQ_API_KEY"))


def llm_yanit(
    sistem_prompt: str,
    kullanici_mesaji: str,
    model: str = "meta-llama/llama-4-scout-17b-16e-instruct",
) -> str:
    client = groq_client()
    response = client.chat.completions.create(
        model=model,
        messages=[
            {"role": "system", "content": sistem_prompt},
            {"role": "user", "content": kullanici_mesaji},
        ],
        temperature=0.1,
        max_tokens=1024,
    )
    return response.choices[0].message.content
