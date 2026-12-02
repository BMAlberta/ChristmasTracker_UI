//
//  HeaderBackground.swift
//  ChristmasTracker
//
//  The header background shared by the dashboard and the list detail (moved from DashboardHeaderView in
//  LST1-5a, output unchanged): the brand-green gradient with rounded bottom corners and a faint snowflake
//  motif in the top trailing corner. Decorative, hidden from VoiceOver.
//

import SwiftUI

struct HeaderBackground: View {
    /// DSH1b handoff (design chat, open decision 3): the motif is rotated 15 degrees and is about 3 x `xxxl` wide.
    private static let motifRotation: Double = 15
    private static let motifSize = AppSpacing.xxxl * 3

    var body: some View {
        UnevenRoundedRectangle(
            bottomLeadingRadius: AppRadius.header, bottomTrailingRadius: AppRadius.header, style: .continuous
        )
        .fill(LinearGradient(
            colors: [HeaderGradientSpec.topColor, HeaderGradientSpec.bottomColor], startPoint: .top, endPoint: .bottom
        ))
        .overlay(alignment: .topTrailing) {
            Image(systemName: AppIcons.snowflake)
                .resizable()
                .scaledToFit()
                .frame(width: Self.motifSize, height: Self.motifSize)
                .rotationEffect(.degrees(Self.motifRotation))
                .offset(x: AppSpacing.xl, y: AppSpacing.lg)
                .foregroundStyle(HeaderGradientSpec.motifColor)
                .accessibilityHidden(true)
        }
        .clipShape(UnevenRoundedRectangle(
            bottomLeadingRadius: AppRadius.header, bottomTrailingRadius: AppRadius.header, style: .continuous
        ))
        .ignoresSafeArea(edges: .top)
        .accessibilityHidden(true)
    }
}

#Preview("Header background") {
    HeaderBackground()
        .frame(height: 220)
        .background(Color.backgroundPrimaryColor)
}

#Preview("Header background, dark") {
    HeaderBackground()
        .frame(height: 220)
        .background(Color.backgroundPrimaryColor)
        .preferredColorScheme(.dark)
}
