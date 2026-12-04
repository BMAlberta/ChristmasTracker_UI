//
//  ConfirmOnce.swift
//  ChristmasTracker
//
//  LST1-7: a one-shot latch for the confirm button of a destructive sheet. The sheet stays on screen while it
//  animates away, so a second tap could start the handler twice; only the first `claim()` returns true.
//

nonisolated struct ConfirmOnce: Equatable, Sendable {
    private(set) var isUsed = false

    /// True for the first call only.
    mutating func claim() -> Bool {
        guard !isUsed else { return false }
        isUsed = true
        return true
    }
}
