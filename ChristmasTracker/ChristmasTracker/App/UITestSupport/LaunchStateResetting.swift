//
//  LaunchStateResetting.swift
//  ChristmasTracker
//
//  UT1b: the reset seam for UI test launches (`-uiTestResetState`). The app calls it through
//  `UITestLaunchOptions.resetIfRequested(using:)` before dependencies are built, and only when the
//  options are not `.none` (`parse` returns `.none` in production), so the live resetter is
//  unreachable in a production build.
//

import Foundation

nonisolated protocol LaunchStateResetting: Sendable {
    func resetAll() async
}

/// Clears what the app writes between launches: the Keychain entries, the enrollment-history
/// UserDefaults and the network cache. Reuses the first-launch wiper for the Keychain.
// Not a repository or service: it is a launch-time test seam, so it is not instrumented.
nonisolated struct LiveLaunchStateResetter: LaunchStateResetting {

    private let keychainWiper: any KeychainWiping
    private let cache: NetworkCache

    init(keychainWiper: any KeychainWiping = LiveKeychainWiper(), cache: NetworkCache = .shared) {
        self.keychainWiper = keychainWiper
        self.cache = cache
    }

    /// The synchronous stores run first, before the first suspension, so a caller that starts this
    /// task inline sees them cleared before it continues.
    func resetAll() async {
        resetSynchronousStores()
        await cache.clear()
    }

    private func resetSynchronousStores() {
        // Failures are ignored: a UI test run with a leftover entry fails visibly on its own.
        try? keychainWiper.deleteAllGenericPasswords()
        try? keychainWiper.deleteAllInternetPasswords()
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("enrollment.") {
            defaults.removeObject(forKey: key)
        }
    }
}
