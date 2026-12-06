//
//  SheetFitDetents.swift
//  ChristmasTracker
//
//  POLISH5-1 (F4): the detent choice of a fit-content sheet (List actions, Members, Edit list), the same rule the
//  destructive confirmation sheet uses. At normal Dynamic Type sizes the sheet is as tall as its measured content
//  plus the chrome the measurement cannot see (a navigation bar); before the first measurement and at
//  accessibility sizes (where the content scrolls) it keeps the medium and large detents.
//

import SwiftUI

nonisolated enum SheetFitDetents {

    static func detents(
        measuredHeight: CGFloat?, isAccessibilitySize: Bool, chromeAllowance: CGFloat = 0
    ) -> Set<PresentationDetent> {
        guard !isAccessibilitySize, let measuredHeight, measuredHeight > 0 else { return [.medium, .large] }
        return [.height(measuredHeight + chromeAllowance)]
    }
}
