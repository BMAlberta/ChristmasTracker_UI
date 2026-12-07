//
//  FormFieldErrorRow.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.1): the error under a field. The alert icon in the accent colour plus one line of
//  `text` colour: colour never carries the error alone. A field row folds this into the field's accessibility
//  value (`formFieldAccessibility`) and hides this copy from VoiceOver; a standalone use leaves it visible.
//

import SwiftUI

struct FormFieldErrorRow: View {
    let message: String
    var hiddenFromVoiceOver = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: AppSpacing.xs) {
            Image(systemName: AppIcons.alert)
                .foregroundStyle(Color.destructiveColor)
                .accessibilityHidden(true)
            Text(message)
                .appText(.secondary)
                .foregroundStyle(Color.textPrimaryColor)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHidden(hiddenFromVoiceOver)
    }
}

#Preview("Field error") {
    FormFieldErrorRow(message: "Add a name for the list.")
        .padding(AppSpacing.lg)
}

#Preview("Field error - dark, large type") {
    FormFieldErrorRow(message: "Enter an amount like 24.99, with up to two decimals.")
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
        .dynamicTypeSize(.accessibility3)
        .preferredColorScheme(.dark)
}
