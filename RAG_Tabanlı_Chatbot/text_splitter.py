"""LangChain bagimliligi olmadan metin parcalama."""


def split_text(
    text: str,
    chunk_size: int,
    chunk_overlap: int,
    separators: list[str] | None = None,
) -> list[str]:
    seps = separators or ["\n\n", "\n", ". ", " ", ""]
    parcalar = _recursive_split(text, seps, chunk_size)
    return _merge_with_overlap(parcalar, chunk_size, chunk_overlap)


def _recursive_split(text: str, separators: list[str], chunk_size: int) -> list[str]:
    text = text.strip()
    if not text:
        return []

    if len(text) <= chunk_size:
        return [text]

    sep = separators[0] if separators else ""
    rest = separators[1:] if len(separators) > 1 else [""]

    if sep == "":
        return [text[i : i + chunk_size] for i in range(0, len(text), chunk_size)]

    parts = text.split(sep)
    sonuc: list[str] = []
    for i, part in enumerate(parts):
        piece = part + (sep if i < len(parts) - 1 else "")
        if len(piece) <= chunk_size:
            sonuc.append(piece)
        else:
            sonuc.extend(_recursive_split(piece, rest, chunk_size))
    return sonuc


def _merge_with_overlap(
    parcalar: list[str], chunk_size: int, chunk_overlap: int
) -> list[str]:
    birlesik: list[str] = []
    current = ""

    for parca in parcalar:
        parca = parca.strip()
        if not parca:
            continue
        if len(parca) > chunk_size:
            if current:
                birlesik.append(current)
                current = ""
            birlesik.extend(_hard_split(parca, chunk_size, chunk_overlap))
            continue

        if not current:
            current = parca
        elif len(current) + 1 + len(parca) <= chunk_size:
            current = f"{current}\n{parca}"
        else:
            birlesik.append(current)
            if chunk_overlap > 0 and len(current) > chunk_overlap:
                current = current[-chunk_overlap:] + "\n" + parca
            else:
                current = parca

    if current:
        birlesik.append(current)

    final: list[str] = []
    for chunk in birlesik:
        if len(chunk) <= chunk_size:
            final.append(chunk)
        else:
            final.extend(_hard_split(chunk, chunk_size, chunk_overlap))
    return final


def _hard_split(text: str, chunk_size: int, chunk_overlap: int) -> list[str]:
    step = max(1, chunk_size - chunk_overlap)
    return [text[i : i + chunk_size] for i in range(0, len(text), step)]
