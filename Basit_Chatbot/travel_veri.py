"""
SEVIYE 1 — Veri kaynagi (RAG klasoru ile ayni mantik ve dataset).

Kaynak: Hugging Face 5CD-AI/travel-multi-turn-chat-gemini
- Basit chatbot: otel_ara() / otel_detay() -> anahtar kelime baglami
- RAG indeksleme icin: ../RAG_Tabanlı_Chatbot/travel_veri.py + belge_yukle.py
"""
from __future__ import annotations

import ast
import json
import re
from typing import Any

_DATASET_ID = "5CD-AI/travel-multi-turn-chat-gemini"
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

    from datasets import load_dataset

    _dataset = load_dataset(_DATASET_ID, split="train")
    _index = []
    for idx, row in enumerate(_dataset):
        raw = _parse_raw_content(row)
        if raw is None:
            continue
        title = str(raw.get("title") or "").strip()
        category = str(raw.get("category") or "").strip()
        city = _kategori_sehir(category)
        _index.append(
            {
                "idx": idx,
                "title": title,
                "category": category,
                "city": city,
                "url": str(raw.get("url") or "").strip(),
                "search_text": _normalize(f"{title} {category} {city}"),
            }
        )

def kayit_sayisi() -> int:
    _veri_yukle()
    return len(_index or [])

def otel_ara(
    anahtar_kelime: str = "", sehir: str = "", limit: int = 5
) -> list[dict[str, Any]]:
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
    entry = _en_iyi_eslesme(otel_adi)
    if not entry:
        return (
            f"'{otel_adi}' icin veri setinde otel bulunamadi. "
            "Farkli anahtar kelime veya sehir deneyin."
        )

    _veri_yukle()
    row = _dataset[entry["idx"]]
    metin = _kayit_metni(entry, row)
    if metin is None:
        return f"'{otel_adi}' icin kayit metni okunamadi."

    return metin + "\n\nNot: Yaniti Turkce ver; kaynak metni referans al."
