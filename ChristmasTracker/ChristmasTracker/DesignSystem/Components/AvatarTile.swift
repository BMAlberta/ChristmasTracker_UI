//
//  AvatarTile.swift
//  ChristmasTracker
//
//  DSH-1: a rounded tile with an initial: the initial in the full hue, the tile in the hue at 16% over
//  the surface. Your own list uses brand green. Decorative for VoiceOver (the name is read nearby).
//

import SwiftUI

struct AvatarTile: View {
    let state: AvatarTileState
    @ScaledMetric private var size: CGFloat

    init(state: AvatarTileState, size: CGFloat = AppSize.avatar) {
        self.state = state
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
    }

    var body: some View {
        Text(state.initial)
            .appText(.headline)
            .foregroundStyle(state.style.initialPair.color)
            .frame(width: size, height: size)
            .background(
                state.style.tintPair.color,
                in: RoundedRectangle(cornerRadius: AppRadius.avatar, style: .continuous)
            )
            .accessibilityHidden(state.isDecorative)
    }
}

#Preview("Avatar tiles") {
    VStack(alignment: .leading, spacing: AppSpacing.md) {
        HStack(spacing: AppSpacing.sm) {
            ForEach(PersonHue.assignmentOrder, id: \.self) { hue in
                AvatarTile(state: AvatarTileState(name: hue.displayName, style: .person(hue)))
            }
        }
        AvatarTile(state: AvatarTileState(name: "My list", style: .own))
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}

#Preview("Avatar tiles, dark") {
    HStack(spacing: AppSpacing.sm) {
        ForEach(PersonHue.assignmentOrder, id: \.self) { hue in
            AvatarTile(state: AvatarTileState(name: hue.displayName, style: .person(hue)))
        }
        AvatarTile(state: AvatarTileState(name: "My list", style: .own))
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .preferredColorScheme(.dark)
}
