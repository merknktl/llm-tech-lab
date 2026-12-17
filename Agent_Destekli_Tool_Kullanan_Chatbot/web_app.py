import sys
from pathlib import Path

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from flask import Flask, render_template, request

from Agent_Destekli_Tool_Kullanan_Chatbot.groq_env import get_groq_api_key
from Agent_Destekli_Tool_Kullanan_Chatbot.tatil_agent import run_agent


app = Flask(__name__)


@app.route("/", methods=["GET", "POST"])
def index():
    result = ""
    user_input = ""
    debug_info = None
    try:
        api_key_exists = bool(get_groq_api_key())
    except ValueError:
        api_key_exists = False
    suggestions = [
        "Istanbul icin 3 gunluk tatil plani yap. Hava durumunu ve ucretsiz etkinlikleri kontrol et.",
        "Antalya'da bu hafta sonu ucretli ve ucretsiz etkinlikleri bul.",
        "Kapadokya icin hava durumuna gore 2 gunluk gezi plani oner.",
    ]

    if request.method == "POST":
        user_input = request.form.get("user_input", "").strip()
        if not api_key_exists:
            result = "GROQ_API_KEY bulunamadi. Lutfen .env dosyaniza ekleyin."
        elif not user_input:
            result = "Lutfen bir tatil sorusu yazin."
        else:
            try:
                result, debug = run_agent(user_input)
                debug_info = {
                    "tools": debug.tool_cagrilari,
                    "tokens": debug.total_tokens,
                }
            except Exception:
                result = "Bir hata olustu. Lutfen tekrar deneyin."

    return render_template(
        "index.html",
        result=result,
        user_input=user_input,
        api_key_exists=api_key_exists,
        suggestions=suggestions,
        debug_info=debug_info,
    )


if __name__ == "__main__":
    app.run()
