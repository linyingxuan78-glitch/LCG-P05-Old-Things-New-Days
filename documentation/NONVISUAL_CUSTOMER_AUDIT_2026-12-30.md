# Nonvisual customer service and checkout — 2026-12-30

## Previous reserve revision
Source 2fb027d85f4486407ccc26cc8d233358de36b551: all five CI workflows completed successfully. W3 52660311215 and Windows gated EXE 52660311202 completed. The internal-only EXE artifact 18203661381 was listed; archive digest from CI metadata only. Independently retrieved source-free runtime smoke archive 18202558392, SHA-256 66e3a4508279afc54e28a63699a937d473f945a2117175331525c0e22441f281, CRC OK, exit 0. Recorded EXE SHA-256 c8a23b0243f1cfa169d0baf79dbc8256ece34ed520f47b82b4f12d8c0074baec, 109432848 bytes. Headless Windows runner, not physical hardware or human testing.

## Gap and scope
- F2/F7 current shopper information lacked actual selected alternative, count, recovery action and deadline. OTHER ITEM lacked a dynamic spoken description.
- Bargain focus announced generic labels, without the named item, agreed quote or consequences of decline.
- Payment status at the counter was a visual caption only; F2/F7 did not distinguish pending, blocked and settled checkout states.
- Reuse existing customer selection, help deadline, condition-aware checkout assessment and recorded visit outcome. On arrival, queue a read-only spoken checkout quote that is explicitly not a completed sale. No additional game action, transaction change, time stop, save field, inventory change or storefront promotion.

## Evidence
- Local RED: extract the original actual Godot reader, focus and checkout-arrival functions; use fixture business state, actual Button controls, and fixture assessment. Seven checks fail due to missing selected choice, recovery, pending quote, over-budget reason, completed outcome, bargain consequence and checkout arrival narration.
- Local GREEN: same seven assertions, 0 failures after implementation.
- Native v0.14 regression added for real focus navigation, F2/F7, selecting an alternative and delayed payment, named bargain choices, accepted-price settlement, default controller decline, and actual over-budget refusal. Deterministic fixture spawns real customer actors and advances real locked checkout basket without walking wait. Native target results below.
- No human blindness, OS speech hardware, assistive technology or photosensitivity certification claimed. Release HOLD remains.


## Target verification at source c96196b2fe442e028dddb33a3f7d78e57c6c9cde
- Extended local probe: five additional assertion groups for supplier minimum, out-of-stock, missing selection, ordinary timed request and leaving without a recorded outcome; all pass.
- Linux native run 52663032344: 24/24, import and startup clean. Archive 18204777106, SHA-256 09186c313b00c7289855662b19ce9a4af5b20e5ead95ceaa8e8f95b483800edc, CRC OK.
- Windows native run 52663032312: 24/24, import and main scene clean. Archive 18205500215, SHA-256 572b3c719b866ba48dc3ecc1d9eb64c403cb7346f18d371462c5fcdceb2f1da2, CRC OK. Both archives contain CUSTOMER NONVISUAL: F2/F7, keyboard help and bargain, controller decline, real pending and settled checkout checked and v0.14 QA PASS.
- Input capture 52663032323 passed. Archive 18204486981, SHA-256 9bb5e3176a243e9025d57e8b9a2c597350252760902fb3cdca287aa349e4b4fb, CRC OK. 60/60 PNG files byte-identical to previous reserve visual archive; no dedicated help/bargain/checkout frames in that suite. This is visual regression, not a new targeted bargain-layout or human test.
- MAT 52663032303 passed. W3 52663032401 and gated Windows EXE completion in progress at recording. No package promotion.

## Professional guidance
- [Xbox Accessibility Guideline 106](https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-106-screen-narration): essential information, focus, changes in state and notices should be perceivable via narration. Applied to selected help options and actual checkout status; not a blanket compliance claim.
- [Xbox Accessibility Guideline 112](https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-112-ui-navigation): consistent predictable focus movement and multi-input access. Applied by testing keyboard and controller activation, not just programmatically emitted button signals.
- [Game Accessibility Guidelines: screen reader support](https://gameaccessibilityguidelines.com/ensure-screenreader-support-including-menus-installers/): self-voicing or compatible screen readers support low/no vision. Actual external screen-reader interoperability still needs independent validation.
