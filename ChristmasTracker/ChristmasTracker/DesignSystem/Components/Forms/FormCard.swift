//
//  FormCard.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.1): a card of form rows: surface fill, 1pt line border, radius 20 (design language 4;
//  `appCard()` is still 12 until the global card radius is decided), a 1pt separator between rows. Rows pad
//  themselves. The one hand-built card of the forms, listed in the surface scan allowlist.
//

import SwiftUI

/// A card of field rows: surface fill, 1pt line border, radius 20 (design language 4), a 1pt separator between rows.
struct FormCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
        VStack(spacing: 0) {
            content()
        }
        .background(Color.surfaceColor)
        .clipShape(shape)
        .overlay { shape.strokeBorder(Color.borderColor, lineWidth: AppCardStyle.borderWidth) }
    }
}

#Preview("Form card") {
    FormCard {
        Text("A row")
            .appText(.body)
            .foregroundStyle(Color.textPrimaryColor)
            .frame(maxWidth: .infinity, minHeight: FormMetrics.fieldRowMinHeight, alignment: .leading)
            .padding(.horizontal, AppSpacing.lg)
        FormRowSeparator()
        Text("Another row")
            .appText(.body)
            .foregroundStyle(Color.textPrimaryColor)
            .frame(maxWidth: .infinity, minHeight: FormMetrics.fieldRowMinHeight, alignment: .leading)
            .padding(.horizontal, AppSpacing.lg)
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}
