# FRM1: Create list, Edit list, Add item, Edit item (spec 04)

Source of truth: `Docs/design/ios-spec-04-forms.md` (v1.1). The spec wins over the prototype
(artifact `acb88f87-3044-493b-98dd-368ca884eb09`). Design language 5.6 and 3.2 apply.
Branch: `feat/frm1-forms`, one commit per story.

## Gate 1

Contract slice: no contract change. `contract/STATUS.md` is CONFORMANT. The only API-adjacent
change is reading `error.details.existingListId` (optional string, already in the generated
409 type) in `GeneratedClientListRepository.createList`.

Not changing: the API, the contract, tab structure, colour rules (cranberry only for error,
over budget, delete and "Record anyway").

### Stories (in order)

| Story | Scope | Path | New interface |
|---|---|---|---|
| FRM1-1 Shared form anatomy | Spec 7: action bar, close circle, discard prompt (all dirty forms incl. Manage purchase), image row states, banner Retry/Dismiss on `BannerButtonStyle`, `buy.keyboardDone` | Solo (chrome only, no flag logic, no repository) | yes: form chrome components, `FormActionBarState`, discard rule |
| FRM1-2 existingListId plumbing | Spec 12 item 10, FRM-3 | Full (repository layer) | yes: `ListError.duplicateRecipientYear(existingListId: String?)` |
| FRM1-3 Create list | Spec 3, FRM-1..5 | Full | yes: name prefill, recipient radio, year buttons |
| FRM1-4 Edit list | Spec 4, FRM-6..11, FRM-25 | Full (capability flags) | yes: co-owner card state |
| FRM1-5 Add and Edit item | Spec 5 and 6, FRM-12..22, FRM-26 | Full (purchase flow) | yes: `PriorityBand`, `makeUpdateInput` rules |
| FRM1-6 Copy audit, screenshots, handoff | Spec 12 item 13; scenarios ln1-4, le1-3, in1-6, ie1-2; full matrix with `UITestPersonHueSeed` | Solo | no |

### Scoped files

`Features/Lists/Views/{CreateListView,EditListView}.swift`, `Features/Lists/ViewState/*`,
`Features/Lists/Repositories/{GeneratedClientListRepository,ListRespository}.swift`,
`Features/Items/Views/{AddItemView,EditItemView}.swift`, `Features/Items/Components/*`,
`Features/Items/ViewState/*`, `Features/Purchases/Views/` (Manage purchase discard only),
`DesignSystem/` (new tokens, if any), the matching tests, and UI test scenarios and
`ListWireSupport.swift`.

### Acceptance

FRM-1 to FRM-26 as in spec section 9, identifiers per section 10. Unit tests for the priority
band mapping (1-3 High, 4-6 Medium, 7-10 Low; High 2, Medium 5, Low 8) and `makeUpdateInput`
(only changed fields; priority only when the band changes). Contrast tests for any new token.
Spec item 13: every Add item error string and every `ListError` co-owner or recipient message
is compared with the spec text; shipped strings are reused; every difference is listed in the
handoff and not decided by the agents.

### Halt conditions

A server or contract disagreement goes to `Docs/contract-issues.md` and stops that item.
No spec ambiguity is resolved silently; it goes in the report under "Not done or partial".
