//
//  PriorityBars.swift
//  ChristmasTracker
//
//  LST1-5b: the three-bar priority glyph drawn as capsules in the person's hue, scaled with Dynamic Type,
//  and `PriorityLabel`, which pairs the bars with the word. Never colour alone: the word is always read.
//

import SwiftUI

struct PriorityBars: View {
    let state: PriorityBarsState
    /// True when a neighbouring label already reads the priority (the glyph is then hidden from VoiceOver).
    var isDecorative = false

    @ScaledMetric(relativeTo: .caption) private var scaledTallest = PriorityBarsState.tallest

    /// Scale of every dimension relative to the default size.
    private var factor: CGFloat { scaledTallest / PriorityBarsState.tallest }

    var body: some View {
        HStack(alignment: .bottom, spacing: PriorityBarsState.barGap * factor) {
            ForEach(state.bars) { bar in
                Capsule()
                    .fill(bar.isFilled ? state.filledPair.color : state.emptyPair.color)
                    .frame(width: PriorityBarsState.barWidth * factor, height: bar.height * factor)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.accessibilityLabel)
        .accessibilityHidden(isDecorative)
    }
}

struct PriorityLabel: View {
    let state: PriorityBarsState

    @ScaledMetric(relativeTo: .caption) private var gap = AppSize.priorityLabelGap

    var body: some View {
        HStack(spacing: gap) {
            PriorityBars(state: state, isDecorative: true)
            Text(state.word)
                .appText(.secondary)
                .foregroundStyle(PriorityBarsState.wordPair.color)
                // A one-word priority is never broken inside the word ('Hig / h'); the row stacks instead.
                .fixedSize(horizontal: true, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.accessibilityLabel)
    }
}

#Preview("Priority") {
    PriorityGallery()
}

#Preview("Priority, dark") {
    PriorityGallery()
        .preferredColorScheme(.dark)
}

#Preview("Priority, largest text") {
    PriorityGallery()
        .dynamicTypeSize(.accessibility5)
}

private struct PriorityGallery: View {
    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            PriorityLabel(state: PriorityBarsState(priority: .high, hue: .c1))
            PriorityLabel(state: PriorityBarsState(priority: .medium, hue: .c4))
            PriorityLabel(state: PriorityBarsState(priority: .low, hue: .c5))
            PriorityBars(state: PriorityBarsState(priority: .high, hue: .c8))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
    }
}
