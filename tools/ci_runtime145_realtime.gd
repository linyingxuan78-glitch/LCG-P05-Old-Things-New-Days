extends SceneTree
# DEV 145: real wall-time repeated sessions. Production simulation remains
# enabled; the harness only performs legal stock/price actions and answers
# actual UI modals. No player save, forced customer target or manual delta.
const DURATION_US: int=180000000
const SAMPLE_US: int=15000000
const SESSIONS: int=3
const OUT_DIR: String="res://documentation/runtime145_realtime"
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
            shop.call("_decline_customer_bargain")
            bargaining+=1
        if (shop.get("report_ui") as Control).visible:
            shop.call("_close_report")
            closed_reports+=1
        if elapsed>=next_stock and current==0 and DisplayServer.window_is_focused() and not bool(shop.call("_world_ui_blocks_gameplay")):
            var count: int=_restock(shop)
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
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.call("_apply_accessibility")
    manager.call("reset_session_feedback")
    await _settle()
    var reset: Dictionary=_point(shop,"matched_reset",duration,0)
    ok=ok and int(end["orphans"])<=int(initial["orphans"]) and bool(end["account_ok"]) and bool(reset["account_ok"]) and int(reset["day"])==1 and int(reset["stock"])==0 and int(reset["visitors"])==0 and int(reset["orphans"])<=int(initial["orphans"])
    # Coverage gates are distinct from proof of a gameplay defect: focus or
    # insufficient simulated progress may instead indicate CI limitations.
    var coverage: bool=duration>=DURATION_US and focused_us>=int(float(DURATION_US)*0.90) and points.size()==13 and frame_samples.size()==180 and int(end["visitors"])>=2 and int(end["sales"])>=1 and closed_reports>=1
    print("DEV 145 REALTIME SESSION: session=",session," duration_us=",duration," samples=",points.size()," sales=",end["sales"]," coverage=",coverage," invariants=",ok)
    return {"session":session,"startup_orphan_trace":startup_orphans,"duration_us":duration,"focused_us":focused_us,"rendered_frames":rendered_frames,"sampled_frame_intervals_us":frame_samples,"worst_frame_interval_us":worst_interval,"initial":initial,"points":points,"end":end,"reset":reset,"releases":releases,"phase_frames":phase_frames,"natural_departures":natural_departures,"forced_cleanup":forced_cleanup,"bargains_declined":bargaining,"reports_closed":closed_reports,"invariants_pass":ok,"coverage_pass":coverage}
func _run() -> void:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))!=OK:
        quit(1)
        return
    root.size=Vector2i(1280,720)
    var before: Dictionary=_monitors()
    var scene: PackedScene=load("res://main.tscn") as PackedScene
    if scene==null:
        quit(1)
        return
    var shop: Node3D=scene.instantiate() as Node3D
    shop.set("qa_mode",true)
    root.add_child(shop)
    if not str(shop.get("qa_isolated_save_path")).is_empty():
        push_error("DEV 145 REALTIME requires nonpersistent QA mode")
        quit(1)
        return
    var sessions: Array[Dictionary]=[]
    var ok: bool=true
    for i in range(1,SESSIONS+1):
        var record: Dictionary=await _run_session(shop,i)
        sessions.append(record)
        ok=ok and bool(record["invariants_pass"]) and bool(record["coverage_pass"])
    root.remove_child(shop)
    shop.free()
    shop=null
    scene=null
    await _settle()
    var after: Dictionary=_monitors()
    ok=ok and int(after["orphans"])<=int(before["orphans"]) and sessions.size()==SESSIONS
    var file: FileAccess=FileAccess.open(OUT_DIR.path_join("runtime145_realtime.json"),FileAccess.WRITE)
    if file==null:
        quit(1)
        return
    file.store_string(JSON.stringify({"schema":1,"scope":"real elapsed time, original process and physics, QA silent/no disk, scripted stock and modal responses, not human play or hardware certification","duration_us_per_session":DURATION_US,"sessions":sessions,"before_scene":before,"after_scene":after,"pass":ok},"  "))
    file.close()
    print("DEV 145 REALTIME PROFILE: sessions=",sessions.size()," pass=",ok)
    quit(0 if ok else 1)
