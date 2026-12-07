//
//  BannerButtonStyle.swift
//  ChristmasTracker
//
//  POLISH8-1 (H1): the banner button of design language 5.6, a compact secondary button for Retry, Dismiss and the
//  other buttons inside an error or notice banner. Surface fill, 1.5pt line border, `primary` label (Nunito 17pt
//  scaled, weight 800), radius 16, 16pt left and right, 10pt above and below the label, 44pt minimum height. At
//  accessibility sizes the padding stays 10pt and the button grows with the label, which wraps and never truncates.
//  Never the system `.bordered` style, whose grey fill reads as disabled on a tinted banner.
//

import SwiftUI

struct BannerButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: AppRadius.bannerButton, style: .continuous)
        configuration.label
            .appText(.button)
            .foregroundStyle(Color.primaryColor)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, AppSize.bannerButtonHorizontalPadding)
            .padding(.vertical, AppSize.bannerButtonVerticalPadding)
            .frame(minHeight: AppSize.bannerButtonMinHeight)
            .background(Color.surfaceColor, in: shape)
            .overlay {
                shape.strokeBorder(Color.borderColor, lineWidth: AppSize.bannerButtonBorderWidth)
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.5)
            .contentShape(shape)
    }
}

#Preview("Banner button - light") {
    HStack {
        Button("Retry") {}.buttonStyle(BannerButtonStyle())
        Button("Dismiss") {}.buttonStyle(BannerButtonStyle())
    }
    .padding(AppSpacing.lg)
    .background(Color.destructiveColor.opacity(InlineErrorBannerStyle.backgroundOpacity))
}

#Preview("Banner button - dark") {
    HStack {
        Button("Retry") {}.buttonStyle(BannerButtonStyle())
        Button("Dismiss") {}.buttonStyle(BannerButtonStyle())
    }
    .padding(AppSpacing.lg)
    .background(Color.destructiveColor.opacity(InlineErrorBannerStyle.backgroundOpacity))
    .preferredColorScheme(.dark)
}
