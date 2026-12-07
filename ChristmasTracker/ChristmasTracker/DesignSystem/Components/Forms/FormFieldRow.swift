//
//  FormFieldRow.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.1): a field row, 52pt minimum, the label in caps above the value. Focus tints the row
//  `primary` at 6%. An error tints it `accent` at 10% and shows the error row under the value. The caller decides
//  when the error shows (`FormErrorTiming`) and passes `errorMessage` only then. Rows sit in `FormCard` with a 1pt
//  separator between them. The caller's field applies `formFieldAccessibility(label:error:)`; a newly shown error
//  is announced once.
//

import SwiftUI

struct FormFieldRow<Field: View>: View {
    let label: String
    var errorMessage: String?
    var isFocused = false
    @ViewBuilder var field: () -> Field

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(label)
                .appText(.pillTag)
                .textCase(.uppercase)
                .tracking(FormMetrics.fieldLabelTracking)
                .foregroundStyle(Color.textMutedColor)
                .accessibilityHidden(true)
            field()
                .appText(.body)
                .foregroundStyle(Color.textPrimaryColor)
            if let errorMessage {
                FormFieldErrorRow(message: errorMessage, hiddenFromVoiceOver: true)
            }
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, AppSpacing.sm)
        .frame(maxWidth: .infinity, minHeight: FormMetrics.fieldRowMinHeight, alignment: .leading)
        .background(rowTint)
        .onChange(of: errorMessage) { old, new in
            if old == nil, let new {
                AccessibilityNotification.Announcement(new).post()
            }
        }
    }

    private var rowTint: Color {
        if errorMessage != nil {
            return Color.destructiveColor.opacity(FormTintTable.errorRowAccentOpacity)
        }
        return isFocused ? Color.primaryColor.opacity(FormTintTable.focusedRowPrimaryOpacity) : Color.clear
    }
}

extension View {
    /// The field's accessibility label is the label text without the caps styling; the error is its value.
    func formFieldAccessibility(label: String, error: String?) -> some View {
        accessibilityLabel(label)
            .accessibilityValue(error ?? "")
    }
}

/// The 1pt separator between two rows of a card.
struct FormRowSeparator: View {
    var body: some View {
        Rectangle()
            .fill(Color.borderColor)
            .frame(height: AppCardStyle.borderWidth)
            .accessibilityHidden(true)
    }
}

#Preview("Field rows") {
    struct Demo: View {
        @State private var name = ""
        @State private var theme = "Cozy"
        @FocusState private var focused: Bool

        var body: some View {
            FormCard {
                FormFieldRow(label: "Name", errorMessage: "Add a name for the list.") {
                    TextField("Name", text: $name)
                        .formFieldAccessibility(label: "Name", error: "Add a name for the list.")
                }
                FormRowSeparator()
                FormFieldRow(label: "Theme", isFocused: true) {
                    TextField("Theme", text: $theme)
                        .focused($focused)
                        .formFieldAccessibility(label: "Theme", error: nil)
                }
            }
            .padding(AppSpacing.lg)
            .background(Color.backgroundPrimaryColor)
        }
    }
    return Demo()
}
