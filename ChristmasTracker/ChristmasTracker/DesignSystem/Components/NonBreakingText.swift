//
//  NonBreakingText.swift
//  ChristmasTracker
//
//  DSH1b-S2: a money pair ("$X of $Y", "$X left", "over $X", "Over by $X") must not break across lines.
//  Drawn strings join the pair with U+00A0; strings that are read aloud or compared keep ordinary spaces
//  (`spoken` turns the non-breaking spaces back).
//

import Foundation

nonisolated enum NonBreakingText {

    static let space = "\u{00A0}"

    /// The parts joined by non-breaking spaces.
    static func joined(_ parts: String...) -> String {
        parts.joined(separator: space)
    }

    /// Meta parts joined by "·" with a non-breaking space BEFORE each dot and an ordinary space after it, so a
    /// wrapped line never begins with the dot (POLISH1-4, B7). `spoken` turns it back into " · ".
    static func joinedWithDots(_ parts: [String]) -> String {
        parts.joined(separator: "\(space)· ")
    }

    /// The same words with ordinary spaces (U+00A0 and U+202F become " "), for VoiceOver and plain text.
    static func spoken(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
    }
}
