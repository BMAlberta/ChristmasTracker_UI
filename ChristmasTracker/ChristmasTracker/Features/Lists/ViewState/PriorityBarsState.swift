//
//  PriorityBarsState.swift
//  ChristmasTracker
//
//  LST1-5b: the pure state of the three-bar priority glyph (no SF Symbol matches it, so it is drawn as
//  three capsules). Filled bars are the person's hue, empty bars the hue tint. The word always sits beside
//  it, so the bars are never the only signal.
//

import CoreGraphics
import Foundation

/// Main actor by the project default: it reads the main actor spacing tokens.
struct PriorityBarsState: Equatable, Sendable {
    let priority: ListItemPriority
    /// A person hue, or brand green for the recipient's own list (the avatar is brand green there too).
    let style: AvatarTileStyle

    init(priority: ListItemPriority, hue: PersonHue) {
        self.init(priority: priority, style: .person(hue))
    }

    init(priority: ListItemPriority, style: AvatarTileStyle) {
        self.priority = priority
        self.style = style
    }

    /// Bar heights at the default size, shortest first (the glyph rises left to right).
    static let barHeights: [CGFloat] = [AppSize.priorityBarShort, AppSize.priorityBarMedium, AppSize.priorityBarTall]
    /// The tallest bar; the scale of the glyph is measured against it.
    static let tallest: CGFloat = AppSize.priorityBarTall
    static let barWidth: CGFloat = AppSize.priorityBarWidth
    static let barGap: CGFloat = AppSize.priorityBarGap

    /// The word's colour: muted text.
    static let wordPair = ThemeColorPair(token: .textMuted)

    struct Bar: Identifiable, Equatable, Sendable {
        let id: Int
        let height: CGFloat
        let isFilled: Bool
    }

    var segments: [Bool] {
        (0..<Self.barHeights.count).map { $0 < priority.barCount }
    }

    /// The capsules left to right, each with its default height and whether it is filled.
    var bars: [Bar] {
        let filled = segments
        return Self.barHeights.indices.map { Bar(id: $0, height: Self.barHeights[$0], isFilled: filled[$0]) }
    }

    var word: String { priority.word }
    var accessibilityLabel: String { "\(priority.word) priority" }
    var filledPair: ThemeColorPair { style.initialPair }
    var emptyPair: ThemeColorPair { style.tintPair }
}
