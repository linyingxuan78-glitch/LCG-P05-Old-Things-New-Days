# Ledger 200% text reflow — 2026-12-30

## Scope and release gate

LCG-P05 / Old Things, New Days, Godot 4.4.1, original development branch `ui-vfx/stock-dust`. This is an internal accessibility increment, **not a public release or a whole-game accessibility certification**. All mandatory acceptance requirements remain open until evidenced; business simulation, inventory, catalogue/decoration scope, save schema and existing chart data calculations are unchanged.

## Professional references and implemented controls

- [Xbox Accessibility Guideline 101: text display](https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-101-text-display): use scalable readable text and avoid cutting off information. The ledger has its own persistent, reversible text mode at 200% of the base font; 38px regular text (from 19px), 46px album text (from 23px), 60px header (from 30px), and original action labels doubled. The regular charts remain available. A single vertical reader reflows the available text without shrinking typography or requiring horizontal scrolling.
- [XAG 112: UI navigation](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/112) and [113: UI focus handling](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/113): use native focusable actions and a single focusable reader; Tab/up/down/D-pad selects controls and left/right/PageUp/PageDown scrolls focused content. Existing read-focus action (default F2 or controller Y) reads the full page including text below the visible viewport. Header actions stay fixed; up to nine active actions form a three-column footer.
- Existing font and contrast preferences stay available. The enlarged ledger suppresses hover popups that would obscure neighbouring content or actions but preserves semantic descriptions for explicit read-focus; original compact tooltips are restored. Original product album illustration and page navigation remain. Album transition audio remains; decorative animation is suppressed in enlarged mode. The world HUD is hidden only behind the enlarged reader.

The text alternative includes business ledger summary/history, cash flow (including unrecorded cash changes and distinction from accounting profit), stock capacity (on shelf, reserved and free), product analytics, events and storage, daily target, market featured/total sales, world overview, customer insight, shopper memory, long notices, and discovered/undiscovered album records. It reads existing snapshots: no new inventory, accounting, AI shopper or decoration system. The user can choose regular charts again without changing the current ledger page. Preference storage code is implemented; test mode suppresses player-file writes and is not an actual user-profile persistence or assistive-technology certification.

## Implementation and correction history

1. `982eedbb3f9dccaa36a986be644b57960a69d02c`: initial reader, target capture yielded 50/51 frames, initial title/hint collision. Linux and Windows 23/24 (import and startup clean), ledger geometry assertions failed. Artifact review additionally found native hover tooltip overlays. No package promoted.
2. `2f326149ed5d259b5bfccdfea0b7707a53fe1a69`: widened header controls, shortened return label to BACK (semantic destination retained), disable heading/hint wrapping in zoom, remove zoom hover popups, preserve F2/Y descriptions, restore compact tooltips and transition sound, defer layout after minimum-size notifications. Target visual capture passed all 51 frames; all 15 ledger images reviewed. Linux/Windows still 23/24: real target QA reports 52px reading hint and 74px action rows, exceeding earlier 44/58px assumptions. These are actual UI minimum-size failures, not false test assertions.
3. `65ed2e0b8a271321b0ed6638f3fd854547581ce0`: size header/hint and action rows using actual intrinsic font/control heights. Use explicit vertical gaps, allocate the remaining space to the scroll reader, strengthen pairwise geometry checks using both real minimum extents; require at least 160 logical pixels of reading viewport. No font reduction or clipping workaround. Separate Godot 4.8 extracted local probe with both bundled fonts and intentionally enlarged native StyleBox margins (not full-game or target-engine certification) passed nine actions, 84/80px rows, 59/57px hints, 207/221px reading viewport.

## Test evidence

Exact second-correction source: `65ed2e0b8a271321b0ed6638f3fd854547581ce0`.

| Gate | Run / artifact ID | Verified result |
|---|---|---|
| Linux native Godot 4.4.1 | 52648125070 / 18198386660 | **24/24 clean PASS**, import and startup pass; ZIP CRC pass |
| Windows native Godot 4.4.1 | 52648125091 / 18199140018 | **24/24 PASS**, import and startup pass; ZIP CRC pass. Overall internal export workflow in progress at observation. |
| Target visual capture | 52648125030 / 18199330086 | **51/51 PASS**, 15 ledger frames at 960×540, 1280×720, 1920×1080; ZIP 8,320,663 bytes, CRC pass and SHA-256 3559866a0d3d9bb6f2a0bb9696d1ac12f5ef78ae2daba35da10a72395f46762c. |
| MAT Windows coverage | 52648125025 | SUCCESS, workflow status only |
| W3 Windows tour capture | 52648125215 | IN PROGRESS at observation |

All 15 exact-source ledger screenshots reviewed via contact sheets. No header/instruction or navigation overlap, and no obscuring hover tooltip in the reviewed frames. Previous focus feedback change's five workflows also completed successfully; no new internal ZIP promoted.

Artifact archives audited as described in `documentation/RELEASE_STATE_CURRENT.json`. CI results are scoped to exact commits. Test fixture sets day/cash directly; compact visual frame reflects old world HUD while ledger reflects the injected fixture. This is a capture fixture limitation, not evidence of correct real-transaction HUD synchronisation. Long pages can naturally display a partial line at scroll viewport boundary; full text remains available by scrolling and through read-focus. The test confirms content and layout; no physical controller, actual screen-reader/TTS voice, user with disability, or physical Windows sign-off is simulated or claimed.

## Remaining mandatory work

- Finish HUD and remaining screen 200% reflow, information hierarchy, typography, colour-independent cues, contrast and focus/feedback across real interaction states.
- Complete all required nonvisual business flows (including repeated trading, recoverable mistakes, transitions and saving), every required remapping path, assistive technology and physical controller checks.
- Explicit audio/visual/cognitive/operation support and comfort acceptance matrix: keyboard and controller navigation, visual alternatives, long notice history, read-aloud, low-motion options.
- Independent photosensitivity assessment of rendered motion and transitions; screenshot checks do not certify flashing safety.
- Real Windows user walkthrough of buying, stocking, repricing, selling, save/reopen, hardware input, audio and performance and final distribution rights/package acceptance. No public publication or revised internal ZIP promoted in this increment.

Next task: responsive world HUD with persistent readable text equivalent that does not obscure aim or essential interaction, followed by remaining transactional/report dialogs. Retain feature freeze and release HOLD.
