# Lullo 1.0.1 — iPad, analitik ve 23 mağaza dili

## Neler var
- **Native iPad desteği** (tüm yönler).
- **PostHog analitiği** (EU, anonim). App Privacy etiketleri güncellendi ve yayında.
- **Uygulama 18 dilde:** en, tr, es, pt-BR, de, fr, ja, ko, zh-Hans, ar, + it, nl, ru, zh-Hant, pl, sv, id, th.
- **Paywall 18 dilde.** RevenueCat'te yayınlandı (14 Aralık 2026); uygulama sürümünden bağımsız, 1.0'da da geçerli.
- **Mağaza sayfası 23 yerelleştirme.** Uygulamanın 18 dili ve bölgesel varyantlar:
  - en-GB, en-AU, es-MX, fr-CA, pt-PT.
  - Bölgesel varyantlar o ülkenin yazımını ve ayrı anahtar kelimelerini kullanır.

## Dosyalar
- Mağaza metinleri, her yerelleştirme için bir dosya: `docs/app-store/locales/<ASC-locale>.json`.
  - İçerik: name, subtitle, keywords, promo, description, whats_new, captions.
  - `app_lang`, ekran görüntülerinin hangi uygulama dilinden alınacağını söyler.
- Ham ekran görüntüleri: `Design/screenshots/raw/<dil>/{iphone,ipad}/`.
  - Yeniden çekmek için: `scripts/capture_screenshots.sh [dil ...]`.
  - DEBUG build iki simülatörde kurulu olmalı.
- Mağaza görselleri: `Design/screenshots/store/<ASC-locale>/iphone` (6.9", 5 adet) ve `/ipad` (13", 4 adet).
  - Üretmek için: `python3 scripts/make_store_screenshots.py --locales [locale ...]`.

## 1.0 onaylandıktan sonra
1. App Store Connect → Lullo → iOS App → "+" ile **1.0.1** sürümünü oluştur.
2. **App Information** ve **1.0.1 sürüm sayfası**:
   - Her yerelleştirmeyi ekle.
   - App Information'a ad ve alt başlığı gir.
   - Sürüm sayfasına açıklama, anahtar kelimeler, tanıtım metni ve What's New'i gir.
   - Hepsi `docs/app-store/locales/` içinde (Claude Chrome üzerinden girebilir).
3. Her yerelleştirmeye iPhone 6.9" ve iPad 13" görsellerini yükle.
4. Build olarak **1.0.1 (11)**'i seç, Save → Add for Review → Submit.
5. Aynı dönemde Türkiye fiyatlarını güncelle: Weekly ₺149,99, Yearly ₺999,99 (inceleme sırasında kilitliydi).
