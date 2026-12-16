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
for row in merch + decor:
    if row["kind"] == "merchandise":
        p = f"sku_{row['sku']:02d}_v01"
        names = [p+"_unchecked_normal.png"] + [p+"_"+s+"_near.png" for s in ("unchecked","inspected","cleaned","restored")]
        assert row["condition_records"] == [0,3,7,11] and row["variant"] == 1
    else:
        names = ["decor_"+row["id"]+"_"+s+".png" for s in ("normal","comfort")]
    assert row["images"] == names and not (expected & set(names))
    expected.update(names)
    for name in names:
        path = root / name
        with Image.open(path) as im:
            assert im.format == "PNG" and im.size == (1280,720)
            im.verify()
        hashes[name] = hashlib.sha256(path.read_bytes()).hexdigest()
    if row["kind"] == "merchandise":
        # Central diagnostic crop; no segmentation or calibrated visual threshold.
        crop = (320,180,960,540)
        for a,b in zip(names[1:], names[2:]):
            with Image.open(root/a) as first, Image.open(root/b) as second:
                diff = ImageChops.difference(first.convert("RGB").crop(crop),second.convert("RGB").crop(crop))
                count = sum(pixel != (0,0,0) for pixel in diff.getdata())
            comparisons.append({"sku":row["sku"],"from":a,"to":b,"changed_pixels":count,"crop":crop})
assert len(expected) == 151 and {p.name for p in root.glob("*.png")} == expected
report = {"structural_pass":True,"png_count":len(expected),"sha256":hashes,"diagnostic_comparisons":comparisons,"manual_review":"PENDING","note":"Central crop differences may include background or lighting. No visual quality pass inferred."}
(root/"coverage_verification.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
print("MAT evidence structural PASS: 151 PNGs; 81 diagnostic pairs; manual review pending")
