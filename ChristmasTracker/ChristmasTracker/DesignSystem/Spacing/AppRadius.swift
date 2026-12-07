//
//  AppRadius.swift
//  ChristmasTracker
//
//  DSH-1: radius and fixed-size tokens from design language section 4 and the dashboard spec.
//  Additions only: `AppCardStyle.cornerRadius` (12) is not changed here; the global card radius
//  change is a separate decision.
//

import CoreGraphics

enum AppRadius {
    /// Header bottom corners.
    static let header: CGFloat = 32
    /// Sheet top corners.
    static let sheet: CGFloat = 28
    /// Cards (design language; not yet applied to `appCard()`).
    static let card: CGFloat = 20
    /// Buttons (compact is 16).
    static let button: CGFloat = 18
    /// Tinted stat cells.
    static let cell: CGFloat = 14
    /// Icon tiles.
    static let tile: CGFloat = 13
    /// Avatar tiles (13 to 14).
    static let avatar: CGFloat = 14
    /// Pills (the countdown pill).
    static let pill: CGFloat = 8
    /// Tags (10), including the dashboard tag.
    static let tag: CGFloat = 10
    /// The 24pt group header icon tile (LST1-5b). Design language 5.5 says icon tiles are 13, but 13 on a
    /// 24pt tile is a full circle, so the small tile takes the pill radius value.
    static let groupTile: CGFloat = 8
    /// The banner button (Retry, Dismiss), a compact secondary button (design language 5.6; POLISH8-1).
    static let bannerButton: CGFloat = 16
}

enum AppSize {
    /// Minimum tap target.
    static let minTarget: CGFloat = 44
    /// Largest a round button (nav circle, Buy) grows to with Dynamic Type (POLISH1-4, spec 02 section 15).
    static let roundButtonMax: CGFloat = 56
    /// The Dynamic Type scaled size of a round button, held at `roundButtonMax`.
    static func roundButtonSize(scaled: CGFloat) -> CGFloat {
        min(scaled, roundButtonMax)
    }
    /// Retry button of the full-error state: 48 points tall (POLISH1-1, design language 5.12).
    static let fullErrorRetryHeight: CGFloat = 48
    /// Space between the Retry label and the button's edge, each side (the button hugs its label).
    static let fullErrorRetrySidePadding: CGFloat = 24
    /// Where the full-error card's centre sits, as a share of the content height from the top.
    static let fullErrorOpticalCenter: CGFloat = 0.4
    /// Room under the full-error card in its scrolling fallback, so Retry clears the tab bar.
    static let fullErrorBottomInset: CGFloat = 96
    /// Minimum row height.
    static let minRowHeight: CGFloat = 64
    /// The grabber and inline navigation bar a fit-content sheet's scroll content does not include (Edit list,
    /// POLISH5-1; 56 was too short by about 13pt, measured from the POLISH5-4 frames).
    static let sheetNavigationBar: CGFloat = 72
    /// Default avatar tile.
    static let avatar: CGFloat = 40
    /// Smaller avatar tile of the Compact card and the Rows density.
    static let avatarSmall: CGFloat = 32
    /// Tag and pill height.
    static let tagHeight: CGFloat = 24
    /// Group header icon tile at the default size (LST1-5b).
    static let groupTile: CGFloat = 24
    /// Largest the group header icon tile grows to with Dynamic Type (POLISH6-2, F10).
    static let groupTileMax: CGFloat = 44
    /// Largest the list detail header's avatar tile (the initial tile and the own-list gift tile) grows to with
    /// Dynamic Type (POLISH7-1, G1). It was about 112pt at accessibility 5; the circular buttons stop at 56.
    static let headerAvatarMax: CGFloat = 72
    /// Banner button (design language 5.6, POLISH8-1): the minimum height, the padding that hugs the label (above and
    /// below, and left and right) and the border stroke. The padding stays 10pt at accessibility sizes.
    static let bannerButtonMinHeight: CGFloat = 44
    static let bannerButtonVerticalPadding: CGFloat = 10
    static let bannerButtonHorizontalPadding: CGFloat = 16
    static let bannerButtonBorderWidth: CGFloat = 1.5
    /// Stroke of an outlined pill.
    static let pillOutlineWidth: CGFloat = 1
    /// Dash and gap lengths of the surprise pill outline.
    static let pillDashPattern: [CGFloat] = [4, 3]
    /// Priority glyph: bar width, gap between bars, and the three heights (shortest first), at the default size.
    static let priorityBarWidth: CGFloat = 4
    static let priorityBarGap: CGFloat = 2
    static let priorityBarShort: CGFloat = 8
    static let priorityBarMedium: CGFloat = 12
    static let priorityBarTall: CGFloat = 16
    /// Item thumbnail tile of a Detailed row at the default size (LST1-6b). Compact rows use `avatarSmall`.
    static let itemThumbnail: CGFloat = 48
    /// Gap between the priority glyph and its word at the default size; scales with the text so the two never touch.
    static let priorityLabelGap: CGFloat = 6
    /// Gap between a group header's icon tile and its label at the default size; scales with the text.
    static let groupHeaderGap: CGFloat = 8
    /// Height of the image tile of a gallery card at the default size (LST1-6b).
    static let galleryImageHeight: CGFloat = 96
}
