# Uyku & Odak Sesleri — Uygulama Planı

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Kullanıcının sesleri katmanlayıp kendi miksini yaptığı, gürültüleri gerçek zamanlı üreten, RevenueCat ile hibrit paywall'lı bir iOS uyku/odak sesleri uygulaması (v1).

**Architecture:** SwiftUI + `@Observable`. Tek `AVAudioEngine`: üretilen sesler `AVAudioSourceNode`, kayıtlı sesler `AVAudioPlayerNode` ile çalar. İş kuralları (`FeatureGate`, `SleepTimerState`, üreteçler) UI ve ses motorundan bağımsız, saf Swift olarak yazılır ve TDD ile test edilir. Abonelik `EntitlementService` protokolünün arkasında, RevenueCat sadece gerçek implementasyonda.

**Tech Stack:** Swift 6, SwiftUI, iOS 17+, SwiftData, AVFoundation, MediaPlayer, RevenueCat + RevenueCatUI (SPM), XcodeGen, Swift Testing, ffmpeg (ses hazırlığı).

**Çalışma adı:** `SleepMixer` → uygulama sonradan **Lullo** olarak yeniden adlandırıldı. Bu plandaki `SleepMixer` yolları artık `Lullo/`, `LulloTests/` ve `Lullo.xcodeproj` olarak geçerli.

**Ortak komutlar**
- Proje üret: `xcodegen generate`
- Test: `xcodebuild test -project SleepMixer.xcodeproj -scheme SleepMixer -destination 'platform=iOS Simulator,name=iPhone 16 Pro' -quiet`
- Tek test: yukarıdakine `-only-testing:SleepMixerTests/<SuiteAdı>` ekle

Tüm komutlar repo kökünden (`/Users/knd/Projects/valorant-mobil-app`) çalıştırılır.

---

### Task 0: Repo ve Xcode projesi iskeleti

**Files:**
- Create: `.gitignore`, `project.yml`, `SleepMixer/App/SleepMixerApp.swift`, `SleepMixer/Resources/Info.plist`, `SleepMixerTests/SmokeTests.swift`

**Step 1: git başlat**

```bash
git init
```

**Step 2: `.gitignore`**

```
.DS_Store
*.xcodeproj/
xcuserdata/
DerivedData/
build/
Secrets.xcconfig
```

`.xcodeproj` XcodeGen ile üretildiği için commitlenmez.

**Step 3: `project.yml`**

```yaml
name: SleepMixer
options:
  bundleIdPrefix: com.example
  deploymentTarget:
    iOS: "17.0"
packages:
  RevenueCat:
    url: https://github.com/RevenueCat/purchases-ios-spm
    from: "5.0.0"
settings:
  base:
    SWIFT_VERSION: "6.0"
    DEVELOPMENT_TEAM: ""
targets:
  SleepMixer:
    type: application
    platform: iOS
    sources: [SleepMixer]
    info:
      path: SleepMixer/Resources/Info.plist
      properties:
        UIBackgroundModes: [audio]
        UILaunchScreen: {}
        CFBundleDisplayName: SleepMixer
    configFiles:
      Debug: Config/Secrets.xcconfig
      Release: Config/Secrets.xcconfig
    dependencies:
      - package: RevenueCat
        product: RevenueCat
      - package: RevenueCat
        product: RevenueCatUI
  SleepMixerTests:
    type: bundle.unit-test
    platform: iOS
    sources: [SleepMixerTests]
    dependencies:
      - target: SleepMixer
schemes:
  SleepMixer:
    build:
      targets:
        SleepMixer: all
        SleepMixerTests: [test]
    test:
      targets: [SleepMixerTests]
```

`bundleIdPrefix` ve `DEVELOPMENT_TEAM` kullanıcının kendi değerleriyle değiştirilecek.

**Step 4: Secrets**

`Config/Secrets.xcconfig` (gitignore'da) ve commitlenen `Config/Secrets.example.xcconfig`:

```
REVENUECAT_API_KEY = appl_REPLACE_ME
```

`Info.plist` içine `RevenueCatAPIKey` anahtarı `$(REVENUECAT_API_KEY)` değeriyle eklenir (project.yml `info.properties` altına `RevenueCatAPIKey: $(REVENUECAT_API_KEY)`).

**Step 5: Minimal uygulama**

`SleepMixer/App/SleepMixerApp.swift`:

```swift
import SwiftUI

@main
struct SleepMixerApp: App {
    var body: some Scene {
        WindowGroup {
            Text("SleepMixer")
        }
    }
}
```

**Step 6: Smoke test**

`SleepMixerTests/SmokeTests.swift`:

```swift
import Testing
@testable import SleepMixer

@Suite struct SmokeTests {
    @Test func appModuleLoads() {
        #expect(true)
    }
}
```

**Step 7: Üret ve test et**

Run: `cp Config/Secrets.example.xcconfig Config/Secrets.xcconfig && xcodegen generate && xcodebuild test ...` (ortak komut)
Expected: `** TEST SUCCEEDED **`

**Step 8: Commit**

```bash
git add .gitignore project.yml Config/Secrets.example.xcconfig SleepMixer SleepMixerTests docs
git commit -m "chore: scaffold SleepMixer iOS project"
```

---

### Task 1: Hızlı rastgele sayı üreteci ve beyaz gürültü

Ses thread'inde kilit ve bellek ayırma olmamalı, bu yüzden `SystemRandomNumberGenerator` yerine xorshift kullanılır.

**Files:**
- Create: `SleepMixer/Audio/Generators/Generators.swift`
- Test: `SleepMixerTests/GeneratorTests.swift`

**Step 1: Failing test**

```swift
import Testing
@testable import SleepMixer

@Suite struct GeneratorTests {
    func assertSane<G: SoundGenerator>(_ gen: inout G, samples: Int = 100_000) {
        var sumSq: Double = 0
        for _ in 0..<samples {
            let (l, r) = gen.nextFrame()
            #expect(l.isFinite && r.isFinite)
            #expect(abs(l) <= 1 && abs(r) <= 1)
            sumSq += Double(l * l)
        }
        // Sessiz olmamalı
        #expect(sumSq / Double(samples) > 0.0001)
    }

    @Test func whiteNoiseIsBoundedAndAudible() {
        var g = WhiteNoise(seed: 42)
        assertSane(&g)
    }
}
```

**Step 2: Fail olduğunu gör**

Run: ortak test komutu + `-only-testing:SleepMixerTests/GeneratorTests`
Expected: derleme hatası, `SoundGenerator` / `WhiteNoise` bulunamadı.

**Step 3: Implementasyon**

```swift
import Foundation

/// Ses thread'inde çağrılır: bellek ayırma, kilit, Objective-C yok.
protocol SoundGenerator {
    mutating func nextFrame() -> (Float, Float)
}

struct Xorshift32 {
    private var state: UInt32
    init(seed: UInt32) { state = seed == 0 ? 0x9E3779B9 : seed }

    /// -1...1 aralığında Float
    mutating func nextBipolar() -> Float {
        state ^= state << 13
        state ^= state >> 17
        state ^= state << 5
        return Float(state) / Float(UInt32.max) * 2 - 1
    }
}

struct WhiteNoise: SoundGenerator {
    private var rng: Xorshift32
    init(seed: UInt32 = UInt32.random(in: 1...UInt32.max)) { rng = Xorshift32(seed: seed) }

    mutating func nextFrame() -> (Float, Float) {
        let s = rng.nextBipolar() * 0.5
        return (s, s)
    }
}
```

**Step 4: Geçtiğini gör** — Expected: PASS

**Step 5: Commit**

```bash
git add SleepMixer/Audio/Generators SleepMixerTests/GeneratorTests.swift
git commit -m "feat: add xorshift RNG and white noise generator"
```

---

### Task 2: Pembe ve kahverengi gürültü

**Files:**
- Modify: `SleepMixer/Audio/Generators/Generators.swift`
- Test: `SleepMixerTests/GeneratorTests.swift`

**Step 1: Failing testler** (suite'e ekle)

```swift
@Test func pinkNoiseIsBoundedAndAudible() {
    var g = PinkNoise(seed: 7)
    assertSane(&g)
}

@Test func brownNoiseIsBoundedAndAudible() {
    var g = BrownNoise(seed: 7)
    assertSane(&g)
}

@Test func brownNoiseIsSmootherThanWhite() {
    // Kahverengi gürültüde ardışık örnekler arası fark çok daha küçüktür
    var w = WhiteNoise(seed: 1), b = BrownNoise(seed: 1)
    var dw: Float = 0, db: Float = 0
    var pw = w.nextFrame().0, pb = b.nextFrame().0
    for _ in 0..<10_000 {
        let nw = w.nextFrame().0, nb = b.nextFrame().0
        dw += abs(nw - pw); db += abs(nb - pb)
        pw = nw; pb = nb
    }
    #expect(db < dw / 5)
}
```

**Step 2:** Çalıştır, derleme hatasıyla fail olduğunu gör.

**Step 3: Implementasyon**

```swift
/// Paul Kellet "economy" pembe gürültü filtresi
struct PinkNoise: SoundGenerator {
    private var rng: Xorshift32
    private var b0: Float = 0, b1: Float = 0, b2: Float = 0
    init(seed: UInt32 = UInt32.random(in: 1...UInt32.max)) { rng = Xorshift32(seed: seed) }

    mutating func nextFrame() -> (Float, Float) {
        let white = rng.nextBipolar()
        b0 = 0.99765 * b0 + white * 0.0990460
        b1 = 0.96300 * b1 + white * 0.2965164
        b2 = 0.57000 * b2 + white * 1.0526913
        let pink = (b0 + b1 + b2 + white * 0.1848) * 0.15
        let s = min(max(pink, -1), 1)
        return (s, s)
    }
}

/// Sızıntılı entegratör ile kahverengi (Brownian) gürültü
struct BrownNoise: SoundGenerator {
    private var rng: Xorshift32
    private var last: Float = 0
    init(seed: UInt32 = UInt32.random(in: 1...UInt32.max)) { rng = Xorshift32(seed: seed) }

    mutating func nextFrame() -> (Float, Float) {
        last = (last + 0.02 * rng.nextBipolar()) / 1.02
        let s = min(max(last * 3.5, -1), 1)
        return (s, s)
    }
}
```

**Step 4:** PASS. Pembe gürültü `assertSane`'den geçmezse (sessizlik eşiği) yalnızca `0.15` çarpanını ayarla.

**Step 5: Commit** — `git commit -am "feat: add pink and brown noise generators"`

---

### Task 3: Binaural ton ve ambient pad

**Files:**
- Modify: `SleepMixer/Audio/Generators/Generators.swift`
- Test: `SleepMixerTests/GeneratorTests.swift`

**Step 1: Failing testler**

```swift
@Test func binauralChannelsDiffer() {
    var g = BinauralTone(baseFrequency: 200, beatFrequency: 10, sampleRate: 44_100)
    assertSane(&g)
    var differs = false
    for _ in 0..<44_100 { let (l, r) = g.nextFrame(); if abs(l - r) > 0.01 { differs = true } }
    #expect(differs)
}

@Test func ambientPadIsBoundedAndAudible() {
    var g = AmbientPad(sampleRate: 44_100)
    assertSane(&g)
}
```

**Step 2:** Fail olduğunu gör.

**Step 3: Implementasyon**

```swift
struct BinauralTone: SoundGenerator {
    private var phaseL: Double = 0, phaseR: Double = 0
    private let incL: Double, incR: Double
    init(baseFrequency: Double, beatFrequency: Double, sampleRate: Double) {
        incL = 2 * .pi * baseFrequency / sampleRate
        incR = 2 * .pi * (baseFrequency + beatFrequency) / sampleRate
    }
    mutating func nextFrame() -> (Float, Float) {
        phaseL += incL; if phaseL > 2 * .pi { phaseL -= 2 * .pi }
        phaseR += incR; if phaseR > 2 * .pi { phaseR -= 2 * .pi }
        return (Float(sin(phaseL)) * 0.3, Float(sin(phaseR)) * 0.3)
    }
}

/// Yavaş genlik dalgalanmalı, hafif detune edilmiş sinüslerden oluşan pad (A minör akor)
struct AmbientPad: SoundGenerator {
    private let freqs: [Double] = [110, 110.6, 164.8, 220.4, 261.6]
    private var phases: [Double]
    private var lfoPhase: Double = 0
    private let sampleRate: Double

    init(sampleRate: Double) {
        self.sampleRate = sampleRate
        phases = Array(repeating: 0, count: 5)
    }

    mutating func nextFrame() -> (Float, Float) {
        var l: Double = 0, r: Double = 0
        for i in 0..<freqs.count {
            phases[i] += 2 * .pi * freqs[i] / sampleRate
            if phases[i] > 2 * .pi { phases[i] -= 2 * .pi }
            let s = sin(phases[i])
            // Sesleri stereo alana yay
            let pan = Double(i) / Double(freqs.count - 1)
            l += s * (1 - pan); r += s * pan
        }
        lfoPhase += 2 * .pi * 0.05 / sampleRate
        if lfoPhase > 2 * .pi { lfoPhase -= 2 * .pi }
        let amp = 0.08 * (0.6 + 0.4 * sin(lfoPhase))
        return (Float(l * amp), Float(r * amp))
    }
}
```

Not: `phases` dizisi `init`'te bir kez ayrılır, `nextFrame` içinde yeni bellek ayrılmaz.

**Step 4:** PASS
**Step 5: Commit** — `git commit -am "feat: add binaural tone and ambient pad generators"`

---

### Task 4: Ses kataloğu modeli

**Files:**
- Create: `SleepMixer/Catalog/Sound.swift`, `SleepMixer/Catalog/SoundCatalog.swift`, `SleepMixer/Resources/catalog.json`
- Test: `SleepMixerTests/SoundCatalogTests.swift`

**Step 1: Failing test**

```swift
import Testing
import Foundation
@testable import SleepMixer

@Suite struct SoundCatalogTests {
    let json = """
    [
      {"id":"white","category":"noise","kind":"generated","generator":"white","isPremium":false,"icon":"waveform"},
      {"id":"rain_light","category":"water","kind":"file","fileName":"rain_light.m4a","isPremium":true,"icon":"cloud.rain"}
    ]
    """.data(using: .utf8)!

    @Test func decodesSounds() throws {
        let catalog = try SoundCatalog(data: json)
        #expect(catalog.sounds.count == 2)
        #expect(catalog.sound(id: "white")?.source == .generated(.white))
        #expect(catalog.sound(id: "rain_light")?.source == .file("rain_light.m4a"))
        #expect(catalog.sounds(in: .water).map(\.id) == ["rain_light"])
    }

    @Test func bundledCatalogHasEightFreeSounds() throws {
        let catalog = try SoundCatalog.bundled()
        #expect(catalog.sounds.filter { !$0.isPremium }.count == 8)
        #expect(catalog.sounds.count >= 25)
    }
}
```

**Step 2:** Fail olduğunu gör.

**Step 3: Implementasyon**

`Sound.swift`:

```swift
import Foundation

enum SoundCategory: String, Codable, CaseIterable, Identifiable {
    case noise, water, nature, place, melodic
    var id: String { rawValue }
    var titleKey: LocalizedStringResource {
        switch self {
        case .noise: "category.noise"
        case .water: "category.water"
        case .nature: "category.nature"
        case .place: "category.place"
        case .melodic: "category.melodic"
        }
    }
}

enum GeneratorType: String, Codable {
    case white, pink, brown, binauralAlpha, binauralTheta, ambientPad
}

enum SoundSource: Equatable {
    case generated(GeneratorType)
    case file(String)
}

struct Sound: Identifiable, Equatable, Decodable {
    let id: String
    let category: SoundCategory
    let source: SoundSource
    let isPremium: Bool
    let icon: String

    var nameKey: LocalizedStringResource { LocalizedStringResource(stringLiteral: "sound.\(id)") }

    private enum CodingKeys: String, CodingKey { case id, category, kind, generator, fileName, isPremium, icon }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        category = try c.decode(SoundCategory.self, forKey: .category)
        isPremium = try c.decode(Bool.self, forKey: .isPremium)
        icon = try c.decode(String.self, forKey: .icon)
        switch try c.decode(String.self, forKey: .kind) {
        case "generated": source = .generated(try c.decode(GeneratorType.self, forKey: .generator))
        case "file": source = .file(try c.decode(String.self, forKey: .fileName))
        case let other:
            throw DecodingError.dataCorruptedError(forKey: .kind, in: c, debugDescription: "Unknown kind \(other)")
        }
    }
}
```

`SoundCatalog.swift`:

```swift
import Foundation

struct SoundCatalog {
    let sounds: [Sound]

    init(data: Data) throws {
        sounds = try JSONDecoder().decode([Sound].self, from: data)
    }

    static func bundled(_ bundle: Bundle = .main) throws -> SoundCatalog {
        guard let url = bundle.url(forResource: "catalog", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try SoundCatalog(data: Data(contentsOf: url))
    }

    func sound(id: String) -> Sound? { sounds.first { $0.id == id } }
    func sounds(in category: SoundCategory) -> [Sound] { sounds.filter { $0.category == category } }
}
```

`catalog.json` (8 ücretsiz: white, pink, brown, rain_light, waves, forest, fireplace, fan):

```json
[
  {"id":"white","category":"noise","kind":"generated","generator":"white","isPremium":false,"icon":"waveform"},
  {"id":"pink","category":"noise","kind":"generated","generator":"pink","isPremium":false,"icon":"waveform.path"},
  {"id":"brown","category":"noise","kind":"generated","generator":"brown","isPremium":false,"icon":"waveform.path.ecg"},
  {"id":"binaural_alpha","category":"noise","kind":"generated","generator":"binauralAlpha","isPremium":true,"icon":"brain.head.profile"},
  {"id":"binaural_theta","category":"noise","kind":"generated","generator":"binauralTheta","isPremium":true,"icon":"brain"},
  {"id":"rain_light","category":"water","kind":"file","fileName":"rain_light.m4a","isPremium":false,"icon":"cloud.drizzle"},
  {"id":"rain_heavy","category":"water","kind":"file","fileName":"rain_heavy.m4a","isPremium":true,"icon":"cloud.heavyrain"},
  {"id":"rain_roof","category":"water","kind":"file","fileName":"rain_roof.m4a","isPremium":true,"icon":"house"},
  {"id":"waves","category":"water","kind":"file","fileName":"waves.m4a","isPremium":false,"icon":"water.waves"},
  {"id":"stream","category":"water","kind":"file","fileName":"stream.m4a","isPremium":true,"icon":"drop"},
  {"id":"forest","category":"nature","kind":"file","fileName":"forest.m4a","isPremium":false,"icon":"tree"},
  {"id":"birds","category":"nature","kind":"file","fileName":"birds.m4a","isPremium":true,"icon":"bird"},
  {"id":"crickets","category":"nature","kind":"file","fileName":"crickets.m4a","isPremium":true,"icon":"moon.stars"},
  {"id":"wind","category":"nature","kind":"file","fileName":"wind.m4a","isPremium":true,"icon":"wind"},
  {"id":"thunder","category":"nature","kind":"file","fileName":"thunder.m4a","isPremium":true,"icon":"cloud.bolt"},
  {"id":"fireplace","category":"place","kind":"file","fileName":"fireplace.m4a","isPremium":false,"icon":"flame"},
  {"id":"cafe","category":"place","kind":"file","fileName":"cafe.m4a","isPremium":true,"icon":"cup.and.saucer"},
  {"id":"train","category":"place","kind":"file","fileName":"train.m4a","isPremium":true,"icon":"tram"},
  {"id":"airplane","category":"place","kind":"file","fileName":"airplane.m4a","isPremium":true,"icon":"airplane"},
  {"id":"fan","category":"place","kind":"file","fileName":"fan.m4a","isPremium":false,"icon":"fan"},
  {"id":"keyboard","category":"place","kind":"file","fileName":"keyboard.m4a","isPremium":true,"icon":"keyboard"},
  {"id":"library","category":"place","kind":"file","fileName":"library.m4a","isPremium":true,"icon":"books.vertical"},
  {"id":"night_city","category":"place","kind":"file","fileName":"night_city.m4a","isPremium":true,"icon":"building.2"},
  {"id":"ambient_pad","category":"melodic","kind":"generated","generator":"ambientPad","isPremium":true,"icon":"music.note"},
  {"id":"singing_bowl","category":"melodic","kind":"file","fileName":"singing_bowl.m4a","isPremium":true,"icon":"circle.circle"},
  {"id":"wind_chimes","category":"melodic","kind":"file","fileName":"wind_chimes.m4a","isPremium":true,"icon":"bell"}
]
```

**Step 4:** PASS (test bundle'ı host app'in `Bundle.main`'ini kullanır).
**Step 5: Commit** — `git add -A SleepMixer/Catalog SleepMixer/Resources/catalog.json SleepMixerTests && git commit -m "feat: add sound catalog model and bundled catalog"`

---

### Task 5: FeatureGate (ücretsiz katman kuralları)

**Files:**
- Create: `SleepMixer/Paywall/FeatureGate.swift`
- Test: `SleepMixerTests/FeatureGateTests.swift`

**Step 1: Failing test**

```swift
import Testing
@testable import SleepMixer

@Suite struct FeatureGateTests {
    let free = FeatureGate(isPremium: false)
    let premium = FeatureGate(isPremium: true)

    @Test func freeUserCannotPlayPremiumSound() {
        #expect(free.checkPlay(isPremiumSound: true, activeLayerCount: 0) == .lockedSound)
        #expect(free.checkPlay(isPremiumSound: false, activeLayerCount: 0) == nil)
    }

    @Test func freeUserLimitedToTwoLayers() {
        #expect(free.checkPlay(isPremiumSound: false, activeLayerCount: 1) == nil)
        #expect(free.checkPlay(isPremiumSound: false, activeLayerCount: 2) == .layerLimit)
    }

    @Test func freeUserTimerUpTo30Minutes() {
        #expect(free.checkTimer(minutes: 30) == nil)
        #expect(free.checkTimer(minutes: 60) == .timerLimit)
        #expect(free.checkTimer(minutes: nil) == .timerLimit) // sonsuz
    }

    @Test func freeUserCanSaveOneMix() {
        #expect(free.checkSaveMix(existingCount: 0) == nil)
        #expect(free.checkSaveMix(existingCount: 1) == .mixLimit)
    }

    @Test func freeUserCannotOpenPremiumPreset() {
        #expect(free.checkPreset(isPremiumPreset: true) == .lockedPreset)
    }

    @Test func premiumHasNoLimits() {
        #expect(premium.checkPlay(isPremiumSound: true, activeLayerCount: 20) == nil)
        #expect(premium.checkTimer(minutes: nil) == nil)
        #expect(premium.checkSaveMix(existingCount: 100) == nil)
        #expect(premium.checkPreset(isPremiumPreset: true) == nil)
    }
}
```

**Step 2:** Fail olduğunu gör.

**Step 3: Implementasyon**

```swift
import Foundation

/// Bir kural aşıldığında hangi bağlamda paywall gösterileceği
enum PaywallContext: String, Identifiable, Equatable {
    case onboarding, lockedSound, layerLimit, timerLimit, mixLimit, lockedPreset
    var id: String { rawValue }
}

struct FeatureGate {
    static let freeMaxLayers = 2
    static let freeMaxTimerMinutes = 30
    static let freeMaxMixes = 1

    let isPremium: Bool

    func checkPlay(isPremiumSound: Bool, activeLayerCount: Int) -> PaywallContext? {
        guard !isPremium else { return nil }
        if isPremiumSound { return .lockedSound }
        if activeLayerCount >= Self.freeMaxLayers { return .layerLimit }
        return nil
    }

    /// `minutes == nil` sonsuz demektir
    func checkTimer(minutes: Int?) -> PaywallContext? {
        guard !isPremium else { return nil }
        guard let minutes, minutes <= Self.freeMaxTimerMinutes else { return .timerLimit }
        return nil
    }

    func checkSaveMix(existingCount: Int) -> PaywallContext? {
        guard !isPremium else { return nil }
        return existingCount >= Self.freeMaxMixes ? .mixLimit : nil
    }

    func checkPreset(isPremiumPreset: Bool) -> PaywallContext? {
        guard !isPremium else { return nil }
        return isPremiumPreset ? .lockedPreset : nil
    }
}
```

**Step 4:** PASS
**Step 5: Commit** — `git add -A && git commit -m "feat: add FeatureGate free-tier rules"`

---

### Task 6: Uyku zamanlayıcısı durumu

Zamana bağlı mantık saf bir struct'ta, böylece test için saat beklemek gerekmez.

**Files:**
- Create: `SleepMixer/Timer/SleepTimer.swift`
- Test: `SleepMixerTests/SleepTimerTests.swift`

**Step 1: Failing test**

```swift
import Testing
import Foundation
@testable import SleepMixer

@Suite struct SleepTimerTests {
    let start = Date(timeIntervalSince1970: 0)

    @Test func remainingCountsDown() {
        let s = SleepTimerState(startedAt: start, duration: 600)
        #expect(s.remaining(at: start.addingTimeInterval(100)) == 500)
        #expect(s.remaining(at: start.addingTimeInterval(700)) == 0)
    }

    @Test func fullVolumeUntilLast30Seconds() {
        let s = SleepTimerState(startedAt: start, duration: 600)
        #expect(s.fadeMultiplier(at: start.addingTimeInterval(500)) == 1)
        #expect(s.fadeMultiplier(at: start.addingTimeInterval(585)) == 0.5)
        #expect(s.fadeMultiplier(at: start.addingTimeInterval(600)) == 0)
    }

    @Test func finishesAtDuration() {
        let s = SleepTimerState(startedAt: start, duration: 600)
        #expect(!s.isFinished(at: start.addingTimeInterval(599)))
        #expect(s.isFinished(at: start.addingTimeInterval(600)))
    }
}
```

**Step 2:** Fail olduğunu gör.

**Step 3: Implementasyon**

```swift
import Foundation
import Observation

struct SleepTimerState: Equatable {
    static let fadeDuration: TimeInterval = 30
    let startedAt: Date
    let duration: TimeInterval

    func remaining(at now: Date) -> TimeInterval {
        max(0, duration - now.timeIntervalSince(startedAt))
    }

    func isFinished(at now: Date) -> Bool { remaining(at: now) <= 0 }

    /// 1 = tam ses, 0 = sessiz. Son 30 saniyede doğrusal kısılma.
    func fadeMultiplier(at now: Date) -> Float {
        let r = remaining(at: now)
        return r >= Self.fadeDuration ? 1 : Float(r / Self.fadeDuration)
    }
}

/// Durumu saniyede iki kez kontrol edip ses motoruna fade/durdur komutu verir.
@MainActor @Observable
final class SleepTimer {
    private(set) var state: SleepTimerState?
    private(set) var remaining: TimeInterval = 0
    private var task: Task<Void, Never>?

    var onFade: (Float) -> Void = { _ in }
    var onFinish: () -> Void = {}

    func start(minutes: Int) {
        cancel()
        state = SleepTimerState(startedAt: .now, duration: TimeInterval(minutes * 60))
        task = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let state = self.state else { return }
                let now = Date.now
                self.remaining = state.remaining(at: now)
                self.onFade(state.fadeMultiplier(at: now))
                if state.isFinished(at: now) {
                    self.onFinish()
                    self.cancel()
                    return
                }
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
        state = nil
        remaining = 0
        onFade(1)
    }
}
```

**Step 4:** PASS
**Step 5: Commit** — `git add -A && git commit -m "feat: add sleep timer with fade-out"`

---

### Task 7: Miks modeli ve hazır miksler (SwiftData)

**Files:**
- Create: `SleepMixer/Mixes/Mix.swift`, `SleepMixer/Mixes/PresetMixes.swift`
- Test: `SleepMixerTests/MixTests.swift`

**Step 1: Failing test**

```swift
import Testing
import SwiftData
import Foundation
@testable import SleepMixer

@Suite struct MixTests {
    @MainActor @Test func savesAndLoadsMix() throws {
        let container = try ModelContainer(for: Mix.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let ctx = container.mainContext
        ctx.insert(Mix(name: "Gece", layers: [MixLayer(soundId: "rain_light", volume: 0.7)]))
        try ctx.save()

        let mixes = try ctx.fetch(FetchDescriptor<Mix>())
        #expect(mixes.count == 1)
        #expect(mixes[0].layers == [MixLayer(soundId: "rain_light", volume: 0.7)])
    }

    @Test func presetsReferenceExistingSounds() throws {
        let catalog = try SoundCatalog.bundled()
        for preset in PresetMix.all {
            for layer in preset.layers {
                #expect(catalog.sound(id: layer.soundId) != nil, "\(preset.id) -> \(layer.soundId)")
            }
        }
        #expect(PresetMix.all.count >= 10)
    }

    @Test func freePresetsUseOnlyFreeSounds() throws {
        let catalog = try SoundCatalog.bundled()
        for preset in PresetMix.all where !preset.isPremium {
            #expect(preset.layers.count <= FeatureGate.freeMaxLayers)
            #expect(preset.layers.allSatisfy { catalog.sound(id: $0.soundId)?.isPremium == false })
        }
    }
}
```

**Step 2:** Fail olduğunu gör.

**Step 3: Implementasyon**

`Mix.swift`:

```swift
import Foundation
import SwiftData

struct MixLayer: Codable, Hashable {
    var soundId: String
    var volume: Float
}

@Model
final class Mix {
    var name: String
    var layers: [MixLayer]
    var createdAt: Date

    init(name: String, layers: [MixLayer], createdAt: Date = .now) {
        self.name = name
        self.layers = layers
        self.createdAt = createdAt
    }
}
```

`PresetMixes.swift`:

```swift
import Foundation

struct PresetMix: Identifiable {
    let id: String
    let isPremium: Bool
    let layers: [MixLayer]
    var nameKey: LocalizedStringResource { LocalizedStringResource(stringLiteral: "preset.\(id)") }

    static let all: [PresetMix] = [
        .init(id: "rainy_cabin", isPremium: false, layers: [.init(soundId: "rain_light", volume: 0.8), .init(soundId: "fireplace", volume: 0.5)]),
        .init(id: "deep_focus", isPremium: false, layers: [.init(soundId: "brown", volume: 0.6), .init(soundId: "rain_light", volume: 0.4)]),
        .init(id: "ocean_night", isPremium: false, layers: [.init(soundId: "waves", volume: 0.8), .init(soundId: "pink", volume: 0.2)]),
        .init(id: "night_train", isPremium: true, layers: [.init(soundId: "train", volume: 0.7), .init(soundId: "rain_heavy", volume: 0.3), .init(soundId: "brown", volume: 0.2)]),
        .init(id: "summer_night", isPremium: true, layers: [.init(soundId: "crickets", volume: 0.6), .init(soundId: "wind", volume: 0.3), .init(soundId: "forest", volume: 0.4)]),
        .init(id: "storm", isPremium: true, layers: [.init(soundId: "rain_heavy", volume: 0.8), .init(soundId: "thunder", volume: 0.5), .init(soundId: "wind", volume: 0.4)]),
        .init(id: "coffee_shop", isPremium: true, layers: [.init(soundId: "cafe", volume: 0.7), .init(soundId: "rain_roof", volume: 0.3)]),
        .init(id: "study_hall", isPremium: true, layers: [.init(soundId: "library", volume: 0.6), .init(soundId: "keyboard", volume: 0.3), .init(soundId: "binaural_alpha", volume: 0.2)]),
        .init(id: "meditation", isPremium: true, layers: [.init(soundId: "singing_bowl", volume: 0.5), .init(soundId: "ambient_pad", volume: 0.5), .init(soundId: "stream", volume: 0.3)]),
        .init(id: "red_eye", isPremium: true, layers: [.init(soundId: "airplane", volume: 0.8), .init(soundId: "brown", volume: 0.3)]),
        .init(id: "city_rain", isPremium: true, layers: [.init(soundId: "night_city", volume: 0.5), .init(soundId: "rain_roof", volume: 0.6)]),
        .init(id: "dream", isPremium: true, layers: [.init(soundId: "binaural_theta", volume: 0.3), .init(soundId: "ambient_pad", volume: 0.5), .init(soundId: "wind_chimes", volume: 0.2)]),
    ]
}
```

**Step 4:** PASS
**Step 5: Commit** — `git add -A && git commit -m "feat: add Mix model and preset mixes"`

---

### Task 8: Ses dosyalarını hazırlama (CC0 + lisans kaydı)

Bu task'ın bir kısmı kullanıcı tarafından yapılır (ses dosyalarını seçip indirmek). Kod yazılmaz.

**Files:**
- Create: `scripts/make_loop.sh`, `SleepMixer/Resources/Sounds/` (m4a dosyaları), `SOUND_LICENSES.md`

**Step 1: Kullanıcı** Freesound'da (freesound.org, filtre: License = Creative Commons 0) `catalog.json`'daki 21 dosyalı ses için en az 60 saniyelik, temiz kayıtlar bulur ve `raw_sounds/` klasörüne (gitignore'a ekle) `<id>.wav` adıyla koyar.

**Step 2: Döngü scripti** `scripts/make_loop.sh`:

```bash
#!/usr/bin/env bash
# Kullanım: scripts/make_loop.sh raw_sounds/rain_light.wav SleepMixer/Resources/Sounds/rain_light.m4a
# İlk 3 saniyeyi sona crossfade'ler, böylece dosya kesintisiz döngüye girer.
set -euo pipefail
in="$1"; out="$2"; xf=3
ffmpeg -y -i "$in" -filter_complex \
  "[0]aformat=sample_rates=44100:channel_layouts=stereo,asplit[a][b];\
   [a]atrim=0:${xf},asetpts=PTS-STARTPTS[head];\
   [b]atrim=${xf},asetpts=PTS-STARTPTS[body];\
   [body][head]acrossfade=d=${xf}:c1=tri:c2=tri,loudnorm=I=-20:TP=-2[out]" \
  -map "[out]" -c:a aac -b:a 128k "$out"
```

```bash
chmod +x scripts/make_loop.sh
for f in raw_sounds/*.wav; do id=$(basename "$f" .wav); scripts/make_loop.sh "$f" "SleepMixer/Resources/Sounds/$id.m4a"; done
```

**Step 3: Lisans kaydı** `SOUND_LICENSES.md`: her dosya için tablo satırı `| id | Freesound URL | yazar | CC0 | indirme tarihi |`. Satın alınan premium paket gelince lisans belgesinin konumu da buraya yazılır.

**Step 4: Doğrulama** — Kataloğu dosyalarla karşılaştıran bir test ekle (`SoundCatalogTests`):

```swift
@Test func everyFileSoundIsBundled() throws {
    let catalog = try SoundCatalog.bundled()
    for sound in catalog.sounds {
        if case .file(let name) = sound.source {
            let base = (name as NSString).deletingPathExtension
            #expect(Bundle.main.url(forResource: base, withExtension: "m4a") != nil, "eksik: \(name)")
        }
    }
}
```

Run: test komutu. Expected: PASS (eksik dosya varsa hangisi olduğunu listeler).

**Step 5: Elle dinle** — Birkaç dosyayı `afplay` ile iki kez arka arkaya çal, döngü noktasında tık ya da boşluk olmadığını kontrol et.

**Step 6: Commit** — `git add scripts SOUND_LICENSES.md SleepMixer/Resources/Sounds && git commit -m "feat: add CC0 sound loops and license log"`

---

### Task 9: AudioEngine

Gerçek ses donanımına bağlı olduğu için mantığın test edilebilir kısmı (hangi katmanlar aktif) `MixState`'e ayrılır, motorun kendisi elle test edilir.

**Files:**
- Create: `SleepMixer/Audio/MixState.swift`, `SleepMixer/Audio/AudioEngine.swift`, `SleepMixer/Audio/GeneratorSourceNode.swift`
- Test: `SleepMixerTests/MixStateTests.swift`

**Step 1: Failing test**

```swift
import Testing
@testable import SleepMixer

@Suite struct MixStateTests {
    @Test func togglingAddsAndRemovesLayers() {
        var s = MixState()
        s.toggle("rain_light")
        #expect(s.layers == [MixLayer(soundId: "rain_light", volume: MixState.defaultVolume)])
        s.toggle("rain_light")
        #expect(s.layers.isEmpty)
    }

    @Test func setVolumeClamps() {
        var s = MixState()
        s.toggle("brown")
        s.setVolume(1.5, for: "brown")
        #expect(s.volume(for: "brown") == 1)
    }

    @Test func loadReplacesLayers() {
        var s = MixState()
        s.toggle("white")
        s.load([MixLayer(soundId: "waves", volume: 0.3)])
        #expect(s.layers.map(\.soundId) == ["waves"])
    }
}
```

**Step 2:** Fail olduğunu gör.

**Step 3: `MixState.swift`**

```swift
struct MixState: Equatable {
    static let defaultVolume: Float = 0.6
    private(set) var layers: [MixLayer] = []

    func contains(_ id: String) -> Bool { layers.contains { $0.soundId == id } }
    func volume(for id: String) -> Float? { layers.first { $0.soundId == id }?.volume }

    mutating func toggle(_ id: String) {
        if contains(id) { layers.removeAll { $0.soundId == id } }
        else { layers.append(MixLayer(soundId: id, volume: Self.defaultVolume)) }
    }

    mutating func setVolume(_ v: Float, for id: String) {
        guard let i = layers.firstIndex(where: { $0.soundId == id }) else { return }
        layers[i].volume = min(max(v, 0), 1)
    }

    mutating func load(_ newLayers: [MixLayer]) { layers = newLayers }
    mutating func clear() { layers = [] }
}
```

**Step 4:** PASS

**Step 5: `GeneratorSourceNode.swift`**

```swift
import AVFoundation

/// Üreteci ses thread'inde çalıştıran AVAudioSourceNode fabrikası.
enum GeneratorSourceNode {
    static func make(_ type: GeneratorType, format: AVAudioFormat) -> AVAudioSourceNode {
        let sr = format.sampleRate
        var gen: any SoundGenerator = switch type {
        case .white: WhiteNoise()
        case .pink: PinkNoise()
        case .brown: BrownNoise()
        case .binauralAlpha: BinauralTone(baseFrequency: 200, beatFrequency: 10, sampleRate: sr)
        case .binauralTheta: BinauralTone(baseFrequency: 180, beatFrequency: 6, sampleRate: sr)
        case .ambientPad: AmbientPad(sampleRate: sr)
        }
        return AVAudioSourceNode(format: format) { _, _, frameCount, abl -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(abl)
            for frame in 0..<Int(frameCount) {
                let (l, r) = gen.nextFrame()
                buffers[0].mData?.assumingMemoryBound(to: Float.self)[frame] = l
                if buffers.count > 1 {
                    buffers[1].mData?.assumingMemoryBound(to: Float.self)[frame] = r
                }
            }
            return noErr
        }
    }
}
```

Not: `any SoundGenerator` üzerinden dinamik çağrı ses thread'inde kabul edilebilir maliyette. Profil ölçümü gerekirse her tip için ayrı closure'a geçilebilir.

**Step 6: `AudioEngine.swift`**

```swift
import AVFoundation
import MediaPlayer
import Observation

@MainActor @Observable
final class AudioEngine {
    private(set) var mix = MixState()
    private(set) var isPlaying = false
    var lastError: String?

    private let engine = AVAudioEngine()
    private let catalog: SoundCatalog
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!
    private var nodes: [String: AVAudioNode] = [:]
    private var masterMultiplier: Float = 1

    init(catalog: SoundCatalog) {
        self.catalog = catalog
        engine.mainMixerNode.outputVolume = 1
        observeSession()
        setupRemoteCommands()
    }

    // MARK: Katmanlar

    func toggle(_ id: String) {
        if mix.contains(id) {
            mix.toggle(id)
            removeNode(id)
        } else {
            mix.toggle(id)
            addNode(id)
            if !isPlaying { play() }
        }
        if mix.layers.isEmpty { pause() }
        updateNowPlaying()
    }

    func setVolume(_ v: Float, for id: String) {
        mix.setVolume(v, for: id)
        applyVolume(id)
    }

    func load(_ layers: [MixLayer]) {
        nodes.keys.forEach(removeNode)
        mix.load(layers.filter { catalog.sound(id: $0.soundId) != nil })
        mix.layers.forEach { addNode($0.soundId) }
        play()
    }

    func stopAll() {
        nodes.keys.forEach(removeNode)
        mix.clear()
        pause()
    }

    /// Zamanlayıcı fade'i için tüm katmanlara uygulanan çarpan
    func setMasterMultiplier(_ m: Float) {
        masterMultiplier = m
        mix.layers.forEach { applyVolume($0.soundId) }
    }

    // MARK: Oynatma

    func play() {
        guard !mix.layers.isEmpty else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            if !engine.isRunning { try engine.start() }
            nodes.values.compactMap { $0 as? AVAudioPlayerNode }.forEach { $0.play() }
            isPlaying = true
        } catch {
            // Bir kez yeniden dene
            do { try engine.start(); isPlaying = true }
            catch { lastError = String(localized: "error.audio_start") }
        }
        updateNowPlaying()
    }

    func pause() {
        engine.pause()
        isPlaying = false
        updateNowPlaying()
    }

    func togglePlayPause() { isPlaying ? pause() : play() }

    // MARK: Düğümler

    private func addNode(_ id: String) {
        guard let sound = catalog.sound(id: id), nodes[id] == nil else { return }
        switch sound.source {
        case .generated(let type):
            let node = GeneratorSourceNode.make(type, format: format)
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            nodes[id] = node
        case .file(let name):
            let base = (name as NSString).deletingPathExtension
            guard let url = Bundle.main.url(forResource: base, withExtension: "m4a"),
                  let file = try? AVAudioFile(forReading: url),
                  let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                                frameCapacity: AVAudioFrameCount(file.length)),
                  (try? file.read(into: buffer)) != nil else {
                // Dosya yoksa katmanı sessizce düşür, çökme
                mix.toggle(id)
                return
            }
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: file.processingFormat)
            player.scheduleBuffer(buffer, at: nil, options: .loops)
            if isPlaying { player.play() }
            nodes[id] = player
        }
        // Tık sesini önlemek için sıfırdan yükselt
        (nodes[id] as? AVAudioMixing)?.volume = 0
        ramp(id, to: (mix.volume(for: id) ?? MixState.defaultVolume) * masterMultiplier)
    }

    private func removeNode(_ id: String) {
        guard let node = nodes.removeValue(forKey: id) else { return }
        (node as? AVAudioPlayerNode)?.stop()
        engine.detach(node)
    }

    private func applyVolume(_ id: String) {
        (nodes[id] as? AVAudioMixing)?.volume = (mix.volume(for: id) ?? 0) * masterMultiplier
    }

    /// ~300 ms'de hedefe yükselen basit ses rampası
    private func ramp(_ id: String, to target: Float) {
        Task { @MainActor in
            for step in 1...15 {
                (nodes[id] as? AVAudioMixing)?.volume = target * Float(step) / 15
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
    }

    // MARK: Oturum olayları

    private func observeSession() {
        let nc = NotificationCenter.default
        nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            let optRaw = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            MainActor.assumeIsolated {
                switch type {
                case .began: self?.pause()
                case .ended:
                    if AVAudioSession.InterruptionOptions(rawValue: optRaw).contains(.shouldResume) { self?.play() }
                @unknown default: break
                }
            }
        }
        nc.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  AVAudioSession.RouteChangeReason(rawValue: raw) == .oldDeviceUnavailable else { return }
            MainActor.assumeIsolated { self?.pause() }
        }
    }

    // MARK: Kilit ekranı

    private func setupRemoteCommands() {
        let cc = MPRemoteCommandCenter.shared()
        cc.playCommand.addTarget { [weak self] _ in self?.play(); return .success }
        cc.pauseCommand.addTarget { [weak self] _ in self?.pause(); return .success }
        cc.togglePlayPauseCommand.addTarget { [weak self] _ in self?.togglePlayPause(); return .success }
    }

    var nowPlayingTitle = String(localized: "nowplaying.custom_mix")

    func updateNowPlaying() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = mix.layers.isEmpty ? nil : [
            MPMediaItemPropertyTitle: nowPlayingTitle,
            MPMediaItemPropertyArtist: "SleepMixer",
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
    }
}
```

Not: Swift 6 strict concurrency, `MPRemoteCommandCenter` closure'larında uyarı verirse closure içini `MainActor.assumeIsolated { ... }` ile sar.

**Step 7: Derle** — test komutu, Expected: `** TEST SUCCEEDED **`

**Step 8: Commit** — `git add -A && git commit -m "feat: add AVAudioEngine-based mixer engine"`

---

### Task 10: EntitlementService (RevenueCat)

**Files:**
- Create: `SleepMixer/Paywall/EntitlementService.swift`
- Test: `SleepMixerTests/EntitlementServiceTests.swift`

**Step 1: Failing test** (sahte servisin ve gate entegrasyonunun davranışı)

```swift
import Testing
@testable import SleepMixer

@Suite @MainActor struct EntitlementServiceTests {
    @Test func gateFollowsPremiumState() async throws {
        let svc = MockEntitlementService(isPremium: false)
        #expect(svc.gate.checkPlay(isPremiumSound: true, activeLayerCount: 0) == .lockedSound)
        try await svc.restore()
        #expect(svc.isPremium)
        #expect(svc.gate.checkPlay(isPremiumSound: true, activeLayerCount: 0) == nil)
    }
}
```

**Step 2:** Fail olduğunu gör.

**Step 3: Implementasyon**

```swift
import Foundation
import Observation
import RevenueCat

@MainActor
protocol EntitlementService: AnyObject, Observable {
    var isPremium: Bool { get }
    func refresh() async
    func restore() async throws
}

extension EntitlementService {
    var gate: FeatureGate { FeatureGate(isPremium: isPremium) }
}

@MainActor @Observable
final class RevenueCatEntitlementService: EntitlementService {
    static let entitlementId = "premium"
    private(set) var isPremium = false

    init() {
        let key = Bundle.main.object(forInfoDictionaryKey: "RevenueCatAPIKey") as? String ?? ""
        Purchases.logLevel = .warn
        Purchases.configure(withAPIKey: key)
        Task { await listen() }
    }

    func refresh() async {
        if let info = try? await Purchases.shared.customerInfo() { apply(info) }
    }

    func restore() async throws {
        apply(try await Purchases.shared.restorePurchases())
    }

    /// Satın alma, yenileme ve iptal değişikliklerini dinler. Çevrimdışıyken RevenueCat önbelleği kullanılır.
    private func listen() async {
        for await info in Purchases.shared.customerInfoStream { apply(info) }
    }

    private func apply(_ info: CustomerInfo) {
        isPremium = info.entitlements[Self.entitlementId]?.isActive == true
    }
}

@MainActor @Observable
final class MockEntitlementService: EntitlementService {
    var isPremium: Bool
    init(isPremium: Bool) { self.isPremium = isPremium }
    func refresh() async {}
    func restore() async throws { isPremium = true }
}
```

**Step 4:** PASS
**Step 5: Commit** — `git add -A && git commit -m "feat: add EntitlementService with RevenueCat and mock"`

---

### Task 11: Uygulama bağlamı ve paywall sunumu

**Files:**
- Create: `SleepMixer/App/AppModel.swift`, `SleepMixer/Paywall/PaywallSheet.swift`
- Modify: `SleepMixer/App/SleepMixerApp.swift`

**Step 1: `AppModel.swift`** — bütün servisleri bir arada tutar ve kilitli işlemleri tek yerden yönetir.

```swift
import Foundation
import Observation

@MainActor @Observable
final class AppModel {
    let catalog: SoundCatalog
    let audio: AudioEngine
    let timer = SleepTimer()
    let entitlements: any EntitlementService
    var paywallContext: PaywallContext?

    init(entitlements: any EntitlementService) {
        let catalog = (try? SoundCatalog.bundled()) ?? SoundCatalog(sounds: [])
        self.catalog = catalog
        self.entitlements = entitlements
        audio = AudioEngine(catalog: catalog)
        timer.onFade = { [weak self] m in self?.audio.setMasterMultiplier(m) }
        timer.onFinish = { [weak self] in self?.audio.pause() }
    }

    func tapSound(_ sound: Sound) {
        if audio.mix.contains(sound.id) { audio.toggle(sound.id); return }
        if let ctx = entitlements.gate.checkPlay(isPremiumSound: sound.isPremium,
                                                 activeLayerCount: audio.mix.layers.count) {
            paywallContext = ctx; return
        }
        audio.toggle(sound.id)
    }

    func startTimer(minutes: Int?) {
        if let ctx = entitlements.gate.checkTimer(minutes: minutes) { paywallContext = ctx; return }
        if let minutes { timer.start(minutes: minutes) } else { timer.cancel() }
    }

    func openPreset(_ preset: PresetMix) {
        if let ctx = entitlements.gate.checkPreset(isPremiumPreset: preset.isPremium) { paywallContext = ctx; return }
        audio.nowPlayingTitle = String(localized: preset.nameKey)
        audio.load(preset.layers)
    }
}
```

`SoundCatalog`'a test/yedek amaçlı `init(sounds: [Sound])` ekle.

**Step 2: `PaywallSheet.swift`** — RevenueCat Paywalls, bağlama göre üst başlık.

```swift
import SwiftUI
import RevenueCatUI

struct PaywallSheet: View {
    let context: PaywallContext
    @Environment(\.dismiss) private var dismiss

    var headline: LocalizedStringResource {
        switch context {
        case .onboarding: "paywall.headline.onboarding"
        case .lockedSound: "paywall.headline.locked_sound"
        case .layerLimit: "paywall.headline.layer_limit"
        case .timerLimit: "paywall.headline.timer_limit"
        case .mixLimit: "paywall.headline.mix_limit"
        case .lockedPreset: "paywall.headline.locked_preset"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(headline)
                .font(.headline)
                .multilineTextAlignment(.center)
                .padding()
            // Tasarım, fiyat vurgusu, deneme zaman çizelgesi ve geri yükle/koşullar düğmeleri
            // RevenueCat panelindeki paywall şablonundan gelir; uygulama güncellenmeden değiştirilebilir.
            PaywallView(displayCloseButton: true)
                .onPurchaseCompleted { _ in dismiss() }
                .onRestoreCompleted { _ in dismiss() }
        }
    }
}
```

**Step 3: `SleepMixerApp.swift`**

```swift
import SwiftUI
import SwiftData

@main
struct SleepMixerApp: App {
    @State private var model = AppModel(entitlements: RevenueCatEntitlementService())
    @AppStorage("onboardingDone") private var onboardingDone = false

    var body: some Scene {
        WindowGroup {
            Group {
                if onboardingDone { RootView() } else { OnboardingFlow() }
            }
            .environment(model)
            .sheet(item: $model.paywallContext) { PaywallSheet(context: $0) }
        }
        .modelContainer(for: Mix.self)
    }
}
```

`RootView` ve `OnboardingFlow` sonraki task'larda yazılır; bu adımda derlenmesi için geçici olarak `Text` döndüren stub'lar ekle.

**Step 4: Derle ve testleri çalıştır** — Expected: `** TEST SUCCEEDED **`
**Step 5: Commit** — `git add -A && git commit -m "feat: wire AppModel, paywall sheet and app entry"`

---

### Task 12: Mikser ekranı

**Files:**
- Create: `SleepMixer/Features/Mixer/MixerView.swift`, `SleepMixer/Features/Mixer/SoundCard.swift`, `SleepMixer/Features/Mixer/NowPlayingBar.swift`, `SleepMixer/Features/Timer/TimerSheet.swift`, `SleepMixer/App/RootView.swift`

**Step 1: `SoundCard.swift`**

```swift
import SwiftUI

struct SoundCard: View {
    let sound: Sound
    let isActive: Bool
    let isLocked: Bool
    let volume: Float
    let onTap: () -> Void
    let onVolume: (Float) -> Void

    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: sound.icon)
                    .font(.title)
                    .frame(maxWidth: .infinity, minHeight: 44)
                if isLocked {
                    Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.secondary)
                }
            }
            Text(sound.nameKey).font(.caption).lineLimit(1)
            if isActive {
                Slider(value: Binding(get: { Double(volume) }, set: { onVolume(Float($0)) }))
                    .tint(.white)
            }
        }
        .padding(12)
        .background(isActive ? Color.accentColor.opacity(0.35) : Color.white.opacity(0.06),
                    in: RoundedRectangle(cornerRadius: 16))
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }
}
```

**Step 2: `MixerView.swift`**

```swift
import SwiftUI

struct MixerView: View {
    @Environment(AppModel.self) private var model
    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12)]

    var body: some View {
        ScrollView {
            ForEach(SoundCategory.allCases) { category in
                VStack(alignment: .leading) {
                    Text(category.titleKey).font(.headline).padding(.horizontal)
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(model.catalog.sounds(in: category)) { sound in
                            SoundCard(
                                sound: sound,
                                isActive: model.audio.mix.contains(sound.id),
                                isLocked: sound.isPremium && !model.entitlements.isPremium,
                                volume: model.audio.mix.volume(for: sound.id) ?? 0,
                                onTap: { model.tapSound(sound) },
                                onVolume: { model.audio.setVolume($0, for: sound.id) }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom)
            }
        }
        .safeAreaInset(edge: .bottom) { NowPlayingBar() }
        .navigationTitle(Text("tab.mixer"))
    }
}
```

**Step 3: `NowPlayingBar.swift`** — oynat/durdur, aktif katman sayısı, zamanlayıcı ve kaydet düğmeleri. Kaydet `FeatureGate.checkSaveMix`'i (mevcut `Mix` sayısıyla, `@Query` ile) kontrol eder, izin varsa ad soran bir alert gösterip `modelContext.insert(Mix(...))` yapar. Katman yoksa çubuk gizlenir.

```swift
import SwiftUI
import SwiftData

struct NowPlayingBar: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Query private var mixes: [Mix]
    @State private var showTimer = false
    @State private var showSave = false
    @State private var mixName = ""

    var body: some View {
        if !model.audio.mix.layers.isEmpty {
            HStack(spacing: 20) {
                Button { model.audio.togglePlayPause() } label: {
                    Image(systemName: model.audio.isPlaying ? "pause.fill" : "play.fill").font(.title2)
                }
                Text("nowplaying.layers \(model.audio.mix.layers.count)").font(.subheadline)
                Spacer()
                Button { showTimer = true } label: {
                    if model.timer.state != nil {
                        Text(Duration.seconds(model.timer.remaining), format: .time(pattern: .minuteSecond))
                            .monospacedDigit()
                    } else {
                        Image(systemName: "timer")
                    }
                }
                Button {
                    if let ctx = model.entitlements.gate.checkSaveMix(existingCount: mixes.count) {
                        model.paywallContext = ctx
                    } else { showSave = true }
                } label: { Image(systemName: "square.and.arrow.down") }
            }
            .padding()
            .background(.ultraThinMaterial, in: Capsule())
            .padding(.horizontal)
            .sheet(isPresented: $showTimer) { TimerSheet().presentationDetents([.medium]) }
            .alert(Text("mix.save.title"), isPresented: $showSave) {
                TextField(String(localized: "mix.save.placeholder"), text: $mixName)
                Button(String(localized: "common.save")) {
                    context.insert(Mix(name: mixName.isEmpty ? String(localized: "nowplaying.custom_mix") : mixName,
                                       layers: model.audio.mix.layers))
                    mixName = ""
                }
                Button(String(localized: "common.cancel"), role: .cancel) {}
            }
        }
    }
}
```

**Step 4: `TimerSheet.swift`**

```swift
import SwiftUI

struct TimerSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    private let options: [Int?] = [15, 30, 45, 60, 90, 120, nil]

    var body: some View {
        NavigationStack {
            List {
                ForEach(options, id: \.self) { minutes in
                    Button {
                        model.startTimer(minutes: minutes)
                        dismiss()
                    } label: {
                        HStack {
                            if let minutes { Text("timer.minutes \(minutes)") } else { Text("timer.infinite") }
                            Spacer()
                            if model.entitlements.gate.checkTimer(minutes: minutes) != nil {
                                Image(systemName: "lock.fill").foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                if model.timer.state != nil {
                    Button(role: .destructive) { model.timer.cancel(); dismiss() } label: { Text("timer.cancel") }
                }
            }
            .navigationTitle(Text("timer.title"))
        }
    }
}
```

**Step 5: `RootView.swift`** — üç sekme: Mikser, Miksler, Ayarlar.

```swift
import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { MixerView() }
                .tabItem { Label { Text("tab.mixer") } icon: { Image(systemName: "slider.vertical.3") } }
            NavigationStack { MixesView() }
                .tabItem { Label { Text("tab.mixes") } icon: { Image(systemName: "square.stack") } }
            NavigationStack { SettingsView() }
                .tabItem { Label { Text("tab.settings") } icon: { Image(systemName: "gearshape") } }
        }
        .preferredColorScheme(.dark)
    }
}
```

**Step 6: Simülatörde çalıştır ve elle kontrol et**
- Ücretsiz bir sese dokun → çalıyor ve kaydırıcı çıkıyor
- Kilitli bir sese dokun → paywall "locked sound" başlığıyla açılıyor
- Üçüncü ücretsiz sese dokun → paywall "layer limit" başlığıyla açılıyor
- 60 dk zamanlayıcı → paywall; 15 dk → geri sayım başlıyor

**Step 7: Commit** — `git add -A && git commit -m "feat: add mixer screen, now playing bar and timer sheet"`

---

### Task 13: Miksler ve Ayarlar ekranları

**Files:**
- Create: `SleepMixer/Features/Mixes/MixesView.swift`, `SleepMixer/Features/Settings/SettingsView.swift`

**Step 1: `MixesView.swift`**

```swift
import SwiftUI
import SwiftData

struct MixesView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Query(sort: \Mix.createdAt, order: .reverse) private var mixes: [Mix]

    var body: some View {
        List {
            Section { 
                if mixes.isEmpty { Text("mixes.empty").foregroundStyle(.secondary) }
                ForEach(mixes) { mix in
                    Button(mix.name) {
                        model.audio.nowPlayingTitle = mix.name
                        model.audio.load(mix.layers)
                    }
                }
                .onDelete { idx in idx.map { mixes[$0] }.forEach(context.delete) }
            } header: { Text("mixes.saved") }

            Section {
                ForEach(PresetMix.all) { preset in
                    Button { model.openPreset(preset) } label: {
                        HStack {
                            Text(preset.nameKey)
                            Spacer()
                            if preset.isPremium && !model.entitlements.isPremium {
                                Image(systemName: "lock.fill").foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            } header: { Text("mixes.presets") }
        }
        .navigationTitle(Text("tab.mixes"))
    }
}
```

**Step 2: `SettingsView.swift`** — abonelik yönetimi, geri yükleme, gizlilik ve koşullar.

```swift
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var showManage = false
    @State private var restoreMessage: String?

    var body: some View {
        List {
            Section {
                if model.entitlements.isPremium {
                    Label { Text("settings.premium_active") } icon: { Image(systemName: "checkmark.seal.fill") }
                    Button { showManage = true } label: { Text("settings.manage_subscription") }
                } else {
                    Button { model.paywallContext = .onboarding } label: { Text("settings.go_premium") }
                }
                Button {
                    Task {
                        do { try await model.entitlements.restore(); restoreMessage = String(localized: "settings.restore_ok") }
                        catch { restoreMessage = String(localized: "settings.restore_failed") }
                    }
                } label: { Text("settings.restore") }
            }
            Section {
                Link(destination: URL(string: "https://example.com/privacy")!) { Text("settings.privacy") }
                Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) { Text("settings.terms") }
            }
        }
        .navigationTitle(Text("tab.settings"))
        .manageSubscriptionsSheet(isPresented: $showManage)
        .alert(restoreMessage ?? "", isPresented: Binding(get: { restoreMessage != nil }, set: { if !$0 { restoreMessage = nil } })) {}
    }
}
```

Gizlilik politikası URL'si yayından önce gerçek bir sayfayla değiştirilecek (App Store için zorunlu).

**Step 3: Simülatörde kontrol et** — miks kaydet, Miksler sekmesinde görün, kaydırıp sil, hazır miks aç, kilitli hazır miks paywall açıyor.

**Step 4: Commit** — `git add -A && git commit -m "feat: add mixes and settings screens"`

---

### Task 14: Onboarding akışı

**Files:**
- Create: `SleepMixer/Features/Onboarding/OnboardingFlow.swift`, `SleepMixer/Features/Onboarding/OnboardingRecommender.swift`
- Test: `SleepMixerTests/OnboardingRecommenderTests.swift`

**Step 1: Failing test** — cevaplara göre önerilen miks (ücretsiz miksler arasından, deneme olmadan da çalabilsin diye).

```swift
import Testing
@testable import SleepMixer

@Suite struct OnboardingRecommenderTests {
    @Test func sleepGoalRecommendsRainyCabin() {
        #expect(OnboardingRecommender.preset(for: [.sleep]).id == "rainy_cabin")
    }
    @Test func focusGoalRecommendsDeepFocus() {
        #expect(OnboardingRecommender.preset(for: [.focus]).id == "deep_focus")
    }
    @Test func relaxOrBabyRecommendsOceanNight() {
        #expect(OnboardingRecommender.preset(for: [.relax]).id == "ocean_night")
        #expect(OnboardingRecommender.preset(for: [.baby]).id == "ocean_night")
    }
    @Test func recommendationIsAlwaysFree() {
        for goals in [[Goal.sleep], [.focus], [.relax], [.baby], [.sleep, .focus], []] {
            #expect(!OnboardingRecommender.preset(for: Set(goals)).isPremium)
        }
    }
}
```

**Step 2:** Fail olduğunu gör.

**Step 3: `OnboardingRecommender.swift`**

```swift
enum Goal: String, CaseIterable, Identifiable {
    case sleep, focus, relax, baby
    var id: String { rawValue }
    var icon: String {
        switch self { case .sleep: "moon.zzz"; case .focus: "scope"; case .relax: "leaf"; case .baby: "figure.and.child.holdinghands" }
    }
}

enum OnboardingRecommender {
    static func preset(for goals: Set<Goal>) -> PresetMix {
        let id: String
        if goals.contains(.sleep) { id = "rainy_cabin" }
        else if goals.contains(.focus) { id = "deep_focus" }
        else { id = "ocean_night" }
        return PresetMix.all.first { $0.id == id }!
    }
}
```

**Step 4:** PASS

**Step 5: `OnboardingFlow.swift`** — 4 adım; son adımda önerilen miks çalar, ardından paywall açılır, paywall kapanınca onboarding biter.

```swift
import SwiftUI

struct OnboardingFlow: View {
    @Environment(AppModel.self) private var model
    @AppStorage("onboardingDone") private var onboardingDone = false
    @State private var step = 0
    @State private var goals: Set<Goal> = []
    @State private var showPaywall = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            switch step {
            case 0:
                Text("onboarding.welcome.title").font(.largeTitle.bold()).multilineTextAlignment(.center)
                Text("onboarding.welcome.subtitle").foregroundStyle(.secondary)
            case 1:
                Text("onboarding.goal.title").font(.title.bold())
                ForEach(Goal.allCases) { goal in
                    Button {
                        if goals.contains(goal) { goals.remove(goal) } else { goals.insert(goal) }
                    } label: {
                        Label { Text(LocalizedStringResource(stringLiteral: "goal.\(goal.rawValue)")) } icon: { Image(systemName: goal.icon) }
                            .frame(maxWidth: .infinity).padding()
                            .background(goals.contains(goal) ? Color.accentColor.opacity(0.4) : .white.opacity(0.06),
                                        in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            case 2:
                Text(goals.contains(.focus) && !goals.contains(.sleep)
                     ? "onboarding.question.focus" : "onboarding.question.sleep")
                    .font(.title2.bold()).multilineTextAlignment(.center)
                // Cevap v1'de öneriyi değiştirmez; kullanıcının kendini anlaşılmış hissetmesi için.
                ForEach(["onboarding.answer.low", "onboarding.answer.mid", "onboarding.answer.high"], id: \.self) { key in
                    Button { next() } label: {
                        Text(LocalizedStringResource(stringLiteral: key)).frame(maxWidth: .infinity).padding()
                            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
                    }.buttonStyle(.plain)
                }
            default:
                Text("onboarding.ready.title").font(.title.bold())
                Text(OnboardingRecommender.preset(for: goals).nameKey).font(.title3)
            }
            Spacer()
            if step != 2 {
                Button { next() } label: {
                    Text(step == 3 ? "onboarding.continue_trial" : "onboarding.next")
                        .frame(maxWidth: .infinity).padding()
                }
                .buttonStyle(.borderedProminent)
                .disabled(step == 1 && goals.isEmpty)
            }
        }
        .padding(24)
        .preferredColorScheme(.dark)
        .onAppear { model.audio.load([MixLayer(soundId: "rain_light", volume: 0.4)]) }
        .sheet(isPresented: $showPaywall, onDismiss: { onboardingDone = true }) {
            PaywallSheet(context: .onboarding)
        }
    }

    private func next() {
        if step == 2 {
            let preset = OnboardingRecommender.preset(for: goals)
            model.audio.nowPlayingTitle = String(localized: preset.nameKey)
            model.audio.load(preset.layers)
        }
        if step == 3 { showPaywall = true } else { withAnimation { step += 1 } }
    }
}
```

**Step 6: Simülatörde kontrol et** — uygulamayı sil ve yeniden kur: yağmur sesi hemen çalıyor, hedef seçilmeden ilerlenemiyor, 4. adımda önerilen miks çalıyor, paywall açılıyor, kapatınca mikser ekranı geliyor ve ses kesilmiyor.

**Step 7: Commit** — `git add -A && git commit -m "feat: add onboarding flow with personalized mix and paywall"`

---

### Task 15: Deneme hatırlatma bildirimi

**Files:**
- Create: `SleepMixer/Paywall/TrialReminder.swift`
- Test: `SleepMixerTests/TrialReminderTests.swift`
- Modify: `SleepMixer/Paywall/PaywallSheet.swift`

**Step 1: Failing test**

```swift
import Testing
import Foundation
@testable import SleepMixer

@Suite struct TrialReminderTests {
    @Test func remindsOneDayBeforeTrialEnds() {
        let start = Date(timeIntervalSince1970: 0)
        #expect(TrialReminder.fireDate(trialStart: start, trialDays: 3) == start.addingTimeInterval(2 * 86_400))
    }
}
```

**Step 2:** Fail olduğunu gör.

**Step 3: Implementasyon**

```swift
import Foundation
import UserNotifications

enum TrialReminder {
    static func fireDate(trialStart: Date, trialDays: Int) -> Date {
        trialStart.addingTimeInterval(TimeInterval((trialDays - 1) * 86_400))
    }

    static func schedule(trialStart: Date = .now, trialDays: Int = 3) async {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "reminder.trial.title")
        content.body = String(localized: "reminder.trial.body")
        let interval = fireDate(trialStart: trialStart, trialDays: trialDays).timeIntervalSinceNow
        guard interval > 0 else { return }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: "trial-reminder", content: content, trigger: trigger))
    }
}
```

`PaywallSheet` içinde `.onPurchaseCompleted { _, info in ... }` callback'inde, aktif entitlement'ın `periodType == .trial` olduğu durumda `Task { await TrialReminder.schedule() }` çağır (callback imzası RevenueCatUI sürümüne göre `onPurchaseCompleted { customerInfo in }` olabilir; Xcode'un önerdiği imzayı kullan).

**Step 4:** PASS
**Step 5: Commit** — `git add -A && git commit -m "feat: schedule trial reminder notification"`

---

### Task 16: Yerelleştirme (10 dil)

**Files:**
- Create: `SleepMixer/Resources/Localizable.xcstrings`
- Test: `SleepMixerTests/LocalizationTests.swift`

**Step 1: Failing test** — katalogdaki her ses ve hazır miks için İngilizce metin olmalı.

```swift
import Testing
import Foundation
@testable import SleepMixer

@Suite struct LocalizationTests {
    @Test func everySoundAndPresetHasEnglishName() throws {
        let catalog = try SoundCatalog.bundled()
        let keys = catalog.sounds.map { "sound.\($0.id)" } + PresetMix.all.map { "preset.\($0.id)" }
        for key in keys {
            let value = Bundle.main.localizedString(forKey: key, value: "__missing__", table: nil)
            #expect(value != "__missing__" && value != key, "çeviri yok: \(key)")
        }
    }
}
```

**Step 2:** Fail olduğunu gör.

**Step 3:** Uygulamayı bir kez Xcode'da derle: String Catalog, `Text("...")` ve `LocalizedStringResource` kullanımlarından anahtarları otomatik toplar. Dinamik anahtarlar (`sound.<id>`, `preset.<id>`, `goal.<id>`, `category.*`, `paywall.headline.*`) elle eklenir. Önce İngilizce (kaynak dil), sonra ES, PT-BR, DE, FR, JA, KO, ZH-Hans, TR, AR çevirileri eklenir. Çeviriler Claude ile hazırlanıp anadili konuşan biriyle gözden geçirilmesi önerilir. `project.yml`'de `options.developmentLanguage: en` ve `knownRegions` listesi eklenir.

**Step 4:** PASS
**Step 5: Elle kontrol** — Simülatörde scheme dilini Arapça yap: düzen sağdan sola dönüyor mu, metinler taşıyor mu bak.
**Step 6: Commit** — `git add -A && git commit -m "feat: add string catalog with 10 languages"`

---

### Task 17: StoreKit test yapılandırması ve App Store hazırlığı

Bu task'ın App Store Connect ve RevenueCat panel kısımları kullanıcının hesabında yapılır.

**Files:**
- Create: `SleepMixer/Resources/Products.storekit`
- Modify: `project.yml` (scheme `run.storeKitConfiguration: SleepMixer/Resources/Products.storekit`)

**Step 1: Kullanıcı — App Store Connect**
- Uygulamayı oluştur, abonelik grubu "Premium": `sleepmixer.weekly` (4,99 $), `sleepmixer.yearly` (29,99 $, 3 gün ücretsiz deneme)
- Tek seferlik (non-consumable): `sleepmixer.lifetime` (59,99 $)

**Step 2: Kullanıcı — RevenueCat**
- Proje oluştur, App Store Connect'i bağla, üç ürünü içe aktar
- `premium` entitlement'ını oluştur, üç ürünü ona bağla
- Offering "default": yıllık, haftalık, ömür boyu paketleri
- Paywall şablonu seç (deneme zaman çizelgeli bir şablon), metinleri gir
- iOS API anahtarını `Config/Secrets.xcconfig` dosyasına yaz

**Step 3: StoreKit Configuration** — Xcode → File → New → StoreKit Configuration File, "Sync with App Store Connect" ile ürünleri çek (ya da aynı id'lerle elle tanımla). Scheme'e bağla.

**Step 4: Elle satın alma testi** (simülatör, StoreKit config ile, gerçek para harcanmaz)
- Onboarding paywall'ında yıllık deneme başlat → kilitler açılıyor
- Uygulamayı kapat/aç → premium durumu korunuyor
- Xcode → Debug → StoreKit → Manage Transactions'tan aboneliği iptal et → kilitler geri geliyor
- Geri yükle düğmesi çalışıyor
- Uçak modunda premium kullanıcı tüm sesleri çalabiliyor

**Step 5: Commit** — `git add -A && git commit -m "chore: add StoreKit test configuration"`

---

### Task 18: Gerçek cihaz kontrol listesi ve yayın öncesi

Kod yok, elle doğrulama.

- [ ] Ekran kilitliyken 30+ dakika ses kesintisiz çalıyor
- [ ] Kilit ekranında oynat/durdur çalışıyor
- [ ] Telefon araması / alarm sırasında duruyor, sonra devam ediyor
- [ ] Kulaklık çıkarılınca duruyor
- [ ] Zamanlayıcı sonunda ses yavaşça kısılıp duruyor
- [ ] Döngü noktalarında tık yok (her sesi 2 tur dinle)
- [ ] Ses açma/kapamada tık yok
- [ ] 6+ katmanda CPU kullanımı makul (Xcode → Debug Navigator), cihaz ısınmıyor
- [ ] Gizlilik politikası URL'si gerçek sayfa
- [ ] App Store sayfası 10 dilde, ekran görüntüleri hazır
- [ ] `SOUND_LICENSES.md` eksiksiz
- [ ] App Privacy formunda RevenueCat'in topladığı veriler (satın alma geçmişi, kullanıcı kimliği) beyan edildi

Tümü işaretlenince TestFlight'a yükle.

---

## v1.1 (bu planın dışında)
Widget (son miksi tek dokunuşla başlat), Live Activity (zamanlayıcı geri sayımı), iCloud ile miks senkronu, premium ses paketinin eklenmesi, paywall A/B testleri.
