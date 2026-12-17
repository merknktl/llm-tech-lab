# =============================================================================
# SEVIYE 3 — TOOL PAKETI (Agent Destekli Chatbot)
# =============================================================================
# Tum @tool fonksiyonlari; tatil_agent.py -> create_agent(tools=TUM_ARACLAR)
# Kurallar: textkurallar.md | text.md
# =============================================================================

from .butce import tatil_butcesi_hesapla
from .doviz import doviz_kuru_getir
from .etkinlik import ucretli_etkinlikleri_google_ara, ucretsiz_etkinlikleri_google_ara
from .gezi_plani import gezi_plani_olustur
from .hava import hava_durumu_getir
from .konaklama import konaklama_detay_getir, konaklama_veritabani_ara
from .rag_gezi import rag_gezi_ara
from .tarih import bugunun_tarihi

TUM_ARACLAR = [
    hava_durumu_getir,
    ucretsiz_etkinlikleri_google_ara,
    ucretli_etkinlikleri_google_ara,
    konaklama_veritabani_ara,
    konaklama_detay_getir,
    tatil_butcesi_hesapla,
    doviz_kuru_getir,
    gezi_plani_olustur,
    bugunun_tarihi,
    rag_gezi_ara,
]

# Geriye uyumluluk: eski importlar
araclar = TUM_ARACLAR

__all__ = [
    "TUM_ARACLAR",
    "araclar",
    "hava_durumu_getir",
    "tatil_butcesi_hesapla",
    "doviz_kuru_getir",
    "gezi_plani_olustur",
]
