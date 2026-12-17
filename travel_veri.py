"""Üç bot için ortak otel verisi. Kaynak: 5CD-AI/travel-multi-turn-chat-gemini."""
from __future__ import annotations

import ast
import json
import re
from pathlib import Path
from typing import Any

VERI_DOSYASI = Path(__file__).resolve().parent / "yerel_veri" / "gezi.arrow"
_MAX_CONTENT_CHARS = 2500

_dataset: Any = None
_index: list[dict[str, Any]] | None = None


def _kategori_sehir(category: str) -> str:
    if not category:
        return ""
    if "\\" in category:
        return category.rsplit("\\", 1)[-1]
    parts = [p for p in category.replace("-", "_").split("_") if p]
    return parts[-1] if parts else category


def _normalize(text: str) -> str:
    return re.sub(r"\s+", " ", (text or "").lower()).strip()


def _parse_raw_content(row: dict[str, Any]) -> dict[str, Any] | None:
    try:
        raw = ast.literal_eval(row["raw_content"])
    except (ValueError, SyntaxError, TypeError):
        return None
    return raw if isinstance(raw, dict) else None


def _parse_questions(row: dict[str, Any]) -> dict[str, Any]:
    raw_q = row.get("questions")
    if not raw_q:
        return {}
    if isinstance(raw_q, dict):
        return raw_q

    text = str(raw_q).strip()
    for loader in (json.loads, ast.literal_eval):
        try:
            result = loader(text)
            if isinstance(result, dict):
                return result
        except (json.JSONDecodeError, ValueError, SyntaxError, TypeError):
            continue
    return {}


def _veri_yukle() -> None:
    global _dataset, _index
    if _dataset is not None and _index is not None:
        return

    if not VERI_DOSYASI.is_file():
        raise FileNotFoundError("yerel_veri/gezi.arrow bulunamadı. RUNME.md dosyasına bakın.")
    from datasets import Dataset

    veri = Dataset.from_file(str(VERI_DOSYASI))
    kayitlar = []
    for idx, row in enumerate(veri):
        raw = _parse_raw_content(row)
        if raw is None:
            continue
        title = str(raw.get("title") or "").strip()
        category = str(raw.get("category") or "").strip()
        city = _kategori_sehir(category)
        kayitlar.append(
            {
                "idx": idx,
                "title": title,
                "category": category,
                "city": city,
                "url": str(raw.get("url") or "").strip(),
                "search_text": _normalize(f"{title} {category} {city}"),
            }
        )
    _dataset, _index = veri, kayitlar


def kayit_sayisi() -> int:
    _veri_yukle()
    return len(_index or [])


def otel_ara(
    anahtar_kelime: str = "", sehir: str = "", limit: int = 5
) -> list[dict[str, Any]]:
    """Agent tool: anahtar kelime / sehir ile otel listesi."""
    _veri_yukle()
    limit = max(1, min(10, limit))
    keyword = _normalize(anahtar_kelime)
    city = _normalize(sehir)

    matches: list[dict[str, Any]] = []
    for entry in _index or []:
        haystack = entry["search_text"]
        if keyword and keyword not in haystack:
            continue
        if city and city not in haystack:
            continue
        matches.append(entry)
        if len(matches) >= limit:
            break
    return matches


def _en_iyi_eslesme(otel_adi: str) -> dict[str, Any] | None:
    query = _normalize(otel_adi)
    if not query:
        return None

    direct = otel_ara(otel_adi, limit=1)
    if direct:
        return direct[0]

    best: dict[str, Any] | None = None
    best_score = 0
    for entry in _index or []:
        title_norm = _normalize(entry["title"])
        score = 0
        if query in title_norm:
            score = len(query) + 10
        elif title_norm in query:
            score = len(title_norm) + 5
        else:
            score = sum(
                1 for token in query.split() if len(token) > 2 and token in title_norm
            )
        if score > best_score:
            best_score = score
            best = entry
    return best if best_score > 0 else None


def _soru_metni_formatla(questions: dict[str, Any]) -> str:
    lines: list[str] = []
    for turn_name, mesaj in questions.items():
        if not isinstance(mesaj, dict):
            continue
        lines.append(f"[{turn_name}]")
        for key, value in mesaj.items():
            text = str(value).strip()
            if text:
                lines.append(f"  {key}: {text}")
        lines.append("")
    return "\n".join(lines).strip()


def _kayit_metni(entry: dict[str, Any], row: dict[str, Any]) -> str | None:
    raw = _parse_raw_content(row)
    if raw is None:
        return None

    questions = _parse_questions(row)
    content = str(raw.get("content") or "").strip()
    if len(content) > _MAX_CONTENT_CHARS:
        content = content[:_MAX_CONTENT_CHARS] + "\n... (icerik kisaltildi)"

    return "\n".join(
        [
            "Kaynak: travel-multi-turn-chat-gemini (Hugging Face)",
            f"Otel: {raw.get('title', entry['title'])}",
            f"Kategori: {raw.get('category', entry['category'])}",
            f"Sehir/bolge: {entry['city']}",
            f"URL: {raw.get('url', entry['url'])}",
            "",
            "Otel icerigi:",
            content or "(icerik yok)",
            "",
            "Ornek cok turlu konusma:",
            _soru_metni_formatla(questions),
        ]
    )


def otel_detay(otel_adi: str) -> str:
    """Agent tool: tek otelin tam metni."""
    entry = _en_iyi_eslesme(otel_adi)
    if not entry:
        return (
            f"'{otel_adi}' icin veri setinde otel bulunamadi. "
            "otel_ara ile farkli anahtar kelime veya sehir deneyin."
        )

    row = _dataset[entry["idx"]]
    metin = _kayit_metni(entry, row)
    if metin is None:
        return (
            f"'{otel_adi}' icin kayit metni okunamadi (bozuk veri seti satiri)."
        )

    return metin + "\n\nNot: Yaniti Turkce ver; yukaridaki ornekleri ve icerigi referans al."


def rag_belgeleri(max_kayit: int | None = None) -> list[dict[str, Any]]:
    """RAG indeksleme: her otel kaydini metin + metadata olarak dondurur."""
    _veri_yukle()
    entries = list(_index or [])
    if max_kayit is not None and max_kayit > 0:
        entries = entries[:max_kayit]

    belgeler: list[dict[str, Any]] = []
    atlanan = 0
    for entry in entries:
        row = _dataset[entry["idx"]]
        metin = _kayit_metni(entry, row)
        if not metin:
            atlanan += 1
            continue
        baslik = str(entry["title"] or f"kayit_{entry['idx']}")
        belgeler.append(
            {
                "kaynak": f"travel_{entry['idx']}",
                "metin": metin,
                "baslik": baslik,
                "sehir": entry["city"],
            }
        )
    if atlanan:
        print(f"Uyari: {atlanan} kayit atlandi (bozuk JSON/icerik).")
    return belgeler
