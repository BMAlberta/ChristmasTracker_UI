//
//  DashboardCardWords.swift
//  ChristmasTracker
//
//  DSH1b-S2: the drawn words of the Detailed card that hold a pair ("of $300.00", "8 of 12", "Bought 8").
//  Each pair is joined with non-breaking spaces so it never splits across lines.
//

import Foundation

nonisolated enum DashboardCardWords {

    /// "of $300.00" under a figure.
    static func ofSubLine(_ amount: String) -> String {
        NonBreakingText.joined("of", amount)
    }

    /// "8 of 12" in the progress row.
    static func progress(bought: Int, total: Int) -> String {
        NonBreakingText.joined("\(bought)", "of", "\(total)")
    }

    /// "Bought 8", "Open 4" next to the legend dot.
    static func legend(_ word: String, count: Int) -> String {
        NonBreakingText.joined(word, "\(count)")
    }
}
