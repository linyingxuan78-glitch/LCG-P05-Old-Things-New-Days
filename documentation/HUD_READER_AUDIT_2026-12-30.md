# HUD reader: 200% paused reading path — 2026-12-30

## Scope and source
- Branch `ui-vfx/stock-dust`, final code `c504a9d211c3c4b57926933723dd21ad72400972`.
- Existing scope freeze remains in force. This is a visual-information and accessibility increment, not a gameplay expansion or a whole-game accessibility certificate.
- A **HUD DETAILS 200%** button in pause opens a separate vertical reader without a trading timer. Body 19 → 38 logical px; title 30 → 60; buttons 18 → 36; guide 13 → 26. No permanent change to the live world HUD's scale.
- Model-backed day, cash, sales/goal, remaining time or relaxed mode, customer request, held SKU and shelf destination; snapshot of pre-pause world/action context and latest notice (including expired notices). Ledger > Notices remains the full history; current status refreshed at pause and ledger entry.
- Existing keyboard/controller path: focus reading text, Left/Right, PgUp/PgDn or controller D-pad scrolling; up/down or Tab for focus; F2/Y uses full text; return restores pause focus, resume restores world HUD and reticle. No new global keybinding or new economy, SKU, save fields, RNG or decorations.
- Existing accessibility preferences are honored; intrinsic font extents determine footer and viewport. Padding keeps bottom line clear after resizing.
- Relevant design reference: Microsoft XAG [101 Text display](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101) and [116 Time limits](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/116). A scoped alternate reading route only; not a claim of all XAG requirements or assistive-technology compatibility.

## Regression and corrections
Initial code `ab1fe13ae8ed57a4cf3f591cd5df715bc6f2b9df`: generated 56 PNGs but all five workflows failed. Godot 4.4.1 emitted unsupported format character errors because literal 200% occurred in a formatted keyboard help string. Linux and Windows each reported 2/24 clean, not a pass.
- `f02692f8722e8fc4ba21bd5776b99e793222bb8a`: escaped percent, added assertion of visible complete keyboard help. Linux/Windows 24/24 clean, 56-frame visual workflow, MAT and gated Windows workflow succeeded as observed. Re-download of native/visual artifacts passed CRC. Review of initial scroll-end frame showed final line close to/below lower viewport edge; not acceptable as evidence of complete reading.
- `c504a9d211c3c4b57926933723dd21ad72400972`: smaller line spacing, explicit bottom spacer and test for final wrapped text scrolling at least 20 logical pixels clear of the clip edge. Capture now waits for resize and scroll settles before final-end frame.
- Git object creation initially returned no base-tree metadata; a mistakenly incomplete tree was briefly written to the branch, detected by compare, immediately restored with a lease, and the final commits were recreated and compared before updating. Final comparison against prior source contains only four intended modified files: shop, existing accessibility suite, capture script and workflow. No file deletion persists.
- Godot 4.8 isolated layout probe using default, bundled Atkinson and Inter font metrics (with enlarged controls): lanes 412/414/418, footers 86/84/80, measured final text clearance 79 logical px each. This probe does not certify 4.4.1 full game.

## Final-source test evidence
| Workflow | Run | Status at observation |
|---|---:|---|
| W3 Windows visual capture 720p and 1080p (internal) | [52652207595](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52652207595) | in_progress |
| LCG P05 Windows 4.4.1 verification and gated internal EXE | [52652207597](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52652207597) | success |
| LCG P05 native Godot QA | [52652207602](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52652207602) | in_progress |
| Input accessibility visual capture (internal) | [52652207540](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52652207540) | success |
| MAT E01 R01 Windows coverage (internal) | [52652207623](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52652207623) | success |

Target capture: **56/56**, exact source, 5 new HUD reader images independently inspected in contact sheet (pause entry, standard 1280×720, comfort 960×540 and 1920×1080, end of notice 1280×720). Last frame shows complete notice tail, continue instruction and full history location. Viewport top partial line while scrolling is intentional. No unintended collision among reader title, hint, focus outline and footer. Limited visual review, not full visual coverage. ZIP artifact 18199711941, 9034496 bytes; SHA-256 `2b4706a2ca23c452e15ee9aca3046aeda60b26378187bf264941132e75853ae2`; CRC pass.

Windows native diagnostic report from same code: 24/24, clean import and scene startup, report artifact 18199619504; SHA-256 `3c1937f6cac24fd086811a096a6512099665d8c891a69cda5eea0a76c3017896`; CRC pass. Existing suite exercises a real purchase/stock/price/checkout via production methods (deterministic shopper fixture), stale HUD correction, expired long notice, body size and focus, four font/comfort combinations, synthetic keyboard/controller, final-line margin, frozen clock and unchanged save/RNG, back and resume. Gated Windows EXE/standalone workflow subsequently completed successfully; actual ZIP not independently re-downloaded, verified or promoted. Not physical controller or human playtest.

First-correction source (not interchangeable with final): 24/24 Linux and Windows, 56/56 visual; artifacts and SHA-256 in RELEASE_STATE_CURRENT.json. Previously pinned ledger correction 65ed2e0: all five workflows completed successfully, including W3 and gated internal export; no new package promoted in this turn.

## Release decision
HOLD. Retain mandatory gates. Remaining: bounded live notification preview/full-text routing; per-panel and world 200% reading path validation beyond this reader; complete nonvisual operation, full input coverage with physical devices and assistive technology; independent validated photosensitivity evaluation and final Windows human playtest; release/rights/archive checks. No public ZIP or storefront release, no claims of completed or certified accessibility. Next: bound transient notice without discarding its full text; continue outstanding checks.
