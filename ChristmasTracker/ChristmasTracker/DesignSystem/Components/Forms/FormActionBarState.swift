//
//  FormActionBarState.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.2): the pure logic of the form action bar. Each form supplies its checks in order;
//  the first one that applies names what is missing and dims the button (it stays tappable: a tap reveals every
//  error at once). With nothing wrong the ready label shows; while saving the busy label shows and taps are ignored.
//  `FormActionBarPlacement` is the sizing and placement rule: pinned above the keyboard, or at the end of the
//  scroll content at accessibility sizes.
//

import CoreGraphics

nonisolated struct FormActionBarState: Equatable, Sendable {

    struct Check: Equatable, Sendable {
        let label: String
        let applies: Bool

        init(_ label: String, applies: Bool) {
            self.label = label
            self.applies = applies
        }
    }

    enum Tap: Equatable, Sendable {
        /// Nothing is wrong: do the form's action.
        case submit
        /// The button is dimmed: show every error at once and move focus to the first one.
        case revealErrors
        /// Saving: do nothing.
        case ignore
    }

    let checks: [Check]
    let readyLabel: String
    let busyLabel: String

    /// The label to show: busy, else the first check that applies, else the ready label.
    func label(isBusy: Bool) -> String {
        if isBusy { return busyLabel }
        return checks.first(where: \.applies)?.label ?? readyLabel
    }

    /// True while a check applies (and the form is not saving): the fill is dimmed but the button stays tappable.
    func isDimmed(isBusy: Bool) -> Bool {
        !isBusy && checks.contains(where: \.applies)
    }

    func tap(isBusy: Bool) -> Tap {
        if isBusy { return .ignore }
        return isDimmed(isBusy: false) ? .revealErrors : .submit
    }
}

nonisolated struct FormActionBarPlacement: Equatable, Sendable {

    enum Mode: Equatable, Sendable {
        /// Docked above the keyboard or the home indicator, with a fade.
        case pinned
        /// Not pinned: the last thing in the scroll content (spec 02 section 17 item 1).
        case endOfContent
    }

    let mode: Mode
    let buttonHeight: CGFloat
    /// Padding above and below the label; at accessibility sizes the button grows with its label (item 15).
    let verticalPadding: CGFloat

    static func rule(isAccessibilitySize: Bool, isCompact: Bool) -> FormActionBarPlacement {
        FormActionBarPlacement(
            mode: isAccessibilitySize ? .endOfContent : .pinned,
            buttonHeight: isCompact ? FormMetrics.actionBarCompactHeight : FormMetrics.actionBarHeight,
            verticalPadding: isAccessibilitySize ? PrimaryButtonLabelTable.largeTextVerticalPadding : 0
        )
    }
}
