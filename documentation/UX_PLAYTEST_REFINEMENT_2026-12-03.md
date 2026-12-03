# Old Things, New Days — player UX repair and Windows QA, 2026-12-03

## Original playtest observation (user's own feedback)
Player found the game too similar to text-heavy presentation slides, with nine compact buy/stock rows, a lengthy F1 manual, too much English UI, muted/cold teal atmosphere, missing welcoming music from the title, and lack of tactile button feedback. This is qualitative playtest feedback, not proof of a code crash.

## Technical observations (source inspection)
- The prior _show_title() explicitly called audio_music.stop(), leaving the title silent.
- Four music cues were already present under assets/audio/, but earlier game code only referenced Swinging Sweet.ogg.
- Prior music mix multiplier was 0.28 on top of Music and Master sliders; the audio was loaded and tested but hardware loudness was not certified.
- The store desk displays nine inventory entries each with buttons; dense text and instructions were authored directly in shop.gd.
- The project already includes an optional brand-logo splash; this pass does not invent a story cutscene.

## Implemented: first-pass targeted UX repair
- Four original in-project music cues are selected across business days; title restores a gentle soundtrack instead of stopping it.
- Audio is suppressed only for QA/headless display-server execution to avoid CI process-shutdown failures, not on a physical Windows desktop.
- Master/Music sliders remain functional and the music gain was raised moderately.
- HUD, desk item text, five context tutorial instructions and F1 reference help were shortened substantially, retaining in-situ action cues and contextual tooltips.
- Primary panels/buttons now favor warm walnut/terracotta accents rather than the previous teal; button hover/focus visually lifts, button down produces a click, and reduced-motion settings suppress lift.
- Existing 1.8-second logo ident and five functional action events remain; no forced extra introduction or new copyrighted music was added.

## External developer principles reviewed
- Roblox Creator Hub, Onboarding Techniques (contextual teaching, practice near time of need): https://create.roblox.com/docs/production/game-design/onboarding-techniques
- Celia Hodent, The Gamer's Brain Part 2 (active onboarding and the cost of dense tutorials): https://celiahodent.com/gamers-brain-ux-onboarding/
- GDC video, Celia Hodent onboarding: https://www.youtube.com/watch?v=Paf6B1jleCo
- GDC Vault, Juice It or Lose It (game feel through responsive audiovisual feedback): https://www.gdcvault.com/play/1016487/Jui
- GDC 2025 UI sound design presentation: https://www.youtube.com/watch?v=13jP9am-MK8

## Real Windows QA outcome, exact new source build
- Source HEAD game/test commit: f32588453041893612b305cad992898a1bc1e9b4
- GitHub Actions Windows source verification and gated export: https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/47136844535 — SUCCESS.
- Native Godot 4.4.1 tests: 23/23 PASS, including amended qa_v0147_assets_and_audio testing all four audio cues, correct daily cue selection, title cue and headless silence.
- Self-contained Windows exe startup outside the source folder: PASS.
- EXE: 108,024,352 bytes, SHA256 3d2277adf59ce2b742178af55bf0443146a0486191655ed5a5342934a3c0f0a5.
- Windows visual screenshot workflow on prior source UI change succeeded: https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/47135955662 ; does not establish screenshot review on the later QA-only changes.

## Important limitations, manual tests remaining
- These tests DO NOT prove that a human hears the game at an appropriate volume on Windows speakers, finds the new shop interface engaging, or that every screen remains legible with large-text and 720p.
- Verify first title music actually audible and pleasant, each store day cue transition, sound effects not doubled after buy/stock, button hover/focus scale and click, F1 text no longer clipped, and new player can buy > stock > sell without needing to read long help.
- Verify persistent save after full quit/relaunch, a normal customer route and transaction, and all controls on the player's actual Windows machine.
- Linux Xvfb import diagnostic has historically been affected by graphics extension errors; Windows is the tested target platform.
- Internal playtest only. No public storefront sale or legal rights clearance implied.
