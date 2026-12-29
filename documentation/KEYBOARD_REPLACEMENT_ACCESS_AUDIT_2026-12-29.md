# Keyboard replacement access — 2026-12-29

Release remains HOLD. Existing version, save schema and gameplay scope retained.

## Professional basis

Microsoft Xbox Accessibility Guideline 107 (Input): https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-107-input . The project interprets its remapping, alternate input and current control-label guidance as acceptance criteria, not as a certification badge.

## Implementation

Source/test commit b87fb5a57f42204cfff2b1f9592e13005a08a2d7; QA literal correction b7d2ae165d2f15f55cee72612f2685b77429edf3. Optional **KEEP ORIGINALS** and **REPLACE ORIGINALS** modes. Twenty-three configurable keyboard gameplay/shortcut actions: four movement, four digital camera, use, desk, end day, back, two pricing, two catalogue paging, help, focus narration, keepsake, stop narration, notice replay, narration toggle, catalogue narration. Unassigned actions retain the default. Assigned actions in replacement mode cease matching their original keys in gameplay dispatch and movement polling. Native Tab/Enter/arrows remain menu-navigation recovery controls; Escape remains available for capture cancellation and splash skip. Additional assignable function, navigation and punctuation keys; native GUI/recovery keys remain reserved.

Configuration validation prevents duplicate live actions; a retired default can be reused without collision. Restoring an individual default or switching back to additive mode is rejected if it would create a conflict. Reset restores all defaults. Complete preference-set validation is order independent and invalid conflicting configurations fall back to defaults. Preference file only; no gameplay save migration. Existing left/right hand presets retained. Dynamic main guidance includes title/splash hints, settings narration shortcut guide, Help controls, tutorial keycaps, catalogue narration, and contextual HUD/price prompts; legacy or secondary world signage may still contain generic default labels.

Limitations: this is replacement remapping for the registered keyboard actions, not complete remapping of every native GUI, mouse, modifier, controller button/axis, OS or assistive-device input. Physical user validation, all prompts (including secondary world signage) and complete nonvisual business acceptance remain open.

## Verification

Initial b87fb5a static gate failed on two stray quotes in the newly added QA key events; no native pass claimed for that attempt. Fixed in b7d2ae1. Native Linux run 52479010279 SUCCESS: 24/24, explicit qa_v014_onboarding_and_accessibility (06/24, exit 0, errors 0). Windows run 52479010224 SUCCESS: 24/24, clean import/startup, gated internal build and source-free standalone EXE smoke passed. Independently downloaded artifact 18127820727 (29 ZIP entries, CRC PASS, SHA256 1a4cc6f533062e8fc11decad4813f71e014da12eecd4c9b29e83c7bc2e8288cf); summary.json reports strict Windows native QA passed and no omitted suites; qa_v014_onboarding_and_accessibility.log confirms PASS on Godot 4.4.1. Internal package artifact 18128015620 (reported 39,370,715 bytes; package not independently downloaded/hash-checked in this audit). The new tests check default/additive behavior, replacement, retired-default reuse, rejected conflicts, preference round trip and corrupted-preference fallback, title/settings/tutorial labels, actual input routes for narration, desk, page, help/back, safe end-day confirmation and reset.

Dedicated actual W3 replacement capture at ce6c9f6e449eae77b03a7bf71264ec2cd20cfce7, run 52479268548, requests 960x540, 1280x720 and 1920x1080 high-contrast screenshots; pending review at initial audit.

Prior narration source 39f96c1585499aaebfb5a0ea2579df7a99faa529 W3 run 52476539265 SUCCESS. Artifact 18126872556: ZIP 104780705 bytes, SHA256 e74f753d25dae4d62335a12a2bc6358de14da0fa3dc8e7a3eda0183522cb5e62, 716 entries, CRC PASS. Inspected settings_default_1280x720.png, settings_large_contrast_1280x720.png, settings_large_responsive_960x540.png. Independent narration volume, speech guidance and other settings visible; no obvious clipping or overlapping in these samples. This is not full visual or 200% text validation.

All mandatory gates remain in RELEASE_STATE_CURRENT.json. No public release and no new unrelated game system.
