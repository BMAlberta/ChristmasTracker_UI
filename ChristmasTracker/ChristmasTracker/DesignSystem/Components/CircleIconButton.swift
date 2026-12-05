//
//  CircleIconButton.swift
//  ChristmasTracker
//
//  DSH1-S4: the circular 44pt button of the dashboard header (design language 5.6): a surface circle with
//  a hairline border and the icon in the brand color. The label is required: it is the only text.
//

import SwiftUI

struct CircleIconButton: View {
    let iconName: String
    let label: String
    let action: () -> Void

    @ScaledMetric(relativeTo: .body) private var scaledSize = AppSize.minTarget

    var body: some View {
        let size = AppSize.roundButtonSize(scaled: scaledSize)
        return Button(action: action) {
            Image(systemName: iconName)
                .appText(.button)
                .foregroundStyle(Color.primaryColor)
                .frame(width: size, height: size)
                .background(Color.surfaceColor, in: Circle())
                .overlay { Circle().stroke(Color.borderColor, lineWidth: AppCardStyle.borderWidth) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

#Preview("Circle icon button") {
    CircleIconButton(iconName: AppIcons.plus, label: "Create list") {}
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
}
