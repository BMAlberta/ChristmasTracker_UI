//
//  MockDashboardData.swift
//  ChristmasTracker
//
//  DSH1-S3: the list sets of the dashboard fixtures (mock mode only). Built from the ids and people of
//  MockListData so the lists line up with MockBudgetStore (Tommy `mock-child-charlie`, Jordan
//  `mock-user-jordan`, Pat `mock-user-pat`). Years come from the app clock: every active list takes
//  `year`, archived lists the year before. Fake names only.
//

import Foundation

nonisolated enum MockDashboardData {

    /// The lists of a dashboard fixture, or nil for a fixture that keeps its own default lists.
    static func lists(for fixture: MockFixture, year: Int) -> [ListDetail]? {
        let tommy = MockListData.ownerOfChildList
        let own = MockListData.blindOwnerOfSelfList
        let jordan = MockListData.memberList

        switch fixture {
        case .dashFresh:
            return [
                tommy.copy(year: year, purchased: 0), own.copy(year: year), jordan.copy(year: year, purchased: 0)
            ]
        case .dashAllBought:
            return [
                tommy.copy(year: year, purchased: 12), own.copy(year: year), jordan.copy(year: year, purchased: 5)
            ]
        case .dashNear, .dashOver, .dashOverTotal:
            return [tommy.copy(year: year), own.copy(year: year), jordan.copy(year: year)]
        case .dashSolo:
            return [own.copy(year: year, memberCount: 0)]
        case .dashSoloShared:
            return [own.copy(year: year, memberCount: 3)]
        case .dashViewerOnly:
            return [MockListData.viewerMemberList.copy(year: year), MockListData.blindCoOwnerList.copy(year: year)]
        case .dashArchivedOnly:
            let archived = MockListData.archivedList
            return [
                archived.copy(year: year - 1),
                archived.copy(id: "mock-list-archived-2", name: "Older Archived List", year: year - 1)
            ]
        case .dashOlderYear:
            // Jordan already has a list this year (one list per recipient and year), so the older one is
            // a second Jordan list, one year earlier.
            let older = jordan.copy(id: "mock-list-member-older", name: "Jordan's Last Year", year: year - 1)
            return [tommy.copy(year: year), own.copy(year: year), jordan.copy(year: year), older]
        case .dashDuplicates, .listOlderYear:
            // LST1-9: `listOlderYear` is the same list set; it adds items for the older list and a budget for its year.
            let older = tommy.copy(id: "mock-list-child-older", name: "Tommy's Last Year", year: year - 1)
            return [tommy.copy(year: year), own.copy(year: year), jordan.copy(year: year), older]
        case .dashStress:
            let done = jordan.copy(
                id: "mock-list-done", name: "Pat's Wishes", year: year, recipient: MockListData.otherOwner,
                items: 6, purchased: 6
            )
            return [
                tommy.copy(year: year), jordan.copy(year: year), done, own.copy(year: year),
                MockListData.viewerMemberList.copy(year: year), MockListData.blindCoOwnerList.copy(year: year),
                MockListData.archivedList.copy(year: year - 1)
            ]
        case .standard, .allListScenarios, .budgetNearLimit, .emptyLists, .dashStale, .dashFullError, .childrenFullError, .listItemsError, .listMembers, .purchaseError, .listScenarios, .listActionErrors, .dashSlowLoad, .createListErrors, .itemFormErrors:
            return nil
        }
    }
}

nonisolated private extension ListDetail {

    /// A copy for a fixture: a new year and optionally a new id, name, recipient, counts or member count.
    /// Counts of a list with no counts (a blind list) stay absent.
    func copy(
        id: String? = nil,
        name: String? = nil,
        year: Int,
        recipient: ListPerson? = nil,
        items: Int? = nil,
        purchased: Int? = nil,
        memberCount: Int? = nil
    ) -> ListDetail {
        ListDetail(
            id: id ?? self.id, name: name ?? self.name, theme: theme, year: year, visibility: visibility,
            status: status, recipient: recipient ?? self.recipient, owner: owner, coOwner: coOwner, myRole: myRole,
            capabilities: capabilities, memberCount: memberCount ?? self.memberCount,
            itemCount: itemCount == nil ? nil : (items ?? itemCount),
            purchasedCount: purchasedCount == nil ? nil : (purchased ?? purchasedCount),
            createdAt: createdAt, updatedAt: updatedAt, members: members
        )
    }
}
