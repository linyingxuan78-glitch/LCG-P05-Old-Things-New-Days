# Live HUD notice preview audit — 2026-12-30

## Scope
- Development branch `ui-vfx/stock-dust`; first code `8bff8c46a7182b9a4c5b005eb548a1f42d15c6e5`, corrected production code `df2a6e19e44e25d8726515b956b22bf85623ab7e`, subsequent test-only change `aec105b49a52cd5b67e962df02e308cec013fce1`.
- No new gameplay or inventory system, no save schema or transaction changes. The live notice holds the entire original string but renders a bounded preview: up to four lines of natural-height text, ellipsis, and a readable "Full notice: Pause > HUD DETAILS 200%" route when overflow occurs. Normal short messages keep their compact height. On unusual taller metrics, fewer rows are used rather than lowering font size.
- Existing F2/Y full notice speech/readout, F5 and remapped controller replay, full ledger history, and paused 200% reader retain original strings. Existing countdown policy is unchanged except that expiry now clamps exactly to zero. The timer helper remains gated by the active world simulation; no extra timer while paused/desk open.
- Prior pinned HUD reader `c504a9d211c3c4b57926933723dd21ad72400972`: all five workflows now success. Linux report artifact 18201130378, SHA-256 `40be98f21fa30931e537c00b5dedaf7cbb8d2de89eeba897fe4351a52758edfb`, CRC clean, Godot 4.4.1 import/startup clean and 24/24. Previous Windows and visual evidence remains in RELEASE_STATE_CURRENT.json. W3 workflow succeeded but archive not independently re-reviewed here.

## Test-driven evidence
Baseline extracted production functions in Godot 4.8, three real fonts × two sizes: **6/6 expected failures** with long notices (panel heights 683–1287 logical px; context top below zero). New first source isolated probe passed three font × three size tests (normal, long, explicit line boundary, unbroken Unicode text, restore/expiry). Scope: isolated layout, not full Godot 4.4.1 native game.

First target-source results: **60/60 Windows visual frames** independently downloaded; artifact 18201114155, SHA-256 `97670bd604ea930783caee9710d458072df1b4056cc44f0b9067de20bf4b4d29`, CRC pass, all four new actual rendered frames reviewed (normal short/long 1280×720, contrast/large 960×540 and 1920×1080). Body is ellipsized; route entirely visible; short notice compact. However, native Linux and Windows each **23/24**, with two height budget assertions and the exact expired timer assertion in v0.14 QA. No unrelated suite failure recorded. Clean import and startup. Windows gated export was withheld. This is not a release candidate pass.

Correction: stress-red at 24 and 28 px (3 fonts, 6 cases); five height failures, six negative expiry timer failures. Introduce adaptive row count with unchanged font size, actual 180 logical-pixel budget and exact-zero timer. Stress-green at default/Atkinson/Inter × 16/18/20/24/28: **15/15**; long panel range 134–174, compact 50–58. Explicit 4/5-line boundary, long unbroken text, raw message preservation, context geometry, expiry and compact restoration passed; extracted production functions, Godot 4.8, not the complete 4.4.1 game. Final native suite has forced taller spacing fixture and detailed geometry diagnostics, uses real transaction fixture from existing HUD reader QA, checks original notice/history, F2 readout, F5 remapped controller replay, no duplicate history, expired route, paused reader, and clock/save/RNG invariants.

The corrected production source passed visual capture **60/60**, four new rendered frames reviewed, exact-source artifact 18201792772, SHA-256 `5c7e1cfae34c835ffe4a4636d41b9669d1fe4731a531901c92f3fb00944ac7d6`, CRC pass. Windows and Linux native still each 23/24, but original height and timer assertions no longer failed; only the newly added artificial tall-font test reported failure. No new EXE promoted. Local exaggerated spacing 60 at size 18 yields one intact line and the full-reading cue, heights 128/126/125; this demonstrates that the added two-row minimum was too restrictive for arbitrary large metrics. Target run measured diagnostics are still required to establish exact cause. Test-only revision `aec105b49a52cd5b67e962df02e308cec013fce1` keeps real-font min-two rule, positive row count and max-four under artificial stress, hard 180 budget, unchanged font size and raw message, visible route, adds nonoverlap and actual measured diagnostics. Production and rendering scripts unchanged; target native regression reruns. Corrected source's frame evidence is not relabeled as a fresh run for test-only commit.

## Exact source CI status
Corrected production SHA `df2a6e19e44e25d8726515b956b22bf85623ab7e`:

| Workflow | Run | Result |
|---|---:|---|
| W3 Windows visual capture 720p and 1080p (internal) | [52656430291](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52656430291) | in_progress |
| MAT E01 R01 Windows coverage (internal) | [52656430289](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52656430289) | success |
| Input accessibility visual capture (internal) | [52656430271](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52656430271) | success |
| LCG P05 native Godot QA | [52656430284](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52656430284) | failure |
| LCG P05 Windows 4.4.1 verification and gated internal EXE | [52656430344](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52656430344) | failure |

Test-only revision `aec105b49a52cd5b67e962df02e308cec013fce1`:

| Workflow | Run | Result |
|---|---:|---|
| LCG P05 Windows 4.4.1 verification and gated internal EXE | [52657016068](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52657016068) | in_progress |
| LCG P05 native Godot QA | [52657016096](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52657016096) | in_progress |

Pending results are not counted as success. For each native failure, both ZIP reports were independently downloaded; CRC and SHA-256 recorded in the state file.

## Release status
**HOLD**. All mandatory accessibility and human gates preserved. This is one bounded visual-information improvement, not full game-wide 200%, complete nonvisual operation, complete physical input/assistive technology qualification, or independent photosensitivity certification. No human Windows playtest, no promoted new internal package, no public release. Next: close the remaining nonvisual/core workflow and input coverage, continue whole-game text and visual verification, independent photosensitivity and actual Windows playtest.
