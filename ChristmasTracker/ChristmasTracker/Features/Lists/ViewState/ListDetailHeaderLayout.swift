//
//  ListDetailHeaderLayout.swift
//  ChristmasTracker
//
//  LST1-6b / spec 02 section 4: the pure rules behind the list detail header. Which stat cell layouts the header
//  tries at a Dynamic Type size (three across, two then one, one column), how many cells each row takes, which of
//  the three circle buttons show (back always, the menu only when it has rows, the plus only when there is a plus
//  action) with their labels and identifiers, and how a cell of the content model becomes the shared StatCell
//  state. BY YOU uses the BOUGHT metric colour (spec 4.4).
//

import Foundation
import SwiftUI

// MARK: - Title block

nonisolated enum ListDetailHeaderLayout {
    /// At accessibility sizes the avatar tile sits above the title, not beside it, so a long title keeps the
    /// whole width and is never broken inside a word. Below them the tile sits beside the title.
    /// Beside the title the avatar tile aligns to the top of the title block (its first line), not the centre, so
    /// a wrapped title does not push the tile down (POLISH1-4, B5).
    static let avatarAlignment: VerticalAlignment = .top

    /// Identifier of the header avatar tile's frame, for UI tests (G1).
    static let avatarIdentifier = "list.header.avatar"

    static func stacksAvatar(dynamicTypeSize: DynamicTypeSize) -> Bool {
        dynamicTypeSize.isAccessibilitySize
    }
}

// MARK: - Stat cell layout

nonisolated enum ListDetailStatLayout: Equatable, Sendable {
    /// Three in a row at equal widths, three in a row at natural widths, two then one, one column.
    case threeAcrossEqual, threeAcross, twoThenOne, column

    /// The layouts to try, most compact first. At accessibility sizes only the column: the cells keep their full
    /// number on one line, so they are given the whole width. Below them the header lets the view pick the first
    /// one that fits (as the Dashboard header does).
    static func candidates(dynamicTypeSize: DynamicTypeSize) -> [ListDetailStatLayout] {
        dynamicTypeSize.isAccessibilitySize ? [.column] : [.threeAcrossEqual, .threeAcross, .twoThenOne, .column]
    }

    /// In a row of several cells every cell is as wide as the widest one needs (the row then splits the width it
    /// is given equally), so OVER BY, with its longer sub line, is not wider than the other two.
    static func equalColumnWidth(idealWidths: [CGFloat]) -> CGFloat {
        idealWidths.max() ?? .zero
    }

    /// True when the cells of a row share one width (the row is an `EqualWidthRow`).
    var usesEqualWidth: Bool { self == .threeAcrossEqual }

    /// The width this layout needs for cells of the given natural widths.
    func requiredWidth(cellWidths: [CGFloat], spacing: CGFloat) -> CGFloat {
        var start = 0
        var widest: CGFloat = .zero
        for size in rowSizes(cellCount: cellWidths.count) {
            let row = Array(cellWidths[start..<(start + size)])
            start += size
            let gaps = spacing * CGFloat(max(row.count - 1, 0))
            let needed = usesEqualWidth
                ? Self.equalColumnWidth(idealWidths: row) * CGFloat(row.count) + gaps
                : row.reduce(.zero, +) + gaps
            widest = max(widest, needed)
        }
        return widest
    }

    /// The first candidate whose width fits `available`, or the column when none does. The header lets
    /// `ViewThatFits` measure the same order; this is the rule it follows, pinned by tests with known widths.
    static func pick(
        cellWidths: [CGFloat], spacing: CGFloat, available: CGFloat, dynamicTypeSize: DynamicTypeSize
    ) -> ListDetailStatLayout {
        candidates(dynamicTypeSize: dynamicTypeSize).first {
            $0.requiredWidth(cellWidths: cellWidths, spacing: spacing) <= available
        } ?? .column
    }

    /// How many cells each row takes. The sizes add up to `cellCount` and no row is empty.
    func rowSizes(cellCount: Int) -> [Int] {
        guard cellCount > 0 else { return [] }
        switch self {
        case .threeAcrossEqual, .threeAcross:
            return [cellCount]
        case .twoThenOne:
            let first = min(2, cellCount)
            return cellCount > first ? [first, cellCount - first] : [first]
        case .column:
            return Array(repeating: 1, count: cellCount)
        }
    }
}

// MARK: - Stat cell mapping

nonisolated enum ListDetailStatCellMapping {

    /// The shared cell state: strong tint, the words and numbers as drawn. BOUGHT and BY YOU are the bought
    /// metric colour, SPENT the spent one.
    static func state(for cell: ListDetailStatCell) -> StatCellState {
        StatCellState(
            label: cell.label, value: cell.displayValue, subLine: cell.displaySub,
            metric: metric(for: cell.kind), tone: tone(for: cell.tone), strength: .strong
        )
    }

    static func metric(for kind: ListDetailStatCell.Kind) -> MetricColor {
        switch kind {
        case .bought, .byYou: return .bought
        case .spent: return .spent
        }
    }

    static func tone(for tone: ListDetailTone) -> StatTone {
        switch tone {
        case .none, .calm, .neutral: return .normal
        case .warn: return .warn
        case .alert: return .alert
        }
    }

    static func identifier(for kind: ListDetailStatCell.Kind) -> String {
        switch kind {
        case .bought: return "list.stat.bought"
        case .byYou: return "list.stat.byYou"
        case .spent: return "list.stat.spent"
        }
    }
}

// MARK: - Header buttons

nonisolated struct ListDetailHeaderButton: Equatable, Sendable {
    let iconName: String
    let label: String
    let identifier: String
}

nonisolated struct ListDetailHeaderButtons: Equatable, Sendable {
    /// Always shown.
    let back: ListDetailHeaderButton
    /// Nil when the menu has no rows.
    let menu: ListDetailHeaderButton?
    /// Nil when there is no plus action (archived, viewer, no create flag).
    let add: ListDetailHeaderButton?

    init(actions: ListDetailActions) {
        back = ListDetailHeaderButton(iconName: AppIcons.back, label: "Back to Lists", identifier: "list.back")
        menu = actions.menuRows.isEmpty
            ? nil
            : ListDetailHeaderButton(iconName: AppIcons.menu, label: "List actions", identifier: "list.menu")
        switch actions.plus {
        case .addItem:
            add = ListDetailHeaderButton(iconName: AppIcons.plus, label: "Add item", identifier: "list.add")
        case .addSurprise:
            add = ListDetailHeaderButton(iconName: AppIcons.plus, label: "Add a surprise gift", identifier: "list.add")
        case nil:
            add = nil
        }
    }
}
