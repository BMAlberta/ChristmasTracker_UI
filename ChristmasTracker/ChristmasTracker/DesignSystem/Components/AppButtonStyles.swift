//
//  AppButtonStyles.swift
//  ChristmasTracker
//
//  The primary button style: a capsule on the primary fill with a contrast-tested label
//  (PrimaryButtonLabelTable, see AppButtonSpec.swift). Secondary actions use `.bordered` and inherit
//  the app tint; destructive actions use `.bordered` with `destructiveTint()` and the destructive role.
//

import SwiftUI

struct PrimaryButtonStyle: ButtonStyle {
    /// POLISH1-5 (B3): looks disabled (half opacity) while the button stays tappable, for a button whose tap on
    /// an invalid form explains the problem. A truly disabled button is dimmed either way.
    var dimmed = false

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func makeBody(configuration: Configuration) -> some View {
        let labelColor = Color(label: PrimaryButtonLabelTable.label(mode: colorScheme.themeMode))
        let sizing = PrimaryButtonSizing.rule(isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)
        configuration.label
            .font(.appHeadline)
            .foregroundStyle(labelColor)
            // A ProgressView inside the label takes the label color, not the app tint.
            .tint(labelColor)
            .multilineTextAlignment(.center)
            .padding(.horizontal, AppSpacing.lg)
            .padding(.vertical, sizing.verticalPadding)
            .frame(minHeight: sizing.minimumHeight)
            .background(Color.primaryColor, in: Capsule())
            .opacity(isEnabled && !dimmed ? (configuration.isPressed ? 0.85 : 1) : 0.5)
            .contentShape(Capsule())
    }
}

/// POLISH1-5 (B2): the named, non-destructive cranberry confirm of the design language (5.6). It confirms an
/// action the person should think twice about (recording a purchase over budget) but deletes nothing, so the
/// button carries no destructive role. Cranberry fill with the contrast-tested label of the destructive fill.
struct CranberryConfirmStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let labelColor = Color(label: DestructiveFillLabelTable.label(mode: colorScheme.themeMode))
        configuration.label
            .appText(.button)
            .foregroundStyle(labelColor)
            .tint(labelColor)
            .padding(.horizontal, AppSpacing.lg)
            .frame(maxWidth: .infinity, minHeight: AppSize.minTarget)
            .background(Color.destructiveColor, in: Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.5)
            .contentShape(Capsule())
    }
}

#Preview("Primary - light") {
    Button("Save") {}
        .buttonStyle(PrimaryButtonStyle())
        .padding(AppSpacing.lg)
        .preferredColorScheme(.light)
}

#Preview("Primary - dark") {
    Button("Save") {}
        .buttonStyle(PrimaryButtonStyle())
        .padding(AppSpacing.lg)
        .preferredColorScheme(.dark)
}

#Preview("Cranberry confirm") {
    Button("Record anyway") {}
        .buttonStyle(CranberryConfirmStyle())
        .padding(AppSpacing.lg)
}

#Preview("Primary - disabled") {
    Button("Save") {}
        .buttonStyle(PrimaryButtonStyle())
        .disabled(true)
        .padding(AppSpacing.lg)
}
