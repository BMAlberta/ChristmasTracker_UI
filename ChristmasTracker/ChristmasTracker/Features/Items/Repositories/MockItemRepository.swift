//
//  MockItemRepository.swift
//  ChristmasTracker
//
//  Created by Brian Alberta on 2/14/26.
//

import Foundation

/// Deterministic in-memory item repository for mock mode and previews. It mirrors the server's
/// privacy rules for the capability flags returned for the list a call is about (privacy matrix,
/// client guide 6.2 to 6.4): no gift activity hides status, updatedAt and purchases; no off-list
/// visibility omits off-list items; create derives offList from canAddOffList. Each item's
/// canEdit and canDelete come from `mockFlags` (mock-only; the real server sends them).
// Mock repository: intentionally uninstrumented.
actor MockItemRepository: ItemRepository {

    // MARK: - Defaults

    nonisolated static let ownerCapabilities = MockListData.ownerCapabilities
    nonisolated static let defaultUser = ListItemPerson(
        id: MockListData.currentUser.id,
        displayName: MockListData.currentUser.displayName
    )

    // MARK: - State

    private let capabilitiesForList: @Sendable (_ listId: String) -> ListCapabilities
    private let currentUser: ListItemPerson
    private var items: [ListItem]
    private var nextId = 1

    // MARK: - Configuration

    var delay: TimeInterval = 0.5

    /// LST1-6c: scripted `fetchItems` outcomes (true = answers, false = throws `ItemError.server`), in order.
    private var fetchItemsScript: [Bool] = []
    private var fetchItemsCalls = 0
    /// FRM1-5: how many of the first `createItem` calls throw `ItemError.server` (fixture `itemFormErrors`).
    private var failingCreates = 0

    // MARK: - Initialization

    init(
        capabilities: @escaping @Sendable (_ listId: String) -> ListCapabilities = { _ in
            MockItemRepository.ownerCapabilities
        },
        currentUser: ListItemPerson = MockItemRepository.defaultUser,
        seed: [ListItem]? = nil,
        fetchItemsScript: [Bool]? = nil,
        failingCreates: Int = 0
    ) {
        self.fetchItemsScript = fetchItemsScript ?? []
        self.failingCreates = failingCreates
        self.capabilitiesForList = capabilities
        self.currentUser = currentUser
        self.items = seed ?? MockItemSeed.items
    }

    // MARK: - ItemRepository

    func fetchItems(listId: String) async throws -> [ListItem] {
        try await Task.sleep(for: .seconds(delay))
        let call = fetchItemsCalls
        fetchItemsCalls += 1
        if call < fetchItemsScript.count && !fetchItemsScript[call] { throw ItemError.server }
        let caps = capabilitiesForList(listId)
        let visible = items
            .filter { $0.listId == listId && (!$0.offList || caps.canSeeOffList) }
            .map { hidden($0, caps, keepingPurchases: false, withCounts: true) }
        LogDebug("Mock: Fetched \(visible.count) items", category: .business)
        return visible
    }

    func fetchItemDetail(id: String) async throws -> ListItem {
        try await Task.sleep(for: .seconds(delay))
        guard let item = items.first(where: { $0.id == id }) else { throw ItemError.notFound }
        let caps = capabilitiesForList(item.listId)
        guard !item.offList || caps.canSeeOffList else { throw ItemError.notFound }
        return hidden(item, caps, keepingPurchases: true)
    }

    func createItem(listId: String, _ input: CreateItemInput) async throws -> ListItem {
        try await Task.sleep(for: .seconds(delay))
        let caps = capabilitiesForList(listId)
        guard caps.canCreateItem else { throw ItemError.forbidden }
        if failingCreates > 0 {
            failingCreates -= 1
            throw ItemError.server
        }

        let now = Date()
        let created = ListItem(
            id: "mock-item-new-\(nextId)",
            listId: listId,
            name: input.name,
            description: input.description,
            url: input.url,
            imageUrl: input.imageUrl,
            expectedUnitPrice: input.expectedUnitPrice,
            quantityRequested: input.quantityRequested,
            priority: input.priority,
            status: .available,
            offList: caps.canAddOffList,
            createdBy: currentUser,
            createdAt: now,
            canEdit: false, // placeholder: hidden() overwrites it via mockFlags
            canDelete: false,
            updatedAt: now
        )
        nextId += 1
        items.append(created)
        LogDebug("Mock: Created item", category: .business)
        return hidden(created, caps, keepingPurchases: true)
    }

    func updateItem(id: String, _ input: UpdateItemInput) async throws -> ListItem {
        try await Task.sleep(for: .seconds(delay))
        guard let index = items.firstIndex(where: { $0.id == id }) else { throw ItemError.notFound }
        let existing = items[index]
        let caps = capabilitiesForList(existing.listId)
        guard mockFlags(existing, caps).canEdit else { throw ItemError.forbidden }

        let updated = ListItem(
            id: existing.id,
            listId: existing.listId,
            name: input.name ?? existing.name,
            description: input.description ?? existing.description,
            url: input.url ?? existing.url,
            imageUrl: input.imageUrl ?? existing.imageUrl,
            expectedUnitPrice: input.expectedUnitPrice ?? existing.expectedUnitPrice,
            quantityRequested: input.quantityRequested ?? existing.quantityRequested,
            priority: input.priority ?? existing.priority,
            status: existing.status,
            offList: existing.offList,
            createdBy: existing.createdBy,
            createdAt: existing.createdAt,
            canEdit: false, // placeholder: hidden() overwrites it via mockFlags
            canDelete: false,
            updatedAt: Date(),
            purchases: existing.purchases,
            totalQuantityPurchased: existing.totalQuantityPurchased
        )
        items[index] = updated
        LogDebug("Mock: Updated item", category: .business)
        return hidden(updated, caps, keepingPurchases: true)
    }

    func deleteItem(id: String) async throws {
        try await Task.sleep(for: .seconds(delay))
        guard let index = items.firstIndex(where: { $0.id == id }) else { throw ItemError.notFound }
        guard mockFlags(items[index], capabilitiesForList(items[index].listId)).canDelete else {
            throw ItemError.forbidden
        }
        items.remove(at: index)
        LogDebug("Mock: Deleted item", category: .business)
    }

    // MARK: - Recorded purchases (LST1-8)

    /// MOCK ONLY. Applies a purchase the mock recorder accepted, the way the server would on its next read:
    /// the purchase joins the item's purchases (so the caller's own count moves), the purchased total grows
    /// and the status is PURCHASED once the requested quantity is reached, else PARTIAL. An unknown item is
    /// ignored. Nothing here is a rule the app relies on; the app reads the refreshed item.
    func applyPurchase(_ purchase: RecordedPurchase) {
        guard let index = items.firstIndex(where: { $0.id == purchase.itemId }) else { return }
        let existing = items[index]
        let summary = ListItemPurchaseSummary(
            id: purchase.id, quantity: purchase.quantity, totalCost: purchase.totalCost,
            purchaser: purchase.purchaser, purchasedAt: purchase.purchasedAt
        )
        let total = (existing.totalQuantityPurchased ?? 0) + purchase.quantity
        items[index] = ListItem(
            id: existing.id, listId: existing.listId, name: existing.name, description: existing.description,
            url: existing.url, imageUrl: existing.imageUrl, expectedUnitPrice: existing.expectedUnitPrice,
            quantityRequested: existing.quantityRequested, priority: existing.priority,
            status: Self.statusAfterPurchase(existing.status, total: total, requested: existing.quantityRequested),
            offList: existing.offList, createdBy: existing.createdBy, createdAt: existing.createdAt,
            canEdit: existing.canEdit, canDelete: existing.canDelete,
            updatedAt: purchase.purchasedAt,
            purchases: (existing.purchases ?? []) + [summary],
            totalQuantityPurchased: total
        )
    }

    /// WRAPPED and GIFTED are manual states (S13): a purchase never changes them.
    private nonisolated static func statusAfterPurchase(_ current: ItemStatus, total: Int, requested: Int) -> ItemStatus {
        if current == .wrapped || current == .gifted { return current }
        return total >= requested ? .purchased : .partial
    }

    // MARK: - Rules

    /// MOCK ONLY. The real server sends canEdit and canDelete on every item (P25); this stands in
    /// for it. Computed at call time from the list's capabilities and the stored item (which still
    /// holds its purchases), so the flags always match the persona the mock is playing:
    /// - edit: owner or co-owner (canCreateItem without canAddOffList) on a regular item, the
    ///   creator on their own off-list item;
    /// - delete: the same, but false for a caller who can see gift activity when the item has
    ///   purchases (the server would answer 422); a blind caller's delete ignores purchases.
    private func mockFlags(_ item: ListItem, _ caps: ListCapabilities) -> (canEdit: Bool, canDelete: Bool) {
        let mayChange = item.offList
            ? item.createdBy.id == currentUser.id
            : caps.canCreateItem && !caps.canAddOffList
        let hasPurchases = !(item.purchases ?? []).isEmpty
        let blockedByPurchases = caps.canSeeGiftActivity && hasPurchases
        return (mayChange, mayChange && !blockedByPurchases)
    }

    /// What the server sends: without gift activity every item is AVAILABLE with no updatedAt and
    /// no purchases. The list endpoint never carries purchase summaries.
    /// `withCounts` (the list read only, LST1-8): the server's own counts. Detail, create and update keep the
    /// counts they always had in mock mode (none), so Item detail and Add item behave as before.
    private func hidden(
        _ item: ListItem, _ caps: ListCapabilities, keepingPurchases: Bool, withCounts: Bool = false
    ) -> ListItem {
        let seesActivity = caps.canSeeGiftActivity
        let flags = mockFlags(item, caps)
        let keep = seesActivity && keepingPurchases
        return ListItem(
            id: item.id,
            listId: item.listId,
            name: item.name,
            description: item.description,
            url: item.url,
            imageUrl: item.imageUrl,
            expectedUnitPrice: item.expectedUnitPrice,
            quantityRequested: item.quantityRequested,
            priority: item.priority,
            status: seesActivity ? item.status : .available,
            offList: item.offList,
            createdBy: item.createdBy,
            createdAt: item.createdAt,
            canEdit: flags.canEdit,
            canDelete: flags.canDelete,
            updatedAt: seesActivity ? item.updatedAt : nil,
            purchases: keep ? item.purchases : nil,
            totalQuantityPurchased: keep ? item.totalQuantityPurchased : nil,
            quantityPurchased: seesActivity && withCounts ? purchasedCount(item) : nil,
            quantityRemaining: seesActivity && withCounts ? max(0, item.quantityRequested - purchasedCount(item)) : nil,
            quantityPurchasedByMe: seesActivity ? callerQuantity(item) : nil
        )
    }

    /// LST1-8: the server's own count on every item it shows to a viewer who sees gift activity (the list
    /// endpoint carries counts, not purchase summaries). The mock stores the sum as `totalQuantityPurchased`.
    private func purchasedCount(_ item: ListItem) -> Int {
        item.totalQuantityPurchased ?? 0
    }

    /// The caller's summed purchase quantity from the stored purchases; nil when the item carries
    /// none (created items), like a server that omits the field.
    private func callerQuantity(_ item: ListItem) -> Int? {
        item.purchases.map { purchases in
            purchases.filter { $0.purchaser.id == currentUser.id }.reduce(0) { $0 + $1.quantity }
        }
    }
}

// MARK: - Seed

/// Fake items on the `MockListData` lists. Fake ids and names only; fixed dates.
nonisolated enum MockItemSeed {

    private static let created = Date(timeIntervalSince1970: 1_767_225_600)
    private static let updated = Date(timeIntervalSince1970: 1_767_312_000)

    private static let me = MockItemRepository.defaultUser
    private static let casey = ListItemPerson(id: "mock-user-casey", displayName: "Casey Member")
    private static let pat = ListItemPerson(id: "mock-user-pat", displayName: "Pat Sample")

    private static func money(_ cents: Int) -> Decimal { Decimal(cents) / 100 }

    private static func item(
        _ id: String, _ listId: String, _ name: String, cents: Int?, quantity: Int = 1, priority: Int = 5,
        status: ItemStatus = .available, offList: Bool = false, by creator: ListItemPerson = me,
        purchasedBy buyer: ListItemPerson? = nil, purchased: Int = 0,
        url: String? = nil, imageUrl: String? = nil
    ) -> ListItem {
        let purchases = buyer.map { person in
            [ListItemPurchaseSummary(
                id: "\(id)-purchase", quantity: purchased, totalCost: money((cents ?? 0) * purchased),
                purchaser: person, purchasedAt: updated
            )]
        }
        return ListItem(
            id: id, listId: listId, name: name, description: "A fake description for \(name)",
            url: url, imageUrl: imageUrl, expectedUnitPrice: cents.map(money),
            quantityRequested: quantity, priority: priority, status: status, offList: offList,
            createdBy: creator, createdAt: created,
            canEdit: false, canDelete: false, // placeholder: the repository overwrites it via mockFlags
            updatedAt: updated,
            purchases: purchases, totalQuantityPurchased: buyer == nil ? nil : purchased
        )
    }

    static let items: [ListItem] = [
        // Owner of a list for a child: full visibility, one member's surprise item.
        item("mock-item-child-1", "mock-list-child", "Toy Rocket", cents: 2499, priority: 9,
             status: .purchased, purchasedBy: casey, purchased: 1),
        item("mock-item-child-2", "mock-list-child", "Picture Book", cents: 1299, quantity: 3, priority: 6,
             status: .partial, purchasedBy: casey, purchased: 1),
        item("mock-item-child-3", "mock-list-child", "Building Blocks", cents: 3999, priority: 8),
        item("mock-item-child-4", "mock-list-child", "Surprise Scooter", cents: 5999, status: .wrapped,
             offList: true, by: casey),
        // Blind owner of a self list: the raw status is hidden from the caller.
        item("mock-item-self-1", "mock-list-self", "Warm Scarf", cents: 2999, priority: 8,
             status: .purchased, purchasedBy: casey, purchased: 1),
        item("mock-item-self-2", "mock-list-self", "Coffee Grinder", cents: 4500, priority: 7),
        item("mock-item-self-3", "mock-list-self", "Hidden Surprise", cents: 1500, status: .gifted,
             offList: true, by: casey),
        // MEMBER of someone else's list: own surprise item and another member's.
        item("mock-item-member-1", "mock-list-member", "Garden Gloves", cents: 1899, priority: 6),
        item("mock-item-member-2", "mock-list-member", "Cookbook", cents: 3200, priority: 7,
             status: .purchased, purchasedBy: me, purchased: 1),
        item("mock-item-member-3", "mock-list-member", "My Surprise Gift", cents: 4000, offList: true, by: me),
        item("mock-item-member-4", "mock-list-member", "Casey's Surprise Gift", cents: 2500, status: .wrapped,
             offList: true, by: casey),
        // VIEWER, PUBLIC and blind co-owner lists.
        item("mock-item-viewer-1", "mock-list-viewer", "Desk Lamp", cents: 3500, status: .purchased,
             purchasedBy: casey, purchased: 1),
        item("mock-item-viewer-2", "mock-list-viewer", "Notebook Set", cents: 1200),
        item("mock-item-public-1", "mock-list-public", "Board Game", cents: 4400, status: .partial),
        item("mock-item-coowner-1", "mock-list-coowner", "Tea Sampler", cents: 2200, status: .gifted),
        item("mock-item-coowner-2", "mock-list-coowner", "Surprise Candle", cents: 1800, offList: true, by: casey),
        // Archived list: items are still recorded there.
        item("mock-item-archived-1", "mock-list-archived", "Winter Hat", cents: 1900, status: .purchased,
             purchasedBy: casey, purchased: 1),
        item("mock-item-archived-2", "mock-list-archived", "Puzzle", cents: 2700, status: .gifted)
    ]

    // MARK: LST1-9: the extra lists of the `listScenarios` and `listOlderYear` fixtures

    /// Items whose first record-purchase answer is lost (see `MockPurchaseRules.losesFirstResponse`).
    static let lostResponseItemIDs: Set<String> = ["mock-item-lost-1"]

    /// Items of the extra lists. The mock purchase access reads this array too, so Buy works on them.
    static let listScenarioItems: [ListItem] = fixedExtraItems + longListItems

    private static let fixedExtraItems: [ListItem] = [
        // `mock-list-priority`: priorities 1, 4, 4 (a name tie) and 8; all open.
        item("mock-item-prio-1", "mock-list-priority", "Green Scarf", cents: 2000, priority: 1),
        item("mock-item-prio-2", "mock-list-priority", "Blue Mug", cents: 1500, priority: 4),
        item("mock-item-prio-3", "mock-list-priority", "Amber Mug", cents: 1500, priority: 4),
        item("mock-item-prio-4", "mock-list-priority", "Red Hat", cents: 1000, priority: 8),
        // `mock-list-allbought`: everything bought.
        item("mock-item-done-1", "mock-list-allbought", "Silver Watch", cents: 4000, priority: 3,
             status: .purchased, purchasedBy: me, purchased: 1),
        item("mock-item-done-2", "mock-list-allbought", "Wool Gloves", cents: 2500, priority: 5,
             status: .purchased, purchasedBy: casey, purchased: 1),
        // `mock-list-states`: one of every state (no surprise).
        item("mock-item-states-1", "mock-list-states", "Plain Open Item", cents: 1000, priority: 2),
        item("mock-item-states-2", "mock-list-states", "Partly Bought Item", cents: 1000, quantity: 3, priority: 3,
             status: .partial, purchasedBy: casey, purchased: 1),
        item("mock-item-states-3", "mock-list-states", "Mine Bought Item", cents: 1000, priority: 4,
             status: .purchased, purchasedBy: me, purchased: 1),
        item("mock-item-states-4", "mock-list-states", "Theirs Bought Item", cents: 1000, priority: 5,
             status: .purchased, purchasedBy: casey, purchased: 1),
        item("mock-item-states-5", "mock-list-states", "Wrapped Item", cents: 1000, priority: 6, status: .wrapped),
        item("mock-item-states-6", "mock-list-states", "Gifted Item", cents: 1000, priority: 7, status: .gifted),
        // `mock-list-roomy`: a purchase here can pass the total limit alone.
        item("mock-item-roomy-1", "mock-list-roomy", "Roomy Radio", cents: 2000),
        item("mock-item-roomy-2", "mock-list-roomy", "Roomy Speaker", cents: 2500),
        // `mock-list-paths`: the lost-response item (the ghost item is in `ghostItems`).
        item("mock-item-lost-1", "mock-list-paths", "Lost Reply Lamp", cents: 2000),
        // `mock-list-child-older` (fixture `listOlderYear`): an open item and a bought one.
        item("mock-item-older-1", "mock-list-child-older", "Old Puzzle", cents: 2000, priority: 2),
        item("mock-item-older-2", "mock-list-child-older", "Old Toy", cents: 3000, priority: 5,
             status: .purchased, purchasedBy: me, purchased: 1)
    ]

    /// Fourteen open items for the scroll tests, in one equal priority (so the order is by name).
    private static let longListItems: [ListItem] = (1...14).map { number in
        let label = number < 10 ? "0\(number)" : "\(number)"
        return item("mock-item-long-\(number)", "mock-list-long", "Long Item \(label)", cents: 1000 + number * 10)
    }

    /// FRM1-5 (fixture `itemFormErrors`): two open items of `mock-list-child` with links. A stored legacy `http` image
    /// link (FRM-21: an unchanged one shows no error), and a page link with no picture (the "Find a picture" action).
    static let formItems: [ListItem] = [
        item("mock-item-form-legacy", "mock-list-child", "Legacy Lamp", cents: 2000, priority: 5,
             url: "https://shop.example.test/p/9", imageUrl: "http://legacy.example.test/old.png"),
        item("mock-item-form-link", "mock-list-child", "Linked Mug", cents: 1500, priority: 5,
             url: "https://shop.example.test/p/1")
    ]

    /// Items the item mock shows but the purchase access does not know: recording on one answers 404.
    static let ghostItems: [ListItem] = [
        item("mock-item-ghost-1", "mock-list-paths", "Vanishing Vase", cents: 3000)
    ]
}
