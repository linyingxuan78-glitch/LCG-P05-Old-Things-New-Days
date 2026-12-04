# Old Things, New Days — accessibility/game-feel implementation and remaining release gates
Date: 2026-12-04. Platform: Godot 4.4.1 Windows. Scope: **internal playtest**, not certified accessible or commercially cleared.

## Source evidence and principles
- Xbox Accessibility Guidelines (official): https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines
  - XAG 101 text display, 102 contrast, 103 audio+visual alternatives, 107 input, 109 objective clarity.
- Game Accessibility Guidelines (industry guidance): https://gameaccessibilityguidelines.com/ensure-no-essential-information-especially-instructions-is-conveyed-by-text-alone-reinforce-with-visuals-and-or-speech/
- Simple language and dyslexia-friendly presentation: https://gameaccessibilityguidelines.com/use-simple-clear-language/
- Godot 4.4 native TTS uses installed OS voices; no OS voice means no speech: https://docs.godotengine.org/en/4.4/tutorials/audio/text_to_speech.html
- These are design and API references, not clinical treatment evidence or a substitute for actual players with disabilities.

## Concrete source changes
1. Reuse existing 16 named colors in shop UI and world. Do NOT interpret pastel colors as medically therapeutic or rely on color alone for affordances.
2. Picture-forward 3x3 product cards with contextual buttons. BUY is shown; STOCK appears when carrying the matching product; advanced price/3-pack controls are hidden behind MORE except when the tutorial explicitly teaches pricing. The buttons still exist and keep their original shop accounting behavior.
3. Tutorial is optional, illustrated, one action at a time; shop counter has stationary wayfinding marker, and first item is highlighted for buying/price instruction. Optional HEAR STEP uses OS English voice.
4. Eleven original, vector-pictogram SVGs for settings. Every icon is registered with exact SHA-256, creator provenance and permitted project ownership; rights validator and embedded FBX audit were updated to check all 153 media records and the original seven FBX embedded textures.
5. Opt-in READ ALOUD control; keyboard F2 reads focused controls; shopper arrivals, help requests and thank-you may use an installed local OS English voice when enabled. Captions and image cues remain. **Not** full screen-reader support, human voice-acting, or guaranteed TTS availability.
6. Relaxed day turns off the forced clock and permits manual close, without eliminating optional economy; saved to user preferences.
7. Alternate keyboard shortcut panel (additional keys only) supports movement, interact, desk and end-day; shows actions as short text plus original key icon and validates A-Z, duplicate binds and reserved keys. **Not** complete remapping of mouse camera/joystick/UI controls.
8. First sale has a legible nonflashing celebration; every first and fifth sale gives a product-picture keepsake with a short fictional category-associated caption, no forced reading modal. Existing sales sound retained.
9. Day-end summary reduced to essential sales/visitors/revenue/cost/net/bonus and illustrative symbols; original detailed metrics stay in Ledger. Existing legal/credits panels retain complete required text.
10. Character runtime QA expanded from three to six verified GLB humanoids and tests that imported walk can start. This is not visually verified animation naturalness.

## Verification and remaining risks
- Godot native tests run in real Windows workflow, not just static snapshots. Exact run IDs and findings should be referenced in the build log, rather than assumed passing.
- Need physical audio and native screen tests: OS voice presence / actual sound, mute and headphones, 720p/1080p, 112% large text clipping, high contrast, mouse movement, movement animation and transaction state across relaunch.
- Need real testers including motor, hearing, low vision, low literacy/cognitive differences where practical, with opt-in and consent. Do not announce universal accessibility certification. In particular, full vision-free navigation is not supported yet.
- No therapeutic claims for anxiety, PTSD, depression or neurodevelopmental conditions.
- Public release is on hold pending rights/name/QA and player experience review.

## Asset gaps (not a shopping order)
The existing project already includes 27 merchandise renders, six humanoids, music loops and original UI pictograms. What is still materially missing for a *polished* shop:
- **Customer VO**: 4–6 brief, original English lines per major shopper persona (arrival, request, price question, approval, departure). Deliver mono/stereo WAV 44.1 or 48 kHz; exact usage rights allowing redistribution in paid Windows games; keep captions. Without original acting, OS TTS is a limited optional fallback.
- **Distinct in-shop ambience**: quiet room tone and entry/checkout texture; avoid loud random stingers. Current audio includes generic click, bell, footsteps and sale sounds but little shop personality.
- **Additional character gestures**: short wave, inspect item, delighted reaction and thanks, compatible with the imported GLB rigs. Current walk/idle/pick-up/emote clips exist, but animation quality requires rendered inspection.
- **Story illustrations**: small original keepsake postcard art for a few memorably different used objects, not twenty-seven new product meshes. Existing previews suffice as placeholders.
- **UI font**: legally distributable, legible face with clear character shapes; must explicitly verify license and layout before adding font files. Do NOT blindly import bundled third-party TTFs.

No unsupported claims of a universally accepted palette/font/audio level. Any user-supplied material needs evidence of its license, original download source and no forbidden redistribution restrictions, then inclusion in the SHA-256 provenance ledger before build.
