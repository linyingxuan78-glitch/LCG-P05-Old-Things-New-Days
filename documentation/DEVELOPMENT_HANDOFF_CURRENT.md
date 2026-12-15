# Development handoff / 工程开发交接 — Development 147
2026-12-15. Godot 4.4.1 / LCG-P05 / ui-vfx/stock-dust. The owner's instruction supersedes Drive as the canonical store. Keep all project engineering notes, designs, source, approved media, evidence reports and failure history in the GitHub-backed Godot project. Keep the game at the existing version, 27 independent SKUs, single-player offline model, all accessibility and save safeguards, RM0 extra asset purchases, no main merge, release HOLD.

## Source-of-truth map
- project.godot, main.tscn, scripts/, assets/: actual Godot project and registered game assets.
- licenses/USED_ASSET_PROVENANCE.csv: active media ledger, 157 records at f79dc36; author, source, license, hash. Preserve original license snapshots. Generate/check credits with tools/sync_release_notices.py.
- licenses/PLAYER_THIRD_PARTY_NOTICES.txt, ASSET_USAGE_GUIDE.txt, engine and AI notices: embedded optional player Credits. Existing export includes licenses/*.txt and *.csv.
- documentation/LCG_SOURCE_ASSET_CATALOG.tsv: exact metadata of 31 recovered original ZIPs (196134217 bytes; 20 declared CC0, 8 finished-project-only, 3 unverified). The supplied original was 503429603 bytes, 87 outer entries; 56 not recovered. No claim of complete backup or final rights clearance.
- source_asset_vault/README.md and tools/verify_source_asset_vault.py: restore/check the four separately prepared local source bundles. Raw archives are NOT in this public Git repository; no owner PC checkout was directly modified. No dedicated private asset repository is currently connected. Private repository access is not blanket license permission. Do not upload restricted or unverified raw archives. Preserve old copies until an independently verified local restore and a second permitted backup. Do not store private paths or credentials in public files.
- documentation/LCG_ASSET_REUSE_POLICY.md: maximize lawful reuse first; classify according to business type, functional space, decoration category, object, and style. Retain original licensing and 27 merchandise SKUs.
- documentation/DEV145_ENGINEERING_CLOSURE.md, DEV146_ENGINEERING_CLOSURE.md, DEV147_USER_ASSET_INTAKE.md: real prior engineering evidence. documentation/LCG_P05_INTEGRATED_DEVELOPMENT_ROADMAP.md and RELEASE_GATES_CURRENT.md: roadmap and gates. Earlier README/status passages remain historical.
- tests/, tools/, .github/workflows/: strict automation. CI artifacts may expire; record exact run and artifact IDs, SHA-256, scope and failures in committed engineering notes; retain approved internal binaries and evidence separately.

## Latest actual regression
Base 5f774fb8f26006340bb0a78d5959fda122c68a45: Linux run 49551410912, artifact 16884802246, SHA256 dd04b340989246610542f17c7d99b4462844c6111073a97d6829e8b167066231; Windows run 49551410809, artifact 16884407473, SHA256 ea8ae7fec83fcf42eb7e58c2d2df4306be5ba0d481c10fcf79a8a43749e70efc. Both real native results 23/24; clean import/startup, three new counter theme assertion failures. _new_game starts tutorial_active=true, _can_change_retail_finish rejects tutorial, but new test ignored preview return. Repair fixture by asserting tutorial input guard and then entering normal-play QA (not change production guard); require true preview/cancel results, original palette restoration, stable material and save state. Pending new actual QA. Visual run 49551411043 was in progress when observed; do not claim new visual acceptance. Last native/EXE passed base f79dc36; same production source counter visual 3614c65 (343 captures). Dev146 bounded closure 09eecb8. Physical GPU performance, Dev145 unresolved long-frame attribution, human input/audio/visual/playtest, final rights and store signoff remain open. No release.

## Local migration bundles (not GitHub raw uploads)
Part_01: 79762415 bytes, 9 archives, SHA256 01de9c3c3084d7902ce4cfe67983dfaee03bffea2dd472dbaa09f9083027ee6e.
Part_02: 84944514 bytes, 9 archives, SHA256 cdc0fa58ffe00ffa6e036c3da56c1ee9279fe8dd6c3c4acf428aea087379ce96.
Part_03: 17838626 bytes, 2 archives, SHA256 853c771452499fd1e629798561ea36dca3bb8131c5e92164363b0355a4fb6866.
Part_04: 14435060 bytes, 11 archives, SHA256 76b97528fb9aefd9ffec4ffa769a41ef46db526df3e324a7ca2f850ce39f0304.
All nested original bytes checked against local recovery hashes, migration ZIP CRC verified. Extract at project.godot root and run verifier. Next: inspect real palette results, then appropriate licensed assets and categorized renovation ownership/placement design; do not expand commerce without agreed design.

## DEV147 regression update (2026-12-15)
The 3e034ab baseline has now passed all three actual workflows. See DEV147_ASSET_INTEGRATION_REGRESSION.md for exact log/ZIP checks and limitations. The subsequent corner-flourish candidate and its QA remain unverified until new CI evidence is collected. The earlier pending-test paragraph is historical. Release HOLD.
