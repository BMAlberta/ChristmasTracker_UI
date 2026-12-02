//
//  ListDetailSkeleton.swift
//  ChristmasTracker
//
//  LST1-5c / spec 02 section 7: the list detail loading state. A header skeleton (title block and sentence)
//  and three group skeletons, each a header line over item rows. VoiceOver reads the whole as one busy element
//  ("Loading list"). The blocks are `SkeletonView`s, whose shimmer stops under Reduce Motion, and nothing here
//  animates by itself, so the skeleton is static with Reduce Motion on.
//

import SwiftUI

/// The whole loading state: header skeleton and the group skeletons, as one busy element.
struct ListDetailSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            ListDetailHeaderSkeleton()
            ForEach(0..<ListDetailSkeletonSpec.groupCount, id: \.self) { _ in
                ListDetailGroupSkeleton()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ListDetailSkeletonSpec.accessibilityLabel)
        .accessibilityAddTraits(.updatesFrequently)
        .accessibilityIdentifier(ListDetailSkeletonSpec.identifier)
    }
}

/// Title block (title and meta line) and the sentence (two lines). Hidden from VoiceOver on its own: the
/// composite carries the busy label.
struct ListDetailHeaderSkeleton: View {
    @ScaledMetric(relativeTo: .title) private var titleHeight = AppSpacing.xl
    @ScaledMetric(relativeTo: .body) private var lineHeight = AppSpacing.lg

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                SkeletonView(height: titleHeight, cornerRadius: AppRadius.pill)
                ShortSkeletonLine(height: lineHeight)
            }
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                SkeletonView(height: lineHeight, cornerRadius: AppRadius.pill)
                ShortSkeletonLine(height: lineHeight)
            }
        }
        .accessibilityHidden(true)
    }
}

/// A group header line (tile and label) over item rows.
struct ListDetailGroupSkeleton: View {
    @ScaledMetric(relativeTo: .caption) private var tileSize = AppSize.groupTile
    @ScaledMetric(relativeTo: .body) private var lineHeight = AppSpacing.lg

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack(spacing: AppSpacing.sm) {
                SkeletonView(width: tileSize, height: tileSize, cornerRadius: AppRadius.groupTile)
                ShortSkeletonLine(height: lineHeight)
            }
            .padding(.top, AppSpacing.sectionTop)
            ForEach(0..<ListDetailSkeletonSpec.rowsPerGroup, id: \.self) { _ in
                SkeletonView(height: AppSize.minRowHeight, cornerRadius: AppRadius.cell)
            }
        }
        .accessibilityHidden(true)
    }
}

/// A line that fills about half the width: the block and an equal empty share.
private struct ShortSkeletonLine: View {
    let height: CGFloat

    var body: some View {
        HStack(spacing: .zero) {
            SkeletonView(height: height, cornerRadius: AppRadius.pill)
            Color.clear
                .frame(maxWidth: .infinity)
        }
    }
}

#Preview("List detail skeleton") {
    ListDetailSkeletonGallery()
}

#Preview("List detail skeleton, dark") {
    ListDetailSkeletonGallery()
        .preferredColorScheme(.dark)
}

#Preview("List detail skeleton, largest text") {
    ScrollView {
        ListDetailSkeletonGallery()
    }
    .dynamicTypeSize(.accessibility5)
}

private struct ListDetailSkeletonGallery: View {
    var body: some View {
        ListDetailSkeleton()
            .padding(AppSpacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.backgroundPrimaryColor)
    }
}
