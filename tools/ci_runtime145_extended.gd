extends SceneTree
# DEV 145: extended wall-time sessions with isolated persistence. Production simulation remains
# enabled; the harness only performs legal stock/price actions and answers
# actual UI modals. No player save, forced customer target or manual delta.
const DURATION_US: int=600000000
const SAMPLE_US: int=15000000
const SESSIONS: int=3
const OUT_DIR: String="res://documentation/runtime145_extended"
const LONG_FRAME_US: int=100000
const SAVE_PREFIX: String="user://lcg_p05_qa_dev145_extended_"
func _initialize() -> void:
    call_deferred("_run")
func _settle() -> void:
    for i in range(4):
        await process_frame
        await RenderingServer.frame_post_draw
func _monitors() -> Dictionary:
    return {"memory_static_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC)),"objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))}
func _stock(shop: Node3D) -> int:
    var count: int=0
    for n in shop.get("stock"):
        count+=int(n)
    for n in shop.get("backroom_stock"):
        count+=int(n)
    return count+int(int(shop.get("carrying"))>=0)
func _point(shop: Node3D, phase: String, elapsed: int, purchases: int) -> Dictionary:
    var p: Dictionary=shop.call("_build_save_payload")
    var sample: Dictionary=_monitors()
    sample.merge({"phase":phase,"elapsed_us":elapsed,"day":int(p["day"]),"day_clock":float(p["day_clock"]),"cash":int(p["cash"]),"revenue":int(p["total_revenue"]),"wholesale":int(p["total_wholesale"]),"bonuses":int(p["total_goal_rewards"]),"sales":int(p["total_sales"]),"visitors":int(p["total_visitors"]),"ledger_days":(p["daily_history"] as Array).size(),"stock":_stock(shop),"purchases":purchases,"customer_phase":str(shop.get("customer_phase")),"focused":DisplayServer.window_is_focused(),"processing":shop.is_processing(),"physics_processing":shop.is_physics_processing()})
    sample["account_ok"]=int(sample["cash"])==80+int(sample["revenue"])-int(sample["wholesale"])+int(sample["bonuses"]) and int(sample["stock"])==purchases-int(sample["sales"])
    return sample
func _track(visitor: Node3D, active: Dictionary) -> void:
    if not is_instance_valid(visitor):
        return
    active[str(visitor.get_instance_id())]="customer"
    for path in ["CheckoutBasket","CheckoutBasket/SelectedItemPreview","PurchasedParcel"]:
        var child: Node=visitor.get_node_or_null(path)
        if is_instance_valid(child):
            active[str(child.get_instance_id())]=path
func _restock(shop: Node3D) -> int:
    var added: int=0
    for sku in range(3):
        if int((shop.get("stock") as Array)[sku])!=0 or not str(shop.call("_catalogue_buy_block",sku)).is_empty():
            continue
        var before: int=_stock(shop)
        if sku==1:
            if not str(shop.call("_backroom_buy_block",sku)).is_empty():
                continue
            if not bool(shop.call("_buy_to_backroom",sku)) or not bool(shop.call("_refill_from_backroom",sku)):
                return -1
        else:
            shop.call("_buy_product",sku)
            if int(shop.get("carrying"))!=sku:
                return -1
            shop.call("_stock_from_desk",sku)
        if _stock(shop)!=before+1 or int((shop.get("stock") as Array)[sku])!=1 or int(shop.get("carrying"))!=-1:
            return -1
        added+=1
    return added
func _run_session(shop: Node3D, session: int) -> Dictionary:
    shop.set_process(false)
    shop.set_physics_process(false)
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("relaxed_mode",false)
    shop.set("spoken_ui",false)
    shop.set("reduced_motion",false)
    shop.set("high_contrast",false)
    shop.set("soft_lighting",false)
    shop.set("large_text",false)
    shop.call("_apply_accessibility")
    var generator: RandomNumberGenerator=shop.get("rng")
    generator.seed=1452027
    var textile_rng: RandomNumberGenerator=shop.get("textile_variant_rng")
    textile_rng.seed=1452027
    var manager: Node=shop.get("ui_vfx")
    manager.call("reset_session_feedback")
    await _settle()
    var initial: Dictionary=_point(shop,"matched_start",0,0)
    var ok: bool=bool(initial["account_ok"]) and int(initial["stock"])==0 and int(initial["day"])==1 and int(initial["visitors"])==0
    for sku in range(3):
        var old_price: int=int((shop.get("prices") as Array)[sku])
        shop.call("_change_price",sku,int(shop.call("_supplier_cost",sku))+3-old_price)
    var purchases: int=_restock(shop)
    ok=ok and purchases>=0
    # The initial procurement removes old held/reserve models from the tree
    # and queues deletion. Measure this interval instead of interpreting a
    # synchronous pre-deletion sample as a settled running checkpoint.
    # Keep the independent zero-growth gate; archive all five observations.
    var startup_orphans: Array[int]=[int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))]
    for settle_frame in range(4):
        await process_frame
        await RenderingServer.frame_post_draw
        startup_orphans.append(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
    ok=ok and startup_orphans.back()<=int(initial["orphans"])
    print("DEV 145 STARTUP ORPHAN TRACE: session=",session," counts=",startup_orphans)
    var points: Array[Dictionary]=[]
    var frame_samples: Array[int]=[]
    var ids: Dictionary={}
    var pending: Dictionary={}
    var releases: Array[Dictionary]=[]
    var active: Dictionary={}
    var active_customer: int=0
    var natural_departures: int=0
    var forced_cleanup: int=0
    var phase_frames: Dictionary={}
    var started: int=Time.get_ticks_usec()
    var previous: int=started
    var next_sample: int=SAMPLE_US
    var next_interval: int=1000000
    var next_stock: int=0
    var focused_us: int=0
    var rendered_frames: int=0
    var worst_interval: int=0
    var bargaining: int=0
    var closed_reports: int=0
    var long_frames: Array[Dictionary]=[]
    var long_frame_count: int=0
    var last_action: String="startup"
    var last_action_us: int=0
    var last_action_cost_us: int=0
    var save_checks: Array[Dictionary]=[]
    shop.set_process(true)
    shop.set_physics_process(true)
    points.append(_point(shop,"live_start",0,purchases))
    ok=ok and bool(points[0]["account_ok"]) and int(points[0]["orphans"])<=int(initial["orphans"])
    while Time.get_ticks_usec()-started<DURATION_US:
        await RenderingServer.frame_post_draw
        var now: int=Time.get_ticks_usec()
        var elapsed: int=now-started
        var interval: int=now-previous
        previous=now
        rendered_frames+=1
        worst_interval=maxi(worst_interval,interval)
        if interval>=LONG_FRAME_US:
            long_frame_count+=1
            var entry: Dictionary={"elapsed_us":elapsed,"interval_us":interval,"phase":str(shop.get("customer_phase")),"day":int(shop.get("day")),"last_scripted_action":last_action,"last_action_age_us":now-last_action_us if last_action_us>0 else -1,"last_action_cost_us":last_action_cost_us,"focused":DisplayServer.window_is_focused()}
            # Keep a bounded top-100 list; count every long interval separately.
            long_frames.append(entry)
            long_frames.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return int(a["interval_us"])>int(b["interval_us"]))
            if long_frames.size()>100:
                long_frames.pop_back()
        if DisplayServer.window_is_focused():
            focused_us+=interval
        ok=ok and shop.is_processing() and shop.is_physics_processing() and is_equal_approx(Engine.time_scale,1.0)
        var visitor: Node3D=shop.get("customer")
        var current: int=visitor.get_instance_id() if is_instance_valid(visitor) else 0
        if active_customer!=0 and active_customer!=current:
            for id in active:
                pending[id]={"role":active[id],"deadline":rendered_frames+4}
            active.clear()
            natural_departures+=1
        active_customer=current
        if current!=0:
            _track(visitor,active)
            var phase: String=str(shop.get("customer_phase"))
            phase_frames[phase]=int(phase_frames.get(phase,0))+1
        for id in pending.keys():
            if rendered_frames>=int(pending[id]["deadline"]):
                var released: bool=not is_instance_id_valid(int(id))
                releases.append({"id":id,"role":pending[id]["role"],"released":released,"cleanup":false})
                ok=ok and released and not ids.has(id)
                ids[id]=true
                pending.erase(id)
        if (shop.get("customer_bargain_ui") as Control).visible:
            last_action="decline_bargain"
            last_action_us=Time.get_ticks_usec()
            shop.call("_decline_customer_bargain")
            last_action_cost_us=Time.get_ticks_usec()-last_action_us
            bargaining+=1
        if (shop.get("report_ui") as Control).visible:
            last_action="close_report"
            last_action_us=Time.get_ticks_usec()
            shop.call("_close_report")
            last_action_cost_us=Time.get_ticks_usec()-last_action_us
            if not (shop.get("report_ui") as Control).visible:
                closed_reports+=1
        if elapsed>=next_stock and current==0 and DisplayServer.window_is_focused() and not bool(shop.call("_world_ui_blocks_gameplay")):
            last_action="restock"
            last_action_us=Time.get_ticks_usec()
            var count: int=_restock(shop)
            last_action_cost_us=Time.get_ticks_usec()-last_action_us
            if count<0:
                ok=false
            else:
                purchases+=count
            next_stock=elapsed+2000000
        if elapsed>=next_interval and next_interval<=DURATION_US:
            frame_samples.append(interval)
            next_interval+=1000000
        if elapsed>=next_sample and next_sample<=DURATION_US:
            var p: Dictionary=_point(shop,"live_sample",elapsed,purchases)
            points.append(p)
            if next_sample%60000000==0:
                last_action="disk_checkpoint"
                last_action_us=Time.get_ticks_usec()
                var check: Dictionary=_disk_checkpoint(shop,elapsed)
                last_action_cost_us=Time.get_ticks_usec()-last_action_us
                save_checks.append(check)
                ok=ok and bool(check["pass"])
            ok=ok and bool(p["account_ok"]) and int(p["orphans"])<=int(initial["orphans"])
            next_sample+=SAMPLE_US
            print("DEV 145 REALTIME SAMPLE: session=",session," elapsed_us=",elapsed," day=",p["day"]," visitors=",p["visitors"]," sales=",p["sales"]," nodes=",p["nodes"]," orphans=",p["orphans"])
    var duration: int=Time.get_ticks_usec()-started
    shop.set_process(false)
    shop.set_physics_process(false)
    var end: Dictionary=_point(shop,"live_end",duration,purchases)
    # Track the final visitor before explicitly ending the measurement.
    # Do not classify controlled teardown as a naturally completed visit.
    var remaining: Node3D=shop.get("customer")
    if is_instance_valid(remaining):
        _track(remaining,active)
        forced_cleanup=1
    shop.call("_dismiss_customer")
    await _settle()
    for id in active:
        pending[id]={"role":active[id],"deadline":0}
    for id in pending:
        var released: bool=not is_instance_id_valid(int(id))
        releases.append({"id":id,"role":pending[id]["role"],"released":released,"cleanup":true})
        ok=ok and released and not ids.has(id)
        ids[id]=true
    var final_disk: Dictionary=_disk_checkpoint(shop,duration)
    save_checks.append(final_disk)
    ok=ok and bool(final_disk["pass"])
    # Reload persisted state into a separate newly instantiated scene in _run.
    # Do not reset or overwrite this session save here.
    manager.call("reset_session_feedback")
    await _settle()
    var settled: Dictionary=_monitors()
    ok=ok and int(settled["orphans"])<=int(initial["orphans"]) and int(end["orphans"])<=int(initial["orphans"]) and bool(end["account_ok"])
    # Coverage gates are distinct from proof of a gameplay defect: focus or
    # insufficient simulated progress may instead indicate CI limitations.
    var coverage: bool=duration>=DURATION_US and focused_us>=int(float(DURATION_US)*0.90) and points.size()==41 and frame_samples.size()==600 and save_checks.size()==11 and int(end["visitors"])>=2 and int(end["sales"])>=1 and closed_reports>=1
    print("DEV 145 REALTIME SESSION: session=",session," duration_us=",duration," samples=",points.size()," sales=",end["sales"]," coverage=",coverage," invariants=",ok)
    return {"session":session,"startup_orphan_trace":startup_orphans,"duration_us":duration,"focused_us":focused_us,"rendered_frames":rendered_frames,"sampled_frame_intervals_us":frame_samples,"worst_frame_interval_us":worst_interval,"initial":initial,"points":points,"end":end,"settled":settled,"save_checks":save_checks,"long_frame_count":long_frame_count,"long_frames":long_frames,"releases":releases,"phase_frames":phase_frames,"natural_departures":natural_departures,"forced_cleanup":forced_cleanup,"bargains_declined":bargaining,"reports_closed":closed_reports,"invariants_pass":ok,"coverage_pass":coverage}
# The exact same persisted fields are compared before/after the explicit
# checkpoint and after reconstruction. JSON canonicalization handles numeric
# representations returned by the JSON reader.
func _business_fields(p: Dictionary) -> Dictionary:
    var fields: Dictionary={}
    for key in ["cash","day","total_sales","total_visitors","total_revenue","total_wholesale","total_goal_rewards","stock","backroom_stock","carrying","prices","condition_shelf","condition_reserve","textile_stock_variants","textile_reserve_variants","supplier_remaining","daily_history","customer_purchase_counts","customer_visit_counts"]:
        if p.has(key):
            fields[key]=p[key]
    return fields
func _same(a: Dictionary,b: Dictionary) -> bool:
    return JSON.parse_string(JSON.stringify(a))==JSON.parse_string(JSON.stringify(b))
func _disk_checkpoint(shop: Node3D,elapsed: int) -> Dictionary:
    var path: String=str(shop.get("qa_isolated_save_path"))
    var before: Dictionary=_business_fields(shop.call("_build_save_payload"))
    var started: int=Time.get_ticks_usec()
    var wrote: bool=bool(shop.call("_save_game"))
    var write_us: int=Time.get_ticks_usec()-started
    var saved: Dictionary=shop.call("_select_valid_save_data",path)
    var disk: Dictionary=_business_fields(saved)
    return {"elapsed_us":elapsed,"write_us":write_us,"wrote":wrote,"file_exists":FileAccess.file_exists(path),"expected":before,"disk":disk,"pass":wrote and not saved.is_empty() and _same(before,disk)}
# The dependency graph is a bounded probe, not an enumeration of every
# Godot Resource, runtime-created material, shader or renderer allocation.
func _dependencies() -> Array[String]:
    var todo: Array[String]=["res://main.tscn"]
    var seen: Dictionary={}
    while not todo.is_empty():
        var path: String=todo.pop_back()
        if seen.has(path):
            continue
        seen[path]=true
        for encoded in ResourceLoader.get_dependencies(path):
            var parts: PackedStringArray=encoded.split("::")
            var dep: String=parts[parts.size()-1]
            if dep.begins_with("res://") and not seen.has(dep):
                todo.append(dep)
    var paths: Array[String]=[]
    for path in seen:
        paths.append(str(path))
    paths.sort()
    return paths
func _retention_sample(paths: Array[String]) -> Dictionary:
    var cached: Array[String]=[]
    for path in paths:
        if ResourceLoader.has_cached(path):
            cached.append(path)
    var sample: Dictionary=_monitors()
    sample["cached_dependency_paths"]=cached
    return sample
func _release_scene(shop: Node3D) -> Dictionary:
    var id: int=shop.get_instance_id()
    root.remove_child(shop)
    shop.free()
    await _settle()
    return {"instance_released":not is_instance_id_valid(id),"monitors":_monitors()}
func _run() -> void:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))!=OK:
        quit(1)
        return
    root.size=Vector2i(1280,720)
    var paths: Array[String]=_dependencies()
    var before: Dictionary=_retention_sample(paths)
    var sessions: Array[Dictionary]=[]
    var ok: bool=true
    for i in range(1,SESSIONS+1):
        var path: String=SAVE_PREFIX+str(OS.get_process_id())+"_"+str(i)+".json"
        # Never delete a pre-existing fixture or use a real player file.
        for suffix in ["",".bak",".pending",".draft"]:
            if FileAccess.file_exists(path+suffix):
                push_error("DEV145 EXTENDED isolated filename collision")
                quit(1)
                return
        var pre: Dictionary=_monitors()
        var scene: PackedScene=load("res://main.tscn") as PackedScene
        if scene==null:
            quit(1)
            return
        var shop: Node3D=scene.instantiate() as Node3D
        shop.set("qa_mode",true)
        shop.set("qa_isolated_save_path",path)
        root.add_child(shop)
        var record: Dictionary=await _run_session(shop,i)
        record["before_load"]=pre
        var saved: Dictionary=shop.call("_select_valid_save_data",path)
        var released: Dictionary=await _release_scene(shop)
        shop=null
        scene=null
        await _settle()
        record["after_unload"]=_retention_sample(paths)
        record["first_scene_released"]=released["instance_released"]
        # Fresh scene, same process, real disk read and production payload restore.
        scene=load("res://main.tscn") as PackedScene
        var restored: Node3D=scene.instantiate() as Node3D
        restored.set("qa_mode",true)
        restored.set("qa_isolated_save_path",path)
        root.add_child(restored)
        restored.set_process(false)
        restored.set_physics_process(false)
        var disk: Dictionary=restored.call("_select_valid_save_data",path)
        var applied: bool=not disk.is_empty() and bool(restored.call("_apply_save_payload",disk))
        if applied:
            restored.call("_recreate_shelf_views")
        await _settle()
        var expected: Dictionary=_business_fields(saved)
        var actual: Dictionary=_business_fields(restored.call("_build_save_payload"))
        record["restore"]={"applied":applied,"expected":expected,"actual":actual,"pass":applied and _same(expected,actual)}
        record["restored_scene"]=_monitors()
        var second: Dictionary=await _release_scene(restored)
        restored=null
        scene=null
        await _settle()
        record["after_reload_unload"]=_retention_sample(paths)
        for quiet_frame in range(60):
            await process_frame
            await RenderingServer.frame_post_draw
        record["after_quiet_frames"]=_retention_sample(paths)
        record["second_scene_released"]=second["instance_released"]
        var clean: bool=true
        for suffix in ["",".bak",".pending",".draft"]:
            if FileAccess.file_exists(path+suffix):
                var removed: bool=DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))==OK
                clean=removed and clean
            clean=clean and not FileAccess.file_exists(path+suffix)
        record["isolated_save_cleaned"]=clean
        var teardown: bool=true
        for stage in ["after_unload","after_reload_unload","after_quiet_frames"]:
            var p: Dictionary=record[stage]
            teardown=teardown and int(p["orphans"])<=int(before["orphans"]) and int(p["nodes"])==int(before["nodes"])
        record["teardown_pass"]=teardown
        ok=ok and bool(record["invariants_pass"]) and bool(record["coverage_pass"]) and bool(record["restore"]["pass"]) and bool(record["first_scene_released"]) and bool(record["second_scene_released"]) and teardown and clean
        sessions.append(record)
    var after: Dictionary=_retention_sample(paths)
    var file: FileAccess=FileAccess.open(OUT_DIR.path_join("runtime145_extended.json"),FileAccess.WRITE)
    if file==null:
        quit(1)
        return
    file.store_string(JSON.stringify({"schema":2,"scope":"600-second real-time sessions, production process and physics, isolated QA disk saves, explicit payload reconstruction; no human play, no hardware certification; long-frame association is not causation","duration_us_per_session":DURATION_US,"dependency_probe_paths":paths,"sessions":sessions,"before_scene":before,"after_scene":after,"pass":ok},"  "))
    file.close()
    print("DEV 145 EXTENDED PROFILE: sessions=",sessions.size()," pass=",ok)
    quit(0 if ok else 1)
