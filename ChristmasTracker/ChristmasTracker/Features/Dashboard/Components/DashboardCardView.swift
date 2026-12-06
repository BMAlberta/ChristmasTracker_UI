//
//  DashboardCardView.swift
//  ChristmasTracker
//
//  DSH1-S4 / spec 5.1: the Detailed card of one list. The whole card is ONE accessibility element
//  (`dashboard.card.<id>`): label "NAME. TITLE.", and for a list you can buy on a value with the numbers.
//  Your own list and the lists you follow have a label and no value; the types of the entry make that
//  structural (a quiet entry has no counts to draw, so no counts, bar or legend view is created for it).
//  The tag is its OWN element (`dashboard.tag.<id>`), a sibling of the card, and is not in the label.
//  The segmented bar is hidden from accessibility: the value carries the numbers.
//

import SwiftUI

struct DashboardCardView: View {
    let entry: DashboardEntry
    /// The person's hue; nil for your own list (brand green).
    let hue: PersonHue?
    let currencyCode: String
    let locale: Locale
    let onOpen: () -> Void
    /// The list view setting. Detailed is drawn here; Compact and Rows are DashboardDenseEntryView.
    var density: DashboardViewMode = .detailed

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @ViewBuilder
    var body: some View {
        if density == .detailed {
            detailedCard
        } else {
            DashboardDenseEntryView(
                entry: entry, hue: hue, density: density, currencyCode: currencyCode, locale: locale, onOpen: onOpen
            )
        }
    }

    private var detailedCard: some View {
        ZStack(alignment: .topTrailing) {
            // The drawn card is hidden from accessibility; a clear button over it is the ONE element: it has
            // the label, the value and the hint, and no children (so no text or bar is exposed inside it).
            cardBody
                .accessibilityHidden(true)
                .overlay {
                    Button(action: onOpen) {
                        Color.clear.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(DashboardEntryAccessibility.label(for: entry))
                    .optionalAccessibilityValue(
                        DashboardEntryAccessibility.value(for: entry, currencyCode: currencyCode, locale: locale)
                    )
                    .accessibilityHint(DashboardEntryAccessibility.hint(for: entry))
                    .accessibilityIdentifier(AccessibilityID.make("dashboard.card", id: entry.id))
                }

            if let tag = entry.tag, chipPlacement == .trailing {
                Tag(state: tag)
                    .padding(AppCardStyle.padding)
                    .allowsHitTesting(false)
                    .accessibilityIdentifier(AccessibilityID.make("dashboard.tag", id: entry.id))
            }
        }
        // Stacked: the real chip is drawn over the invisible slot below the name and title, as its own element.
        .overlayPreferenceValue(DashboardChipSlotKey.self) { anchor in
            GeometryReader { proxy in
                if chipPlacement == .stacked, let tag = entry.tag, let anchor {
                    let rect = proxy[anchor]
                    Tag(state: tag)
                        .frame(width: rect.width, height: rect.height, alignment: .leading)
                        .offset(x: rect.minX, y: rect.minY)
                        .allowsHitTesting(false)
                        .accessibilityIdentifier(AccessibilityID.make("dashboard.tag", id: entry.id))
                }
            }
        }
    }

    private var chipPlacement: DashboardCardChipPlacement {
        DashboardCardChipPlacement(isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)
    }

    // MARK: - Card

    private var cardBody: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            header
            switch entry.detail {
            case .counts(let counts):
                figures(counts)
                progress(counts)
            case .quiet(let quiet):
                quietLine(quiet)
            }
        }
        .frame(maxWidth: .infinity, minHeight: AppSize.minRowHeight, alignment: .leading)
        .appCard()
        .overlay {
            if let edgeColor {
                RoundedRectangle(cornerRadius: AppCardStyle.cornerRadius, style: .continuous)
                    .strokeBorder(edgeColor, lineWidth: AppCardStyle.borderWidth * 2)
            }
        }
        .contentShape(Rectangle())
    }

    private var edgeColor: Color? {
        switch entry.edge {
        case .none: return nil
        case .warn: return Color.highlightStrongColor
        case .alert: return Color.budgetOverColor
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack(alignment: .top, spacing: AppSpacing.md) {
                AvatarTile(state: AvatarTileState(name: entry.initial, style: hue.map { AvatarTileStyle.person($0) } ?? AvatarTileStyle.own))
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text(entry.displayName)
                        .appText(.rowTitle)
                        .foregroundStyle(Color.textPrimaryColor)
                    Text(entry.listTitle)
                        .appText(.secondary)
                        .foregroundStyle(Color.textMutedColor)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                // Trailing: the real tag is drawn over the card; this invisible copy keeps the words clear of it.
                if let tag = entry.tag, chipPlacement == .trailing {
                    Tag(state: tag).hidden()
                }
            }
            // Stacked: an invisible copy below the name and title holds the place of the real chip.
            if let tag = entry.tag, chipPlacement == .stacked {
                Tag(state: tag)
                    .hidden()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .anchorPreference(key: DashboardChipSlotKey.self, value: .bounds) { $0 }
            }
        }
    }

    // MARK: - Counts (only a list you can buy on has them)

    private func figures(_ counts: DashboardCounts) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.md))
            : AnyLayout(HStackLayout(alignment: .top, spacing: AppSpacing.md))
        return layout {
            CardFigure(label: "Items", value: "\(counts.itemCount)", subLine: nil, color: Color.textPrimaryColor)
            CardFigure(
                label: "Bought", value: "\(counts.purchasedCount)", subLine: DashboardCardWords.ofSubLine("\(counts.itemCount)"),
                color: MetricColor.bought.color
            )
            if let spentOfLimit = counts.spentOfLimit {
                CardFigure(
                    label: "Spent", value: money(spentOfLimit.spent), subLine: DashboardCardWords.ofSubLine(money(spentOfLimit.limit)),
                    color: MetricColor.spent.color
                )
            } else {
                CardFigure(
                    label: "Open", value: "\(counts.openCount)", subLine: "to buy", color: Color.textPrimaryColor
                )
            }
        }
    }

    private func progress(_ counts: DashboardCounts) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack(spacing: AppSpacing.sm) {
                Text("Item progress")
                    .appText(.statLabel)
                    .foregroundStyle(Color.textMutedColor)
                Spacer(minLength: AppSpacing.sm)
                Text(DashboardCardWords.progress(bought: counts.purchasedCount, total: counts.itemCount))
                    .appText(.secondary)
                    .foregroundStyle(Color.textPrimaryColor)
                Image(systemName: AppIcons.chevron)
                    .appText(.pillTag)
                    .foregroundStyle(Color.textMutedColor)
            }
            DashboardItemsBar(bought: counts.purchasedCount, total: counts.itemCount)
            HStack(spacing: AppSpacing.lg) {
                DashboardLegendItem(text: DashboardCardWords.legend("Bought", count: counts.purchasedCount), filled: true)
                DashboardLegendItem(text: DashboardCardWords.legend("Open", count: counts.openCount), filled: false)
            }
        }
    }

    // MARK: - Quiet entries (no numbers)

    private func quietLine(_ quiet: DashboardQuietText) -> some View {
        HStack(spacing: AppSpacing.sm) {
            if quiet == .allBought {
                Image(systemName: AppIcons.calm)
                    .appText(.secondary)
                    .foregroundStyle(MetricColor.bought.color)
            }
            Text(DashboardEntryAccessibility.quietWords(quiet))
                .appText(.secondary)
                .foregroundStyle(Color.textMutedColor)
            Spacer(minLength: AppSpacing.sm)
            Image(systemName: AppIcons.chevron)
                .appText(.pillTag)
                .foregroundStyle(Color.textMutedColor)
        }
    }

    private func money(_ value: Decimal) -> String {
        MoneyText.currency(value, code: currencyCode, locale: locale)
    }
}

// MARK: - Words for VoiceOver

/// The label, value and hint of an entry as plain functions, so the privacy rule is testable: only an entry
/// with counts has a value that carries numbers; an own or following entry has none.
nonisolated enum DashboardEntryAccessibility {

    static func label(for entry: DashboardEntry) -> String {
        "\(entry.displayName). \(entry.listTitle)."
    }

    static func value(for entry: DashboardEntry, currencyCode: String, locale: Locale) -> String? {
        switch entry.detail {
        case .counts(let counts):
            var words = "\(counts.purchasedCount) of \(counts.itemCount) bought"
            if let spentOfLimit = counts.spentOfLimit {
                let spent = MoneyText.currency(spentOfLimit.spent, code: currencyCode, locale: locale)
                let limit = MoneyText.currency(spentOfLimit.limit, code: currencyCode, locale: locale)
                words += ", spent \(spent) of \(limit)"
            }
            return words
        case .quiet(let quiet):
            // Words only, no numbers. Your own list and the lists you follow carry no value at all.
            switch quiet {
            case .noItemsYet, .allBought: return quietWords(quiet)
            case .yourList, .forName: return nil
            }
        }
    }

    static func hint(for entry: DashboardEntry) -> String {
        switch entry.detail {
        case .quiet(let quiet):
            switch quiet {
            case .yourList, .forName: return "\(quietWords(quiet)). Opens the list"
            case .noItemsYet, .allBought: return "Opens the list"
            }
        case .counts:
            return "Opens the list"
        }
    }

    static func quietWords(_ quiet: DashboardQuietText) -> String {
        switch quiet {
        case .noItemsYet: return "No items yet"
        case .allBought: return "All bought"
        case .yourList: return "Your list"
        case .forName(let name): return "For \(name)"
        }
    }
}

// MARK: - Parts

/// The bounds of the invisible slot the stacked chip is drawn over.
private struct DashboardChipSlotKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

private struct CardFigure: View {
    let label: String
    let value: String
    let subLine: String?
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(label)
                .appText(.statLabel)
                .foregroundStyle(Color.textMutedColor)
            Text(value)
                .appText(.rowTitle)
                .foregroundStyle(color)
            if let subLine {
                Text(subLine)
                    .appText(.secondary)
                    .foregroundStyle(Color.textMutedColor)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The legend swatch. The filled (Bought) swatch uses the bought metric color, the same as the item bar;
/// the person hue stays on the avatar tile and the budget bars.
struct DashboardLegendItem: View {
    /// The metric the filled swatch draws in; the same as `DashboardItemsBar.fillMetric`.
    static let filledMetric = MetricColor.bought

    let text: String
    let filled: Bool

    var body: some View {
        HStack(spacing: AppSpacing.xs) {
            Capsule()
                .fill(filled ? Self.filledMetric.color : Color.openSegmentColor)
                .frame(width: AppSpacing.md, height: AppSpacing.sm)
                .accessibilityHidden(true)
            Text(text)
                .appText(.secondary)
                .foregroundStyle(Color.textPrimaryColor)
        }
    }
}

/// The item progress bar: one segment per item up to 16 items, a continuous bar above that.
/// Hidden from accessibility; the card's value carries the numbers.
struct DashboardItemsBar: View {
    static let segmentLimit = 16
    private static let height = AppSpacing.sm

    let bought: Int
    let total: Int

    /// Filled segments always use the bought metric color (meaning, not identity).
    static let fillMetric: MetricColor = .bought

    var body: some View {
        Group {
            if total <= Self.segmentLimit {
                HStack(spacing: AppSpacing.xs) {
                    ForEach(0..<max(total, 0), id: \.self) { index in
                        Capsule().fill(index < bought ? fillColor : Color.openSegmentColor)
                    }
                }
            } else {
                Capsule()
                    .fill(Color.openSegmentColor)
                    .overlay(alignment: .leading) {
                        GeometryReader { proxy in
                            Capsule()
                                .fill(fillColor)
                                .frame(width: proxy.size.width * fraction)
                        }
                    }
            }
        }
        .frame(height: Self.height)
        .accessibilityHidden(true)
    }

    private var fillColor: Color { Self.fillMetric.color }

    private var fraction: CGFloat {
        guard total > 0 else { return 0 }
        return CGFloat(min(max(bought, 0), total)) / CGFloat(total)
    }
}

#Preview("Cards") {
    let locale = Locale(identifier: "en_US")
    let counts = DashboardCounts(
        itemCount: 12, purchasedCount: 8, openCount: 4,
        spentOfLimit: SpentOfLimit(spent: 280, limit: 300)
    )
    return ScrollView {
        VStack(spacing: AppSpacing.md) {
            DashboardCardView(
                entry: DashboardEntry(
                    id: "a", personID: "p1", displayName: "Tommy D.", listTitle: "Tommy's Wishes", initial: "T",
                    tag: .nearLimit, edge: .warn, detail: .counts(counts)
                ),
                hue: .c1, currencyCode: DashboardDefaults.currencyCode, locale: locale, onOpen: {}
            )
            DashboardCardView(
                entry: DashboardEntry(
                    id: "b", personID: "me", displayName: "Me", listTitle: "My Wish List", initial: "M",
                    tag: .sharedWith(count: 2), edge: .none, detail: .quiet(.yourList)
                ),
                hue: nil, currencyCode: DashboardDefaults.currencyCode, locale: locale, onOpen: {}
            )
            DashboardCardView(
                entry: DashboardEntry(
                    id: "c", personID: "p2", displayName: "Jordan", listTitle: "Jordan's List", initial: "J",
                    tag: nil, edge: .none, detail: .quiet(.allBought)
                ),
                hue: .c5, currencyCode: DashboardDefaults.currencyCode, locale: locale, onOpen: {}
            )
        }
        .padding(AppSpacing.lg)
    }
    .background(Color.backgroundPrimaryColor)
}
