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
