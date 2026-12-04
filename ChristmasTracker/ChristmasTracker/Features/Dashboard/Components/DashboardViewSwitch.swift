//
//  DashboardViewSwitch.swift
//  ChristmasTracker
//
//  DSH1-S5 / spec 5: the list view switch of the SHOPPING FOR header. Since LST1-5c it is the generic
//  `ViewModeSwitch` with the Dashboard's options (Detailed cards, Compact cards, Rows); the labels, icons and
//  identifiers `dashboard.viewSwitch<Mode>` are unchanged, and there is no group label and no pressed state.
//

import SwiftUI

struct DashboardViewSwitch: View {
    let selection: DashboardViewMode
    let onSelect: (DashboardViewMode) -> Void

    var body: some View {
        ViewModeSwitch(
            options: DashboardViewMode.switchOptions,
            selection: selection,
            groupLabel: DashboardViewMode.switchGroupLabel,
            onSelect: onSelect
        )
    }
}

extension DashboardViewMode {
    static var switchOptions: [ViewModeOption<DashboardViewMode>] {
        [
            ViewModeOption(
                mode: .detailed, iconName: AppIcons.viewDetailed,
                label: "Detailed cards", identifier: "dashboard.viewSwitchDetailed"
            ),
            ViewModeOption(
                mode: .compact, iconName: AppIcons.viewCompact,
                label: "Compact cards", identifier: "dashboard.viewSwitchCompact"
            ),
            ViewModeOption(
                mode: .rows, iconName: AppIcons.viewRows,
                label: "Rows", identifier: "dashboard.viewSwitchRows"
            )
        ]
    }

    /// The Dashboard's switch has never had a group label.
    static var switchGroupLabel: String? { nil }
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
