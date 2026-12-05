//
//  Tag.swift
//  ChristmasTracker
//
//  DSH-1: a pill tag, 24pt tall at the default size, 10pt radius (DSH1b-S3, `AppRadius.tag`), tinted fill. The words are always the
//  text colour; warn and alert carry an icon. The tag is one accessibility element reading its words.
//

import SwiftUI

struct Tag: View {
    let state: TagState

    /// Tags are 10pt (design language section 4); pills stay at `AppRadius.pill`.
    static let cornerRadius = AppRadius.tag

    @ScaledMetric(relativeTo: .caption) private var minHeight = AppSize.tagHeight

    var body: some View {
        HStack(spacing: AppSpacing.xs) {
            if let icon = state.resolvedIcon {
                Image(systemName: icon)
                    .appText(.pillTag)
            }
            Text(state.displayText)
                .appText(.pillTag)
        }
        .foregroundStyle(state.tone.labelColor)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, AppSpacing.sm)
        .frame(minHeight: minHeight)
        .background(
            state.tone.fillColor,
            in: RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        )
        .overlay {
            if let border = state.tone.borderColor {
                RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                    .strokeBorder(border, lineWidth: TagTone.borderWidth)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.accessibilityLabel)
    }
}

#Preview("Tags") {
    VStack(alignment: .leading, spacing: AppSpacing.sm) {
        Tag(state: .viewer)
        Tag(state: .coOwner)
        Tag(state: .notSharedYet)
        Tag(state: .sharedWith(count: 3))
        Tag(state: .nearLimit)
        Tag(state: .overBy(30, currencyCode: "USD", locale: Locale(identifier: "en_US")))
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}

#Preview("Tags, dark") {
    VStack(alignment: .leading, spacing: AppSpacing.sm) {
        Tag(state: .viewer)
        Tag(state: .nearLimit)
        Tag(state: .overBy(30, currencyCode: "USD", locale: Locale(identifier: "en_US")))
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .preferredColorScheme(.dark)
}

#Preview("Tags, largest text") {
    Tag(state: .overBy(30, currencyCode: "USD", locale: Locale(identifier: "en_US")))
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
        .dynamicTypeSize(.accessibility5)
}
