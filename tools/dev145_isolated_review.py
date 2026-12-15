#!/usr/bin/env python3
"""DEV145 matched, streaming memory and action timing audit. No leak/FPS certification."""
import argparse, json, statistics, math, sys
from pathlib import Path
MODES=("no_scene","empty_shop","restock")
STAGES=("pre","loaded","worked","unload","quiet")
COUNTERS=("memory_static_bytes","nodes","orphans","objects","resources")

def stats(values):
    a=sorted(values)
    return {"n":len(a),"median":statistics.median(a),"p95":a[math.ceil(.95*len(a))-1],"max":a[-1]}

def audit(directory):
    issues=[]; groups={}
    def require(test,message):
        if not test: issues.append(message)
    for mode in MODES:
        rows=[json.loads(line) for line in (directory/(mode+".jsonl")).read_text().splitlines() if line.strip()]
        require(all(r["mode"]==mode for r in rows),mode+": condition mix")
        mem=[r for r in rows if r["kind"]=="memory"]
        slots=[r for r in rows if r["kind"]=="slot"]
        biz=[r for r in rows if r["kind"]=="business"]
        result=[r for r in rows if r["kind"]=="result"]
        require(len(rows)==len(mem)+len(slots)+len(biz)+len(result),mode+": unknown rows")
        require([(r["cycle"],r["stage"]) for r in mem]==[(0,"baseline")]+[(i,s) for i in range(1,9) for s in STAGES]+[(0,"final")],mode+": ordered memory checkpoints")
        require([(r["cycle"],r["sku"],r["leg"]) for r in slots]==[(i,j,k) for i in range(1,9) for j in range(3) for k in range(2)],mode+": ordered action slots")
        require(len(result)==1 and rows[-1]==result[0] and result[0]["cycles"]==8 and result[0]["warmup_cycles"]==2 and result[0]["quiet_frames"]==60 and result[0]["pass"] is True,mode+": engine gate")
        require(all(all(type(r[k]) is int and r[k]>=0 for k in COUNTERS) for r in mem),mode+": monitor values")
        base=mem[0]; final=mem[-1]
        require(base["orphans"]==0,mode+": baseline orphans")
        for r in mem:
            require(r["warmup"]==(0<r["cycle"]<=2),mode+": memory warmup")
            if r["stage"] in ("pre","unload","quiet","final"):
                require(r["nodes"]==base["nodes"] and r["orphans"]==base["orphans"] and r["instance_released"] is True,mode+f": teardown {r['cycle']} {r['stage']}")
        for r in slots:
            require(r["warmup"]==(r["cycle"]<=2) and r["performed"]==(mode=="restock") and r["success"] is True and type(r["cpu_us"]) is int and type(r["next_draw_us"]) is int and 0<=r["cpu_us"]<=r["next_draw_us"] and r["next_draw_us"]>0,mode+": slot timing")
        require([r["cycle"] for r in biz]==([] if mode=="no_scene" else list(range(1,9))),mode+": business coverage")
        for r in biz:
            require(r["pass"] is True and r["day"]==1 and r["stock"]==r["expected_stock"]==(3 if mode=="restock" else 0) and r["sales"]==r["visitors"]==0 and r["cash"]==80-r["wholesale"],mode+": business integrity")
        quiet=[r for r in mem if r["stage"]=="quiet" and not r["warmup"]]
        measured=[r for r in slots if not r["warmup"]]
        actions={}
        for action in ("buy","place","reserve_buy","reserve_refill"):
            selected=[r for r in measured if r["action"]==action]
            if selected: actions[action]={"cpu_us":stats([r["cpu_us"] for r in selected]),"next_draw_us":stats([r["next_draw_us"] for r in selected])}
        require(len(quiet)==6 and len(measured)==36,mode+": measured coverage")
        groups[mode]={"baseline":base,"final":final,"quiet_measured":quiet,"quiet_growth_bytes":quiet[-1]["memory_static_bytes"]-quiet[0]["memory_static_bytes"],"final_retained_bytes":final["memory_static_bytes"]-base["memory_static_bytes"],"actions":actions,"measured_cpu_us":stats([r["cpu_us"] for r in measured]),"measured_next_draw_us":stats([r["next_draw_us"] for r in measured])}
    return {"pass":not issues,"issues":issues,"groups":groups,"limits":"Separate processes; fixed frame controls; no naturally advancing customers or disk writes. Static allocator, not RSS/VRAM. No leak-free claim. Action-to-next-draw includes renderer and scheduling; not a GPU profiler."}

def main():
    p=argparse.ArgumentParser();p.add_argument("directory",type=Path);p.add_argument("--out",type=Path,required=True);a=p.parse_args()
    try: r=audit(a.directory)
    except (OSError,ValueError,TypeError,KeyError,IndexError,statistics.StatisticsError) as e:r={"pass":False,"issues":[f"incomplete evidence: {e}"]}
    a.out.write_text(json.dumps(r,indent=2)+"\n",encoding="utf-8");print(json.dumps({"pass":r["pass"],"issues":r["issues"]}));return 0 if r["pass"] else 2
if __name__=="__main__": sys.exit(main())
