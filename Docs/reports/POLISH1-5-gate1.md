# POLISH1-5 Gate 1 interface spec (B2 Record anyway, B3 cost entry)

Parent: `Docs/reports/POLISH1-gate1.md`. Sources: `Docs/design/polish-list-2026-12-04.md` B2, B3; `Docs/design/ios-spec-02-list-detail.md` sections 8, 11 (LST-25), 15 items 2 and 3. Full pipeline: test-writer sees this file, the spec sections above and existing signatures only; the implementer does not see the test-writer's reasoning.

## B3 cost entry

New pure view-state type, `Features/Purchases/ViewState/`:

```swift
enum TotalCostIssue: Equatable, Sendable {
    case unreadable   // empty, letters, more than two decimals, zero or negative
    case tooLarge     // above 999,999.99
}
```

Changes to existing types (names of existing members are in `RecordPurchaseFormState.swift`, `RecordPurchaseQuickCopy.swift`, the quick sheet's model):

- `RecordPurchaseFormState.parseTotalCost(_:locale:) -> Decimal?` now accepts the locale's grouping separator: "1,234.50" in en_US parses to 1234.50; "1.234,50" in de_DE parses to 1234.50. Maximum stays 999,999.99 (999999.99 valid, 1000000 not). At most two decimal places, positive, `Decimal` only. A grouping separator in a wrong place is still accepted only if the locale allows it (lenient grouping is fine; letters and a second decimal separator are not).
- New pure function `RecordPurchaseFormState.totalCostIssue(for text: String, locale: Locale) -> TotalCostIssue?`: nil when `parseTotalCost` succeeds; `.tooLarge` when the text is a readable positive number above the maximum; `.unreadable` for everything else, including empty text.
- `RecordPurchaseQuickCopy.costErrorText(for: TotalCostIssue) -> String`: `.unreadable` is "Enter an amount like 24.99"; `.tooLarge` is "Enter an amount under $1,000,000".
- Quick sheet model (the type behind `RecordPurchaseQuickSheet`; use its existing name) gains:
  - `revealedCostIssue: TotalCostIssue?`, nil until revealed, and nil whenever the current text is valid.
  - `costFieldDidLoseFocus()`: reveals the issue for the current text (nothing when empty and untouched is NOT special: an empty field that lost focus after being focused reveals `.unreadable`; the view only calls this after the field was focused).
  - `recordTappedWhileDisabled()`: reveals the issue for the current text (empty text reveals `.unreadable`).
  - Editing the text to a valid value clears `revealedCostIssue`; editing to another invalid value while an issue is revealed updates it live.
- Button label: `RecordPurchaseQuickCopy.primaryTitle` stays "Enter the total cost" until the amount is valid, then "Record purchase". No change in that rule; a test pins it, including that an error being revealed does not change the label.
- View: an inline error under the cost field with an icon plus the error text in the `text` colour (tokens only), identifier `buy.cost.error`; it exists only while `revealedCostIssue != nil`. The disabled submit button stays tappable for the reveal (do not remove `buy.submit`; a tap while the amount is invalid calls `recordTappedWhileDisabled()` and sends nothing).
- UI scenario LST-25 (mock lane): open the Record purchase sheet; type "1,234.50" and the button reads "Record purchase"; replace with "abc" and tap submit, `buy.cost.error` reads "Enter an amount like 24.99" and the label is still "Enter the total cost"; replace with "1000000", `buy.cost.error` reads "Enter an amount under $1,000,000".

## B2 Record anyway

- A named variant of the shared button style (the design language 5.6 non-destructive cranberry confirm), not a one-file exemption. Name it `ButtonVariant`-style or a sibling style, implementer's choice, but it lives in `DesignSystem/Components/AppButtonStyles.swift` (or beside it) and the quick sheet uses it by name.
- `RecordPurchaseQuickSheet`'s `buy.warn.confirm` is a plain `Button` with no `role: .destructive` (nothing is deleted).
- New pure copy function `QuickBudgetCheckCopy.confirmHint(overBy: Decimal, recipientName: String) -> String` returns "This puts you $X over budget for NAME." where $X is the money text for the overage (same money formatter as the rest of the sheet, two decimals, `Decimal`). `buy.warn.confirm` carries it as its accessibility hint (recipient-level warning: the warning's own recipient name else the list's recipient; total-level warning: "This puts you $X over your total budget." via the same function family, `confirmHint(overTotalBy:)`).
- Existing scan tests that pin the cranberry fill as a "second named exception" in one file (`ButtonChromeScanTests`, `RecordPurchaseQuickSheetScanTests`, `ListDetailSheetsScanTests`, `DestructiveColorTests`) are updated to pin the named variant instead; the destructive confirmation sheet keeps its own destructive style unchanged.
- Label "Record anyway" unchanged; UI ids `buy.warn.confirm`, `buy.warn.change` unchanged.

## Acceptance criteria (verifiable)

1. `parseTotalCost` accepts "1,234.50" (en_US) and "1.234,50" (de_DE) as 1234.50; rejects "abc", "12.345", "0", "-5", "", and 1000000; accepts 999999.99.
2. `totalCostIssue(for:locale:)` returns nil, `.unreadable`, `.tooLarge` as above.
3. Error copy exact strings above.
4. Model reveal rules: blur and disabled tap reveal; valid edit clears; label unchanged by reveal.
5. `buy.warn.confirm` has no destructive role, uses the named variant, carries `confirmHint`; the hint strings are exact.
6. LST-25 UI scenario passes in the mock lane.
7. No other behaviour changes; money stays `Decimal`.

## Not in scope

The full Record purchase form on Item detail (`RecordPurchaseFormFields.swift` keeps its own hint), the server confirmation flow, any networking.
