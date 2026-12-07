//
//  EditListFormState.swift
//  ChristmasTracker
//
//  FRM1-4 (spec 04 sections 4, 7.2, 7.4, 8): the pure state behind the Edit list form. The action bar labels in the
//  order of section 7.2, the field errors (and when they may show, through `FormErrorTiming`), the first field to
//  focus after a tap on the dimmed button, the dirty rule for the discard prompt, the update request (only changed
//  fields; a typed co-owner email is part of the same update; the recipient and the year are never sent), and the
//  visibility rows (Private and Public, plus the stored row of an Invite only or Friends only list until changed).
//

import Foundation

nonisolated enum EditListField: Hashable, Sendable, CaseIterable {
    case name
    case theme
    case coOwnerEmail
}

nonisolated struct EditListFormState: Equatable, Sendable {

    var name: String
    var theme: String
    var visibility: ListVisibility
    var coOwnerEmail = ""
    /// The email field is closed until "Add a co-owner" or "Change" opens it.
    private(set) var isCoOwnerEmailOpen = false

    private let list: ListDetail

    init(list: ListDetail) {
        self.list = list
        name = list.name
        theme = list.theme ?? ""
        visibility = list.visibility
    }

    // MARK: Fixed after creation

    var recipientId: String { list.recipient.id }
    var recipientName: String { list.recipientName }
    var year: Int { list.year }
    var yearTitle: String { CreateListYear.title(for: list.year) }

    // MARK: Co-owner email

    mutating func openCoOwnerEmail() {
        isCoOwnerEmailOpen = true
    }

    /// The Cancel row: closes the field and clears the draft.
    mutating func cancelCoOwnerEmail() {
        isCoOwnerEmailOpen = false
        coOwnerEmail = ""
    }

    private var trimmedEmail: String { coOwnerEmail.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var hasEmail: Bool { isCoOwnerEmailOpen && !trimmedEmail.isEmpty }

    private var emailIsInvalid: Bool { hasEmail && !CoOwnerFormValidation.isValidEmail(coOwnerEmail) }

    private var coOwnerChange: CoOwnerChange {
        guard hasEmail else { return .unchanged }
        return CoOwnerFormValidation.makeChange(email: coOwnerEmail) ?? .unchanged
    }

    // MARK: Visibility rows

    /// Private and Public; an Invite only or Friends only list shows its own row first, selected, until changed.
    var visibilityRows: [ListVisibility] {
        let offered = ListFormValidation.selectableVisibilities
        return offered.contains(visibility) ? offered : [visibility] + offered
    }

    // MARK: Action bar (7.2)

    var actionBar: FormActionBarState {
        FormActionBarState(
            checks: [
                .init("Add a name", applies: nameProblem == .empty),
                .init("Shorten the name", applies: nameProblem == .tooLong),
                .init("Shorten the theme", applies: themeIsTooLong),
                .init("Check the email", applies: emailIsInvalid),
                .init("No changes yet", applies: !isDirty)
            ],
            readyLabel: "Save changes",
            busyLabel: "Saving…"
        )
    }

    // MARK: Errors

    private enum NameProblem { case empty, tooLong }

    private var nameProblem: NameProblem? {
        let count = name.trimmingCharacters(in: .whitespacesAndNewlines).count
        if count < 1 { return .empty }
        return count > ListFormValidation.nameLimit ? .tooLong : nil
    }

    private var themeIsTooLong: Bool {
        theme.trimmingCharacters(in: .whitespacesAndNewlines).count > ListFormValidation.themeLimit
    }

    /// The error of a field, whatever the timing. Same texts as Create; the email text is the shipped one.
    func error(for field: EditListField) -> String? {
        switch field {
        case .name:
            switch nameProblem {
            case .empty: return "Add a name for the list."
            case .tooLong: return "Names can be up to \(ListFormValidation.nameLimit) characters."
            case nil: return nil
            }
        case .theme:
            return themeIsTooLong ? "Keep this under \(ListFormValidation.themeLimit) characters." : nil
        case .coOwnerEmail:
            return emailIsInvalid ? "Enter a valid email address." : nil
        }
    }

    /// The error to draw now: only after a blur or a tap on the dimmed button, never while typing.
    func shownError(for field: EditListField, timing: FormErrorTiming<EditListField>) -> String? {
        timing.shows(field) ? error(for: field) : nil
    }

    var firstFieldWithError: EditListField? {
        EditListField.allCases.first { error(for: $0) != nil }
    }

    // MARK: Dirty and request

    /// Something differs from the loaded list, or a co-owner email is typed.
    var isDirty: Bool {
        hasChangedValue || hasEmail
    }

    private var hasChangedValue: Bool {
        ListFormValidation.makeUpdateInput(
            original: list, name: name, theme: theme, visibility: visibility
        ) != nil
    }

    /// Only the changed fields, or nil when nothing changed or the form is invalid.
    func makeInput() -> UpdateListInput? {
        guard firstFieldWithError == nil else { return nil }
        return ListFormValidation.makeUpdateInput(
            original: list, name: name, theme: theme, visibility: visibility, coOwner: coOwnerChange
        )
    }
}

/// The CO-OWNER card (spec 04 section 4.1): shown only when `canSetCoOwner` is true or a co-owner exists.
nonisolated struct EditListCoOwnerCard: Equatable, Sendable {

    let coOwnerName: String?
    let showsChange: Bool
    let showsRemove: Bool
    let showsAddRow: Bool

    init(list: ListDetail) {
        let section = CoOwnerSectionState(detail: list)
        coOwnerName = section.currentCoOwnerName
        showsChange = section.showsChange && list.coOwner != nil
        showsRemove = section.showsRemove
        showsAddRow = section.showsChange && list.coOwner == nil
    }

    var isShown: Bool { coOwnerName != nil || showsAddRow || showsChange }
}

/// Where a failed save or removal is shown (spec 04 section 4.3).
nonisolated enum EditListFailure {

    enum Placement: Equatable, Sendable {
        /// 404 `MEMBER_EMAIL_NOT_FOUND`: on the co-owner email field, nothing is saved.
        case coOwnerEmailField(message: String)
        /// The list is gone (404): the sheet closes (`ListScreenExit`).
        case closeSheet
        /// Everything else: the banner with Retry and Dismiss.
        case banner
    }

    static func placement(for error: ListError) -> Placement {
        if error == .memberEmailNotFound { return .coOwnerEmailField(message: error.userMessage) }
        if ListScreenExit.shouldDismissEdit(for: error) { return .closeSheet }
        return .banner
    }
}
