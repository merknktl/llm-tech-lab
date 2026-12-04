# Gezi plani araci (chain-as-tool): sehir, gun ve ilgi alanlarina gore gunluk rota metni uretir.
# Icinde kisa bir LLM zinciri calisir; hava/etkinlik verisi parametre olarak verilebilir.

from langchain.tools import tool
from langchain_core.output_parsers import StrOutputParser
from langchain_core.prompts import ChatPromptTemplate

_parser = StrOutputParser()

_plan_prompt = ChatPromptTemplate.from_messages(
    [
        (
            "system",
            "Sen deneyimli bir seyahat planlayicisisin. Turkce, net ve uygulanabilir gunluk program yaz. "
            "Uydurma fiyat veya sahte link verme. Hava ve etkinlik bilgisi verildiyse ona uy.",
        ),
        (
            "human",
            "Sehir: {sehir}\n"
            "Gun sayisi: {gun_sayisi}\n"
            "Ilgi alanlari: {ilgi_alanlari}\n"
            "Ek notlar (hava, etkinlik vb.): {ek_bilgi}\n\n"
            "Her gun icin sabah/ogle/aksam bloklariyla kisa bir gezi plani yaz.",
        ),
    ]
)

_plan_chain = None


def _plan_chain_al():
    """LLM zincirini ilk cagrida olusturur (import sirasinda Groq yuklenmez)."""
    global _plan_chain
    if _plan_chain is None:
        from services.llm import get_llm

        _plan_chain = _plan_prompt | get_llm(0.4) | _parser
    return _plan_chain


@tool
def gezi_plani_olustur(
    sehir: str,
    gun_sayisi: str = "3",
    ilgi_alanlari: str = "tarih, yemek, doga",
    ek_bilgi: str = "",
) -> str:
    """
    Verilen sehir ve sure icin gunluk gezi programi (rota) olusturur.
    Parametre: sehir - gidilecek sehir
    Parametre: gun_sayisi - kac gunluk plan (1-14)
    Parametre: ilgi_alanlari - virgulle ayrilmis ilgi alanlari
    Parametre: ek_bilgi - hava durumu veya etkinlik ozeti (opsiyonel)
    """
    try:
        gun = int(float(gun_sayisi.strip()))
    except (TypeError, ValueError):
        gun = 3
    gun = max(1, min(14, gun))

    return _plan_chain_al().invoke(
        {
            "sehir": sehir,
            "gun_sayisi": str(gun),
            "ilgi_alanlari": ilgi_alanlari or "genel gezi",
            "ek_bilgi": ek_bilgi or "(ek bilgi yok)",
        }
    )
