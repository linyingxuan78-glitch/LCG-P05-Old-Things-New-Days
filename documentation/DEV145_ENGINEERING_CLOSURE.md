# Development 145 — Engineering Closure / 最终专项结案

Project: LCG-P05 · Old Things, New Days  
Date: 2026-12-15 · Godot 4.4.1 · branch ui-vfx/stock-dust  
Evidence revision: 2e884871e3f8667a40377326b57dd3a72fa6aa34  
Decision: **BOUNDED AUTOMATION CLOSED / RELEASE HOLD**.

## 1. Scope and source identity

Git compare ea08925a29aa27d9dd1f90e9bef68518478e53f7..2e884871e3f8667a40377326b57dd3a72fa6aa34 shows nine added diagnostic, workflow and evidence files only. Compare with the Dev144 production rollback baseline 7320c8b4c39b87e823ddcddbd859ab9bb905cf88 shows 15 commits containing only QA tools, workflows, generated-evidence placeholders and evidence records; no changes to production scripts, scenes, project settings or game assets. Latest Linux static report records gameplay script SHA256 1f556e600f7a2fd12234d8b10f3e8d74daea0bb3278549eec07ee7ec99745106.

No production patch is justified by this evidence. Preserve full accessibility refresh, gameplay, original visuals, stable package and existing version. Do not merge main or publish a build. No paid asset purchase.

## 2. Original evidence and independent checks

| Scope | Actual run | Artifact ID | Result |
|---|---:|---:|---|
| 12-day lifecycle and natural customer rendering | 49515876650 (replay at ea08925) | 16865779767 | PASS |
| 3 x 180-second real-time sessions | 49505005701 | 16861789453 | PASS |
| 3 x 600-second extended runtime | 49509873535 | 16865729304 | PASS |
| Isolated retention and timing | 49519059481 | 16866494978 | PASS |
| Matched frame attribution | 49520345648 | 16869725834 | PASS |
| Latest Linux native 24-suite diagnostic | 49520345501 | 16868084530 | PASS |
| Full cross-platform Linux QA at ea08925 | 49515876651 | 16866983049 | PASS |
| Windows native QA / gated EXE at ea08925 | 49515876545 | 16867480581 | PASS |
| Source-free EXE smoke at ea08925 | 49515876545 | 16867545557 | PASS |
| Internal standalone EXE at ea08925 | 49515876545 | 16867715328 | PASS |

Current downloaded ZIP SHA256:
- 16869725834: f53dc08ed0b27624848461b957cdbaf39d1a9ff6b29412e8654940c6d44f6903
- 16868084530: b1124feb88398c80b8436dd2214b760b11f5112de2b1e23426ff2ecd8e6da7d3
- 16865779767: b95166f5831839bb14cf9a1152662f65d2aec39ee88545cd2173d178f74ed42c
- 16865729304: a18767e07ba5d0d2d127a0a1ddf440fd07362cff53c00b04a6abad3c9a98b300
- 16866494978: 1fbe1b1968cc7d84f79e6c5a504a7371bc1284b8fed1ffe9d58ffe742cb6228f
- 16861789453: afbf29092274d115d59acd0dbb4c91d1335630befa68aad88c356fc0730a64bf
- 16867480581: 6b56b2724d90962a59e7f9e9485f165fb1808f239cbb4718aa17d14a359e8fc2
- 16867545557: 8baa2302679d6552d250dfdcf41e5f560d507edbe5d084cca315bdd3d87f5844
- 16867715328: a3cd7ed2e6400faeaab882998a69d830b7ec195e3e0c153b62a218f7570e51ff

Local independent review of current raw JSONL and native logs: zero issues; both ZIP hashes and CRC pass; 144 ordered slots, 2,160 frame windows, 126 memory checkpoints, 48 real actions, 16 business checks. All measured medians, nearest-rank P95s and maxima of frame intervals, draw calls, primitives and render object counters, including per-action paired statistics, match the CI review. Historical integrated and extended reviewers were rerun with zero issues. Seven prior cross-platform ZIP hashes rechecked; all 334 PNG structures verified. Windows native and EXE results are for ea08925, not a new executable at the evidence revision. The executable SHA256 is 6130ae3be6178ab7e342b23c7fc6308a4809fd1b73c2aaf91623b477f59a7e58 (109177168 bytes); source-free smoke exit 0, bundled 10/10 audio roles and 3/3 license records. No human aesthetic or physical hardware validation implied.

Reproduce matched-window CI analysis with Python 3:
`python tools/dev145_frame_attribution_review.py <extracted-artifact-directory> --out <report.json>`
Use the recorded raw ZIP digest before extraction.

## 3. Final matched-frame findings

Three independent processes; eight cycles each (two warm-up, six measured). Each slot records five before, five after and five settled rendered intervals, plus action-to-next-draw and synchronous call times. 2,160 intervals include 540 warm-up intervals; 1,620 intervals and 108 slots are post-warm-up. Controls have no action; only restock has real actions. Fixed scene process/physics are disabled in this experiment, unlike the real-time soak. Measurements are wall-clock, not exclusive GPU times.

| Group | Before median ms | First draw median ms | After median ms | Settled median ms | Paired first excess median ms | Paired settled difference median ms |
|---|---:|---:|---:|---:|---:|---:|
| no_scene | 15.964 | 15.9585 | 15.9825 | 15.9925 | 0.022 | 0.064 |
| empty_shop | 62.652 | 62.807 | 62.9825 | 62.7535 | 0.187 | 0.160 |
| restock | 62.2645 | 195.110 | 42.9775 | 62.794 | 133.535 | 0.1005 |

Restock first draw P95 203.836 ms, max 205.572 ms after warm-up; synchronous median 4.836 ms, P95 10.343 ms, max 10.650 ms. First-draw latency >=100 ms occurs in 30/36 measured restock slots (41/48 including warm-up), zero control slots. No >=100 ms interval occurs in the 2,160 sampled windows; these windows exclude the first-draw measurement and omit intervening settling frames. Worst first-draw event including warm-up is 866.700 ms, reserve_buy at cycle 1, SKU 1; synchronous time 11.742 ms. These are not continuous-frame tail distributions.

| Restock action | Sync median ms | First draw median ms | Paired first excess ms | Paired settled difference ms |
|---|---:|---:|---:|---:|
| buy | 4.7635 | 195.9515 | 134.4705 | 2.053 |
| place | 4.008 | 129.749 | 68.2665 | -1.121 |
| reserve_buy | 10.120 | 197.445 | 134.873 | 0.379 |
| reserve_refill | 7.7595 | 195.581 | 133.341 | -0.0095 |

Median rendering counters, before / first / settled, restock: draw calls 354 / 364 / 363; primitives 8247 / 8268 / 8266. Empty-shop windows remain at 328 draw calls, 8012 primitives, 391 render objects; no-scene counters zero. In restock the sampled draw counts change, but settled frame timing returns near prior levels. This supports transient action-linked delay rather than persistent deterioration under tested conditions. Shader compilation, resource upload, driver, deferred scene work, and scheduling are not individually measured. The runner uses ANGLE / Microsoft Basic Render Driver, not a physical target GPU. No causal attribution or target FPS certification.

## 4. Retention findings

Six post-warm-up quiet checkpoints in each group: exact zero static-memory range and growth. Final quiet bytes: no_scene 25450883, empty_shop 62797927, restock 63293307. Corresponding nodes 1/1/1; orphans 0/0/0; resources 1/63/63; objects 1347/1487/1495. Both shop groups have main scene path uncached and shop script path cached. Final-minus-baseline static bytes: 6804, 37353528, 37849260. Results replicate earlier isolated retention evidence, but do not identify all 63 resources or prove every real-time path leak-free. Static allocator is not RSS/VRAM. Earlier 30-minute harness retained history arrays, and its memory growth cannot be fully apportioned retrospectively.

## 5. Bounded engineering acceptance

- 12 days / 24 transactions / 108 release flags; 18 natural visits / 9 sales / 45 tracked IDs.
- Three 180-second real-time sessions: 540.150111 s, 540 sampled intervals, 60 released IDs.
- Three 600-second sessions: 1800.230830 s, 72 visitors, 30 sales, 162 release records, 123 live checkpoints, 1800 sampled intervals, 33 disk checks, 3 restores, 6 scene teardowns.
- Two streaming isolation/matched campaigns: 24 cycles, 126 memory points and 144 slots each; 16 actual scene teardowns and 48 actual actions each.
- Latest Linux Xvfb import/startup and 24/24 suites clean. Both Linux and Windows 24/24 suites, internal EXE and visual automated checks passed at ea08925, with production source unchanged since.
- 334 real PNG files structurally valid: 241 at 1280x720, 89 at 1920x1080, 3 at 960x540, 1 at 1024x576.

The generic documentation/native_run_logs/RESULT.txt is a tracked historical BLOCKED_ENGINE_NOT_INSTALLED sentinel, also copied into the current Linux ZIP. Verified current diagnostic summary, 24 explicit PASS logs and clean import/startup take precedence for that run; generic file is not silently rewritten, and is not evidence of current native failure. Preserve discrepancy in handoff.

## 6. Decision and mandatory next gates

**Close Development 145's bounded automated stability and diagnostic work only.** Do not mark long-frame root cause resolved, all memory allocations attributed, or physical performance certified. No speculative source change. Keep release HOLD, no main merge, no stable Drive replacement, no version bump, RM0 extra asset purchase.

Before player-facing release:
1. Test the exact internal executable on physical Windows hardware, with actual driver/device recorded, target resolutions, cold/warm procurement and ordinary live business. Capture repeatable input/action timestamps, frame traces, CPU/GPU profiling where supported, RSS/VRAM and save checks; verify whether first-draw spikes reproduce. Set a target frame-time budget appropriate to declared supported hardware before judging it.
2. If a reproducible hardware bottleneck is isolated, make a reversible narrow fix with baseline/candidate paired tests, preserve assets, accessibility and behavior, then run full native, EXE and visual regressions again.
3. Human review of the full visual set and actual play: first-run tutorial, controls, shopping/restoration, warehouse, decoration, readable settings, comfort, sound, feedback, fun and save/resume. No automated PASS substitutes for these.
4. Release gate remains HOLD until the outstanding physical and human evidence and other project release criteria pass. Proceed to next planned development only without misrepresenting these open gates.
