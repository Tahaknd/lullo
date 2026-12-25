# Lullo 1.0.4 (14)

## Durum

- 2026-12-25: Kod hazır. App Store Connect'e yüklenmedi, incelemeye gönderilmedi.
- Göndermeden önce: gerçek cihazda sandbox ile yıllık deneme, satın alma iptali ve geri yükleme denenmeli (simülatör App Store ürünlerini çekemiyor).

## Neden

PostHog (17-24 Aralık): 3 gerçek kullanıcı ödeme ekranını 2-6 saniyede kapattı, hiçbiri satın almaya basmadı. Fiyatlara dokunulmadı.

## İçerik

- **Kilitli seslerde 30 sn ön dinleme:** Süre dolunca yalnızca o ses susar, kullanıcının karışımı çalmaya devam eder. Yeni ön dinleme öncekini kapatır.
- **Onboarding:** "Dinlemeye başla" doğrudan dinletir. İlk teklif 60 sn sonra, uygulama öndeyken bir kez gelir; o sırada başka paywall görüldüyse gelmez.
- **Yeni paywall (uygulama içinde, SwiftUI):**
  - Başlık dokunulan sese / karışıma, sınıra ya da onboarding'de seçilen hedefe göre değişir.
  - Deneme takvimi: bugün, hatırlatma tarihi, ücret tarihi ve tutarı. Yalnızca Apple Hesabı denemeye uygunsa görünür.
  - Yıllık planın aylık karşılığı yazar. Satın alınca dokunulan ses çalmaya başlar.
  - RevenueCat panelindeki paywall yalnızca 1.0.3 ve öncesi için kalır; silinmemeli.
- **Analitik:** `paywall_viewed` artık `subject`, `goal`, `design: native_v1` içerir. Yeni bağlamlar: `soundPreview`, `settings`. Ön dinleme olaylarında `kind` alanı var.

## Tasarımı simülatörde görmek (DEBUG)

`-onboardingDone YES -LulloPaywallDemo soundPreview -AppleLanguages "(tr)"` (örnek fiyatlarla açılır)
