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
    /// Pills and the dashboard tag.
    static let pill: CGFloat = 8
    /// Tags in the design language (10); the dashboard tag uses `pill`.
    static let tag: CGFloat = 10
}

enum AppSize {
    /// Minimum tap target.
    static let minTarget: CGFloat = 44
    /// Minimum row height.
    static let minRowHeight: CGFloat = 64
    /// Default avatar tile.
    static let avatar: CGFloat = 40
    /// Smaller avatar tile of the Compact card and the Rows density.
    static let avatarSmall: CGFloat = 32
    /// Tag and pill height.
    static let tagHeight: CGFloat = 24
}
