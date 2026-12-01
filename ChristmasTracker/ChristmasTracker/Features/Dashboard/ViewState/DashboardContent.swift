//
//  DashboardContent.swift
//  ChristmasTracker
//
//  DSH-2 / spec 4 and 5.4: the dashboard sections and their entries. Lists are classified by the
//  capability flags only, never by the role. Privacy is built into the types: an own or following
//  entry can only carry a quiet detail, so counts and spend cannot reach it.
//

import Foundation

nonisolated enum DashboardSectionKind: CaseIterable, Equatable, Sendable {
    case shopping, done, own, following
}

/// The colour of the card edge.
nonisolated enum DashboardEdge: Equatable, Sendable {
    case none, warn, alert
}

nonisolated struct SpentOfLimit: Equatable, Sendable {
    let spent: Decimal
    let limit: Decimal
}

nonisolated struct DashboardCounts: Equatable, Sendable {
    let itemCount: Int
    let purchasedCount: Int
    let openCount: Int
    let spentOfLimit: SpentOfLimit?
}

/// The quiet line of an entry that shows no numbers.
nonisolated enum DashboardQuietText: Equatable, Sendable {
    case noItemsYet
    case allBought
    case yourList
    case forName(String)
}

nonisolated enum DashboardEntryDetail: Equatable, Sendable {
    case counts(DashboardCounts)
    case quiet(DashboardQuietText)
}

nonisolated struct DashboardEntry: Equatable, Identifiable, Sendable {
    /// The list id.
    let id: String
    let personID: String
    /// The person's name, or the list title when two lists you can buy on are for the same person.
    let displayName: String
    let listTitle: String
    let initial: String
    let tag: TagState?
    let edge: DashboardEdge
    let detail: DashboardEntryDetail
}

nonisolated struct DashboardSection: Equatable, Identifiable, Sendable {
    let kind: DashboardSectionKind
    let entries: [DashboardEntry]

    var id: DashboardSectionKind { kind }
}

nonisolated struct DashboardContent: Equatable, Sendable {
    /// Only sections that have entries, in the order shopping, done, own, following.
    let sections: [DashboardSection]
    /// Every archived list, in any year; archived lists never appear in a section.
    let archivedCount: Int

    /// - Parameter statsYear: the current year of the rule "tags, edges and spend use the current
    ///   year only". `stats.year` is ignored; callers pass it.
    static func make(
        lists: [GiftList],
        stats: StatsYear?,
        statsYear: Int,
        currencyCode: String,
        locale: Locale
    ) -> DashboardContent {
        let active = lists.filter { $0.status != .archived }
        let budgetRows = stats?.budget?.recipients ?? []

        // Two lists you can buy on for one person show their titles instead of the person's name.
        var buyablePerPerson: [String: Int] = [:]
        for list in active where list.relation == .buyable { buyablePerPerson[list.recipient.id, default: 0] += 1 }

        /// The person's limit row, only for a list of the current year and a limit above zero.
        func limitRow(for list: GiftList) -> StatsRecipientBudget? {
            guard list.year == statsYear else { return nil }
            return budgetRows.first { $0.recipientId == list.recipient.id && $0.budget > 0 }
        }

        func initial(of list: GiftList) -> String {
            String(list.recipient.displayName.prefix(1)).uppercased()
        }

        func makeEntry(_ list: GiftList, tag: TagState?, edge: DashboardEdge, detail: DashboardEntryDetail, name: String? = nil) -> DashboardEntry {
            DashboardEntry(
                id: list.id, personID: list.recipient.id, displayName: name ?? list.recipient.displayName,
                listTitle: list.name, initial: initial(of: list), tag: tag, edge: edge, detail: detail
            )
        }

        var shopping: [DashboardEntry] = []
        var done: [DashboardEntry] = []
        var own: [DashboardEntry] = []
        var following: [DashboardEntry] = []

        for list in active {
            switch list.relation {
            case .own:
                let tag: TagState = list.memberCount > 0 ? .sharedWith(count: list.memberCount) : .notSharedYet
                own.append(makeEntry(list, tag: tag, edge: .none, detail: .quiet(.yourList)))
            case .buyable:
                let name = (buyablePerPerson[list.recipient.id] ?? 0) > 1 ? list.name : list.recipient.displayName

                // Tag and edge apply to every list you can buy on (spec 5.4), by the current-year rule.
                var tag: TagState?
                var edge = DashboardEdge.none
                var spentOfLimit: SpentOfLimit?
                if let row = limitRow(for: list) {
                    spentOfLimit = SpentOfLimit(spent: row.spent, limit: row.budget)
                    if row.spent > row.budget {
                        tag = .overBy(row.spent - row.budget, currencyCode: currencyCode, locale: locale)
                        edge = .alert
                    } else if row.spent * 10 >= row.budget * 9 {
                        tag = .nearLimit
                        edge = .warn
                    }
                }

                guard let items = list.itemCount, let bought = list.purchasedCount, items > 0 else {
                    shopping.append(makeEntry(list, tag: tag, edge: edge, detail: .quiet(.noItemsYet), name: name))
                    continue
                }
                if bought >= items {
                    // Everything bought: quiet detail, no spend figures.
                    done.append(makeEntry(list, tag: tag, edge: edge, detail: .quiet(.allBought), name: name))
                } else {
                    let counts = DashboardCounts(
                        itemCount: items, purchasedCount: bought, openCount: items - bought, spentOfLimit: spentOfLimit
                    )
                    shopping.append(makeEntry(list, tag: tag, edge: edge, detail: .counts(counts), name: name))
                }
            case .following(let canEditList):
                let tag: TagState = canEditList ? .coOwner : .viewer
                following.append(makeEntry(
                    list, tag: tag, edge: .none, detail: .quiet(.forName(list.recipient.displayName))
                ))
            }
        }

        let all: [(DashboardSectionKind, [DashboardEntry])] = [
            (.shopping, shopping), (.done, done), (.own, own), (.following, following)
        ]
        return DashboardContent(
            sections: all.filter { !$0.1.isEmpty }.map { DashboardSection(kind: $0.0, entries: $0.1) },
            archivedCount: lists.count - active.count
        )
    }
}
