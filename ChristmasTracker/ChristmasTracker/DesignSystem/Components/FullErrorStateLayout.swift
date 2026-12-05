//
//  FullErrorStateLayout.swift
//  ChristmasTracker
//
//  Layout behind FullErrorStateView (design language 5.12): the pure metrics (where the card
//  sits, how wide Retry is) and a one-child layout that places the card optically, about 40
//  percent down the content area instead of in the middle.
//

import SwiftUI

nonisolated enum FullErrorStateMetrics {
    /// Top edge of a card of `contentHeight` so its centre sits at `centerRatio` of
    /// `containerHeight`. Never above the top and never past the bottom. Pure, so a layout
    /// (which is not main-actor isolated) can call it.
    static func topOffset(containerHeight: CGFloat, contentHeight: CGFloat, centerRatio: CGFloat) -> CGFloat {
        let room = containerHeight - contentHeight
        guard room > 0 else { return 0 }
        let raw = containerHeight * centerRatio - contentHeight / 2
        return min(max(raw, 0), room)
    }
}

@MainActor
extension FullErrorStateMetrics {
    /// `topOffset` at the design's optical centre, `AppSize.fullErrorOpticalCenter`.
    static func topOffset(containerHeight: CGFloat, contentHeight: CGFloat) -> CGFloat {
        topOffset(
            containerHeight: containerHeight,
            contentHeight: contentHeight,
            centerRatio: AppSize.fullErrorOpticalCenter
        )
    }

    /// Padding added to the Retry label on top of `PrimaryButtonStyle`'s own side padding, so the
    /// button is the label plus `AppSize.fullErrorRetrySidePadding` on each side.
    static var retryExtraHorizontalPadding: CGFloat {
        max(AppSize.fullErrorRetrySidePadding - AppSpacing.lg, 0)
    }
}

/// Places its one child at the optical centre. Reports the child's own height when the height is
/// not proposed, and never less than the child, so a tall card grows instead of being clipped.
struct FullErrorStateOpticalLayout: Layout {
    /// Share of the height, from the top, where the card's centre sits.
    let centerRatio: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        let size = child.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
        return CGSize(
            width: proposal.width ?? size.width,
            height: max(proposal.height ?? 0, size.height)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let child = subviews.first else { return }
        let size = child.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
        let top = FullErrorStateMetrics.topOffset(
            containerHeight: bounds.height,
            contentHeight: size.height,
            centerRatio: centerRatio
        )
        child.place(
            at: CGPoint(x: bounds.minX, y: bounds.minY + top),
            anchor: .topLeading,
            proposal: ProposedViewSize(width: bounds.width, height: size.height)
        )
    }
}
