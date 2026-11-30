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
    /// No lists and no items.
    case emptyLists

    @MainActor
    func makeListRepository() -> MockListRepository {
        switch self {
        case .standard, .budgetNearLimit: MockListRepository()
        case .allListScenarios: MockListRepository(includeAllScenarios: true)
        case .emptyLists: MockListRepository(withMockData: false)
        }
    }

    /// The same lists with their years taken from `currentYear` (archived: the year before), so the
    /// lists line up with `makeBudgetStore(currentYear:)` on any date.
    @MainActor
    func makeListRepository(currentYear: Int) -> MockListRepository {
        switch self {
        case .standard, .budgetNearLimit: MockListRepository(currentYear: currentYear)
        case .allListScenarios: MockListRepository(includeAllScenarios: true, currentYear: currentYear)
        case .emptyLists: MockListRepository(withMockData: false, currentYear: currentYear)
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
        case .standard, .allListScenarios, .budgetNearLimit: MockItemRepository(capabilities: capabilities)
        }
    }

    /// The budget seed of the fixture. `nil` is today's standard seed.
    var budgetSeed: MockBudgetStore.Seed? {
        switch self {
        case .budgetNearLimit: .nearLimit
        case .standard, .allListScenarios, .emptyLists: nil
        }
    }

    // Tested seam (MockFixtureTests); no production caller by design.
    @MainActor
    func makeBudgetStore(currentYear: Int) -> MockBudgetStore {
        MockBudgetStore(currentYear: currentYear, seed: budgetSeed)
    }
}
