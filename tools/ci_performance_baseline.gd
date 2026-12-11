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

func _sample(shop: Node, label: String, dimensions: Vector2i, mode: String, ledger_page: String = "") -> Dictionary:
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
    var ledger: Control = shop.get("ledger_ui") as Control
    if ledger.visible != (mode == "ledger"):
        push_error("PERF QA: wrong ledger visibility: " + label)
        return {}
    if mode == "ledger":
        var page: Control = shop.get(ledger_page) as Control
        if page == null or not page.is_visible_in_tree() or not bool(shop.call("_world_ui_blocks_gameplay")):
            push_error("PERF QA: wrong ledger page or simulation not paused: " + label)
            return {}
        if initial_nodes != int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)):
            push_error("PERF QA: node count changed during static ledger sampling: " + label)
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
        "ledger_page": ledger_page,
        "registered_accent_slots": slots.size(),
        "ambient_capacity": motes.multimesh.instance_count
    }
    print("PERF SAMPLE: " + JSON.stringify(result))
    return result

# Repeat real transactions in short deterministic sessions. Same-state
# title checkpoints exclude legitimate transient customer/merchandise nodes.
# Memory monitors are observational: caching and allocator retention are normal.
func _sample_stability(shop: Node) -> Dictionary:
    const CYCLES: int = 32
    const WARM_CYCLES: int = 4
    root.size = Vector2i(1280, 720)
    shop.set("relaxed_mode", true)
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    var manager: Node = shop.get("ui_vfx") as Node
    var slots: Dictionary = manager.get("accent_slots")
    var motes: MultiMeshInstance3D = shop.get("ambient_motes") as MultiMeshInstance3D
    var batch: MultiMesh = motes.multimesh
    var ids: Dictionary = {}
    for kind in slots:
        ids[kind] = (slots[kind] as Control).get_instance_id()
    var samples: Array[Dictionary] = []
    var start_us: int = Time.get_ticks_usec()
    var start_frames: int = Engine.get_frames_drawn()
    var reference_nodes: int = -1
    var reference_orphans: int = -1
    for cycle in range(CYCLES):
        # Seed the fixture, not player RNG: this is a fresh QA-only session.
        var generator: RandomNumberGenerator = shop.get("rng") as RandomNumberGenerator
        generator.seed = 53105
        shop.call("_new_game")
        shop.set("tutorial_active", false)
        shop.set("customer_timer", 1000000.0)
        shop.call("_toggle_desk")
        var desk: Control = shop.get("desk_ui") as Control
        if not desk.visible:
            push_error("STABILITY QA: desk did not open at cycle %d" % cycle)
            return {}
        var rows: Array = shop.get("desk_rows")
        (rows[0]["buy"] as Button).pressed.emit()
        if int(shop.get("carrying")) != 0:
            push_error("STABILITY QA: purchase failed at cycle %d" % cycle)
            return {}
        (rows[0]["stock"] as Button).pressed.emit()
        var stock: Array = shop.get("stock")
        if int(stock[0]) != 1 or int(shop.get("carrying")) != -1:
            push_error("STABILITY QA: stocking failed at cycle %d" % cycle)
            return {}
        await RenderingServer.frame_post_draw
        shop.call("_toggle_desk")
        shop.call("_spawn_customer")
        var visitor: Node3D = shop.get("customer") as Node3D
        if not is_instance_valid(visitor):
            push_error("STABILITY QA: customer failed to spawn")
            return {}
        shop.set("customer_target", 0)
        shop.set("customer_budget", 999)
        shop.set("customer_agreed_price", -1)
        await RenderingServer.frame_post_draw
        shop.call("_complete_sale")
        if int(shop.get("total_sales")) != 1 or int(stock[0]) != 0 or not visitor.has_node("PurchasedParcel"):
            push_error("STABILITY QA: checkout failed at cycle %d" % cycle)
            return {}
        shop.set("customer_phase", "paid_reaction")
        await RenderingServer.frame_post_draw
        shop.call("_dismiss_customer")
        shop.set("customer_timer", 1000000.0)
        shop.call("_toggle_desk")
        shop.call("_open_ledger")
        shop.call("_toggle_keepsake_album")
        if not bool(shop.get("keepsake_album_mode")):
            push_error("STABILITY QA: keepsake album failed to open")
            return {}
        await RenderingServer.frame_post_draw
        shop.call("_close_ledger")
        shop.call("_toggle_desk")
        shop.call("_finish_day")
        var report: Control = shop.get("report_ui") as Control
        if not report.visible or (shop.get("daily_history") as Array).size() != 1:
            push_error("STABILITY QA: closing report failed")
            return {}
        await RenderingServer.frame_post_draw
        shop.call("_close_report")
        if report.visible or int(shop.get("day")) != 2:
            push_error("STABILITY QA: next day failed")
            return {}
        shop.set("customer_timer", 1000000.0)
        await RenderingServer.frame_post_draw
        shop.call("_show_title")
        # Allow queued frees, killed tweens and render submissions to settle.
        for frame in range(3):
            await RenderingServer.frame_post_draw
        var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
        var orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
        var row: Dictionary = {
            "cycle": cycle + 1, "warmup": cycle < WARM_CYCLES,
            "nodes": nodes, "orphans": orphans,
            "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
            "resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
            "static_memory_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
            "video_memory_bytes": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
            "registered_tweens": get_processed_tweens().size(),
            "elapsed_ms": float(Time.get_ticks_usec() - start_us) / 1000.0
        }
        samples.append(row)
        print("STABILITY CHECKPOINT: " + JSON.stringify(row))
        if cycle == WARM_CYCLES:
            reference_nodes = nodes
            reference_orphans = orphans
        if cycle >= WARM_CYCLES and (nodes != reference_nodes or orphans != reference_orphans):
            push_error("STABILITY QA: same-state node/orphan count changed at cycle %d" % (cycle + 1))
            return {}
        if slots.size() != 14 or motes.multimesh != batch or motes.is_processing() or manager.is_processing() or bool(manager.get("milestone_active")) or manager.get("intro") != null or manager.get("milestone_tween") != null:
            push_error("STABILITY QA: feedback or ambient resources not recycled")
            return {}
        for kind in ids:
            var accent: Control = manager.call("accent_for", kind) as Control
            if accent == null or accent.get_instance_id() != int(ids[kind]) or accent.visible or bool(accent.get("active")) or accent.get("effect_tween") != null:
                push_error("STABILITY QA: slot changed or remained active: " + str(kind))
                return {}
        if is_instance_valid(visitor) or shop.get("customer") != null:
            push_error("STABILITY QA: retired customer remained alive")
            return {}
    return {
        "cycles": CYCLES, "warmup_cycles": WARM_CYCLES,
        "measured_cycles": CYCLES - WARM_CYCLES,
        "transactions": CYCLES, "day_rollovers": CYCLES,
        "elapsed_ms": float(Time.get_ticks_usec() - start_us) / 1000.0,
        "rendered_frames": Engine.get_frames_drawn() - start_frames,
        "reference_nodes": reference_nodes, "reference_orphans": reference_orphans,
        "samples": samples,
        "scope": "bounded rendered session churn; not multi-hour player soak or proof of zero memory leaks"
    }

# A single rendered campaign, distinct from the 32 fresh-session cycles.
# Fixed-size QA workload; no player telemetry, save writes or FPS target.
func _continuous_rendered_campaign(shop: Node) -> Dictionary:
    const DAYS: int = 8
    const PHASE_FRAMES: int = 30
    root.size = Vector2i(1280,720)
    var generator: RandomNumberGenerator = shop.get("rng") as RandomNumberGenerator
    generator.seed = 53108
    shop.set("relaxed_mode",true)
    shop.set("reduced_motion",false)
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_apply_accessibility")
    var manager: Node = shop.get("ui_vfx") as Node
    var slots: Dictionary = manager.get("accent_slots")
    var motes: MultiMeshInstance3D = shop.get("ambient_motes") as MultiMeshInstance3D
    var batch: MultiMesh = motes.multimesh
    var ids: Dictionary = {}
    for kind in slots:
        ids[kind] = (slots[kind] as Control).get_instance_id()
    var samples: Array[Dictionary] = []
    var start_us: int = Time.get_ticks_usec()
    var start_frames: int = Engine.get_frames_drawn()
    var expected_cash: int = int(shop.get("cash"))
    var expected_revenue: int = 0
    var expected_cost: int = 0
    for d in range(1,DAYS+1):
        if int(shop.get("day")) != d:
            push_error("RENDERED CAMPAIGN: wrong day")
            return {}
        shop.call("_toggle_desk")
        var desk: Control = shop.get("desk_ui") as Control
        if not desk.visible:
            push_error("RENDERED CAMPAIGN: desk not visible")
            return {}
        var cost: int = int(shop.call("_supplier_cost",0))
        var price: int = int((shop.get("prices") as Array)[0])
        shop.call("_buy_product",0)
        if int(shop.get("carrying")) != 0:
            push_error("RENDERED CAMPAIGN: purchase failed")
            return {}
        shop.call("_stock_from_desk",0)
        if int((shop.get("stock") as Array)[0]) != 1:
            push_error("RENDERED CAMPAIGN: stock failed")
            return {}
        shop.call("_toggle_desk")
        shop.call("_spawn_customer")
        var visitor: Node3D = shop.get("customer") as Node3D
        if not is_instance_valid(visitor):
            push_error("RENDERED CAMPAIGN: missing shopper")
            return {}
        # Controlled checkout, not a measurement of natural demand.
        shop.set("customer_target",0)
        shop.set("customer_budget",999)
        shop.set("customer_agreed_price",-1)
        await RenderingServer.frame_post_draw
        shop.call("_complete_sale")
        shop.set("customer_phase","paid_reaction")
        expected_cash += price-cost
        expected_revenue += price
        expected_cost += cost
        if int(shop.get("total_sales")) != d or int(shop.get("cash")) != expected_cash:
            push_error("RENDERED CAMPAIGN: sale accounting mismatch")
            return {}
        await RenderingServer.frame_post_draw
        shop.call("_dismiss_customer")
        shop.set("customer_timer",1000000.0)
        # Let queued frees settle; retain actual normal world rendering.
        for frame in range(3):
            await RenderingServer.frame_post_draw
        var world_times: Array[float] = []
        var last: int = Time.get_ticks_usec()
        for frame in range(PHASE_FRAMES):
            await RenderingServer.frame_post_draw
            var now: int = Time.get_ticks_usec()
            world_times.append(float(now-last)/1000.0)
            last = now
        if is_instance_valid(visitor) or shop.get("customer") != null:
            push_error("RENDERED CAMPAIGN: retired shopper retained")
            return {}
        shop.call("_toggle_desk")
        shop.call("_open_ledger")
        (shop.get("ledger_trend_button") as Button).pressed.emit()
        (shop.get("ledger_customer_button") as Button).pressed.emit()
        (shop.get("ledger_memory_button") as Button).pressed.emit()
        var memory: Control = shop.get("ledger_memory_panel") as Control
        if not memory.is_visible_in_tree():
            push_error("RENDERED CAMPAIGN: shopper memory unavailable")
            return {}
        for frame in range(3):
            await RenderingServer.frame_post_draw
        var before: Dictionary = shop.call("_build_save_payload")
        var rng_before: int = generator.state
        var steps_before: int = int(motes.get("step_count"))
        var nodes_before: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
        var ledger_times: Array[float] = []
        last = Time.get_ticks_usec()
        for frame in range(PHASE_FRAMES):
            await RenderingServer.frame_post_draw
            var now: int = Time.get_ticks_usec()
            ledger_times.append(float(now-last)/1000.0)
            last = now
        var nodes_after: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
        var orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
        if before != shop.call("_build_save_payload") or rng_before != generator.state or steps_before != int(motes.get("step_count")) or motes.is_processing() or motes.visible or nodes_before != nodes_after or orphans != 0:
            push_error("RENDERED CAMPAIGN: ledger state or resource invariant failed")
            return {}
        if slots.size() != 14 or motes.multimesh != batch:
            push_error("RENDERED CAMPAIGN: pool capacity changed")
            return {}
        for kind in ids:
            var accent: Control = manager.call("accent_for",kind) as Control
            if accent == null or accent.get_instance_id() != int(ids[kind]):
                push_error("RENDERED CAMPAIGN: accent identity changed")
                return {}
        world_times.sort()
        ledger_times.sort()
        var row: Dictionary = {
            "day":d,"sales":d,"cash":expected_cash,
            "world_frames":world_times.size(),"ledger_frames":ledger_times.size(),
            "world_p95_ms":_percentile(world_times,0.95),
            "ledger_p95_ms":_percentile(ledger_times,0.95),
            "nodes_before":nodes_before,"nodes_after":nodes_after,"orphans":orphans,
            "objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),
            "resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
            "static_memory_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC)),
            "registered_tweens":get_processed_tweens().size(),
            "weather":str(shop.get("day_event_id")),
            "elapsed_ms":float(Time.get_ticks_usec()-start_us)/1000.0
        }
        samples.append(row)
        print("RENDERED CAMPAIGN CHECKPOINT: "+JSON.stringify(row))
        shop.call("_close_ledger")
        shop.call("_toggle_desk")
        shop.call("_finish_day")
        var report: Control = shop.get("report_ui") as Control
        var history: Array = shop.get("daily_history")
        if not report.visible or history.size() != d or int(history.back()["sales"]) != 1 or int(history.back()["cash_change"]) != price-cost:
            push_error("RENDERED CAMPAIGN: report mismatch")
            return {}
        await RenderingServer.frame_post_draw
        shop.call("_close_report")
        shop.set("customer_timer",1000000.0)
        if report.visible or int(shop.get("day")) != d+1:
            push_error("RENDERED CAMPAIGN: rollover failed")
            return {}
        await RenderingServer.frame_post_draw
    var visits: int = 0
    var purchases: int = 0
    for value in shop.get("customer_visit_counts"):
        visits += int(value)
    for value in shop.get("customer_purchase_counts"):
        purchases += int(value)
    if visits != DAYS or purchases != DAYS or int(shop.get("total_revenue")) != expected_revenue or int(shop.get("total_wholesale")) != expected_cost or int(shop.get("cash")) != expected_cash:
        push_error("RENDERED CAMPAIGN: final cumulative accounts mismatch")
        return {}
    shop.call("_show_title")
    for frame in range(3):
        await RenderingServer.frame_post_draw
    return {"days":DAYS,"transactions":DAYS,"final_day":DAYS+1,
        "world_frames":DAYS*PHASE_FRAMES,"ledger_frames":DAYS*PHASE_FRAMES,
        "rendered_frames":Engine.get_frames_drawn()-start_frames,
        "elapsed_ms":float(Time.get_ticks_usec()-start_us)/1000.0,
        "samples":samples,
        "scope":"single bounded rendered campaign; controlled checkouts, not multi-hour soak or player FPS certification"}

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
    # Separate ledger samples preserve the original six-case comparison contract.
    # Use a deterministic populated QA fixture, with no player save or telemetry.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    shop.set("day", 3)
    shop.set("day_clock", 56.0)
    shop.set("customer_timer", 1000000.0)
    shop.set("day_event_id", "rain")
    shop.call("_apply_day_atmosphere")
    var events: Control = shop.get("secondhand_events") as Control
    events.call("new_day", 3, 0)
    events.set("goodwill", 4)
    var visits: Array = shop.get("customer_visit_counts")
    var purchases: Array = shop.get("customer_purchase_counts")
    visits[0] = 5
    purchases[0] = 3
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    (shop.get("ledger_customer_button") as Button).pressed.emit()
    (shop.get("ledger_memory_button") as Button).pressed.emit()
    var ledger_before: Dictionary = shop.call("_build_save_payload")
    var rng_before: int = (shop.get("rng") as RandomNumberGenerator).state
    var ledger_results: Array[Dictionary] = []
    for dimensions in [Vector2i(1280,720),Vector2i(1920,1080)]:
        # Memory and event pages have different label counts and content layout.
        for page in ["ledger_memory_panel","ledger_events_panel"]:
            if not (shop.get(page) as Control).visible:
                if page == "ledger_events_panel":
                    (shop.get("ledger_stock_button") as Button).pressed.emit()
                    (shop.get("ledger_events_button") as Button).pressed.emit()
                else:
                    (shop.get("ledger_customer_button") as Button).pressed.emit()
                    (shop.get("ledger_memory_button") as Button).pressed.emit()
            var label: String = "%dx%d_%s" % [dimensions.x, dimensions.y, page]
            var sample: Dictionary = await _sample(shop,label,dimensions,"ledger",page)
            if sample.is_empty():
                quit(1)
                return
            ledger_results.append(sample)
    if ledger_before != shop.call("_build_save_payload") or rng_before != (shop.get("rng") as RandomNumberGenerator).state:
        push_error("PERF QA: ledger rendering changed saved data or simulation RNG")
        quit(1)
        return
    shop.call("_close_ledger")
    shop.call("_toggle_desk")
    var stability: Dictionary = await _sample_stability(shop)
    if stability.is_empty():
        quit(1)
        return
    var campaign: Dictionary = await _continuous_rendered_campaign(shop)
    if campaign.is_empty():
        quit(1)
        return
    var payload: Dictionary = {
        "schema": 2, "stability": stability, "scope": "developer rendered idle baseline; not player FPS certification",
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
        "samples": results,
        "ledger_samples": ledger_results,
        "rendered_campaign": campaign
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
    print("LEDGER PERFORMANCE PASSED: 4 scenarios, 240 rendered frame intervals; unchanged save and RNG")
    print("RENDERED CAMPAIGN PASSED: 8 days, 8 transactions, 480 sampled rendered intervals")
    print("STABILITY QA PASSED: 32 rendered transaction/session cycles; 28 same-state measured checkpoints")
    quit(0)
