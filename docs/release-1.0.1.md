# Lullo 1.0.1 — iPad desteği

Hazır olanlar (13 Aralık 2026):
- Build **1.0.1 (10)** App Store Connect'e yüklendi (iPhone + iPad, iPad'de tüm yönler).
- iPad 13" mağaza görüntüleri (2064x2752): `Design/screenshots/store-ipad/` (01_mix, 02_timer, 03_mixes).
  Yeniden üretmek için: `python3 scripts/make_store_screenshots.py --ipad` (ham görüntüler `Design/screenshots/raw-ipad/`).

1.0 onaylandıktan sonra:
1. App Store Connect → Lullo → iOS App → "+" ile **1.0.1** sürümünü oluştur.
2. Previews and Screenshots → **iPad 13" Display** → store-ipad'deki 3 görüntüyü yükle.
3. What's New: "Lullo now runs natively on iPad, in portrait and landscape."
4. Build olarak **1.0.1 (10)**'u seç, Save → Add for Review → Submit.
5. Aynı dönemde: Türkiye fiyatları — Weekly ₺149,99, Yearly ₺999,99 (inceleme sırasında kilitliydi).
