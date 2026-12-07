//
//  ItemImageStatusRow.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.3): the one status row under the link field. A live region: a change of state is
//  announced. Looking shows a spinner (a static clock under Reduce Motion), Found shows a 64pt thumbnail, None a
//  placeholder tile. The link is only handed to the thumbnail loader; it is never shown or logged here.
//

import SwiftUI

struct ItemImageStatusRow: View {
    let state: ItemImageStatusState
    /// The picture to show in the Found state. Only an https link is loaded (`ThumbnailPresentation`).
    var thumbnailLink: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .center, spacing: AppSpacing.md))
        layout {
            leading
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(state.title)
                    .appText(.rowTitle)
                    .foregroundStyle(Color.textPrimaryColor)
                if let detail = state.detail {
                    Text(detail)
                        .appText(.secondary)
                        .foregroundStyle(Color.textMutedColor)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, AppSpacing.md)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.accessibilityLabel)
        .accessibilityAddTraits(.updatesFrequently)
        .accessibilityIdentifier("item.imageStatus")
        .onChange(of: state) { _, new in
            AccessibilityNotification.Announcement(new.accessibilityLabel).post()
        }
    }

    @ViewBuilder
    private var leading: some View {
        switch state {
        case .looking:
            Group {
                if reduceMotion {
                    Image(systemName: AppIcons.clock).foregroundStyle(Color.textMutedColor)
                } else {
                    ProgressView()
                }
            }
            .frame(width: FormMetrics.imageThumbnailSize, height: FormMetrics.imageThumbnailSize)
        case .found:
            thumbnail
        case .none:
            tile(Image(systemName: AppIcons.image))
        }
    }

    private var thumbnail: some View {
        ItemThumbnail(imageUrl: thumbnailLink, fixedSide: FormMetrics.imageThumbnailSize)
    }

    private func tile(_ icon: Image) -> some View {
        icon
            .appText(.rowTitle)
            .foregroundStyle(Color.textMutedColor)
            .frame(width: FormMetrics.imageThumbnailSize, height: FormMetrics.imageThumbnailSize)
            .background(
                Color.backgroundSecondaryColor,
                in: RoundedRectangle(cornerRadius: AppRadius.tile, style: .continuous)
            )
    }
}

#Preview("Image status - states") {
    VStack(spacing: AppSpacing.md) {
        ItemImageStatusRow(state: .looking)
        ItemImageStatusRow(state: .foundOnPage(link: "https://www.example.com/products/mug"))
        ItemImageStatusRow(state: .found(.typedImageLink))
        ItemImageStatusRow(state: .none(.lookupFoundNothing))
        ItemImageStatusRow(state: .none(.noLink))
    }
        .appCard(padding: AppCardStyle.groupedPadding)
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}

#Preview("Image status - dark, large type") {
    ItemImageStatusRow(state: .foundOnPage(link: "https://www.example.com/products/mug"))
        .appCard(padding: AppCardStyle.groupedPadding)
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
        .dynamicTypeSize(.accessibility3)
        .preferredColorScheme(.dark)
}
