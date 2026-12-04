//
//  ListDetailComponentGallery.swift
//  ChristmasTracker
//
//  LST1-5d: a UI-test-only gallery of the list detail components (LST1-5a to 5c), so they can be looked at
//  before LST1-6 wires them to a screen. Reached only with the launch argument -uiTestComponentGallery, which
//  UITestLaunchOptions.parse ignores in production (it returns `.none` there), so a release build never shows
//  it. Real components and real view-state types with fixture words; no new visual design.
//

import SwiftUI

/// A toast sleeper that never finishes, so the gallery toast stays on screen for the screenshots.
nonisolated private struct ParkedToastSleeper: ToastSleeping {
    func sleep(for duration: Duration) async throws {
        try await Task.sleep(for: .seconds(86_400))
    }
}

/// A row that stays one row when it fits the width and becomes a column when it does not (always a column at
/// accessibility sizes), so the gallery never exceeds the viewport and every component keeps its natural width.
private struct FitRow<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            column
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: spacing) { content() }
                column
            }
        }
    }

    private var column: some View {
        VStack(alignment: .leading, spacing: spacing) { content() }
    }
}

struct ListDetailComponentGallery: View {
    @State private var presenter = ToastPresenter(sleeper: ParkedToastSleeper())
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.xl) {
                statCells
                tags
                sentences
                headerBackground
                pills
                priority
                groupHeaders
                viewSwitches
                skeleton
                galleryGrid
                toastSection
            }
            .padding(AppSpacing.lg)
        }
        .background(Color.backgroundPrimaryColor)
        .accessibilityIdentifier("gallery.root")
        .toast(presenter)
    }

    /// The toast shows only while this last section is on screen, so it never covers another component.
    private var toastSection: some View {
        section("Toast (shown only while this section is on screen)") {
            Text("End of gallery")
                .appText(.secondary)
                .foregroundStyle(Color.textMutedColor)
                .accessibilityIdentifier("gallery.end")
            // Room for the toast overlay under the marker.
            Color.clear
                .frame(height: AppSpacing.xxxl * 4)
                .onScrollVisibilityChange(threshold: 0.5) { visible in
                    if visible {
                        presenter.show("Purchase recorded")
                    } else {
                        presenter.dismiss()
                    }
                }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text(title)
                .appText(.secondary)
                .foregroundStyle(Color.textMutedColor)
                .accessibilityIdentifier("gallery.section.\(title)")
            content()
        }
    }

    // MARK: Stat cells

    private var statCells: some View {
        section("Stat cells (strong, warn, alert)") {
            VStack(spacing: AppSpacing.sm) {
                FitRow(spacing: AppSpacing.sm) {
                    StatCell(state: StatCellState(
                        label: "Bought", value: "4 of 9", subLine: "items", metric: .bought, tone: .normal, strength: .strong))
                    StatCell(state: StatCellState(
                        label: "By you", value: "2", subLine: "of 4 bought", metric: .bought, tone: .normal, strength: .strong))
                }
                FitRow(spacing: AppSpacing.sm) {
                    StatCell(state: StatCellState(
                        label: "Spent", value: "$142.50", subLine: "of $200.00", metric: .spent, tone: .normal, strength: .strong))
                    StatCell(state: StatCellState(
                        label: "Spent", value: "$142.50", subLine: "near $150.00", metric: .spent, tone: .warn, strength: .strong))
                }
                StatCell(state: StatCellState(
                    label: "Over by", value: "$12.00", subLine: "limit $50.00", metric: .spent, tone: .alert, strength: .strong))
            }
        }
    }

    // MARK: Tags

    private var tags: some View {
        section("Tags") {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                FitRow(spacing: AppSpacing.sm) {
                    Tag(state: TagState(text: "Calm", tone: .calm))
                    Tag(state: TagState(text: "Neutral", tone: .neutral))
                    Tag(state: TagState(text: "Warn", tone: .warn))
                    Tag(state: TagState(text: "Alert", tone: .alert))
                }
                FitRow(spacing: AppSpacing.sm) {
                    Tag(state: .archived)
                    Tag(state: .allBought)
                }
            }
        }
    }

    // MARK: Header sentences

    private struct SentenceSample: Identifiable {
        let id: String
        let tone: ListDetailTone
        let headline: String
        let supporting: String
        let chip: ListDetailChip?
    }

    private static let sentenceSamples: [SentenceSample] = [
        SentenceSample(id: "none", tone: .none, headline: "3 items still to buy", supporting: "Mia's list has 9 items.", chip: nil),
        SentenceSample(
            id: "calm", tone: .calm, headline: "Everything's bought", supporting: "All 6 items on Mia's list are covered.",
            chip: ListDetailChip(text: "All bought", tone: .calm)),
        SentenceSample(
            id: "warn", tone: .warn, headline: "Close to the limit", supporting: "You've spent $45.00 of $50.00.",
            chip: ListDetailChip(text: "Near limit", tone: .warn)),
        SentenceSample(
            id: "alert", tone: .alert, headline: "Over budget", supporting: "The limit is $50.00 and you've spent $60.00.",
            chip: ListDetailChip(text: "Over by $10.00", tone: .alert)),
        SentenceSample(
            id: "neutral", tone: .neutral, headline: "This list is archived",
            supporting: "It's read-only now. You can still look through it.",
            chip: ListDetailChip(text: "Archived", tone: .neutral)),
        SentenceSample(
            id: "long", tone: .warn,
            headline: "Close to the limit for Alexandria-Josephine's birthday list",
            supporting: "You've spent $1,245.00 of $1,300.00 across 14 items on this list so far.",
            chip: ListDetailChip(text: "Near limit", tone: .warn))
    ]

    private var sentences: some View {
        section("Header sentences (none, calm, warn, alert, neutral)") {
            VStack(spacing: AppSpacing.md) {
                ForEach(Self.sentenceSamples) { sample in
                    HeaderSentenceView(
                        headline: sample.headline, supporting: sample.supporting,
                        displayHeadline: sample.headline, displaySupporting: sample.supporting,
                        iconName: sample.tone.iconName, chip: sample.chip?.tagState,
                        identifier: "gallery.sentence.\(sample.id)"
                    )
                    .padding(AppSpacing.lg)
                    .background { HeaderBackground() }
                }
            }
        }
    }

    private var headerBackground: some View {
        section("Header background") {
            Color.clear
                .frame(height: AppSpacing.xxxl * 4)
                .frame(maxWidth: .infinity)
                .background { HeaderBackground() }
        }
    }

    // MARK: Item parts

    private var pills: some View {
        section("Item state pills") {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                ItemStatePill(.partial(bought: 2, of: 3))
                ItemStatePill(.boughtByYou)
                ItemStatePill(.alreadyBought)
                ItemStatePill(.surprise)
                ItemStatePill(.wrapped)
                ItemStatePill(.gifted)
                Text("Surprise combined with each state")
                    .appText(.secondary)
                    .foregroundStyle(Color.textMutedColor)
                FitRow(spacing: AppSpacing.sm) {
                    ItemStatePill(.partial(bought: 2, of: 3))
                    ItemStatePill(.surprise)
                }
                FitRow(spacing: AppSpacing.sm) {
                    ItemStatePill(.boughtByYou)
                    ItemStatePill(.surprise)
                }
                FitRow(spacing: AppSpacing.sm) {
                    ItemStatePill(.alreadyBought)
                    ItemStatePill(.surprise)
                }
            }
        }
    }

    private var priority: some View {
        section("Priority (high, medium, low in two hues)") {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                ForEach([PersonHue.c1, PersonHue.c4], id: \.self) { hue in
                    FitRow(spacing: AppSpacing.lg) {
                        PriorityLabel(state: PriorityBarsState(priority: .high, hue: hue))
                        PriorityLabel(state: PriorityBarsState(priority: .medium, hue: hue))
                        PriorityLabel(state: PriorityBarsState(priority: .low, hue: hue))
                    }
                }
            }
        }
    }

    private func groupState(_ kind: ListDetailGroupKind, count: Int, title: String = "Items") -> ListGroupHeaderState {
        ListGroupHeaderState(kind: kind, count: count, hue: .c4, recipientName: "Mia", flatTitle: title)
    }

    private var groupHeaders: some View {
        section("Group headers (open with switch, bought, surprises with note, flat)") {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                ListGroupHeader(state: groupState(.open, count: 3)) {
                    ListItemViewSwitch(selection: .detailed, onSelect: { _ in })
                }
                ListGroupHeader(state: groupState(.bought, count: 12))
                ListGroupHeader(state: groupState(.surprises, count: 1))
                ListGroupHeader(state: groupState(.flat, count: 5, title: "Your items"))
                ListGroupHeader(state: ListGroupHeaderState(
                    kind: .surprises, count: 12, hue: .c4,
                    recipientName: "Alexandria-Josephine Montgomery-Whitfield", flatTitle: "Items"))
            }
        }
    }

    // MARK: View switches

    private var viewSwitches: some View {
        section("View switches (item view: detailed, compact, gallery; Dashboard)") {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                ForEach(ListItemViewMode.allCases, id: \.self) { mode in
                    ListItemViewSwitch(selection: mode, onSelect: { _ in })
                }
                DashboardViewSwitch(selection: .compact, onSelect: { _ in })
            }
        }
    }

    // MARK: Skeleton, grid

    private var skeleton: some View {
        section("List detail skeleton") {
            ListDetailSkeleton()
        }
    }

    private var galleryGrid: some View {
        section("Gallery grid (GalleryLayout.columns)") {
            LazyVGrid(columns: GalleryLayout.columns(dynamicTypeSize: dynamicTypeSize), spacing: AppSpacing.md) {
                ForEach(1...4, id: \.self) { index in
                    Text("Tile \(index)")
                        .appText(.body)
                        .foregroundStyle(Color.textPrimaryColor)
                        .frame(maxWidth: .infinity, minHeight: AppSpacing.xxxl * 3, alignment: .center)
                        .appCard()
                }
            }
        }
    }
}

#Preview("List detail component gallery") {
    ListDetailComponentGallery()
}
