"""Validate exact MAT evidence filenames, PNGs and matched frame differences.
Pixel differences are diagnostic only, not proof of art quality or causal wear."""
import hashlib
import json
import sys
from pathlib import Path
from PIL import Image, ImageChops

root = Path(sys.argv[1])
data = json.loads((root / "coverage.json").read_text(encoding="utf-8-sig"))
assert data["merchandise_ok"] is True and data["decoration_ok"] is True
merch = [r for r in data["rows"] if r["kind"] == "merchandise"]
decor = [r for r in data["rows"] if r["kind"] == "decoration"]
assert len(merch) == 27 and {r["sku"] for r in merch} == set(range(1, 28))
assert len(decor) == 8 and {r["id"] for r in decor} == {"DeskLamp","DeskBooks","EntryPlantStand","EntryPlant","ReadingFloorLamp","ReadingChair","KeepsakeBearDecor","BotanicalTablePlant"}
assert sum(r["configured_variants"] for r in merch) == 182
expected, hashes, comparisons = set(), {}, []
oblique_comparisons = []
oblique_skus = {4, 6, 8, 17, 26}
# Max channel delta, binary threshold for a diagnostic foreground candidate.
# This is NOT a segmentation pass: shadows, lighting and occlusion can differ.
def delta_mask(a, b, threshold=8):
    r, g, blue = ImageChops.difference(a, b).split()
    return ImageChops.lighter(ImageChops.lighter(r, g), blue).point(
        [255 if i >= threshold else 0 for i in range(256)]
    )
def mask_count(mask):
    return mask.histogram()[255]
for row in merch + decor:
    if row["kind"] == "merchandise":
        p = f"sku_{row['sku']:02d}_v01"
        names = [p+"_unchecked_normal.png"] + [p+"_"+s+"_near.png" for s in ("unchecked","inspected","cleaned","restored")]
        assert row["condition_records"] == [0,3,7,11] and row["variant"] == 1
    else:
        names = ["decor_"+row["id"]+"_"+s+".png" for s in ("normal","comfort")]
    assert row["images"] == names
    files = list(names)
    if row["kind"] == "merchandise":
        background = p+"_background_near.png"
        assert row["background"] == background
        files.append(background)
        oblique = [p+"_"+s+"_oblique.png" for s in ("unchecked","inspected","cleaned","restored")] if row["sku"] in oblique_skus else []
        assert row["oblique_images"] == oblique
        files.extend(oblique)
    assert not (expected & set(files))
    expected.update(files)
    for name in files:
        path = root / name
        with Image.open(path) as im:
            assert im.format == "PNG" and im.size == (1280,720)
            im.verify()
        hashes[name] = hashlib.sha256(path.read_bytes()).hexdigest()
    if row["kind"] == "merchandise":
        with Image.open(root/background) as empty:
            bg = empty.convert("RGB")
        crop = (320,180,960,540)
        pairs = list(zip(names[1:], names[2:])) + list(zip(oblique, oblique[1:]))
        for a,b in pairs:
            with Image.open(root/a) as first, Image.open(root/b) as second:
                first_rgb, second_rgb = first.convert("RGB"), second.convert("RGB")
                # Retain the historical crop measure for continuity.
                diff = ImageChops.difference(first_rgb.crop(crop),second_rgb.crop(crop))
                count = sum(pixel != (0,0,0) for pixel in diff.getdata())
                candidate = ImageChops.lighter(delta_mask(first_rgb,bg),delta_mask(second_rgb,bg))
                changed = delta_mask(first_rgb,second_rgb)
                inside = mask_count(ImageChops.multiply(candidate,changed))
                outside = mask_count(ImageChops.multiply(ImageChops.invert(candidate),changed))
                area = mask_count(candidate)
            target = oblique_comparisons if a.endswith("_oblique.png") else comparisons
            target.append({"sku":row["sku"],"from":a,"to":b,"changed_pixels":count,"crop":crop,
                "background":background,"channel_delta_threshold":8,"candidate_pixels":area,
                "candidate_changed_pixels":inside,"outside_candidate_changed_pixels":outside,
                "candidate_changed_fraction":inside/area if area else None})
assert len(expected) == 198 and {p.name for p in root.glob("*.png")} == expected
assert len(comparisons) == 81 and len(oblique_comparisons) == 15
report = {"structural_pass":True,"png_count":len(expected),"product_and_decor_frames":171,"background_frames":27,"oblique_frames":20,"sha256":hashes,"diagnostic_comparisons":comparisons,"oblique_diagnostic_comparisons":oblique_comparisons,"manual_review":"PENDING","note":"Background-subtracted candidate regions may contain shadows, background changes or omit low-contrast surfaces. Threshold 8 is diagnostic only, not an art acceptance threshold. No visual quality pass inferred."}
(root/"coverage_verification.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
print("MAT evidence structural PASS: 198 PNGs (151 original product/decor + 20 oblique + 27 background); 81 original and 15 oblique diagnostic pairs; manual review pending")
