//
//  AvatarTileState.swift
//  ChristmasTracker
//
//  DSH-1: the pure view state of an avatar tile. The initial is always present, so colour never
//  identifies a person alone. The tile is decorative: the name is read next to it.
//

import Foundation

nonisolated struct AvatarTileState: Equatable, Sendable {
    let initial: String
    let style: AvatarTileStyle

    init(name: String, style: AvatarTileStyle) {
        self.initial = Self.initial(from: name)
        self.style = style
    }

    /// Hidden from VoiceOver: the person's name is read by the row or card.
    var isDecorative: Bool { true }

    /// First letter of the trimmed name, uppercased; "?" when there is none.
    static func initial(from name: String) -> String {
        guard let first = name.trimmingCharacters(in: .whitespacesAndNewlines).first else { return "?" }
        return String(first).uppercased()
    }
}
