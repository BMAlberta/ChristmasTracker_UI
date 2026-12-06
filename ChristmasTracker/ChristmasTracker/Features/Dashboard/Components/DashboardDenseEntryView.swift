//
//  DashboardDenseEntryView.swift
//  ChristmasTracker
//
//  DSH1-S5 / spec 5.2 and 5.3: one list in the Compact card density or in the Rows density. It follows the
//  accessibility contract of the Detailed card (DashboardCardView): ONE element per entry (a clear button
//  over the drawn content, with the label and value of `DashboardEntryAccessibility`), the drawn texts,
//  avatar and bar hidden from VoiceOver, and the tag its OWN element (`dashboard.tag.<id>`), a sibling of the
//  entry and not in its label. Own and following entries only have a quiet detail, so no counts exist for
//  them to draw.
//
//  Compact: its own card, smaller avatar, name, one meta line, the tag or a chevron, and the segmented bar
//  when the list has counts. Rows: the same line without a card and without the bar, inside the grouped card
//  of its section (DashboardGroupedRows); when a tag shows, its icon replaces the initial in the avatar.
//  At accessibility text sizes the avatar and the chevron are dropped and the tag sits under the words, so
//  nothing is squeezed into a narrow column.
//

import SwiftUI

struct DashboardDenseEntryView: View {
    let entry: DashboardEntry
    let hue: PersonHue?
    /// `.compact` or `.rows`.
    let density: DashboardViewMode
    let currencyCode: String
    let locale: Locale
    let onOpen: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isRows: Bool { density == .rows }
    private var isLargeText: Bool { dynamicTypeSize.isAccessibilitySize }

    /// The height of the content so that the entry is at least `AppSize.minRowHeight` high with its padding.
    private static let contentMinHeight = AppSize.minRowHeight - 2 * AppCardStyle.padding

    var body: some View {
        framed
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
                .accessibilityIdentifier(AccessibilityID.make(isRows ? "dashboard.row" : "dashboard.card", id: entry.id))
            }
    }

    @ViewBuilder
    private var framed: some View {
        let content = VStack(alignment: .leading, spacing: AppSpacing.sm) {
            topLine
            if !isRows, case .counts(let counts) = entry.detail {
                DashboardItemsBar(bought: counts.purchasedCount, total: counts.itemCount)
            }
        }
        .frame(maxWidth: .infinity, minHeight: Self.contentMinHeight, alignment: .leading)

        if isRows {
            content.padding(AppCardStyle.padding)
        } else {
            content
                .appCard()
                .overlay {
                    if let edgeColor {
                        RoundedRectangle(cornerRadius: AppCardStyle.cornerRadius, style: .continuous)
                            .strokeBorder(edgeColor, lineWidth: AppCardStyle.borderWidth * 2)
                    }
                }
        }
    }

    private var edgeColor: Color? {
        switch entry.edge {
        case .none: return nil
        case .warn: return Color.highlightStrongColor
        case .alert: return Color.budgetOverColor
        }
    }

    // MARK: - Line

    private var topLine: some View {
        let layout = isLargeText
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .center, spacing: AppSpacing.md))
        return layout {
            if !isLargeText {
                avatar.accessibilityHidden(true)
            }
            words
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
            if let tag = entry.tag {
                Tag(state: tag)
                    .accessibilityIdentifier(AccessibilityID.make("dashboard.tag", id: entry.id))
            } else if !isLargeText {
                Image(systemName: AppIcons.chevron)
                    .appText(.pillTag)
                    .foregroundStyle(Color.textMutedColor)
                    .accessibilityHidden(true)
            }
        }
    }

    private var avatar: some View {
        AvatarTile(
            state: AvatarTileState(name: entry.initial, style: hue.map { AvatarTileStyle.person($0) } ?? AvatarTileStyle.own),
            size: AppSize.avatarSmall,
            iconName: isRows ? entry.tag?.resolvedIcon : nil,
            tagColors: isRows ? entry.tag.flatMap { TagTileColors(tone: $0.tone) } : nil
        )
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(entry.displayName)
                .appText(.rowTitle)
                .foregroundStyle(Color.textPrimaryColor)
            Text(DashboardEntryMeta.line(for: entry, currencyCode: currencyCode, locale: locale))
                .appText(.secondary)
                .foregroundStyle(Color.textMutedColor)
        }
    }
}

// MARK: - Meta line

/// The one meta line of Compact cards and rows. Only an entry with counts has numbers; the others show their
/// quiet words ("Your list", "For NAME", "All bought", "No items yet"). The per-list "k by you" count is an open
/// data ask (S4 report), so it is not in the line yet.
nonisolated enum DashboardEntryMeta {
    static func line(for entry: DashboardEntry, currencyCode: String, locale: Locale) -> String {
        switch entry.detail {
        case .counts(let counts):
            var line = DashboardCardWords.progress(bought: counts.purchasedCount, total: counts.itemCount) + " bought"
            if let spentOfLimit = counts.spentOfLimit {
                let spent = MoneyText.currency(spentOfLimit.spent, code: currencyCode, locale: locale)
                let limit = MoneyText.currency(spentOfLimit.limit, code: currencyCode, locale: locale)
                line += " \u{00B7} " + NonBreakingText.joined(spent, "of", limit)
            }
            return line
        case .quiet(let quiet):
            return DashboardEntryAccessibility.quietWords(quiet)
        }
    }
}

extension View {
    /// Sets the accessibility value only when there is one, so an entry without numbers has no value.
    @ViewBuilder
    func optionalAccessibilityValue(_ value: String?) -> some View {
        if let value {
            accessibilityValue(value)
        } else {
            self
        }
    }
}
