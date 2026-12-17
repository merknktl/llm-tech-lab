# Gezi Cüzdanı
## Çalıştırma

PowerShell'de iki terminal açın. İkisinde de `pubspec.yaml` dosyasının bulunduğu proje klasörünü kullanın.

**1. Python API**

```powershell
& ".\.venv_gezi\Scripts\python.exe" -B ".\integration_api\mobile_chat_api.py"
```

Terminal açık kalsın. [Sağlık kontrolü](http://127.0.0.1:8787/health) sayfasında `ok` alanı `true` ise API hazırdır.

**2. Flutter uygulaması**

```powershell
flutter run -d chrome
```

Giriş yaptıktan sonra sohbet menüsünden bir bot seçin.

| Bot | Nasıl çalışır? | Örnek soru |
| --- | --- | --- |
| Basit | Otel adlarında ve şehirlerde anahtar kelime arar. | Bangkok'ta hangi oteller var? |
| RAG | MiniLM ile soruyu bir vektöre dönüştürür. ChromaDB'den benzer metinleri bulur. | Holiday Inn için iptal koşulları neler? |
| Ajan | Soruyu yanıtlamak için bütçe, hava durumu veya otel araması gibi araçlar seçer. | İzmir'de iki kişi için üç gecelik bütçe hesapla. |

**Ajanı ayrı bir web sayfasında açmak için** aşağıdaki komutu çalıştırın ve [yerel sayfayı](http://127.0.0.1:5000/) açın. Bu sayfa Flutter'dan bağımsız çalışır.

```powershell
& ".\.venv_gezi\Scripts\python.exe" -B ".\Agent_Destekli_Tool_Kullanan_Chatbot\web_app.py"
```

## Yerel dosyalar

Üç bot aynı `travel_veri.py` dosyasını kullanır. İlk aramada veri veya model yüklenirken biraz bekleyebilirsiniz.

- `yerel_veri/gezi.arrow` dosyası [gezi veri kümesinin](https://huggingface.co/datasets/5CD-AI/travel-multi-turn-chat-gemini) 34.405 otel kaydını içerir.
- `yerel_veri/all-MiniLM-L6-v2/` klasörü [MiniLM modelini](https://huggingface.co/sentence-transformers/all-MiniLM-L6-v2) ve metin işleme dosyalarını içerir.
- `chroma_db/` klasöründeki hazır RAG indeksinde 1.101 metin parçası bulunur. İndeks boşsa ilk RAG isteği `RAG_Tabanlı_Chatbot/config.py` ayarına göre ilk 60 oteli işler.

Veri araması yerel çalışır. Groq yanıtları, Firebase girişi ve canlı hava durumu gibi hizmetler internet gerektirir.

## Başka bilgisayara taşıma

`.gitignore` dosyasını projeye yükleyin. Bu dosyanın kuralları da GitHub'a eklenir ve clone ile gelir. `yerel_veri/`, `chroma_db/`, sanal ortam ve `.env` yüklenmez. Böylece model, veri, üretilen arama indeksi ve gizli anahtarlar depoya gitmez.

Yeni bilgisayarda Python 3.12 ve Flutter kuruluysa clone sonrası proje klasöründe bu komutları bir kez çalıştırın. İnternet bağlantısı gerekir. Eksik iki dosya indirilir. Toplam indirme yaklaşık 567 MB'tır.

```powershell
py -3.12 -m venv .venv_gezi
& ".\.venv_gezi\Scripts\python.exe" -m pip install -r requirements.txt
& ".\.venv_gezi\Scripts\python.exe" -B ".\scripts\setup_assets.py"
flutter pub get
```

`scripts/setup_assets.py`, Hugging Face'den veri setini ve embedding modelini indirip doğrudan uygulamanın okuduğu `yerel_veri/` içine koyar. RAG'ın vektör indeksi ilk sorguda otomatik hazırlanır. İlk sorgu daha uzun sürebilir.

Proje klasöründe gizli anahtarlar için `.env` dosyası oluşturun ve kendi anahtarınızı ekleyin:

```dotenv
GROQ_API_KEY=kendi_groq_anahtarin
GEMINI_API_KEY=kendi_gemini_anahtarin
```

`GROQ_API_KEY` üç bot için gereklidir. `GEMINI_API_KEY` plan sonrası Gemini önerileri için isteğe bağlıdır. Anahtarları GitHub'a yüklemeyin.

## Test

`flutter test` üç sohbet ekranının mesajı doğru API adresine gönderdiğini ve yanıtı gösterdiğini örnek yanıtlarla sınar. Canlı API anahtarı kullanmaz.
