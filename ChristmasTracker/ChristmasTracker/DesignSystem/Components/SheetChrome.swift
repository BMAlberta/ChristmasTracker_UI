//
//  SheetChrome.swift
//  ChristmasTracker
//
//  The sheet chrome of the design language (section 5.8): 28pt top corners, a grab bar, content on the page
//  background. Apply it to the root of a sheet's content.
//

import SwiftUI

extension View {
    /// Corner radius `AppRadius.sheet`, the drag indicator (grab bar) and the page background behind the content.
    func appSheetChrome(detents: Set<PresentationDetent> = [.medium, .large]) -> some View {
        self
            .background(Color.backgroundPrimaryColor)
            .presentationDetents(detents)
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(AppRadius.sheet)
            .presentationBackground(Color.backgroundPrimaryColor)
    }
}
