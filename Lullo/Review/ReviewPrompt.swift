import Foundation

/// Ne zaman puan isteneceğine karar veren saf kural. Apple pencereyi yılda en fazla 3 kez gösterir;
/// biz daha da seyrek ve yalnızca uygulamanın işe yaradığı belli olduktan sonra soruyoruz.
struct ReviewPolicy: Codable, Equatable, Sendable {
    static let minMoments = 3      // tamamlanan uyku zamanlayıcısı veya kaydedilen miks
    static let minDays = 2         // ilk açılıştan beri geçen gün
    static let minGapDays = 120    // iki istek arası

    var firstLaunch: Date
    var positiveMoments = 0
    var lastPromptVersion: String?
    var lastPromptDate: Date?

    func isDue(now: Date, version: String) -> Bool {
        guard positiveMoments >= Self.minMoments,
              now.timeIntervalSince(firstLaunch) >= Double(Self.minDays) * 86_400,
              lastPromptVersion != version else { return false }
        if let last = lastPromptDate, now.timeIntervalSince(last) < Double(Self.minGapDays) * 86_400 { return false }
        return true
    }

    mutating func markPrompted(now: Date, version: String) {
        lastPromptVersion = version
        lastPromptDate = now
        positiveMoments = 0
    }
}

/// Kuralı UserDefaults'ta saklar. Olumlu anlar sayılır; pencere ancak kullanıcı uyanıkken
/// (miks kaydettiğinde ya da uygulamayı yeniden açtığında) ve uygun olduğunda istenir.
@MainActor
final class ReviewPrompter {
    private let defaults: UserDefaults
    private let key = "reviewPolicy"
    private let now: () -> Date
    let version: String
    private(set) var policy: ReviewPolicy

    init(defaults: UserDefaults = .standard,
         version: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0",
         now: @escaping () -> Date = { .now }) {
        self.defaults = defaults
        self.version = version
        self.now = now
        if let data = defaults.data(forKey: key), let saved = try? JSONDecoder().decode(ReviewPolicy.self, from: data) {
            policy = saved
        } else {
            policy = ReviewPolicy(firstLaunch: now())
        }
        save()
    }

    func recordPositiveMoment() {
        policy.positiveMoments += 1
        save()
    }

    /// Uygunsa isteği "kullanıldı" olarak işaretler ve true döner; çağıran pencereyi gösterir.
    func consumeIfDue() -> Bool {
        guard policy.isDue(now: now(), version: version) else { return false }
        policy.markPrompted(now: now(), version: version)
        save()
        return true
    }

    private func save() {
        if let data = try? JSONEncoder().encode(policy) { defaults.set(data, forKey: key) }
    }
}
