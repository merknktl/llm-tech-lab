"""Aynı soru setini beş mimariye sorup ölçer: Basit, RAG, Hibrit RAG, Gelişmiş RAG, Ajan.

Her (bot, soru) için şunlar kaydedilir:
  - süre (saniye, duvar saati)
  - LLM çağrı sayısı ve token (Groq SDK seviyesinde sayılır, tüm botlar için aynı yöntem)
  - kaynak / araç sayısı
  - doğru mu? (sorunun "beklenen" ifadelerinden biri yanıtta geçiyor mu)

Kullanım (proje kökünden):
    python -B scripts/karsilastir.py
    python -B scripts/karsilastir.py --botlar basit rag ajan --bekle 3
    python -B scripts/karsilastir.py --limit 3          # hızlı deneme

Çıktılar: sonuclar/karsilastirma_<zaman>.csv ve sonuclar/karsilastirma_<zaman>.md
"""

from __future__ import annotations

import argparse
import csv
import json
import re
import statistics
import sys
import time
import unicodedata
from dataclasses import dataclass, field
from datetime import datetime
from importlib import import_module
from pathlib import Path
from typing import Callable

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

try:
    from dotenv import load_dotenv

    load_dotenv(ROOT / ".env")
except ImportError:
    pass


# ---------------------------------------------------------------------------
# LLM sayacı: Groq SDK'nın create() metodunu sarar. Basit, RAG ve LangChain
# (ChatGroq) hepsi bu metodu kullandığı için tüm botlar aynı şekilde ölçülür.
# ---------------------------------------------------------------------------
@dataclass
class Sayac:
    cagri: int = 0
    prompt_token: int = 0
    yanit_token: int = 0

    def sifirla(self) -> None:
        self.cagri = self.prompt_token = self.yanit_token = 0

    @property
    def toplam_token(self) -> int:
        return self.prompt_token + self.yanit_token


SAYAC = Sayac()


def groq_sayacini_tak() -> None:
    from groq.resources.chat.completions import Completions

    if getattr(Completions.create, "_sayacli", False):
        return
    orijinal = Completions.create

    def sayacli_create(self, *args, **kwargs):
        yanit = orijinal(self, *args, **kwargs)
        SAYAC.cagri += 1
        usage = getattr(yanit, "usage", None)
        if usage is not None:
            SAYAC.prompt_token += getattr(usage, "prompt_tokens", 0) or 0
            SAYAC.yanit_token += getattr(usage, "completion_tokens", 0) or 0
        return yanit

    sayacli_create._sayacli = True  # type: ignore[attr-defined]
    Completions.create = sayacli_create


# ---------------------------------------------------------------------------
# Botlar: Flask API'nin (integration_api/mobile_chat_api.py) yüklediği gibi
# yüklenir. Her bot kendi klasöründen import edilir ve ortak modül adları
# (utils, travel_veri, config...) botlar arasında karışmasın diye temizlenir.
# Böylece hem klasör başına ayrı dosyalar olan düzende hem de ortak
# travel_veri.py olan düzende çalışır.
# ---------------------------------------------------------------------------
BOT_KLASORLERI = {
    "basit": ("Basit_Chatbot", "gezi_sohbet"),
    "rag": ("RAG_Tabanlı_Chatbot", "rag"),
    "ajan": ("Agent_Destekli_Tool_Kullanan_Chatbot", "tatil_agent"),
}
ORTAK_MODULLER = {
    "gezi_sohbet", "baglam", "travel_veri", "utils",
    "rag", "config", "text_splitter", "belge_yukle",
    "tatil_agent", "groq_env", "tools", "services",
}


def bot_modulunu_yukle(tur: str):
    klasor, modul = BOT_KLASORLERI[tur]
    for ad in tuple(sys.modules):
        if ad.partition(".")[0] in ORTAK_MODULLER:
            sys.modules.pop(ad, None)
    yol = str(ROOT / klasor)
    if yol in sys.path:
        sys.path.remove(yol)
    for diger, _ in BOT_KLASORLERI.values():
        if str(ROOT / diger) in sys.path:
            sys.path.remove(str(ROOT / diger))
    sys.path.insert(0, yol)
    return import_module(modul)


@dataclass
class BotSonucu:
    yanit: str
    kaynak: int
    ek: str = ""


def _basit(m, soru: str) -> BotSonucu:
    yanit, kayitlar = m.tek_cevap(soru, [])
    return BotSonucu(yanit, len(kayitlar), "; ".join(kayitlar))


def _rag_ortak(m, soru: str, **kw) -> BotSonucu:
    s = m.rag_yanit(soru, **kw)
    basliklar = "; ".join(k.get("baslik") or k.get("dosya", "") for k in s["kaynaklar"])
    return BotSonucu(s["yanit"], len(s["kaynaklar"]), f"guven={s['guven']} | {basliklar}")


def _rag(m, soru: str) -> BotSonucu:
    return _rag_ortak(m, soru)


def _hibrit(m, soru: str) -> BotSonucu:
    return _rag_ortak(m, soru, hibrit=True)


def _gelismis(m, soru: str) -> BotSonucu:
    return _rag_ortak(m, soru, gelismis=True)


def _ajan(m, soru: str) -> BotSonucu:
    yanit, debug = m.run_agent(soru)
    return BotSonucu(str(yanit), len(debug.tool_cagrilari), ", ".join(debug.tool_cagrilari))


# anahtar: (görünen ad, hangi bot klasörü, çağrı fonksiyonu)
BOTLAR: dict[str, tuple[str, str, Callable]] = {
    "basit": ("1. Basit", "basit", _basit),
    "rag": ("2. RAG (vektör)", "rag", _rag),
    "hibrit": ("2b. Hibrit RAG", "rag", _hibrit),
    "gelismis": ("2c. Gelişmiş RAG", "rag", _gelismis),
    "ajan": ("3. Ajan", "ajan", _ajan),
}


def isindir(tur: str, m) -> None:
    """Veri ve modeller ölçümden önce yüklensin; ilk sorunun süresi şişmesin."""
    try:
        if tur == "rag":
            m.vektor_arama("otel")  # embedding modelini belleğe alır
            print(f"  ChromaDB: {m.koleksiyon.count()} parça")
        else:
            tv = import_module("travel_veri")
            print(f"  veri seti: {tv.kayit_sayisi()} kayıt")
    except Exception as exc:  # ısınma başarısızsa ölçüm yine de denenir
        print(f"  ısınma atlandı: {exc}")


# ---------------------------------------------------------------------------
# Değerlendirme
# ---------------------------------------------------------------------------
def _norm(metin: str) -> str:
    metin = unicodedata.normalize("NFKC", metin or "").lower()
    return metin.replace("ı", "i").replace("İ", "i")


def dogru_mu(yanit: str, beklenen: list[str]) -> bool:
    y = _norm(yanit)
    for b in beklenen:
        if b.startswith("regex:"):
            if re.search(_norm(b[6:]), y):
                return True
        elif _norm(b) in y:
            return True
    return False


@dataclass
class Satir:
    bot: str
    soru_id: str
    kategori: str
    sure_sn: float
    llm_cagri: int
    token: int
    kaynak: int
    dogru: bool
    hata: str = ""
    ek: str = ""
    yanit: str = field(default="", repr=False)


def calistir(bot_anahtari: str, modul, soru: dict) -> Satir:
    ad, _, fonk = BOTLAR[bot_anahtari]
    SAYAC.sifirla()
    bas = time.perf_counter()
    try:
        s = fonk(modul, soru["soru"])
        hata = ""
    except Exception as exc:  # bir botun hatası tüm ölçümü durdurmasın
        s = BotSonucu("", 0)
        hata = f"{type(exc).__name__}: {exc}"[:300]
    sure = time.perf_counter() - bas
    return Satir(
        bot=ad,
        soru_id=soru["id"],
        kategori=soru["kategori"],
        sure_sn=round(sure, 2),
        llm_cagri=SAYAC.cagri,
        token=SAYAC.toplam_token,
        kaynak=s.kaynak,
        dogru=(not hata) and dogru_mu(s.yanit, soru["beklenen"]),
        hata=hata,
        ek=s.ek,
        yanit=s.yanit,
    )


# ---------------------------------------------------------------------------
# Rapor
# ---------------------------------------------------------------------------
def _ort(degerler: list[float]) -> float:
    return statistics.mean(degerler) if degerler else 0.0


def ozet_tablosu(satirlar: list[Satir], bot_sirasi: list[str]) -> str:
    basliklar = [
        "Bot", "Doğruluk", "Ort. süre (sn)", "Medyan süre (sn)",
        "Ort. LLM çağrısı", "Ort. token", "Kaynak/araç gösterdi", "Hata",
    ]
    out = ["| " + " | ".join(basliklar) + " |", "|" + "---|" * len(basliklar)]
    for ad in bot_sirasi:
        r = [s for s in satirlar if s.bot == ad]
        if not r:
            continue
        basarili = [s for s in r if not s.hata]
        sureler = [s.sure_sn for s in basarili]
        out.append(
            "| " + " | ".join([
                f"**{ad}**",
                f"{sum(s.dogru for s in r)}/{len(r)} (%{100 * sum(s.dogru for s in r) / len(r):.0f})",
                f"{_ort(sureler):.2f}",
                f"{statistics.median(sureler):.2f}" if sureler else "-",
                f"{_ort([s.llm_cagri for s in basarili]):.1f}",
                f"{_ort([s.token for s in basarili]):.0f}",
                f"%{100 * sum(s.kaynak > 0 for s in basarili) / max(len(basarili), 1):.0f}",
                str(len(r) - len(basarili)),
            ]) + " |"
        )
    return "\n".join(out)


def kategori_tablosu(satirlar: list[Satir], bot_sirasi: list[str]) -> str:
    kategoriler = list(dict.fromkeys(s.kategori for s in satirlar))
    botlar = [b for b in bot_sirasi if any(s.bot == b for s in satirlar)]
    out = ["| Soru türü | " + " | ".join(botlar) + " |", "|" + "---|" * (len(botlar) + 1)]
    for k in kategoriler:
        hucreler = []
        for b in botlar:
            r = [s for s in satirlar if s.bot == b and s.kategori == k]
            hucreler.append(f"{sum(s.dogru for s in r)}/{len(r)}" if r else "-")
        out.append(f"| {k} | " + " | ".join(hucreler) + " |")
    return "\n".join(out)


def detay_tablosu(satirlar: list[Satir]) -> str:
    out = [
        "| Soru | Bot | Doğru | Süre | LLM | Token | Kaynak/Araç | Not |",
        "|---|---|---|---|---|---|---|---|",
    ]
    for s in satirlar:
        not_ = (s.hata or s.ek).replace("|", "/").replace("\n", " ")[:90]
        out.append(
            f"| {s.soru_id} | {s.bot} | {'✅' if s.dogru else '❌'} | {s.sure_sn} | "
            f"{s.llm_cagri} | {s.token} | {s.kaynak} | {not_} |"
        )
    return "\n".join(out)


def main() -> None:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--botlar", nargs="+", choices=list(BOTLAR), default=list(BOTLAR))
    p.add_argument("--sorular", default=str(Path(__file__).with_name("karsilastirma_sorulari.json")))
    p.add_argument("--limit", type=int, default=0, help="Sadece ilk N soruyu çalıştır")
    p.add_argument("--bekle", type=float, default=2.0, help="İstekler arası bekleme (Groq hız limiti için)")
    p.add_argument("--cikti", default=str(ROOT / "sonuclar"))
    a = p.parse_args()

    sorular = json.loads(Path(a.sorular).read_text(encoding="utf-8"))
    if a.limit:
        sorular = sorular[: a.limit]

    groq_sayacini_tak()

    # Her bot bir kez yüklenir ve tüm soruları art arda cevaplar.
    sonuc_haritasi: dict[tuple[str, str], Satir] = {}
    toplam = len(sorular) * len(a.botlar)
    n = 0
    yuklu_tur, modul = None, None
    for b in a.botlar:
        ad, tur, _ = BOTLAR[b]
        if tur != yuklu_tur:
            print(f"\n{ad} yükleniyor (ölçüme dahil değil)...")
            try:
                modul = bot_modulunu_yukle(tur)
                isindir(tur, modul)
            except Exception as exc:
                print(f"  YÜKLENEMEDİ: {type(exc).__name__}: {exc}")
                modul = None
            yuklu_tur = tur
        for soru in sorular:
            n += 1
            if modul is None:
                satir = Satir(ad, soru["id"], soru["kategori"], 0.0, 0, 0, 0, False, "bot yüklenemedi")
            else:
                satir = calistir(b, modul, soru)
                time.sleep(a.bekle)
            sonuc_haritasi[(soru["id"], b)] = satir
            durum = "HATA" if satir.hata else ("✓" if satir.dogru else "✗")
            print(f"[{n}/{toplam}] {soru['id']} {satir.bot:<18} {durum:<4} "
                  f"{satir.sure_sn:>6.2f}sn  llm={satir.llm_cagri}  token={satir.token}")
            if satir.hata:
                print(f"         {satir.hata}")

    # Raporda soru sırasına göre diz
    satirlar = [sonuc_haritasi[(q["id"], b)] for q in sorular for b in a.botlar]

    bot_sirasi = [BOTLAR[b][0] for b in a.botlar]
    zaman = datetime.now().strftime("%Y%m%d_%H%M")
    cikti = Path(a.cikti)
    cikti.mkdir(parents=True, exist_ok=True)

    csv_yolu = cikti / f"karsilastirma_{zaman}.csv"
    with csv_yolu.open("w", newline="", encoding="utf-8-sig") as f:
        w = csv.writer(f)
        w.writerow(["bot", "soru_id", "kategori", "sure_sn", "llm_cagri", "token",
                    "kaynak", "dogru", "hata", "ek", "yanit"])
        for s in satirlar:
            w.writerow([s.bot, s.soru_id, s.kategori, s.sure_sn, s.llm_cagri, s.token,
                        s.kaynak, int(s.dogru), s.hata, s.ek, s.yanit])

    ozet = ozet_tablosu(satirlar, bot_sirasi)
    md = (
        f"# Karşılaştırma sonuçları ({datetime.now():%d.%m.%Y %H:%M})\n\n"
        f"{len(sorular)} soru × {len(a.botlar)} bot. "
        "Doğruluk: beklenen ifadenin yanıtta geçmesi.\n\n"
        f"## Özet\n\n{ozet}\n\n"
        f"## Soru türüne göre doğruluk\n\n{kategori_tablosu(satirlar, bot_sirasi)}\n\n"
        f"## Tüm denemeler\n\n{detay_tablosu(satirlar)}\n"
    )
    md_yolu = cikti / f"karsilastirma_{zaman}.md"
    md_yolu.write_text(md, encoding="utf-8")

    print("\n" + ozet + "\n")
    print(f"Ayrıntılı rapor: {md_yolu}\nHam veri:        {csv_yolu}")


if __name__ == "__main__":
    main()
