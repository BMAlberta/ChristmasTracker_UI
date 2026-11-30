//
//  SessionClearable.swift
//  ChristmasTracker

import Foundation

/// Adopted by any type that holds session-scoped state and must be cleared on logout
/// or session expiry.
internal protocol SessionClearable: AnyObject, Sendable {
    func clearForSession() async throws
}

/// The reason a session teardown was triggered.
internal enum TeardownReason: Sendable {
    case userLogout
    case sessionExpired
    case forcedUpdate
    case lockFallback
}

/// Returns the production clearable list for the session manager.
/// AuthenticationService is excluded — it self-clears in AuthenticationService.logout()
/// because constructing it requires an already-initialised SessionManager (circular dependency).
internal func makeProductionClearables(
    listDataStore: ListDataStore,
    itemDataStore: ItemDataStore,
    listService: ListService,
    itemService: ItemService,
    networkCache: NetworkCache,
    lockController: InactivityLockController,
    childService: ChildService,
    purchaseService: PurchaseService,
    statsService: StatsService,
    budgetService: BudgetService,
    purchaseHistoryService: PurchaseHistoryService,
    personHueAssigner: PersistedPersonHueAssigner? = nil
) -> [any SessionClearable] {
    // New clearables are appended so existing indices never move (statsService is index 8,
    // budgetService index 9, purchaseHistoryService index 10 and the dashboard's person hue store
    // index 11). The clearables are independent of each other and SessionManager clears them one
    // after another, so order carries no meaning. The hue store is optional only so the older
    // callers that pin the 11-clearable list keep compiling; the app always passes it.
    var clearables: [any SessionClearable] = [
        listDataStore, itemDataStore, listService, itemService, networkCache, lockController, childService,
        purchaseService, statsService, budgetService, purchaseHistoryService
    ]
    if let personHueAssigner { clearables.append(personHueAssigner) }
    return clearables
}
