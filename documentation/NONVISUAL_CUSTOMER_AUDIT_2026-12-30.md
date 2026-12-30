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
- Native v0.14 regression added for real focus navigation, F2/F7, selecting an alternative and delayed payment, named bargain choices, accepted-price settlement, default controller decline, and actual over-budget refusal. Deterministic fixture spawns real customer actors and advances real locked checkout basket without walking wait. Native results pending at time of edit.
- No human blindness, OS speech hardware, assistive technology or photosensitivity certification claimed. Release HOLD remains.

