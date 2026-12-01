//
//  FontMeasure.swift
//  ChristmasTrackerTests
//
//  DSH-1: renders text with ImageRenderer and returns its width, so tests can prove that a font
//  weight, a tabular figure setting or a Dynamic Type size is really applied.
//

import SwiftUI

@MainActor
enum FontMeasure {
    static let sample = "Gift ideas for everyone, wrapped"

    /// Rendered width of `text` in `font` (points), optionally at a Dynamic Type size.
    static func width(
        _ text: String = sample,
        font: Font,
        size: DynamicTypeSize = .large
    ) -> CGFloat {
        let view = Text(text).font(font).fixedSize().environment(\.dynamicTypeSize, size)
        return ImageRenderer(content: view).uiImage?.size.width ?? -1
    }

    /// Rendered size of any view at a Dynamic Type size.
    static func size<Content: View>(of content: Content, at size: DynamicTypeSize = .large) -> CGSize {
        let view = content.fixedSize().environment(\.dynamicTypeSize, size)
        return ImageRenderer(content: view).uiImage?.size ?? .zero
    }
}
