//
//  ListDetailHeaderView.swift
//  ChristmasTracker
//
//  LST1-6b / spec 02 section 4: the list detail header on the shared brand-green `HeaderBackground`. A nav row of
//  up to three 44pt circle buttons (back always, the menu only when it has rows, the plus only when there is a
//  plus action), the title block (avatar tile, title, meta line, optional theme line), a divider, the optional
//  tone chip as a `Tag` (drawn only; its words are read inside the sentence element), the state sentence
//  (`HeaderSentenceView`, one element) and, for the sighted view with items, three strong stat cells. The header owns the cell layout as the Dashboard header does: three in a row
//  when they fit, two then one when they do not, one column at accessibility sizes (`ListDetailStatLayout`).
//  Everything here is drawn from the content model; the taps are parameters (wired in LST1-6c).
//

import SwiftUI

struct ListDetailHeaderView: View {
    let content: ListDetailScreenContent
    let hue: PersonHue
    let onBack: () -> Void
    let onMenu: () -> Void
    let onAdd: () -> Void
    /// LST1-6c (F1): true when the items could not be loaded; the chip, the sentence and the stat cells would
    /// describe a list with zero items, so they are not drawn.
    var hidesSummary = false

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            navRow
            titleBlock
            if !hidesSummary {
                divider
                summary
            }
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { HeaderBackground() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("list.header")
    }

    /// The chip, the state sentence and, for a sighted list with items, the stat cells.
    @ViewBuilder
    private var summary: some View {
        if let chip = content.sentence.chip {
            // Drawn only: its words are read as part of the sentence element (spec 10).
            Tag(state: chip.tagState)
                .accessibilityHidden(true)
        }
        HeaderSentenceView(
            headline: content.sentence.headline, supporting: content.sentence.supporting,
            displayHeadline: content.sentence.displayHeadline,
            displaySupporting: content.sentence.displaySupporting,
            iconName: content.sentence.tone.iconName, chip: nil, identifier: "list.sentence",
            spokenChipText: content.sentence.chip?.text
        )
        if !content.statCells.isEmpty {
            statCells
        }
    }

    // MARK: Nav row

    private var buttons: ListDetailHeaderButtons {
        ListDetailHeaderButtons(actions: content.actions)
    }

    /// Back on the left, the menu and the plus on the right. When the three circles do not fit (they scale with
    /// the text) the menu and the plus take a row of their own, and then each button its own row.
    private var navRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: AppSpacing.md) {
                backButton
                Spacer(minLength: AppSpacing.md)
                trailingButtons
            }
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                backButton
                trailingButtons.frame(maxWidth: .infinity, alignment: .trailing)
            }
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                backButton
                menuButton
                addButton
            }
        }
    }

    private var backButton: some View {
        circle(buttons.back, action: onBack)
    }

    private var trailingButtons: some View {
        HStack(spacing: AppSpacing.md) {
            menuButton
            addButton
        }
    }

    @ViewBuilder
    private var menuButton: some View {
        if let menu = buttons.menu {
            circle(menu, action: onMenu)
        }
    }

    @ViewBuilder
    private var addButton: some View {
        if let add = buttons.add {
            circle(add, action: onAdd)
        }
    }

    private func circle(_ button: ListDetailHeaderButton, action: @escaping () -> Void) -> some View {
        CircleIconButton(iconName: button.iconName, label: button.label, action: action)
            .accessibilityIdentifier(button.identifier)
    }

    // MARK: Title block

    private var titleBlock: some View {
        let layout = ListDetailHeaderLayout.stacksAvatar(dynamicTypeSize: dynamicTypeSize)
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.sm))
            : AnyLayout(HStackLayout(alignment: ListDetailHeaderLayout.avatarAlignment, spacing: AppSpacing.md))
        return layout {
            avatar
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(content.title)
                    .appText(.screenTitle)
                    .foregroundStyle(HeaderGradientSpec.textColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("list.title")
                Text(content.metaLine.display)
                    .appText(.secondary)
                    .foregroundStyle(HeaderGradientSpec.textColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(content.metaLine.plain)
                    .accessibilityIdentifier("list.meta")
                if let theme = content.themeLine {
                    Text(theme)
                        .appText(.secondary)
                        .foregroundStyle(HeaderGradientSpec.textColor)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("list.theme")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var avatar: some View {
        let state = AvatarTileState(
            name: content.avatarInitial, style: content.avatarIsOwnList ? .own : .person(hue)
        )
        // G1: the tile follows the text size but stops at AppSize.headerAvatarMax (72pt).
        return AvatarTile(
            state: state, maxSize: AppSize.headerAvatarMax, iconName: content.avatarIsOwnList ? AppIcons.gift : nil
        )
        .overlay { Color.clear.accessibilityIdentifier(ListDetailHeaderLayout.avatarIdentifier) }
    }

    private var divider: some View {
        Rectangle()
            .fill(HeaderGradientSpec.motifColor)
            .frame(height: AppCardStyle.borderWidth)
            .accessibilityHidden(true)
    }

    // MARK: Stat cells

    /// Three in a row when they fit, two then one when they do not, one column at accessibility sizes.
    @ViewBuilder
    private var statCells: some View {
        let candidates = ListDetailStatLayout.candidates(dynamicTypeSize: dynamicTypeSize)
        if candidates.count == 1, let only = candidates.first {
            cellRows(only)
        } else {
            ViewThatFits(in: .horizontal) {
                cellRows(.threeAcrossEqual)
                cellRows(.threeAcross)
                cellRows(.twoThenOne)
                cellRows(.column)
            }
        }
    }

    private func cellRows(_ layout: ListDetailStatLayout) -> some View {
        var rows: [[ListDetailStatCell]] = []
        var start = 0
        for size in layout.rowSizes(cellCount: content.statCells.count) {
            rows.append(Array(content.statCells[start..<(start + size)]))
            start += size
        }
        return VStack(spacing: AppSpacing.sm) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                cellRow(row, equalWidth: layout.usesEqualWidth)
            }
        }
    }

    @ViewBuilder
    private func cellRow(_ row: [ListDetailStatCell], equalWidth: Bool) -> some View {
        if equalWidth {
            EqualWidthRow(spacing: AppSpacing.sm) {
                ForEach(row, id: \.kind) { cell in
                    statCell(cell)
                }
            }
        } else {
            HStack(alignment: .top, spacing: AppSpacing.sm) {
                ForEach(row, id: \.kind) { cell in
                    statCell(cell)
                }
            }
        }
    }

    private func statCell(_ cell: ListDetailStatCell) -> some View {
        StatCell(state: ListDetailStatCellMapping.state(for: cell))
            .accessibilityLabel(cell.accessibilityLabel)
            .accessibilityIdentifier(ListDetailStatCellMapping.identifier(for: cell.kind))
    }
}

// MARK: - Previews

private struct HeaderPreview: View {
    let scenario: ListDetailBodyScenario

    var body: some View {
        ScrollView {
            ListDetailHeaderView(
                content: scenario.content(), hue: .c4, onBack: {}, onMenu: {}, onAdd: {}
            )
        }
        .background(Color.backgroundPrimaryColor)
    }
}

#Preview("Header, shopper") {
    HeaderPreview(scenario: .shopper)
}

#Preview("Header, over budget, dark") {
    HeaderPreview(scenario: .overBudget)
        .preferredColorScheme(.dark)
}

#Preview("Header, stress, largest text") {
    HeaderPreview(scenario: .stress)
        .dynamicTypeSize(.accessibility5)
}

#Preview("Header, recipient") {
    HeaderPreview(scenario: .recipient)
}

#Preview("Header, viewer, largest text") {
    HeaderPreview(scenario: .viewer)
        .dynamicTypeSize(.accessibility5)
}
