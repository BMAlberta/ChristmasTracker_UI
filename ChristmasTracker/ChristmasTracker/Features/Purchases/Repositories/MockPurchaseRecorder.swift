//
//  MockPurchaseRecorder.swift
//  ChristmasTracker
//
//  Deterministic in-memory purchase recorder for mock mode and previews. It reproduces decision
//  S12 of the budget confirmation: an over-budget request without a valid token creates nothing and
//  answers `confirmationRequired` with one warning per exceeded level and ONE shared token; a valid
//  token records the purchase; ANY recorded purchase changes the spend, so every outstanding token
//  stops matching and a repeat over-budget purchase asks again with a NEW token.
//
//  LST1-8: when `onRecorded` is set (mock mode composition), every recorded purchase is also handed to
//  it, so the mock item repository can move the item's counts, status and the caller's own count. Without
//  it (previews, unit tests) the mock items stay as they were. `scriptedFailures` makes the first N
//  `createPurchase` calls throw `PurchaseError.server` (the `purchaseError` fixture).
//

import Foundation

/// What the mock knows about the caller's right to buy an item, decided by the injected closure.
nonisolated enum MockPurchaseAccess: Sendable, Equatable {
    case allowed(recipient: ListItemPerson)
    case ownList
    case forbidden
    case unknown
}

nonisolated extension MockPurchaseAccess {
    /// The access mock mode uses (LST1-9: the items of the extra fixture lists count too; an item that sits in the
    /// item mock but in neither seed, a "ghost", is unknown, which is the 404 path): derived from the mock seed items and the flags of the list each
    /// item sits on, so mock mode never disagrees with itself. An item the seed does not hold, or
    /// one on a list the mock does not know, is unknown; a list the caller is the recipient of is
    /// their own; a list the caller may not buy from is forbidden. The recipient is a fake person
    /// per list (the mock lists carry no recipient record).
    static func fromMockSeed(itemId: String) -> MockPurchaseAccess {
        guard let item = (MockItemSeed.items + MockItemSeed.listScenarioItems).first(where: { $0.id == itemId }),
              let capabilities = MockListRepository.capabilities(forListId: item.listId) else {
            return .unknown
        }
        if capabilities.isRecipient { return .ownList }
        if !capabilities.canPurchase { return .forbidden }
        return .allowed(recipient: ListItemPerson(id: "mock-recipient-\(item.listId)", displayName: "List Recipient"))
    }
}

/// Documented mock data: the budgets the mock enforces and how long a token lasts.
nonisolated enum MockPurchaseRules {
    static let recipientBudgetLimit: Decimal = 50
    static let totalBudgetLimit: Decimal = 50
    static let tokenLifetime: TimeInterval = 300

    /// LST1-9: the recipient of `mock-list-roomy` has a roomy limit, so a purchase there can pass the total limit
    /// without passing the recipient's (a total-level warning alone).
    static let roomyRecipientLimit: Decimal = 1000
    static let roomyRecipientId = "mock-recipient-mock-list-roomy"

    /// The recipient limit the mock enforces for `recipientId`.
    static func recipientLimit(for recipientId: String) -> Decimal {
        recipientId == roomyRecipientId ? roomyRecipientLimit : recipientBudgetLimit
    }

    /// LST1-9: items whose FIRST record answer is lost. The purchase is recorded, then the call throws
    /// `PurchaseError.unconfirmed` (the lost-response path); later calls answer normally.
    static func losesFirstResponse(itemId: String) -> Bool {
        MockItemSeed.lostResponseItemIDs.contains(itemId)
    }
}

// Mock recorder: intentionally uninstrumented (an actor, and a mock).
actor MockPurchaseRecorder: PurchaseRecording {

    /// What a token was issued for. A token only works while every part still matches.
    private struct IssuedToken {
        let itemId: String
        let quantity: Int
        let amount: Decimal
        let recipientSpend: Decimal
        let totalSpend: Decimal
        let expiresAt: Date
    }

    private static let maximumAmount = Decimal(99_999_999) / 100

    // MARK: - State

    private let access: @Sendable (_ itemId: String) -> MockPurchaseAccess
    private let buyer: ListItemPerson
    private let now: @Sendable () -> Date
    /// When set, every recorded purchase is appended so the mock manager can open it.
    private let store: MockPurchaseStore?
    /// LST1-8: told about every recorded purchase (the mock item repository applies it to its items).
    private let onRecorded: (@Sendable (RecordedPurchase) async -> Void)?
    private var remainingScriptedFailures: Int
    /// LST1-9: the lost-response items already served once.
    private var lostResponsesServed: Set<String> = []

    private var totalSpend: Decimal = 0
    private var spendByRecipient: [String: Decimal] = [:]
    private var issuedTokens: [String: IssuedToken] = [:]
    private var nextPurchaseNumber = 1
    private var nextTokenNumber = 1

    // MARK: - Initialization

    init(
        access: @escaping @Sendable (_ itemId: String) -> MockPurchaseAccess,
        buyer: ListItemPerson = MockItemRepository.defaultUser,
        now: @escaping @Sendable () -> Date = { Date() },
        store: MockPurchaseStore? = nil,
        onRecorded: (@Sendable (RecordedPurchase) async -> Void)? = nil,
        scriptedFailures: Int = 0
    ) {
        self.access = access
        self.buyer = buyer
        self.now = now
        self.store = store
        self.onRecorded = onRecorded
        self.remainingScriptedFailures = scriptedFailures
    }

    // MARK: - PurchaseRecording

    func createPurchase(
        itemId: String,
        draft: PurchaseDraft,
        confirmationToken: String?
    ) async throws -> PurchaseOutcome {
        let recipient = try recipientForPurchase(itemId: itemId)
        if MockPurchaseRules.losesFirstResponse(itemId: itemId), !lostResponsesServed.contains(itemId) {
            // LST1-9: the purchase exists but the answer never arrives.
            lostResponsesServed.insert(itemId)
            if draft.quantity >= 1, isValidAmount(draft.totalCost) {
                _ = await record(itemId: itemId, draft: draft, recipient: recipient)
            }
            throw PurchaseError.unconfirmed
        }
        if remainingScriptedFailures > 0 {
            remainingScriptedFailures -= 1
            throw PurchaseError.server
        }
        guard draft.quantity >= 1 else {
            throw PurchaseError.validation(message: "Quantity must be at least 1.")
        }
        guard isValidAmount(draft.totalCost) else { throw PurchaseError.invalidPrice }

        let recipientSpend = spendByRecipient[recipient.id] ?? 0
        let recipientLimit = MockPurchaseRules.recipientLimit(for: recipient.id)
        let overRecipient = recipientSpend + draft.totalCost > recipientLimit
        let overTotal = totalSpend + draft.totalCost > MockPurchaseRules.totalBudgetLimit

        guard overRecipient || overTotal else {
            return .created(await record(itemId: itemId, draft: draft, recipient: recipient))
        }

        let currentTime = now()
        issuedTokens = issuedTokens.filter { $0.value.expiresAt > currentTime }
        if let confirmationToken, let issued = issuedTokens[confirmationToken],
           issued.itemId == itemId, issued.quantity == draft.quantity, issued.amount == draft.totalCost,
           issued.recipientSpend == recipientSpend, issued.totalSpend == totalSpend {
            return .created(await record(itemId: itemId, draft: draft, recipient: recipient))
        }

        // No token, or an expired, unknown or mismatched one: a fresh confirmation, never an error.
        var warnings: [BudgetWarning] = []
        if overRecipient {
            warnings.append(BudgetWarning(
                level: .recipient,
                recipientName: recipient.displayName,
                budgetLimit: recipientLimit,
                currentSpent: recipientSpend,
                purchaseAmount: draft.totalCost,
                overage: recipientSpend + draft.totalCost - recipientLimit
            ))
        }
        if overTotal {
            warnings.append(BudgetWarning(
                level: .total,
                recipientName: nil,
                budgetLimit: MockPurchaseRules.totalBudgetLimit,
                currentSpent: totalSpend,
                purchaseAmount: draft.totalCost,
                overage: totalSpend + draft.totalCost - MockPurchaseRules.totalBudgetLimit
            ))
        }
        let token = "mock-token-\(nextTokenNumber)"
        nextTokenNumber += 1
        issuedTokens[token] = IssuedToken(
            itemId: itemId,
            quantity: draft.quantity,
            amount: draft.totalCost,
            recipientSpend: recipientSpend,
            totalSpend: totalSpend,
            expiresAt: currentTime.addingTimeInterval(MockPurchaseRules.tokenLifetime)
        )
        return .confirmationRequired(warnings: warnings, token: token)
    }

    // MARK: - Private

    private func recipientForPurchase(itemId: String) throws -> ListItemPerson {
        switch access(itemId) {
        case .allowed(let recipient): return recipient
        case .ownList: throw PurchaseError.cannotPurchaseOwnList
        case .forbidden: throw PurchaseError.forbidden
        case .unknown: throw PurchaseError.notFound
        }
    }

    /// Greater than 0, at most 999999.99 and at most two decimals.
    private func isValidAmount(_ amount: Decimal) -> Bool {
        guard amount > 0, amount <= Self.maximumAmount else { return false }
        var source = amount
        var rounded = Decimal()
        NSDecimalRound(&rounded, &source, 2, .plain)
        return rounded == amount
    }

    /// Records the purchase. The spend changes, so every outstanding token is dropped.
    private func record(itemId: String, draft: PurchaseDraft, recipient: ListItemPerson) async -> RecordedPurchase {
        let date = now()
        let purchase = RecordedPurchase(
            id: "mock-purchase-\(nextPurchaseNumber)",
            itemId: itemId,
            quantity: draft.quantity,
            totalCost: draft.totalCost,
            storeName: draft.storeName,
            notes: draft.notes,
            confirmationNumber: draft.confirmationNumber,
            trackingNumber: draft.trackingNumber,
            shippingStatus: .notTracked,
            shippedAt: nil,
            deliveredAt: nil,
            purchaser: buyer,
            recipient: recipient,
            purchasedAt: date,
            createdAt: date,
            updatedAt: date
        )
        nextPurchaseNumber += 1
        totalSpend += draft.totalCost
        spendByRecipient[recipient.id, default: 0] += draft.totalCost
        issuedTokens.removeAll()
        // All spend state is updated above, before this suspension point.
        await store?.add(purchase)
        await onRecorded?(purchase)
        return purchase
    }
}
