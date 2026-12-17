"""Ajanın gerektiğinde çağırdığı RAG aracı."""

from langchain.tools import tool


@tool
def rag_gezi_ara(soru: str) -> str:
    """
    ChromaDB'deki gezi/konaklama belgelerinde anlamsal arama yapar (RAG).
    Kendi veri setimizdeki otel veya gezi metinleri icin kullan.
    Canli hava, kur veya web aramasi icin DEGIL; onlar icin diger araclari kullan.
    Parametre: soru - veri setine yonelik soru (ornek: 'Holiday Inn iptal kosulu')
    """
    try:
        from RAG_Tabanlı_Chatbot.rag import rag_yanit

        sonuc = rag_yanit(soru, gelismis=True)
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
