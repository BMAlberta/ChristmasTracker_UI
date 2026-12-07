//
//  FormGroupLabel.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.1): the label above a card: a small tile (24pt, 8pt radius) and the caps label.
//  The tile is capped at 44pt at accessibility sizes, and sits above the label there (spec 02 section 17 item 16).
//

import SwiftUI

struct FormGroupLabel: View {
    let title: String
    let iconName: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption) private var scaledTile = FormMetrics.groupTileSize

    var body: some View {
        let tile = min(scaledTile, FormMetrics.groupTileMax)
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.xs))
            : AnyLayout(HStackLayout(spacing: AppSpacing.sm))
        layout {
            Image(systemName: iconName)
                .appText(.pillTag)
                .foregroundStyle(Color.primaryColor)
                .frame(width: tile, height: tile)
                .background(
                    Color.primaryColor.opacity(FormTintTable.groupTilePrimaryOpacity),
                    in: RoundedRectangle(cornerRadius: AppRadius.groupTile, style: .continuous)
                )
                .accessibilityHidden(true)
            Text(title)
                .appText(.sectionLabel)
                .foregroundStyle(Color.textMutedColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, AppSpacing.sectionTop)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

#Preview("Group label") {
    FormGroupLabel(title: "Who it's for", iconName: AppIcons.viewer)
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
}

#Preview("Group label - large type, dark") {
    FormGroupLabel(title: "Who can see it", iconName: AppIcons.viewer)
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
        .dynamicTypeSize(.accessibility5)
        .preferredColorScheme(.dark)
}
