//
//  DashboardViewSwitch.swift
//  ChristmasTracker
//
//  DSH1-S5 / spec 5: the list view switch of the SHOPPING FOR header. An icon-only segmented control with
//  three options (Detailed cards, Compact cards, Rows). Each segment is a button with a VoiceOver label, an
//  identifier `dashboard.viewSwitch<Mode>`, a target of at least 44pt, and the selected trait when chosen.
//

import SwiftUI

struct DashboardViewSwitch: View {
    let selection: DashboardViewMode
    let onSelect: (DashboardViewMode) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(DashboardViewMode.allCases, id: \.self) { mode in
                segment(mode)
            }
        }
        .appCard(padding: AppCardStyle.groupedPadding)
    }

    private func segment(_ mode: DashboardViewMode) -> some View {
        let isSelected = mode == selection
        return Button { onSelect(mode) } label: {
            Image(systemName: mode.iconName)
                .appText(.button)
                .foregroundStyle(isSelected ? Color.primaryColor : Color.textMutedColor)
                .frame(minWidth: AppSize.minTarget, minHeight: AppSize.minTarget)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: AppRadius.cell, style: .continuous)
                            .fill(Color.primaryColor.opacity(ThemeTint.person))
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(mode.accessibilityLabel)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier(mode.accessibilityIdentifier)
    }
}

private extension DashboardViewMode {
    var iconName: String {
        switch self {
        case .detailed: return AppIcons.viewDetailed
        case .compact: return AppIcons.viewCompact
        case .rows: return AppIcons.viewRows
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .detailed: return "Detailed cards"
        case .compact: return "Compact cards"
        case .rows: return "Rows"
        }
    }

    var accessibilityIdentifier: String {
        switch self {
        case .detailed: return "dashboard.viewSwitchDetailed"
        case .compact: return "dashboard.viewSwitchCompact"
        case .rows: return "dashboard.viewSwitchRows"
        }
    }
}

#Preview("View switch") {
    VStack(spacing: AppSpacing.lg) {
        ForEach(DashboardViewMode.allCases, id: \.self) { mode in
            DashboardViewSwitch(selection: mode, onSelect: { _ in })
        }
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}
