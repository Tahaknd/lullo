# Uyku & Odak Sesleri — Tasarım Dokümanı

Tarih: 2026-12-12
Durum: Onaylandı

## Özet

Global pazara yönelik, paywall'lı bir iOS uyku/odak sesleri uygulaması. Kullanıcı sesleri katmanlayıp kendi miksini yapar. Gürültüler kod içinde gerçek zamanlı üretilir, doğa sesleri kayıtlı döngülerden gelir. Dil bağımlılığı minimum, böylece kültürden bağımsız olarak her pazara açılabilir.

## Kararlar

| Konu | Karar |
|---|---|
| Platform | iOS, Swift, SwiftUI, iOS 17+ (Android v1'de yok) |
| Konsept | Mikser + üretken ses |
| Paywall modeli | Hibrit: onboarding sonunda kapatılabilir paywall + freemium kilitler |
| Ses kaynağı | Başlangıçta CC0 (Freesound), premium için satın alınmış royalty-free paket. Her dosyanın lisansı kayıt altında |
| Ses motoru | AVAudioEngine (AVAudioSourceNode + AVAudioPlayerNode) |
| Abonelik altyapısı | RevenueCat + RevenueCat Paywalls |
| Veri | SwiftData, yerel. Backend ve hesap yok |

## v1 Kapsamı

### Ekranlar
1. **Onboarding (3-4 ekran):** Amaç seçimi (uyku / odak / rahatlama / bebek), tek bir kişisel soru, kişisel miks önerisi (çalarak), ardından paywall.
2. **Mikser (ana ekran):** Kategorilere ayrılmış ses kartı ızgarası. Dokununca ses açılır ve kartta ses seviyesi kaydırıcısı çıkar. Altta çalan miks çubuğu: oynat/durdur, zamanlayıcı, kaydet.
3. **Miksler:** Kullanıcının kayıtlı miksleri + 10-15 hazır miks.
4. **Zamanlayıcı:** 15 / 30 / 60 dk, özel süre, sonsuz. Son 30 saniyede ses yavaşça kısılır.
5. **Ayarlar:** Abonelik yönetimi, satın alımları geri yükleme, gizlilik ve kullanım koşulları.

### Ses kataloğu (~30 ses)
- **Gürültüler (üretilen):** beyaz, pembe, kahverengi gürültü, binaural tonlar
- **Yağmur & su:** hafif yağmur, sağanak, çatıda yağmur, dalga, dere
- **Doğa:** orman, kuşlar, cırcır böceği, rüzgar, gök gürültüsü
- **Mekan:** şömine, kafe, tren, uçak kabini, fan
- **Melodik:** ambient pad (üretilen)

### Ücretsiz / Premium
| Ücretsiz | Premium |
|---|---|
| 8 ses (3 gürültü + 5 temel) | Tüm sesler |
| Aynı anda en fazla 2 ses | Sınırsız katman |
| 30 dk'ya kadar zamanlayıcı | Tüm süreler + sonsuz |
| 1 kayıtlı miks | Sınırsız miks |
| — | Tüm hazır miksler |

### Fiyatlar (başlangıç, A/B test edilecek)
- Haftalık ~4,99 $
- Yıllık ~29,99 $ (3 gün ücretsiz deneme)
- Ömür boyu ~59,99 $ (tek seferlik satın alma)

### Kapsam dışı (v1)
Hesap/backend, Android, uyku takibi, sesli hikayeler, Apple Watch. Widget, Live Activity ve iCloud senkronu v1.1'de.

## Mimari

### Bileşenler
- **`AudioEngine`:** Tek bir `AVAudioEngine`, her ses için ayrı bir kanal.
  - Üretilen sesler: `AVAudioSourceNode` render bloğunda gerçek zamanlı hesaplanır (beyaz: düzgün dağılımlı rastgele; pembe: Paul Kellet filtresi; kahverengi: sızıntılı entegratör; binaural: sol ve sağ kanalda farklı frekanslı sinüs).
  - Kayıtlı sesler: `AVAudioPlayerNode` ile `.loops` seçeneğinde döngü. Dosyaların başı ve sonu önceden crossfade'li hazırlanır.
  - Seviye değişiklikleri ve açma/kapama, tık sesini önlemek için yumuşak geçişle yapılır.
- **`SoundCatalog`:** Uygulamaya gömülü JSON (`id`, `category`, `kind: generated|file`, `generator` / `fileName`, `isPremium`, `nameKey`, `icon`).
- **`MixStore`:** SwiftData `Mix` modeli (`name`, `layers: [soundId: volume]`, `createdAt`). Hazır miksler aynı yapıda, uygulamaya gömülü.
- **`SleepTimer`:** Kalan süreyi yayınlar. Süre dolunca 30 saniyelik fade-out ve durdurma.
- **`EntitlementService`:** RevenueCat'i saran protokol + gerçek ve sahte implementasyon. `isPremium`, `purchase`, `restore`, paywall gösterimi.
- **`FeatureGate`:** Ücretsiz katman kurallarını (katman sayısı, ses kilidi, zamanlayıcı limiti, miks sayısı) tek yerde toplar. Bir kural aşıldığında hangi bağlamda paywall gösterileceğini döner.

### iOS ses entegrasyonu
- Background Modes → Audio. `AVAudioSession` kategorisi `.playback`.
- `MPNowPlayingInfoCenter` + `MPRemoteCommandCenter` ile kilit ekranında oynat/durdur.
- Kesinti bildirimleri: telefon/alarm gelince duraklat, bitince devam et. Kulaklık çıkarılınca (`routeChange`, `oldDeviceUnavailable`) duraklat.

### Hata durumları
- Ses dosyası bulunamazsa o kart devre dışı kalır, uygulama çökmez.
- Ses motoru başlayamazsa bir kez yeniden denenir, olmazsa kullanıcıya uyarı gösterilir.
- İnternet yoksa RevenueCat'in önbelleğindeki son abonelik durumu kullanılır. Uygulama çevrimdışı tam çalışır.

## Onboarding & Paywall

1. Karşılama ekranı (arka planda yumuşak yağmur sesi hemen çalar)
2. Amaç seçimi (birden fazla seçilebilir)
3. Tek bir kişisel soru
4. Kişisel miks çalar
5. Paywall (RevenueCat Paywalls):
   - Yıllık plan + 3 gün deneme öne çıkarılmış, haftalık plan da seçilebilir
   - Deneme zaman çizelgesi (bugün / 2. gün hatırlatma / 3. gün ücretlendirme)
   - Görünür kapatma (X) düğmesi, geri yükle düğmesi, gizlilik ve koşullar bağlantıları
   - Deneme bitmeden 1 gün önce yerel bildirim (izin verilirse)
6. Kapatırsa ücretsiz katman. Kilitli özelliğe dokunulduğunda bağlama özel başlıkla paywall tekrar çıkar.

Ürünler App Store Connect'te tek abonelik grubunda (haftalık + yıllık), ömür boyu ayrı tek seferlik satın alma olarak tanımlanır. Funnel ölçümü için RevenueCat'in kendi analitiği kullanılır.

**Yerelleştirme:** String Catalog ile EN, ES, PT-BR, DE, FR, JA, KO, ZH-Hans, TR, AR. App Store sayfası da aynı dillerde. Arapça için sağdan sola düzen desteklenir.

## Test

- **Birim:** Gürültü üreteçleri (değer aralığı, NaN olmaması), `FeatureGate` kuralları, `SleepTimer`, `MixStore` kaydetme ve yükleme.
- **Sahte `EntitlementService`** ile ücretsiz ve premium akışları.
- **StoreKit Configuration dosyası + Sandbox** ile satın alma akışı.
- **Elle:** Arka planda çalma, kilit ekranı kontrolleri, kesintiler, kulaklık çıkarma. Gerçek cihazda.

## Açık konular
- ~~Uygulama adı~~ → **Lullo** (repo: github.com/Tahaknd/lullo). Ürün id'leri: `lullo.weekly`, `lullo.yearly`, `lullo.lifetime`
- Premium ses paketi seçimi ve bütçesi
- App Store Connect ürün id'leri ve RevenueCat projesi kurulumu (kullanıcının hesabında yapılacak)
