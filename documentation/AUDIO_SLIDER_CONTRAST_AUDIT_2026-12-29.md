# Audio slider contrast and unobstructed settings control guidance (internal)
Date: 2026-12-29. Branch: `ui-vfx/stock-dust`.
Scope: Six settings HSliders (master, music, sounds, voices, UI sounds, narration), and fixed control guidance. Feature freeze and all public-release gates remain in effect.

## Reference and acceptance method
- Xbox Accessibility Guideline 102 (contrast): https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-102-contrast . The sampled important small UI track target is 4.5:1 for standard presentation and 7:1 for high-contrast presentation.
- Xbox Accessibility Guideline 101 (text display): https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-101-text-display . Text enlargement and content reflow remain separate acceptance work; current global large-type factor 1.12 does not deliver 200%.
- These are design targets, not a certification, and sampled track-to-panel contrast is not an evaluation of the whole interface.

## Changes and traced failure
Previous high-contrast unfilled track/panel sample: approximately 1.08:1. The initial source commit `06db321539423235224535789b3b561a0b947469` used standard unfilled/filled colors #9baa9f / #f7e9c8, high-contrast #b8b8b8 / #ffffff, and an outlined dark-core 18×18 thumb with yellow-rim/white-stripe highlight. Volume range, 5% step and narration volume behavior are retained. Initial native Linux and Windows QA passed. However, target run 52523438287 FAILED: at 1920×1080 the VOICES control tooltip visibly covered its neighbor UI SOUNDS; measured contrast fell to 3.08:1. The initial failure is retained in artifact 18146045897 (19 images, CRC pass, SHA-256 d49b0fc835239a27e607ab47631fc6aa41addd03007fe2906b7e8ab1fac0d41e).

Correction source commit `5fb124753284868282c5614dd3ef0df406d77c0c` replaces settings pointer popups with a fixed CONTROL DETAILS lane. Current control value and keyboard/D-pad instructions remain visible; narration shortcuts and focus readout remain available. Native QA checks the settings descriptions survive in metadata, while tooltips no longer cover controls. Rendered QA checks the fixed lane and samples the previous overlap condition. Hover and keyboard focus intentionally use the same highlighted thumb styling at present; separate modality-specific indicators remain a possible improvement, and simultaneous hover/focus may show two highlights.

## Verified source evidence
Target visual run 52524283771: SUCCESS. Archive artifact 18145622523, 3038810 bytes, SHA-256 8a0bfafe8b092841c826e9f0327e9e86fab1d53fb56208c4cc714f05e16942c4, ZIP CRC pass. Godot 4.4.1 rendered 19 PNGs plus logs. In the six defined slider-state screenshots, two samples per slider × six sliders × six screenshots = 72 track-to-panel contrasts.
| Condition | Size | Values | Track samples | Minimum |
|---|---|---|---:|---:|
| Standard | 1280x720 | 50% | 12 | 7.08:1 |
| High contrast | 960x540 | 50% | 12 | 10.22:1 |
| High contrast | 1280x720 | 50% | 12 | 10.22:1 |
| High contrast | 1920x1080 | 50%; VOICES hover | 12 | 10.22:1 |
| High contrast | 1280x720 | alternating limits 0/100% | 12 | 10.22:1 |
| High contrast | 1280x720 | reversed limits 100/0% | 12 | 10.22:1 |

All sampled tracks meet the selected targets. Four sampled focus-mark centers are white. All 19 frame dimension and applicable panel/bounds checks passed. Reviewed thumbnail contact sheet of all 19 PNGs and 1080p settings frame at reduced display size: the formerly covered UI SOUNDS track is visible, while the VOICES detail appears in its dedicated lane. This is artifact review, not interactive human validation.

Native Linux run 52524283744 SUCCESS; verified ZIP CRC and summary, 24/24 clean QA suites including import/startup. Artifact 18145942205 SHA-256 60136784b49e3e6373c26217173fbe18a8a7d8efbcb95af5ae7606c8c07ee166.
Native Windows run 52524283705: independent native import, scene startup and 24/24 QA suites PASS; verified log archive CRC and summary. Artifact 18146297299 SHA-256 39f90074fe1dad902d9561254b3ae8e275269678bfc8fa3223ded3cb92afadfd. Full Windows workflow SUCCESS. Standalone archive 18146512356 verified CRC and SHA-256 a90aab59dbd0f133775702d56c2edc844d0ab735bdd427f07c0951be5ddd1c44: source-free headless startup PASS, exit 0; reported EXE SHA-256 b0e8cdacef3bfe51018e46b642dfcdb2086ab33ea7922ce883f003e67f3965c9, 109400128 bytes. Internal package artifact 18145019429 is listed (39388895 bytes) but was not downloaded for this audit. No human Windows playback implied.
MAT run 52524283734 SUCCESS. W3 run 52524283731 remained in progress at audit observation (shelf tour capture step passed, full visual workflow still pending).

## Remaining mandatory work
Do not infer complete accessibility or release readiness. 200% readable/responsive text reflow, full keyboard/controller and nonvisual workflow coverage, actual Windows and physical-controller human play, assistive-technology and hearing verification, wider contrast/visual readability checks, and independent/qualified photosensitivity testing remain pending. No public release, storefront upload, or override of the release hold. Next priority: responsive text sizing and reflow with rendered and focus/navigation coverage; continue nonvisual business flow testing.
