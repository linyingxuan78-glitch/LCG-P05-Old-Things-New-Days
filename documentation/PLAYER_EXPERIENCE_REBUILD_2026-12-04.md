# Old Things, New Days — first-session and repeat-day experience rebuild
Date: 2026-12-04. Target: Windows Godot 4.4.1 internal playtest, NOT commercial release.

## Player problem driving this rebuild
The project owner observed too much small English text, a crowded store catalogue, weak early fun and insufficient reasons to start the following day. This rebuild addresses actual on-screen behaviour, not just adding a design proposal. The design standard remains equal attention to gameplay, visual presentation, pacing and accessibility.

## Changes in scripts/shop.gd
1. **Simplified title**: NEW GAME / CONTINUE / OPTIONS are the first page; MORE reveals credits, how-to, play-time, safety and desktop quit. The keyboard focus helper restores the correct page when returning from secondary screens; none of the accessibility/legal entries is deleted.
2. **Quieter world HUD**: a compact three-number status, contextual help when needed, no permanent four-icon grid during a brand-new idle day, shorter purchases, placement and sale feedback. Tutorial still displays one graphic and one action. The walkthrough clock is not forced to expire while the five teaching actions are ongoing; simulated customers continue moving.
3. **Focus-first catalogue**: exactly three pictured buy cards initially, plus a large image of a find from the current page. ALL 9 restores the full nine product cards and advanced controls; FOCUS reverses it. Existing supplier quotas, prices, inventory, catalogue paging and save migration remain unchanged.
4. **Calmer scene labels**: empty shelves have no floating 0/6 EMPTY price tags. Actual stocked shelves retain price tags and items; shelf category labels are shorter.
5. **Repeat-day promise**: the end-day report previews the *real deterministic next-day featured category* and honestly describes optional opportunities, without promising any random encounter. The existing daily category demand and event rotation remain active.
6. **Remembered customers**: six appearances track visits and their own favourite product category in the save. Returning shoppers may favour those categories and greet differently, with a recognizable returning symbol. This is a lightweight behavioral differentiation, not full branching NPC storylines.
7. **Nonblocking story rewards**: first transaction, every fifth transaction, and the first featured-category sale each day can show an illustrated keepsake. It is visible for 12 seconds, replayable with F3, and accessible to manual F2 read-aloud when displayed. The story is fictional and not a mental-health treatment claim.
8. **Read-aloud consistency (previous repair)**: F2 works before modal keyboard handlers; explicit F2 on buttons reads purpose tooltips and on sliders reads label/value. Focus on hidden title controls is ignored.

## QA enhancements
- `tests/qa_v0141_ui_input.gd`: sparse main menu, focus/all product modes, next-day preview, empty shelf tags and F2 accessibility.
- `tests/qa_v0156_events_and_usability.gd`: repeat visitor memory/preferences and preserved event/negotiation tests.
- `tests/qa_v0158_visual_comfort_and_tutorial.gd`: updated title focus labels and featured keepsake duration/replay metadata.
- `tools/ci_capture_viewport_v0171.gd`: screenshots now include focus catalogue, all-nine catalogue and day-end report, **in addition to** 10 existing captured screens; workflow image verification updated accordingly.
- Native CI and screenshot CI must each pass at the **exact final source revision**. A CI pass from an older commit does not validate later changes.

## Manual visual review actually performed
The Windows screenshots from the earlier post-duplicate-fix version showed:
- the new main menu was visibly less crowded and focused on New Game, Continue and Options;
- the opening world remained visually sparse, particularly its empty shelves and floating stock text;
- high contrast + enlarged text settings were legible in the captured 1280x720 frame;
- these findings prompted reducing floating shelf text and redundant tutorial HUD panels. Newer rendered frames still need review.

## Not safe to claim as finished
- **Fun and emotional impact**: still need unfamiliar players to try opening, purchase, first sale, three consecutive days and save/load; observe whether they voluntarily continue.
- **Independent blind navigation**: local OS TTS is not a comprehensive screen reader, nor does a first-person store have a complete navigation alternative.
- **Motor access**: optional additional letter keys and lower-precision shelf interaction do not represent full control remapping or controller accessibility.
- **Audio**: curated uploads are external optional game_media sidecars; spoken English OS TTS depends on an installed OS voice; commercial redistribution/licensing records must be checked for final packaging.
- **Visual safety and comfort**: native 720p/1080p frames and settings need human review on target devices; no claim of universal comfort or seizure safety.
- **Release rights and branding**: internal playtest is not commercial rights or trademark clearance.

## Acceptance question for the next playtest
Can an unfamiliar player, without reading F1, buy a pictured item, stock a shelf, see a shopper complete a sale, understand the day-end preview and choose to open another day? Test with audio muted, with bigger text, keyboard-only as feasible, and with different player abilities. If the core answer is no, do not publish even if 23 engine suites pass.
