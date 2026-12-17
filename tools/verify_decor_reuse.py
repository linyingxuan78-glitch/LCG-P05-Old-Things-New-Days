#!/usr/bin/env python3
"""TR-21/MAT-01 read-only verification of existing decoration reuse.
Verifies the registered local GLB bytes, catalogue and source ledger.
Does not infer license rights from archive names or inspect missing raw ZIPs.
"""
import csv
import hashlib
import json
import re
import shutil
import struct
import sys
import tempfile
from pathlib import Path, PurePosixPath
from collections import Counter

ROOT = Path(__file__).resolve().parents[1]

def verify(root):
    with (root / "documentation/LCG_FULL_SOURCE_ASSET_CATALOG.tsv").open(encoding="utf-8-sig", newline="") as f:
        rows = list(csv.DictReader(f, delimiter="\t"))
    sources = {row["archive_name"]: row for row in rows}
    if len(rows) != 87 or len(sources) != 87:
        raise ValueError("original 87-source inventory mismatch")
    expected = {"CC0_DECLARED": 33, "FINISHED_PROJECT_ONLY": 29, "LICENSE_UNVERIFIED": 23,
                "CC_BY_4_DECLARED": 1, "LICENSE_CONFLICT_REVIEW": 1}
    classes = Counter(row["status"] for row in rows)
    if classes != expected:
        raise ValueError("source classification changed; review explicitly")
    for row in rows:
        if int(row["size_bytes"]) <= 0 or not re.fullmatch("[0-9a-f]{64}", row["sha256"]):
            raise ValueError("invalid source metadata")
    with (root / "licenses/USED_ASSET_PROVENANCE.csv").open(encoding="utf-8-sig", newline="") as f:
        ledger = list(csv.DictReader(f))
    catalogue = (root / "scripts/renovation_catalog.gd").read_text(encoding="utf-8")
    block = re.search(r"const ITEMS\s*=\s*(\[.*?\n\])", catalogue, re.S)
    if not block:
        raise ValueError("decoration catalogue not found")
    items = json.loads(re.sub(r",\s*\]", "]", block.group(1)))
    if len(items) != 8 or len({item["id"] for item in items}) != 8:
        raise ValueError("expected eight unique decoration IDs")
    if len({item["asset"] for item in items}) != 8 or len({item["member"] for item in items}) != 8:
        raise ValueError("duplicate decoration asset/member")
    evidence = []
    for item in items:
        if not item["asset"].startswith("res://assets/"):
            raise ValueError("invalid decoration asset path")
        relative = item["asset"][6:]
        posix = PurePosixPath(relative)
        if relative != posix.as_posix() or ".." in posix.parts or "\\" in relative or posix.suffix != ".glb":
            raise ValueError("noncanonical GLB path")
        path = root / relative
        if not path.resolve().is_relative_to(root.resolve() / "assets"):
            raise ValueError("asset outside project assets")
        matches = [row for row in ledger if row["path"] == relative]
        if len(matches) != 1:
            raise ValueError("missing/ambiguous provenance: " + relative)
        row = matches[0]
        source = sources.get(row["source_zip"])
        if (source is None or source["status"] != "CC0_DECLARED"
                or row["license"] != "CC0 1.0" or row["author"] != "Kenney"
                or row["source_url"] != "https://kenney.nl/assets/furniture-kit"
                or row["source_verification_level"] != "EXACT_ZIP_MEMBER_SHA256_MATCH"
                or row["source_member"] != item["member"]
                or row["sha256"] != item["sha256"]):
            raise ValueError("reuse metadata mismatch: " + item["id"])
        data = path.read_bytes()
        if len(data) < 20 or struct.unpack_from("<4sII", data) != (b"glTF", 2, len(data)):
            raise ValueError("invalid GLB 2 header: " + item["id"])
        digest = hashlib.sha256(data).hexdigest()
        if digest != item["sha256"]:
            raise ValueError("local GLB bytes mismatch: " + item["id"])
        evidence.append({"id": item["id"], "path": relative, "sha256": digest,
                         "source_zip": row["source_zip"], "source_zip_sha256_recorded": source["sha256"],
                         "source_member": row["source_member"], "license_recorded": row["license"]})
    return {"pass": True, "source_catalogue_count": len(rows), "recorded_classifications": dict(classes),
            "decor": evidence, "raw_source_archive_rehashed": False,
            "new_license_clearance": False, "public_purchase_enabled": False}

def self_test(root):
    """Exercise fail-closed guards against real catalogue copies, not production files."""
    accepted = verify(root)
    with tempfile.TemporaryDirectory(prefix="lcg_decor_reuse_") as temporary:
        fixture = Path(temporary)
        metadata = ["documentation/LCG_FULL_SOURCE_ASSET_CATALOG.tsv",
                    "licenses/USED_ASSET_PROVENANCE.csv", "scripts/renovation_catalog.gd"]
        for name in metadata + [r["path"] for r in accepted["decor"]]:
            target = fixture / name
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(root / name, target)
        assert verify(fixture)["pass"]
        def rejects(message):
            try:
                verify(fixture)
            except ValueError as exc:
                if message in str(exc):
                    return
                raise AssertionError(f"unexpected rejection: {exc}") from exc
            raise AssertionError("tampered fixture accepted: " + message)
        first, second = accepted["decor"][:2]
        glb = fixture / first["path"]
        original = glb.read_bytes()
        glb.write_bytes(b"BAD!" + original[4:])
        rejects("invalid GLB 2 header")
        glb.write_bytes(original[:-1] + bytes([original[-1] ^ 1]))
        rejects("local GLB bytes mismatch")
        glb.write_bytes(original)
        catalogue = fixture / metadata[-1]
        authored = catalogue.read_text(encoding="utf-8")
        catalogue.write_text(authored.replace("res://" + second["path"], "res://" + first["path"], 1), encoding="utf-8")
        rejects("duplicate decoration asset/member")
        catalogue.write_text(authored.replace(first["source_member"], first["source_member"] + ".wrong", 1), encoding="utf-8")
        rejects("reuse metadata mismatch")
        catalogue.write_text(authored, encoding="utf-8")
        assert verify(fixture) == accepted
    return {"pass": True, "negative_controls": 4, "restored_fixture_matches": True,
            "production_files_changed": False, "new_license_clearance": False}

if __name__ == "__main__":
    try:
        result = self_test(ROOT) if sys.argv[1:] == ["--self-test"] else verify(ROOT)
    except (OSError, ValueError, KeyError, TypeError, AssertionError) as exc:
        print(json.dumps({"pass": False, "error": str(exc)}, ensure_ascii=False))
        sys.exit(1)
    print(json.dumps(result, ensure_ascii=False, indent=2))
