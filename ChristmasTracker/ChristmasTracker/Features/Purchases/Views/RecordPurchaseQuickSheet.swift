//
//  RecordPurchaseQuickSheet.swift
//  ChristmasTracker
//
//  LST1-8 / spec 02 section 8: the quick record-purchase sheet of the list screen. It drives the existing
//  RecordPurchaseModel (same PurchaseDraft, same service call, same confirmation handling) in the mode that
//  never asks the over-purchase dialog: an inline note says so and Record goes straight ahead. The budget
//  check is the SAME sheet's second state, shown only when the server answered confirmation_required;
//  "Record anyway" is a plain Button in the named CranberryConfirmStyle (design language 5.6), and
//  "Change the amount" returns to the form with every value kept. Errors are the in-sheet banner. The
//  expired confirmation and the lost-response path (Check Item, Record Again) are the old form's, same wiring.
//  The view reports the end of the flow once through `onFinish`; the list screen runs the refreshes.
//

import SwiftUI

struct RecordPurchaseQuickSheet: View {
    let item: ListItem
    let context: ItemListContext
    let recipientName: String
    let onFinish: (RecordPurchaseFinish) -> Void

    @Environment(\.purchaseService) private var purchaseService

    var body: some View {
        RecordPurchaseQuickContent(
            model: RecordPurchaseModel(
                item: item,
                context: context,
                service: purchaseService,
                currencyCode: DashboardDefaults.currencyCode,
                asksBeforeOverPurchase: false
            ),
            item: item,
            context: context,
            recipientName: recipientName,
            onFinish: onFinish
        )
    }
}

struct RecordPurchaseQuickContent: View {
    let item: ListItem
    let context: ItemListContext
    let recipientName: String
    let onFinish: (RecordPurchaseFinish) -> Void

    @State private var model: RecordPurchaseModel
    @State private var costIsFocused = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(
        model: RecordPurchaseModel,
        item: ListItem,
        context: ItemListContext,
        recipientName: String,
        onFinish: @escaping (RecordPurchaseFinish) -> Void
    ) {
        self.item = item
        self.context = context
        self.recipientName = recipientName
        self.onFinish = onFinish
        _model = State(initialValue: model)
    }

    /// POLISH2-1: pinned at normal sizes, last in the scroll content at accessibility sizes (form step only).
    private var placement: RecordSheetButtonPlacement {
        RecordSheetButtonPlacement(isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)
    }

    private var buttonsAreInScroll: Bool {
        placement == .inScroll && model.isAllowed && !model.showsBudgetStep && !model.showsExpired
    }

    var body: some View {
        // POLISH4-1: a hidden-bar NavigationStack is the container that hosts the keyboard toolbar (Done).
        NavigationStack { sheetContent }
            .appSheetChrome(detents: [.large])
            .interactiveDismissDisabled(model.isSubmitting)
            .onChange(of: model.finish) { _, finish in
                if let finish { onFinish(finish) }
            }
            .onDisappear {
                // A swipe-away after a lost response must still check the item (the purchase may exist).
                if let finish = model.finishOnDismiss { onFinish(finish) }
            }
            .task(id: model.expiryDelay == nil ? -1 : model.awaitingEpoch) {
                await waitForExpiry()
            }
    }

    private var sheetContent: some View {
        ScrollViewReader { proxy in
            scrollContent
                .onChange(of: costIsFocused) { _, focused in
                    if focused { revealCost(proxy) }
                }
                .onChange(of: model.revealedCostIssue != nil) { _, shown in
                    if shown { revealCost(proxy) }
                }
                .task {
                    // The keyboard's inset arrives after the focus change: scroll again once it is up.
                    let shown = NotificationCenter.default.notifications(named: UIResponder.keyboardDidShowNotification)
                    for await _ in shown where costIsFocused { revealCost(proxy) }
                }
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: .zero) { bottomBar }
        .toolbarVisibility(.hidden, for: .navigationBar)
    }

    private var scrollContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                if !model.isAllowed {
                    notAllowed
                } else if model.showsBudgetStep {
                    budgetStep(model.panel)
                } else if model.showsExpired {
                    expired
                } else {
                    formStep
                }
                if buttonsAreInScroll { formButtons }
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.top, AppSpacing.xl)
            .padding(.bottom, AppSpacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("buy.sheet")
        }
    }

    /// Scrolls the cost row and its error to the bottom of the visible area (above the keyboard); no offsets.
    private func revealCost(_ proxy: ScrollViewProxy) {
        withAnimation { proxy.scrollTo(RecordSheetScrollAnchor.cost, anchor: .bottom) }
    }

    // MARK: - Form step

    private var formStep: some View {
        VStack(alignment: .leading, spacing: AppSpacing.lg) {
            title(RecordPurchaseQuickCopy.title)
            if let banner = model.errorBanner {
                InlineErrorBanner(
                    state: banner,
                    onTryAgain: { Task { await model.retry() } },
                    onCheckItem: { model.checkItem() },
                    onRecordAgain: { Task { await model.recordAgain() } },
                    onDismiss: { model.dismissError() }
                )
                .accessibilityIdentifier("buy.banner")
            }
            RecordPurchaseQuickForm(
                item: item,
                summaryText: summaryText,
                currencySymbol: RecordPurchaseQuickCopy.currencyPrefix(
                    currencyCode: DashboardDefaults.currencyCode, locale: .current
                ),
                note: overPurchaseNote,
                isReadOnly: model.fieldsAreReadOnly,
                costIssue: model.revealedCostIssue,
                onCostFocusLost: { model.costFieldDidLoseFocus() },
                onCostFocusChange: { costIsFocused = $0 },
                input: $model.input
            )
        }
    }

    private var summaryText: String? {
        guard item.expectedUnitPrice != nil || context.capabilities.canSeeGiftActivity else { return nil }
        return RecordPurchaseQuickCopy.itemSummary(
            item: item, currencyCode: DashboardDefaults.currencyCode, locale: .current
        )
    }

    /// The open count is gift activity: only a viewer who may see it gets the note.
    private var overPurchaseNote: String? {
        guard context.capabilities.canSeeGiftActivity else { return nil }
        return RecordPurchaseQuickCopy.overPurchaseNote(quantity: model.input.quantity, item: item)
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .appText(.headline)
            .foregroundStyle(Color.textPrimaryColor)
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: - Other states

    private var notAllowed: some View {
        Text("You can't record purchases on this list.")
            .appText(.body)
            .foregroundStyle(Color.textMutedColor)
    }

    private var expired: some View {
        RecordPurchaseExpiredNotice(onEdit: { model.editDetails() })
            .accessibilityIdentifier("buy.expired")
    }

    /// Step two: driven only by the server's confirmation_required answer.
    private func budgetStep(_ panel: BudgetWarningPanelState?) -> some View {
        let copy = budgetCopy
        return VStack(alignment: .leading, spacing: AppSpacing.lg) {
            title(copy.title)
                .accessibilityIdentifier("buy.warn.title")
            if let notice = panel?.noticeText {
                Text(notice)
                    .appText(.body)
                    .foregroundStyle(Color.textPrimaryColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(Array(copy.blocks.enumerated()), id: \.offset) { _, block in
                RecordPurchaseQuickBudgetBlock(block: block)
            }
        }
        .onAppear {
            AccessibilityNotification.Announcement(copy.title).post()
        }
    }

    // MARK: - Buttons

    private var budgetCopy: QuickBudgetCheckCopy {
        QuickBudgetCheckCopy(
            warnings: model.pendingWarnings, recipientName: recipientName,
            currencyCode: DashboardDefaults.currencyCode, locale: .current
        )
    }

    /// The VoiceOver hint of "Record anyway": one sentence per warning (the warning's own recipient name, else the
    /// list's recipient; a total-level warning has no name).
    private var confirmHint: String {
        model.pendingWarnings.map { warning in
            switch warning.level {
            case .recipient:
                let ownName = warning.recipientName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let name = ownName.isEmpty ? recipientName : ownName
                return QuickBudgetCheckCopy.confirmHint(overBy: warning.overage, recipientName: name,
                                                        currencyCode: DashboardDefaults.currencyCode, locale: .current)
            case .total:
                return QuickBudgetCheckCopy.confirmHint(overTotalBy: warning.overage,
                                                        currencyCode: DashboardDefaults.currencyCode, locale: .current)
            }
        }
        .map(NonBreakingText.spoken)
        .joined(separator: " ")
    }

    @ViewBuilder
    private var bottomBar: some View {
        if model.showsBudgetStep {
            budgetButtons
        } else if !buttonsAreInScroll {
            formButtons.barBackground()
        }
    }

    private var formButtons: some View {
        VStack(spacing: AppSpacing.sm) {
            if model.isAllowed, !model.showsExpired {
                // Looks disabled while the form is invalid but stays tappable: the tap explains the problem.
                Button {
                    if model.canTapRecord {
                        Task { await model.recordTapped() }
                    } else {
                        model.recordTappedWhileDisabled()
                    }
                } label: {
                    HStack(spacing: AppSpacing.sm) {
                        if model.isSubmitting { ProgressView() }
                        Text(RecordPurchaseQuickCopy.primaryTitle(canRecord: model.formState.costAndQuantityAreValid))
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle(dimmed: !model.canTapRecord))
                .disabled(model.isSubmitting)
                .accessibilityIdentifier("buy.submit")
            }
            cancelButton
        }
    }

    private var budgetButtons: some View {
        let copy = budgetCopy
        return VStack(spacing: AppSpacing.sm) {
            // Nothing is deleted, so a plain Button (no destructive role) in the named cranberry confirm style.
            Button {
                Task { await model.confirmBudget() }
            } label: {
                HStack(spacing: AppSpacing.sm) {
                    if model.isConfirming { ProgressView() }
                    Text(copy.confirmTitle)
                }
            }
            .buttonStyle(CranberryConfirmStyle())
            .disabled(model.isConfirming)
            .accessibilityHint(confirmHint)
            .accessibilityIdentifier("buy.warn.confirm")
            Button {
                model.editDetails()
            } label: {
                Text(copy.changeTitle)
                    .appText(.button)
                    .frame(maxWidth: .infinity, minHeight: AppSize.minTarget)
            }
            .buttonStyle(.bordered)
            .disabled(model.isConfirming)
            .accessibilityIdentifier("buy.warn.change")
        }
        .barBackground()
    }

    private var cancelButton: some View {
        Button {
            model.cancel()
        } label: {
            Text("Cancel")
                .appText(.button)
                .foregroundStyle(Color.textPrimaryColor)
                .frame(maxWidth: .infinity, minHeight: AppSize.minTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(model.isSubmitting)
        .accessibilityIdentifier("buy.cancel")
    }

    // MARK: - Expiry

    /// Sleeps until the pending confirmation expires, then tells the model. Ends quietly when cancelled.
    private func waitForExpiry() async {
        guard let delay = model.expiryDelay else { return }
        do {
            try await Task.sleep(for: delay)
        } catch {
            return
        }
        model.expiryReached()
    }
}

private extension View {
    /// The bottom bar of the sheet: on the page background, so the content scrolls under it cleanly.
    func barBackground() -> some View {
        self
            .padding(.horizontal, AppSpacing.lg)
            .padding(.top, AppSpacing.sm)
            .padding(.bottom, AppSpacing.md)
            .frame(maxWidth: .infinity)
            .background(Color.backgroundPrimaryColor)
    }
}
