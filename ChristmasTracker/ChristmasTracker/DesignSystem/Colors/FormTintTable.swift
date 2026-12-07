//
//  FormTintTable.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.1): the tint opacities of the shared form rows, and the one colour that needs an
//  opacity of the text token (the unselected radio ring, text at 58% so it passes 3:1 on the card). Lives under
//  DesignSystem/Colors because only that folder may derive a colour from the text token. The contrast of every
//  pair is measured in FormChromeTokenTests.
//

import SwiftUI

nonisolated enum FormTintTable {
    /// A focused row is tinted `primary` at this opacity.
    static let focusedRowPrimaryOpacity: Double = 0.06
    /// A row with an error is tinted `accent` at this opacity.
    static let errorRowAccentOpacity: Double = 0.10
    /// The selected radio row is tinted `primary` at this opacity.
    static let selectedRadioPrimaryOpacity: Double = 0.12
    /// The unselected radio ring is the text colour at this opacity.
    static let unselectedRingTextOpacity: Double = 0.58
    /// The group label tile is `primary` at this opacity (design language 5.4).
    static let groupTilePrimaryOpacity: Double = 0.16
}

extension Color {
    /// The unselected radio ring (spec 04 section 7.1).
    static var formUnselectedRingColor: Color {
        textPrimaryColor.opacity(FormTintTable.unselectedRingTextOpacity)
    }
}
