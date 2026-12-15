#!/usr/bin/env python3
"""DEV145 matched rendered-frame windows; no attribution to GPU from wall time."""
import argparse, json, statistics, sys
from pathlib import Path
from dev145_isolated_review import audit, stats, MODES

def review(directory):
    report=audit(directory)
    for mode in MODES:
        rows=[json.loads(x) for x in (directory/(mode+".jsonl")).read_text().splitlines() if x.strip()]
        slots=[r for r in rows if r["kind"]=="slot"]
        measured=[r for r in slots if not r["warmup"]]
        for r in slots:
            for key in ("before_frames","after_frames","settled_frames"):
                frames=r[key]
                if len(frames)!=5 or any(type(f[k]) is not int or f[k]<(1 if k=="interval_us" else 0) for f in frames for k in ("interval_us","draw_calls","primitives","objects")):
                    report["issues"].append(f"{mode}: invalid {key} cycle {r['cycle']}")
            if any(type(r[k]) is not int or r[k]<0 for k in ("first_draw_calls","first_primitives")):
                report["issues"].append(f"{mode}: invalid first-frame monitors")
        def summary(rs):
            result={}
            for key in ("before_frames","after_frames","settled_frames"):
                frames=[f for r in rs for f in r[key]]
                result[key]={k:stats([f[k] for f in frames]) for k in ("interval_us","draw_calls","primitives","objects")}
            result["first_draw_us"]=stats([r["next_draw_us"] for r in rs])
            result["first_draw_calls"]=stats([r["first_draw_calls"] for r in rs])
            result["first_primitives"]=stats([r["first_primitives"] for r in rs])
            result["sync_us"]=stats([r["cpu_us"] for r in rs])
            result["first_minus_before_median_us"]=stats([r["next_draw_us"]-statistics.median(f["interval_us"] for f in r["before_frames"]) for r in rs])
            result["settled_minus_before_median_us"]=stats([statistics.median(f["interval_us"] for f in r["settled_frames"])-statistics.median(f["interval_us"] for f in r["before_frames"]) for r in rs])
            return result
        report["groups"][mode]["matched_windows"]=summary(measured)
        report["groups"][mode]["matched_by_action"]={a:summary([r for r in measured if r["action"]==a]) for a in ("buy","place","reserve_buy","reserve_refill")}
    report["pass"]=not report["issues"]
    report["scope_note"]="Same-scene pre/action/post windows; render counters and wall time only; no exclusive GPU attribution; inventory and animation may change during actions."
    return report

def main():
    p=argparse.ArgumentParser();p.add_argument("directory",type=Path);p.add_argument("--out",type=Path,required=True);a=p.parse_args()
    try:r=review(a.directory)
    except (OSError,ValueError,TypeError,KeyError,IndexError,statistics.StatisticsError) as e:r={"pass":False,"issues":[str(e)]}
    a.out.write_text(json.dumps(r,indent=2)+"\n",encoding="utf-8");print(json.dumps({"pass":r["pass"],"issues":r["issues"]}));return 0 if r["pass"] else 2
if __name__=="__main__":sys.exit(main())
