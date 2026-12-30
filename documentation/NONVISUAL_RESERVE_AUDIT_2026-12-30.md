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
Target native tests added to v0.14 suite: actual keyboard focus activation, controller use, F2/F7, reserve purchase/refill, carried-item STORE from another page, no duplicate debit, same-product focus, save payload restoration. Existing 200% desk test now checks reserve focus transitions. Target Godot 4.4.1 CI pending at this point; neither isolated fixture nor script is a human blind-player test.

## Release gate
HOLD. Full nonvisual operation, physical input and assistive technology coverage, independent photosensitivity assessment and physical Windows playtest remain required. No release promotion.
