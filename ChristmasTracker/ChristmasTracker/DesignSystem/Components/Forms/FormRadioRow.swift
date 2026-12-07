//
//  FormRadioRow.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.1): a radio row, 60pt minimum, with a 24pt ring. The selected row has the primary
//  filled ring and a `primary` 12% tint; the unselected ring is `text` at 58% so it passes 3:1. At accessibility
//  sizes the row stacks the leading tile above the text. The row is one VoiceOver element with the selected trait;
//  `formRadioGroup` makes the rows one group.
//

import SwiftUI

/// The spoken label of a radio row: "TITLE. SUBTITLE", without a second period when the title already ends in one
/// ("Tommy D." reads "Tommy D. Your child", FRM1-4).
nonisolated enum FormRadioRowLabel {
    static func make(title: String, subtitle: String?) -> String {
        guard let subtitle else { return title }
        let separator = title.hasSuffix(".") ? " " : ". "
        return title + separator + subtitle
    }
}

struct FormRadioRow<Leading: View>: View {
    let title: String
    var subtitle: String?
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder var leading: () -> Leading

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: AppSpacing.md) {
                ring
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        leading()
                        texts
                    }
                } else {
                    leading()
                    texts
                }
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.vertical, AppSpacing.md)
            .frame(maxWidth: .infinity, minHeight: FormMetrics.radioRowMinHeight, alignment: .leading)
            .background(isSelected ? Color.primaryColor.opacity(FormTintTable.selectedRadioPrimaryOpacity) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(FormRadioRowLabel.make(title: title, subtitle: subtitle))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(title)
                .appText(.rowTitle)
                .foregroundStyle(Color.textPrimaryColor)
            if let subtitle {
                Text(subtitle)
                    .appText(.secondary)
                    // Text inside a tint uses `text` (design language 3.4); muted on the 12% tint is 4.39:1.
                    .foregroundStyle(isSelected ? Color.textPrimaryColor : Color.textMutedColor)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var ring: some View {
        ZStack {
            if isSelected {
                Circle().fill(Color.primaryColor)
                Circle()
                    .fill(Color.onPrimaryColor)
                    .frame(width: FormMetrics.radioDotSize, height: FormMetrics.radioDotSize)
            } else {
                Circle().strokeBorder(Color.formUnselectedRingColor, lineWidth: FormMetrics.radioRingStroke)
            }
        }
        .frame(width: FormMetrics.radioRingSize, height: FormMetrics.radioRingSize)
        .accessibilityHidden(true)
    }
}

extension FormRadioRow where Leading == EmptyView {
    init(title: String, subtitle: String? = nil, isSelected: Bool, action: @escaping () -> Void) {
        self.init(title: title, subtitle: subtitle, isSelected: isSelected, action: action) { EmptyView() }
    }
}

extension View {
    /// The rows of one radio choice are a group of one element each.
    func formRadioGroup(label: String) -> some View {
        accessibilityElement(children: .contain)
            .accessibilityLabel(label)
    }
}

#Preview("Radio rows") {
    FormCard {
        FormRadioRow(title: "Private", subtitle: "Only people you add", isSelected: true, action: {})
        FormRowSeparator()
        FormRadioRow(title: "Public", subtitle: "Anyone with the app can look at it", isSelected: false, action: {})
    }
    .formRadioGroup(label: "Who can see it")
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
}

#Preview("Radio rows - dark, large type") {
    FormCard {
        FormRadioRow(title: "Private", subtitle: "Only people you add", isSelected: true, action: {})
        FormRowSeparator()
        FormRadioRow(title: "Public", subtitle: "Anyone with the app can look at it", isSelected: false, action: {})
    }
    .padding(AppSpacing.lg)
    .background(Color.backgroundPrimaryColor)
    .dynamicTypeSize(.accessibility3)
    .preferredColorScheme(.dark)
}
