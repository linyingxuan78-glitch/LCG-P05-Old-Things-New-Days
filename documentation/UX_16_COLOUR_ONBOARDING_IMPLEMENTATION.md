# Little Cozy Games — Old Things, New Days — 16-colour and onboarding implementation
Date: 2026-12-04. Scope: internal Windows playtest, not public retail release.

## Why this revision exists
The user tested the original game and judged the UI to be too text-heavy, school-slides-like and insufficiently expressive. After reviewing four attached recordings of Hay Day, Animal Restaurant and Good Pizza, Great Pizza (including the developer's tutorial video), they requested a minimum of 10 and preferably ~16 different colors, graphic-first interaction, illustrated store cards, and more human customers.

## 16 intentional HEX colours, defined in scripts/shop.gd
0 Vanilla #FFF8E7 — light UI text, pale accents
1 Peach #FFD1C1 — catalogue category card
2 Coral #FF9F8A — decor accent
3 Honey #E8B44F — highlight and navigation accent
4 Terracotta #CC7357 — welcome mat
5 Caramel #C68E55 — card borders
6 Sage #9BBF91 — trees, ambient greenery and wall accents
7 Sky #A9D5DE — world sky
8 Cocoa #633D2B — text on pale cards and speech outlines
9 Apricot #F4D8A8 — illustrated catalogue category
10 Rose #F3B6B8 — accent and catalogue category
11 Oat #DFCEA8 — furniture category
12 Lavender #B9B5DF — accent and collectible category
13 Sunshine #FFD96D — first action pointer, highlights and HUD feedback
14 Mint #B6D6B9 — book/home category card
15 Mauve #D7A5C9 — wall accents

Rich colors belong to products, accents and feedback; pastel surfaces with dark text avoid making a simple shop inaccessible or visually noisy.

## Changes shipped to source
- Nine spreadsheet-like store desk rows become nine illustrated three-column, three-row product cards, colored by category. Each retains its existing purchase, place, +/- selling price and three-pack behavior. Original 27 products still page in threes and no save format changes.
- HUD message and hint panels are smaller, with much less English text.
- The optional five-step tutorial is smaller and shows one action at a time; first visit shows a large static, billboarded “▼ TAB” pointer above the store counter. Built-in pictogram grid is hidden while the first-session tutorial is running to reduce redundant clutter.
- Reduced motion setting, optional tutorial skip, separate audio settings and F1 help are preserved.
- Six existing humanoid low-poly shopper appearance models are retained. In-world short speech bubbles now show greeting, buying, requesting help and leaving. This is **visual dialogue only**, not recorded or synthetic voice.
- The four pre-existing, separately licensed tracks continue serving main-menu and rotating-day ambient music.
- F1 Quick Start newline escapes corrected to actual line breaks.

## Acceptance coverage
The Windows Actions pipeline includes Godot 4.4.1 source import, main scene startup, 23 engine-native acceptance scripts, standalone EXE build and source-free EXE startup. tests/qa_v0141_ui_input.gd now verifies 16 unique colors, all nine picture cards and actions, and the world-space tutorial arrow.

### Known limits / next manual gates
- Game experience and beauty cannot be certified from a code-only test. On a real Windows screen test 1280×720 and 1920×1080, especially card legibility and button crowding; test buying/stocking/pricing with a first-time player.
- Onboarding must be observed moving into and out of the shop UI; specifically check world arrow and overlap with scenery.
- Customer dialogue is visual text, not a speech soundtrack. Recording or generating voice actors is a separate scope with sound licensing, subtitle/accessibility and voice-volume controls.
- Human customer animation is still dependent on which glTF animations imported; detailed movement inspection required.
- Existing UI retains English labels. Full localisation needs a separate translation and QA effort.
- In-world colors are intentionally used selectively rather than turning everything into saturated candy colors.
- Current Linux native graphics CI has known graphical import extension issues; the Windows platform is the validated target.
- Internal build only. This does not complete all rights, trademark or public release checks.
