"""Developer-only performance evidence summary; no player FPS certification."""
import argparse
import json
import math
from pathlib import Path

ENV = ("engine", "os", "processor", "logical_processors", "gpu",
       "gpu_vendor", "rendering_method", "vsync_mode", "max_fps", "audio")
METRICS = ("nodes", "orphans", "objects", "resources", "static_memory_bytes",
           "video_memory_bytes", "registered_tweens")
SCENARIOS = {f"{w}x{h}_{m}" for w,h in ((1280,720),(1920,1080))
             for m in ("normal","comfort","desk")}

def require(condition, message):
    if not condition:
        raise ValueError(message)

def scenario_map(report):
    rows = report["samples"]
    result = {r["scenario"]: r for r in rows}
    require(len(rows) == 6 and set(result) == SCENARIOS, "Invalid scenario set")
    for label, row in result.items():
        require(row["frames"] == 60 and row["warmup_frames"] == 20, label + ": invalid sample size")
        require(label == f'{row["width"]}x{row["height"]}_{row["mode"]}', label + ": inconsistent dimensions or mode")
        for k in ("observed_fps", "mean_frame_ms", "p50_frame_ms", "p95_frame_ms", "max_frame_ms"):
            require(math.isfinite(row[k]) and row[k] > 0, label + ": invalid " + k)
        require(row["p50_frame_ms"] <= row["p95_frame_ms"] <= row["max_frame_ms"], label + ": invalid percentiles")
    return result

LEDGER_SCENARIOS = {f"{w}x{h}_{page}" for w,h in ((1280,720),(1920,1080))
                    for page in ("ledger_memory_panel","ledger_events_panel")}

def ledger_scenario_map(report):
    # Older schema-2 reports remain readable; the current CI requires all four.
    if "ledger_samples" not in report:
        return {}
    rows = report["ledger_samples"]
    result = {r["scenario"]: r for r in rows}
    require(len(rows) == 4 and set(result) == LEDGER_SCENARIOS, "Invalid ledger scenario set")
    for label, row in result.items():
        require(row["mode"] == "ledger" and label == f'{row["width"]}x{row["height"]}_{row["ledger_page"]}', label + ": invalid ledger mode")
        require(row["frames"] == 60 and row["warmup_frames"] == 20, label + ": invalid ledger sample size")
        require(row["node_count_before"] == row["node_count_after"], label + ": ledger node count changed")
        require(not row["ambient_visible"] and not row["ambient_processing"] and row["ambient_updates"] == 0, label + ": ambient effect not suspended")
        require(row["registered_accent_slots"] == 14 and row["ambient_capacity"] == 12, label + ": unexpected pool capacity")
        for k in ("observed_fps","mean_frame_ms","p50_frame_ms","p95_frame_ms","max_frame_ms"):
            require(math.isfinite(row[k]) and row[k] > 0, label + ": invalid " + k)
        require(row["p50_frame_ms"] <= row["p95_frame_ms"] <= row["max_frame_ms"], label + ": invalid percentiles")
    return result

def summarize(report):
    require(report["schema"] == 2, "Stability report schema 2 required")
    scenarios = scenario_map(report)
    ledger = ledger_scenario_map(report)
    s = report["stability"]
    require((s["cycles"], s["warmup_cycles"], s["measured_cycles"]) == (32,4,28), "Invalid stability cycle counts")
    require(s["transactions"] == 32 and s["day_rollovers"] == 32 and s["rendered_frames"] >= 288, "Incomplete stability workload")
    require(math.isfinite(s["elapsed_ms"]) and s["elapsed_ms"] > 0, "Invalid stability elapsed time")
    rows = s["samples"]
    require(len(rows) == 32, "Missing stability checkpoints")
    for i, row in enumerate(rows,1):
        require(row["cycle"] == i and row["warmup"] == (i <= 4), "Invalid checkpoint order")
        for k in METRICS:
            require(isinstance(row[k], int) and row[k] >= 0, "Invalid resource count: " + k)
    measured = rows[4:]
    for row in measured:
        require(row["nodes"] == s["reference_nodes"], "Same-state node count changed")
        require(row["orphans"] == s["reference_orphans"] == 0, "Orphan nodes at settled checkpoint")
        require(row["registered_tweens"] == 0, "Residual registered Tween at settled checkpoint")
    stats = {}
    for k in METRICS:
        values = [r[k] for r in measured]
        stats[k] = {"first":values[0], "last":values[-1],
                    "min":min(values), "max":max(values),
                    "change":values[-1]-values[0]}
    return {
        "schema": 1, "commit": report["commit"],
        "environment": {k:report[k] for k in ENV},
        "status": "bounded_stability_pass",
        "scope": "32 accelerated cycles, not a multi-hour soak; no absolute FPS gate",
        "stability": {"cycles":32, "measured_checkpoints":28,
                      "elapsed_ms":s["elapsed_ms"], "rendered_frames":s["rendered_frames"],
                      "metrics":stats},
        "scenarios": {label:{k:row[k] for k in
                         ("observed_fps","p95_frame_ms","p95_engine_process_ms","p50_draw_calls",
                          "node_count_before","node_count_after","window_focused","ambient_updates")}
                      for label,row in scenarios.items()},
        "ledger_scenarios": {label:{k:row[k] for k in
                               ("observed_fps","p95_frame_ms","p95_engine_process_ms","p50_draw_calls",
                                "node_count_before","node_count_after","ambient_updates","window_focused")}
                             for label,row in ledger.items()},
        "limitations": ["Engine memory counters are not process RSS or hardware VRAM residency.",
                        "Object and memory variation is observational, not a leak certification.",
                        "Hosted renderer measurements do not certify player-device performance."]
    }

def compare(previous, current):
    """Suppress percentage deltas unless recorded environment and scenario settings match."""
    a, b = scenario_map(previous), scenario_map(current)
    differences = [k for k in ENV if k not in previous or k not in current or previous[k] != current[k]]
    for label in sorted(SCENARIOS):
        for k in ("width","height","mode","frames","warmup_frames","window_focused","ambient_visible","ambient_processing"):
            if k not in a[label] or k not in b[label] or a[label][k] != b[label][k]:
                differences.append(label + ":" + k)
    if differences:
        return {"status":"not_comparable", "differences":differences,
                "note":"No performance delta calculated across different recorded environments or scenario conditions."}
    return {"status":"matched_metadata_observational",
            "note":"Recorded metadata match does not prove the same physical host or causal improvement; repeated controlled runs are needed.",
            "scenarios": {label:{
                "fps_change_pct":100*(b[label]["observed_fps"]/a[label]["observed_fps"]-1),
                "p95_frame_ms_change_pct":100*(b[label]["p95_frame_ms"]/a[label]["p95_frame_ms"]-1)}
                for label in sorted(SCENARIOS)}}

def self_test(report):
    from copy import deepcopy
    summary = summarize(report)
    require(summary["stability"]["metrics"]["registered_tweens"]["max"] == 0, "Unexpected Tween maximum")
    same = compare(report, report)
    require(same["status"] == "matched_metadata_observational", "Equal metadata rejected")
    require(all(v["fps_change_pct"] == 0 and v["p95_frame_ms_change_pct"] == 0 for v in same["scenarios"].values()), "Identity comparison not zero")
    changed = deepcopy(report)
    changed["processor"] += " (test mismatch)"
    require(compare(report, changed)["status"] == "not_comparable", "CPU mismatch accepted")
    changed = deepcopy(report)
    changed["samples"][0]["window_focused"] = not changed["samples"][0]["window_focused"]
    require(compare(report, changed)["status"] == "not_comparable", "Focus mismatch accepted")
    if "ledger_samples" in report:
        for metric in ("ambient_updates","node_count_after"):
            changed = deepcopy(report)
            changed["ledger_samples"][0][metric] += 1
            try:
                summarize(changed)
            except ValueError:
                pass
            else:
                raise ValueError("Ledger negative self-test accepted: " + metric)
    for metric in ("orphans","registered_tweens","nodes"):
        changed = deepcopy(report)
        changed["stability"]["samples"][-1][metric] += 1
        try:
            summarize(changed)
        except ValueError:
            pass
        else:
            raise ValueError("Negative self-test accepted: " + metric)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=Path)
    parser.add_argument("--previous", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    report = json.loads(args.report.read_text(encoding="utf-8"))
    summary = summarize(report)
    if args.self_test:
        self_test(report)
        print("PERFORMANCE ASSESSMENT SELF-TEST PASSED")
    if args.previous:
        summary["comparison"] = compare(json.loads(args.previous.read_text(encoding="utf-8")), report)
    args.output.write_text(json.dumps(summary, indent=2, allow_nan=False) + "\n", encoding="utf-8")
    print("PERFORMANCE ASSESSMENT PASSED: zero settled orphans/Tweens; 28 checkpoints summarized")

if __name__ == "__main__":
    main()
