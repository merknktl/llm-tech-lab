# Groq LLM ornegi; chain-as-tool (gezi plani) ve agent ayni modeli kullanir.

import os

import httpx
from langchain_groq import ChatGroq

from groq_env import get_groq_api_key
from services.http_client import tls_context

DEFAULT_MODEL = "openai/gpt-oss-120b"


def get_llm(temperature: float = 0.2) -> ChatGroq:
    api_key = get_groq_api_key()
    context = tls_context()
    return ChatGroq(
        model=os.getenv("GROQ_MODEL") or DEFAULT_MODEL,
        temperature=temperature,
        groq_api_key=api_key,
        http_client=httpx.Client(verify=context),
        http_async_client=httpx.AsyncClient(verify=context),
    )
