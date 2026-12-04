//
//  ViewModeSwitch.swift
//  ChristmasTracker
//
//  LST1-5c: the icon-only segmented control behind both view switches (the Dashboard's list view and the list
//  detail's item view), generalised from DashboardViewSwitch. Each segment is a button of at least 44pt with
//  the caller's VoiceOver label and identifier, and the selected trait when chosen. A group label, when given,
//  makes the three buttons one labelled group. The pressed state is opt-in so the Dashboard stays as it was.
//

import SwiftUI

struct ViewModeSwitch<Mode: Hashable & Sendable>: View {
    let options: [ViewModeOption<Mode>]
    let selection: Mode
    var groupLabel: String?
    var showsPressedState = false
    let onSelect: (Mode) -> Void

    var body: some View {
        grouped
    }

    @ViewBuilder
    private var grouped: some View {
        if let groupLabel {
            card
                .accessibilityElement(children: .contain)
                .accessibilityLabel(groupLabel)
        } else {
            card
        }
    }

    private var card: some View {
        HStack(spacing: .zero) {
            ForEach(options, id: \.mode) { option in
                segment(option)
            }
        }
        .appCard(padding: AppCardStyle.groupedPadding)
    }

    /// The Button carries the label, selected trait and identifier directly, as the Dashboard's did. The
    /// default branch keeps the old modifier order exactly; the pressed branch draws the same highlight
    /// from a button style.
    @ViewBuilder
    private func segment(_ option: ViewModeOption<Mode>) -> some View {
        let isSelected = option.mode == selection
        if showsPressedState {
            Button { onSelect(option.mode) } label: {
                Image(systemName: option.iconName)
                    .appText(.button)
                    .frame(minWidth: AppSize.minTarget, minHeight: AppSize.minTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(ViewModePressedStyle(isSelected: isSelected))
            .accessibilityLabel(option.label)
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            .accessibilityIdentifier(option.identifier)
        } else {
            Button { onSelect(option.mode) } label: {
                Image(systemName: option.iconName)
                    .appText(.button)
                    .foregroundStyle(isSelected ? Color.primaryColor : Color.textMutedColor)
                    .frame(minWidth: AppSize.minTarget, minHeight: AppSize.minTarget)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: AppRadius.cell, style: .continuous)
                                .fill(Color.primaryColor.opacity(ThemeTint.person))
                        }
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(option.label)
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            .accessibilityIdentifier(option.identifier)
        }
    }
}

/// Shows the highlight while the segment is pressed, as well as when it is selected.
private struct ViewModePressedStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        let isHighlighted = isSelected || configuration.isPressed
        configuration.label
            .foregroundStyle(isHighlighted ? Color.primaryColor : Color.textMutedColor)
            .background {
                if isHighlighted {
                    RoundedRectangle(cornerRadius: AppRadius.cell, style: .continuous)
                        .fill(Color.primaryColor.opacity(ThemeTint.person))
                }
            }
    }
}

#Preview("View mode switch") {
    ViewModeSwitchGallery()
}

#Preview("View mode switch, dark") {
    ViewModeSwitchGallery()
        .preferredColorScheme(.dark)
}

#Preview("View mode switch, largest text") {
    ViewModeSwitchGallery()
        .dynamicTypeSize(.accessibility5)
}

private struct ViewModeSwitchGallery: View {
    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            ForEach(ListItemViewMode.allCases, id: \.self) { mode in
                ViewModeSwitch(
                    options: ListItemViewMode.switchOptions,
                    selection: mode,
                    groupLabel: ListItemViewMode.switchGroupLabel,
                    showsPressedState: true,
                    onSelect: { _ in }
                )
            }
            ForEach(DashboardViewMode.allCases, id: \.self) { mode in
                ViewModeSwitch(options: DashboardViewMode.switchOptions, selection: mode, onSelect: { _ in })
            }
        }
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
    }
}
