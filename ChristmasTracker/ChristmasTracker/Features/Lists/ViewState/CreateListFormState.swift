//
//  CreateListFormState.swift
//  ChristmasTracker
//
//  FRM1-3 (spec 04 sections 3, 7.2, 8): the pure state behind the Create list form. The action bar labels in the
//  order of section 7.2, the field errors (and when they may show, through `FormErrorTiming`), the first field to
//  focus after a tap on the dimmed button, the dirty rule for the discard prompt, the request, and the year buttons.
//

import Foundation

nonisolated enum CreateListField: Hashable, Sendable, CaseIterable {
    case name
    case theme
}

nonisolated struct CreateListFormState: Equatable, Sendable {

    /// Typing stops a few characters past the limit, so a paste shows the error instead of silently cutting
    /// (spec 04 section 3.3; the prototype uses 260 for the name).
    static let nameInputLimit = 260
    static let themeInputLimit = 560

    var recipientId: String
    var name: String
    var theme = ""
    var visibility: ListVisibility = .private
    var year: Int

    private let initial: Initial

    private struct Initial: Equatable, Sendable {
        let recipientId: String
        let name: String
        let year: Int
    }

    init(recipientId: String, name: String, year: Int) {
        self.recipientId = recipientId
        self.name = name
        self.year = year
        initial = Initial(recipientId: recipientId, name: name, year: year)
    }

    // MARK: Action bar (7.2)

    var actionBar: FormActionBarState {
        FormActionBarState(
            checks: [
                .init("Add a name", applies: nameProblem == .empty),
                .init("Shorten the name", applies: nameProblem == .tooLong),
                .init("Shorten the theme", applies: themeIsTooLong)
            ],
            readyLabel: "Create list",
            busyLabel: "Creating list…"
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

    /// The error of a field, whatever the timing.
    func error(for field: CreateListField) -> String? {
        switch field {
        case .name:
            switch nameProblem {
            case .empty: return "Add a name for the list."
            case .tooLong: return "Names can be up to \(ListFormValidation.nameLimit) characters."
            case nil: return nil
            }
        case .theme:
            return themeIsTooLong ? "Keep this under \(ListFormValidation.themeLimit) characters." : nil
        }
    }

    /// The error to draw now: only after a blur or a tap on the dimmed button, never while typing.
    func shownError(for field: CreateListField, timing: FormErrorTiming<CreateListField>) -> String? {
        timing.shows(field) ? error(for: field) : nil
    }

    var firstFieldWithError: CreateListField? {
        CreateListField.allCases.first { error(for: $0) != nil }
    }

    // MARK: Dirty and request

    var isDirty: Bool {
        Initial(recipientId: recipientId, name: name, year: year) != initial
            || !theme.isEmpty || visibility != .private
    }

    func makeInput() -> CreateListInput {
        ListFormValidation.makeCreateInput(
            recipientId: recipientId, name: name, theme: theme, year: year, visibility: visibility
        )
    }
}

/// The two year buttons of the YEAR card: one year at a time, never outside `ListFormValidation.yearRange`.
nonisolated enum CreateListYear {

    static func previous(from year: Int) -> Int {
        max(year - 1, ListFormValidation.yearRange.lowerBound)
    }

    static func next(from year: Int) -> Int {
        min(year + 1, ListFormValidation.yearRange.upperBound)
    }

    static func canStepPrevious(from year: Int) -> Bool { year > ListFormValidation.yearRange.lowerBound }

    static func canStepNext(from year: Int) -> Bool { year < ListFormValidation.yearRange.upperBound }

    /// "Christmas 2026", without a thousands separator.
    static func title(for year: Int) -> String { "Christmas \(year)" }
}

extension ListVisibility {
    /// FRM1-3 (spec 04 section 3.1): the line under a visibility row.
    var formSummary: String {
        switch self {
        case .private, .inviteOnly, .friendsOnly: "Only people you add"
        case .public: "Anyone with the app can look at it"
        }
    }
}
