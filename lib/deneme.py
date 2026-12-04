from datasets import load_dataset
from deep_translator import GoogleTranslator
import json
import ast

ds = load_dataset("5CD-AI/travel-multi-turn-chat-gemini")

translator = GoogleTranslator(source="vi", target="tr")

item = ds["train"][0]

raw_content = ast.literal_eval(item["raw_content"])
questions = json.loads(item["questions"])

print("=" * 60)
print("OTEL BİLGİSİ")
print("=" * 60)

otel_adi = raw_content.get("title")
kategori = raw_content.get("category")
url = raw_content.get("url")

print("Otel adı:", otel_adi)
print("Kategori:", kategori)
print("URL:", url)

print("\n" + "=" * 60)
print("TÜRKÇE KONUŞMA AKIŞI")
print("=" * 60)

for tur, mesaj in questions.items():
    kullanici_vi = mesaj.get("người dùng", "")
    chatbot_vi = mesaj.get("chatbot", "")
    duygu_vi = mesaj.get("cảm xúc", "")
    bilgi_vi = mesaj.get("thông tin người dùng cần truy vấn", "")

    kullanici_tr = translator.translate(kullanici_vi)
    chatbot_tr = translator.translate(chatbot_vi)
    duygu_tr = translator.translate(duygu_vi)
    bilgi_tr = translator.translate(bilgi_vi)

    print(f"\n{tur.upper()}")
    print("-" * 40)
    print("Kullanıcı:", kullanici_tr)
    print("Chatbot:", chatbot_tr)
    print("Duygu:", duygu_tr)
    print("Aranan bilgi:", bilgi_tr)