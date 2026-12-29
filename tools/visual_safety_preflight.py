#!/usr/bin/env python3
"""Offline visual-safety triage for captured game frames, not an FPA certification.

Requires Pillow and NumPy. Input must be an unmodified sequential frame ZIP or
directory. Supply --verified-fps only for trustworthy real-time constant-rate
recording metadata; a scripted screenshot sequence has no verified timebase.
This diagnostic flags large adjacent-frame changes for expert review. It does
not count complete flashes, assess spatial patterns, catch dropped frames,
measure display HDR/luminance, or prove any sequence is safe.
"""
import argparse
import io
import json
import re
import zipfile
from pathlib import Path
import numpy as np
from PIL import Image

def natural_key(name):
    return [int(p) if p.isdigit() else p.lower() for p in re.split(r"(\d+)", str(name))]

def image_metrics(image):
    rgb = np.asarray(image.convert("RGB"), dtype=np.float32) / 255.0
    linear = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    luma = linear @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    # Red metric is an approximate SD-RGB diagnostic inspired by XAG118,
    # not the calibrated red-flash test of a professional FPA analyser.
    r, g, b = np.moveaxis(rgb, -1, 0)
    saturated_red = (r / np.maximum(r + g + b, 1e-9)) >= 0.8
    red_strength = np.maximum(0, r - g - b) * 320.0
    return luma, saturated_red, red_strength

def compare(previous, current):
    p_l, p_sat, p_r = previous
    c_l, c_sat, c_r = current
    delta = c_l - p_l
    luma = (np.abs(delta) >= 0.10) & (np.minimum(c_l, p_l) < 0.8)
    red = (p_sat | c_sat) & (np.abs(c_r - p_r) > 20.0)
    return {
        "luma_large_change_fraction": float(luma.mean()),
        "luma_up_fraction": float((luma & (delta > 0)).mean()),
        "luma_down_fraction": float((luma & (delta < 0)).mean()),
        "red_large_change_fraction_approx": float(red.mean()),
        "full_frame_luma_delta": float(delta.mean()),
    }

def scan(frames, fps=None):
    previous = None
    previous_name = None
    pairs = 0
    flagged = []
    sizes = set()
    max_luma = max_red = 0.0
    for name, image in frames:
        sizes.add(image.size)
        now = image_metrics(image)
        if previous is not None:
            if previous[0].shape != now[0].shape:
                raise ValueError("Mixed frame dimensions; split recording first.")
            pair = compare(previous, now)
            pairs += 1
            max_luma = max(max_luma, pair["luma_large_change_fraction"])
            max_red = max(max_red, pair["red_large_change_fraction_approx"])
            if max(pair["luma_large_change_fraction"], pair["red_large_change_fraction_approx"]) >= 0.20:
                flagged.append({"pair": pairs, "from": previous_name, "to": name, **pair})
        previous, previous_name = now, name
    if pairs < 1:
        raise ValueError("At least two sequential frames required.")
    result = {
        "classification": "TRIAGE_ONLY_NOT_A_SAFETY_PASS",
        "frame_pairs": pairs,
        "dimensions": sorted(sizes),
        "verified_fps_supplied": fps,
        "timebase": "caller-declared verified CFR" if fps else "unverified; no frequency calculation",
        "large_change_pairs": len(flagged),
        "max_luma_area_fraction": max_luma,
        "max_red_area_fraction_approx": max_red,
        "flagged_pairs_for_review": flagged,
        "spatial_pattern_assessment": "NOT_PERFORMED; independent full-field pattern assessment required",
        "limitations": ["adjacent-frame changes are not complete flashes", "red metric approximate", "cuts/motion may flag", "no certified threshold result", "dropped or missing frames and between-sample events cannot be detected", "real-time whole-game recording and qualified review required"],
    }
    if fps:
        left = 0
        maximum = 0
        for right, event in enumerate(flagged):
            while (event["pair"] - flagged[left]["pair"]) / fps >= 1.0:
                left += 1
            maximum = max(maximum, right - left + 1)
        result["max_flagged_adjacent_transitions_per_1s_not_flash_count"] = maximum
    return result

def frames_from(source, prefix):
    extensions = {".png", ".jpg", ".jpeg"}
    if source.is_file():
        with zipfile.ZipFile(source) as archive:
            names = [n for n in archive.namelist() if Path(n).name.startswith(prefix) and Path(n).suffix.lower() in extensions]
            for name in sorted(names, key=natural_key):
                with Image.open(io.BytesIO(archive.read(name))) as image:
                    yield name, image
    else:
        for path in sorted((p for p in source.rglob("*") if p.is_file() and p.name.startswith(prefix) and p.suffix.lower() in extensions), key=natural_key):
            with Image.open(path) as image:
                yield str(path), image

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("source", type=Path)
    p.add_argument("--prefix", default="frame_")
    p.add_argument("--verified-fps", type=float, help="Only when genuine capture metadata verifies constant-rate timing.")
    p.add_argument("--output", type=Path)
    args = p.parse_args()
    if args.verified_fps is not None and not (0 < args.verified_fps <= 240):
        p.error("--verified-fps must be positive and at most 240")
    result = scan(frames_from(args.source, args.prefix), args.verified_fps)
    text = json.dumps(result, indent=2)
    if args.output:
        args.output.write_text(text + "\n", encoding="utf-8")
    print(text)

if __name__ == "__main__":
    main()
