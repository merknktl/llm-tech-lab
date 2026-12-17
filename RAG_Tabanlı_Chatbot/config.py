# Seviye 2 RAG ayarlari: Chroma yolu, chunk boyutu, embedding modeli.

import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CHROMA_PATH = os.getenv("CHROMA_PATH", "").strip() or str(ROOT / "chroma_db")
EMBEDDING_MODEL = ROOT / "yerel_veri" / "all-MiniLM-L6-v2"
KOLEKSIYON_ADI = "teknik_belgeler"

# None = tum kayitlar (belge_yukle uzun surer). Demo / hizli indeks: 60
TRAVEL_MAX_KAYIT: int | None = 60

CHUNK_SIZE = 400
CHUNK_OVERLAP = 80
MIN_PARCA_UZUNLUK = 50

DEFAULT_TOP_K = 4
DEFAULT_ESIK = 0.3
HYBRID_ALPHA = 0.5
