//
//  FormErrorTiming.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 D3): when a field error may show. After the field loses focus, or after a tap on the dimmed
//  button (all fields at once); never while the person is typing in the field. Focusing a field (also the move of
//  focus to the first error after a tap) does not hide an error; the first edit does, until the next blur.
//

nonisolated struct FormErrorTiming<Field: Hashable & Sendable>: Equatable, Sendable {

    private var blurred: Set<Field> = []
    private var revealedAll = false
    private var typingIn: Set<Field> = []

    init() {}

    mutating func focus(_ field: Field) {
        typingIn.remove(field)
    }

    /// The person changed the field's text.
    mutating func edited(_ field: Field) {
        typingIn.insert(field)
    }

    mutating func blur(_ field: Field) {
        typingIn.remove(field)
        blurred.insert(field)
    }

    /// A tap on the dimmed button.
    mutating func revealAll() {
        revealedAll = true
        typingIn.removeAll()
    }

    mutating func reset() {
        self = FormErrorTiming()
    }

    func shows(_ field: Field) -> Bool {
        guard !typingIn.contains(field) else { return false }
        return revealedAll || blurred.contains(field)
    }

    /// The field that takes focus after a tap on the dimmed button: the first in form order with an error.
    func firstFieldToFocus(inOrder fields: [Field], hasError: (Field) -> Bool) -> Field? {
        fields.first(where: hasError)
    }
}
