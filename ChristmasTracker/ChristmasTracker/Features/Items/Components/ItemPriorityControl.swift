//
//  ItemPriorityControl.swift
//  ChristmasTracker
//
//  FRM1-5 (spec 04 section 5.4): the three-way High, Medium, Low control of the item form, the line under it that
//  shows the word with its number ("Low (8)"), and the note that names the bands. The control holds no state of its
//  own: the form decides what a choice sets (`selectPriority`). VoiceOver speaks "Medium priority, 4".
//

import SwiftUI

struct ItemPriorityControl: View {
    let priority: Int
    let onSelect: (PriorityBand) -> Void

    private var selection: Binding<PriorityBand> {
        Binding(get: { PriorityBand.band(for: priority) }, set: { onSelect($0) })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Picker("Priority", selection: selection) {
                ForEach(PriorityBand.allCases, id: \.self) { band in
                    Text(band.title).tag(band)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityValue(PriorityBand.accessibilityValue(for: priority))
            .accessibilityIdentifier("item.priority.segmented")
            Text(PriorityBand.lineText(for: priority))
                .appText(.rowTitle)
                .foregroundStyle(Color.textPrimaryColor)
                // Spec 04 section 8: the phrase is spoken once, by the control's value ("Medium priority, 4").
                .accessibilityHidden(true)
                .accessibilityIdentifier("item.priority.value")
            Text(PriorityBand.note)
                .appText(.secondary)
                .foregroundStyle(Color.textMutedColor)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#Preview("Priority") {
    ItemPriorityControl(priority: 4, onSelect: { _ in })
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
}
