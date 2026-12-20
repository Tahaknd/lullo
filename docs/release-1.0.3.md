# Lullo 1.0.3 (13)

## Durum

- 2026-12-19: Build 13 yüklendi (VALID) ve 1.0.3 incelemeye gönderildi.
- 2026-12-19 20:22 UTC: 1.0.3 onaylandı ve yayında (ABD, TR, PL mağazalarında doğrulandı).

## İçerik

### Kilitli hazır karışımlarda 30 sn ön dinleme

- **Akış:**
  - Ücretsiz kullanıcı kilitli bir hazır karışıma dokunursa karışım 30 saniye çalar.
  - Süre dolunca ses ve zamanlayıcı durur, ardından paywall açılır (bağlam: `presetPreview`).
- **Sınırlar:**
  - Her karışım oturum başına bir kez dinletilir; ikinci dokunuşta doğrudan paywall açılır (`lockedPreset`).
  - Ön dinleme sırasında karışım kaydedilemez; kaydetme denemesinde paywall açılır.
- **İptal:** Başka bir hazır karışım ya da kayıtlı karışım açılırsa ön dinleme paywall göstermeden iptal olur.
- **Arayüz:** Alt çubukta "Ücretsiz ön dinleme · 0:29" geri sayımı görünür (18 dil).
- **Analitik:** `preset_preview_started` ve `preset_preview_ended` olayları gönderilir (`converted` alanıyla).

### Apple Ads atfı

- Uygulama `enableAdServicesAttributionTokenCollection()` ile AdServices atıf jetonunu topluyor; ATT izni gerekmiyor.
- RevenueCat → Integrations → Apple Search Ads:
  - Basic entegrasyon açık.
  - Advanced entegrasyon (kampanya maliyet verisi) için RevenueCat'te "Sign in with Apple" gerekiyor. Bunu hesap sahibinin yapması lazım.

### Analitik

- Debug build'ler ve testler PostHog'a veri göndermez.
- Debug'da analitiği denemek için: `-LulloAnalytics YES`.

### Mağaza

- **Görsel yazıları:** 23 dilde aranan kelimeleri içerecek şekilde yeniden yazıldı (brown/pink noise, fan, sleep timer, study vb.).
  - Kaynak: `docs/app-store/locales/*.json` → `captions`.
- **Görseller:** 207 görsel yeniden üretildi ve 1.0.3'e yüklendi (iPhone 6.9" × 5, iPad 13" × 4).
  - Hepsinin sırası ve MD5 özeti geri okunarak doğrulandı.
- **Eski set:** en-US'teki eski 6.1" iPhone seti silindi. Küçük iPhone'lar artık 6.9" setini gösteriyor.
- **Yenilikler (What's New):** 23 dilde ön dinleme duyurusu. Geri okunarak doğrulandı.

## Doğrulama

- 41 test geçti. 4'ü yeni `PresetPreviewTests`.
- Simülatör:
  - Kilitli "Gece treni" karışımı ön dinlemeyle çaldı ve geri sayım göründü.
  - 30 sn sonunda paywall açıldı.
- Simülatörde paywall'ın "Error 23" vermesi ayrı bir durum:
  - Sebep: simülatör App Store ürünlerini çekemiyor.
  - Gerçek cihazda ve App Review'da sorun yok.
