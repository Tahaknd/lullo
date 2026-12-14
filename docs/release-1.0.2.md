# Lullo 1.0.2 (12)

Durum (14 Aralık 2026):
- 1.0.1 onaylandı ve yayında (Ready for Sale).
- 1.0.2 (12) incelemeye gönderildi: **Waiting for Review**. Onaydan sonra otomatik yayınlanacak.
- 23 dilin anahtar kelime, alt başlık ve What's New metinleri ASC'den geri okunup JSON'la karşılaştırıldı;
  hepsi eşleşiyor. 212 görsel 1.0.1'den taşındı.

## Neler var
- **Puan isteme akışı** (`Lullo/Review/ReviewPrompt.swift`). Sistem penceresi şu koşullarda gösterilir:
  - En az 3 olumlu an olmuş: tamamlanan uyku zamanlayıcısı ya da kaydedilen miks.
  - İlk açılıştan beri en az 2 gün geçmiş.
  - Bu sürümde daha önce sorulmamış ve son istekten beri en az 120 gün geçmiş.
  - Sorulduğu anlar: miks kaydedildiğinde ya da uygulama tekrar öne geldiğinde (ör. zamanlayıcının
    bittiği gecenin sabahında).
  - Paywall açıkken ve mağaza görüntüsü modunda asla sorulmaz. Her istek PostHog'a `review_prompted`
    olarak yazılır.
- **`PrivacyInfo.xcprivacy`**: takip yok. App Privacy etiketleriyle aynı veri türleri beyan edildi:
  satın alma geçmişi, kullanıcı kimliği, ürün etkileşimi. Hepsi kimliğe bağlı değil. UserDefaults
  gerekçesi CA92.1.
- **Mağaza anahtar kelimeleri** (ASO denetimi, `docs/app-store/aso-audit.md`):
  - Başlıkta zaten geçen kelimeler 8 dilin anahtar kelime alanından çıkarıldı.
  - ja, ko, zh-Hans, zh-Hant ve ar-SA'da anahtar kelime alanı ~95–100 karaktere dolduruldu.
  - ja, ko, zh-Hans ve zh-Hant'ta alt başlıklar genişletildi.
  - en-US'de `asmr` yerine `machine`.
- **What's New**: 23 dilde yenilendi; kısa iyileştirme notu ve puan ricası.

## Yayın adımları (yapıldı)
1. App Store Connect'te 1.0.2 sürümünü aç ve build 12'yi bağla.
2. `docs/app-store/locales/*.json`'dan `keywords`, `subtitle` ve `whats_new` alanlarını 23 dile gir.
   Diğer metinler ve görseller 1.0.1'den taşınır.
3. İncelemeye gönder.
