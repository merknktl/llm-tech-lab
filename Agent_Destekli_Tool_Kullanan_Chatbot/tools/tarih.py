# Tarih araci: bugunun tarih/saat bilgisi; "yarin", "gelecek hafta" gibi ifadeler icin referans.

from datetime import datetime

from langchain.tools import tool


@tool
def bugunun_tarihi(format: str = "tam") -> str:
    """
    Bugunun tarih ve saat bilgisini dondurur.
    Parametre: format - 'tam' (tarih+saat), 'tarih' (sadece tarih), 'saat' (sadece saat)
    """
    simdi = datetime.now()
    if format == "tarih":
        return simdi.strftime("%d.%m.%Y")
    if format == "saat":
        return simdi.strftime("%H:%M:%S")
    return simdi.strftime("%d.%m.%Y %H:%M:%S")
