# Nonvisual reserve catalogue audit — 2026-12-30

## Prior increment: confirmed
The previous HUD test-only revision aec105b49a52cd5b67e962df02e308cec013fce1 completed both target native workflows: Windows 52657016068 and Linux 52657016096, 24/24 suites each; downloaded native archives passed CRC, import and startup clean. Both printed the same artificial-metrics result: one complete line, panel 660x118 at (16,584) and route 636x34 at (13,78). The corrected production source df2a6e19 also completed W3, MAT and input visual workflows. These are automated results, not a physical playtest.

## New implementation
- The reserve catalogue previously replaced full named product tooltips with generic BUY IN / STORE / REFILL descriptions. A focused read or F2 could omit the selected SKU, price and reserve quantity.
- Reuse a shared named item detail including actual supplier price, paid reserve count, units on sale, shared capacity and next unit or base asking price.
- F7 reports the exact reserve move readiness per SKU: store paid held item; storage full; other item held; no paid reserve; shared display full; eligible refill.
- After a successful reserve transaction, rebuild focus links and prefer the same SKU's valid STORE/REFILL or BUY IN; if neither is possible, focus the reserve catalogue header. Switching into reserve with a paid held item reveals its page and focuses STORE if eligible.
- No inventory transaction, capacity, billing, save schema, visual card layout, furniture or product scope changed.

## Verification
Local RED: Godot 4.8 extracted original tooltip assignments and actual accessible button reader, with fixture inventory and real Button controls: 7 failures (six missing named item/price/reserve, one incorrect blocked move explanation).
Local GREEN: identical checks using revised production helpers: 0 failures.
Target native tests added to v0.14 suite: actual keyboard focus activation, controller use, F2/F7, reserve purchase/refill, carried-item STORE from another page, no duplicate debit, same-product focus, save payload restoration. Existing 200% desk test now checks reserve focus transitions. Target Godot 4.4.1 native checks passed on Windows and Linux, both 24/24; these do not constitute a human blind-player test.

## Release gate
HOLD. Full nonvisual operation, physical input and assistive technology coverage, independent photosensitivity assessment and physical Windows playtest remain required. No release promotion.

## Target evidence — commit `2fb027d85f4486407ccc26cc8d233358de36b551`
- Extended local checks: no paid reserve, shared shelf full, backroom full, second SKU identity, tutorial block; 5/5 pass.
- Linux run 52660311324, archive 18201924273, SHA-256 `2c54bf25fd1a223e322ab4bcd10d8da67e14aedfc66a2670ffbe03e51e2c3a2a`, CRC OK, clean import and startup, 24/24 suites.
- Windows run 52660311202, archive 18202493776, SHA-256 `facfe969e99b67520f1ea570a9b67e34467bcb163f3f08129c4e7fca34344dd1`, CRC OK, clean import and main scene, 24/24 suites.
- Both logs contain `RESERVE NONVISUAL: item=Retro Radio, keyboard BUY IN/REFILL, controller REFILL/STORE, focus and save checked` and v0.14 QA PASS.
- Input visual run 52660311252 passed; archive 18202124460, SHA-256 `14a40fc9323530d8a255f4491d55bab3af92c036dee9cb57e9099aa7a1a4bbfa`, CRC OK, 60 PNGs. Reviewed reserve zoom captures at 960x540, 1280x720 and 1920x1080: visible product name, cost, count and yellow REFILL focus; no newly apparent clipping.
- MAT run 52660311210 passed. W3 52660311215 and gated EXE completion/standalone smoke in 52660311202 still in progress when recorded. No promotion of package.
