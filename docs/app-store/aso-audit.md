# ASO denetimi — Lullo (iOS), 2026-12-14

Yöntem: `.claude/skills/aso` (coreyhaines31/marketingskills, MIT). Canlı liste App Store sayfasından ve
`itunes.apple.com` aramasından okundu. 1.0.1 metinleri `docs/app-store/locales/*.json`'dan alındı; bunlar
App Store Connect'e girilen metinlerle birebir aynı. Tahmin yok; arama hacmi gibi ücretli araç verisi de yok.

| | |
|---|---|
| App id | 6846312335 · `com.tahaknd.lullo` |
| Canlı sürüm | 1.0 (13 Aralık 2026) · 1.0.1 incelemede |
| Kategori | Health & Fitness |
| Marka seviyesi | Challenger: 0 oy, yeni uygulama. Her karakter kurala göre puanlandı |

## Puan kartı (1.0.1 yayına girdiği haliyle)

| Boyut | Puan | Ana sorun |
|---|---|---|
| Başlık ve alt başlık (%20) | 7/10 | en-US iyi. CJK ve Arapçada alan yarı boş; 8 dilde kelime tekrarı var |
| Açıklama (%15) | 7/10 | Açılış ve yapı iyi, promo kullanılıyor. Sosyal kanıt yok |
| Görseller (%25) | 7/10 | 5 başlıklı, yerelleştirilmiş görsel var. Video yok; rakiplerde 7–9 görsel var |
| Puan ve yorumlar (%20) | 0/10 | 0 oy. **Uygulamada puan isteme kodu yok** |
| Metadata ve güncellik (%10) | 8/10 | 23 dil, güncel. In-app event yok, geliştirici sitesi yok |
| Dönüşüm sinyalleri (%10) | 6/10 | Fiyat ve deneme süresi açık. Sosyal kanıt ve web sitesi yok |
| **Toplam** | **56/100 (C)** | Kaybın 20 puanı oy sayısından geliyor |

Canlıdaki 1.0 bundan daha düşük: tek dil var ve sürüm notu boş. 1.0.1 yayına girince bu ikisi kapanacak.

## İlk 3 hızlı kazanç

### 1. CJK ve Arapça anahtar kelime alanlarını doldur
App Store Connect sınırı 100 *karakter* olarak uyguluyor, bayt değil. Yani Japonca, Korece ve Çince de
100 karakterin tamamını kullanabiliyor. Bu dillerde alanın yarısı boş duruyor:

| Dil | Ad | Alt başlık | Anahtar kelime |
|---|---|---|---|
| zh-Hans | 14/30 | 12/30 | **41/100** |
| ko | 18/30 | 17/30 | **50/100** |
| ja | 17/30 | 14/30 | **56/100** |
| ar-SA | 27/30 | 29/30 | **62/100** |
| zh-Hant | 14/30 | 12/30 | **71/100** |

Bu alanlar ancak yeni bir sürümle değişebiliyor; bir sonraki sürüme girmeli.

### 2. Başlık ve alt başlıktaki kelimeleri anahtar kelime alanından çıkar
Apple her kelimeyi bir kez indeksliyor; tekrar eden kelime alanı boşa harcıyor:

| Dil | Tekrar eden |
|---|---|
| ar-SA | نوم، تركيز |
| de-DE | rauschen |
| es-ES | dormir, ruido |
| fr-FR | dormir, bruit |
| ja | 睡眠 |
| ko | 수면, 백색소음 |
| pt-BR | dormir, ruído |
| zh-Hans | 助眠 |

### 3. en-US: `asmr` → `machine`
**Şu an:** `…,calm,asmr,fan,…` (96/100) · **Önerilen:** `…,calm,machine,fan,…` (99/100).
**Neden:** Lullo'da ASMR içeriği yok. "sound machine" ise kategorinin en yaygın aramalarından biri; 8 rakibin
2'si bu kelimeyi başlıkta kullanıyor.

## Puan ve yorumlar — en büyük kayıp
- Kodda `requestReview` ya da `SKStoreReviewController` yok, yani uygulama hiç puan istemiyor. Puan
  toplamın %20'si ve sıralama sinyali.
- Öneri: olumlu bir anda sor. Örneğin 3. tamamlanan uyku zamanlayıcısından sonra, ya da ilk kaydedilen
  miksten sonra. Apple bunu yılda en fazla 3 kez gösteriyor.
- Rakiplerin oy sayısı 778 ile 390 bin arasında, puanları 4,6–4,8.

## Görseller
- 5 iPhone görseli var, hepsi başlıklı ve 23 dilde yerelleştirilmiş. İlk üçü sırasıyla miksleme, kilit ekranı
  ve zamanlayıcı; ana değer hikâyesini anlatıyorlar. Görsel başlıkları Haziran 2025'ten beri indeksleniyor.
- Video yok. 15–30 saniyelik sessiz bir önizleme dönüşümü %20–40 artırıyor; metin üstüne koyulursa
  sessiz de anlaşılır.
- Rakiplerde 7–9 görsel var. Lullo'ya 6. görsel olarak çevrimdışı çalışma ve hesap gerektirmemeyi
  anlatan bir görsel eklenebilir.

## Rakip karşılaştırması (US)

| Uygulama | Alt başlık | Puan | Oy | Görsel |
|---|---|---|---|---|
| **Lullo: Sleep & Focus Sounds** | White noise, rain & nature mix | – | 0 | 5 |
| White Noise Lite | Sounds to Relax & Sleep Better | 4,8 | 280.886 | 8 |
| BetterSleep: Relax and Sleep | White Noise, Sounds & Tracker | 4,7 | 390.983 | 9 |
| Rain Rain Sleep Sounds | White Noise & Calm Tinnitus | 4,8 | 137.902 | 7 |
| Brown Noise : Sleep Machine | Green, White Sounds Sleep App | 4,6 | 778 | 3 |

Rakiplerin başlık ve alt başlığında geçip bizimkinde geçmeyen kelimeler: relax, calm, brown, study, deep
(bunlar gizli anahtar kelime alanımızda zaten var), **machine, green, tinnitus**. "Green noise" ve
"tinnitus" Lullo'nun ses setinde yok; ses eklenmeden kullanılmamalı.

## Uygulama sırası
1. **Bu hafta, kod tarafı:** puan isteme akışı ve `PrivacyInfo.xcprivacy`. Gizlilik dosyası asolens
   bulgusu: uygulama UserDefaults kullanıyor ama kendi manifest dosyası yok.
2. **Bir sonraki sürümle (1.0.2):** madde 1–3'teki anahtar kelime ve alt başlık düzeltmeleri.
3. **Bu ay:** önizleme videosu, 6. görsel, basit bir web sayfası (geliştirici URL'si ve Universal Links için).
4. **Sonra:** uygulama içi etkinlikler (in-app event), örneğin "Sınav haftası odak miksleri". Etkinlikler
   indeksleniyor ve aramada görünüyor.

## Ölçülemeyenler
Kelime arama hacmi ve zorluğu, sıralama geçmişi, indirme tahmini ve dönüşüm oranı ücretli araç ya da
App Store Connect Analytics verisi gerektiriyor. Rakiplerin gizli anahtar kelime alanı da görülemiyor.
