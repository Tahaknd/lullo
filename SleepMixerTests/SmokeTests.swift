import Testing
@testable import SleepMixer

@Suite struct SmokeTests {
    @Test func appModuleLoads() {
        #expect(true)
    }
}
