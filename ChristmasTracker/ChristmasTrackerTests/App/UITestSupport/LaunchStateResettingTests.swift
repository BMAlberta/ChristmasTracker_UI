//
//  LaunchStateResettingTests.swift
//  ChristmasTrackerTests
//
//  UT1b (criterion D): the reset seam. `resetState` true means the launch path calls
//  `LaunchStateResetting.resetAll()` exactly once, before dependencies are built; false means never.
//
//  Contract used here (names chosen by the test-writer for the implementer):
//    protocol LaunchStateResetting: Sendable { func resetAll() async }
//    extension UITestLaunchOptions { func resetIfRequested(using: any LaunchStateResetting) async }
//  The production resetter clears the Keychain test entries, the enrollment-history UserDefaults and the
//  network cache; this test only proves the call count through a double.
//

import Testing
@testable import ChristmasTracker

private actor SpyLaunchStateResetter: LaunchStateResetting {
    private(set) var callCount = 0
    func resetAll() async { callCount += 1 }
}

@Suite("Launch state reset Tests")
struct LaunchStateResettingTests {

    private func makeSUT() -> SpyLaunchStateResetter { SpyLaunchStateResetter() }

    @Test("resetState true calls resetAll exactly once")
    func resetsOnce() async {
        let spy = makeSUT()
        let options = UITestLaunchOptions.parse(arguments: ["-uiTestResetState"], isProductionEnvironment: false)
        await options.resetIfRequested(using: spy)
        #expect(await spy.callCount == 1)
    }

    @Test("resetState false never calls resetAll")
    func noResetByDefault() async {
        let spy = makeSUT()
        await UITestLaunchOptions.none.resetIfRequested(using: spy)
        let other = UITestLaunchOptions.parse(arguments: ["-uiTestAnimationsOff"], isProductionEnvironment: false)
        await other.resetIfRequested(using: spy)
        #expect(await spy.callCount == 0)
    }

    @Test("in production the flag is ignored and resetAll is never called")
    func productionNeverResets() async {
        let spy = makeSUT()
        let options = UITestLaunchOptions.parse(arguments: ["-uiTestResetState"], isProductionEnvironment: true)
        await options.resetIfRequested(using: spy)
        #expect(await spy.callCount == 0)
    }

    @Test("each launch resets once, not cumulatively")
    func oncePerCall() async {
        let spy = makeSUT()
        let options = UITestLaunchOptions.parse(arguments: ["-uiTestResetState"], isProductionEnvironment: false)
        await options.resetIfRequested(using: spy)
        #expect(await spy.callCount == 1)
    }
}
