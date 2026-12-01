//
//  ChildrenFullErrorFixtureTests.swift
//  ChristmasTrackerTests
//
//  ERR1-E3 (red until the implementer adds `MockFixture.childrenFullError`): the fixture that drives the
//  Children screen into the policy full-error outcome. The list fetch is NOT scripted (the dashboard must
//  load so the Profile tab is reachable); the first children fetch throws and the next one answers
//  (Retry succeeds). Raw value equals the case name.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Children full-error fixture Tests")
struct ChildrenFullErrorFixtureTests {

    private static let year = 2031

    @MainActor
    private func makeSUT() -> (lists: MockListRepository, children: MockChildRepository) {
        let lists = MockFixture.childrenFullError.makeListRepository(currentYear: Self.year)
        return (lists, MockChildRepository(listRepository: lists))
    }

    @Test("the raw value equals the case name")
    func rawValue() {
        #expect(MockFixture.childrenFullError.rawValue == "childrenFullError")
        #expect(MockFixture(rawValue: "childrenFullError") == .childrenFullError)
    }

    @Test("the first children fetch throws, the next answers with the seeded child")
    @MainActor
    func childrenScript() async throws {
        let sut = makeSUT()
        var thrown: (any Error)?
        do { _ = try await sut.children.fetchChildren() } catch { thrown = error }
        #expect(thrown != nil, "the first children fetch must fail")

        let second = try await sut.children.fetchChildren()
        #expect(!second.isEmpty)
    }

    @Test("the list fetch is not scripted: the dashboard loads")
    @MainActor
    func listsAnswer() async throws {
        let sut = makeSUT()
        let first = try await sut.lists.fetchLists()
        #expect(!first.isEmpty)
    }

    @Test("a fresh repository from the fixture starts the children script again")
    @MainActor
    func scriptRestarts() async throws {
        let used = makeSUT()
        _ = try? await used.children.fetchChildren()
        _ = try await used.children.fetchChildren()

        let again = makeSUT()
        var thrown: (any Error)?
        do { _ = try await again.children.fetchChildren() } catch { thrown = error }
        #expect(thrown != nil)
    }
}
