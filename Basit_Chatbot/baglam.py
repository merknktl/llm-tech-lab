# Seviye 1 baglam: travel_veri uzerinde anahtar kelime aramasi (vektor/RAG yok).
# RAG_Tabanli_Chatbot ile ayni dataset; fark: Chroma yerine dogrudan otel_ara eslesmesi.

from __future__ import annotations

import re

from travel_veri import kayit_sayisi, otel_ara, otel_detay

_STOPWORDS = {
    "ve", "ile", "icin", "bir", "bu", "da", "de", "mi", "mu", "ne", "nasil",
    "nedir", "hangi", "olan", "var", "yok", "the", "about", "what", "how",
    "otel", "konaklama", "tatil", "gezi", "bilgi", "ver", "anlat", "lutfen","öner",
}

def _tokenler(metin: str) -> list[str]:
    parcalar = re.findall(r"[a-z0-9\u00c0-\u024f]+", metin.lower())
    return [p for p in parcalar if len(p) > 2 and p not in _STOPWORDS]


def _benzersiz_kayitlar(kayitlar: list[dict]) -> list[dict]:
    seen: set[int] = set()
    sonuc: list[dict] = []
    for kayit in kayitlar:
        idx = kayit["idx"]
        if idx in seen:
            continue
        seen.add(idx)
        sonuc.append(kayit)
    return sonuc


def kayitlari_bul(soru: str, limit: int = 3) -> list[dict]:
    """Soruya gore veri setinden en ilgili otel kayitlarini bulur."""
    limit = max(1, min(5, limit))
    adaylar: list[dict] = []

    tam = soru.strip()
    if tam:
        adaylar.extend(otel_ara(anahtar_kelime=tam, limit=limit))

    for token in _tokenler(soru):
        adaylar.extend(otel_ara(anahtar_kelime=token, limit=2))

    adaylar = _benzersiz_kayitlar(adaylar)
    if adaylar:
        return adaylar[:limit]

    # Hic eslesme yoksa ornek kayitlar (genel sorular)
    return otel_ara(limit=min(limit, 2))


def baglam_metni_olustur(soru: str, limit: int = 2) -> tuple[str, list[str]]:
    """
    LLM'e verilecek baglam metnini uretir.
    Donus: (baglam_metni, kullanilan_otel_basliklari)
    """
    kayitlar = kayitlari_bul(soru, limit=limit)
    if not kayitlar:
        return "", []

    parcalar: list[str] = []
    basliklar: list[str] = []
    for kayit in kayitlar:
        baslik = kayit.get("title") or "Isimsiz"
        basliklar.append(baslik)
        detay = otel_detay(baslik)
        parcalar.append(detay)

    baslik = (
        f"=== Veri seti baglami ({len(parcalar)} kayit, "
        f"toplam {kayit_sayisi()} otel) ==="
    )
    return baslik + "\n\n" + "\n\n---\n\n".join(parcalar), basliklar
