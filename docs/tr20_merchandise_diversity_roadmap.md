# TR-20 / MAT — Secondhand merchandise diversity acceptance roadmap

> **2026-12-16 continuity update:** This original TR-20/MAT roadmap remains active. See [current TR & MAT master plan, evidence index and MAT-01..10 acceptance gates](../documentation/TR_MAT_MASTER_PLAN_AND_ACCEPTANCE.md). The table and DEV37 checkpoint below are preserved historical scope/source records, not current completion claims. Current source contains category-specific shaders and variant paths, but all 27 merchandise SKUs and 8 decoration assets still require a systematic material/visual audit. Do not treat DEV149 layout physics or automatic QA as final material sign-off. No speculative asset replacement, new economic SKU or approved prices.

Owner requirements retained from development handoff. Preserve the existing 27 economic SKUs, inventory, prices and save compatibility until separately approved. Geometry and material variants are cosmetic, not new economic SKUs. No paid assets, main merge, stable package replacement or release without approval.

| Category | Required differences | Current source implementation / remaining work |
| --- | --- | --- |
| Radios | Housing colors and retro styles | Six profiles (original plus five), cabinet FIFO sample and appearance ledger; refine wood grain, plastic/metal finishes, wear and actual visual QA. |
| Lamps | Lampshades, bases and surface materials | Round and square table lamps each have six profiles; refine woven shade, wood, metal and ceramic surfaces; floor lamp still pending. |
| Luggage | Colorways, leather and signs of use; size, shape, closure, wheel and handle variants | Six profiles (original plus five) with leather-style, fabric, hard-shell, aluminium and deep trunk geometry; static wear accents; refine material textures, real stitching and scuffs; additional mini/business/children/duffel and opening/closure variants remain candidates. No operational opening or wheel motion yet. |
| Furniture | Different woods and painted finishes | Pending: distinguish material profiles and wood grain, painted surfaces and wear; preserve existing showroom and collision. |
| Books | Covers and spines | Pending: varied bindings, spine layout, cover colors, thickness and stacked/upright displays; use original or properly licensed graphics. |
| Ceramics | Glazes and patterns | Pending: audit existing ceramic-like products; varied glazes, patterns and roughness, no expansion of economic SKU without approval. |
| Toys | Colors and shapes | Pending: vary teddy bear and other existing toy geometry, surface colors, safe silhouettes; inspect model assets. |

## Follow-up priorities
1. Confirm latest native and Windows QA; fix regressions before adding complexity.
2. Furniture wood/paint material profiles and showroom/warehouse fit.
3. Book covers and spines; ceramics glaze and pattern; toy color and shape.
4. Refine incomplete material fidelity across all categories; floor lamps and further luggage profiles.
5. Actual render captures, accessibility, performance and human playtest. Verify checkout preview matches appearance ledger (not yet generalized to all styles); distinguish SKU-level appearance records from unique unit IDs.

Status in this document describes source changes, not a claim of passing QA or release readiness.


## Phase 1 checkpoint — Development 37
All seven requested categories now have initial source implementation: radio (6), two table lamps (12), luggage (6), three wood furniture models (18), two book SKUs (12), two ceramic-style pot SKUs (12), teddy bear (6), including original styles. Three existing textile SKUs also have six appearance IDs each. These are 90 appearance-ID cases across 15 SKUs, not 90 distinct merchandise SKUs or independently imported meshes.

The shared merchandise constructor now covers shelf, held and checkout previews. Checkout records the last displayed unit's appearance and ordinal, settles the selected appearance if still available after restock, otherwise refuses substitution. The paid symbolic parcel records SKU and sold appearance metadata. No reservation, unique item ID, per-unit consignment accounting or new price mechanism is introduced.

Evidence: ceramic repair 3ab9f0e and teddy 62f9484 native QA passed; ceramic visual capture workflow succeeded, images not yet reviewed. Windows QA and latest integration 8eb18d5 remain pending at this checkpoint. Do not infer visual acceptance from CI success.

Next: validate integration; floor lamp variants with unchanged collision geometry; material refinements across all seven categories (including luggage leather and wear, radio wood and plastic, lamp fabric, furniture paint wear, book art, ceramic patterns, toy fabric); visual and performance profiling; expand compatible CC0 assets as needed. All previous retail, warehouse, NPC and customization work remains in scope. Release HOLD.
