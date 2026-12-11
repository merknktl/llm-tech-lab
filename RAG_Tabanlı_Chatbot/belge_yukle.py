"""
SEVIYE 2 — Belge indeksleme (Gezi Cuzdani)
travel_veri.py -> chunk -> ChromaDB. Sonra: python rag.py
Kurallar: ../textkurallar.md
"""

import chromadb
from chromadb.utils import embedding_functions

import travel_veri
from config import (
    CHROMA_PATH,
    CHUNK_OVERLAP,
    CHUNK_SIZE,
    EMBEDDING_MODEL,
    KOLEKSIYON_ADI,
    MIN_PARCA_UZUNLUK,
    TRAVEL_MAX_KAYIT,
)
from text_splitter import split_text


def _yaz(metin: str) -> None:
    try:
        print(metin)
    except UnicodeEncodeError:
        print(metin.encode("ascii", errors="replace").decode("ascii"))


def travel_veriden_parcala() -> list[tuple[str, list[str], dict[str, str]]]:
    belgeler = travel_veri.rag_belgeleri(max_kayit=TRAVEL_MAX_KAYIT)
    if not belgeler:
        raise ValueError("travel_veri.py kayit dondurmedi.")

    sonuc: list[tuple[str, list[str], dict[str, str]]] = []
    for belge in belgeler:
        parcalar = [
            p.strip()
            for p in split_text(
                belge["metin"],
                chunk_size=CHUNK_SIZE,
                chunk_overlap=CHUNK_OVERLAP,
            )
            if len(p.strip()) > MIN_PARCA_UZUNLUK
        ]
        if parcalar:
            sonuc.append(
                (
                    belge["kaynak"],
                    parcalar,
                    {"baslik": belge["baslik"], "sehir": belge["sehir"]},
                )
            )
    return sonuc


def indeksle(koleksiyon) -> None:
    yuklemeler = travel_veriden_parcala()
    if not yuklemeler:
        raise ValueError("Indekslenecek parca bulunamadi.")

    documents, ids, metadatas = [], [], []
    for kaynak, parcalar, ek in yuklemeler:
        documents.extend(parcalar)
        ids.extend(f"{kaynak}_chunk_{i}" for i in range(len(parcalar)))
        metadatas.extend(
            {
                "kaynak": kaynak,
                "parca_no": i,
                "toplam_parca": len(parcalar),
                "baslik": ek["baslik"],
                "sehir": ek["sehir"],
            }
            for i in range(len(parcalar))
        )

    koleksiyon.upsert(documents=documents, ids=ids, metadatas=metadatas)
    _yaz(f"Toplam {len(yuklemeler)} otel, {len(documents)} parca ChromaDB'ye yuklendi.")


def main() -> None:
    client = chromadb.PersistentClient(path=CHROMA_PATH)
    embedding_fn = embedding_functions.SentenceTransformerEmbeddingFunction(
        model_name=EMBEDDING_MODEL
    )
    koleksiyon = client.get_or_create_collection(
        name=KOLEKSIYON_ADI,
        embedding_function=embedding_fn,
        metadata={"hnsw:space": "cosine"},
    )
    indeksle(koleksiyon)


if __name__ == "__main__":
    main()
