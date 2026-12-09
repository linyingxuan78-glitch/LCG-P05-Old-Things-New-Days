# UI Implementation & Integration Framework — LCG-P05
Internal test only / RELEASE HOLD. Baseline audited: `4bda5c8785af47b78eb40240974a47a140759edf`.
This is an implementation register, not a claim of human acceptance. The baseline's four workflows completed successfully: native 48285189117, visual 48285189682, strict 48285189795, Windows 48285189642. These results do not establish coverage of every matrix cell.

## Six gates for every applicable system/event
1. System Development — reusable implementation, source and ownership identified.
2. Asset Production — original or verified licensed assets, style and provenance recorded (N/A with reason for procedural or asset-free behavior).
3. Application Mapping — named real screen and event, required/optional/N/A with rationale.
4. Game Integration — runtime call from real game state, not a demo or screenshot fixture.
5. Quality Assurance — positive and negative event tests, repeat/close/reopen, accessibility, layout, performance; retain commit and logs.
6. Final Acceptance — actual rendered and played workflow on target hardware; reviewer/date/evidence; no unresolved blocking regression.
Status vocabulary: Not Started / In Development / System Ready / Partially Applied / Fully Integrated / Tested / Accepted. Mark each gate independently; do not infer later gates from earlier ones. A CI PASS is not human acceptance. N/A is explicit and not counted as missing.

## Screen inventory and application mapping
All screens below correspond to existing constructors or independent script entry points. R=required for this project; O=optional where helpful; -=not applicable to that screen. This table specifies targets, not completion.
| Screen / actual entry | Buttons, text, panels | Icons/decor | Feedback | Motion/transition | Light/particles | Numbers | Shader |
|---|---|---|---|---|---|---|---|
| Splash / _create_splash_ui | R | R | O | R | - | - | O |
| Main menu & MORE / _create_title_ui | R | R | R | O | - | - | - |
| World HUD / _create_ui | R | R | R | O | O | R | - |
| Desk: guided, full, advanced, request / _create_desk_ui | R | R | R | O | O | R | O |
| Neighbour offer / _create_resident_offer_ui | R | R | R | O | - | R | - |
| Bargain / _create_customer_bargain_ui | R | R | R | O | - | R | - |
| Close-day confirmation / _create_day_end_confirm_ui | R | O | R | O | - | - | - |
| Daily report / _create_report_ui | R | R | R | O | O | R | - |
| Community finale / _create_community_finale_ui | R | R | R | O | O | O | - |
| Ledger, album, notices / _create_ledger_ui | R | R | R | O | - | R (ledger) | O |
| Pause / _create_pause_ui | R | O | R | O | - | - | O |
| Credits / _create_credits_ui | R | O | R | O | - | - | - |
| Settings / _create_settings_ui | R | R | R | O | - | R (values) | - |
| Keyboard / _create_keyboard_ui | R | R | R | O | - | - | - |
| New-game overwrite / _create_new_game_confirm_ui | R | O | R | O | - | - | - |
| Help, Show Me, control practice / _create_help_ui, _create_show_me_ui | R | R | R | R (demonstration) | O | O (sample only) | O |
| Tutorial and contextual guidance / _create_tutorial_ui, _create_context_action_hint, _create_picture_guides | R | R | R | O | O | - | O |
| Healthy play and reminders / scripts/healthy_play.gd | R | O | R | - | - | R (time) | - |
| Privacy and erase confirmation / scripts/privacy_safety.gd | R | O | R | - | - | - | - |
| Secondhand sorting & result / scripts/secondhand_events.gd | R | R | R | O | O | R | - |
No standalone wardrobe, RPG EXP, combat, lottery, map or inventory menu required by current scope. Do not invent such screens to fill the matrix.

## System-level audit
| System | Observed baseline evidence | Status | Remaining |
|---|---|---|---|
| Button Design | shop.gd _button, UI_BUTTON_COLORS; semantic roles in menus | Partially Applied | healthy_play/privacy separate button factories; map roles across all screens |
| Icon Design | product previews, guide icons, accessibility icons, secondhand event icons | Partially Applied | audit all icons, legibility and provenance |
| UI Panels | _panel, _center_panel, independent overlays | Partially Applied | full component consistency and real-device inspection |
| Typography | UI_FONT_* tokens, _apply_accessibility_node, report large-text fix | Partially Applied | independent label styles and dense-card exceptions |
| Decorative Elements | walnut panel surface, rounded borders, product pictures | Partially Applied | consistent themed decoration and unobstructed text |
| Visual Feedback | button states, _message, focus ring, disabled states, paid-sale feedback | Partially Applied | audit every event and negative outcome |
| UI Animation | first-sale entrance, Show Me demonstration, existing intro | Partially Applied | lifecycle, interruption and screen-specific use |
| Lighting Effects | static accent/focus colors are not glow VFX | Not Started (dedicated UI VFX) | optional bounded accent on meaningful milestones |
| Particle Effects | no dedicated UI particle implementation established in inspected source | Not Started | original bounded particles tied to selected real events |
| Transition Effects | existing intro, immediate menu changes, manual album navigation | Partially Applied | calm panel/page transitions where beneficial |
| Numerical Effects | immediate balance/status text and world-space paid-sale net amount | Partially Applied | truthful signed UI delta, no fake delayed balances |
| Shader Effects | no dedicated UI shader implementation established in inspected source | Not Started | evaluate only relevant dimming/mask; unnecessary effects may be N/A |
| Effect Pooling | existing idle-refresh optimization is not VFX pooling | Not Started | bounded reusable visual nodes and cleanup tests |
| UI VFX Manager | existing UI cue routing is audio, not a full visual manager | Not Started | centralized event dispatch, lifetime, quality and cancellation |
No system is designated Fully Integrated or Accepted solely from this audit. Prior individual automated tests remain valid within their tested scope.

## Event integration register
| ID | Actual entry / condition | Existing applied behavior | Proposed integration (not implemented) | QA must prove |
|---|---|---|---|---|
| BUY_OK | _buy_product after cash and supplier mutation | confirmation cue + notice, cash refresh | signed cost highlight in desk | failed/invalid/locked purchase: no success effect |
| STOCK_OK | _stock_from_desk after stock mutation | notice, stock sound and focus recovery | small card confirmation | wrong item/full shelf: no success effect |
| PRICE_OK | _change_price after actual price mutation | immediate value and shelf update | brief price highlight | price limit/consignment rejection: no animation |
| SALE_PAID | _complete_sale after stock reduction and net credit | real net world amount, sale cue, receipt/memory feedback | small signed UI credit + restrained optional accent | no sale/rejected offer/no stock/no payment: no reward; consignment net exact |
| FIRST_SALE | _complete_sale total_sales == 1 | _show_first_sale_feedback 6px/180ms; static comfort fallback | restrained original milestone accent | one-time, hidden/closed panel no stale motion; reduced motion static |
| KEEPSAKE | _complete_sale new discovery / featured/milestone | _show_memory_card; real discovery list | modest reveal on new discovery only | reopening album does not grant or re-trigger discovery |
| UPGRADE_OK | _buy_display_upgrade after cash and level update | achievement cue + installed decor + notice | one-shot desk accent and signed cost | insufficient funds/max level: no success effect |
| DAY_CLOSE | _finish_day; save and actual goal result | report, goal/confirm cue or local save failure | themed report reveal only on valid outcome | no duplicate ledger/reward on retry; large text retained |
| ALBUM_PAGE | _turn_keepsake_page | actual page change, notice index clamp | calm page transition | no effect on clamped no-change, no text obstruction |
| SORT_RESULT | secondhand_events.gd _choose / _retry_result_save | illustrated choices/outcomes | optional restrained result cue after verified outcome | no duplicate mutation or effect on failed/retried save |
| MODAL_OPEN/CLOSE | actual menu visibility changes | focus navigation, modal clocks, isolated HUD in desk/settings/report | optional nonblocking background dim | no input delay, stale HUD, blocked warning or orphaned effect |
Proposed features must not modify economy/save state. Avoid casino-like reward escalation, repeated flashing, intrusive animation, or animation-triggered transactions. Existing audio must be preserved. Use original procedural art or verified free licensed assets. No new purchases.

## Twenty acceptance checks (baseline audit)
Use independent statuses, not a single fabricated percentage.
| Check | Evidence / remaining |
|---|---|
| Shared components | Partial; _button/_panel/_text plus independent factories |
| All screens and subpages | Initial source inventory above; runtime walkthrough pending |
| Application matrix | Mapped in this register; verify as screens change |
| All button states | Semantic controls tested; independent overlays need review |
| Icons and typography | Partial; global and independent styles differ |
| Decorative consistency | Visual review pending all pages |
| Feedback and animation | Partial; existing first-sale and input feedback |
| Light tied to game events | Not implemented |
| Particles tied to game events | Not implemented |
| Screen transitions | Partial |
| Numerical animation | Not implemented as full UI system |
| Applicable shaders | Not implemented; scope review required |
| Pooling | Not implemented |
| VFX manager | Not implemented |
| Screen sizes | Previous automated 24-frame capture and responsive cases; device test pending |
| Repeated trigger | Existing input tests; VFX-specific repetition pending |
| Close while playing effects | Existing first-sale visibility/reset; new VFX needs explicit tests |
| Low-spec hardware | Pending physical test; do not report FPS gains from work counts |
| Comfort and effect quality | Existing large text, high contrast, reduced motion; per-effect quality pending |
| Complete real gameplay | Native/Windows automated checks passed; human end-to-end signoff pending |

## Integration rule for each future change
Record event ID, relevant screen, exact asset/source, implementation commit, positive/negative runtime tests, screenshots/logs, device/performance evidence, accessibility fallback, residual issue, and acceptance reviewer. No new effect is called Applied until the real event invokes it; no Accepted status without evidence. Keep release HOLD. Next implementation priority: reusable bounded VFX dispatcher + a single real paid-sale event with a static accessible fallback, not a standalone demo.

## Implementation increment: SALE_PAID (after baseline)
- System Development: `scripts/ui_vfx_manager.gd` implements a single reusable cash-credit slot and lifecycle (dispatch, cancel, expire, static comfort); not yet a complete VFX manager.
- Asset Production: original procedural label and existing fonts/palette; no imported art or paid assets.
- Application Mapping: world HUD reserved second row after successful paid checkout, no animation on declined, unaffordable or out-of-stock sales. Existing actual balance, notice, and audio stay intact.
- Game Integration: `_complete_sale` dispatches actual_price minus supplier settlement after existing cash mutation and refresh. No cosmetic callback writes financial or save data.
- Quality Assurance: new `_check_paid_sale_vfx` covers positive/negative cases, exact net, slot reuse, comfort, geometry, closure and expiry. Visual capture `paid_sale_credit_1280x720.png` uses the real checkout path. Results pending.
- Final Acceptance: pending actual capture inspection, target hardware and human walkthrough. This is a first integrated source implementation, not a Tested or Accepted result. Lighting, particles, page transitions and other mapped events remain outstanding.

### SALE_PAID regression review
The first integrated implementation e42f27b produced actual normal-mode Windows evidence (run 48302398338, artifact 16285181913, paid_sale_credit_1280x720.png), displaying $91 balance and +$18 net from a real checkout fixture. Strict, native and Windows gates failed; strict log reports the combined cash-slot/geometry assertion. Do not mark Tested. Consulted Godot 4.4 Label and Control docs (https://docs.godotengine.org/en/4.4/classes/class_label.html and https://docs.godotengine.org/en/4.4/classes/class_control.html): text wrapping and minimum sizes affect rectangles. This increment measures both rows after content/font changes, preserves motion margin, moves contextual hint below, splits diagnostic assertions and captures large/high-contrast checkout. New QA pending. Dedicated lighting implementation deferred until the paid-sale regression is resolved.

### FIRST_SALE lighting integration (source implementation; QA pending)
Research: Godot 4.4 StyleBoxFlat shadow_color/shadow_size and Tween lifecycle (https://docs.godotengine.org/en/4.4/classes/class_styleboxflat.html, https://docs.godotengine.org/en/4.4/classes/class_tween.html). Use local amber colored shadow on the existing first-sale card, no HDR dependency, no external art. One 0.9s decay with a persistent border until dismissal; reduced motion and high contrast use static border only. The actual successful checkout dispatches once when total_sales == 1; no standalone preview trigger. Existing audio and economy unchanged. Lifecycle cancellation on hiding or blocking menus, original style restored while preserving current contrast background. Added real-event QA and two capture assertions. Prior 65a5100 strict failure was the comfort-position assertion comparing pre-reflow coordinates; geometry assertions did not report errors in that run. Updated assertion now compares post-layout home and still requires static visible text. Pending new CI and visual inspection; not Accepted. Upgrade and keepsake lighting remain unmapped in code.

### UPGRADE_OK and KEEPSAKE lighting integration (QA pending)
Reference: Godot 4.4 custom drawing (https://docs.godotengine.org/en/4.4/tutorials/2d/custom_drawing_in_2d.html) and CanvasItem API. Original bounded procedural accents use _draw/queue_redraw and Tween, not HDR bloom. Reusable slots: upgrade sweep in the 4px reserved footer strip on the real successful display purchase; frame halo around the existing keepsake image only when a completed sale newly discovers its SKU. Both use a one-shot 0.85s animation plus 0.55s hold, or a static 1.4s line in comfort mode. No financial changes, sound additions, assets or idle processing. Cancellation on hiding and reset; no repeated discovery cue. Added negative/positive/geometry/comfort/lifecycle QA, actual upgrade capture and halo assertion in checkout capture. Await CI, visual inspection and physical-device acceptance. No Accepted claim.
