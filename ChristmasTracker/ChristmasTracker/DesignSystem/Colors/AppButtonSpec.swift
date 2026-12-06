//
//  AppButtonSpec.swift
//  ChristmasTracker
//
//  The pure button contract (no SwiftUI). Lives under DesignSystem/Colors because it names the
//  accent token, which the surface scans only allow in that folder.
//
//  Primary actions use PrimaryButtonStyle (capsule, primary fill, a contrast-tested label).
//  Secondary actions are `.bordered` and inherit the app tint. Destructive actions are `.bordered`
//  with the accent tint and the destructive role, never filled EXCEPT the confirm button inside
//  DestructiveConfirmationSheet (the destructive sheet), the only place cranberry may fill a button.
//

import CoreGraphics

nonisolated enum AppButtonKind: CaseIterable, Sendable {
    case primary, secondary, destructive
}

nonisolated enum AppButtonAppearance: Equatable, Sendable {
    case customPrimary
    case bordered
}

nonisolated struct AppButtonSpec: Equatable, Sendable {
    let appearance: AppButtonAppearance
    let tint: ThemeToken
    let isDestructiveRole: Bool
}

extension AppButtonKind {
    nonisolated var spec: AppButtonSpec {
        switch self {
        case .primary:
            return AppButtonSpec(appearance: .customPrimary, tint: .primary, isDestructiveRole: false)
        case .secondary:
            return AppButtonSpec(appearance: .bordered, tint: .primary, isDestructiveRole: false)
        case .destructive:
            return AppButtonSpec(appearance: .bordered, tint: .accent, isDestructiveRole: true)
        }
    }
}

/// The label color on the primary fill, per mode. Light: white on #1F4D3A (9.6:1).
/// Dark: the dark background token on #4FA58A (6.0:1), because white would fall under 4.5:1.
/// Taken from the status label table so the pair stays in one place.
nonisolated enum PrimaryButtonLabelTable {
    static let minimumHeight: CGFloat = 44
    /// POLISH5-3 (R11): the padding above and below the label at accessibility Dynamic Type sizes.
    static let largeTextVerticalPadding: CGFloat = 14

    static func label(mode: ThemeMode) -> ThemeLabel {
        ThemeStatusLabelTable.label(onFill: .primary, mode: mode)
    }
}

/// POLISH5-3 (R11): how the primary button is sized. At accessibility sizes the button grows with its label
/// (padding above and below the text, the normal minimum height); at normal sizes it is unchanged. The label is
/// centred line by line at every size.
nonisolated struct PrimaryButtonSizing: Equatable, Sendable {
    let verticalPadding: CGFloat
    let minimumHeight: CGFloat
    let centersLines: Bool

    static func rule(isAccessibilitySize: Bool) -> PrimaryButtonSizing {
        PrimaryButtonSizing(
            verticalPadding: isAccessibilitySize ? PrimaryButtonLabelTable.largeTextVerticalPadding : 0,
            minimumHeight: PrimaryButtonLabelTable.minimumHeight,
            centersLines: true
        )
    }
}
