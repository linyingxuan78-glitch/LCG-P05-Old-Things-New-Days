# LCG-P05 — Free release finalization / 免费发行收尾
**Effective 2026-12-29 (MYT). Owner-approved direction. Status: RELEASE FINALIZATION / PUBLIC HOLD.**
- Old Things, New Days / Little Cozy Games (working names pending review).
- Target: free downloadable Windows offline single-player release on itch.io, no payment or optional donation, no ads, subscriptions, in-game purchases or mandatory game accounts. No paid services or new asset purchases. Proposed public version 1.0 only after sign-off; do not rename runtime or migrate saves yet.
- Canonical work remains on ui-vfx/stock-dust; preserve main, earlier branches, all original records, save schema and source/asset notices. No merge, force push, tags or public publication until release-ready.
- Owner's decision supersedes the previous one-time-purchase plan and requirement to complete every TR/MAT goal. This is not permission to bypass safety, rights, platform, or QA gates.

## Frozen scope
Keep current 27 production SKUs, nine displays, six stock slots per fixture, 45 opening items, existing supplier/resident/customer loops, daily reports, options, local saves and accessibility safeguards. Stop new features, decoration, extra assets and visual polish except proven launch-blocking defects. Archive incomplete TR15/16/17/18/20/21 and MAT work as deferred; 182 appearances are not a release requirement. 7/8-unit experimental capacity, paid QA fixtures, and public renovation remain closed; preserve QA evidence and source. Do not delete research or test code. No promises of future updates/DLC.

## Exact candidate and existing evidence
Baseline 2fa9e7aa919586df5b8e0b0a1ff955f99a79b682 (2026-12-20), Godot 4.4.1.
- [Linux native 24 suites](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/50573154307), [Windows native 24 suites and internal export](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/50573154372), [W3](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/50573154360), [MAT](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/50573154366): all SUCCESS at that exact SHA. Windows standalone smoke PASS; 162 media/ledger static checks, zero errors and two warnings.
- Internal EXE 109363680 bytes, SHA256 69c9cd93e941678810c7b5988a01893c791be046a0bcf266ec49f9469ff4982f. Historical uploaded ZIP 39351861 bytes, SHA256 752fe97ea3b40ac7d5bce8938022faf625891c5328026af819c7adf3ccff02e5, artifact 17344302403. Download attempted 2026-12-29 returned 404. Rebuild or recover exact verified bytes; do not substitute stale Drive/main files. No independently inspected new binary or screenshots in this handoff.
- Baseline is automated evidence only; not a completed public build or human playtest. Documentation changes do not change gameplay.

## 2026-12-29 — Rebuilt candidate and distribution preflight
- Windows run [50573154372, attempt 2](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/50573154372), pinned 2fa9e7aa919586df5b8e0b0a1ff955f99a79b682, SUCCESS. 24/24 native suites, export and source-free launch PASS. Downloaded [internal ZIP artifact 18110363489](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/50573154372/artifacts/18110363489); 39,351,838 bytes, SHA-256 fbe4667353afaf29d3c48c3b4bac964d9e10eea92c1555ef6c292738b85ba2b8, exact match to GitHub digest. Local ZIP CRC all clean, one EXE with MZ header, 109,363,632 bytes, SHA-256 feb512b11a6468f47b430268eb11e09db4743ca594e2b762837429832bce8b78, exact match to Windows smoke log. Artifact expires 2027-01-05 03:18 UTC; retain private local copy. Do not publish this INTERNAL TEST ONLY file.
- Documentation commit 3e75151 native run [52439307466](https://github.com/linyingxuan78-glitch/LCG-P05-Old-Things-New-Days/actions/runs/52439307466) SUCCESS. No game runtime change.
- 162 ledger/media entries, zero errors, two warnings: owner-directed branding icon and logo still need mark review. Four hernandack CC0 music source hashes match 2026-11-23 evidence and current ledger. This is scoped provenance evidence, not all-asset legal approval. Engine notices in exported PCK not independently extracted/reviewed here.
- Platform preflight: official https://itch.io/docs/creators/pricing confirms No payments disables all payments. https://itch.io/docs/legal/terms requires eligible adult publisher or legal parental/guardian consent and competence. https://little-cozy-games.itch.io/ exists; this does not prove present account access. Official name/logo search remains open (https://www.myipo.gov.my/serchi-trad/ and https://www.wipo.int/en/web/global-brand-database/index). No official registry clearance claimed. Review AI-use disclosures accurately.
- Human gameplay/audio/device/accessibility checks and publisher approval are still NOT TESTED / NOT VERIFIED. No storefront upload; PUBLIC HOLD.

## 2026-12-29 — Drive sync and final shelf review
The exact verified internal ZIP was replaced in place on Drive and SHA-256 readback matched. Owner reiterated dense orderly displays. Actual W3 opening and nine shelf front renders show residual sparse presentation; add one bounded visual acceptance item, not a new feature programme. See [review](FINAL_SHELF_PRESENTATION_REVIEW_2026-12-29.md). Scripted tour CI requested; not human play or completed footage.

## Release gates / execution checklist
- [x] Owner approves free release and end of feature expansion.
- [x] Pin last successful candidate and preserve original engineering history.
- [x] Prepare truthful free store-page copy and publication checklist.
- [x] Rebuild pinned internal package; download and independently verify ZIP CRC/digest and EXE hash against source-free launch logs.
- [ ] Preserve durable private copy with notices; inspect final public export contents and engine notices.
- [ ] Human Windows walkthrough: new game, stock/price/buy/sell, customer checkout, one day close/report, save & exit, restart/Continue and verify cash/stock/day; use a disposable save for failure/recovery checks. Check keyboard/mouse, settings, audio, readable UI at 720p/1080p, collisions, animation, reduced motion, actual GPU performance and comfort. Record device/driver and results; no untested accessibility/age/performance claim.
- [ ] Review current asset/engine notices against actual exported package, two provenance warnings, music evidence, name/logo/marketplace identity and distribution rights. Free distribution still requires license compliance. Check platform age/guardian eligibility and applicable content/privacy rules. Do not claim trademark registration or legal approval.
- [ ] Review real screenshots from exact approved build; avoid test fixtures and fabricated images. Record actual system requirements from devices, not software-renderer numbers.
- [ ] Fix only evidenced release blockers (crash, progression, save loss, inaccessible critical control, rights or packaging); retest exact changed SHA. Defer cosmetic issues unless essential.
- [ ] Prepare public Windows ZIP, player README, notices, version and SHA256; remove INTERNAL TEST ONLY label only after gates pass and actual final package is verified. No need to complete deferred TR/MAT work.
- [ ] Final sign-off in RELEASE_CANDIDATE_SIGNOFF_CURRENT.md and update existing fail-closed legal/accessibility records using actual evidence, not guessed PASS. Confirm authorized eligible publisher; upload on itch.io using no-payments/free access, verify download from storefront, then publish. Do not set a donation or price. No public release from internal artifact.
- [ ] Record storefront URL, exact source commit, published binary hash and final archive. No long-term maintenance commitment.

## Human dependency / handoff
Repository agent can prepare/review source, evidence, documentation and CI; cannot represent human device play, listening, or platform account/guardian approval. If access to itch.io or physical hardware is unavailable, leave HOLD, with exact remaining actions. Do not create public storefront listing before these gates. No spend.
