//
//  DashboardSessionHygieneTests.swift
//  ChristmasTrackerTests
//
//  DSH-2: what ending the session and `-uiTestResetState` do to the dashboard's device-local stores.
//    - Sign-out (SessionManager.teardown) clears the person hue store (identities do not carry over
//      to the next account) but NOT the view mode (a device preference).
//    - LiveLaunchStateResetter (-uiTestResetState) clears both.
//
//  Contract used here (implementer must provide):
//    PersistedPersonHueAssigner conforms to SessionClearable (clearForSession() calls clear()), and is
//      registered in production at the SessionManager registration point: makeProductionClearables in
//      Features/Authentication/Services/SessionClearable.swift (append it; ChristmasTrackerApp.swift
//      builds the list at the "production clearables" call site).
//    UserDefaultsDashboardViewModeStore is NOT a SessionClearable.
//    LiveLaunchStateResetter.init gains a trailing `defaults: UserDefaults = .standard` parameter
//      (today it hardcodes UserDefaults.standard), and resetAll() clears the hue keys and the view
//      mode key in that defaults, besides the existing "enrollment." keys.
//  The production registration itself cannot be unit tested without constructing every service; the
//  acceptance reviewer should check the makeProductionClearables diff.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard session hygiene Tests")
struct DashboardSessionHygieneTests {

    // MARK: - Sign-out

    @Test("ending the session clears the hue store", arguments: [TeardownReason.userLogout, .sessionExpired, .forcedUpdate, .lockFallback])
    func teardownClearsHues(reason: TeardownReason) async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let assigner = PersistedPersonHueAssigner(defaults: isolated.defaults)
        for index in 0..<3 { _ = assigner.hue(forPersonID: "p-\(index)") }
        let manager = SessionManager(initialClearables: [assigner])

        await manager.teardown(reason: reason)

        let next = PersistedPersonHueAssigner(defaults: isolated.defaults)
        #expect(next.hue(forPersonID: "someone-new") == PersonHue.assignmentOrder[0])
        #expect(next.hue(forPersonID: "p-2") == PersonHue.assignmentOrder[1])
    }

    @Test("clearForSession on the hue store clears it directly")
    func clearForSessionClears() async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let assigner = PersistedPersonHueAssigner(defaults: isolated.defaults)
        _ = assigner.hue(forPersonID: "a")
        _ = assigner.hue(forPersonID: "b")
        let clearable: any SessionClearable = assigner
        try await clearable.clearForSession()
        #expect(assigner.hue(forPersonID: "c") == PersonHue.assignmentOrder[0])
    }

    @Test("ending the session does not clear the view mode")
    func teardownKeepsViewMode() async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let assigner = PersistedPersonHueAssigner(defaults: isolated.defaults)
        let modeStore = UserDefaultsDashboardViewModeStore(defaults: isolated.defaults)
        _ = assigner.hue(forPersonID: "p")
        modeStore.set(.rows)
        let manager = SessionManager(initialClearables: [assigner])

        await manager.teardown(reason: .userLogout)

        #expect(UserDefaultsDashboardViewModeStore(defaults: isolated.defaults).mode == .rows)
    }

    @Test("the view mode store is not a session clearable")
    func viewModeStoreIsNotClearable() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let store: Any = UserDefaultsDashboardViewModeStore(defaults: isolated.defaults)
        #expect((store as? any SessionClearable) == nil)
    }

    // MARK: - -uiTestResetState

    private func makeResetter(_ defaults: UserDefaults) -> LiveLaunchStateResetter {
        LiveLaunchStateResetter(keychainWiper: MockKeychainWiper(), cache: NetworkCache(), defaults: defaults)
    }

    @Test("the launch reset clears the hue store")
    func resetClearsHues() async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let assigner = PersistedPersonHueAssigner(defaults: isolated.defaults)
        for index in 0..<3 { _ = assigner.hue(forPersonID: "p-\(index)") }

        await makeResetter(isolated.defaults).resetAll()

        let next = PersistedPersonHueAssigner(defaults: isolated.defaults)
        #expect(next.hue(forPersonID: "p-2") == PersonHue.assignmentOrder[0])
    }

    @Test("the launch reset clears the view mode")
    func resetClearsViewMode() async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        UserDefaultsDashboardViewModeStore(defaults: isolated.defaults).set(.compact)

        await makeResetter(isolated.defaults).resetAll()

        #expect(UserDefaultsDashboardViewModeStore(defaults: isolated.defaults).mode == .detailed)
    }

    @Test("the launch reset still clears enrollment keys and leaves unrelated keys alone")
    func resetKeepsScopeTight() async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        isolated.defaults.set("x", forKey: "enrollment.history")
        isolated.defaults.set("keep", forKey: "unrelated.key")

        await makeResetter(isolated.defaults).resetAll()

        #expect(isolated.defaults.object(forKey: "enrollment.history") == nil)
        #expect(isolated.defaults.string(forKey: "unrelated.key") == "keep")
    }

    @Test("the launch reset on empty defaults is harmless")
    func resetEmpty() async throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        await makeResetter(isolated.defaults).resetAll()
        #expect(UserDefaultsDashboardViewModeStore(defaults: isolated.defaults).mode == .detailed)
    }
}
