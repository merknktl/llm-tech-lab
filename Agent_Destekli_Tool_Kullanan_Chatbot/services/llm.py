# Groq LLM ornegi; chain-as-tool (gezi plani) ve agent ayni modeli kullanir.

from langchain_groq import ChatGroq

from groq_env import get_groq_api_key

DEFAULT_MODEL = "meta-llama/llama-4-scout-17b-16e-instruct"


def get_llm(temperature: float = 0.2) -> ChatGroq:
    return ChatGroq(
        model=DEFAULT_MODEL,
        temperature=temperature,
        groq_api_key=get_groq_api_key(),
    )
