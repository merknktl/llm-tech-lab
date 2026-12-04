# Tool parametrelerini guvenli sayiya cevirme gibi kucuk yardimcilar.


def limit_int(value: str, default: int, minimum: int, maximum: int) -> int:
    """Metin gelen sayiyi sinirlar icinde tamsayiya cevirir."""
    try:
        number = int(float(str(value).strip()))
    except (TypeError, ValueError):
        number = default
    return max(minimum, min(maximum, number))
