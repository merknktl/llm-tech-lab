# Etkinlik araclari: sehir + tarih araligina gore ucretsiz veya biletli etkinlik web aramasi.
# Sonuclar link ve baslik olarak doner; agent uydurma yapmamalidir.

from langchain.tools import tool

from ..services.arama import format_event_results, google_search


def _etkinlik_ara(etiket: str, sorgu_eki: str, sehir: str, tarih_araligi: str) -> str:
    query = f"{sehir} {tarih_araligi} {sorgu_eki}"
    try:
        results, source = google_search(query, limit=5)
        return format_event_results(
            etiket, sehir, tarih_araligi, query, results, source
        )
    except Exception as exc:
        return f"Google {etiket.lower()} etkinlik aramasi hatasi: {exc}"


@tool
def ucretsiz_etkinlikleri_google_ara(
    sehir: str, tarih_araligi: str = "bu hafta"
) -> str:
    """
    Google'da belirtilen sehir ve tarih araligi icin ucretsiz etkinlik arar.
    Parametre: sehir - etkinlik aranacak sehir
    Parametre: tarih_araligi - ornek: 'bu hafta sonu', 'Haziran 2026', '3 gun'
    """
    return _etkinlik_ara("Ucretsiz", "ucretsiz etkinlik", sehir, tarih_araligi)


@tool
def ucretli_etkinlikleri_google_ara(
    sehir: str, tarih_araligi: str = "bu hafta"
) -> str:
    """
    Google'da belirtilen sehir ve tarih araligi icin ucretli/biletli etkinlik arar.
    Parametre: sehir - etkinlik aranacak sehir
    Parametre: tarih_araligi - ornek: 'bu hafta sonu', 'Haziran 2026', '3 gun'
    """
    return _etkinlik_ara("Ucretli", "biletli etkinlik", sehir, tarih_araligi)
