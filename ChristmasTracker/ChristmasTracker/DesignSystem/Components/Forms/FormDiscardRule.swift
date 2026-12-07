//
//  FormDiscardRule.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.4): one rule for closing every form. A form with no changes closes at once. A form
//  with unsaved changes asks "Discard changes?" with "Discard" (destructive) and "Keep editing". Swipe-to-dismiss
//  is disabled while the form is dirty or saving. While saving the form is locked, so a close request is ignored.
//

nonisolated enum FormDiscardRule {

    enum Decision: Equatable, Sendable {
        case closeNow
        case askToDiscard
        case ignore
    }

    static let title = "Discard changes?"
    static let discardTitle = "Discard"
    static let keepEditingTitle = "Keep editing"

    static func decision(isDirty: Bool, isSaving: Bool) -> Decision {
        if isSaving { return .ignore }
        return isDirty ? .askToDiscard : .closeNow
    }

    static func blocksInteractiveDismiss(isDirty: Bool, isSaving: Bool) -> Bool {
        isDirty || isSaving
    }
}
