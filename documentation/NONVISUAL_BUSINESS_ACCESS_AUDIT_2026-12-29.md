# Nonvisual business access — 2026-12-29

Release is on HOLD. No gate waived. Runtime version and save schema unchanged. This increment is not certification of the entire game as accessible.

## Professional basis

- Microsoft Xbox Accessibility Guideline 106, Screen narration: https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/106 — screen context, selectable controls, values, meaningful outcomes and notifications must be accessible without vision.
- Microsoft Xbox Accessibility Guideline 105, Audio accessibility: https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/105 — independent volume controls for relevant audio, including narration, to avoid masking information.
- Game Accessibility Guidelines: https://gameaccessibilityguidelines.com/ — independently test input, visual information, time limits, accessibility options, and all critical gameplay.
- Microsoft XAG 118, Photosensitivity: https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/118 — test the actual game for flashing and patterns; a still image or approximate frame-difference script is not a qualified pass.

## Implemented in 39f96c1585499aaebfb5a0ea2579df7a99faa529

- F6 enables read-aloud from studio ident/title, avoiding a requirement to see Options; previously saved narration bypasses the ident.
- F7 reads every SKU on the current nine-item desk page, including items whose action is disabled or currently visually hidden. Readout includes the item, supplier cost, next condition-adjusted sale price or asking price, display/reserve quantities, shared capacity and purchasing restriction. Does not transact, advance time or move the camera.
- F2/standard mapped controller Y on page controls also reads the catalogue page. General F2 menu context includes selected action, current range value, business ledger/report and confirmation information instead of a decorative keepsake replacing business status.
- Independent narration level in Options, persisted separately; master mute still applies. QA records speech requests without playing audio. English system voice availability is required for actual TTS.
- Latest notices are queued for spoken users; no repeat of the exact most recent explicit notice. Repeated non-identical guidance/notifications may still need human tuning.
- Before closing the day, keyboard focus defaults to KEEP SHOPPING / ESC. Cancel restores the CLOSE DAY button in the originating desk. F2 describes confirmation context.

## Verification

Source CI at 39f96c1: Linux 52476539311 SUCCESS; Windows MAT 52476539269 SUCCESS; Windows main 52476539281 SUCCESS; W3 52476539265 running at audit. 
Regression commit 7832bd7ea8c5af283aca706c1f588fc2e8fe2504: Linux 52476958001 SUCCESS; job 162341917945 explicitly passed qa_v014_onboarding_and_accessibility (06/24, exit 0, errors 0), and all 24 suites. Windows 52476957896 SUCCESS; job 162341917650 explicitly passed qa_v014_onboarding_and_accessibility (06/24, exit 0, error lines 0), all 24 suites, gated Windows internal export and source-free standalone smoke test. Internal-only artifact 18126775393 (not separately downloaded or hash-checked in this audit).

The new QA covers F6, separate narration level and mute, F7 content and state invariance, then keyboard focus/activation through buy, stock, price, close desk, deterministic checkout transaction, notification, cancel/confirm day closure, report and save payload restore. The shopper is a deterministic fixture; no claim that a real blind player independently completed all live shopping/assistance/bargaining paths. No physical TTS is tested by silent headless QA.

HUD W3 on 94fffa79ab454a8c2f68b1d1a45547a2199c1718 run 52474606599 SUCCESS: artifact 18126705071, 716 ZIP entries, CRC PASS, ZIP SHA256 1c4c5bb59986537d277087a4c8f6d11b54bc1b9aff03adde65c70da382c3d965. Reviewed hud_readable_normal_1280x720.png, hud_readable_comfort_1280x720.png, hud_readable_comfort_1920x1080.png. Status, shelf hint, interaction prompt and long notice visibly separated; no obvious text clipping in those three samples. This does not establish 200% text reflow, full contrast compliance, colour-vision independence or photosensitivity safety.

## Acceptance gates, all retained

| Area | Pending evidence / work |
| --- | --- |
| Complete nonvisual business | Real shopper handling, alternate/required activities, purchasing restrictions on each page, save/reload and all menus; actual TTS at fresh Windows start, language/voice availability, screen-reader/assistive-technology behavior, independent blind-player end-to-end session. |
| Visual assistance | Larger text with reflow (up to project target 200%), contrast across world and UI, non-colour alternatives, colour-vision review, multiple resolutions and player testing. |
| Hearing assistance | Full meaningful sound-equivalent text/visual coverage, separate volume controls, physical playback/mute balance and deaf/hard-of-hearing review. |
| Cognitive assistance | Clear prompts/tutorial, replayable instructions and notification history already exist; independent onboarding and comprehension tests remain. |
| Motor assistance | Optional additional keyboard shortcuts and presets are not full replacement; F6/F7 fixed for now. Controller/mouse/analog remap and all dynamic prompts, physical device tests and paths without precision aiming remain. |
| Visual comfort | Reduced motion, soft lighting and gentle camera exist; actual scene/effect coverage and motion-sensitive participant review remain. |
| Photosensitivity | Prior frame triage is not safety validation; real-time footage across transitions, effects, loading, settings and gameplay; qualified flash/pattern analyser and independent assessment. |
| Game visual information | Three HUD snapshots now inspected, more complete state/scale coverage including transaction errors, long notices, colour independence, catalogue and world readability remains. |

No new decoration, freely movable mannequin, independent clothing-rack sale inventory or seasonal system introduced. Maintain the limited shelf refinement and existing inventory-linked presentation. Do not publish until the user-required acceptance gates are satisfied, or the user explicitly revises the scope.
