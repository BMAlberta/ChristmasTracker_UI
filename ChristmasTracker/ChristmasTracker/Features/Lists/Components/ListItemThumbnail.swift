//
//  ListItemThumbnail.swift
//  ChristmasTracker
//
//  LST1-6b / spec 02 section 5.1 and 5.2: the thumbnail tile of an item row and the image tile of a gallery card.
//  Until product images exist (spec 12, question 5) both show the gift icon on a quiet tile. Decorative: the
//  item's name is read by the row, and a tile never carries a state.
//

import SwiftUI

/// The square thumbnail of a Detailed or Compact row.
struct ListItemThumbnail: View {
    @ScaledMetric private var size: CGFloat

    init(size: CGFloat = AppSize.itemThumbnail) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
    }

    var body: some View {
        Image(systemName: AppIcons.gift)
            .appText(.headline)
            .foregroundStyle(Color.textMutedColor)
            .frame(width: size, height: size)
            .background(
                Color.backgroundSecondaryColor,
                in: RoundedRectangle(cornerRadius: AppRadius.avatar, style: .continuous)
            )
            .accessibilityHidden(true)
    }
}

/// The wide image tile at the top of a gallery card.
struct ListItemImageTile: View {
    @ScaledMetric private var height = AppSize.galleryImageHeight

    var body: some View {
        Image(systemName: AppIcons.gift)
            .appText(.screenTitle)
            .foregroundStyle(Color.textMutedColor)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(
                Color.backgroundSecondaryColor,
                in: RoundedRectangle(cornerRadius: AppRadius.avatar, style: .continuous)
            )
            .accessibilityHidden(true)
    }
}

#Preview("Thumbnails") {
    HStack(spacing: AppSpacing.md) {
        ListItemThumbnail()
        ListItemThumbnail(size: AppSize.avatarSmall)
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}

#Preview("Thumbnails, dark") {
    VStack(spacing: AppSpacing.md) {
        ListItemThumbnail()
        ListItemImageTile()
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .preferredColorScheme(.dark)
}

#Preview("Thumbnails, largest text") {
    VStack(spacing: AppSpacing.md) {
        ListItemThumbnail()
        ListItemImageTile()
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .dynamicTypeSize(.accessibility5)
}
