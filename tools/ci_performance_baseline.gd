extends SceneTree
## Developer-only rendered performance baseline. No player save, settings,
## online telemetry or frame-rate target. Run on the same device for comparisons.
const OUT: String = "res://documentation/windows_visual_previews/performance_baseline.json"
const WARMUP_FRAMES: int = 20
const SAMPLE_FRAMES: int = 60

func _initialize() -> void:
    call_deferred("_run")

func _percentile(values: Array[float], fraction: float) -> float:
    var index: int = clampi(ceili(float(values.size()) * fraction) - 1, 0, values.size() - 1)
    return values[index]

func _sample(shop: Node, label: String, dimensions: Vector2i, mode: String) -> Dictionary:
    root.size = dimensions
    for i in range(WARMUP_FRAMES):
        await RenderingServer.frame_post_draw
    if root.size != dimensions:
        push_error("PERF QA: unexpected window size: " + label)
        return {}
    var manager: Node = shop.get("ui_vfx") as Node
    var motes: MultiMeshInstance3D = shop.get("ambient_motes") as MultiMeshInstance3D
    var initial_steps: int = int(motes.get("step_count"))
    var initial_nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
    var initial_objects: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
    var initial_memory: int = int(Performance.get_monitor(Performance.MEMORY_STATIC))
    var slots: Dictionary = manager.get("accent_slots")
    var intervals: Array[float] = []
    var process_ms: Array[float] = []
    var draw_calls: Array[float] = []
    var last: int = Time.get_ticks_usec()
    for i in range(SAMPLE_FRAMES):
        await RenderingServer.frame_post_draw
        var now: int = Time.get_ticks_usec()
        intervals.append(float(now - last) / 1000.0)
        last = now
        process_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
        draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    intervals.sort()
    process_ms.sort()
    draw_calls.sort()
    var total_ms: float = 0.0
    for interval in intervals:
        total_ms += interval
    if total_ms <= 0.0 or slots.size() != 14 or motes.multimesh.instance_count != 12:
        push_error("PERF QA: missing samples or unexpected fixed pool capacity: " + label)
        return {}
    var desk: Control = shop.get("desk_ui") as Control
    if desk.visible != (mode == "desk") or bool(shop.get("reduced_motion")) != (mode == "comfort"):
        push_error("PERF QA: wrong scenario state: " + label)
        return {}
    if mode != "normal" and (motes.visible or motes.is_processing() or int(motes.get("step_count")) != initial_steps):
        push_error("PERF QA: ambient particles must stay idle in desk or comfort scenario")
        return {}
    var result: Dictionary = {
        "scenario": label, "width": dimensions.x, "height": dimensions.y,
        "mode": mode, "frames": intervals.size(), "warmup_frames": WARMUP_FRAMES,
        "mean_frame_ms": total_ms / float(intervals.size()),
        "p50_frame_ms": _percentile(intervals, 0.5),
        "p95_frame_ms": _percentile(intervals, 0.95),
        "max_frame_ms": intervals.back(),
        "observed_fps": 1000.0 * float(intervals.size()) / total_ms,
        "p95_engine_process_ms": _percentile(process_ms, 0.95),
        "p50_draw_calls": _percentile(draw_calls, 0.5),
        "node_count_before": initial_nodes,
        "node_count_after": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
        "object_count_before": initial_objects,
        "object_count_after": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
        "static_memory_bytes_before": initial_memory,
        "static_memory_bytes_after": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
        "video_memory_bytes": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
        "ambient_visible": motes.visible, "ambient_processing": motes.is_processing(),
        "ambient_updates": int(motes.get("step_count")) - initial_steps,
        "window_focused": DisplayServer.window_is_focused(),
        "registered_accent_slots": slots.size(),
        "ambient_capacity": motes.multimesh.instance_count
    }
    print("PERF SAMPLE: " + JSON.stringify(result))
    return result

func _run() -> void:
    var scene: PackedScene = load("res://main.tscn") as PackedScene
    if scene == null:
        push_error("PERF QA: missing main scene")
        quit(1)
        return
    root.size = Vector2i(1280, 720)
    var shop: Node = scene.instantiate()
    shop.set("qa_mode", true)
    root.add_child(shop)
    await create_timer(3.0).timeout
    shop.set("master_volume", 0.0)
    shop.set("ui_volume", 0.0)
    shop.set("sfx_volume", 0.0)
    shop.set("spoken_ui", false)
    shop.call("_apply_audio")
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("soft_lighting", false)
    shop.set("high_contrast", false)
    shop.set("large_text", false)
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    # Isolate repeatable idle shop rendering from unpredictable visitors.
    # Keep the normal shop process/physics and UI refresh loops enabled.
    shop.call("_dismiss_customer")
    shop.set("customer_timer", 1000000.0)
    var results: Array[Dictionary] = []
    for dimensions in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
        for mode in ["normal", "comfort", "desk"]:
            shop.set("reduced_motion", mode == "comfort")
            shop.call("_apply_accessibility")
            var desk: Control = shop.get("desk_ui") as Control
            if desk.visible != (mode == "desk"):
                shop.call("_toggle_desk")
            (shop.get("ui_vfx") as Node).call("reset_session_feedback")
            var label: String = "%dx%d_%s" % [dimensions.x, dimensions.y, mode]
            var sample: Dictionary = await _sample(shop, label, dimensions, mode)
            if sample.is_empty():
                quit(1)
                return
            results.append(sample)
    var payload: Dictionary = {
        "schema": 1, "scope": "developer rendered idle baseline; not player FPS certification",
        "commit": OS.get_environment("GITHUB_SHA"),
        "engine": Engine.get_version_info()["string"],
        "os": OS.get_name(), "processor": OS.get_processor_name(),
        "logical_processors": OS.get_processor_count(),
        "gpu": RenderingServer.get_video_adapter_name(),
        "gpu_vendor": RenderingServer.get_video_adapter_vendor(),
        "rendering_method": RenderingServer.get_current_rendering_method(),
        "vsync_mode": int(DisplayServer.window_get_vsync_mode()),
        "max_fps": Engine.max_fps, "audio": "muted; Dummy driver in CI",
        "notes": "Frame intervals include renderer/OS pacing. Static/video memory are engine counters, not process RSS/VRAM residency. Zero counters may be unsupported. No FPS pass threshold.",
        "samples": results
    }
    var output_path: String = ProjectSettings.globalize_path(OUT)
    if DirAccess.make_dir_recursive_absolute(output_path.get_base_dir()) != OK:
        push_error("PERF QA: cannot create output directory")
        quit(1)
        return
    var file: FileAccess = FileAccess.open(output_path, FileAccess.WRITE)
    if file == null:
        push_error("PERF QA: cannot write JSON")
        quit(1)
        return
    file.store_string(JSON.stringify(payload, "  "))
    file.close()
    root.remove_child(shop)
    shop.free()
    shop = null
    scene = null
    await process_frame
    await process_frame
    print("PERFORMANCE BASELINE PASSED: 6 scenarios, 360 rendered frame intervals")
    quit(0)
