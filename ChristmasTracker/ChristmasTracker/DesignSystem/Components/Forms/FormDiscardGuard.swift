//
//  FormDiscardGuard.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.4): the shared discard prompt for any form. Apply `.formDiscardGuard` to the form's
//  root and call `FormDiscardRule.request(...)` from the close circle. While dirty or saving, swipe-to-dismiss is
//  disabled. For a pushed screen (no swipe-down dismissal) use `.formDiscardBackGuard`, which also replaces the
//  Back button while dirty, so the edge swipe and Back both ask first.
//

import SwiftUI

extension FormDiscardRule {
    /// Runs the close request: closes at once, asks (sets `isAsking`), or does nothing while saving.
    static func request(isDirty: Bool, isSaving: Bool, isAsking: Binding<Bool>, close: () -> Void) {
        switch decision(isDirty: isDirty, isSaving: isSaving) {
        case .closeNow: close()
        case .askToDiscard: isAsking.wrappedValue = true
        case .ignore: break
        }
    }
}

private struct FormDiscardGuardModifier: ViewModifier {
    let isDirty: Bool
    let isSaving: Bool
    @Binding var isAsking: Bool
    let onDiscard: () -> Void

    func body(content: Content) -> some View {
        content
            .interactiveDismissDisabled(FormDiscardRule.blocksInteractiveDismiss(isDirty: isDirty, isSaving: isSaving))
            // An alert: a confirmationDialog is a popover without the Keep editing button on this OS (FRM1-4).
            .alert(FormDiscardRule.title, isPresented: $isAsking) {
                Button(FormDiscardRule.discardTitle, role: .destructive, action: onDiscard)
                    .tint(Color.destructiveColor)
                    .accessibilityIdentifier("form.discard.confirm")
                Button(FormDiscardRule.keepEditingTitle, role: .cancel) {}
                    .accessibilityIdentifier("form.discard.keepEditing")
            }
    }
}

private struct FormDiscardBackGuardModifier: ViewModifier {
    let isDirty: Bool
    let isSaving: Bool
    @Binding var isAsking: Bool

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(isDirty)
            .toolbar {
                if isDirty {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            FormDiscardRule.request(isDirty: isDirty, isSaving: isSaving, isAsking: $isAsking) {}
                        } label: {
                            Label("Back", systemImage: AppIcons.back)
                        }
                        .accessibilityIdentifier("form.backButton")
                    }
                }
            }
    }
}

extension View {
    /// The discard prompt and the swipe-to-dismiss rule of spec 04 section 7.4.
    func formDiscardGuard(
        isDirty: Bool,
        isSaving: Bool,
        isAsking: Binding<Bool>,
        onDiscard: @escaping () -> Void
    ) -> some View {
        modifier(FormDiscardGuardModifier(isDirty: isDirty, isSaving: isSaving, isAsking: isAsking, onDiscard: onDiscard))
    }

    /// For a pushed screen: while dirty the Back button asks first (the edge swipe goes with the hidden button).
    func formDiscardBackGuard(isDirty: Bool, isSaving: Bool, isAsking: Binding<Bool>) -> some View {
        modifier(FormDiscardBackGuardModifier(isDirty: isDirty, isSaving: isSaving, isAsking: isAsking))
    }
}
