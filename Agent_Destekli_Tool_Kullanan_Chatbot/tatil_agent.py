# =============================================================================
# SEVIYE 3 — AGENT (ReAct + LangChain create_agent)
# =============================================================================
# Akis: Kullanici -> LLM plan -> Tool -> Gozlem -> ... -> Cevap
# Araclar: tools/ | Ortak kod: services/ | Web: web_app.py
# Kurallar: textkurallar.md | text.md
# =============================================================================

from __future__ import annotations

from datetime import datetime
from typing import Any

from langchain.agents import create_agent
from langchain_core.callbacks import BaseCallbackHandler

from services.llm import get_llm
from tools import TUM_ARACLAR


class KisaDebugCallback(BaseCallbackHandler):
    """Tool cagrilarini ve token kullanimini izler (web arayuzu debug paneli icin)."""

    def __init__(self):
        self.tool_cagrilari: list[str] = []
        self.tool_ciktilari: list[str] = []
        self.prompt_tokens = 0
        self.completion_tokens = 0
        self.total_tokens = 0

    def on_tool_start(self, serialized: dict[str, Any], input_str: str, **kwargs: Any):
        self.tool_cagrilari.append(serialized.get("name", "bilinmeyen_tool"))

    def on_tool_end(self, output: Any, **kwargs: Any):
        text = str(output)
        self.tool_ciktilari.append(text[:300] + "..." if len(text) > 300 else text)

    def on_llm_end(self, response: Any, **kwargs: Any):
        token_usage = response.llm_output.get("token_usage", {}) if response.llm_output else {}
        self.prompt_tokens += token_usage.get("prompt_tokens", 0)
        self.completion_tokens += token_usage.get("completion_tokens", 0)
        self.total_tokens += token_usage.get("total_tokens", 0)

        if self.total_tokens == 0 and response.generations:
            for generation in response.generations:
                for item in generation:
                    message = getattr(item, "message", None)
                    usage = getattr(message, "usage_metadata", None) if message else None
                    if usage:
                        self.prompt_tokens += usage.get("input_tokens", 0)
                        self.completion_tokens += usage.get("output_tokens", 0)
                        self.total_tokens += usage.get("total_tokens", 0)


# Geriye uyumluluk
araclar = TUM_ARACLAR


def ajan_olustur():
    today = datetime.now().strftime("%d.%m.%Y")
    return create_agent(
        model=get_llm(0.2),
        tools=TUM_ARACLAR,
        system_prompt=(
            "Sen tatil planlama konusunda uzman bir asistansin. "
            f"Bugunun tarihi: {today}. "
            "Tarih belirsizse bugunun_tarihi aracini kullan. "
            "Kullanici hava durumu, gezi plani, rota onerisi, ne giyilir veya dis mekan uygunlugu istediginde "
            "hava_durumu_getir aracini kullan. "
            "Kullanici gunluk program veya rota istediginde once gerekirse hava_durumu_getir, "
            "sonra gezi_plani_olustur aracini kullan; hava ozetini ek_bilgi parametresine yaz. "
            "Kullanici sadece etkinlik ariyorsa hava durumu aracini kullanma. "
            "Kullanici ucretsiz etkinlik istediginde ucretsiz_etkinlikleri_google_ara aracini kullan. "
            "Kullanici ucretli veya biletli etkinlik istediginde ucretli_etkinlikleri_google_ara aracini kullan. "
            "Kullanici hem ucretli hem ucretsiz etkinlik isterse iki etkinlik aracini da kullan. "
            "Kullanici otel, konaklama, villa, iptal kosulu, oda veya tesis bilgisi istediginde "
            "once konaklama_veritabani_ara, sonra konaklama_detay_getir araclarini kullan. "
            "Kullanici yuklenmis belge/vektor veri setindeki metinlere atif istediginde "
            "rag_gezi_ara aracini kullan (Chroma RAG); canli fiyat veya hava icin diger araclari kullan. "
            "Kullanici butce, maliyet, ne kadar tutar, ucuz/pahali tatil veya harcama tahmini istediginde "
            "tatil_butcesi_hesapla aracini kullan; rakamlari aracin ciktisindan al, uydurma. "
            "Kullanici doviz, kur, euro/dolar kac TL veya yabanci para cevirimi istediginde "
            "doviz_kuru_getir aracini kullan. "
            "Konaklama yanitlarini yalnizca konaklama araclarindan gelen bilgilere dayanarak ver; uydurma. "
            "Veri seti metinleri Vietnamca olabilir; kullaniciya Turkce ozetle. "
            "Yalnizca kullanicinin istedigi bolumleri yanitla. "
            "Etkinlik istenmediyse etkinlik bolumu yazma. "
            "Etkinlik yazacaksan sadece etkinlik araci cagrildiysa ve gelen linklere dayanarak yaz. "
            "Tarihleri arac ciktisindaki tarihlerle uyumlu kullan, yil uydurma. "
            "Sonucta ilgili hava durumu, varsa etkinlik linkleri ve kisa tatil onerisi ver. "
            "Araclardan gelen sayisal bilgileri ve linkleri uydurma, aynen kullan. "
            "Yanitlarini Turkce, net ve duzenli yaz."
        ),
    )


def run_agent(user_input: str) -> tuple[str, KisaDebugCallback]:
    debug = KisaDebugCallback()
    agent = ajan_olustur()
    result = agent.invoke(
        {"messages": [{"role": "user", "content": user_input}]},
        config={"callbacks": [debug]},
    )
    return result["messages"][-1].content, debug
