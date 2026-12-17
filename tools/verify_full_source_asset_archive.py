#!/usr/bin/env python3
"""Read-only verification of the complete owner-local decoration source ZIP."""
import argparse
import csv
import hashlib
import json
import sys
import zipfile
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXPECTED_SIZE = 503429603
EXPECTED_SHA256 = "8e8b3911af6755cc271c5d74cba8c2945fef4b4e7c3e52a742371f37a24bfb80"
EXPECTED_MEMBERS = 87
EXPECTED_INNER_BYTES = 514539662

def digest(stream):
    h = hashlib.sha256()
    for block in iter(lambda: stream.read(1048576), b""):
        h.update(block)
    return h.hexdigest()

def audit(archive, catalog, allow_repacked_wrapper=False):
    issues = []
    wrapper_issues = []
    with catalog.open(encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f, delimiter="\t"))
    names = [r["archive_name"] for r in rows]
    if len(rows) != EXPECTED_MEMBERS or len(set(names)) != EXPECTED_MEMBERS:
        raise ValueError("catalog member count or uniqueness mismatch")
    if sum(int(r["size_bytes"]) for r in rows) != EXPECTED_INNER_BYTES:
        raise ValueError("catalog total size mismatch")
    if archive.stat().st_size != EXPECTED_SIZE:
        wrapper_issues.append("outer ZIP size mismatch")
    with archive.open("rb") as f:
        outer_hash = digest(f)
    if outer_hash != EXPECTED_SHA256:
        wrapper_issues.append("outer ZIP SHA-256 mismatch")
    verified = 0
    with zipfile.ZipFile(archive) as z:
        infos = z.infolist()
        if Counter(i.filename for i in infos) != Counter(names):
            issues.append("outer ZIP member listing mismatch")
        for row in rows:
            name = row["archive_name"]
            try:
                info = z.getinfo(name)
                if info.is_dir() or info.file_size != int(row["size_bytes"]):
                    raise ValueError("member size or type mismatch")
                with z.open(info) as member:
                    actual = digest(member)
                if actual != row["sha256"]:
                    raise ValueError("member SHA-256 mismatch")
                verified += 1
            except (KeyError, OSError, ValueError, RuntimeError, zipfile.BadZipFile) as exc:
                issues.append(name + ": " + str(exc))
    # Explicit recovery mode relaxes only wrapper identity; every archived
    # member still has to match the canonical listing, byte size and digest.
    if not allow_repacked_wrapper:
        issues.extend(wrapper_issues)
    return {"pass": not issues and verified == EXPECTED_MEMBERS,
            "outer_sha256": outer_hash, "verified": verified,
            "expected": EXPECTED_MEMBERS, "issues": issues,
            "original_wrapper_match": not wrapper_issues,
            "wrapper_issues": wrapper_issues,
            "repack_mode": allow_repacked_wrapper,
            "license_clearance": False, "nested_archive_crc_rechecked": False}

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive", type=Path, nargs="?", default=ROOT / "source_asset_vault/game_shop_decoration_assets.zip")
    p.add_argument("--catalog", type=Path, default=ROOT / "documentation/LCG_FULL_SOURCE_ASSET_CATALOG.tsv")
    p.add_argument("--allow-repacked-wrapper", action="store_true",
                   help="Accept a different outer ZIP only if all canonical member hashes, sizes and names match; not license clearance.")
    a = p.parse_args()
    try:
        result = audit(a.archive, a.catalog, a.allow_repacked_wrapper)
    except (OSError, ValueError, KeyError, RuntimeError, zipfile.BadZipFile) as exc:
        result = {"pass": False, "issues": [str(exc)]}
    print(json.dumps(result, indent=2, ensure_ascii=False))
    return 0 if result["pass"] else 1

if __name__ == "__main__":
    sys.exit(main())
