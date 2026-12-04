# =============================================================================
# SEVIYE 3 — OPSIYONEL RAG TOOL
# =============================================================================
# Seviye 2 (RAG_Tabanli_Chatbot) vektor aramasini agent araci olarak cagirir.
# Chroma indeksi yoksa kullaniciya belge_yukle.py calistirmasini soyler.
# =============================================================================

from __future__ import annotations

import sys
from pathlib import Path

from langchain.tools import tool

# Proje kokunden RAG modulune erisim
_PROJE_KOK = Path(__file__).resolve().parent.parent.parent
_RAG_KLASOR = _PROJE_KOK / "RAG_Tabanlı_Chatbot"


def _purge_rag_import_cakismalari() -> None:
    """Basit_Chatbot 'utils'/'travel_veri' yukluyse RAG modulunu kirar; arac cagrisindan once temizle."""
    cakisan = {"rag", "utils", "travel_veri", "config", "text_splitter", "belge_yukle"}
    for key in list(sys.modules):
        base = key.split(".", 1)[0]
        if base in cakisan:
            del sys.modules[key]


def _rag_yanit_al(soru: str, gelismis: bool = True) -> dict:
    if not _RAG_KLASOR.is_dir():
        raise FileNotFoundError(f"RAG klasoru bulunamadi: {_RAG_KLASOR}")

    rag_path = str(_RAG_KLASOR)
    if rag_path not in sys.path:
        sys.path.insert(0, rag_path)

    _purge_rag_import_cakismalari()
    from rag import rag_yanit  # noqa: WPS433 — bilincli gec import

    return rag_yanit(soru, gelismis=gelismis)


@tool
def rag_gezi_ara(soru: str) -> str:
    """
    ChromaDB'deki gezi/konaklama belgelerinde anlamsal arama yapar (RAG).
    Kendi veri setimizdeki otel veya gezi metinleri icin kullan.
    Canli hava, kur veya web aramasi icin DEGIL; onlar icin diger araclari kullan.
    Parametre: soru - veri setine yonelik soru (ornek: 'Holiday Inn iptal kosulu')
    """
    try:
        sonuc = _rag_yanit_al(soru)
    except FileNotFoundError as exc:
        return str(exc)
    except SystemExit as exc:
        return (
            f"RAG veritabani hazir degil: {exc}. "
            f"Once su klasorde calistirin: cd RAG_Tabanlı_Chatbot && python belge_yukle.py"
        )
    except Exception as exc:
        return f"RAG arama hatasi: {exc}"

    if sonuc.get("bulunamadi"):
        return sonuc.get("yanit", "Iliskili belge bulunamadi.")

    lines = [
        "Kaynak: RAG_Tabanli_Chatbot (ChromaDB)",
        f"Guven: {sonuc.get('guven', 'bilinmiyor')}",
        "",
        sonuc.get("yanit", ""),
    ]
    kaynaklar = sonuc.get("kaynaklar") or []
    if kaynaklar:
        lines.append("\nKullanilan kaynak parcalari:")
        for index, kaynak in enumerate(kaynaklar[:5], start=1):
            baslik = kaynak.get("baslik") or kaynak.get("dosya", "belge")
            sehir = kaynak.get("sehir") or ""
            ek = f" ({sehir})" if sehir else ""
            lines.append(f"  {index}. {baslik}{ek}")
    return "\n".join(lines)
