# TR-20 / MAT — Secondhand merchandise diversity acceptance roadmap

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
