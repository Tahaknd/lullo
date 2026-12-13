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

## Durum (14 Aralık 2026)
- 1.0 onaylandı ve yayında (Ready for Distribution).
- 1.0.1 (11) incelemeye gönderildi: **Waiting for Review**, onaydan sonra otomatik yayın.
  - 23 yerelleştirmenin metinleri girildi.
  - Her yerelleştirmeye iPhone 6.9" (5) ve iPad 13" (4) görsel yüklendi.
- Türkiye fiyatları planlandı, **15 Aralık 2026**'da devreye girecek (Apple en erken bu tarihe izin verdi):
  - Weekly ₺299,99 → ₺149,99
  - Yearly ₺1.999,99 → ₺999,99
