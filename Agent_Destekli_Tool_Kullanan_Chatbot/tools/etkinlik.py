# Etkinlik araclari: sehir + tarih araligina gore ucretsiz veya biletli etkinlik web aramasi.
# Sonuclar link ve baslik olarak doner; agent uydurma yapmamalidir.

from langchain.tools import tool

from services.arama import format_event_results, google_search


@tool
def ucretsiz_etkinlikleri_google_ara(
    sehir: str, tarih_araligi: str = "bu hafta"
) -> str:
    """
    Google'da belirtilen sehir ve tarih araligi icin ucretsiz etkinlik arar.
    Parametre: sehir - etkinlik aranacak sehir
    Parametre: tarih_araligi - ornek: 'bu hafta sonu', 'Haziran 2026', '3 gun'
    """
    query = f"{sehir} {tarih_araligi} ucretsiz etkinlik"
    try:
        results, source = google_search(query, limit=5)
        return format_event_results(
            "Ucretsiz", sehir, tarih_araligi, query, results, source
        )
    except Exception as exc:
        return f"Google ucretsiz etkinlik aramasi hatasi: {exc}"


@tool
def ucretli_etkinlikleri_google_ara(
    sehir: str, tarih_araligi: str = "bu hafta"
) -> str:
    """
    Google'da belirtilen sehir ve tarih araligi icin ucretli/biletli etkinlik arar.
    Parametre: sehir - etkinlik aranacak sehir
    Parametre: tarih_araligi - ornek: 'bu hafta sonu', 'Haziran 2026', '3 gun'
    """
    query = f"{sehir} {tarih_araligi} biletli etkinlik"
    try:
        results, source = google_search(query, limit=5)
        return format_event_results(
            "Ucretli", sehir, tarih_araligi, query, results, source
        )
    except Exception as exc:
        return f"Google ucretli etkinlik aramasi hatasi: {exc}"
