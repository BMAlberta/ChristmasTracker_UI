//
//  ViewModeSwitchState.swift
//  ChristmasTracker
//
//  LST1-5c: the plain values behind the generic view mode switch. The caller supplies one option per mode
//  (icon, VoiceOver label, identifier) and, optionally, a label for the group. The colours are named once here
//  so the contrast tests can read the same pairs the view paints.
//

import Foundation

nonisolated struct ViewModeOption<Mode: Hashable & Sendable>: Equatable, Sendable {
    let mode: Mode
    let iconName: String
    let label: String
    let identifier: String
}

nonisolated enum ViewModeSwitchStyle {
    /// The selected icon: the primary colour.
    static let selectedIconPair = ThemeColorPair(token: .primary)
    /// The selected segment, and the pressed segment: the primary colour at 16% over the card.
    static let selectedFillPair = selectedIconPair.overSurface(opacity: ThemeTint.person)
    /// An unselected icon: muted text.
    static let idleIconPair = ThemeColorPair(token: .textMuted)
    /// The card the switch sits on.
    static let surfacePair = ThemeColorPair(token: .surface)
}
