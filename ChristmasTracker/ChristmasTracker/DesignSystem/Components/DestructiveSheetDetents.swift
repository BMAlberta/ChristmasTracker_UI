//
//  DestructiveSheetDetents.swift
//  ChristmasTracker
//
//  POLISH2-3 (R4): the detents of the destructive confirmation sheet. At normal Dynamic Type sizes the sheet
//  is exactly as tall as its measured content; before the first measurement and at accessibility sizes (where
//  the content scrolls) it keeps the medium and large detents it always had.
//

import SwiftUI

nonisolated enum DestructiveSheetDetents {

    static func detents(measuredHeight: CGFloat?, isAccessibilitySize: Bool) -> Set<PresentationDetent> {
        guard !isAccessibilitySize, let measuredHeight, measuredHeight > 0 else { return [.medium, .large] }
        return [.height(measuredHeight)]
    }
}
