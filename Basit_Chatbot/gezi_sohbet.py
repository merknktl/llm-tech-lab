"""Otel kayıtlarında anahtar kelime arayan basit sohbet botu."""

from __future__ import annotations

import os
import sys
from pathlib import Path

from dotenv import load_dotenv

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from Basit_Chatbot.baglam import baglam_metni_olustur
from Basit_Chatbot.utils import groq_yanit
from travel_veri import kayit_sayisi

load_dotenv()

SISTEM_SABIT = """Sen gezi ve konaklama asistanisin. Turkce, net yanit ver.

Kurallar:
- Asagida VERI SETI BAGLAMI varsa YALNIZCA ona dayan; uydurma fiyat veya ozellik ekleme.
- *Baglam yoksa veya yetersizse bunu soyle; genel tatil tavsiyesi verebilirsin.
- Kaynak metin Vietnamca olabilir; kullaniciya Turkce ozetle.
- *Canli hava, doviz kuru veya internet aramasi yapamazsin (Agent seviyesine yonlendir).
"""

def sistem_promptu_olustur(baglam: str) -> str:
    if not baglam.strip():
        return (
            SISTEM_SABIT
            + "\n\nVERI SETI BAGLAMI: (soruya uygun kayit bulunamadi; genel yanit ver.)"
        )
    return SISTEM_SABIT + f"\n\nVERI SETI BAGLAMI:\n{baglam}"


def tek_cevap(kullanici_mesaji: str, gecmis: list[dict]) -> tuple[str, list[str]]:
    baglam, oteller = baglam_metni_olustur(kullanici_mesaji, limit=2)
    sistem = sistem_promptu_olustur(baglam)
    mesajlar = list(gecmis) + [{"role": "user", "content": kullanici_mesaji}]
    yanit = groq_yanit(sistem, mesajlar)
    return yanit, oteller


def main() -> None:
    if not os.getenv("GROQ_API_KEY", "").strip():
        print("GROQ_API_KEY tanimli degil. .env dosyasina ekleyin.")
        return

    print("Veri seti yukleniyor (ilk acilista biraz surebilir)...")
    try:
        toplam = kayit_sayisi()
    except Exception as exc:
        print(f"Veri seti yuklenemedi: {exc}")
        print("requirements.txt ve yerel_veri/gezi.arrow dosyasini kontrol edin.")
        return

    print("=" * 60)
    print("Gezi Cuzdani — Seviye 1: Basit Chatbot")
    print(f"Kaynak: travel-multi-turn-chat-gemini ({toplam} otel kaydi)")
    print("Akis: Soru -> anahtar kelime ile veri -> LLM -> Cevap")
    print("Cikmak icin: q")
    print("=" * 60)

    gecmis: list[dict] = []

    while True:
        soru = input("\nSiz: ").strip()
        if soru.lower() in {"q", "quit", "exit", "cik"}:
            print("Gorusmek uzere.")
            break
        if not soru:
            continue

        try:
            yanit, oteller = tek_cevap(soru, gecmis)
        except Exception as exc:
            print(f"Hata: {exc}")
            continue

        gecmis.append({"role": "user", "content": soru})
        gecmis.append({"role": "assistant", "content": yanit})
        if len(gecmis) > 20:
            gecmis = gecmis[-20:]

        if oteller:
            print(f"\n[Kullanilan veri seti kayitlari: {', '.join(oteller)}]")
        print(f"\nAsistan: {yanit}")

if __name__ == "__main__":
    main()