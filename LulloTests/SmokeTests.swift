import Testing
@testable import Lullo

@Suite struct SmokeTests {
    @Test func appModuleLoads() {
        #expect(true)
    }
}
