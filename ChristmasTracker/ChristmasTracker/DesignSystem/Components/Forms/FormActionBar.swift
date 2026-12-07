//
//  FormActionBar.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.2): the primary button of a form. 54pt (48 compact). The label names what is missing
//  and the button is dimmed but still tappable: a tap on a dimmed button reveals every error (`onRevealErrors`).
//  While busy it shows a spinner and the busy label and ignores taps. Placement (pinned above the keyboard, or at
//  the end of the scroll content at accessibility sizes) is `FormScreen`'s job.
//

import SwiftUI

struct FormActionBar: View {
    let state: FormActionBarState
    let isBusy: Bool
    var isCompact = false
    /// The form's existing identifier, for example `createList.createButton`.
    let identifier: String
    let onSubmit: () -> Void
    let onRevealErrors: () -> Void

    var body: some View {
        let label = state.label(isBusy: isBusy)
        let placement = FormActionBarPlacement.rule(isAccessibilitySize: false, isCompact: isCompact)
        Button {
            switch state.tap(isBusy: isBusy) {
            case .submit: onSubmit()
            case .revealErrors: onRevealErrors()
            case .ignore: break
            }
        } label: {
            HStack(spacing: AppSpacing.sm) {
                if isBusy { ProgressView() }
                Text(label)
                    .appText(.button)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PrimaryButtonStyle(dimmed: state.isDimmed(isBusy: isBusy), minimumHeight: placement.buttonHeight))
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }
}

#Preview("Action bar - ready, dimmed, busy") {
    VStack(spacing: AppSpacing.lg) {
        let state = FormActionBarState(
            checks: [.init("Add a name", applies: false)], readyLabel: "Create list", busyLabel: "Creating list…")
        let missing = FormActionBarState(
            checks: [.init("Add a name", applies: true)], readyLabel: "Create list", busyLabel: "Creating list…")
        FormActionBar(state: state, isBusy: false, identifier: "preview.ready", onSubmit: {}, onRevealErrors: {})
        FormActionBar(state: missing, isBusy: false, identifier: "preview.dimmed", onSubmit: {}, onRevealErrors: {})
        FormActionBar(state: state, isBusy: true, identifier: "preview.busy", onSubmit: {}, onRevealErrors: {})
        FormActionBar(state: state, isBusy: false, isCompact: true, identifier: "preview.compact",
                      onSubmit: {}, onRevealErrors: {})
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}

#Preview("Action bar - dark, large type") {
    FormActionBar(
        state: FormActionBarState(
            checks: [.init("Add a description", applies: true)], readyLabel: "Add item", busyLabel: "Adding item…"),
        isBusy: false, identifier: "preview.large", onSubmit: {}, onRevealErrors: {}
    )
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .dynamicTypeSize(.accessibility3)
    .preferredColorScheme(.dark)
}
