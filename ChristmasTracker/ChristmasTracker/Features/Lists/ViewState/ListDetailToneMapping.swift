//
//  ListDetailToneMapping.swift
//  ChristmasTracker
//
//  LST1-5a: the pure mapping from the list detail tone and chip to the shared tag tone, the tag and the
//  sentence icon. Views take these values; nothing here draws.
//

import Foundation

extension ListDetailTone {
    /// The tag tone a chip of this tone is drawn in.
    nonisolated var tagTone: TagTone {
        switch self {
        case .none: return .quiet
        case .calm: return .calm
        case .warn: return .warn
        case .alert: return .alert
        case .neutral: return .neutral
        }
    }

    /// The sentence icon: the gift for no tone (the same as `DashboardSentence.iconName`), the calm check for the
    /// calm tone only, then warn and alert; an archived sentence (neutral) takes the clock (spec 02 section 4.3
    /// rule 7, section 14; the archive box is the menu action).
    nonisolated var iconName: String {
        switch self {
        case .none: return AppIcons.gift
        case .calm: return AppIcons.calm
        case .warn: return AppIcons.warning
        case .alert: return AppIcons.alert
        case .neutral: return AppIcons.clock
        }
    }
}

extension ListDetailChip {
    /// The chip as a shared tag: the same words, the tone's colors, and the clock for a neutral (archived) chip.
    nonisolated var tagState: TagState {
        TagState(text: text, tone: tone.tagTone, icon: tone == .neutral ? AppIcons.clock : nil)
    }
}
