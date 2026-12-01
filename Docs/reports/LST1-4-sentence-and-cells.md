# LST1-4: header sentence, chip and stat cells

Branch `feat/lst1-list-detail`. Solo path: one implementer wrote the tests, implemented and looped build and test; convention-reviewer passed (no hard blocks) and its coverage gaps were closed with test additions. Interface: `Docs/reports/LST1-4-gate1.md`. Decisions D2, D3, D4, D5, D7 of `Docs/reports/LST1-gate1.md`. Contract CONFORMANT, revision 51. No API models or networking.

## What changed

- New `Features/Lists/ViewState/ListDetailSentence.swift`: `ListDetailTone` (none, calm, warn, alert, neutral), `ListDetailChip`, `ListDetailBudget` (with an `activeLimit` helper: nil when the limit is nil or 0 or less), `ListDetailSentence.make(...)`. Rules 1 to 10 plus the blind-contributor copy (rule 0, D3), first match wins. Every archived list carries the neutral "Archived" chip; rules 6, 8 and 9 never fire on an archived list (D2). Rules 6 and 9 use only the per-person limit and spend (D7). Plain strings use ordinary spaces; display strings use non-breaking spaces for money pairs.
- New `Features/Lists/ViewState/ListDetailStatCells.swift`: BOUGHT (surprises included, D4), BY YOU, SPENT with OVER BY and warn states; shown only for the sighted kind with items; nil budget shows "—" and speaks "not available".
- New tests: `ListDetailSentenceTests.swift` (with a shared `ListDetailHeaderFixtures`) and `ListDetailStatCellsTests.swift`.
- No icons or colours (LST1-5).

## Commands and raw output

Red (implementer): `scripts/test.sh` exit 65, `tests: 0 passed, 0 failed, 0 skipped`, "WARNING: no tests ran". First compile error from `xcrun xcresulttool get build-results` on `/tmp/ct-results-1796161511.xcresult`: "Cannot find type 'ListDetailStatCell' in scope" (`ListDetailSentenceTests.swift` line 45); the rest were missing-symbol errors for `ListDetailBudget`, `ListDetailSentence`, `ListDetailStatCells` and `ListDetailChip`.

Green after the added tests (implementer's `scripts/test.sh`):

```
--- xcodebuild exit status: 0 ---
--- tests: 6171 passed, 0 failed, 0 skipped ---
```

`scripts/verify.sh` (implementer's summary, run after the added tests): build 10s, unit tests 98s, ui smoke 25s, TrackerAPI package tests 5s, total 179s, `=== verify: OK ===`.

## Deviations and judgement calls

- Archived SPENT cell: a current-year archived list shows "on this list" and no limit (D2). The addendum's wording ("of $L" whenever the year is current) could be read the other way; D2 was followed.
- The "Archived" chip is added in `make` to any archived result that has no chip of its own, so rule 7 itself carries `chip == nil` internally.
- Rule 6's supporting line ("The limit is $L and you've spent $S.") has no non-breaking spaces; the headline and rules 9 do.
- `displayValue` equals `value` for every cell (no value has a money pair); only `displaySub` varies.
- Cell accessibility labels as built: "Bought, 3 of 4", "By you, 1 item", "Spent, $120.00 of $200.00", "Spent, $X on this list", "Spent, not available", "Over by, $30.00, limit $100.00".
- One compile error in a newly added test (ambiguous `==` on an untyped array) was fixed by typing the array; the failing run is not shown here.

## Not done or partial

- Open copy question for Brian: rule 8's supporting line reads "All 1 items on NAME's list are covered" when the list has one item. The spec gives no singular form; the spec wording was left as is.
- Rule 10's supporting line falls back to an empty string if `topOpen` is nil. This should be unreachable for a sighted list with open items; no test covers it.
- Reviewer items left unpinned: rule 8 with a surprise item, and the dead "item(s)" entry in the blind no-leak word list.
- Nothing is wired to a view yet (LST1-6 consumes these types). No simulator or screenshot check; no UI in this story. Acceptance-reviewer not run (solo path, per CLAUDE.md).
