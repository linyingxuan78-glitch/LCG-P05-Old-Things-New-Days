# TR-15 — Advanced Backroom Management: implementation design gate

Status: PLANNED, not implemented. Baseline gameplay commit 22b590b; CI environment repair d97088f. No public release, version increment, or stable package replacement.

## Existing source audit

In scripts/shop.gd, BACKROOM_CAPACITY is 24. _create_backroom_room constructs two physical racks with four shelves and three cells per shelf. The room is 6 × 6 world units, with a separate bulky-storage annex. The reserve desk, cabinet, dispatch and receiving/care fixtures already exist. _refresh_backroom_room expects exactly 24 slots and allocates visible units in category/SKU order. Bulk displays are samples of the same reserve inventory, not extra capacity.

_backroom_buy_block and _store_carried_backroom enforce capacity; _buy_to_backroom, _take_reserve_item and _refill_from_backroom transfer real paid stock. Textile appearance and condition ledgers must remain aligned by unit ordinal. Save validation rejects malformed reserve quantities and totals over the current cap. The catalogue, world hints, receiving sign, count sign and packing instructions also depend on the cap.

## Proposed stages (provisional, subject to QA and balance)

| Stage | Active cells | New physical provision |
|---|---:|---|
| Base | 24 | Existing two racks |
| Expansion A | 36 | One additional 12-cell rack |
| Expansion B | 48 | One additional 12-cell rack |

Do not fit additional racks into the existing aisle by assumption. First establish a collision-safe expansion footprint, doorway, lighting and player path. If a room extension is necessary, stage it with the extra fixtures. Unlock price and progression thresholds remain undecided until an economy/playability review. No real-money payment.

## Implementation order

1. Separate base capacity, maximum supported capacity and active capacity; replace every live capacity dependency, including reserve appearance ledger limits. Keep the old 24-cell behavior unchanged for legacy saves.
2. Factor physical rack generation into a reusable 12-cell module. Instantiate only accessible modules; preserve existing room, bulk annex and interaction colliders. Confirm visible occupied cells equal actual reserve total.
3. Add a validated persisted upgrade level (missing field means base). Validate reserve totals against the capacity derived from the incoming save level before mutating live state. Do not silently discard overflow. Never allow imported saves to grant extra capacity through malformed values.
4. Add an explicit upgrade action in reserve management, with preview, affordability checks, one-time purchase and atomic rollback on save failure. No upgrade side effects on product price, grade, appearance or stock.
5. Connect counts, purchase guards, transfer actions, packing sign, stockroom UI and spoken accessibility prompts. Keep SKU/category order and existing consignment rules.
6. Validate scene geometry, camera reach, gamepad and keyboard navigation and comfort settings. Add only clearly licensed or original materials; prefer existing resources.

## Acceptance gate

- Latest restoration integration must pass strict native and Windows QA first; CI setup failure is not gameplay success.
- Old save loads at 24; malformed level and overflow payloads rejected before mutation.
- 24th/36th/48th slot accepted at corresponding tier, next purchase rejected. Insufficient funds and repeated upgrade rejected; failed save restores cash and tier.
- All stock, condition and appearance ledgers survive upgrade, transfer, save/reload and sale. No duplicate or hidden stock.
- Physical cells and displayed capacity match; no obstructed walkways, interaction hitboxes, or unreachable stockroom stations.
- Existing full acceptance suites remain mandatory. Internal test build only after successful gates; no main merge or stable package overwrite.
