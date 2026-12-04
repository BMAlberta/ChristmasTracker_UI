//
//  MockListRepositoryMembersTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-7 fix round: the mock hooks of the members and leave UI tests. The mock caller id (the sign-in id
//  and the id Leave sends are one definition), `failingMemberRemovals` (the first member Remove throws, later ones
//  answer, removing the co-owner is not counted) and `extraLists` / `ownerWithCoOwnerList` with their capabilities.
//

import Testing
import Foundation
@testable import ChristmasTracker

@Suite("Mock list repository members Tests")
struct MockListRepositoryMembersTests {

    private let sharedId = MockListData.ownerWithCoOwnerList.id

    private func makeSUT(extra: [ListDetail] = [MockListData.ownerWithCoOwnerList], failing: Int = 0) -> MockListRepository {
        MockListRepository(delay: 0, extraLists: extra, failingMemberRemovals: failing)
    }

    // MARK: Caller id

    @Test("The signed-in user id of the mock lists is the mock sign-in's id for test@example.com")
    func signedInIdEqualsTheSignInId() async throws {
        let session = try await MockAuthenticationRepository().login(email: "test@example.com", password: "Password123!")
        #expect(session.user.id == MockListData.signedInUserID)
        #expect(MockAuthenticationRepository.userId(forEmail: "Test@Example.com") == MockListData.signedInUserID)
    }

    @Test("Leaving as the mock sign-in's user drops the member list")
    func leaveAsTheSignedInUser() async throws {
        let sut = makeSUT()
        try await sut.removeMemberFromList(id: MockListData.memberList.id, userId: MockListData.signedInUserID)
        let ids = try await sut.fetchLists().map(\.id)
        #expect(!ids.contains(MockListData.memberList.id))
    }

    @Test("Leaving as the mock lists' own current user still drops the list")
    func leaveAsTheListsCurrentUser() async throws {
        let sut = makeSUT()
        try await sut.removeMemberFromList(id: MockListData.memberList.id, userId: MockListData.currentUser.id)
        let ids = try await sut.fetchLists().map(\.id)
        #expect(!ids.contains(MockListData.memberList.id))
    }

    @Test("Leaving a list you may not leave is forbidden")
    func leaveWithoutTheFlagIsForbidden() async {
        let sut = makeSUT()
        await #expect(throws: ListError.forbidden) {
            try await sut.removeMemberFromList(id: MockListData.ownerOfChildList.id, userId: MockListData.signedInUserID)
        }
    }

    // MARK: failingMemberRemovals

    @Test("The first member Remove throws the server error and the next one answers")
    func firstMemberRemoveFails() async throws {
        let sut = makeSUT(failing: 1)
        await #expect(throws: ListError.server) {
            try await sut.removeMemberFromList(id: sharedId, userId: "mock-user-casey")
        }
        let still = try await sut.fetchListDetail(id: sharedId).members?.map(\.userId) ?? []
        #expect(still.contains("mock-user-casey"))
        try await sut.removeMemberFromList(id: sharedId, userId: "mock-user-casey")
        let after = try await sut.fetchListDetail(id: sharedId).members?.map(\.userId) ?? []
        #expect(!after.contains("mock-user-casey"))
    }

    @Test("Removing the co-owner is not counted as a failing member Remove")
    func coOwnerRemovalIsNotCounted() async throws {
        let sut = makeSUT(failing: 1)
        let updated = try await sut.removeCoOwner(listId: sharedId)
        #expect(updated.coOwner == nil)
        await #expect(throws: ListError.server) {
            try await sut.removeMemberFromList(id: sharedId, userId: "mock-user-casey")
        }
    }

    @Test("With no failing removals every member Remove answers")
    func noFailuresByDefault() async throws {
        let sut = makeSUT()
        try await sut.removeMemberFromList(id: sharedId, userId: "mock-user-casey")
    }

    // MARK: extraLists and the shared list

    @Test("extraLists adds the shared list after the scenario lists")
    func extraListsAreSeeded() async throws {
        let sut = MockListRepository(
            includeAllScenarios: true, delay: 0, extraLists: [MockListData.ownerWithCoOwnerList]
        )
        let ids = try await sut.fetchLists().map(\.id)
        #expect(ids.count == MockListData.allScenarios.count + 1)
        #expect(ids.last == sharedId)
    }

    @Test("The shared list has an owner's flags, a co-owner and two active members")
    func sharedListShape() {
        let list = MockListData.ownerWithCoOwnerList
        #expect(list.capabilities == MockListData.ownerCapabilities)
        #expect(list.capabilities.canSetCoOwner && list.capabilities.canManageMembers && list.capabilities.canSeeMembers)
        #expect(list.owner == MockListData.currentUser)
        #expect(list.coOwner?.displayName == "Pat Sample")
        #expect(list.members?.map(\.displayName) == ["Casey Member", "Jordan Sample"])
    }

    @Test("capabilities(forListId:) knows the shared list and still knows the scenario lists")
    func capabilitiesLookup() {
        #expect(MockListRepository.capabilities(forListId: sharedId) == MockListData.ownerCapabilities)
        #expect(MockListRepository.capabilities(forListId: MockListData.memberList.id) == MockListData.memberCapabilities)
        #expect(MockListRepository.capabilities(forListId: "nope") == nil)
    }

    @Test("The listMembers fixture carries the year of the clock on every list and fails the first member Remove")
    @MainActor
    func fixtureShape() async throws {
        let sut = MockFixture.listMembers.makeListRepository(currentYear: 2031)
        let lists = try await sut.fetchLists()
        #expect(lists.contains { $0.id == sharedId })
        #expect(lists.filter { $0.status != .archived }.allSatisfy { $0.year == 2031 })
        await #expect(throws: ListError.server) {
            try await sut.removeMemberFromList(id: sharedId, userId: "mock-user-casey")
        }
    }
}
