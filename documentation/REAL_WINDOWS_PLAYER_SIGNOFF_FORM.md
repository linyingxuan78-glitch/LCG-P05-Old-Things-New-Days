# LCG-P05 — Real Windows Player Acceptance Form (unverified until filled)
Updated 2026-12-29 for verified artifact 18110363489. For the current **INTERNAL TEST ONLY** ZIP. This is **not** a retail release authorization.

## Build identity and evidence
- Tested ZIP filename: LCG-P05_INTERNAL_TEST_ONLY_2026-12-29.zip (confirm actual file)
- Download origin / link: https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/50573154372/artifacts/18110363489
- SHA-256 of ZIP: fbe4667353afaf29d3c48c3b4bac964d9e10eea92c1555ef6c292738b85ba2b8
- Actual Windows version:
- CPU / GPU / RAM:
- Display size and Windows scaling:
- Tester/date:
- Test evidence folder (screenshots / 1–3 short recordings):
- Did Windows Defender or antivirus warn? Describe exactly:
- Crash/error log path and contents if any:

**How to complete:** Use the exact verified 2026-12-29 internal ZIP above, not the older Drive version. Extract it to an ordinary local folder, not inside a source-code directory. Do not use important existing saves. Enter PASS, FAIL or NOT TESTED for every row; only PASS if physically observed. Never mark PASS on the basis of CI or AI text alone.

| ID | Real actions / objective acceptance | Result (PASS/FAIL/NOT TESTED) | Screenshot or notes |
|---|---|---|---|
| W01 | Start the EXE by double-clicking after extracting; menu and 3D room appear with no crash | NOT TESTED | |
| W02 | At 1280x720 and 1920x1080 inspect menus, events, labels and shelves; no clipped essential UI; note FPS and GPU used | NOT TESTED | |
| W03 | Walk, turn camera, interact and close/open UI with keyboard and mouse; test Esc, Tab, Shift+Tab and F1 | NOT TESTED | |
| W04 | Complete sourcing, shelving, pricing and sale; interact with all nine display sections; verify economy values respond | NOT TESTED | |
| W05 | Observe customer navigation and idle/walk/reach/reject animations; record any stuck NPC, clipping or invisible item | NOT TESTED | |
| W06 | Listen through headphones or speakers to music, steps, clicks and trade sound; adjust music/effects/master volume, mute/unmute | NOT TESTED | |
| W07 | With Windows English speech voice available, activate optional event read-aloud and assess intelligibility; then test voice unavailable case without blocking play | NOT TESTED | |
| W08 | Make a test save, fully exit, reopen and compare day/cash/stock/prices/event outcome; test normal X and Alt+F4 exit | NOT TESTED | |
| W09 | Try the seven optional event types when naturally available; inspect image-first understanding and confirm choices cannot be repeatedly rewarded | NOT TESTED | |
| W10 | Complete a longer normal session and restart; record stuttering, crash, lost progress, camera nausea or disruptive flashing | NOT TESTED | |
| W11 | Ask a voluntary tester with limited reading fluency to try the pictogram-driven event with appropriate supervision when needed; no claim of universal accessibility | NOT TESTED | |
| W12 | Confirm visual art, credits, third-party notices, studio name and final store screenshots match actual game and approved asset ledger | NOT TESTED | |

## Defect recording
For any FAIL record: test ID; steps to reproduce; expected result; actual result; frequency; screenshot/video; severity; machine specs. Severity **BLOCKER** = cannot start, play or reliably save; **HIGH** = severe control, audio, display or progression problem; **MEDIUM/LOW** = manageable visual/usability issue. Retest the exact fix and rerun automated regression before changing status.

## Free public release gates (separate from local testing)
- [ ] W01–W10 and W12 complete without unresolved BLOCKER/HIGH defects; W11 has appropriate evidence before claiming low-literacy accessibility.
- [ ] Performance and minimum specs supported by real GPU measurements, not Basic Render Driver CI numbers.
- [ ] Rights ledger covers every shipped asset; final title and studio name cleared for target markets (manual/legal verification).
- [ ] Eligible publisher account, age/guardian consent where required, and platform obligations verified; no payments enabled.
- [ ] Accurate free store page, support contact, content/age and AI-use disclosure, and accessibility limitations reviewed.
- [ ] Final retail ZIP built from the **same reviewed commit**; no INTERNAL TEST ONLY markers; hash and smoke-check retail upload.
- [ ] Release owner gives explicit approval before any paid listing or public publishing.

## Current sign-off
Real Windows test: **NOT TESTED**. Rights/name/store eligibility: **NOT COMPLETE**. Release ready: **NO**.
Latest source commit observed at preparation: `8ce982c1207dd4585ccf62e3620d55db0b01fbf7`.
Windows validation workflow 45153165346: successful. Separately, native QA workflow 45153075961 failed on an earlier commit: do not misrepresent all historical workflows as PASS. These results are CI only, not real-player sign-off.

## Focused final UX / accessibility and clothing acceptance (2026-12-29)
Use the exact subsequent verified build identity, not an unverified replacement. See FINAL_PLAYER_EXPERIENCE_AUDIT_2026-12-29.md. Record PASS/FAIL/NOT TESTED and evidence; these are additions to W01–W12, not replacements or a lowered gate.
| ID | Task | Result | Evidence |
|---|---|---|---|
| UX01 | Fresh player finds Settings, chooses comfort options, starts/optionally skips or replays tutorial, completes first sale without developer coaching. Record confusing steps. | NOT TESTED | |
| UX02 | At normal and large text / high contrast inspect title, catalog, price tags, shelf/stockroom signage, customer requests, checkout, restoration, ledger, event, decoration and day-end; essential content legible and reachable. | NOT TESTED | |
| UX03 | Keyboard/mouse and supported controller across settings, menus and world; cancel/back, focus return, remap/presets, optional speech and silent alternative. Note unsupported input paths. | NOT TESTED | |
| UX04 | Sell three actual folded bundles, empty rail remains, buy into reserve (rail remains empty), refill (one sample returns), quit/continue, verify suitcase unaffected and no duplicate stock. Mannequin remains decorative. | NOT TESTED | |
| UX05 | Try relaxed day, repair/inspection, customer aid and ordinary sale, optional events, theme preview/cancel/apply; no time-pressure or currency loss from ordinary accessibility settings; assess clear feedback, freedom and pacing. | NOT TESTED | |
| UX06 | Review one ordinary day and transitions under normal/comfort, actual sound and OS TTS availability, potential flashing/visual discomfort; do not use sensitive players as safety detectors. Specialist photosensitivity assessment separate. | NOT TESTED | |
| UX07 | Ask voluntary players, including relevant disabled players where feasible and appropriate consent, what they could complete, what confused them, what was satisfying and repetitive; avoid leading questions. Report actual limits, not universal fun or accessibility. | NOT TESTED | |

Additional UX03 check (new candidate only): with picture guides off, use F2 to read the actual current shelf, quantity and price/range, counter, stockroom and finish station; when carrying, verify matching-shelf or desk Stock alternative. Test installed English OS voice and no-voice fallback separately. Verify read-only action. This does not certify independent nonvisual navigation. Existing UX01–UX07 and AG gates remain mandatory.


## Mandatory visual experience extension
Complete V01–V06 in [VISUAL_EXPERIENCE_GUIDELINES_AUDIT_2026-12-29.md](VISUAL_EXPERIENCE_GUIDELINES_AUDIT_2026-12-29.md) in addition to W/UX/AG. V01–V06 are all NOT TESTED by a real player. Verify focused stock/asking-price text with compact HUD and pictures disabled; ensure the new desk header targets remain separate in both typefaces, both font sizes, and both Community Day / Replay Finale states. CI is evidence for functionality, not human visual acceptance. Retain photosensitivity specialist/validated assessment, actual 200% text reflow, complete remapping and independent nonvisual operation as unresolved requirements. Do not mark them PASS just because a partial aid is present. Use the exact later candidate hash and never equate an old internal package with the new fix.
