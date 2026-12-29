# Settings-only 200% text reflow — internal accessibility increment
Date 2026-12-29; canonical branch ui-vfx/stock-dust; public release HOLD.

## Requirements and bounded scope
- Xbox Accessibility Guideline 101: https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-101-text-display
- Xbox Accessibility Guideline 112: https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/112
- Godot 4.4 ScrollContainer: https://docs.godotengine.org/en/4.4/classes/class_scrollcontainer.html
200% text resize should preserve information, function, heading hierarchy, and navigation; one-axis scrolling is appropriate. This work is a bounded first settings-page implementation rather than global conformance.

## Implementation
Source f5afb9d70c4d93e443d165917f9d6d41cf730e95 introduces a saved SETTINGS 200% option independently of the legacy global 112% Large Type toggle. The same native buttons and sliders are moved into a vertical scroll list (no horizontal scrolling); no action, signal, numeric range or state is duplicated or replaced. Settings text doubles from its base font metadata; icons and volume grips enlarge. Header, control detail, toggle and Done are retained in fixed locations. Native focus order is rebuilt for Tab, Shift+Tab, directional neighbors and standard D-pad; focus follows scrolling, and the speech shortcut guide can receive focus/readout. Switching back restores compact positions and normal-size icons/grips. The world HUD and unrelated menus are not doubled.

## Initial verification and detected defects
The first Windows target visual run 52530174242 passed all 26 rendered PNG cases, including seven 200% frames (top/bottom at 960x540, 1280x720, 1920x1080, and standard palette at 1280x720). Verified artifact 18146908861, 4153291 bytes, SHA-256 82ed6ef2c14dd53816b02b605033d4f29aae50da28933ecae2435febae9a3f02, CRC PASS. Manual review of 1280x720 top and bottom revealed that a focused master slider could be visible while its value heading was just outside the scroll viewport. Native Linux run 52530174216 and Windows run 52530174232 each passed import/startup but failed one suite (23/24): "Zoom explanation overlaps footer: @Button@1389". The log did not identify the human-readable control text; do not infer a particular OS-voice condition. The failure artifacts were downloaded, CRC verified:
- Linux 18147809291 SHA-256 f662f77e69c24e662192f9264a684ab4e0b8751161778bede10169d023af2934.
- Windows 18147109212 SHA-256 a76fd4efcf1fe981f5842e36fa75d3159975b005dace9a324c4716304dae4927.
MAT 52530174272 passed. No release enabled; the initial candidate is not accepted.

## Correction
Source b219a799c24c57b8b7a908752df10eacd88b4d1b expands the detail lane from 390 to 460 logical pixels, narrows the list to 630, preserves unavailable-system-voice guidance in fewer words, explicitly themes the wider vertical scroll thumb, and keeps each focused volume slider and value heading jointly visible when scrolling back. Test diagnostics now include the actual detail and minimum size if a description exceeds its area. New native regression tests exercise the bottom-to-top label visibility; target render verification checks focused slider + heading geometry.
Local isolated Godot 4.8 probe (not shipped target engine) passed all 24 focus stops and compact geometry restoration on initial implementation, and corrected bottom-to-top slider pair visibility. Using the actual bundled Atkinson and Inter fonts, 11 representative 32pt control descriptions per font had maximum measured minimum height 291 logical px within 465 logical px to the footer. This is a sample, not comprehensive OS/keyboard-state verification. Exact 4.4.1 target regressions are recorded separately below.

## Corrected target evidence
- Target visual run 52530893081 SUCCESS: 26/26 PNGs and associated checks. Archive 18148657015, 4164111 bytes, SHA-256 a66680f10f0831c784a4c5c469eff7cbbd56ec42b9aea2abc1c59aaedc5a3456, CRC PASS. The seven zoom screenshots passed their actual rendered dimension, modal bounds, single-axis scroll, doubled font, and focused slider-plus-value-heading checks. Prior 19 frame scenarios and original slider contrast samples also passed. Reviewed all seven zoom frame thumbnails, full 1280p top/bottom/standard (1280x720), and 960x540 top. The master value heading is now visible when returning to the first slider in all top frames. The scroll thumb and fixed detail lane are visible. Remaining issue: at 960x540 the pointer hovered VOICES while MASTER had keyboard focus, yielding two highlights and a VOICES description. This is the existing hover/focus behavior, not a text overflow; modality priority and distinct highlights still require additional work.
- Linux run 52530893000 SUCCESS; artifact 18148638729, SHA-256 ba3a87ac9dc9584db0d5ac3813a40575eef176fddf9bddd530b80c55e20365de, CRC PASS, import and startup clean, 24/24 native suites clean PASS.
- Windows run 52530892937 native validation logs artifact 18149061292, SHA-256 f549a8fd873613ea83df78e1406c1e65301e3491a865a15fef22aff7e3d92c84, CRC PASS, import and startup clean, 24/24 native suites PASS. Gated export/source-free smoke test was still running at this snapshot.
- MAT run 52530893070 SUCCESS. W3 full rendered shop and performance run 52530893063 remains in progress.
- Prior audio-slider corrected source 5fb124753284868282c5614dd3ef0df406d77c0c subsequently completed all five workflows including W3 52524283731 SUCCESS.

## Remaining mandatory gates
Global 200% text/UI reflow still pending (shop desk, ledger, HUD, tutorial, confirmations, title, subtitles and other menus). Physical device, human accessibility and nonvisual operation, independent audio/assistive technology, and qualified photosensitivity assessment are not closed. No change to public release HOLD, no storefront upload, no claim of whole-game XAG conformance.
