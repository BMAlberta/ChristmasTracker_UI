//
//  FormMetrics.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7): the fixed sizes of the shared form anatomy. Sizes only; no view code.
//

import CoreGraphics

nonisolated enum FormMetrics {
    /// Minimum height of a field row (label above the value).
    static let fieldRowMinHeight: CGFloat = 52
    /// Minimum height of a radio row.
    static let radioRowMinHeight: CGFloat = 60
    /// Diameter of the radio ring.
    static let radioRingSize: CGFloat = 24
    /// Diameter of the filled dot inside a selected ring.
    static let radioDotSize: CGFloat = 10
    /// Stroke of the unselected ring.
    static let radioRingStroke: CGFloat = 2
    /// The close circle that replaces the toolbar Cancel.
    static let closeCircleSize: CGFloat = 44
    /// Thumbnail of the image status row.
    static let imageThumbnailSize: CGFloat = 64
    /// Primary action bar button height, regular and compact.
    static let actionBarHeight: CGFloat = 54
    static let actionBarCompactHeight: CGFloat = 48
    /// Group label tile at the default size and its cap at accessibility sizes (spec 02 section 17 item 16).
    static let groupTileSize: CGFloat = 24
    static let groupTileMax: CGFloat = 44
    /// Height of the fade above a pinned action bar.
    static let actionBarFadeHeight: CGFloat = 24
    /// Tracking of a field label in points: 0.04em of the 12pt label.
    static let fieldLabelTracking: CGFloat = 0.48
}
