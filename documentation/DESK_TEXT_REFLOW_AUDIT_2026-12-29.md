# Catalogue desk 200% text-reflow increment — 2026-12-29 (MYT)

**Internal QA only. Release remains HOLD / not ready.** This is an incremental implementation, not certification of complete accessibility.

## Design decision and scope

- The compact shop desk gains a separate 200% button where the former static SHOP marker sat. Audio & Accessibility's independent 200% setting and the existing 112% global large-type option remain unchanged.
- The enlarged desk is 1160 × 690 logical pixels on the original 1280 × 720 design viewport. Its title, page status, previous/next page, zoom and close actions remain fixed; the original nine cards and all other desk controls flow in one vertically scrollable column. No horizontal scroll is required. Keyboard/controller focus requests the entire focused product card in view.
- Original native controls and transaction signals are reparented rather than duplicated. The SKU, price, inventory, capacity and reserve rules are unchanged. COST, ASK, NEXT, ON SALE, SHELF and RESERVE are explicit. The notice has its own vertical scroll and remains available while this enlarged desk is open. Decorative desk effects are suppressed in enlarged mode to avoid interference.
- The independent desk preference is saved/loaded through the existing preferences JSON; switching back restores compact positions and font/image settings. This increment exercises reversible layout, not an independent restart-and-reload preference test.
- No independent clothing-rack inventory/animations, movable mannequin, new decorations or seasonal mechanics were added.

## Professional guidance applied

- [Xbox Accessibility Guideline 101: text display](https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-101-text-display): text resizing and layout that preserves content and function.
- [Xbox Accessibility Guideline 112: UI navigation](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/112): predictable movement and navigable focus.
- These references inform implementation and acceptance tests. They do not establish whole-game conformance.

## Evidence

Source: `b14dc69b0291f84b7f339beaf6000b9393a8108d`. Test-only correction: `9f9b8743a66562d7c5e03666e083b2535f3dcc6c`.

1. Extracted-layout probe used Godot 4.8, actual bundled Atkinson Hyperlegible Next and Inter, nine cards, and longer sample labels; no geometry failures, whole final focused card visible, compact position restored. This is **not** target-engine validation.
2. [Target engine visual capture](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52535828579): real Godot 4.4.1, **33 PNGs PASS**, including seven desk cases. 960 × 540, 1280 × 720, 1920 × 1080. Sale and reserve high contrast at all three sizes, standard at 1280 × 720. The actual capture checks single-axis scrolling, each card/control's bounds, doubled fonts, and whole focused card visibility. Artifact 18151031518, 5,244,475 bytes, CRC PASS, SHA-256 `f17b37956853a3473cde2308600a7cfdd13363e325d3e914fb9ad2179c3a9d1a`. All seven desk frames reviewed as a contact sheet: no evident card overlap; intentionally scrolled adjacent cards may be partially visible at viewport edges. This is not a complete visual-state census or human playtest.
3. New v0.14 QA passed in both native runs: first purchase using the controller-handler event, stock carried paid item, increment asking price, all nine card bounds and font ratios, D-pad focus, catalogue page change, backroom purchase, refill with no extra payment, persistent notice, and restoration of compact layout. Controlled unlocked fixture is not a complete live-customer playthrough.
4. Initial Linux and Windows each had 23/24 clean suites, with import and startup clean. Logs isolated the failure to the old seven-action header count assertion in v0.14.1; the eight-action geometry checks did **not** report overlap or out-of-panel bounds. The correction changes only this assertion, keeps all eight rectangle checks, and specifically requires the new zoom control's identity, parent, label and original compact header position. No runtime behavior was changed. The previous successful visual and MAT artifacts are evidence for the unchanged runtime, not a claim that the correction commit ran those workflows again.

5. Corrected [Linux native](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52536847485) and [Windows native](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52536847505) both verified **24/24**. Archive checks:

| Platform | Artifact | SHA-256 | Import / boot / suites |
|---|---:|---|---|
| Linux | 18152360416 | `f5bbe62974508d5d8c6fe32b649556362dd385e541e6eef94e122948cc7e71e0` | PASS / PASS / 24 of 24 |
| Windows | 18151303493 | `ea24290c04be6da4d1bb3d3e4fc670104dbad80bd90267a9e0a0bab7c9c06ec1` | PASS / PASS / 24 of 24 |

Both ZIP CRC checks passed. The Windows workflow's gated internal build and source-free smoke test were not complete at the audit snapshot. The original source's [MAT coverage](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52535828711) passed; [W3 capture](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52535828926) was still running. Neither an older package nor an unfinished build is relabeled as the new verified distribution.

## Remaining limitations and mandatory gates

- This is **settings and shop desk only** for 200% resizing. HUD, ledger, tutorial, reports, other menus and remaining captions still require dedicated reflow/readability acceptance. Cash/summary is in the scrolling content at enlarged desk size; scrolling away hides it until returning. The separate footer preserves the latest transaction message but is not a full notification history.
- Pointer hover and controller/keyboard focus may still highlight different controls or present competing tooltip details. Distinct focus/hover precedence and tooltip behavior remain pending.
- Complete nonvisual business flow, all desired remapping and alternate inputs, visual/hearing/cognitive/motor assistance and comfort checks, real assistive technology and physical devices, independent photosensitivity assessment, Windows human playtest and full visual information presentation audit remain required. Neither screenshots nor simulated inputs certify these.
- No public build/upload, no new verified internal ZIP distribution, no release-ready change. Do not skip the existing gates.

Next: address hover vs keyboard/controller focus priority and text visibility; extend reflow to ledger, HUD and other required screens, with native regressions and actual rendered states.
