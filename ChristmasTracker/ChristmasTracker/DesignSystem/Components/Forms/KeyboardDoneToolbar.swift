//
//  KeyboardDoneToolbar.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 5.2, spec 02 section 17 item 11): the "Done" button above the keyboard. The decimal pad
//  has no Return key, so every field of the forms gets this one. Done only drops focus: no submit, no validation.
//  Identifier `buy.keyboardDone` (shared with the Record purchase sheet).
//

import SwiftUI

extension View {
    /// Adds a Done button above the keyboard that calls `onDone` (drop focus there).
    func keyboardDoneToolbar(onDone: @escaping () -> Void) -> some View {
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done", action: onDone)
                    .accessibilityLabel("Done")
                    .accessibilityIdentifier("buy.keyboardDone")
            }
        }
    }
}
