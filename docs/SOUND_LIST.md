# Ses Listesi — Freesound'dan İndirilecek 20 Ses

## Nasıl aranır

1. freesound.org'a giriş yap (indirmek için ücretsiz hesap gerekiyor).
2. Arama yap, sonra sol taraftaki filtrelerden:
   - **License → Creative Commons 0** (sadece bunu seç; CC-BY atıf ister, CC-BY-NC ticari kullanıma kapalı, **paywall'lı uygulamada kullanılamaz**)
   - **Duration → 60 saniye ve üzeri** (2-5 dakika ideal)
   - Sıralama: **Rating** ya da **Downloads**
3. Önizlemeyi kulaklıkla dinle, aşağıdaki kontrol listesine uyuyorsa WAV/FLAC olarak indir.
4. Dosyayı `raw_sounds/<id>.wav` adıyla kaydet (FLAC ise önce `ffmpeg -i x.flac raw_sounds/<id>.wav`).
5. Ses sayfasının URL'sini ve yazar adını `SOUND_LICENSES.md` tablosuna yaz.

## Her ses için genel kontrol listesi

- [ ] Lisans sayfada **CC0** yazıyor
- [ ] En az 60 saniye, ideali 2-5 dakika
- [ ] Ses seviyesi baştan sona **sabit**: ani patlama, kapı çarpması, köpek havlaması, öksürük yok
- [ ] **Anlaşılır konuşma, anons, müzik yok** (hem global hedef hem de lisans/gizlilik riski yüzünden)
- [ ] Mikrofon rüzgarı, el sesi, kayıt cihazı uğultusu yok
- [ ] Stereo ve en az 44.1 kHz (mono kabul edilebilir, stereo daha iyi)
- [ ] Başlangıçta ve sonda fade-in/fade-out yoksa daha iyi (döngü scripti zaten yumuşatıyor)

## Öncelik 1 — Ücretsiz katmandaki 5 ses (önce bunlar)

Bu beşi olmadan uygulamanın ücretsiz deneyimi eksik kalır.

| id | Ne arıyoruz | Arama terimleri | Dikkat |
|---|---|---|---|
| `rain_light` | Hafif, düzenli yağmur; çiseleme ile orta arası | `light rain`, `gentle rain loop`, `soft rain` | Gök gürültüsü ve damla sesi (çatı, oluk) olmasın, düz yağmur dokusu |
| `waves` | Kumsalda sakin dalgalar, ritmi yavaş | `ocean waves beach`, `calm sea waves`, `gentle surf` | Martı, insan sesi, rüzgar uğultusu olmasın |
| `forest` | Gündüz orman ambiyansı: hafif yaprak hışırtısı, uzaktan birkaç kuş | `forest ambience`, `woodland ambience`, `forest day` | Kuşlar arka planda kalsın, tek bir yüksek kuş öne çıkmasın |
| `fireplace` | Çıtırdayan şömine ya da kamp ateşi | `fireplace crackling`, `fire crackle`, `campfire` | Çok sert patlamalar olmasın, düzenli çıtırtı |
| `fan` | Sabit vantilatör/fan uğultusu | `fan noise`, `electric fan`, `room fan hum` | Tıkırtı, motor değişimi yok; tamamen düzgün olmalı |

## Öncelik 2 — Premium sesler (15)

### Su

| id | Ne arıyoruz | Arama terimleri | Dikkat |
|---|---|---|---|
| `rain_heavy` | Yoğun sağanak, dolgun ve sürekli | `heavy rain`, `downpour`, `rain storm` | Gök gürültüsü olmasın (o ayrı katman) |
| `rain_roof` | Çatıya / tente / pencereye vuran yağmur | `rain on roof`, `rain on window`, `rain tin roof` | Damla ritmi düzensiz değil, sürekli olmalı |
| `stream` | Akan dere, küçük çağlayan | `stream water`, `creek`, `brook babbling` | Kuş ve rüzgar arka planda kalsın |

### Doğa

| id | Ne arıyoruz | Arama terimleri | Dikkat |
|---|---|---|---|
| `birds` | Sabah kuş cıvıltısı, çok sayıda uzak kuş | `birds chirping morning`, `dawn chorus`, `birdsong` | Tek yüksek ve tiz bir kuş 1 dakikada sinir bozucu olur, uzak ve dağınık olsun |
| `crickets` | Gece cırcır böceği ve yaz gecesi | `crickets night`, `summer night insects`, `night ambience crickets` | Araba, köpek, insan sesi olmasın |
| `wind` | Hafif ile orta arası rüzgar, uğultulu | `wind ambience`, `soft wind`, `wind howling gentle` | Mikrofona çarpan rüzgar (pıt pıt sesi) olmasın |
| `thunder` | Uzaktan gürleyen gök gürültüsü | `distant thunder`, `rolling thunder`, `thunderstorm distant` | Yakın ve sert çatırtı olmasın; 2+ dakikalık kayıtta birkaç uzak gürleme yeterli. Hafif yağmur içerirse sorun değil |

### Mekan

| id | Ne arıyoruz | Arama terimleri | Dikkat |
|---|---|---|---|
| `cafe` | Kafe uğultusu: fincan, kaşık, uzaktan mırıltı | `cafe ambience`, `coffee shop ambience`, `restaurant walla` | **Anlaşılır konuşma olmamalı**, sadece kalabalık mırıltısı (walla). Arka planda müzik varsa ele |
| `train` | Tren içi: tekerlek ritmi, sabit gürültü | `train interior`, `train ride ambience`, `train cabin` | **Anons ve konuşma olmamalı**, fren/korna yok |
| `airplane` | Uçak kabini, sabit motor uğultusu | `airplane cabin`, `aircraft interior`, `plane cabin noise` | **Anons, "ding" sesi olmamalı** |
| `keyboard` | Sürekli klavye yazma sesi | `keyboard typing`, `mechanical keyboard typing`, `typing ambience` | Uzun duraksamalar olmasın, ritim düzenli |
| `library` | Sessiz oda tonu, ara sıra sayfa çevirme | `library ambience`, `quiet room tone`, `page turning` | Çok sessiz kayıtlar normalize edilince uğultu artar, temiz bir kayıt seç |
| `night_city` | Uzaktan şehir trafiği, gece | `city night ambience`, `distant traffic`, `city at night` | Siren, korna, motosiklet gibi ani sesler olmasın |

### Melodik

| id | Ne arıyoruz | Arama terimleri | Dikkat |
|---|---|---|---|
| `singing_bowl` | Tibet çanağı vuruşu, uzun sönümlü | `singing bowl`, `tibetan bowl`, `meditation bowl` | 60+ saniyelik kayıtta birkaç vuruş olsun, tek vuruşsa sessiz kalan kısım çok uzun olmasın |
| `wind_chimes` | Rüzgar çanı, rastgele ve yumuşak | `wind chimes`, `chimes gentle breeze`, `bamboo chimes` | Sert metalik çınlama yerine yumuşak tonlar; rüzgar uğultusu düşük |

## Bulamazsan

- Arama terimlerini İngilizce eş anlamlılarla değiştir (`ambience` / `ambient` / `atmosphere` / `soundscape`).
- Bir sesi bulamazsan o sesi kataloğdan geçici olarak çıkarabiliriz. Ücretsiz katmandaki 5 ses dışında hiçbiri zorunlu değil.
- Premium kalite için sonradan ücretli bir royalty-free paket alınacak (tasarım kararı). O zaman zayıf kalan sesler değiştirilir.

## Hepsini indirdikten sonra

```bash
for f in raw_sounds/*.wav; do id=$(basename "$f" .wav); scripts/make_loop.sh "$f" "SleepMixer/Resources/Sounds/$id.m4a"; done
xcodegen generate
```

Sonra testleri çalıştır; `everyFileSoundIsBundled` testi eksik dosyaları listeler. Her sesi `afplay` ile iki kez arka arkaya dinleyip döngü noktasında tık olmadığını kontrol et.
