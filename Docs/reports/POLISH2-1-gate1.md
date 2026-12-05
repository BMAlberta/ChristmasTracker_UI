# POLISH2-1 Gate 1: Record purchase sheet at accessibility Dynamic Type sizes (R2)

Branch `feat/polish2-record-sheet-a11y`, base `main` (POLISH1 merged, PR 60). Path: full pipeline (sheet and keyboard behaviour).

## Contract slice

None. No API, capability or contract change. Nothing under `contract/` or `LocalPackages/`.

## Source note

The prompt and `Docs/design/review-polish1-2026-12-05.md` (R2) both cite `Docs/design/ios-spec-02-list-detail.md` section 17. That file ends at section 15; section 17 does not exist on disk. The R2 decision text in the review and the prompt agree, so this spec follows them. Reported as a deviation.

## Acceptance criteria

1. At accessibility sizes (`DynamicTypeSize.isAccessibilitySize`) the form step's "Record purchase" (`buy.submit`) and "Cancel" (`buy.cancel`) are not pinned: they are the last items inside the sheet's scroll content, after the form.
2. At those sizes the focused Total cost field and its inline error (`buy.cost.error`) scroll fully into view above the keyboard when the field takes focus and when an error appears. Mechanism: `ScrollViewReader` proxy plus one stable anchor id around the cost row and its error. No fixed offsets, no magic numbers.
3. Interactive dismissal stays enabled (swipe down still cancels). `interactiveDismissDisabled(model.isSubmitting)` is unchanged.
4. At normal sizes nothing changes: pinned bar, same layout, same identifiers. All existing tests pass without edits.
5. The placement decision is a pure type: input whether the size is an accessibility size, output pinned or in-scroll. The view only reads it.
6. Every existing identifier stays. No new accessibility identifier is needed (the scroll anchor is a proxy id, not an accessibility identifier). If one is added anyway it follows the `buy.*` convention and is added to `UITestIdentifiers.swift`.
7. The budget step (`buy.warn.confirm`, `buy.warn.change`) and the expired and not-allowed states keep their current pinned or absent bar. The prompt names only Record purchase and Cancel.

## New interface

One new pure type, in `ChristmasTracker/ChristmasTracker/Features/Purchases/ViewState/RecordSheetButtonPlacement.swift`:

```swift
enum RecordSheetButtonPlacement: Equatable, Sendable {
    case pinned
    case inScroll
    init(isAccessibilitySize: Bool)   // false -> .pinned, true -> .inScroll
}
```

Anchor id: a private constant in the form view (for example an `enum RecordSheetScrollAnchor { static let cost = "buy.cost.anchor" }` or a `private static let`); not tested directly.

## Scoped files

Production: `Features/Purchases/Views/RecordPurchaseQuickSheet.swift`, `Features/Purchases/Views/RecordPurchaseQuickForm.swift`, new `Features/Purchases/ViewState/RecordSheetButtonPlacement.swift`. Constraint from the existing scan tests: each file under 400 lines, each function or body under 40 lines, tokens only (AppSpacing, AppSize, no raw numbers), no Combine, no GCD, no force unwrap, no `toast` word in the sheet files.

Tests: new `ChristmasTrackerTests/Features/Purchases/RecordSheetButtonPlacementTests.swift` (unit, both branches); new scan file for the wiring if useful; UI: new class `ListDetailPurchaseLargeTextUITests` in the List detail purchase family (mock lane, base class `ListDetailUITestCase`), plus a normal-size "still pinned" test. Page object additions in `Pages/BuySheetScreen.swift` only if needed.

## UI test plan

- Accessibility 5 (`dynamicType: "accessibility5"` through `ListDetailUITestCase.openList`, which uses the system content size so the sheet scales): open Buy on `mock-item-child-3`, focus Total cost, type "abc", reveal the error (tap the submit button, as LST-25 does). Assert with the keyboard up: `buy.cost` and `buy.cost.error` are hittable and neither frame intersects the union of the `buy.submit` and `buy.cancel` frames. If the simulator shows no software keyboard (hardware keyboard attached), say so in the report and use the closest assertion.
- Normal size: with the same steps, `buy.submit` and `buy.cancel` stay at the same frame after swiping the sheet content (pinned), and sit below the cost field.
- Existing normal-size tests untouched.

## Out of scope

Budget-step buttons, Item detail and Add item (they present the old `RecordPurchaseView`), detents, copy.
