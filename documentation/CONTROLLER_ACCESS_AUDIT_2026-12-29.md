# Controller and input visual accessibility increment — 2026-12-29

**Release status: HOLD / internal only.** This is a development and evidence record, not an accessibility certification or a public build authorization.

## Implementation and bounded coverage

Source: `8e154d6831cc8e0625721b5d5a24b65410787aab`. The new controller profile defines 22 actions and 14 Godot-standard digital buttons. Twelve actions have defaults; ten optional actions are initially unbound. Ten required actions cannot be unbound, and a valid occupied assignment swaps the bindings. Invalid persisted mappings restore defaults. The walking/looking sticks can be swapped; X and Y may be inverted independently for both sticks. Three deadzones and three look speeds are available. Preferences persist under audio/accessibility settings. Actual controller dispatch, digital movement/look alternatives and principal help/tutorial display are wired to the profile, not a visual-only menu.

The picker intentionally retains default A/B/D-pad navigation, independent of live game bindings, as a recovery route. This is a design choice, not complete arbitrary remapping. More digital actions exist than standard physical buttons: optional actions can be unbound; no claim that all 22 are concurrently assignable. Arbitrary triggers, mouse buttons, device-specific profiles and physical accessibility hardware are not fully covered.

## Professional guidance

Primary reference: [Xbox Accessibility Guideline 107: Input](https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-107-input). It recommends flexible digital/analog input, in-game control remapping, digital equivalents, individual axis inversion and updating instructions to match remapping. The implementation moves toward these goals; remaining constraints above prevent a full conformity claim. Text readability, contrast, narration, focus and photosensitivity remain separate gates; see [Xbox Accessibility Guidelines](https://learn.microsoft.com/gaming/accessibility/guidelines). These are design and testing guidelines, not certification.

## Verified source evidence

- Linux 52481355036: 24/24, archive 18127968121 (SHA-256 030d82ec112d6750f729df777414d5e368ad44679d8bdf3d06eca247576f6366, CRC pass).
- Windows 52481355016: 24/24, zero unrun; clean editor import and main scene launch, archive 18128765081 (SHA-256 3d993b8fd9390420e4e2102f5928dea4be23be8c23ca5e575aacb45f7ef606b4, CRC pass). The exact accessibility suite pass marker was inspected in both archives. Windows CI gated internal EXE and source-free startup passed; internal package 18128326390 was not independently downloaded.
- MAT 52481355014 and W3 52481355057 successful. W3 archive 18127568848 (SHA-256 156efdb924c24baf3a724b0bc306eb210bec48d3febc62be4ad9bfd626b143ac, CRC pass, 719 entries); inspected replacement keyboard 540p, 720p, 1080p and settings 720p. A tooltip in the 1080p frame covered neighboring binding text.
- Focused Windows capture: commit 8ad1eee8821732a8491a3a81e945c156a259e7d0; run 52516182859 SUCCESS; archive 18143420094 (SHA-256 3e79054516545b99989730fbe4e955e42f9a92530959a70571d2756bfe66cc4b, CRC pass). Thirteen actual PNGs rendered at 960x540, 1280x720 and 1920x1080. The controller picker / direction labels came close to or touched control edges in large text; panel/interactive bounds alone did not catch this. Settings and sticks displayed normally in the inspected frames.

## Fix following rendered review

Commit `11b335e6fea9034010969812084809034da3c1fe`: keyboard and controller menus retain detailed descriptions in metadata and visible status lane instead of obstructing popup tooltips; explicit focused readout gets that same description. The controller direction labels and picker labels are compact without losing full descriptions. The focused frame test now checks exact dense-column button widths, visible detail, labels' panel bounds and screenshot dimensions. The new regression cases verify metadata and visual / spoken description recovery and remapping isolation. New runs: Linux 52516962101, Windows 52516962155, MAT 52516962204, W3 52516962192, target capture 52516962107. **Targeted visual run 52516962107 passed.** Downloaded archive 18141144775, SHA-256 a6c4b07b5303a6b385e0f67612df06366a212a54c31449e0e9e3cdb028c61a62, CRC pass. All 13 actual PNGs independently inspected. Direction labels fit and pointer detail unobtrusively appears in the status lane, including 1080p; both observed defects are absent in these captures. The four full workflow runs are still pending as of this entry. Previous source success does not establish the newer fix as fully tested.

Further visual defect: in the actual `input_settings_comfort_1280x720.png`, the unfilled master-volume track sample at (680,116) RGB (17,18,18) against the panel at (680,100) RGB (5,6,7) yields approximately 1.08:1 relative-luminance contrast. Filled vs panel 4.14:1 and thumb vs panel 11.51:1. This is a bounded sample, not complete contrast testing. Improve the empty-track and focus visibility next; retain the mandatory visual-assistance gate.

## Not completed

- Full arbitrary input mapping / physical controller, switch devices and assistive technology tests.
- Continuous end-to-end nonvisual business workflow with blind/low-vision human testers; actual Windows OS speech and playback checks.
- Full visual assistance including 200% text reflow, comprehensive worst-case contrast and color vision differentiation, all HUD and UI screen states.
- Hearing and cognitive accessibility, physical input and focus testing, visual comfort and qualified photosensitivity review.
- Real Windows human play session, rights and final distribution sign-off.

Do not mark these items complete from synthetic keyboard/controller events, snapshots, or automated CI alone. Existing release hold is unchanged. No expansion to independent clothing-rack inventory, movable mannequins, or seasonal decor.
