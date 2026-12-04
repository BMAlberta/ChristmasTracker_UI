# LST1-8 Gate 1 addendum: Record purchase quick path and the "Purchase recorded" toast

Parent: `Docs/reports/LST1-gate1.md` (D7, D9; audit section 1.7 of `Docs/reports/LST1-0-data-feasibility.md`). Full pipeline (purchase and budget confirmation: money). Spec 02 section 8, design language (sheets; toast 5.13; "cranberry fill only inside the destructive sheet" versus spec 8's cranberry "Record anyway", see rulings). Contract: `POST /items/{id}/purchases`, 200 with `status: confirmation_required` (client-guide sections 2 to 6), money `Decimal` with at most two places, quantity not capped by the server (P24), the confirmation token never logged (already redacted).

## Rulings (Orchestrator, from the audit and decisions)

1. **New quick sheet, existing engine.** Build `RecordPurchaseQuickSheet` for the list screen. It reuses the existing `PurchaseService.recordPurchase`, `RecordPurchaseModel` / `RecordPurchaseFlow` (editing, submitting, awaitingConfirmation with the 270 s lifetime, expired, recorded, failed including the `.unconfirmed` lost-response path), `BudgetWarning`, and `PurchaseRefreshRunner`. The existing `RecordPurchaseView` stays untouched for Item detail and Add item (its restyle belongs to the Item spec). The quick sheet must produce the same purchase as the full form: same `PurchaseDraft`, same service call, same confirmation token handling.
2. **Step two is driven by the server.** The "Check your budget" step appears only after the first submit returns `.confirmationRequired(warnings:token:)`; nothing is recorded until "Record anyway". No client-side budget arithmetic decides whether to show it (spec 8's client prediction is wrong: the server also checks the total budget and binds the token to the amount and the buyer's spend). This corrects spec 8; record the correction in the repo spec copy.
3. **Over-purchase is an inline note, never a dialog** (D9). A quantity above what is still open shows "That's more than the k still open. You can still record it." and the record action proceeds. The quick sheet must not show the existing over-purchase confirmation dialog (the model's `isShowingOverPurchasePrompt` path is bypassed for this sheet only; Item detail keeps it).
4. **Budget step copy covers both levels.** The panel follows the warnings the server returned: a recipient-level warning reads "This puts you $X over budget for NAME", a total-level warning reads "This puts you $X over your total budget" (D7: the list header ignores the total budget, the purchase panel keeps both levels). Each warning has its detail line "The limit is $L. You've spent $S so far and this purchase is $C." (recipient order first, then total).
5. **Cranberry "Record anyway".** Spec 8 asks for a cranberry "Record anyway" and the design language reserves cranberry fill for the destructive sheet. The spec is the design chat's own and explicit, so the quick sheet's budget step may use the destructive fill style as a second, named exception: add the file to the exemption lists of `ButtonChromeScanTests` and `ListDetailSheetsScanTests/fillOnlyInTheDestructiveSheet` (exactly that file), and record it in the report for the design chat.
6. **Errors are shown in the sheet with the standard banner, never a toast.** The toast is for success only.
7. Item thumbnail is the gift icon placeholder (no product images yet).

## Pure interfaces (new, unit-tested first; `Features/Purchases/ViewState/RecordPurchaseQuickCopy.swift`)

```swift
nonisolated enum RecordPurchaseQuickCopy {
    static let title: String                        // "Record purchase"
    static let moreDisclosure: String               // "Store, order number and notes"
    static func primaryTitle(canRecord: Bool) -> String      // false: "Enter the total cost"; true: "Record purchase"
    static func itemSummary(item: ListItem, currencyCode: String, locale: Locale) -> String
        // expectedUnitPrice != nil: "Expected $P"; nil: "Wanted n · k still open" (n = quantityRequested, k = open count)
    static func openCount(item: ListItem) -> Int            // quantityRemaining, else quantityRequested - (quantityPurchased ?? 0), never below 0
    static func overPurchaseNote(quantity: Int, item: ListItem) -> String?
        // quantity > openCount: "That's more than the k still open. You can still record it."; else nil
    static let toastMessage: String                 // "Purchase recorded"
}

nonisolated struct QuickBudgetCheckCopy: Equatable, Sendable {
    init(warnings: [BudgetWarning], recipientName: String, currencyCode: String, locale: Locale)
    let title: String                  // "Check your budget"
    let blocks: [Block]                // one per warning, recipient level first, then total
    let confirmTitle: String           // "Record anyway"
    let changeTitle: String            // "Change the amount"
    struct Block: Equatable, Sendable { let headline: String; let detail: String }
}
```

Rules: money formatted with `MoneyText` (two decimals, currency code and locale injected), money pairs use non-breaking spaces in display strings only, plain strings for VoiceOver; the overage is `BudgetWarning.overage`, limit and spent from the warning; singular and plural handled ("1 still open"); never a negative or zero count in the note; no force unwraps; no token or email anywhere.

## Views and wiring (implementer, after the pure tests are green)

- `RecordPurchaseQuickSheet` (spec 8): header "Record purchase", item row (gift tile, name, item summary), a card with a quantity stepper (minimum 1, announced live to VoiceOver), a Total cost field (decimal keyboard, "$" prefix) and the disclosure "Store, order number and notes" revealing Store name, Confirmation number, Tracking number, Notes; primary button at the bottom disabled until a positive cost is entered and titled `primaryTitle(canRecord:)`; Cancel as a secondary text button; the inline over-purchase note; the in-sheet standard banner for errors; the budget step as a second state of the same sheet (title, alert panel blocks, "Record anyway" in the destructive fill, "Change the amount" returning to the form with every value kept); the existing unconfirmed lost-response path (Check item / Record again) and the expired-confirmation notice must survive (`UnconfirmedPurchaseViewScanTests` pin the wiring on the old view: carry the same wiring and pins to the new sheet). Identifiers: `buy.sheet`, `buy.quantity`, `buy.cost`, `buy.more`, `buy.submit`, `buy.cancel`, `buy.warn.confirm`, `buy.warn.change`, `buy.banner`. Sheet chrome per the design language (28pt top radius, grab bar, content on `bg`), tokens only.
- Wire the Buy button of `ListDetailView` to this sheet (replacing the old `RecordPurchaseView` presentation there). On `.recorded`: close the sheet, run the existing `PurchaseRefreshRunner` plan, reload the per-list budget (the 6c loader), keep the scroll position, and show the toast `Purchase recorded` through the screen's `ToastPresenter` (already attached, ready since LST1-6c; success only). `.itemGone` and `.checkItem` behave as today on the list screen. Item detail and Add item keep the old sheet.
- Mock lane: confirm that `MockPurchaseRecorder` updates the mock item status, purchased counts and quantityPurchasedByMe after a recorded purchase (the audit left this untraced) and that a budget-confirmation scenario exists; extend minimally if not and disclose any fixture-count pin changes.

## UI tests (mock lane, `--only`, in Full; spec LST-16, LST-17, LST-18)

Buy opens the sheet; the primary button is disabled with "Enter the total cost" until a cost is typed; recording closes the sheet, shows the toast "Purchase recorded", and updates the cells, the pill and the group (assert the state words in the row label and the BOUGHT and BY YOU cell labels); over budget: after submit the step "Check your budget" shows with "Record anyway" and "Change the amount", "Change the amount" returns to the form with the typed values kept, "Record anyway" records; partial: quantity 2 of 3 gives the pill words "2 of 3 bought", the Buy button remains and the item stays under STILL TO BUY; over-purchase note appears and recording is still allowed; Cancel changes nothing; an error shows the banner in the sheet and no toast. Run per class with `--only`, then Smoke; the Dashboard or Full plan at most once at hand-back; no Screenshots plan. Known red: `DashboardDensityUITests/testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity`, `DashboardStateUITests/testDSH11_loading_skeletonThenContent`; known intermittent (backlog B-5, B-7): the Save Password first-tap failure, `DashboardStateUITests/testDSH10_...`, `DashboardAccessibilityUITests/testDSH14_...`.

## Out of scope

The Item detail purchase form, Manage purchase, tracking updates, any visual screenshot (the Screenshots plan runs once when the list detail category is complete), LST1-9 fixtures and the full UI matrix.
