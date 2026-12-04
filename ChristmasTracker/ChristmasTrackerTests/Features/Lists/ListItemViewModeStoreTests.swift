//
//  ListItemViewModeStoreTests.swift
//  ChristmasTrackerTests
//
//  LST1-5c / spec 02 section 5.1: the item view (detailed, compact, gallery) is remembered on the device under
//  its own key, separate from the Dashboard's list view. Missing or garbage values read as detailed.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("List item view mode store Tests")
struct ListItemViewModeStoreTests {

    private func makeSUT(_ defaults: UserDefaults) -> UserDefaultsListItemViewModeStore {
        UserDefaultsListItemViewModeStore(defaults: defaults)
    }

    @Test("the three modes, in this order, with raw values equal to the case names")
    func cases() {
        #expect(ListItemViewMode.allCases == [.detailed, .compact, .gallery])
        #expect(ListItemViewMode.allCases.map(\.rawValue) == ["detailed", "compact", "gallery"])
    }

    @Test("the key is list.itemViewMode and differs from the Dashboard key")
    func ownKey() {
        #expect(UserDefaultsListItemViewModeStore.storageKey == "list.itemViewMode")
        #expect(UserDefaultsListItemViewModeStore.storageKey != UserDefaultsDashboardViewModeStore.storageKey)
    }

    @Test("the default is detailed")
    func defaultMode() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        #expect(makeSUT(isolated.defaults).mode == .detailed)
    }

    @Test("set changes the mode and it persists across new instances", arguments: ListItemViewMode.allCases)
    func roundTrip(mode: ListItemViewMode) throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        sut.set(mode)
        #expect(sut.mode == mode)
        #expect(makeSUT(isolated.defaults).mode == mode)
        #expect(isolated.defaults.string(forKey: "list.itemViewMode") == mode.rawValue)
    }

    @Test("the last set wins")
    func lastWins() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        sut.set(.gallery)
        sut.set(.compact)
        #expect(makeSUT(isolated.defaults).mode == .compact)
    }

    @Test("a garbage stored value reads as detailed", arguments: ["sideways", "", "Gallery", "rows"])
    func garbageString(value: String) throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        isolated.defaults.set(value, forKey: "list.itemViewMode")
        #expect(makeSUT(isolated.defaults).mode == .detailed)
    }

    @Test("a stored value of the wrong type reads as detailed")
    func garbageType() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        isolated.defaults.set(42, forKey: "list.itemViewMode")
        #expect(makeSUT(isolated.defaults).mode == .detailed)
        isolated.defaults.set(["gallery"], forKey: "list.itemViewMode")
        #expect(makeSUT(isolated.defaults).mode == .detailed)
    }

    @Test("the item view and the Dashboard view setting do not affect each other")
    func independentFromDashboard() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let dashboard = UserDefaultsDashboardViewModeStore(defaults: isolated.defaults)
        let list = makeSUT(isolated.defaults)
        dashboard.set(.rows)
        #expect(list.mode == .detailed)
        list.set(.gallery)
        #expect(dashboard.mode == .rows)
        #expect(list.mode == .gallery)
    }

    @Test("two stores over different defaults are independent")
    func independentSuites() throws {
        let one = try IsolatedDefaults()
        let two = try IsolatedDefaults()
        defer { one.tearDown(); two.tearDown() }
        makeSUT(one.defaults).set(.gallery)
        #expect(makeSUT(two.defaults).mode == .detailed)
    }

    @Test("the store is usable through the protocol and is a device preference, not a SessionClearable")
    func throughProtocol() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut: any ListItemViewModeStoring = makeSUT(isolated.defaults)
        sut.set(.compact)
        #expect(sut.mode == .compact)
        let erased: Any = sut
        #expect(!(erased is any SessionClearable))
    }
}
