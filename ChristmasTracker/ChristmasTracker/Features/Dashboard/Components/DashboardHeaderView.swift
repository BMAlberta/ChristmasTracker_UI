//
//  DashboardHeaderView.swift
//  ChristmasTracker
//
//  DSH1-S4 / spec 3: the dashboard header. Countdown pill (left) and the plus button (right), the
//  greeting, the state sentence (one accessibility element: headline, supporting line, tone chip words)
//  and the three stat cells (one element each, wrapping to two rows at larger Dynamic Type). While the
//  first load runs the sentence and the cells are skeleton blocks and ONE element, `dashboard.loading`,
//  says so for VoiceOver (busy, static under Reduce Motion).
//
//  DSH1b-S1: the background is the brand-green gradient with rounded bottom corners and a faint snowflake
//  motif at 16% opacity (decorative, hidden from VoiceOver). In dark mode it is a tinted dark green with the
//  text color on top. The words, the sentence icon and the motif use `HeaderGradientSpec.textColor`
//  (on-primary in light, text in dark). The pill, the plus button and the stat cells keep their own
//  opaque fills, so their contrast does not depend on the gradient.
//

import SwiftUI

struct DashboardHeaderView: View {
    let header: DashboardHeaderState
    let onCreate: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            topRow
            Text(header.greeting)
                .appText(.screenTitle)
                .foregroundStyle(HeaderGradientSpec.textColor)
                .accessibilityAddTraits(.isHeader)
            if let sentence = header.sentence, let cells = header.cells {
                HeaderSentenceView(
                    headline: sentence.headline, supporting: sentence.supporting,
                    displayHeadline: sentence.displayHeadline, displaySupporting: sentence.displaySupporting,
                    iconName: sentence.iconName, chip: sentence.chipTag, identifier: "dashboard.sentence"
                )
                statCells(cells)
            } else {
                DashboardHeaderSkeleton()
            }
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { HeaderBackground() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("dashboard.header")
    }

    /// Pill and plus button. At accessibility sizes they do not share a row: the plus button keeps the
    /// trailing top corner and the pill takes its own row below it, with the whole width, so its words wrap
    /// only at spaces (a pill squeezed beside the button broke inside "Christmas" and grew tall).
    @ViewBuilder
    private var topRow: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                plusButton.frame(maxWidth: .infinity, alignment: .trailing)
                pillView
            }
        } else {
            HStack(alignment: .center, spacing: AppSpacing.md) {
                pillView
                Spacer(minLength: AppSpacing.md)
                plusButton
            }
        }
    }

    @ViewBuilder
    private var pillView: some View {
        if let pill = header.pill {
            CountdownPillView(text: pill.text, iconName: pill.iconName, isEmphasized: pill.isEmphasized)
                .accessibilityIdentifier(pill.isEmphasized ? "dashboard.pillSoon" : "dashboard.pill")
        }
    }

    private var plusButton: some View {
        CircleIconButton(iconName: AppIcons.plus, label: "Create list", action: onCreate)
            .accessibilityIdentifier("dashboard.new")
    }

    /// The cells keep their full number on one line, so they get the room it needs: three in a row when
    /// they fit, otherwise two and one, otherwise one cell on each row (always at accessibility sizes).
    @ViewBuilder
    private func statCells(_ cells: DashboardStatCells) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            column(cells)
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: AppSpacing.sm) {
                    bought(cells)
                    spent(cells)
                    budget(cells)
                }
                VStack(spacing: AppSpacing.sm) {
                    HStack(alignment: .top, spacing: AppSpacing.sm) {
                        bought(cells)
                        spent(cells)
                    }
                    budget(cells)
                }
                column(cells)
            }
        }
    }

    private func column(_ cells: DashboardStatCells) -> some View {
        VStack(spacing: AppSpacing.sm) {
            bought(cells)
            spent(cells)
            budget(cells)
        }
    }

    private func bought(_ cells: DashboardStatCells) -> some View {
        StatCell(state: cells.bought).accessibilityIdentifier("dashboard.statBought")
    }

    private func spent(_ cells: DashboardStatCells) -> some View {
        StatCell(state: cells.spent).accessibilityIdentifier("dashboard.statSpent")
    }

    private func budget(_ cells: DashboardStatCells) -> some View {
        StatCell(state: cells.budget).accessibilityIdentifier("dashboard.statBudget")
    }
}

// MARK: - Loading

/// Skeleton blocks in the shape of the sentence and the three cells. One busy element.
private struct DashboardHeaderSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            SkeletonView(height: AppSpacing.xl, cornerRadius: AppRadius.pill)
            SkeletonView(width: nil, height: AppSpacing.lg, cornerRadius: AppRadius.pill)
            HStack(spacing: AppSpacing.sm) {
                ForEach(0..<3, id: \.self) { _ in
                    SkeletonView(height: AppSize.minRowHeight, cornerRadius: AppRadius.cell)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading your lists")
        .accessibilityAddTraits(.updatesFrequently)
        .accessibilityIdentifier("dashboard.loading")
    }
}

#Preview("Header") {
    let cells = DashboardStatCells.make(stats: nil, currencyCode: DashboardDefaults.currencyCode, locale: Locale(identifier: "en_US"))
    let sentence = DashboardSentence.make(
        lists: [], stats: nil, currencyCode: DashboardDefaults.currencyCode, locale: Locale(identifier: "en_US")
    )
    return DashboardHeaderView(
        header: DashboardHeaderState(
            greeting: "Hi, Tess",
            pill: CountdownPillState(text: "5 days to Christmas", isEmphasized: true, iconName: AppIcons.clock),
            sentence: sentence,
            cells: cells
        ),
        onCreate: {}
    )
    .background(Color.backgroundPrimaryColor)
}

#Preview("Header, loading") {
    DashboardHeaderView(
        header: DashboardHeaderState(greeting: "Hi, Tess", pill: nil, sentence: nil, cells: nil),
        onCreate: {}
    )
    .background(Color.backgroundPrimaryColor)
}
