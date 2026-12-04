# Google / DuckDuckGo web aramasi: etkinlik ve genel bilgi araclarinin ortak motoru.
# Custom Search API varsa onu kullanir; yoksa HTML + DuckDuckGo yedegi.

from __future__ import annotations

import os
import re
from html import unescape
from urllib.parse import parse_qs, urlparse

import requests

from services.http_client import HTTP_HEADERS, REQUEST_TIMEOUT


def _strip_tags(value: str) -> str:
    value = re.sub(r"<(script|style).*?</\1>", " ", value, flags=re.I | re.S)
    value = re.sub(r"<[^>]+>", " ", value)
    value = unescape(value)
    return re.sub(r"\s+", " ", value).strip()


def _google_custom_search(query: str, limit: int) -> list[dict[str, str]] | None:
    api_key = (
        os.getenv("GOOGLE_SEARCH_API_KEY", "").strip()
        or os.getenv("GOOGLE_API_KEY", "").strip()
    )
    cse_id = os.getenv("GOOGLE_CSE_ID", "").strip()
    if not api_key or not cse_id:
        return None

    response = requests.get(
        "https://www.googleapis.com/customsearch/v1",
        params={
            "key": api_key,
            "cx": cse_id,
            "q": query,
            "num": min(limit, 10),
            "lr": "lang_tr",
            "gl": "tr",
        },
        headers=HTTP_HEADERS,
        timeout=REQUEST_TIMEOUT,
    )
    response.raise_for_status()
    data = response.json()
    results: list[dict[str, str]] = []
    for item in data.get("items", [])[:limit]:
        results.append(
            {
                "title": item.get("title", "").strip(),
                "link": item.get("link", "").strip(),
                "snippet": item.get("snippet", "").strip(),
            }
        )
    return results


def _extract_google_html_results(html: str, limit: int) -> list[dict[str, str]]:
    titles = [
        _strip_tags(title)
        for title in re.findall(r"<h3[^>]*>(.*?)</h3>", html, flags=re.I | re.S)
    ]

    links: list[str] = []
    seen: set[str] = set()
    for href in re.findall(r'href="([^"]+)"', html, flags=re.I):
        href = unescape(href)
        if href.startswith("/url?"):
            parsed = urlparse(href)
            target = parse_qs(parsed.query).get("q", [""])[0]
        elif href.startswith("http"):
            target = href
        else:
            continue

        host = urlparse(target).netloc.lower()
        if not target.startswith("http") or "google." in host:
            continue
        if target in seen:
            continue
        seen.add(target)
        links.append(target)
        if len(links) >= limit:
            break

    results: list[dict[str, str]] = []
    for index, link in enumerate(links):
        title = titles[index] if index < len(titles) and titles[index] else link
        results.append({"title": title, "link": link, "snippet": ""})
    return results


def _extract_duckduckgo_url(href: str) -> str:
    href = unescape(href)
    if href.startswith("//"):
        href = "https:" + href
    parsed = urlparse(href)
    redirected = parse_qs(parsed.query).get("uddg", [""])[0]
    return redirected or href


def _parse_duckduckgo_results(html: str, limit: int) -> list[dict[str, str]]:
    results: list[dict[str, str]] = []
    link_pattern = (
        r'<a[^>]+href="([^"]+)"[^>]+class=[\'"](?:result__a|result-link)[\'"][^>]*>(.*?)</a>'
        r"|"
        r'<a[^>]+class=[\'"](?:result__a|result-link)[\'"][^>]+href="([^"]+)"[^>]*>(.*?)</a>'
    )

    for match in re.finditer(link_pattern, html, flags=re.I | re.S):
        href = match.group(1) or match.group(3)
        title = match.group(2) or match.group(4)
        snippet_area = html[match.end() : match.end() + 1200]
        snippet_match = re.search(
            r'class=[\'"](?:result__snippet|result-snippet)[\'"][^>]*>(.*?)</(?:a|td|div)>',
            snippet_area,
            flags=re.I | re.S,
        )

        results.append(
            {
                "title": _strip_tags(title),
                "link": _extract_duckduckgo_url(href),
                "snippet": _strip_tags(snippet_match.group(1)) if snippet_match else "",
            }
        )
        if len(results) >= limit:
            break
    return results


def _duckduckgo_search(query: str, limit: int) -> list[dict[str, str]]:
    for url in ["https://html.duckduckgo.com/html/", "https://lite.duckduckgo.com/lite/"]:
        response = requests.get(
            url,
            params={"q": query},
            headers=HTTP_HEADERS,
            timeout=REQUEST_TIMEOUT,
        )
        if response.status_code >= 400:
            continue
        results = _parse_duckduckgo_results(response.text, limit)
        if results:
            return results
    return []


def google_search(query: str, limit: int = 5) -> tuple[list[dict[str, str]], str]:
    """Arama yapar; (sonuc listesi, kaynak aciklamasi) dondurur."""
    limit = max(1, min(10, limit))

    try:
        custom_results = _google_custom_search(query, limit)
        if custom_results is not None:
            return custom_results, "Google Custom Search API"
    except Exception:
        pass

    response = requests.get(
        "https://www.google.com/search",
        params={"q": query, "hl": "tr", "gl": "tr", "num": limit},
        headers=HTTP_HEADERS,
        timeout=REQUEST_TIMEOUT,
    )
    response.raise_for_status()
    lowered = response.text.lower()
    google_results: list[dict[str, str]] = []
    if not any(marker in lowered for marker in ["unusual traffic", "/sorry/", "captcha"]):
        google_results = _extract_google_html_results(response.text, limit)
    if google_results:
        return google_results, "Google web aramasi"

    fallback_results = _duckduckgo_search(query, limit)
    if fallback_results:
        return fallback_results, "DuckDuckGo yedek arama (Google otomatik aramayi engelledi)"
    return [], "Google web aramasi"


def format_event_results(
    search_type: str,
    city: str,
    date_range: str,
    query: str,
    results: list[dict[str, str]],
    source: str,
) -> str:
    """Etkinlik arama ciktisini agent'in okuyacagi duz metne cevirir."""
    header = [
        f"{search_type} etkinlik aramasi",
        f"Sehir: {city}",
        f"Tarih araligi: {date_range}",
        f"Kaynak: {source}",
        f"Arama sorgusu: {query}",
    ]

    if not results:
        header.append(
            "Sonuc okunamadi. Google bazen otomatik aramalari engelleyebilir; "
            "daha stabil sonuc icin GOOGLE_SEARCH_API_KEY ve GOOGLE_CSE_ID ekleyin."
        )
        return "\n".join(header)

    lines = header + ["Sonuclar:"]
    for index, item in enumerate(results, start=1):
        lines.append(f"{index}. {item['title']}")
        if item.get("snippet"):
            lines.append(f"   Ozet: {item['snippet']}")
        lines.append(f"   Link: {item['link']}")
    return "\n".join(lines)
