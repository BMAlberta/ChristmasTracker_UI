//
//  FormScreen.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.2): the scrolling body of a form with its action bar. At normal sizes the bar is
//  pinned above the keyboard or the home indicator with a fade, so it never hides content. At accessibility sizes
//  it is not pinned: it is the last thing in the scroll content (spec 02 section 17 item 1) and grows with its
//  label. A drag on the content dismisses the keyboard.
//

import SwiftUI

struct FormScreen<Header: View, Content: View>: View {
    let actionBar: FormActionBar
    /// FRM1-3: the green header scrolls with the content, edge to edge above the padded cards.
    let header: Header
    @ViewBuilder var content: () -> Content

    init(actionBar: FormActionBar, header: Header, @ViewBuilder content: @escaping () -> Content) {
        self.actionBar = actionBar
        self.header = header
        self.content = content
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let placement = FormActionBarPlacement.rule(
            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize, isCompact: actionBar.isCompact)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                VStack(alignment: .leading, spacing: AppSpacing.lg) {
                    content()
                    if placement.mode == .endOfContent {
                        actionBar
                            .padding(.top, AppSpacing.sm)
                    }
                }
                .padding(.horizontal, AppSpacing.lg)
                .padding(.bottom, AppSpacing.xl)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.backgroundPrimaryColor)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if placement.mode == .pinned {
                dock
            }
        }
    }

    private var dock: some View {
        VStack(spacing: 0) {
            LinearGradient(
                colors: [Color.clear, Color.backgroundPrimaryColor], startPoint: .top, endPoint: .bottom
            )
            .frame(height: FormMetrics.actionBarFadeHeight)
            .allowsHitTesting(false)
            actionBar
                .padding(.horizontal, AppSpacing.lg)
                .padding(.bottom, AppSpacing.sm)
                .background(Color.backgroundPrimaryColor)
        }
    }
}

extension FormScreen where Header == EmptyView {
    init(actionBar: FormActionBar, @ViewBuilder content: @escaping () -> Content) {
        self.init(actionBar: actionBar, header: EmptyView(), content: content)
    }
}

#Preview("Form screen - pinned") {
    FormScreen(
        actionBar: FormActionBar(
            state: FormActionBarState(
                checks: [.init("Add a name", applies: true)], readyLabel: "Create list", busyLabel: "Creating list…"),
            isBusy: false, identifier: "preview.bar", onSubmit: {}, onRevealErrors: {})
    ) {
        ForEach(0..<12, id: \.self) { index in
            Text("Row \(index)")
                .appText(.body)
                .foregroundStyle(Color.textPrimaryColor)
                .frame(maxWidth: .infinity, minHeight: FormMetrics.fieldRowMinHeight, alignment: .leading)
                .appCard()
        }
    }
}

#Preview("Form screen - accessibility size") {
    FormScreen(
        actionBar: FormActionBar(
            state: FormActionBarState(
                checks: [], readyLabel: "Add and record purchase", busyLabel: "Adding item…"),
            isBusy: false, identifier: "preview.bar", onSubmit: {}, onRevealErrors: {})
    ) {
        ForEach(0..<4, id: \.self) { index in
            Text("Row \(index)")
                .appText(.body)
                .foregroundStyle(Color.textPrimaryColor)
                .frame(maxWidth: .infinity, minHeight: FormMetrics.fieldRowMinHeight, alignment: .leading)
                .appCard()
        }
    }
    .dynamicTypeSize(.accessibility3)
}
