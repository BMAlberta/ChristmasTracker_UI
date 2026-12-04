//
//  ListItemViewModeResetTests.swift
//  ChristmasTrackerTests
//
//  LST1-5c: `-uiTestResetState` (LiveLaunchStateResetter) clears the item view setting the same way it clears
//  the Dashboard's, and leaves unrelated keys alone. Sign-out does not clear it (a device preference).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("List item view mode reset Tests")
struct ListItemViewModeResetTests {

    private func makeResetter(_ defaults: UserDefaults) -> LiveLaunchStateResetter {
        LiveLaunchStateResetter(keychainWiper: MockKeychainWiper(), cache: NetworkCache(), defaults: defaults)
    }

    @Test("the launch reset returns the item view to detailed", arguments: ListItemViewMode.allCases)
    func resetClearsItemView(mode: ListItemViewMode) async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        UserDefaultsListItemViewModeStore(defaults: isolated.defaults).set(mode)

        await makeResetter(isolated.defaults).resetAll()

        #expect(UserDefaultsListItemViewModeStore(defaults: isolated.defaults).mode == .detailed)
        #expect(isolated.defaults.object(forKey: "list.itemViewMode") == nil)
    }

    @Test("the launch reset clears both the item view and the Dashboard view setting")
    func resetClearsBoth() async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        UserDefaultsListItemViewModeStore(defaults: isolated.defaults).set(.gallery)
        UserDefaultsDashboardViewModeStore(defaults: isolated.defaults).set(.rows)
        isolated.defaults.set("keep", forKey: "unrelated.key")

        await makeResetter(isolated.defaults).resetAll()

        #expect(UserDefaultsListItemViewModeStore(defaults: isolated.defaults).mode == .detailed)
        #expect(UserDefaultsDashboardViewModeStore(defaults: isolated.defaults).mode == .detailed)
        #expect(isolated.defaults.string(forKey: "unrelated.key") == "keep")
    }

    @Test("ending the session keeps the item view")
    func teardownKeepsItemView() async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let store = UserDefaultsListItemViewModeStore(defaults: isolated.defaults)
        store.set(.gallery)
        let manager = SessionManager(initialClearables: [])

        await manager.teardown(reason: .userLogout)

        #expect(UserDefaultsListItemViewModeStore(defaults: isolated.defaults).mode == .gallery)
    }
}
