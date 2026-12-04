# Doviz araci: Frankfurter API ile guncel kur ve TRY donusumu (ucretsiz, API anahtari gerekmez).
# Yurtdisi tatil butcesi ve "X euro kac TL" sorulari icin.

from __future__ import annotations

import requests
from langchain.tools import tool

from services.http_client import REQUEST_TIMEOUT
from services.utils import limit_int

_DESTEKLENEN = {
    "try", "usd", "eur", "gbp", "chf", "jpy", "thb", "aed", "rub", "cad", "aud",
}


def _para_birimi_kodu(kod: str) -> str:
    cleaned = kod.strip().upper()
    aliases = {
        "TL": "TRY",
        "DOLAR": "USD",
        "EURO": "EUR",
        "STERLIN": "GBP",
        "POUND": "GBP",
    }
    return aliases.get(cleaned, cleaned)


@tool
def doviz_kuru_getir(
    kaynak_para: str = "EUR",
    hedef_para: str = "TRY",
    tutar: str = "1",
) -> str:
    """
    Guncel doviz kurunu getirir ve istenen tutari hedef para birimine cevirir.
    Parametre: kaynak_para - ornek EUR, USD, GBP
    Parametre: hedef_para - genelde TRY
    Parametre: tutar - cevrilecek miktar (ornek 1000)
    """
    base = _para_birimi_kodu(kaynak_para)
    target = _para_birimi_kodu(hedef_para)
    amount = limit_int(tutar, default=1, minimum=1, maximum=10_000_000)

    if base not in _DESTEKLENEN or target not in _DESTEKLENEN:
        return (
            f"Desteklenmeyen para birimi: {kaynak_para} -> {hedef_para}. "
            f"Ornekler: {', '.join(sorted(_DESTEKLENEN))}"
        )

    try:
        response = requests.get(
            f"https://api.frankfurter.app/latest",
            params={"from": base, "to": target, "amount": amount},
            timeout=REQUEST_TIMEOUT,
        )
        response.raise_for_status()
        data = response.json()
    except Exception as exc:
        return f"Doviz kuru alinamadi: {exc}"

    rate = data.get("rates", {}).get(target)
    if rate is None:
        return f"{base} -> {target} kuru bulunamadi."

    converted = float(rate)
    unit_rate = converted / amount if amount else converted

    return "\n".join(
        [
            f"Doviz: {amount} {base} = {converted:,.2f} {target}",
            f"Birim kuru: 1 {base} = {unit_rate:,.4f} {target}",
            f"Tarih: {data.get('date', 'bilinmiyor')}",
            "Kaynak: Frankfurter API (ECB referansli)",
        ]
    )
