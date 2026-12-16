# LCG-P05 integrated development roadmap

> **2026-12-16 continuity rule:** Read [TR & MAT master plan and acceptance](TR_MAT_MASTER_PLAN_AND_ACCEPTANCE.md) before choosing the next DEV task. The four original commitments below remain active; also retain [TR-20/MAT](../docs/tr20_merchandise_diversity_roadmap.md) and [TR-21](../docs/tr21_asset_library_roadmap.md) as cross-cutting workstreams. DEV149 is a bounded TR-18 step, not completion of the game or MAT. The new master index records the live checkpoint, proposed acceptance gates, pending evidence and priorities without replacing original requirements. Historical statuses below remain historical.

User-confirmed scope: Development 52 onward. The four original commitments remain active; assortment coverage is not project completion.

| Original commitment | Work packages | Acceptance scope |
|---|---|---|
| Customer Behaviour | TR-17, TR-16 | Customer browsing, routes, visible product interaction, coherent selection and checkout; no regressions in existing customer flow. |
| Shop Decoration | TR-18 | Wall/floor/fixture customization, preview, apply/undo, persistence, visual comfort and valid collision/navigation. |
| Business Expansion | TR-15, TR-16, Product Inspection & Restoration | Inventory capacity and transfers, merchandise display, inspection, cleaning, repair/refurbishment, condition/value and balanced economy. |
| Integrated Playtesting | Cross-cutting QA, final independent acceptance | Full gameplay loop, save migration/recovery, economy, navigation, accessibility, performance, actual visual checks and human playtest; separate from feature implementation. |

## Implementation sequence

1. Development 52: fix Development 51 regressions and audit all 182 configured appearances (27 SKUs) for actual mesh bounds, support and clearance. Existing fixture tests cover 162 placements; new direct audit covers six cells in both ordinary and raised settings (2184 checks, non-open profiles repeat the ordinary configuration). This is a test implementation, not a passed result or visual audit.
2. TR-16: mixed-SKU display, grouping, placement quality, coherent price labels and stock identity. Keep capacity, price, sale rules and save identity separate from presentation. Verify both fixture layouts and no unreachable interaction.
3. TR-18: customization of walls, floors and furniture, non-destructive preview, durable settings, compatibility and safe paths. Existing retail finish board is a starting point, not completion.
4. Product Inspection & Restoration: assess condition and implement cleaning, repair and refurbishment as staged gameplay, with cost/time/value tradeoffs. Avoid inventing exact costs or changing the economy without balancing and approval.
5. TR-15: stockroom expansion and inventory/business progression, capacity and FIFO transfers, reserve-to-shelf and receiving/dispatch. Preserve migration and prevent duplication or loss.
6. TR-17: richer browsing and customer behaviour, route/selection logic, product interactions, customer preferences and purchase/decline/checkout coherence. Preserve quiet pacing and comfort.
7. Integrated Playtesting: regression checks throughout; final end-to-end test, actual screenshots, performance and human gameplay acceptance. Record failed cases and reopen them, not merely count commits.

## Gates and constraints

- Development branch ui-vfx/stock-dust; no main merge, version bump, stable package overwrite or release without explicit acceptance.
- No paid asset purchases or additional fees without authorization.
- Keep legacy save compatibility, accessibility, healthy play, privacy and asset provenance.
- Report implementation, automated pass, rendered visual check and human playtest separately.
- Development 51 at 05b9f82 failed both platform workflows. Native diagnostic isolated an untyped Array assignment into Array[Color] in _apply_tech_variant; fix c81048e replaces conditional array assignment with explicit typed arrays. Retest pending when this document was written.
- TR-16 audit implementation 0f04b16; runtime result pending. Do not claim final merchandising or integrated acceptance yet.
