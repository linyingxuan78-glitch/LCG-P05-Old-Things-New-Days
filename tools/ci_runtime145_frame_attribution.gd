extends SceneTree
# DEV 145: fixed-size streaming observations, separate process per condition.
# No arrays of historical measurements, no production changes or real player save.
const OUT_DIR: String = "res://documentation/runtime145_frame_attribution"
const CYCLES: int = 8
const WARMUP: int = 2
const QUIET_FRAMES: int = 60
var mode: String = ""
var sink: FileAccess
var baseline_nodes: int = 0
var baseline_orphans: int = 0
var ok: bool = true

func _initialize() -> void:
    call_deferred("_run")

func _sample(cycle: int, stage: String, released: bool = true) -> void:
    # Read allocator before constructing the transient record.
    var bytes: int = int(Performance.get_monitor(Performance.MEMORY_STATIC))
    var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
    var orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    var resources: int = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
    var objects: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
    var cached: bool = ResourceLoader.has_cached("res://scripts/shop.gd")
    var scene_cached: bool = ResourceLoader.has_cached("res://main.tscn")
    if stage == "baseline":
        baseline_nodes = nodes
        baseline_orphans = orphans
        ok = ok and orphans == 0
    if stage in ["pre", "unload", "quiet", "final"]:
        ok = ok and nodes == baseline_nodes and orphans == baseline_orphans and released
    sink.store_line(JSON.stringify({"kind":"memory","mode":mode,"cycle":cycle,"stage":stage,"warmup":cycle>0 and cycle<=WARMUP,"memory_static_bytes":bytes,"nodes":nodes,"orphans":orphans,"objects":objects,"resources":resources,"shop_script_cached":cached,"main_scene_cached":scene_cached,"instance_released":released}))
    sink.flush()

func _settle(frames: int) -> void:
    for i in range(frames):
        await process_frame
        await RenderingServer.frame_post_draw

func _stock_total(shop: Node3D) -> int:
    var count: int = 0
    for n in shop.get("stock"):
        count += int(n)
    for n in shop.get("backroom_stock"):
        count += int(n)
    return count + int(int(shop.get("carrying")) >= 0)

# Fixed-size, same-scene consecutive rendered-frame windows; no historical
# array accumulation. Rendering counters are observational, not GPU time.
func _render_window(count: int) -> Array[Dictionary]:
    var rows: Array[Dictionary] = []
    var previous: int = Time.get_ticks_usec()
    for i in range(count):
        await RenderingServer.frame_post_draw
        var now: int = Time.get_ticks_usec()
        rows.append({"interval_us":now-previous,"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),"objects":int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))})
        previous = now
    return rows

func _slot(shop: Node3D, cycle: int, sku: int, leg: int) -> void:
    # Separate the synchronous call from time until the next rendered frame.
    # Matched no-op slots in the two controls use the same instrumentation.
    var action: String = "buy" if leg == 0 else "place"
    if sku == 1:
        action = "reserve_buy" if leg == 0 else "reserve_refill"
    await RenderingServer.frame_post_draw
    var before: Array[Dictionary] = await _render_window(5)
    var start: int = Time.get_ticks_usec()
    var success: bool = true
    if mode == "restock":
        if leg == 0:
            if sku == 1:
                success = bool(shop.call("_buy_to_backroom",sku))
            else:
                shop.call("_buy_product",sku)
                success = int(shop.get("carrying")) == sku
        elif sku == 1:
            success = bool(shop.call("_refill_from_backroom",sku))
        else:
            shop.call("_stock_from_desk",sku)
            success = int((shop.get("stock") as Array)[sku]) == 1 and int(shop.get("carrying")) == -1
    var cpu_us: int = Time.get_ticks_usec()-start
    await RenderingServer.frame_post_draw
    var next_draw_us: int = Time.get_ticks_usec()-start
    var first_draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    var first_primitives: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    var after: Array[Dictionary] = await _render_window(5)
    await _settle(20)
    await RenderingServer.frame_post_draw
    var settled: Array[Dictionary] = await _render_window(5)
    ok = ok and success
    sink.store_line(JSON.stringify({"kind":"slot","mode":mode,"cycle":cycle,"warmup":cycle<=WARMUP,"sku":sku,"leg":leg,"action":action,"performed":mode=="restock","success":success,"cpu_us":cpu_us,"next_draw_us":next_draw_us,"before_frames":before,"after_frames":after,"settled_frames":settled,"first_draw_calls":first_draw_calls,"first_primitives":first_primitives}))
    sink.flush()
    await _settle(4)

func _run_cycle(cycle: int) -> void:
    _sample(cycle,"pre")
    var scene: PackedScene = null
    var shop: Node3D = null
    var instance_id: int = 0
    if mode != "no_scene":
        scene = load("res://main.tscn") as PackedScene
        if scene == null:
            ok = false
            return
        shop = scene.instantiate() as Node3D
        shop.set("qa_mode",true)
        root.add_child(shop)
        instance_id = shop.get_instance_id()
        shop.set_process(false)
        shop.set_physics_process(false)
        if not str(shop.get("qa_isolated_save_path")).is_empty():
            ok = false
            root.remove_child(shop)
            shop.free()
            return
        shop.call("_new_game")
        shop.set("tutorial_active",false)
        shop.set("spoken_ui",false)
        shop.set("high_contrast",false)
        shop.set("soft_lighting",false)
        shop.set("reduced_motion",false)
        shop.call("_apply_accessibility")
        var rng: RandomNumberGenerator = shop.get("rng")
        rng.seed = 1452027
        var textile_rng: RandomNumberGenerator = shop.get("textile_variant_rng")
        textile_rng.seed = 1452027
        shop.get("ui_vfx").call("reset_session_feedback")
    await _settle(4)
    _sample(cycle,"loaded")
    for sku in range(3):
        for leg in range(2):
            await _slot(shop,cycle,sku,leg)
    if mode != "no_scene":
        var p: Dictionary = shop.call("_build_save_payload")
        var expected_stock: int = 3 if mode=="restock" else 0
        var business_ok: bool = _stock_total(shop)==expected_stock and int(p["total_sales"])==0 and int(p["total_visitors"])==0 and int(p["cash"])==80-int(p["total_wholesale"]) and int(p["day"])==1
        ok = ok and business_ok
        sink.store_line(JSON.stringify({"kind":"business","mode":mode,"cycle":cycle,"stock":_stock_total(shop),"expected_stock":expected_stock,"cash":int(p["cash"]),"wholesale":int(p["total_wholesale"]),"sales":int(p["total_sales"]),"visitors":int(p["total_visitors"]),"day":int(p["day"]),"pass":business_ok}))
        sink.flush()
    _sample(cycle,"worked")
    if is_instance_valid(shop):
        root.remove_child(shop)
        shop.free()
        shop = null
    scene = null
    await _settle(4)
    var released: bool = instance_id==0 or not is_instance_id_valid(instance_id)
    _sample(cycle,"unload",released)
    await _settle(QUIET_FRAMES)
    _sample(cycle,"quiet",released)

func _run() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    if args.size()!=1 or not args[0] in ["no_scene","empty_shop","restock"]:
        push_error("DEV 145 FRAME ATTRIBUTION requires one approved condition")
        quit(1)
        return
    mode = args[0]
    root.size = Vector2i(1280,720)
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))!=OK:
        quit(1)
        return
    sink = FileAccess.open(OUT_DIR.path_join(mode+".jsonl"),FileAccess.WRITE)
    if sink == null:
        quit(1)
        return
    await _settle(4)
    _sample(0,"baseline")
    for cycle in range(1,CYCLES+1):
        await _run_cycle(cycle)
    _sample(0,"final")
    sink.store_line(JSON.stringify({"kind":"result","mode":mode,"cycles":CYCLES,"warmup_cycles":WARMUP,"quiet_frames":QUIET_FRAMES,"pass":ok}))
    sink.close()
    print("DEV 145 FRAME ATTRIBUTION PROFILE: mode=",mode," cycles=",CYCLES," pass=",ok)
    quit(0 if ok else 1)
