#!/usr/bin/env python3
"""Independent RGB-region audit of actual A/B/A Godot renders; no aesthetic certification.
Pillow is an analysis-only dependency, not a game asset or runtime dependency.
"""
import argparse, hashlib, itertools, json, statistics, sys
from pathlib import Path
from PIL import Image

ORIGINAL={1:["aa8b63","bca078","c7ae86"],3:["c2ad8d","d0bda1","dcc9aa"]}
CANDIDATE={1:["987c59","a58b6a","b59876"],3:["9a907c","ab9f89","baad95"]}

def pixels(path, width, height):
    with Image.open(path) as im:
        im.verify()
    with Image.open(path) as im:
        if im.size!=(width,height): raise ValueError(f"bad size {path}")
        x,y,X,Y=[round(v*width/1280) for v in (700,520,1060,640)]
        data=list(im.convert("RGB").crop((x,y,X,Y)).getdata())
    intensity=[.2126*r+.7152*g+.0722*b for r,g,b in data]
    return {"sha256":hashlib.sha256(path.read_bytes()).hexdigest(),"roi":[x,y,X,Y],
            "pixels":len(data),"peak_pct":100*sum(max(p)==255 for p in data)/len(data),
            "red_peak_pct":100*sum(p[0]==255 for p in data)/len(data),
            "median_rgb":[statistics.median([p[c] for p in data]) for c in range(3)],
            "encoded_intensity_median":statistics.median(intensity)}

def audit(directory):
    issues=[]; pairs=[]
    rows=[json.loads(s) for s in (directory/"floor_ab.jsonl").read_text(encoding="utf-8").splitlines() if s.strip()]
    if len(rows)!=25 or rows[-1]!={"result":True,"pass":True,"candidate_default_enabled":True,"pairs":8,"captures":24}:
        raise ValueError("incomplete or failed engine result")
    order=list(itertools.product([1,3],[False,True],[(1280,720),(1920,1080)]))
    labels=[]
    for i,(style,comfort,(w,h)) in enumerate(order):
        metrics={}; ids=None
        for j,stage in enumerate(("baseline","candidate","restored")):
            r=rows[i*3+j]; label=f"{'botanical' if style==1 else 'coastal'}_{'comfort' if comfort else 'normal'}_{w}x{h}_{stage}"
            labels.append(label+".png")
            expected=CANDIDATE[style] if stage=="candidate" else ORIGINAL[style]
            if (r["label"],r["style"],r["comfort"],r["width"],r["height"],r["stage"],r["palette"],r["committed_unchanged"],r["pass"])!=(label,style,comfort,w,h,stage,expected,True,True):
                issues.append("engine evidence mismatch "+label)
            if ids is None:ids=r["material_ids"]
            if r["material_ids"]!=ids or len(ids)!=3 or len(set(ids))!=3:issues.append("material identity "+label)
            metrics[stage]=pixels(directory/(label+".png"),w,h)
            metrics[stage]["draw_calls"]=r["draw_calls"];metrics[stage]["primitives"]=r["primitives"]
        b,c,a=[metrics[x] for x in ("baseline","candidate","restored")]
        peak_reduction=b["peak_pct"]-c["peak_pct"]
        brightness_reduction=b["encoded_intensity_median"]-c["encoded_intensity_median"]
        restored=abs(a["peak_pct"]-b["peak_pct"])<=1 and abs(a["encoded_intensity_median"]-b["encoded_intensity_median"])<=2
        if not restored:issues.append("A/B/A restore mismatch "+rows[i*3]["label"])
        # Exploratory screen only. Thresholds do not guarantee good art.
        eligible=(peak_reduction>=10 if b["peak_pct"]>=20 else peak_reduction>=-2) and 0<=brightness_reduction<=65 and c["encoded_intensity_median"]>=120
        pairs.append({"style":style,"comfort":comfort,"size":[w,h],"metrics":metrics,"peak_reduction_pp":peak_reduction,"encoded_intensity_reduction":brightness_reduction,"restored":restored,"eligible_for_visual_review":eligible})
    if sorted(p.name for p in directory.glob("*.png"))!=sorted(labels):issues.append("unexpected/missing image set")
    return {"pass":not issues,"issues":issues,"pairs":pairs,"screen_eligible":sum(p["eligible_for_visual_review"] for p in pairs),"limits":"Fixed ROI, gamma-encoded intensity proxy, not physical luminance or full-screen exposure. Software renderer; no human art or device certification. Integrated default verified by actual material sync; no aesthetic certification."}

def main():
    p=argparse.ArgumentParser();p.add_argument("directory",type=Path);p.add_argument("--out",type=Path,required=True);a=p.parse_args()
    try:r=audit(a.directory)
    except (OSError,ValueError,TypeError,IndexError,KeyError) as e:r={"pass":False,"issues":[str(e)]}
    a.out.write_text(json.dumps(r,indent=2)+"\n",encoding="utf-8")
    print(json.dumps({"pass":r["pass"],"issues":r["issues"],"screen_eligible":r.get("screen_eligible")}))
    return 0 if r["pass"] else 2
if __name__=="__main__":sys.exit(main())
