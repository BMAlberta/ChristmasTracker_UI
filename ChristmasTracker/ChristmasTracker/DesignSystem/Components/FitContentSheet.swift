//
//  FitContentSheet.swift
//  ChristmasTracker
//
//  POLISH5-1 (F4): apply to the scrolling root of a sheet so the sheet is as tall as its content (the Archive
//  sheet's rule, `SheetFitDetents`). It measures the scroll content, so the content scrolls when it is taller than
//  the sheet, and at accessibility sizes the sheet keeps the medium and large detents. The sheet chrome is applied.
//

import SwiftUI

private struct FitContentSheetModifier: ViewModifier {
    let chromeAllowance: CGFloat
    @State private var contentHeight: CGFloat?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentSize.height } action: { _, height in
                contentHeight = height
            }
            .appSheetChrome(detents: SheetFitDetents.detents(
                measuredHeight: contentHeight, isAccessibilitySize: dynamicTypeSize.isAccessibilitySize,
                chromeAllowance: chromeAllowance
            ))
    }
}

extension View {
    /// Apply to a `ScrollView`, `List` or `Form`. `chromeAllowance` is the height of what the scroll content does not
    /// include (a navigation bar, for example).
    func appFitContentSheet(chromeAllowance: CGFloat = 0) -> some View {
        modifier(FitContentSheetModifier(chromeAllowance: chromeAllowance))
    }
}
