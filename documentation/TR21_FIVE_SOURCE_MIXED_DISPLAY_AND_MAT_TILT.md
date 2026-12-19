# TR-21 five-source mixed display and MAT tilted ceramic candidate
Base a48f129618941f4ca01bd348621ee90a69bd7164 | ui-vfx/stock-dust | 2026-12-19 | Godot 4.4.1

## Baseline
Previous turn independent review: all four a48f129 workflow conclusions success (50473469532, 50473469675, 50473469539, 50473469546), seven ZIPs, 814 CRC-clean entries, 431 W3/198 MAT PNGs, EXE 109317648 bytes matched smoke. Actual isolated transaction 7/$100/rev0, 8/$92/rev1, ninth rejected unchanged, 7/$104/rev2. Original/polished images: plant height .34→.48, plate depth .28→.32, roughness 1→.38, still low visual presence. This turn relies on that review, not newly opened artifacts.

## Source intake
Existing owner-supplied independent Quaternius Drive folder license re-read: LowPoly Models by @Quaternius; CC0 1.0 Universal public domain dedication. Previously confirmed folder membership and exact sizes, re-read actual FBX bytes now, verify binary header and SHA256 (implementation tested against known abc vector), transfer identical base64 to Git blobs. Keep original files unmodified. Original 87 catalogue and separate unlicensed Household Props 001 excluded.
- Light_Desk.fbx: 24172 bytes; SHA256 ed95943d36507187b90a1b0965632697e3d427b77030a812d3498fe88c713f85; original member FBX/Light_Desk.fbx
- Houseplant_1.fbx: 23324 bytes; SHA256 20029d8f49768d4276968a9b610c49da4d7fb5c7c4e4a8cbeab8a148ae5e1182; original member FBX/Houseplant_1.fbx
- Plate_2.fbx: 17804 bytes; SHA256 933d58a52cfc3f2eda80d0cd3e5145e0ff0e42b928b7e13eb8fa602ae39b3348; original member FBX/Plate_2.fbx
159→162 media ledger and player credits together; no validator weakening. Git blob byte readback and native validation are separate acceptance gates.

## Code
Existing kinds 0/1 and default 4+4, polished and transaction tests retained. Explicit display-only kinds 2/3/4 for new plant, plate, lamp. Mixed six units cover all five sources, three tilted ceramics. Tilt -28 degrees on imported model; recompute actual rotated AABB before uniform fit, never shrink after allocation; check contact, overlap, board limits. Small separate neutral visual stand, not a physics-certified support. No claim aesthetic or orientation is final. Native actual source/digest/surface/fit/height/cleanup test and two matched W3 views. Production capacity six, 27 SKUs, 45 opening, prices, actual schema and public renovation purchase/placement unchanged. No new public SKU or use of unlicensed source. TR18/production capacity not advanced in this patch; retained for further actual development. No paid assets, main merge, version bump or release. All original TR & MAT objectives remain. New native and visual results pending; HOLD.
