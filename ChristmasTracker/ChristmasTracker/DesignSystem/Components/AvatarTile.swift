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
    /// An SF Symbol shown instead of the initial (the Rows density shows the tag's icon); nil shows the initial.
    let iconName: String?
    /// POLISH5-3 (Q4): when a tag's icon replaces the initial, the tile takes the tag's tone; nil keeps the hue.
    let tagColors: TagTileColors?
    @ScaledMetric private var size: CGFloat

    init(state: AvatarTileState, size: CGFloat = AppSize.avatar, iconName: String? = nil, tagColors: TagTileColors? = nil) {
        self.state = state
        self.iconName = iconName
        self.tagColors = tagColors
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
    }

    var body: some View {
        content
            .foregroundStyle((tagColors?.iconPair ?? state.style.initialPair).color)
            .frame(width: size, height: size)
            .background(
                (tagColors?.fillPair ?? state.style.tileFillPair).color,
                in: RoundedRectangle(cornerRadius: AppRadius.avatar, style: .continuous)
            )
            .accessibilityHidden(state.isDecorative)
    }

    @ViewBuilder
    private var content: some View {
        if let iconName {
            Image(systemName: iconName).appText(.headline)
        } else {
            Text(state.initial).appText(.headline)
        }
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
