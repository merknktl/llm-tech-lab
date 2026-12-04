# Hava durumu araci: Open-Meteo ile sehir koordinati ve 1-7 gunluk tahmin.
# Agent, gezi plani ve "ne giyilir" sorularinda bu veriyi kullanir.

from __future__ import annotations

import requests
from langchain.tools import tool

from services.http_client import HTTP_HEADERS, REQUEST_TIMEOUT
from services.utils import limit_int

_WEATHER_CODES = {
    0: "Acik",
    1: "Genelde acik",
    2: "Parcali bulutlu",
    3: "Kapali",
    45: "Sisli",
    48: "Kiragli sis",
    51: "Hafif ciseleme",
    53: "Ciseleme",
    55: "Yogun ciseleme",
    61: "Hafif yagmur",
    63: "Yagmur",
    65: "Kuvvetli yagmur",
    71: "Hafif kar",
    73: "Kar",
    75: "Kuvvetli kar",
    80: "Hafif saganak",
    81: "Saganak",
    82: "Kuvvetli saganak",
    95: "Gok gurultulu firtina",
}


@tool
def hava_durumu_getir(sehir: str, gun_sayisi: str = "5") -> str:
    """
    Verilen sehir icin Open-Meteo uzerinden hava durumu tahmini getirir.
    Parametre: sehir - tatil planlanacak sehir veya ilce
    Parametre: gun_sayisi - kac gunluk tahmin istenir, 1-7 arasi
    """
    days = limit_int(gun_sayisi, default=5, minimum=1, maximum=7)
    geo_response = requests.get(
        "https://geocoding-api.open-meteo.com/v1/search",
        params={"name": sehir, "count": 1, "language": "tr", "format": "json"},
        headers=HTTP_HEADERS,
        timeout=REQUEST_TIMEOUT,
    )
    geo_response.raise_for_status()
    geo_data = geo_response.json()
    locations = geo_data.get("results") or []
    if not locations:
        return f"'{sehir}' icin konum bulunamadi."

    location = locations[0]
    forecast_response = requests.get(
        "https://api.open-meteo.com/v1/forecast",
        params={
            "latitude": location["latitude"],
            "longitude": location["longitude"],
            "daily": "weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum",
            "timezone": "auto",
            "forecast_days": days,
        },
        headers=HTTP_HEADERS,
        timeout=REQUEST_TIMEOUT,
    )
    forecast_response.raise_for_status()
    daily = forecast_response.json().get("daily", {})
    dates = daily.get("time", [])
    codes = daily.get("weather_code", [])
    max_temps = daily.get("temperature_2m_max", [])
    min_temps = daily.get("temperature_2m_min", [])
    rain = daily.get("precipitation_sum", [])

    display_name = location.get("name", sehir)
    country = location.get("country", "")
    lines = [f"Hava Durumu: {display_name}, {country} ({days} gun)"]
    for index, date_value in enumerate(dates):
        code = codes[index] if index < len(codes) else None
        desc = _WEATHER_CODES.get(code, "Bilinmeyen")
        max_temp = max_temps[index] if index < len(max_temps) else "?"
        min_temp = min_temps[index] if index < len(min_temps) else "?"
        precipitation = rain[index] if index < len(rain) else "?"
        lines.append(
            f"- {date_value}: {desc}, {min_temp}-{max_temp} C, yagis {precipitation} mm"
        )
    return "\n".join(lines)
