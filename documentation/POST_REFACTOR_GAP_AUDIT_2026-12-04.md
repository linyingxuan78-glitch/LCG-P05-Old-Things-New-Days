# Old Things, New Days — post-refactor gap audit and fixes
Date: 2026-12-04
Scope: main source and existing internal QA. This is not a public-release acceptance or accessibility certification.

## What was verified from actual source
The previously described changes are present in `scripts/shop.gd`: reduced default catalogue clutter, tutorial hints, 11 pictogram settings, 7 alternate keyboard actions, local English system TTS, no-countdown relaxed days, shopper dialogue hooks, sale memory cards, short daily reports, and customer animation verification. Existing project description is broadly supported by the source, but source presence is NOT equivalent to accessible user experience.

## Defects fixed in this follow-up
1. **F2 read-aloud lost in modal UI.** Previously, `_unhandled_input` returned early for the keyboard-shortcuts screen, confirmations, Help, bargaining and other modals before reaching the F2 branch. Now F2 is processed at the top by `_handle_read_aloud_hotkey`, so it can be used within these screens. Regression added to `tests/qa_v0141_ui_input.gd`.
2. **F2 read-aloud omitted the meaning of buttons.** Explicit F2 now reads the button label AND tooltip purpose. Automatic focus speech remains short to reduce auditory overload.
3. **F2 read-aloud omitted volume controls.** All four audio `HSlider` widgets now have meaningful labels/tooltips, and explicit F2 reads the current slider percentage and arrow-key instruction. Regression added to the same native QA.

All three changes need *fresh Windows QA at the last commit*, plus an actual Windows audio and keyboard check. Existing old runs do not validate new commits.

## Important unresolved release gates (not misrepresented as completed)
| Priority | Gap | Required validation / implementation |
|---|---|---|
| P0 | Nonvisual independent play is not supported | Complete spoken navigation for all menus, 3D item identification, shelving, prices, shop state, direction and movement, not just F2 on buttons |
| P0 | Full remapping does not exist | Provide complete keyboard/mouse/controller alternatives, one-hand and low-precision mode, UI focus trapping and Escape routes |
| P0 | Uploaded voice files are not automatically included in a Windows EXE | Check actual source and redistribution license, place curated assets via `game_media` or build pipeline, test voice matching, subtitle and mute |
| P0 | Real-time FPS view may cause motion/vestibular discomfort | Test camera sensitivity, FOV, no camera bob, frame pacing, user-controlled camera, accessibility alternatives |
| P0 | Claims of accessibility to all groups are unproven | Consent-based playtesting with people who have relevant lived experience and varying levels of ability |
| P1 | High contrast/font scaling may not cover world-space Label3D and 720p layouts | Inspect and test at 720p/1080p, UI scaled, with longest legal/credits strings and larger text |
| P1 | Sale memory card and business game loop are not evidenced as fun | Observe first-time players over multiple days: comprehension, engagement, repeated actions, boredom signals |
| P1 | Human animation naturalness not established | Review full walk, idle, inspect, checkout and exit renders from six models, visual clipping and synchrony |
| P1 | Optional TTS depends on installed English OS voice | Provide visible offline availability feedback; check no voice, mute, TTS interruption and language handling |
| P1 | Audio/haptics and visually conveyed alerts may be inconsistent | Verify entry, request, sale, missed sale, timer and end-of-day information without sound and without color |
| P2 | Nonmandatory story scenes and content previews | Allow replay and skip of optional story, preserve earned progress, review sudden sounds and potentially upsetting story beats |

## Full source-and-playtest acceptance
A new passing native CI run confirms engine behavior only, not subjective fun, real device visuals/audio, or full disability coverage. For commercial launch: packaging/provenance audit, release rights, manual 720p and 1080p playtest, input-device and assistive-tech tests, informed tester feedback, and a coherent store loop must all be reviewed separately.

## Relevant prior design references
- Xbox Accessibility Guidelines: https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines
- Game Accessibility Guidelines: https://gameaccessibilityguidelines.com
- Godot 4.4 native TTS: https://docs.godotengine.org/en/4.4/tutorials/audio/text_to_speech.html
