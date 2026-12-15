#!/usr/bin/env python3
"""Verify restored owner-local source ZIPs; no extraction, upload or rights certification."""
import argparse,csv,hashlib,json,sys,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
STATES={"CC0_DECLARED","FINISHED_PROJECT_ONLY","LICENSE_UNVERIFIED"}
def digest(p):
    h=hashlib.sha256()
    with p.open("rb") as f:
        for block in iter(lambda:f.read(1048576),b""):h.update(block)
    return h.hexdigest()
def audit(root):
    with (root/"documentation/LCG_SOURCE_ASSET_CATALOG.tsv").open(encoding="utf-8",newline="") as f:
        entries=list(csv.DictReader(f,delimiter="\t"))
    errors=[];results=[];seen=set();vault=root/"source_asset_vault"
    for r in entries:
        name=r["archive_name"];state=r["status"];size=int(r["size_bytes"])
        if state not in STATES or Path(name).name!=name or "/" in name or "\\" in name or not name.endswith(".zip"):
            errors.append("invalid catalog entry "+name);continue
        path=vault/state/name
        if path in seen:errors.append("duplicate entry "+name);continue
        seen.add(path);reason=""
        if not path.is_file():reason="missing"
        elif path.resolve()!=path.absolute():reason="redirected source path"
        elif path.stat().st_size!=size:reason="size mismatch"
        elif digest(path)!=r["sha256"]:reason="SHA-256 mismatch"
        else:
            try:
                with zipfile.ZipFile(path) as z:
                    bad=z.testzip()
                    if bad is not None:reason="CRC mismatch "+bad
            except (OSError,zipfile.BadZipFile,RuntimeError) as ex:reason=str(ex)
        if reason:errors.append(name+": "+reason)
        results.append({"name":name,"status":state,"pass":not reason,"reason":reason})
    if len(entries)!=31 or sum(int(r["size_bytes"]) for r in entries)!=196134217:errors.append("catalog totals mismatch")
    if not (vault/".gdignore").is_file():errors.append("missing Godot ignore marker")
    extras=sorted(str(p.relative_to(root)) for p in vault.rglob("*.zip") if p not in seen)
    if extras:errors.append("unindexed archives: "+", ".join(extras))
    return {"pass":not errors,"verified":sum(r["pass"] for r in results),"expected":len(entries),"full_original_backup":False,"issues":errors,"files":results}
def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("--root",type=Path,default=ROOT);p.add_argument("--out",type=Path);a=p.parse_args()
    try:r=audit(a.root.resolve())
    except (OSError,ValueError,KeyError,TypeError) as e:r={"pass":False,"issues":[str(e)]}
    s=json.dumps(r,indent=2,ensure_ascii=False)
    if a.out:a.out.write_text(s+"\n",encoding="utf-8")
    print(s);return 0 if r["pass"] else 1
if __name__=="__main__":sys.exit(main())
