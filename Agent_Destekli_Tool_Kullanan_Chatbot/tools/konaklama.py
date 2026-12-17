# Konaklama araclari: HF travel veri seti (agent icinde hizli arama).
# Vektor/RAG belge aramasi icin: tools/rag_gezi.py (Seviye 2 Chroma).

from langchain.tools import tool

from ..services.utils import limit_int
from travel_veri import otel_ara, otel_detay


@tool
def konaklama_veritabani_ara(
    anahtar_kelime: str = "",
    sehir: str = "",
    sonuc_sayisi: str = "5",
) -> str:
    """
    Hugging Face travel-multi-turn-chat veri setinde otel/konaklama arar.
    Parametre: anahtar_kelime - otel adi veya konu (ornek: 'Holiday Inn', 'villa')
    Parametre: sehir - sehir veya bolge (ornek: 'Bangkok')
    Parametre: sonuc_sayisi - 1 ile 10 arasi sonuc sayisi
    """
    limit = limit_int(sonuc_sayisi, default=5, minimum=1, maximum=10)
    try:
        matches = otel_ara(anahtar_kelime, sehir, limit=limit)
    except Exception as exc:
        return f"Konaklama veri seti yuklenemedi: {exc}"

    if not matches:
        return (
            "Veri setinde eslesen otel bulunamadi. "
            f"anahtar_kelime='{anahtar_kelime}', sehir='{sehir}'"
        )

    lines = [
        "Kaynak: travel-multi-turn-chat-gemini",
        f"Bulunan kayit: {len(matches)}",
        "Sonuclar:",
    ]
    for index, item in enumerate(matches, start=1):
        lines.append(f"{index}. {item['title']}")
        lines.append(f"   Kategori: {item['category']}")
        lines.append(f"   Sehir/bolge: {item['city']}")
        if item.get("url"):
            lines.append(f"   URL: {item['url']}")
    lines.append("Detay icin konaklama_detay_getir aracini otel adiyla cagir.")
    return "\n".join(lines)


@tool
def konaklama_detay_getir(otel_adi: str) -> str:
    """
    Veri setinden belirli bir otelin detayini ve ornek konusma turlarini getirir.
    Parametre: otel_adi - tam veya kismi otel adi
    """
    try:
        return otel_detay(otel_adi)
    except Exception as exc:
        return f"Konaklama detayi alinamadi: {exc}"
