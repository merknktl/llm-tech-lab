# Seviye 2 RAG ayarlari: Chroma yolu, chunk boyutu, embedding modeli.

import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent


def _chroma_path() -> str:
    """OneDrive altinda HNSW indeksi bozulabiliyor; Windows'ta yerel AppData kullan."""
    override = os.getenv("CHROMA_PATH", "").strip()
    if override:
        return override
    if os.name == "nt":
        local = os.environ.get("LOCALAPPDATA", "")
        if local:
            return str(Path(local) / "GeziCuzdani" / "chroma_db")
    return str(BASE_DIR / "chroma_db")


CHROMA_PATH = _chroma_path()
KOLEKSIYON_ADI = "teknik_belgeler"

# None = tum kayitlar (belge_yukle uzun surer). Demo / hizli indeks: 60
TRAVEL_MAX_KAYIT: int | None = 60
EMBEDDING_MODEL = "all-MiniLM-L6-v2"

CHUNK_SIZE = 400
CHUNK_OVERLAP = 80
MIN_PARCA_UZUNLUK = 50

DEFAULT_TOP_K = 4
DEFAULT_ESIK = 0.3
HYBRID_ALPHA = 0.5
