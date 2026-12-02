//
//  DashboardSentence+Header.swift
//  ChristmasTracker
//
//  LST1-5a: how the dashboard sentence feeds the shared header sentence view: the chip it draws.
//

import Foundation

extension DashboardSentence {
    /// The warn or alert chip, drawn as a tag; nil when the sentence has no chip words.
    nonisolated var chipTag: TagState? {
        chipText.map { TagState(text: $0, tone: tone == .alert ? .alert : .warn) }
    }
}
