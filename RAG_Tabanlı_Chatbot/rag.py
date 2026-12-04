"""
SEVIYE 2 — RAG Tabanli Chatbot (Gezi Cuzdani)
=============================================================================
Akis: Kullanici -> Vektor/BM25 arama -> Baglam -> LLM -> Cevap
Tool, canli API ve agent YOK. Kurallar: ../textkurallar.md | ../text.md
=============================================================================

Birlesik RAG: vektor arama, hibrit (vektor+BM25), sorgu genisletme, dogrulama.
Veri: travel_veri.py -> belge_yukle.py -> chroma_db

Kullanim:
  1. .env icinde GROQ_API_KEY tanimla
  2. python belge_yukle.py
  3. python rag.py
"""

from __future__ import annotations

import chromadb
import numpy as np
from chromadb.utils import embedding_functions
from rank_bm25 import BM25Okapi

from config import (
    CHROMA_PATH,
    DEFAULT_ESIK,
    DEFAULT_TOP_K,
    EMBEDDING_MODEL,
    HYBRID_ALPHA,
    KOLEKSIYON_ADI,
)
from utils import llm_yanit

_bm25_cache: tuple[BM25Okapi, list[str], list[dict], list[str]] | None = None


def _koleksiyon_al():
    client = chromadb.PersistentClient(path=CHROMA_PATH)
    embedding_fn = embedding_functions.SentenceTransformerEmbeddingFunction(
        model_name=EMBEDDING_MODEL
    )
    try:
        return client.get_collection(
            name=KOLEKSIYON_ADI,
            embedding_function=embedding_fn,
        )
    except Exception:
        raise SystemExit(
            "ChromaDB koleksiyonu yok. Once calistirin: python belge_yukle.py"
        )


koleksiyon = _koleksiyon_al()


def _bm25_hazirla() -> tuple[BM25Okapi, list[str], list[dict], list[str]]:
    global _bm25_cache
    if _bm25_cache is not None:
        return _bm25_cache

    # Chroma: include icinde "ids" yeni surumlerde gecersiz; ids yine doner.
    data = koleksiyon.get(include=["documents", "metadatas"])
    if not data["documents"]:
        raise SystemExit("Koleksiyon bos. Once: python belge_yukle.py")

    docs = data["documents"]
    metas = data["metadatas"]
    ids = data["ids"]
    tokenized = [d.lower().split() for d in docs]
    _bm25_cache = (BM25Okapi(tokenized), docs, metas, ids)
    return _bm25_cache


def _min_max_norm(skorlar: np.ndarray) -> np.ndarray:
    if skorlar.max() > skorlar.min():
        return (skorlar - skorlar.min()) / (skorlar.max() - skorlar.min())
    return skorlar


def hibrit_arama(
    sorgu: str,
    top_k: int = DEFAULT_TOP_K,
    alpha: float = HYBRID_ALPHA,
) -> list[tuple[str, dict, float]]:
    """Vektor + BM25 skorlarini birlestirir."""
    bm25, docs, metas, ids = _bm25_hazirla()
    n = len(docs)

    vektor_sonuc = koleksiyon.query(
        query_texts=[sorgu],
        n_results=n,
        include=["distances"],
    )
    vektor_skorlar = np.array([1 - d for d in vektor_sonuc["distances"][0]])
    vektor_map = {id_: skor for id_, skor in zip(vektor_sonuc["ids"][0], vektor_skorlar)}
    vektor_sirali = np.array([vektor_map.get(id_, 0.0) for id_ in ids])
    vektor_sirali = _min_max_norm(vektor_sirali)

    bm25_skorlar = bm25.get_scores(sorgu.lower().split())
    bm25_skorlar = _min_max_norm(np.array(bm25_skorlar, dtype=float))

    hibrit = alpha * vektor_sirali + (1 - alpha) * bm25_skorlar
    en_iyi = np.argsort(hibrit)[::-1][:top_k]

    return [(docs[i], metas[i], float(hibrit[i])) for i in en_iyi]


def vektor_arama(
    sorgu: str,
    top_k: int = DEFAULT_TOP_K,
    esik: float = DEFAULT_ESIK,
) -> list[tuple[str, dict, float]]:
    """Yalnizca vektor (embedding) benzerligi ile arama."""
    sonuclar = koleksiyon.query(
        query_texts=[sorgu],
        n_results=top_k,
        include=["documents", "metadatas", "distances"],
    )
    filtreli = []
    for doc, meta, dist in zip(
        sonuclar["documents"][0],
        sonuclar["metadatas"][0],
        sonuclar["distances"][0],
    ):
        skor = 1 - dist
        if skor >= esik:
            filtreli.append((doc, meta, skor))
    return filtreli


def sorgu_genislet(orijinal_sorgu: str) -> list[str]:
    prompt = f"""Verilen soruyu, ayni anlama gelen 3 farkli versiyonla genislet.
Her versiyon farkli kelimeler kullanmali ama ayni soruyu sormali.
Sadece sorulari listele. Her soru yeni satirda olsun.

Orijinal soru: {orijinal_sorgu}"""

    yanit = llm_yanit("Yalnizca istenen listeyi uret.", prompt)
    sorgular = [orijinal_sorgu]
    for satir in yanit.strip().split("\n"):
        temiz = satir.strip().lstrip("0123456789.-) ")
        if temiz and len(temiz) > 10:
            sorgular.append(temiz)
    return sorgular[:4]


def genisletilmis_arama(
    sorgu: str,
    top_k: int = DEFAULT_TOP_K,
    alpha: float = HYBRID_ALPHA,
) -> list[tuple[str, dict, float]]:
    sorgular = sorgu_genislet(sorgu)
    tum: dict[str, tuple[str, dict, float]] = {}

    for s in sorgular:
        for doc, meta, skor in hibrit_arama(s, top_k=top_k, alpha=alpha):
            parca_id = f"{meta['kaynak']}_{meta['parca_no']}"
            if parca_id not in tum or tum[parca_id][2] < skor:
                tum[parca_id] = (doc, meta, skor)

    return sorted(tum.values(), key=lambda x: x[2], reverse=True)[:top_k]


def _baglam_olustur(parcalar: list[tuple[str, dict, float]]) -> tuple[str, list[dict]]:
    baglamlar = []
    kaynaklar = []
    for i, (parca, meta, skor) in enumerate(parcalar):
        baslik = meta.get("baslik", meta["kaynak"])
        sehir = meta.get("sehir", "")
        etiket = f"{baslik}" + (f" ({sehir})" if sehir else "")
        baglamlar.append(f"[KAYNAK-{i + 1}: {etiket}]\n{parca}")
        kaynaklar.append(
            {
                "dosya": meta["kaynak"],
                "baslik": baslik,
                "sehir": sehir,
                "parca": meta["parca_no"],
                "benzerlik": round(skor, 4),
            }
        )
    return "\n\n".join(baglamlar), kaynaklar


def rag_yanit(
    soru: str,
    top_k: int = DEFAULT_TOP_K,
    esik: float = DEFAULT_ESIK,
    hibrit: bool = False,
    gelismis: bool = False,
) -> dict:
    """
    RAG pipeline.
    - hibrit=False, gelismis=False: klasik vektor arama
    - hibrit=True: vektor + BM25
    - gelismis=True: sorgu genisletme + hibrit arama + guven skoru
    """
    if gelismis:
        try:
            parcalar = genisletilmis_arama(soru, top_k=top_k)
        except Exception:
            parcalar = vektor_arama(soru, top_k=top_k, esik=esik)
    elif hibrit:
        try:
            parcalar = hibrit_arama(soru, top_k=top_k)
        except Exception:
            parcalar = vektor_arama(soru, top_k=top_k, esik=esik)
    else:
        parcalar = vektor_arama(soru, top_k=top_k, esik=esik)

    if not parcalar:
        return {
            "yanit": "Bu soruya cevap verecek ilgili bir belge bulunamadi.",
            "kaynaklar": [],
            "guven": "dusuk",
            "bulunamadi": True,
        }

    baglam, kaynaklar = _baglam_olustur(parcalar)

    sistem = f"""Sen gezi ve konaklama asistanisin.
YALNIZCA verilen otel/konaklama kaynaklarindaki bilgileri kullan.
Kaynaklarda bilgi yoksa acikca belirt.
Yaniti Turkce ver; kaynak numaralarina atif yap [KAYNAK-N].

KAYNAKLAR:
{baglam}"""

    yanit = llm_yanit(sistem, soru)
    guven = "yuksek"

    if gelismis:
        dogrulama = llm_yanit(
            "Yalnizca GUVENILIR veya DIKKATLI yaz.",
            f"""Yanit yalnizca kaynaklara dayaniyor mu?

SORU: {soru}
KAYNAKLAR: {baglam[:500]}...
YANIT: {yanit}

Sadece: GUVENILIR veya DIKKATLI""",
        )
        guven = "yuksek" if "GUVENILIR" in dogrulama.upper() else "orta"

    return {
        "yanit": yanit,
        "kaynaklar": kaynaklar,
        "guven": guven,
        "bulunamadi": False,
    }


if __name__ == "__main__":
    print("Gezi RAG Soru-Cevap (travel_veri + hibrit + sorgu genisletme)")
    print("Cikmak icin 'q' yazin\n")

    while True:
        soru = input("Sorunuz: ").strip()
        if soru.lower() == "q":
            break
        if not soru:
            continue

        sonuc = rag_yanit(soru, gelismis=True)

        print("\n" + "=" * 60)
        print(f"YANIT (Guven: {sonuc['guven'].upper()}):")
        print(sonuc["yanit"])

        if sonuc["kaynaklar"]:
            print("\nKULLANILAN KAYNAKLAR:")
            for k in sonuc["kaynaklar"]:
                baslik = k.get("baslik") or k["dosya"]
                sehir = k.get("sehir") or ""
                konum = f" | {sehir}" if sehir else ""
                print(
                    f"  - {baslik}{konum} (Parca #{k['parca']}, "
                    f"Benzerlik: {k['benzerlik']})"
                )
        print("=" * 60 + "\n")
