"""Flutter uygulamasinin Python API giris noktasi."""

from __future__ import annotations

import os
import ssl
import sys
from importlib import import_module
from pathlib import Path
from threading import RLock

import httpx
from dotenv import dotenv_values, load_dotenv
from flask import Flask, jsonify, request

ROOT = Path(__file__).resolve().parent.parent
ENV_FILE = ROOT / ".env"
BOTS = {
    "simple": ("Basit_Chatbot", "gezi_sohbet"),
    "rag": ("RAG_Tabanlı_Chatbot", "rag"),
    "agent": ("Agent_Destekli_Tool_Kullanan_Chatbot", "tatil_agent"),
}
BOT_MODULES = {
    "gezi_sohbet", "baglam", "travel_veri", "utils",
    "rag", "config", "text_splitter", "belge_yukle",
    "tatil_agent", "groq_env", "tools", "services",
}
BOT_LOCK = RLock()
GEMINI_MODEL = "gemini-3.5-flash-lite"
load_dotenv(ENV_FILE)

app = Flask(__name__)


def run_chat(kind: str, message: str, data: dict) -> dict:
    folder, module_name = BOTS[kind]
    # Botlar bagimsiz da calistigi icin bazi modullerin adlari ortaktir.
    with BOT_LOCK:
        original_path = sys.path[:]
        for name in tuple(sys.modules):
            if name.partition(".")[0] in BOT_MODULES:
                sys.modules.pop(name, None)
        sys.path.insert(0, str(ROOT / folder))
        try:
            bot = import_module(module_name)
            if kind == "simple":
                reply, records = bot.tek_cevap(message, data.get("history", []))
                return {"reply": reply, "records": records}
            if kind == "rag":
                result = bot.rag_yanit(message, gelismis=bool(data.get("gelismis", False)))
                return {
                    "reply": result["yanit"],
                    "sources": result["kaynaklar"],
                    "confidence": result["guven"],
                    "not_found": result["bulunamadi"],
                }
            reply, debug = bot.run_agent(message)
            return {"reply": reply, "tools": debug.tool_cagrilari, "tokens": debug.total_tokens}
        finally:
            sys.path[:] = original_path


def gemini_key() -> str:
    return (dotenv_values(ENV_FILE).get("GEMINI_API_KEY", os.getenv("GEMINI_API_KEY")) or "").strip()


def gemini_recommend_impl(prompt: str, key: str) -> str:
    model = os.getenv("GEMINI_MODEL") or GEMINI_MODEL
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    context.load_default_certs()
    response = httpx.post(
        f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
        headers={"x-goog-api-key": key},
        json={
            "contents": [{"parts": [{"text": prompt}]}],
            "generationConfig": {"temperature": 0.85, "maxOutputTokens": 2048},
        },
        verify=context,
        timeout=55,
    )
    response.raise_for_status()
    data = response.json()
    candidates = data.get("candidates") or []
    if not candidates:
        reason = (data.get("promptFeedback") or {}).get("blockReason")
        raise ValueError(f"Gemini istegi engellendi: {reason}" if reason else "Gemini bos yanit dondurdu.")
    parts = (candidates[0].get("content") or {}).get("parts") or []
    text = "".join((part.get("text") or "") for part in parts if not part.get("thought")).strip()
    if not text:
        raise ValueError("Gemini bos metin dondurdu.")
    return text


@app.after_request
def cors(response):
    response.headers["Access-Control-Allow-Origin"] = "*"
    response.headers["Access-Control-Allow-Methods"] = "POST, OPTIONS"
    response.headers["Access-Control-Allow-Headers"] = "Content-Type"
    return response


@app.route("/api/v1/<any(simple,rag,agent):kind>", methods=["POST", "OPTIONS"])
def api_chat(kind: str):
    if request.method == "OPTIONS":
        return "", 204
    data = request.get_json(silent=True)
    message = data.get("message") if isinstance(data, dict) else None
    if not isinstance(message, str) or not message.strip():
        return jsonify(ok=False, error="Mesaj bos olamaz."), 400
    if kind == "simple" and not isinstance(data.get("history", []), list):
        return jsonify(ok=False, error="history bir liste olmali"), 400
    try:
        return jsonify(ok=True, **run_chat(kind, message.strip(), data))
    except Exception as exc:
        app.logger.exception("Chat istegi basarisiz: %s", kind)
        return jsonify(ok=False, error=str(exc)), 500


@app.route("/api/v1/gemini/recommend", methods=["POST", "OPTIONS"])
def api_gemini_recommend():
    if request.method == "OPTIONS":
        return "", 204
    data = request.get_json(silent=True)
    prompt = data.get("prompt") if isinstance(data, dict) else None
    if not isinstance(prompt, str) or not prompt.strip():
        return jsonify(ok=False, error="Oneri istegi bos olamaz."), 400

    key = gemini_key()
    if not key or key.startswith("gsk_"):
        return jsonify(
            ok=False,
            error="Google AI Studio anahtarini .env dosyasinda GEMINI_API_KEY olarak ayarlayin.",
        ), 503

    try:
        return jsonify(ok=True, text=gemini_recommend_impl(prompt.strip(), key))
    except httpx.HTTPStatusError as exc:
        status = exc.response.status_code
        errors = {
            400: "Gemini istegi gecersiz. Google AI Studio'daki anahtari ve modeli kontrol edin.",
            401: "Gemini API anahtari gecersiz.",
            403: "Gemini API anahtarinin bu istek icin izni yok.",
            404: "Gemini modeli bu proje icin bulunamadi.",
            429: "Gemini kullanim kotasi doldu. Biraz sonra tekrar deneyin.",
        }
        return jsonify(ok=False, error=errors.get(status, f"Gemini sunucu hatasi (HTTP {status}).")), 502
    except httpx.RequestError:
        return jsonify(ok=False, error="Gemini sunucusuna baglanilamadi."), 502
    except ValueError as exc:
        return jsonify(ok=False, error=str(exc)), 502


@app.get("/health")
def health():
    key = gemini_key()
    return jsonify(ok=True, root=str(ROOT), gemini_key_set=bool(key and not key.startswith("gsk_")))


if __name__ == "__main__":
    print("Gezi Cuzdani API - http://127.0.0.1:8787")
    app.run(host="0.0.0.0", port=8787, debug=False)
