import os
from pathlib import Path

from dotenv import load_dotenv

_AGENT_DIR = Path(__file__).resolve().parent


def get_groq_api_key() -> str:
    load_dotenv(_AGENT_DIR.parent / ".env")
    load_dotenv(_AGENT_DIR / ".env")
    key = os.getenv("GROQ_API_KEY", "").strip()
    if not key:
        raise ValueError("GROQ_API_KEY eksik. Projenin .env dosyasina ekleyin.")
    return key
