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
//  First-build deviation from the design language: the header is a light brand-green tint over the page
//  color with the normal text color on it, not a solid green gradient. A solid green needs an on-primary
//  text color token that does not exist yet (S5).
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
                .foregroundStyle(Color.textPrimaryColor)
                .accessibilityAddTraits(.isHeader)
            if let sentence = header.sentence, let cells = header.cells {
                DashboardSentenceView(sentence: sentence)
                statCells(cells)
            } else {
                DashboardHeaderSkeleton()
            }
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            UnevenRoundedRectangle(
                bottomLeadingRadius: AppRadius.header, bottomTrailingRadius: AppRadius.header, style: .continuous
            )
            .fill(
                LinearGradient(
                    colors: [Color.primaryColor.opacity(ThemeTint.person), Color.primaryColor.opacity(ThemeTint.metric)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .ignoresSafeArea(edges: .top)
        }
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

// MARK: - Sentence

private struct DashboardSentenceView: View {
    let sentence: DashboardSentence

    var body: some View {
        HStack(alignment: .top, spacing: AppSpacing.md) {
            Image(systemName: sentence.iconName)
                .appText(.headline)
                .foregroundStyle(iconColor)
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(sentence.headline)
                    .appText(.headline)
                    .foregroundStyle(Color.textPrimaryColor)
                    .fixedSize(horizontal: false, vertical: true)
                Text(sentence.supporting)
                    .appText(.sentence)
                    .foregroundStyle(Color.textPrimaryColor)
                    .fixedSize(horizontal: false, vertical: true)
                if let chipText = sentence.chipText {
                    Tag(state: TagState(text: chipText, tone: sentence.tone == .alert ? .alert : .warn))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityIdentifier("dashboard.sentence")
    }

    private var iconColor: Color {
        switch sentence.tone {
        case .none: return MetricColor.bought.color
        case .warn: return Color.highlightStrongColor
        case .alert: return Color.budgetOverColor
        }
    }

    /// Headline, supporting line, then the chip words.
    private var label: String {
        var parts = [sentence.headline, sentence.supporting]
        if let chipText = sentence.chipText { parts.append(chipText) }
        return parts.joined(separator: " ")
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
