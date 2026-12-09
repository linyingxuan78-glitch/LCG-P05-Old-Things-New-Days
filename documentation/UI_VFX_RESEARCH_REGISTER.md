# Research-Based UI & VFX Development Register
Research date: 2026-12-09. Scope: LCG-P05, Godot 4.4.1 GL Compatibility. This is a source register, not a certification, an expert consultation, a claim that videos were watched in full, or evidence of completed game integration.

## Source selection
Prefer engine 4.4 documentation for implementation, university teaching materials for foundations, and developer demonstrations for techniques. Books are identified from public publisher descriptions and contents; no purchased or inaccessible chapters are claimed as read. Tutorials targeting other engines or older/newer Godot versions are conceptual references only until verified against the 4.4 API and actual Compatibility rendering. No external code/assets imported in this research increment.

## Academic and professional foundations
- NYU Game Center, UI/UX For Games: https://gamecenter.nyu.edu/courses/uiux-for-games/ — course overview, design/UX framing.
- SUTD, 50.033 Foundations of Game Design and Development: https://www.sutd.edu.sg/course/50-033-foundations-of-game-design-and-development — architecture, interfaces, graphics, prototyping, playtesting. Course overview; Unity examples are not Godot code.
- Stanford CS148 lecture index: https://web.stanford.edu/class/cs148/lectures.html — shader and lighting foundations; individual lecture materials not yet reviewed.
- UBC CPSC314: https://sensorimotor.cs.ubc.ca/courses/cpsc-314/ — programmable graphics pipeline, GLSL and vertex/fragment shaders.
- Simon Brewer, The Pocket Mentor for Video Game UX UI, Routledge: https://www.routledge.com/the-pocket-mentor-for-video-game-ux-ui/brewer/p/book/9781032433974 — publisher listing identifies author as principal UI/UX designer at Supermassive Games. Book not purchased/read in full.
- Steve Swink, Game Feel, Morgan Kaufmann: https://www.sciencedirect.com/book/monograph/9780123743282/game-feel — feedback, perception and sensory polish; publisher description only.
- Robert Nystrom, Game Programming Patterns: https://dokk.org/library/game_programming_patterns_2021_Nystrom — Observer, Event Queue, Object Pool; author-site direct chapter fetch unavailable in this research pass. Avoid unnecessary global event bus or indiscriminate pooling.
- Chris Bradfield, Godot 4 Game Development Projects, 2nd ed., Packt (2023): https://www.packtpub.com/en-us/product/godot-4-game-development-projects-9781804610404 — practical game implementation, original code examples at https://github.com/PacktPublishing/Godot-4-Game-Development-Projects-Second-Edition ; 4.0 baseline, verify compatibility and individual license before reuse.

## Developer instruction and demonstrations
- Riot Games Art Education series: https://www.riotgames.com/en/artedu/the-videos — episodes 5 Technical Art, 7 Visual Effects, 8 Sound Design, 9 User Interface Design. Professional production principles, not engine-specific code.
- GDC Visual Effects Bootcamp: Artistic Principles of VFX: https://www.gdcvault.com/play/1023943/Visual-Effects-Bootcamp-Artistic-Principles — public listing describes Riot/Blizzard case studies; video access/full content not verified.
- GDC 2025, Guido Rosso and Luigi Rosso, How to Design and Build Production-Ready Game UI: https://gdcvault.com/play/1035353/How-to-Design-and-Build — sponsored Rive demonstration; design integration reference, not a recommendation to add Rive dependency.
- ThinkWithGames, Outline and Blur Shaders Tutorial — Godot 4: https://www.youtube.com/watch?v=LZwCtVmVDlE ; accompanying MIT-listed demo https://godotengine.org/asset-library/asset/2366 . Candidate technique for local glow; independently verify actual source/license and test in 4.4.1.
- Freya Holmér, Shaders for Game Devs Part 1: https://www.youtube.com/watch?v=kfM-yu0iQBk ; Part 2: https://www.youtube.com/watch?v=mL8U8tIiRRg . Shader math, UVs, blending, masking and SDFs. Not direct Godot code.
- GDQuest, Your First Shader from ZERO in Godot 4: https://www.gdquest.com/library/first_shader_godot4_portal/ — practical shader fundamentals; search listing available, full page fetch failed in this research pass.
- GDQuest, Best practices with Godot signals: https://www.gdquest.com/library/signals_good_practices/ — event-driven coupling, updated for Godot 4.
- Godot UI animation tutorial: https://www.youtube.com/watch?v=JVDRAAny8Xk — Godot 4.4 reusable control animation demonstration; creator claims and full implementation not independently reviewed.
- Particle Systems in Godot, Part 1: https://www.youtube.com/watch?v=yKoGuBGZatY — practical introduction to 2D particles; full video not reviewed.

## Version-pinned implementation map
| Work package | Primary reference | Project implementation and evidence requirement |
|---|---|---|
| Core UI/layout | https://docs.godotengine.org/en/4.4/tutorials/ui/gui_containers.html ; https://docs.godotengine.org/en/4.4/classes/class_control.html | audit all screen families; containers/anchors where appropriate; do not blindly convert measured dense layouts |
| VFX manager & event binding | GDQuest signals guide; Nystrom Observer/Event Queue | presentation-only payload from successful domain events; no balance/save mutation in VFX; cancel on close; no replay on refresh |
| Lighting / glow | https://docs.godotengine.org/en/4.4/tutorials/shaders/shader_reference/canvas_item_shader.html ; https://docs.godotengine.org/en/4.4/tutorials/3d/environment_and_post_processing.html ; https://docs.godotengine.org/en/4.4/classes/class_projectsettings.html | local CanvasItem effect; 2D HDR setting has no effect with Compatibility; don't switch renderer or rely on Forward+ HDR bloom; test alpha, borders, contrast and real screenshots |
| Particles | https://docs.godotengine.org/en/4.4/tutorials/2d/particle_systems_2d.html ; https://docs.godotengine.org/en/4.4/classes/class_gpuparticles2d.html | one-shot, bounded count, actual amount allocation (amount_ratio alone does not reduce allocated particle work); verify CPU/GPU particle choice on current renderer and device |
| Motion / transitions | https://docs.godotengine.org/en/4.4/classes/class_tween.html ; https://docs.godotengine.org/en/4.4/tutorials/animation/introduction.html | Tween for runtime values; AnimationPlayer where authored timeline appropriate; prevent competing animations on same property, stable hitboxes, interruptible, no input delay |
| Numerical effects | Godot 4.4 Tween and game-event payload | actual balance updates immediately, cosmetic delta reflects committed net, no fabricated reward or count on rejected sale |
| Shader effects | Godot 4.4 CanvasItem shaders; UBC/Stanford; Holmér | limited rect, explicit uniforms and cancellation rather than perpetual TIME-driven animation; no full-screen blur without measurements |
| Themed library | Riot episode 7/9 and GDC VFX Bootcamp | original walnut/paper/warm-gold visual language; clarity before decoration; avoid copying game artwork |
| Audio sync | Riot episode 8; existing UI cue routing | one visual event and existing semantic audio where applicable; do not add duplicate cues or modify accepted audio unnecessarily |
| Object pooling & profiling | Nystrom Object Pool; https://docs.godotengine.org/en/4.4/tutorials/scripting/debug/the_profiler.html ; https://docs.godotengine.org/en/4.4/tutorials/performance/general_optimization.html | bounded reusable nodes, reset on reuse, no idle per-frame work, compare measured frame time/node counts/memory under same resolution and workload; no invented FPS gain |
| Accessibility and quality | https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117 ; https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/102 ; https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/112 | static equivalent under reduced motion; contrast and focus; no repeated flashes, motion behind reading text, misleading feedback; quality tiers verified by tests |
| Final integration acceptance | existing UI_IMPLEMENTATION_INTEGRATION_MATRIX.md; SUTD prototyping/playtest approach | actual game entry, positive/negative, repeated triggering, closure, no lost text/input, CI, real images, hardware and human walkthrough; no certification claim |

## Required research gate before implementation
For each applicable work package, record the specific source section or demonstration, technique learned, version/API/renderer compatibility, original adaptation and license decision, mapped game events and expected result, accessibility fallback, test and visual/performance evidence, unresolved risks. Public abstracts and video descriptions are discovery evidence only, not proof of following a whole tutorial. Investigate missing details before implementation; do not substitute invented expert advice. No new purchase or paid asset without user approval.

## Immediate lighting increment (proposal, not implemented)
Start with localized non-flashing warm outline/accent on first paid-sale milestone. Compare shader or layered alpha gradient against existing static border; maintain readable text and stable geometry. Then map upgrade and new keepsake discovery separately to true state transitions. Validate reduced-motion and high-contrast static alternatives, hidden/closed/reopened panels, repeat events, 720p/1080p/small windows and measured cost. Keep release HOLD until existing and new acceptance gates pass.

## Featured discovery sparkle — implementation increment
- Godot 4.4 Custom drawing in 2D: https://docs.godotengine.org/en/4.4/tutorials/2d/custom_drawing_in_2d.html (queue_redraw on state change; antialiased draw_line). Reuse the existing CanvasItem halo and its tween in Compatibility, without new shaders, textures or nodes.
- Xbox XAG 117: https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/117 — retain a static alternative, no repeated flash or text movement. Four fixed frame-edge stars, one 0.85-second transition, 0.55-second hold; high contrast/reduced motion uses steady white shapes.
- Trigger only the first featured sale of the day if it is also a new keepsake. Existing TODAY'S FIND text remains; no new rarity, currency, reward, RNG or save format. Clear the shared slot before a different memory card is displayed. Original drawing, no imported art or code.
- Regression: ordinary sale, declined featured sale, successful featured discovery, comfort switch, repeated sale, reuse, and geometry. Actual CI/visual and hardware measurements pending; no performance improvement claimed.

## Recommendation border — implementation increment
- Existing version-pinned Godot 4.4 CanvasItem custom drawing and Tween references, plus XAG 117 static alternatives: two thin, bounded moving edge segments, a static white outline in comfort settings, no flash or repeating loop. Reuse one Control, reparent only to the selected existing card, which draws below sibling labels and actions. Original geometry, no external assets.
- Select first visible purchasable featured product on the current page, once per page per in-memory business day. Existing featured marker, tooltip, price, and focus cues are preserved; tutorial, customer assistance and stocking take priority. No change to recommendation/demand mechanics or save format. Cancel on context change, modal, closure, and reset.
- Regression covers unaffordable items, real eligible card selection, bounded geometry, input transparency, refresh/reopen suppression, comfort mode, and stocking priority. Actual CI, screenshot review, and device measurements pending.
