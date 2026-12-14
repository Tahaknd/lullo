import Testing
import Foundation
@testable import Lullo

@Suite struct ReviewPolicyTests {
    let start = Date(timeIntervalSince1970: 1_000_000)
    let day: TimeInterval = 86_400

    @Test func needsThreeMomentsAndTwoDays() {
        var p = ReviewPolicy(firstLaunch: start)
        p.positiveMoments = 3
        #expect(!p.isDue(now: start.addingTimeInterval(day), version: "1.0.2"))
        #expect(p.isDue(now: start.addingTimeInterval(2 * day), version: "1.0.2"))
        p.positiveMoments = 2
        #expect(!p.isDue(now: start.addingTimeInterval(10 * day), version: "1.0.2"))
    }

    @Test func asksOncePerVersionAndWaitsBetweenAsks() {
        var p = ReviewPolicy(firstLaunch: start, positiveMoments: 5)
        let first = start.addingTimeInterval(3 * day)
        p.markPrompted(now: first, version: "1.0.2")
        p.positiveMoments = 5
        #expect(!p.isDue(now: first.addingTimeInterval(200 * day), version: "1.0.2"))   // same version
        #expect(!p.isDue(now: first.addingTimeInterval(30 * day), version: "1.1"))      // too soon
        #expect(p.isDue(now: first.addingTimeInterval(121 * day), version: "1.1"))
    }
}

@Suite @MainActor struct ReviewPrompterTests {
    func freshDefaults() -> UserDefaults {
        let name = "review-tests-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func persistsAndConsumesOnce() {
        let defaults = freshDefaults()
        var clock = Date(timeIntervalSince1970: 1_000_000)
        let a = ReviewPrompter(defaults: defaults, version: "1.0.2", now: { clock })
        a.recordPositiveMoment(); a.recordPositiveMoment(); a.recordPositiveMoment()
        #expect(!a.consumeIfDue())                       // day 0

        clock = clock.addingTimeInterval(3 * 86_400)
        let b = ReviewPrompter(defaults: defaults, version: "1.0.2", now: { clock })   // reloaded from disk
        #expect(b.policy.positiveMoments == 3)
        #expect(b.consumeIfDue())
        #expect(!b.consumeIfDue())
    }

    @Test func savingMixesRequestsReviewWhenDueButNotOverPaywall() {
        let defaults = freshDefaults()
        var clock = Date(timeIntervalSince1970: 1_000_000)
        let reviews = ReviewPrompter(defaults: defaults, version: "1.0.2", now: { clock })
        let model = AppModel(entitlements: MockEntitlementService(isPremium: true), reviews: reviews)
        clock = clock.addingTimeInterval(3 * 86_400)

        model.mixSaved(layerCount: 2)
        model.mixSaved(layerCount: 2)
        #expect(!model.reviewRequested)

        model.paywallContext = .lockedSound
        model.mixSaved(layerCount: 2)
        #expect(!model.reviewRequested)                  // never over the paywall

        model.paywallContext = nil
        model.requestReviewIfDue()
        #expect(model.reviewRequested)
    }
}
