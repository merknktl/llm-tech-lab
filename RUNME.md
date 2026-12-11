# Gezi Cüzdanı

Flutter uygulamasında üç gezi asistanı var. **Basit** bot anahtar kelimeyle gezi verisinden bağlam bulur. **RAG** botu Chroma indeksinde arama yapar. **Ajan** botu hava durumu ve bütçe gibi araçları kullanır.

## Windows’ta hızlı başlatma

Cursor’da **File → Open Folder** ile içinde `pubspec.yaml` olan **`GeziCuzdani-main`** klasörünü aç. İki terminali de bu klasörden başlat.

### Terminal 1 · Python API

```powershell
& ".\.venv_gezi\Scripts\python.exe" -B ".\integration_api\mobile_chat_api.py"
```

Komutu başındaki `&` ile birlikte kopyala. Yoldaki `.\` öneki, PowerShell’e dosyayı mevcut klasörde aramasını söyler. Bu terminali açık bırak. API’nin açıldığını tarayıcıda [sağlık kontrolü](http://127.0.0.1:8787/health) sayfasından görebilirsin. JSON yanıtı gelirse Python sunucusu isteğe cevap veriyor.

### Terminal 2 · Flutter

```powershell
flutter run -d chrome
```

Uygulama Chrome’da açılınca **Basit**, **RAG** veya **Ajan** botunu seç. İlk deneme için **Basit** bota `merhaba` yaz. Durdurmak için ilgili terminalde **Ctrl+C**’ye bas.

## API anahtarları

Anahtarları `pubspec.yaml` ile aynı klasördeki `.env` dosyasına yaz. Üç chatbot için Groq anahtarını, plan sonrası Gemini önerileri için [Google AI Studio](https://aistudio.google.com/apikey) anahtarını kullan. `.env` dosyası Git tarafından yok sayılır.

```dotenv
GROQ_API_KEY=buraya_kendi_anahtarini_yaz
GEMINI_API_KEY=buraya_google_ai_studio_anahtarini_yaz
```

`.env` dosyasını değiştirdiğinde Python API’yi yeniden başlat. Groq konsolunu kapatabilirsin.

## Bu kopyayla ilgili notlar

- Python komutu mevcut `.venv_gezi` ortamını ve Python 3.12’yi kullanır.
- İlk RAG isteği, Chroma indeksi boşsa Hugging Face verisinden bir indeks oluşturur. Bu işlem sonraki isteklerden daha uzun sürer.
- Gemini anahtarı eksikse veya öneri isteği başarısız olursa uygulama yerel planı ve öneriyi göstermeye devam eder.
