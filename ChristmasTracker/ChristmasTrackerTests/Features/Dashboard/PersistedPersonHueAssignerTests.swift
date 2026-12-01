//
//  PersistedPersonHueAssignerTests.swift
//  ChristmasTrackerTests
//
//  DSH-2 / design language 3.2: the device-local person hue assignment. The nth distinct person id
//  (first seen) gets PersonHue.assignmentOrder[n % 8]; the mapping is saved in the injected
//  UserDefaults so a new instance continues it; clear() forgets every choice.
//  Contract: protocol PersonHueAssigning { hue(forPersonID:) -> PersonHue; clear() } and
//  final class PersistedPersonHueAssigner(defaults:). Session wiring (SessionClearable conformance) is
//  tested in DashboardSessionHygieneTests.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Persisted person hue assigner Tests")
struct PersistedPersonHueAssignerTests {

    private let order = PersonHue.assignmentOrder

    private func makeSUT(_ defaults: UserDefaults) -> PersistedPersonHueAssigner {
        PersistedPersonHueAssigner(defaults: defaults)
    }

    @Test("the first person gets the first hue in the assignment order")
    func firstPerson() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        #expect(sut.hue(forPersonID: "p-1") == order[0])
        #expect(order[0] == .c1)
    }

    @Test("new people get the hues in assignment order, first seen first")
    func assignmentInOrder() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        let assigned = (0..<8).map { sut.hue(forPersonID: "p-\($0)") }
        #expect(assigned == order)
        #expect(assigned == [.c1, .c5, .c4, .c2, .c3, .c6, .c7, .c8])
    }

    @Test("repeated lookups are stable and do not consume a slot")
    func stable() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        let a = sut.hue(forPersonID: "a")
        let b = sut.hue(forPersonID: "b")
        #expect(sut.hue(forPersonID: "a") == a)
        #expect(sut.hue(forPersonID: "b") == b)
        #expect(sut.hue(forPersonID: "a") == a)
        #expect(sut.hue(forPersonID: "c") == order[2])
    }

    @Test("the ninth and tenth people wrap to the first two slots in order")
    func wraps() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        for index in 0..<8 { _ = sut.hue(forPersonID: "p-\(index)") }
        #expect(sut.hue(forPersonID: "p-8") == .c1)
        #expect(sut.hue(forPersonID: "p-9") == .c5)
        #expect(sut.hue(forPersonID: "p-8") == .c1)
        #expect(sut.hue(forPersonID: "p-0") == .c1)
    }

    @Test("a long run keeps cycling through the order")
    func longRun() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        for index in 0..<40 {
            #expect(sut.hue(forPersonID: "p-\(index)") == order[index % 8], "person \(index)")
        }
    }

    // MARK: - Persistence

    @Test("a new instance over the same defaults returns the same hues")
    func persistsAcrossInstances() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let first = makeSUT(isolated.defaults)
        let before = (0..<3).map { first.hue(forPersonID: "p-\($0)") }
        let second = makeSUT(isolated.defaults)
        let after = (0..<3).map { second.hue(forPersonID: "p-\($0)") }
        #expect(before == after)
    }

    @Test("a new instance continues counting from the saved mapping")
    func continuesCounting() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let first = makeSUT(isolated.defaults)
        for index in 0..<3 { _ = first.hue(forPersonID: "p-\(index)") }
        let second = makeSUT(isolated.defaults)
        #expect(second.hue(forPersonID: "p-new") == order[3])
        #expect(second.hue(forPersonID: "p-newer") == order[4])
        let third = makeSUT(isolated.defaults)
        #expect(third.hue(forPersonID: "p-new") == order[3])
        #expect(third.hue(forPersonID: "p-third") == order[5])
    }

    @Test("two assigners over different defaults are independent")
    func independentSuites() throws {
        let one = try IsolatedDefaults()
        let two = try IsolatedDefaults()
        defer { one.tearDown(); two.tearDown() }
        let a = makeSUT(one.defaults)
        let b = makeSUT(two.defaults)
        _ = a.hue(forPersonID: "x")
        _ = a.hue(forPersonID: "y")
        #expect(b.hue(forPersonID: "y") == order[0])
        #expect(a.hue(forPersonID: "y") == order[1])
    }

    @Test("the mapping is written to the given defaults, under keys that clear removes")
    func writesToDefaults() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let baseline = Set(isolated.defaults.dictionaryRepresentation().keys)
        let sut = makeSUT(isolated.defaults)
        for index in 0..<3 { _ = sut.hue(forPersonID: "p-\(index)") }
        let written = Set(isolated.defaults.dictionaryRepresentation().keys).subtracting(baseline)
        #expect(!written.isEmpty)
        sut.clear()
        #expect(Set(isolated.defaults.dictionaryRepresentation().keys) == baseline)
    }

    // MARK: - clear()

    @Test("clear forgets every choice: the next new person gets the first hue again")
    func clearResets() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        for index in 0..<4 { _ = sut.hue(forPersonID: "p-\(index)") }
        sut.clear()
        #expect(sut.hue(forPersonID: "fresh") == order[0])
        #expect(sut.hue(forPersonID: "p-3") == order[1])
    }

    @Test("clear also affects a new instance over the same defaults")
    func clearPersists() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        for index in 0..<4 { _ = sut.hue(forPersonID: "p-\(index)") }
        sut.clear()
        let reopened = makeSUT(isolated.defaults)
        #expect(reopened.hue(forPersonID: "p-2") == order[0])
    }

    @Test("clear on an empty store is harmless")
    func clearEmpty() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut = makeSUT(isolated.defaults)
        sut.clear()
        #expect(sut.hue(forPersonID: "p") == order[0])
    }

    @Test("clear leaves unrelated keys in the same defaults alone")
    func clearKeepsOtherKeys() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        isolated.defaults.set("keep", forKey: "unrelated.key")
        let sut = makeSUT(isolated.defaults)
        _ = sut.hue(forPersonID: "p")
        sut.clear()
        #expect(isolated.defaults.string(forKey: "unrelated.key") == "keep")
    }

    @Test("the assigner can be used through the PersonHueAssigning protocol")
    func throughProtocol() throws {
        let isolated = try IsolatedDefaults()
        defer { isolated.tearDown() }
        let sut: any PersonHueAssigning = makeSUT(isolated.defaults)
        #expect(sut.hue(forPersonID: "p") == order[0])
        sut.clear()
        #expect(sut.hue(forPersonID: "q") == order[0])
    }
}
