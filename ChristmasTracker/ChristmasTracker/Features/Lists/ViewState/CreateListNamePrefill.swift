//
//  CreateListNamePrefill.swift
//  ChristmasTracker
//
//  FRM1-3 (spec 04 section 3.2): the Create list name starts as "NAME's YEAR Christmas List" ("My YEAR Christmas
//  List" for yourself). It follows the recipient and the year until the person edits it; after that it is never
//  overwritten, even when the text is edited back to the suggested text or cleared. The first name is as the app
//  stores it.
//

nonisolated struct CreateListNamePrefill: Equatable, Sendable {

    private(set) var name: String
    private(set) var isEdited = false
    private var recipientFirstName: String?
    private var year: Int

    /// - Parameter recipientFirstName: nil means yourself.
    init(recipientFirstName: String?, year: Int) {
        self.recipientFirstName = recipientFirstName
        self.year = year
        name = Self.suggestedName(recipientFirstName: recipientFirstName, year: year)
    }

    static func suggestedName(recipientFirstName: String?, year: Int) -> String {
        if let recipientFirstName {
            return "\(recipientFirstName)'s \(year) Christmas List"
        }
        return "My \(year) Christmas List"
    }

    mutating func recipientChanged(firstName: String?) {
        recipientFirstName = firstName
        refresh()
    }

    mutating func yearChanged(_ newYear: Int) {
        year = newYear
        refresh()
    }

    /// The person typed in the name field: from now on the name is theirs.
    mutating func edited(to text: String) {
        isEdited = true
        name = text
    }

    private mutating func refresh() {
        guard !isEdited else { return }
        name = Self.suggestedName(recipientFirstName: recipientFirstName, year: year)
    }
}
