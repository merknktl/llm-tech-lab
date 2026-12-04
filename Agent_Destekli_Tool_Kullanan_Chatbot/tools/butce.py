# Butce araci: gece sayisi, kisi sayisi ve konfor seviyesine gore tahmini tatil maliyeti (TRY).
# Sabit tablo kullanir; gercek fiyat yerine planlama icin yaklasik rakam verir.

from __future__ import annotations

import json
import re
from pathlib import Path

from langchain.tools import tool

from services.utils import limit_int

_DATA_PATH = Path(__file__).resolve().parent.parent / "data" / "butce_katsayilari.json"
_KONFOR_SECENEKLERI = ("ekonomik", "orta", "luks")


def _normalize_key(text: str) -> str:
    text = text.lower().strip()
    replacements = {"ı": "i", "ğ": "g", "ü": "u", "ş": "s", "ö": "o", "ç": "c"}
    for src, dst in replacements.items():
        text = text.replace(src, dst)
    return re.sub(r"[^a-z0-9]+", "", text)


def _yukle_tablo() -> dict:
    with _DATA_PATH.open(encoding="utf-8") as handle:
        return json.load(handle)


def _konfor_sec(konfor: str) -> str:
    key = _normalize_key(konfor)
    for option in _KONFOR_SECENEKLERI:
        if key == option or key.startswith(option[:3]):
            return option
    if "luks" in key or "lux" in key or "premium" in key:
        return "luks"
    if "ekonom" in key or "ucuz" in key or "butce" in key:
        return "ekonomik"
    return "orta"


@tool
def tatil_butcesi_hesapla(
    sehir: str,
    gece_sayisi: str = "3",
    kisi_sayisi: str = "2",
    konfor_seviyesi: str = "orta",
) -> str:
    """
    Tahmini tatil butcesini TRY cinsinden hesaplar (konaklama + yemek + ulasim/aktivite).
    Parametre: sehir - gidilecek sehir
    Parametre: gece_sayisi - kalinacak gece (1-30)
    Parametre: kisi_sayisi - yolcu sayisi (1-10)
    Parametre: konfor_seviyesi - 'ekonomik', 'orta' veya 'luks'
    """
    nights = limit_int(gece_sayisi, default=3, minimum=1, maximum=30)
    people = limit_int(kisi_sayisi, default=2, minimum=1, maximum=10)
    comfort = _konfor_sec(konfor_seviyesi)

    tablo = _yukle_tablo()
    city_key = _normalize_key(sehir)
    sehirler = tablo.get("sehirler", {})
    city_factor = sehirler.get(city_key, tablo.get("varsayilan_sehir_katsayisi", 1.0))

    for name, factor in sehirler.items():
        if name in city_key or city_key in name:
            city_factor = factor
            break

    daily = tablo["konfor_gunluk_try"][comfort]
    gunluk_kisi = sum(daily.values()) * city_factor
    gunluk_toplam = gunluk_kisi * people
    konaklama_toplam = daily["konaklama"] * city_factor * nights
    yemek_toplam = daily["yemek"] * city_factor * people * nights
    aktivite_toplam = daily["ulasim_aktivite"] * city_factor * people * nights
    genel_toplam = konaklama_toplam + yemek_toplam + aktivite_toplam

    lines = [
        "Tahmini Tatil Butcesi (demo tablo, gercek fiyat degildir)",
        f"Sehir: {sehir} (katsayi x{city_factor:.2f})",
        f"Sure: {nights} gece, {people} kisi, konfor: {comfort}",
        "",
        "Gunluk kisi basi (yaklasik):",
        f"  Konaklama: {daily['konaklama'] * city_factor:,.0f} TRY",
        f"  Yemek: {daily['yemek'] * city_factor:,.0f} TRY",
        f"  Ulasim/aktivite: {daily['ulasim_aktivite'] * city_factor:,.0f} TRY",
        f"  Toplam gunluk/kisi: {gunluk_kisi:,.0f} TRY",
        "",
        "Toplam tahmin:",
        f"  Konaklama ({nights} gece): {konaklama_toplam:,.0f} TRY",
        f"  Yemek: {yemek_toplam:,.0f} TRY",
        f"  Ulasim/aktivite: {aktivite_toplam:,.0f} TRY",
        f"  GENEL TOPLAM: {genel_toplam:,.0f} TRY",
        "",
        "Not: Ucus, vize ve alisveris dahil degildir. Kesin fiyat icin rezervasyon sitelerine bakin.",
    ]
    return "\n".join(lines)
