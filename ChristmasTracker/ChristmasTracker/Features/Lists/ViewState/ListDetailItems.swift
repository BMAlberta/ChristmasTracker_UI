//
//  ListDetailItems.swift
//  ChristmasTracker
//
//  Pure item logic for the list detail screen: groups, sort, pills, priority and counts.
//  Blind kinds get one flat group and never see statuses, pills or counts.
//

import Foundation

// MARK: - Priority

nonisolated enum ListItemPriority: Equatable, Sendable {
    case high, medium, low

    /// 1 is the highest priority. 1...3 high, 4...6 medium, 7...10 low; out of range values clamp.
    init(apiValue: Int) {
        switch apiValue {
        case ...3: self = .high
        case 4...6: self = .medium
        default: self = .low
        }
    }

    var word: String {
        switch self {
        case .high: return "High"
        case .medium: return "Medium"
        case .low: return "Low"
        }
    }

    var barCount: Int {
        switch self {
        case .high: return 3
        case .medium: return 2
        case .low: return 1
        }
    }
}

// MARK: - Pill

nonisolated enum ListItemPill: Equatable, Sendable {
    case partial(bought: Int, of: Int)
    case boughtByYou, alreadyBought, surprise, wrapped, gifted

    var text: String {
        switch self {
        case let .partial(bought, total): return "\(bought) of \(total) bought"
        case .boughtByYou: return "Bought by you"
        case .alreadyBought: return "Already bought"
        case .surprise: return "Surprise"
        case .wrapped: return "Wrapped"
        case .gifted: return "Gifted"
        }
    }
}

// MARK: - Row, group, counts

nonisolated struct ListDetailItemRow: Equatable, Identifiable, Sendable {
    let item: ListItem
    var id: String { item.id }
    let priority: ListItemPriority
    /// Empty for blind kinds. Surprise pill first, then the state pill.
    let pills: [ListItemPill]
    /// True only for `.alreadyBought` (no strikethrough).
    let dimsName: Bool
    let showsBuy: Bool
}

nonisolated enum ListDetailGroupKind: Equatable, Sendable { case open, bought, surprises, flat }

nonisolated struct ListDetailGroup: Equatable, Sendable {
    let kind: ListDetailGroupKind
    let rows: [ListDetailItemRow]
}

nonisolated struct ListDetailItemCounts: Equatable, Sendable {
    /// All visible items, surprises included.
    let total: Int
    /// Purchased, wrapped or gifted, surprises included.
    let bought: Int
    let open: Int
    /// Bought-state items the caller purchased from (nil counts as 0).
    let boughtByYou: Int
    /// Highest priority open item (lowest api value), then name; surprises included.
    let topOpen: ListItem?
}

// MARK: - Items

nonisolated struct ListDetailItems: Equatable, Sendable {
    /// Empty groups are omitted.
    let groups: [ListDetailGroup]
    /// Nil for every blind kind.
    let counts: ListDetailItemCounts?

    var isEmpty: Bool {
        groups.isEmpty
    }

    init(items: [ListItem], capabilities: ListCapabilities, status: ListStatus) {
        let actions = ListDetailActions(capabilities: capabilities, status: status)
        let visible = ItemPermissions(capabilities: capabilities).visibleItems(items).sorted(by: Self.isOrderedBefore)

        if actions.viewKind.isBlind {
            let rows = visible.map { Self.blindRow($0) }
            groups = rows.isEmpty ? [] : [ListDetailGroup(kind: .flat, rows: rows)]
            counts = nil
        } else {
            let rows = visible.map { Self.sightedRow($0, actions: actions) }
            groups = Self.sightedGroups(rows)
            counts = Self.counts(for: visible)
        }
    }

    // MARK: Ordering

    private static func isOrderedBefore(_ lhs: ListItem, _ rhs: ListItem) -> Bool {
        if lhs.priority != rhs.priority { return lhs.priority < rhs.priority }
        let order = lhs.name.caseInsensitiveCompare(rhs.name)
        if order != .orderedSame { return order == .orderedAscending }
        return lhs.id < rhs.id
    }

    // MARK: Rows

    private static func blindRow(_ item: ListItem) -> ListDetailItemRow {
        ListDetailItemRow(
            item: item, priority: ListItemPriority(apiValue: item.priority),
            pills: [], dimsName: false, showsBuy: false
        )
    }

    private static func sightedRow(_ item: ListItem, actions: ListDetailActions) -> ListDetailItemRow {
        var pills: [ListItemPill] = []
        if item.offList { pills.append(.surprise) }
        let state = statePill(item)
        if let state { pills.append(state) }
        return ListDetailItemRow(
            item: item,
            priority: ListItemPriority(apiValue: item.priority),
            pills: pills,
            dimsName: state == .alreadyBought,
            showsBuy: actions.showsBuy(itemStatus: item.status)
        )
    }

    private static func statePill(_ item: ListItem) -> ListItemPill? {
        switch item.status {
        case .available:
            return nil
        case .partial:
            let bought = item.quantityPurchased ?? item.totalQuantityPurchased ?? 0
            return .partial(bought: bought, of: item.quantityRequested)
        case .purchased:
            return (item.quantityPurchasedByMe ?? 0) > 0 ? .boughtByYou : .alreadyBought
        case .wrapped:
            return .wrapped
        case .gifted:
            return .gifted
        }
    }

    // MARK: Groups

    private static func sightedGroups(_ rows: [ListDetailItemRow]) -> [ListDetailGroup] {
        let candidates: [(ListDetailGroupKind, [ListDetailItemRow])] = [
            (.open, rows.filter { !$0.item.offList && !isBought($0.item.status) }),
            (.bought, rows.filter { !$0.item.offList && isBought($0.item.status) }),
            (.surprises, rows.filter { $0.item.offList })
        ]
        return candidates
            .filter { !$0.1.isEmpty }
            .map { ListDetailGroup(kind: $0.0, rows: $0.1) }
    }

    private static func isBought(_ status: ItemStatus) -> Bool {
        status == .purchased || status == .wrapped || status == .gifted
    }

    // MARK: Counts

    /// `items` must already be sorted, so the first open item is the top one.
    private static func counts(for items: [ListItem]) -> ListDetailItemCounts {
        let boughtItems = items.filter { isBought($0.status) }
        return ListDetailItemCounts(
            total: items.count,
            bought: boughtItems.count,
            open: items.count - boughtItems.count,
            boughtByYou: boughtItems.filter { ($0.quantityPurchasedByMe ?? 0) > 0 }.count,
            topOpen: items.first { !isBought($0.status) }
        )
    }
}
