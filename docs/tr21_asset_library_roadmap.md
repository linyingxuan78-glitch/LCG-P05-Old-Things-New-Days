# TR-21 — Asset Library & Procedural Modeling

## Baseline, audited at e955fde
- 58 imported 3D model files: 51 GLB, 7 FBX; 57 distinct Git blobs.
- One imported suitcase: assets/expanded_v0153/item-luggage.glb (Kenney Mini Characters, CC0 1.0 recorded in licenses/USED_ASSET_PROVENANCE.csv).
- Five additional luggage appearances use project-authored Godot primitive geometry; they are not separately imported models.
- Three wooden furniture models are Kenney Furniture Kit assets with recorded CC0 provenance; material variants reuse geometry.
- Historical handoff reported 362 source GLBs across three packs; these are not counted as locally present without checking original archives.
- Current asset lists: documentation/ASSET_REGISTER.csv, documentation/ASSET_USED_VS_UNUSED.csv and licenses/USED_ASSET_PROVENANCE.csv. Do not substitute this snapshot for those authoritative records.

## Production gates
1. Inspect existing geometry and material slots before creating or sourcing a new asset.
2. Prefer shared materials and reusable geometry for meaningful variations. Keep appearance independent of commerce RNG and prices.
3. If a visual gap cannot be filled adequately, shortlist compatible CC0 assets and verify source, license, original file and provenance before importing.
4. Check scale, bounds, material ownership, collision, stock flow, save migration, accessibility and actual render captures.
5. Track runtime resource count and performance before scaling variants further. Do not claim QA or visual approval before evidence.
6. Keep free assets only; no paid purchases, stable package replacement, main merge or public release without approval.

## Pending
- Full original archive availability and inventory reconciliation.
- Reusable mesh/material cache for procedural products, profiling and texture fidelity.
- Targeted gaps: additional luggage silhouettes, floor lamps, ceramics, toys, worn wood/leather/cloth finishes.
- Actual 720p/1080p screenshot review and human playtest.
- Distinguish cosmetic appearances from unique item IDs and economic SKUs.
