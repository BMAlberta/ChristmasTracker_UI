//
//  ToastView.swift
//  ChristmasTracker
//
//  LST1-5b: the toast (design language 5.13) and the modifier that presents it above the tab bar. A short
//  message for a reversible success; about two seconds; announced to VoiceOver when it appears; a brief fade
//  instead of a slide under Reduce Motion. It is an overlay, so content never moves, and it never takes
//  touches. Errors never use a toast.
//

import SwiftUI

struct ToastView: View {
    let state: ToastState

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: ToastStyle.icon)
                .appText(.button)
            Text(state.message)
                .appText(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(ToastStyle.labelPair.color)
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, AppSpacing.md)
        .background(
            ToastStyle.fillPair.color,
            in: RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.message)
        .accessibilityIdentifier("toast")
    }
}

private struct ToastPresentingModifier: ViewModifier {
    let presenter: ToastPresenter

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        // An overlay, not a safe area inset: content and scroll position never move when a toast appears.
        content
            .overlay(alignment: .bottom) {
                ZStack {
                    if let toast = presenter.current {
                        ToastView(state: toast)
                            .padding(.horizontal, AppSpacing.lg)
                            .padding(.bottom, AppSpacing.sm)
                            .transition(transition)
                    }
                }
                .animation(animation, value: presenter.current)
                .allowsHitTesting(false)
            }
            .onChange(of: presenter.current) { _, toast in
                guard let toast else { return }
                AccessibilityNotification.Announcement(toast.announcement).post()
            }
    }

    private var animation: Animation {
        switch ToastMotion.animation(reduceMotion: reduceMotion) {
        case .briefFade: return .easeInOut(duration: ToastMotion.briefFadeDuration)
        case .standard: return .easeInOut
        }
    }

    private var transition: AnyTransition {
        switch ToastMotion.transition(reduceMotion: reduceMotion) {
        case .fade: return .opacity
        case .slideAndFade: return .move(edge: .bottom).combined(with: .opacity)
        }
    }
}

extension View {
    /// Presents the presenter's current toast above the bottom safe area (above the tab bar).
    func toast(_ presenter: ToastPresenter) -> some View {
        modifier(ToastPresentingModifier(presenter: presenter))
    }
}

#Preview("Toast") {
    ToastView(state: ToastState(id: 1, message: "Purchase recorded"))
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
}

#Preview("Toast, dark") {
    ToastView(state: ToastState(id: 1, message: "Purchase recorded"))
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
        .preferredColorScheme(.dark)
}

#Preview("Toast, largest text") {
    ToastView(state: ToastState(id: 1, message: "Purchase recorded"))
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
        .dynamicTypeSize(.accessibility5)
}

#Preview("Toast presented") {
    ToastPresentingPreview()
}

private struct ToastPresentingPreview: View {
    @State private var presenter = ToastPresenter()

    var body: some View {
        Color.backgroundPrimaryColor
            .toast(presenter)
            .task { presenter.show("Purchase recorded") }
    }
}
