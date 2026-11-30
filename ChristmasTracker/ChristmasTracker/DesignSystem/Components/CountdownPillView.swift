//
//  CountdownPillView.swift
//  ChristmasTracker
//
//  DSH1-S4: the countdown pill of the dashboard header. Icon and words, 24pt tall at the default size,
//  8pt radius. The emphasized form (seven days or fewer, and the day itself) is a gold fill with the
//  dark label of the contrast table; gold is only ever a fill behind dark text. One accessibility
//  element reading the full phrase.
//

import SwiftUI

struct CountdownPillView: View {
    let text: String
    let iconName: String
    let isEmphasized: Bool

    @Environment(\.colorScheme) private var colorScheme
    @ScaledMetric(relativeTo: .caption) private var minHeight = AppSize.tagHeight

    var body: some View {
        HStack(spacing: AppSpacing.xs) {
            Image(systemName: iconName)
                .appText(.pillTag)
            Text(text)
                .appText(.pillTag)
        }
        .foregroundStyle(labelColor)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, AppSpacing.sm)
        .frame(minHeight: minHeight)
        .background(fillColor, in: RoundedRectangle(cornerRadius: AppRadius.pill, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    private var fillColor: Color {
        isEmphasized ? Color.statusPartialColor : Color.backgroundSecondaryColor
    }

    /// Gold takes the label of the status table (dark in both modes); the quiet pill takes the text color.
    private var labelColor: Color {
        guard isEmphasized else { return Color.textPrimaryColor }
        return Color(label: ThemeStatusLabelTable.label(onFill: .statusPartial, mode: colorScheme.themeMode))
    }
}

#Preview("Countdown pill") {
    VStack(alignment: .leading, spacing: AppSpacing.sm) {
        CountdownPillView(text: "40 days to Christmas", iconName: AppIcons.snowflake, isEmphasized: false)
        CountdownPillView(text: "5 days to Christmas", iconName: AppIcons.clock, isEmphasized: true)
        CountdownPillView(text: "Merry Christmas", iconName: AppIcons.gift, isEmphasized: true)
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}

#Preview("Countdown pill, dark") {
    VStack(alignment: .leading, spacing: AppSpacing.sm) {
        CountdownPillView(text: "40 days to Christmas", iconName: AppIcons.snowflake, isEmphasized: false)
        CountdownPillView(text: "5 days to Christmas", iconName: AppIcons.clock, isEmphasized: true)
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .preferredColorScheme(.dark)
}
