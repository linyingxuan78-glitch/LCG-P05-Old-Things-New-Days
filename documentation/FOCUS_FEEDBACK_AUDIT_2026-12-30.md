# Focus feedback and pointer preview — 2026-12-30 (MYT)

**INTERNAL ONLY / release HOLD.** This increment is not a claim of whole-game accessibility or independent device testing.

## Basis and design decisions

- [XAG 113 — UI focus handling](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/113): make the true focus indicator visible and unambiguous at every navigable element.
- [XAG 112 — UI navigation](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/112): consistent, predictable navigation and focus order.
- [Godot 4.4 Slider](https://docs.godotengine.org/en/4.4/classes/class_slider.html): preserve the native interactive slider/range contract; Godot provides a highlighted thumb that can represent either pointer hover or focus. Do not treat it as the unique focus indicator.
- One focus-only transparent 3px outline was added as a noninteractive child of each of the six volume sliders. It is shown only while its parent has focus, uses the existing normal/high-contrast focus palettes, and does not intercept pointer input or alter slider size. Native thumb states, accessibility text and control actions remain.
- Settings detail heading explicitly says FOCUSED CONTROL or POINTER PREVIEW. Keyboard and controller configuration detail lanes use Focus/Preview labels. Preview occurs from actual motion delivered to the native control's GUI signal—not from passive mouse-enter events that might occur during scroll/reflow. Pointer exit and keyboard/controller input restore native focus detail; a stale preview generation cannot replace a newer selection. Preview never grabs keyboard focus or triggers the control.
- Scope deliberately limited to Audio & Accessibility and the existing keyboard/controller detail lanes. It does not replace global shop/ledger/world tooltips or normal native hover feedback. Sliders can still show a native highlighted thumb on hover, but only real focus has the outline. No new mechanics, inventory, mannequin, decor, audio assets, or holiday features.

## Source and test evidence

Source revision: `d080848c19b7c29c179e7c21a0dc9fe89d3c6383` on branch `ui-vfx/stock-dust`. Four files changed (runtime, onboarding/accessibility QA, visual renderer and PNG-count workflow). Prior desk increment's Windows full gated workflow and W3 capture now report success, in addition to its 24/24 native suites and 33 rendered frames; no new package promotion from those checks.

Local extracted-function probe (Godot 4.8): native focus ownership, focus-only outline size, noninterference, GUI motion signal preview, and keyboard return passed; updated test and capture scripts syntax-checked. The initial headless hover-target probe could not obtain the native Window's pointer target; the final implementation instead relies on hit-tested GUI motion signals rather than querying hover state from a deferred callback. The probe is synthetic and does not certify Godot 4.4.1 or physical input.

Target verification adds:
- Both compact and 200% settings, passive hover, motion preview, pointer exit, stale event rejection, keyboard return, and actual controller-handler volume adjustment of the focused slider without touching the previewed slider. Also checks outline geometry, non-intercepting mouse filter, focus movement and both palettes; real controller-handler A opens the focused binding, not the previewed binding.
- Prior 33 visual cases remain; three more target frames cover compact pointer preview and zoomed preview/return. The same native Godot target capture samples the rendered focus outline and track contrast. Synthetic GUI events in automated screenshots do not constitute real-device acceptance.

## Results (target Godot 4.4.1)

| Check | Status | Artifact / evidence |
|---|---|---|
| [Linux Xvfb native](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52644338756) | **24/24 PASS**, clean import, startup, onboarding/accessibility suite | 18196307223 |
| [Windows native](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52644338707) | **24/24 PASS** in native logs; clean import/startup; gated internal build and standalone test still running at snapshot | 18197600634 |
| [Input visual capture](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52644338749) | **36/36 PASS**, dimensions and render assertions | 18197635040 |
| [MAT E01/R01](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52644338655) | SUCCESS | workflow |
| [W3 wider render](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52644338764) | IN PROGRESS at snapshot | workflow |

Native and visual artifact ZIPs downloaded and verified with CRC. SHA-256:
- Linux: `ebc931511076abe153081545b0aaee350499ed215c72131b44ab7d1e115e89fd`
- Windows: `e47aee6d06913ac3e9a8db4cddf08216fc655b59caed338647ef091869c25b2e`
- Visual: `169f04e460368e382e5dfd93496971598fed21bb66a27e31a6727ac96311205d` (5,824,496 bytes).

Real target-render sample points on focus-only outlines measured **11.72:1** (normal palette) and **17.67:1** (high contrast palette) against the settings panel at tested states. Prior slider track samples continue to pass. These are sampled values, not a whole-game contrast or focus conformance claim. Reviewed a contact sheet of six actual frames including all three additions: SOUNDS stays outlined while VOICES is previewed, MASTER stays outlined while MUSIC is previewed, and FOCUSED CONTROL returns after keyboard input. No evident overlap in these samples. 960×540, 1280×720 and 1920×1080 remain covered.

## Open mandatory gates

- Full nonvisual business operation with human assistive-technology testing, all intended key/device remapping, visual/hearing/cognitive/motor assistance and comfort validation remain mandatory.
- General hover tooltips and focus in other interfaces remain unverified by the new tests. Full HUD/ledger/other caption 200% readability and visual-information presentation still require dedicated development. Test motion and controller events are simulated; real mouse/gamepad, assistive hardware and Windows human playthrough remain required.
- Independent photosensitivity assessment remains mandatory; screenshot inspection does not establish photosensitivity safety.
- No public release or package promotion; retain frozen gameplay scope and HOLD.

Next: dedicated HUD and ledger readable/reflowing layout, and other menu focus/tooltips. Continue verification rather than declaring whole-game completion.
