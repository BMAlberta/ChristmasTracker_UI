//
//  MockFixture.swift
//  ChristmasTracker
//
//  UT1b: the named mock data sets selected by the `-mockFixture` launch argument (mock mode only).
//

import Foundation

nonisolated enum MockFixture: String, CaseIterable, Equatable, Sendable {
    /// Today's data: three default lists, default items, the standard budget.
    case standard
    /// Every list scenario: adds the viewer, public and archived lists.
    case allListScenarios
    /// The standard lists with a budget where one person is near the limit and one is over it.
    case budgetNearLimit
    /// No lists, no items, no spend and no budget.
    case emptyLists

    // DSH1-S3: the dashboard fixtures. Standard lists unless noted; years follow the app clock.
    /// Nothing bought; budget 1000 with limits 600 (Tommy) and 300 (Jordan).
    case dashFresh
    /// Tommy 560 of 600, Jordan 100 of 300, Pat 250: total 910 of 1000.
    case dashNear
    /// Tommy 560 of 600, Jordan 330 of 300, Pat 270: total 1160 of 1000.
    case dashOver
    /// Nobody over a limit, the total over: 224.99 of 200.
    case dashOverTotal
    /// Every item on both buyable lists bought.
    case dashAllBought
    /// Only your own list, not shared.
    case dashSolo
    /// Only your own list, shared with three people.
    case dashSoloShared
    /// A viewer list and a co-owner list; nothing to buy on.
    case dashViewerOnly
    /// Two archived lists only.
    case dashArchivedOnly
    /// The over figures, plus a second Jordan list of the year before.
    case dashOlderYear
    /// Two buyable lists for Tommy in different years.
    case dashDuplicates
    /// The list repository answers ok, throws, ok.
    case dashStale
    /// The list repository throws on the first load and answers on the next (ERR1-E2: Retry succeeds).
    case dashFullError
    /// The first children load throws and the next answers (ERR1-E3: the Children full error, Retry succeeds).
    case childrenFullError
    /// LST1-6c: standard lists; the item repository throws on the first items load and answers on the next.
    case listItemsError
    /// LST1-7: every list scenario plus an owner list with a co-owner and members (`mock-list-shared`); the first
    /// member Remove throws and the next answers (a failed Remove inside the open members sheet).
    case listMembers
    /// LST1-8: standard lists; the first record-purchase call throws a server error and the next one answers
    /// (an error shown in the quick sheet's banner, then Try Again records).
    case purchaseError
    /// LST1-9: the standard lists plus ten extra current-year lists (empty, empty recipient, all bought, priorities,
    /// every item state, a long one, a total-warning one, the lost-response and 404 items, two rosters with the
    /// signed-in user). The extra items are in the item mock; the purchase access knows them (not the ghost item).
    case listScenarios
    /// LST1-9: the standard lists plus Tommy's list of the year before, and a budget for that year with limits
    /// both people have passed (the older-year rule: no limit state, spend without a limit).
    case listOlderYear
    /// LST1-9: as `listMembers`, and the first co-owner removal and the first Archive also throw a server error.
    case listActionErrors
    /// FRM1-3: the standard lists with a second child (Dana); the FIRST create throws a server error (Retry), and a
    /// create for a recipient and year that already has a list throws the 409 with that list's id (FRM-3, FRM-4).
    case createListErrors
    /// FRM1-5: the standard lists; the FIRST item create throws a server error (Retry, FRM-17), and `mock-list-child` has
    /// two items with links: one with a legacy `http` image link (FRM-21) and one with a link and no picture.
    case itemFormErrors
    /// The list repository takes `slowLoadDelay` seconds per call.
    case dashSlowLoad
    /// Every dashboard section filled, with the over figures.
    case dashStress

    /// The list repository delay of `dashSlowLoad`: long enough to see the loading skeleton.
    static let slowLoadDelay: TimeInterval = 4

    @MainActor
    func makeListRepository() -> MockListRepository {
        switch self {
        case .standard, .budgetNearLimit: MockListRepository()
        case .allListScenarios: MockListRepository(includeAllScenarios: true)
        case .emptyLists: MockListRepository(withMockData: false)
        default: makeListRepository(currentYear: MockListData.ownerOfChildList.year)
        }
    }

    /// The same lists with their years taken from `currentYear` (archived: the year before), so the
    /// lists line up with `makeBudgetStore(currentYear:)` on any date.
    @MainActor
    func makeListRepository(currentYear: Int) -> MockListRepository {
        switch self {
        case .standard, .budgetNearLimit, .listItemsError, .purchaseError, .itemFormErrors:
            MockListRepository(currentYear: currentYear)
        case .allListScenarios: MockListRepository(includeAllScenarios: true, currentYear: currentYear)
        case .emptyLists: MockListRepository(withMockData: false, currentYear: currentYear)
        case .dashStale:
            // A new repository restarts the script: the launch load answers, the next call (a pull to
            // refresh) throws, the one after answers.
            // LST1-6c: the list detail fetch follows the same script (load answers, refresh throws, Retry answers).
            MockListRepository(
                currentYear: currentYear, fetchListsScript: [true, false, true],
                fetchListDetailScript: [true, false, true]
            )
        case .listMembers:
            MockListRepository(
                includeAllScenarios: true, currentYear: currentYear,
                extraLists: [MockListData.ownerWithCoOwnerList], failingMemberRemovals: 1
            )
        case .listScenarios:
            MockListRepository(currentYear: currentYear, extraLists: MockListData.listScenarioLists)
        case .listActionErrors:
            MockListRepository(
                includeAllScenarios: true, currentYear: currentYear,
                extraLists: [MockListData.ownerWithCoOwnerList], failingMemberRemovals: 1,
                failingCoOwnerRemovals: 1, failingDeletes: 1
            )
        case .createListErrors:
            MockListRepository(
                currentYear: currentYear, failingCreates: 1, rejectsDuplicateRecipientYear: true,
                extraChildren: [MockListData.secondChild]
            )
        case .dashFullError:
            MockListRepository(currentYear: currentYear, fetchListsScript: [false, true])
        case .childrenFullError:
            MockListRepository(currentYear: currentYear, fetchChildrenScript: [false, true])
        case .dashSlowLoad:
            MockListRepository(currentYear: currentYear, delay: Self.slowLoadDelay)
        case .dashFresh, .dashNear, .dashOver, .dashOverTotal, .dashAllBought, .dashSolo, .dashSoloShared,
             .dashViewerOnly, .dashArchivedOnly, .dashOlderYear, .dashDuplicates, .dashStress, .listOlderYear:
            MockListRepository(currentYear: currentYear, seed: MockDashboardData.lists(for: self, year: currentYear))
        }
    }

    @MainActor
    func makeItemRepository(
        capabilities: @escaping @Sendable (_ listId: String) -> ListCapabilities = { _ in
            MockItemRepository.ownerCapabilities
        }
    ) -> MockItemRepository {
        switch self {
        case .emptyLists: MockItemRepository(capabilities: capabilities, seed: [])
        case .listItemsError: MockItemRepository(capabilities: capabilities, fetchItemsScript: [false, true])
        case .listScenarios, .listOlderYear:
            MockItemRepository(
                capabilities: capabilities,
                seed: MockItemSeed.items + MockItemSeed.listScenarioItems + MockItemSeed.ghostItems
            )
        case .itemFormErrors:
            MockItemRepository(
                capabilities: capabilities, seed: MockItemSeed.items + MockItemSeed.formItems, failingCreates: 1
            )
        default: MockItemRepository(capabilities: capabilities)
        }
    }

    /// The budget seed of the fixture. `nil` is today's standard seed.
    var budgetSeed: MockBudgetStore.Seed? {
        switch self {
        case .budgetNearLimit: .nearLimit
        case .dashFresh: .fresh
        case .dashNear: .near
        case .dashOver, .dashOlderYear, .dashStress: .over
        case .dashOverTotal: .overTotal
        case .listOlderYear: .olderYear
        case .emptyLists, .dashSolo, .dashSoloShared, .dashViewerOnly, .dashArchivedOnly: .empty
        case .standard, .allListScenarios, .dashAllBought, .dashDuplicates, .dashStale, .dashFullError, .childrenFullError, .listItemsError, .listMembers, .purchaseError, .listScenarios, .listActionErrors, .dashSlowLoad, .createListErrors, .itemFormErrors: nil
        }
    }

    /// LST1-8: how many first record-purchase calls the mock recorder fails with a server error.
    var scriptedPurchaseFailures: Int {
        self == .purchaseError ? 1 : 0
    }

    // Tested seam (MockFixtureTests); no production caller by design.
    @MainActor
    func makeBudgetStore(currentYear: Int) -> MockBudgetStore {
        MockBudgetStore(currentYear: currentYear, seed: budgetSeed)
    }
}
