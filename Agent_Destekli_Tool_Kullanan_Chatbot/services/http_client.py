# Tum dis API cagrilarinda kullanilan ortak HTTP basliklari ve zaman asimi.
# Araclarin tek tek User-Agent yazmasini onler.

import ssl

import httpx

HTTP_HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
        "AppleWebKit/537.36 (KHTML, like Gecko) "
        "Chrome/120.0.0.0 Safari/537.36"
    ),
    "Accept-Language": "tr-TR,tr;q=0.9,en-US;q=0.8,en;q=0.7",
}

REQUEST_TIMEOUT = 10


def tls_context() -> ssl.SSLContext:
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    context.load_default_certs()
    return context


def get(url: str, **kwargs) -> httpx.Response:
    return httpx.get(url, verify=tls_context(), follow_redirects=True, **kwargs)
