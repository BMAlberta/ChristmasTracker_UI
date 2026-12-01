//
//  UserDefaultsDashboardViewModeStoreTests.swift
//  ChristmasTrackerTests
//
//  DSH-2 / spec 5 and DSH-12: the list view setting (detailed, compact, rows) is remembered on the
//  device. Contract: enum DashboardViewMode: String, CaseIterable; protocol DashboardViewModeStoring
//  { mode; set(_:) }; final class UserDefaultsDashboardViewModeStore(defaults:).
//  Sign-out and reset behaviour is in DashboardSessionHygieneTests.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard view mode store Tests")
struct UserDefaultsDashboardViewModeStoreTests {

    private func makeSUT(_ defaults: UserDefaults) -> UserDefaultsDashboardViewModeStore {
        UserDefaultsDashboardViewModeStore(defaults: defaults)
    }

    @Test("the three modes, in this order, with raw values equal to the case names")
    func cases() {
        #expect(DashboardViewMode.allCases == [.detailed, .compact, .rows])
        #expect(DashboardViewMode.allCases.map(\.rawValue) == ["detailed", "compact", "rows"])
    }

    @Test("the default is detailed")
    func defaultMode() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        #expect(makeSUT(isolated.defaults).mode == .detailed)
    }

    @Test("set changes the mode immediately", arguments: DashboardViewMode.allCases)
    func setMode(mode: DashboardViewMode) throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        sut.set(mode)
        #expect(sut.mode == mode)
    }

    @Test("the mode persists across new instances over the same defaults", arguments: DashboardViewMode.allCases)
    func persists(mode: DashboardViewMode) throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        makeSUT(isolated.defaults).set(mode)
        #expect(makeSUT(isolated.defaults).mode == mode)
    }

    @Test("the last set wins")
    func lastWins() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        sut.set(.rows)
        sut.set(.compact)
        #expect(makeSUT(isolated.defaults).mode == .compact)
    }

    @Test("two stores over different defaults are independent")
    func independent() throws {
        let one = try IsolatedDefaults()
        let two = try IsolatedDefaults()
        defer { one.tearDown(); two.tearDown() }
        makeSUT(one.defaults).set(.rows)
        #expect(makeSUT(two.defaults).mode == .detailed)
    }

    @Test("an invalid stored raw value falls back to detailed")
    func invalidRawValue() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let baseline = Set(isolated.defaults.dictionaryRepresentation().keys)
        makeSUT(isolated.defaults).set(.rows)
        let written = Set(isolated.defaults.dictionaryRepresentation().keys).subtracting(baseline)
        let key = try #require(written.first, "setting a mode must write one key")
        #expect(written.count == 1)
        isolated.defaults.set("sideways", forKey: key)
        #expect(makeSUT(isolated.defaults).mode == .detailed)
        isolated.defaults.set(42, forKey: key)
        #expect(makeSUT(isolated.defaults).mode == .detailed)
    }

    @Test("the store is usable through the DashboardViewModeStoring protocol")
    func throughProtocol() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut: any DashboardViewModeStoring = makeSUT(isolated.defaults)
        sut.set(.compact)
        #expect(sut.mode == .compact)
    }
}
