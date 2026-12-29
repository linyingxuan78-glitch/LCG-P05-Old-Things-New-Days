extends SceneTree
## Developer-only render capture for W3 visual QA.
## Uses qa_mode so personal saves and preferences are not read or written.
## Not a player feature, store screenshot, or evidence of human playability.

const OUT_DIR: String = "res://documentation/windows_visual_previews"
const PlacementPreview = preload("res://scripts/renovation_placement_preview.gd")
const CalibratedLayout = preload("res://scripts/renovation_calibrated_layout.gd")
const OwnedPlacement = preload("res://scripts/renovation_placement.gd")
const OwnedPurchase = preload("res://scripts/renovation_purchase_guard.gd")
const OwnedRecords = preload("res://scripts/renovation_ownership.gd")
const RetailSightline = preload("res://scripts/retail_sightline_audit.gd")
const RetailAssetTrial = preload("res://scripts/retail_asset_trial.gd")
const MeasuredSession = preload("res://scripts/retail_measured_session.gd")

func _initialize() -> void:
    call_deferred("_run_capture")

func _capture(label: String, expected_size: Vector2i) -> bool:
    # Godot 4.4 recommends capturing after frame_post_draw.
    await RenderingServer.frame_post_draw
    var img: Image = root.get_texture().get_image()
    if img == null or img.is_empty():
        push_error("VISUAL QA FAILED: viewport image is empty: " + label)
        return false
    if img.get_size() != expected_size:
        push_error("VISUAL QA FAILED: wrong dimensions for %s: %s instead of %s" % [label, img.get_size(), expected_size])
        return false
    var out: String = ProjectSettings.globalize_path(OUT_DIR.path_join(label + ".png"))
    var status: Error = img.save_png(out)
    if status != OK:
        push_error("VISUAL QA FAILED: couldn't save " + out + " (code " + str(status) + ")")
        return false
    print("VISUAL QA PNG: " + out + " / " + str(img.get_size()))
    return true

# Test real resized Windows viewports, not only idealized aspect math.
# Godot can expose the rendered content texture without its letterbox bars.
# Require the requested OS window size, the fixed logical UI canvas, and a
# correctly sized texture; accept the full window or its fitted render area.
func _responsive_capture(shop: Node3D, label: String, window_size: Vector2i, panel: Control) -> bool:
    root.size = window_size
    await create_timer(0.55).timeout
    await RenderingServer.frame_post_draw
    var ui_root: Control = (shop.get("ui_layer") as CanvasLayer).get_child(0) as Control
    if root.size != window_size or root.content_scale_aspect != Window.CONTENT_SCALE_ASPECT_KEEP or not ui_root.size.is_equal_approx(Vector2(1280, 720)):
        push_error("VISUAL QA FAILED: responsive canvas %s window=%s logical=%s aspect=%s" % [label, root.size, ui_root.size, root.content_scale_aspect])
        return false
    if not panel.is_visible_in_tree() or not Rect2(Vector2.ZERO, ui_root.size).encloses(panel.get_rect()):
        push_error("VISUAL QA FAILED: responsive panel outside canvas: %s %s" % [label, panel.get_rect()])
        return false
    # Every visible direct interactive child must stay inside its modal.
    # Existing native QA covers intersections and dense catalogue geometry.
    for child in panel.get_children():
        if child is BaseButton or child is Slider:
            var control: Control = child as Control
            if control.is_visible_in_tree() and not Rect2(Vector2.ZERO, panel.size).encloses(control.get_rect()):
                push_error("VISUAL QA FAILED: responsive control outside panel: %s %s %s" % [label, control.name, control.get_rect()])
                return false
    var img: Image = root.get_texture().get_image()
    if img == null or img.is_empty():
        push_error("VISUAL QA FAILED: empty responsive frame " + label)
        return false
    var fit: float = minf(float(window_size.x) / 1280.0, float(window_size.y) / 720.0)
    var fitted_size: Vector2i = Vector2i(roundi(1280.0 * fit), roundi(720.0 * fit))
    var actual: Vector2i = img.get_size()
    if actual != window_size and actual != fitted_size:
        push_error("VISUAL QA FAILED: responsive texture size %s actual=%s window=%s fitted=%s" % [label, actual, window_size, fitted_size])
        return false
    var out: String = ProjectSettings.globalize_path(OUT_DIR.path_join(label + ".png"))
    if img.save_png(out) != OK:
        push_error("VISUAL QA FAILED: cannot write responsive image " + label)
        return false
    print("RESPONSIVE QA PNG: %s window=%s canvas=%s rendered=%s" % [label, root.size, ui_root.size, actual])
    return true

# Deterministic frame evidence for the actual active particle controls.
# Advance the real tween manually to avoid software-renderer timing drift.
func _capture_particle_pair(shop: Node3D, accent: Control, label: String) -> bool:
    if not is_instance_valid(accent) or not accent.is_visible_in_tree() or bool(accent.get("static_mode")):
        push_error("VISUAL QA FAILED: missing animated particle: " + label)
        return false
    var count: int = int(accent.get("trigger_count"))
    var motion: Tween = accent.get("effect_tween") as Tween
    if motion == null:
        return false
    motion.pause()
    motion.custom_step(0.30)
    var t: float = float(accent.get("progress"))
    var ok: bool = t > 0.0 and t < 1.0 and accent.mouse_filter == Control.MOUSE_FILTER_IGNORE and accent.focus_mode == Control.FOCUS_NONE
    ok = (await _capture(label + "_normal_1280x720", Vector2i(1280, 720))) and ok
    shop.set("reduced_motion", true)
    shop.set("high_contrast", true)
    shop.set("large_text", true)
    shop.call("_apply_accessibility")
    var still: Tween = accent.get("effect_tween") as Tween
    if still == null:
        return false
    still.pause()
    ok = ok and accent.is_visible_in_tree() and bool(accent.get("static_mode")) and is_zero_approx(float(accent.get("progress"))) and int(accent.get("trigger_count")) == count
    ok = (await _capture(label + "_comfort_1280x720", Vector2i(1280, 720))) and ok
    accent.call("cancel")
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.set("large_text", false)
    shop.call("_apply_accessibility")
    print("PARTICLE FRAME QA: %s progress=%.3f paired=%s" % [label, t, ok])
    return ok

func _capture_final_particle_evidence(shop: Node3D) -> bool:
    root.size = Vector2i(1280, 720)
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.set("large_text", false)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var manager: Node = shop.get("ui_vfx") as Node
    # Seed discovered stories and a near-goal day, then execute a real
    # paid checkout. This is a QA fixture, not a naturally played save.
    shop.set("total_sales", 8)
    shop.set("day_sales", int(shop.call("_daily_sales_target")) - 1)
    var discovered: Array = shop.get("discovered_keepsakes")
    for i in range(8):
        discovered.append(i)
    var stock: Array = shop.get("stock")
    stock[8] = 1
    shop.set("customer_target", 8)
    shop.set("customer_budget", 999)
    shop.set("customer_agreed_price", -1)
    shop.call("_complete_sale")
    var halo: Control = manager.get("keepsake_accent") as Control
    var burst: Control = manager.get("goal_accent") as Control
    # Isolate the collection effect; the combined goal + collection route
    # already has native coverage. Avoid capturing a second active Tween.
    var sale_ok: bool = discovered.size() == 9 and bool(halo.get("star_active")) and burst.is_visible_in_tree()
    burst.call("cancel")
    var stars_ok: bool = await _capture_particle_pair(shop, halo, "collection_stars")
    # Start a separate actual goal-reaching checkout for the HUD burst.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("day_sales", int(shop.call("_daily_sales_target")) - 1)
    stock = shop.get("stock")
    stock[0] = 1
    shop.set("customer_target", 0)
    shop.set("customer_budget", 999)
    shop.set("customer_agreed_price", -1)
    shop.call("_complete_sale")
    var goal_ok: bool = await _capture_particle_pair(shop, burst, "daily_goal_burst")
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    discovered = shop.get("discovered_keepsakes")
    discovered.append(0)
    discovered.append(1)
    shop.set("last_keepsake_index", 0)
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    shop.call("_toggle_keepsake_album")
    shop.call("_turn_keepsake_page", 1)
    var paper: Control = manager.get("paper_accent") as Control
    var paper_ok: bool = await _capture_particle_pair(shop, paper, "album_paper")
    shop.call("_close_ledger")
    shop.set("day", 4)
    shop.set("total_sales", 8)
    shop.set("display_level", 1)
    shop.call("_open_community_finale")
    var scenes: Array = shop.get_script().get_script_constant_map()["COMMUNITY_FINALE_SCENES"]
    for i in range(scenes.size()):
        shop.call("_advance_community_finale")
    var confetti: Control = manager.get("confetti_accent") as Control
    var finale_ok: bool = bool(shop.get("community_finale_seen"))
    var confetti_ok: bool = await _capture_particle_pair(shop, confetti, "community_confetti")
    manager.call("reset_session_feedback")
    return sale_ok and stars_ok and goal_ok and paper_ok and finale_ok and confetti_ok

func _capture_cash_flow(shop: Node3D) -> bool:
    root.size = Vector2i(1280, 720)
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("large_text", false)
    shop.set("high_contrast", false)
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    # Real closed-day records: purchase with no sale, then sale, then no trade.
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    shop.call("_finish_day")
    shop.call("_close_report")
    shop.set("customer_target", 0)
    shop.set("customer_budget", 999)
    shop.set("customer_agreed_price", -1)
    shop.call("_complete_sale")
    shop.call("_finish_day")
    shop.call("_close_report")
    shop.call("_finish_day")
    shop.call("_close_report")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    var chart: Control = shop.get("ledger_trend_chart") as Control
    var records: Array = chart.get("records")
    var ok: bool = chart.is_visible_in_tree() and records.size() == 3
    if ok:
        ok = int(records[0]["cash_change"]) < 0 and int(records[1]["cash_change"]) > 0 and int(records[2]["cash_change"]) == 0
    ok = (await _capture("ledger_cash_flow_1280x720", Vector2i(1280, 720))) and ok
    shop.set("large_text", true)
    shop.set("high_contrast", true)
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    ok = (await _capture("ledger_cash_flow_comfort_1280x720", Vector2i(1280, 720))) and ok
    root.size = Vector2i(1920, 1080)
    await create_timer(0.55).timeout
    ok = (await _capture("ledger_cash_flow_comfort_1920x1080", Vector2i(1920, 1080))) and ok
    return ok

func _capture_display_stock(shop: Node3D) -> bool:
    root.size = Vector2i(1280,720)
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("large_text", false)
    shop.set("high_contrast", false)
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    shop.call("_buy_product", 1)
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    (shop.get("ledger_stock_button") as Button).pressed.emit()
    var chart: Control = shop.get("ledger_stock_chart") as Control
    var rows: Array = chart.get("records")
    var ok: bool = chart.is_visible_in_tree() and rows.size() == 9
    if ok:
        ok = rows[0] == {"stock":1,"reserved":0,"free":5} and rows[1] == {"stock":0,"reserved":1,"free":5}
    ok = (await _capture("ledger_display_stock_1280x720", Vector2i(1280,720))) and ok
    shop.set("large_text", true)
    shop.set("high_contrast", true)
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    ok = (await _capture("ledger_display_stock_comfort_1280x720", Vector2i(1280,720))) and ok
    return ok

func _market_labels_fit(chart: Control) -> bool:
    var ok: bool = bool(chart.call("footer_fits"))
    if not ok:
        print("MARKET RENDER BOUNDS: footer text exceeds lane or labels overlap")
    for child in chart.get_children():
        if child is Control and child.visible:
            if not Rect2(Vector2.ZERO, chart.size).encloses(child.get_rect()):
                print("MARKET RENDER BOUNDS: %s rect=%s minimum=%s chart=%s" % [str((child as Label).text) if child is Label else str(child.name), child.get_rect(), child.get_combined_minimum_size(), chart.size])
                ok = false
    return ok

func _capture_market(shop: Node3D) -> bool:
    root.size = Vector2i(1280,720)
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("large_text", false)
    shop.set("high_contrast", false)
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    shop.set("customer_target", 0)
    shop.set("customer_budget", 999)
    shop.set("customer_agreed_price", -1)
    shop.call("_complete_sale")
    shop.call("_finish_day")
    shop.call("_close_report")
    # Exercise all seven visible rows with actual closed-day records.
    for i in range(6):
        shop.call("_finish_day")
        shop.call("_close_report")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    (shop.get("ledger_market_button") as Button).pressed.emit()
    var chart: Control = shop.get("ledger_market_chart") as Control
    var rows: Array = chart.get("records")
    var ok: bool = chart.is_visible_in_tree() and rows.size() == 7
    if ok:
        ok = rows[0]["sales"] == 1 and rows[0]["hot_sales"] == 1 and rows[1]["sales"] == 0 and is_equal_approx(float(chart.call("share_for",0)),1.0) and float(chart.call("share_for",1)) == -1.0
    ok = (await _capture("ledger_market_1280x720", Vector2i(1280,720))) and ok
    ok = _market_labels_fit(chart) and ok
    shop.set("large_text", true)
    shop.set("high_contrast", true)
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    ok = (await _capture("ledger_market_comfort_1280x720", Vector2i(1280,720))) and ok
    ok = _market_labels_fit(chart) and ok
    return ok

func _capture_customer_insight(shop: Node3D) -> bool:
    root.size = Vector2i(1280,720)
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("large_text", false)
    shop.set("high_contrast", false)
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    shop.call("_spawn_customer")
    # Use the real spawned visitor and request; force the help condition
    # in this isolated QA fixture rather than waiting for random selection.
    var target: int = int(shop.get("customer_target"))
    var stock: Array = shop.get("stock")
    stock[target] = 0
    shop.call("_start_customer_help")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    (shop.get("ledger_customer_button") as Button).pressed.emit()
    var chart: Control = shop.get("ledger_customer_chart") as Control
    var snap: Dictionary = chart.get("snapshot")
    var ok: bool = chart.is_visible_in_tree() and snap.get("active",false) and snap.get("phase") == "needs_help" and snap.get("stock") == 0 and int(chart.get("active_group")) == 2
    ok = (await _capture("ledger_customer_1280x720", Vector2i(1280,720))) and ok
    ok = bool(chart.call("content_fits")) and ok
    shop.set("large_text", true)
    shop.set("high_contrast", true)
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    ok = (await _capture("ledger_customer_comfort_1280x720", Vector2i(1280,720))) and ok
    ok = bool(chart.call("content_fits")) and ok
    shop.call("_dismiss_customer")
    shop.call("_refresh_ledger")
    ok = (await _capture("ledger_customer_empty_1280x720", Vector2i(1280,720))) and ok
    return ok and not (chart.get("snapshot") as Dictionary).get("active",false) and bool(chart.call("content_fits"))

# Record the actual visible ledger state after a rendered frame. This is a
# clip-region audit, not an assumed one-to-one draw call saving.
func _ledger_render_audit(shop: Node3D, label: String, field: String) -> bool:
    var cross: Label=shop.get("hud_crosshair") as Label
    var status: Label=shop.get("hud_status") as Label
    var labels: Array=shop.get(field)
    var fitted: int=0
    var clipped: int=0
    var wrapped: int=0
    for node in labels:
        var lab: Label=node as Label
        if lab==null or not lab.is_visible_in_tree():
            return false
        if lab.autowrap_mode!=TextServer.AUTOWRAP_OFF:
            wrapped+=1
        elif lab.clip_text:
            clipped+=1
        else:
            fitted+=1
    print("LEDGER RENDER AUDIT: ",label," fitted=",fitted," clipped=",clipped," wrapped=",wrapped," draw_calls=",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
    return cross!=null and not cross.is_visible_in_tree() and status!=null and status.is_visible_in_tree() and fitted>0 and fitted+clipped+wrapped==labels.size()

func _capture_memory_and_day(shop: Node3D) -> bool:
    root.size = Vector2i(1280,720)
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("large_text",false)
    shop.set("high_contrast",false)
    shop.set("reduced_motion",false)
    shop.set("relaxed_mode",false)
    shop.call("_apply_accessibility")
    # Deterministic QA fixture, not production shopper history.
    var visits: Array = shop.get("customer_visit_counts")
    var buys: Array = shop.get("customer_purchase_counts")
    var last: Array = shop.get("customer_last_purchase")
    var prefs: Array = shop.get("customer_favourite_categories")
    var helped: Array = shop.get("customer_last_purchase_helped")
    visits[0] = 5
    buys[0] = 3
    last[0] = 0
    prefs[0] = 0
    helped[0] = true
    visits[1] = 2
    prefs[1] = 1
    shop.set("day_clock",70.0)
    shop.set("day_sales",1)
    shop.set("day_visitors",3)
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    (shop.get("ledger_customer_button") as Button).pressed.emit()
    (shop.get("ledger_memory_button") as Button).pressed.emit()
    var memory: Control = shop.get("ledger_memory_panel") as Control
    var summary: Label = shop.get("ledger_text") as Label
    var ok: bool = memory.is_visible_in_tree() and summary.text.contains("Retro Radio") and summary.text.contains("5 visits")
    ok = (await _capture("ledger_memory_1280x720",Vector2i(1280,720))) and ok
    ok = _ledger_render_audit(shop,"ledger_memory_1280x720","ledger_memory_labels") and ok
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.set("reduced_motion",true)
    shop.call("_apply_accessibility")
    ok = (await _capture("ledger_memory_comfort_1280x720",Vector2i(1280,720))) and ok
    ok = _ledger_render_audit(shop,"ledger_memory_comfort_1280x720","ledger_memory_labels") and ok
    shop.set("large_text",false)
    shop.set("high_contrast",false)
    shop.set("reduced_motion",false)
    shop.call("_apply_accessibility")
    (shop.get("ledger_customer_button") as Button).pressed.emit()
    (shop.get("ledger_day_button") as Button).pressed.emit()
    var day_panel: Control = shop.get("ledger_day_panel") as Control
    var bars: Array = shop.get("ledger_day_bars")
    ok = day_panel.is_visible_in_tree() and not memory.visible and summary.text.contains("70 seconds") and is_equal_approx(float(bars[0].value),0.5) and ok
    ok = (await _capture("ledger_day_1280x720",Vector2i(1280,720))) and ok
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.set("reduced_motion",true)
    shop.set("relaxed_mode",true)
    shop.call("_apply_accessibility")
    shop.call("_refresh_ledger")
    ok = not bars[0].visible and summary.text.contains("close manually") and ok
    ok = (await _capture("ledger_day_relaxed_comfort_1280x720",Vector2i(1280,720))) and ok
    return ok

func _capture_world_and_events(shop: Node3D) -> bool:
    root.size = Vector2i(1280,720)
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("large_text",false)
    shop.set("high_contrast",false)
    shop.set("reduced_motion",false)
    shop.set("relaxed_mode",false)
    shop.call("_apply_accessibility")
    shop.set("day",3)
    shop.set("day_event_id","rain")
    shop.set("day_visitors",7)
    shop.call("_apply_day_atmosphere")
    var events: Control = shop.get("secondhand_events") as Control
    events.call("new_day",3,20)
    events.set("goodwill",4)
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    (shop.get("ledger_market_button") as Button).pressed.emit()
    (shop.get("ledger_world_button") as Button).pressed.emit()
    var world: Control = shop.get("ledger_world_panel") as Control
    var event_panel: Control = shop.get("ledger_events_panel") as Control
    var summary: Label = shop.get("ledger_text") as Label
    var ok: bool = world.is_visible_in_tree() and summary.text.contains("+45%") and summary.text.contains("Actual visitors today: 7")
    ok = (await _capture("ledger_world_rain_1280x720",Vector2i(1280,720))) and ok
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.set("reduced_motion",true)
    shop.call("_apply_accessibility")
    shop.set("day_event_id","delivery_delay")
    shop.call("_apply_day_atmosphere")
    shop.call("_refresh_ledger")
    ok = summary.text.contains("Delayed delivery") and summary.text.contains("-1 per item") and ok
    ok = (await _capture("ledger_world_delivery_comfort_1280x720",Vector2i(1280,720))) and ok
    shop.set("large_text",false)
    shop.set("high_contrast",false)
    shop.set("reduced_motion",false)
    shop.call("_apply_accessibility")
    (shop.get("ledger_stock_button") as Button).pressed.emit()
    (shop.get("ledger_events_button") as Button).pressed.emit()
    ok = event_panel.is_visible_in_tree() and not world.visible and summary.text.contains("Awaiting decision") and summary.text.contains("2 / 8 boxes") and ok
    ok = (await _capture("ledger_events_pending_1280x720",Vector2i(1280,720))) and ok
    ok = _ledger_render_audit(shop,"ledger_events_pending_1280x720","ledger_events_labels") and ok
    # A handled fixture retains a cleanup action; no production choice is made.
    events.set("handled",true)
    events.set("outcome_summary","Boxes kept safely.\nThey still occupy backroom space.")
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.set("reduced_motion",true)
    shop.call("_apply_accessibility")
    shop.call("_refresh_ledger")
    ok = summary.text.contains("CLEAR STORED BOXES") and summary.text.contains("Boxes kept safely") and ok
    ok = (await _capture("ledger_events_handled_comfort_1280x720",Vector2i(1280,720))) and ok
    ok = _ledger_render_audit(shop,"ledger_events_handled_comfort_1280x720","ledger_events_labels") and ok
    for panel in [world,event_panel]:
        for child in panel.get_children():
            if child is Label:
                var lab: Label = child as Label
                ok = Rect2(Vector2.ZERO,panel.size).encloses(lab.get_rect()) and ok
    return ok

# Physical stockroom evidence uses the actual scene and inventory slots.
func _capture_backroom_room(shop: Node3D) -> bool:
    root.size = Vector2i(1280,720)
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("large_text",false)
    shop.set("high_contrast",false)
    shop.set("reduced_motion",false)
    shop.call("_apply_accessibility")
    var player: Node3D = shop.get("player")
    var head: Node3D = shop.get("head")
    var slots: Array = shop.get("backroom_slots")
    var reserve: Array = shop.get("backroom_stock")
    if slots.size()!=24:
        return false
    player.position=Vector3(2.25,0.12,-9.05)
    player.rotation=Vector3.ZERO
    head.rotation=Vector3(-0.10,0,0)
    var ok: bool = true
    for amount in [0,12,24]:
        reserve.fill(0)
        for i in range(amount):
            reserve[i]+=1
        var snapshot: Dictionary = shop.call("_build_save_payload")
        shop.call("_refresh_backroom_room")
        shop.call("_refresh_ui")
        var visible_count: int = 0
        for slot in slots:
            visible_count+=int(slot.visible)
        ok = ok and visible_count==amount and snapshot==shop.call("_build_save_payload")
        ok = (await _capture("backroom_%02d_1280x720" % amount,Vector2i(1280,720))) and ok
    shop.call("_toggle_desk")
    (shop.get("desk_backroom_button") as Button).pressed.emit()
    ok = ok and bool(shop.get("desk_backroom_mode")) and (shop.get("desk_ui") as Control).visible
    ok = (await _capture("backroom_catalogue_1280x720",Vector2i(1280,720))) and ok
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.set("reduced_motion",true)
    shop.call("_apply_accessibility")
    shop.call("_refresh_ui")
    root.size = Vector2i(1920,1080)
    await create_timer(0.75).timeout
    ok = (await _capture("backroom_catalogue_comfort_1920x1080",Vector2i(1920,1080))) and ok
    return ok

# TR-18: comparable actual game frames, with a fixed camera and stocked fixtures.
# QA-only seeded stock and preferences; not a human playtest or a retail save.
func _capture_interior_styles(shop: Node3D) -> bool:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.set("reduced_motion",true)
    shop.set("soft_lighting",false)
    shop.call("_apply_accessibility")
    shop.call("_dismiss_customer")
    shop.call("_hide_world_guides")
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    player.position=Vector3(0,0.12,6.8)
    player.rotation=Vector3.ZERO
    head.rotation=Vector3(0.07,0,0)
    var stock: Array=shop.get("stock")
    for sku in [0,2,15,17,20,23,24,26]:
        stock[sku]=2
        shop.call("_refresh_shelf",sku)
    shop.set("retail_finish_target",2)
    var ok: bool=bool(shop.call("_toggle_retail_dividers"))
    ok=bool(shop.call("_cycle_local_retail_finish")) and ok
    ok=bool(shop.call("_cycle_showroom_layout")) and ok
    var committed: Dictionary=shop.call("_build_save_payload")
    var names: Array[String]=["original","botanical","heritage","coastal"]
    var preview_panel: Panel=shop.get("decoration_preview_panel")
    var preview_details: Label=shop.get("decoration_preview_details")
    var camera: Camera3D=shop.get("camera")
    var world: Node3D=shop.get("world")
    var poster: Node3D=world.get_node_or_null("ShopPersonality/ShopPoster1") as Node3D
    var style_board: StaticBody3D=shop.get("interior_style_board")
    if camera==null or poster==null or style_board==null:
        push_error("DEV146 decoration close-up fixtures missing")
        return false
    var old_compact: bool=shop.get("compact_hud")
    shop.set("compact_hud",false)
    for style in range(4):
        if style>0:
            ok=bool(shop.call("_preview_decoration_style")) and ok
        ok=ok and int(shop.call("_decoration_style_index"))==style
        shop.call("_refresh_ui")
        ok=ok and preview_panel!=null and preview_panel.visible==(style>0)
        for dims in [Vector2i(1280,720),Vector2i(1920,1080)]:
            root.size=dims
            await create_timer(0.75).timeout
            ok=(await _capture("tr18_%s_%dx%d" % [names[style],dims.x,dims.y],dims)) and ok
        # Inspect actual existing paper, frame, text and corner motifs up close.
        # QA-only camera transform; no changes to the player route or geometry.
        var wide_view: Transform3D=camera.global_transform
        root.size=Vector2i(1280,720)
        camera.global_position=poster.global_position+Vector3(0,0,1.7)
        camera.look_at(poster.global_position,Vector3.UP)
        await create_timer(0.45).timeout
        ok=(await _capture("dev146_poster_%s_1280x720" % names[style],Vector2i(1280,720))) and ok
        camera.global_transform=wide_view
        ok=ok and committed==shop.call("_build_save_payload")
    shop.set("high_contrast",true)
    shop.set("large_text",true)
    shop.set("soft_lighting",true)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1280,720)
    await create_timer(0.75).timeout
    ok=(await _capture("tr18_coastal_comfort_1280x720",Vector2i(1280,720))) and ok
    var full_height: float=preview_panel.size.y
    shop.set("compact_hud",true)
    shop.call("_refresh_ui")
    await create_timer(0.40).timeout
    ok=ok and preview_panel.visible and not preview_details.visible and preview_panel.size.y<full_height
    var compact_footer: Label=shop.get("decoration_preview_footer")
    ok=ok and compact_footer.position.y+compact_footer.size.y<=preview_panel.size.y-4.0
    ok=(await _capture("dev146_decor_compact_comfort_1280x720",Vector2i(1280,720))) and ok
    shop.call("_toggle_desk")
    await create_timer(0.40).timeout
    ok=ok and not preview_panel.visible and bool(shop.get("decoration_preview_active"))
    ok=(await _capture("dev146_decor_desk_hidden_1280x720",Vector2i(1280,720))) and ok
    shop.call("_toggle_desk")
    shop.set("compact_hud",old_compact)
    shop.call("_refresh_ui")
    ok=ok and preview_panel.visible
    # Close-up of all existing wall-mounted controls in the active draft.
    var overview: Transform3D=camera.global_transform
    var board_centre: Vector3=style_board.global_position+Vector3(0,-0.375,1.20)
    camera.global_position=board_centre+Vector3(-2.65,0,0)
    camera.look_at(board_centre,Vector3.UP)
    await create_timer(0.45).timeout
    ok=(await _capture("dev146_decor_boards_comfort_1280x720",Vector2i(1280,720))) and ok
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.set("soft_lighting",false)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1920,1080)
    await create_timer(0.55).timeout
    ok=(await _capture("dev146_decor_boards_normal_1920x1080",Vector2i(1920,1080))) and ok
    shop.set("high_contrast",true)
    shop.set("large_text",true)
    shop.set("soft_lighting",true)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1280,720)
    camera.global_transform=overview
    ok=bool(shop.call("_cancel_decoration_preview")) and ok
    ok=ok and not preview_panel.visible
    ok=ok and committed==shop.call("_build_save_payload")
    await create_timer(0.40).timeout
    ok=(await _capture("tr18_cancel_restored_1280x720",Vector2i(1280,720))) and ok
    var accent: Node3D=world.get_node_or_null("CounterBotanicalAccent") as Node3D
    if accent==null:
        push_error("DEV147 counter accent missing in real render")
        ok=false
    else:
        var original_view: Transform3D=camera.global_transform
        var target: Vector3=accent.global_position+Vector3(0,0.13,0)
        camera.global_position=target+Vector3(-0.12,0.38,1.02)
        camera.look_at(target,Vector3.UP)
        await create_timer(0.45).timeout
        ok=(await _capture("dev147_counter_botanical_1280x720",Vector2i(1280,720))) and ok
        for style in [1,2,3]:
            ok=bool(shop.call("_preview_decoration_style")) and ok
            ok=ok and int(shop.call("_decoration_style_index"))==style
            await create_timer(0.45).timeout
            ok=(await _capture("dev147_counter_theme_%s_1280x720" % names[style],Vector2i(1280,720))) and ok
        ok=bool(shop.call("_cancel_decoration_preview")) and ok
        ok=ok and committed==shop.call("_build_save_payload")
        await create_timer(0.45).timeout
        ok=(await _capture("dev147_counter_theme_restored_1280x720",Vector2i(1280,720))) and ok
        camera.global_transform=original_view
    # Capture the new surface-dressing group in both normal and comfort settings.
    var furnishing: Node3D=world.get_node_or_null("LicensedFurnishingAccents") as Node3D
    if furnishing==null or furnishing.get_child_count()!=4:
        push_error("DEV147 licensed furnishings missing in real render")
        ok=false
    else:
        var furnish_view: Transform3D=camera.global_transform
        for setting in [false,true]:
            shop.set("high_contrast",setting)
            shop.set("large_text",setting)
            shop.set("soft_lighting",setting)
            shop.call("_apply_accessibility")
            var resolution: Vector2i=Vector2i(1280,720) if setting else Vector2i(1920,1080)
            root.size=resolution
            for name in ["DeskLamp","EntryPlantStand"]:
                var prop: Node3D=furnishing.get_node(name) as Node3D
                var fitted: AABB=shop.call("_preview_mesh_bounds",prop,prop.transform)
                var focus: Vector3=fitted.get_center()+Vector3(0,0.02,0)
                var offset: Vector3=Vector3(1.48,0.58,0.90) if name=="DeskLamp" else Vector3(-1.15,0.52,-0.80)
                camera.global_position=focus+offset
                camera.look_at(focus,Vector3.UP)
                await create_timer(0.55).timeout
                var suffix: String="comfort_1280x720" if setting else "normal_1920x1080"
                var label: String="desk" if name=="DeskLamp" else "entry"
                ok=(await _capture("dev147_furnishing_%s_%s" % [label,suffix],resolution)) and ok
        camera.global_transform=furnish_view
        root.size=Vector2i(1280,720)
        ok=ok and committed==shop.call("_build_save_payload")
    # DEV148 real UI and on-demand viewport renders, not concept images.
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.call("_apply_accessibility")
    shop.call("_open_pause")
    ok=bool(shop.call("_open_renovation_catalog")) and ok
    var catalog_save: Dictionary=shop.call("_build_save_payload")
    root.size=Vector2i(1280,720)
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_catalog_all_1280x720",Vector2i(1280,720))) and ok
    for category in ["lighting","tabletop","furniture","greenery"]:
        ok=bool(shop.call("_filter_renovation_catalog",category)) and ok
        await create_timer(0.65).timeout
        ok=(await _capture("dev148_catalog_%s_1280x720" % category,Vector2i(1280,720))) and ok
    # Additional registered objects are captured through actual UI selection.
    for category in ["lighting","tabletop","furniture","greenery"]:
        ok=bool(shop.call("_filter_renovation_catalog",category)) and ok
        ok=bool(shop.call("_select_renovation_index",1)) and ok
        await create_timer(0.65).timeout
        ok=(await _capture("dev148_catalog_expanded_%s_1280x720" % category,Vector2i(1280,720))) and ok
    ok=bool(shop.call("_filter_renovation_catalog","all")) and ok
    ok=bool(shop.call("_change_renovation_catalog_page",1)) and ok
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_catalog_page2_1280x720",Vector2i(1280,720))) and ok
    shop.set("high_contrast",true)
    shop.set("large_text",true)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1920,1080)
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_catalog_page2_comfort_1920x1080",Vector2i(1920,1080))) and ok
    ok=bool(shop.call("_filter_renovation_catalog","lighting")) and ok
    ok=bool(shop.call("_select_renovation_index",0)) and ok
    shop.call("_rotate_renovation_preview")
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_catalog_comfort_rotated_1920x1080",Vector2i(1920,1080))) and ok
    shop.call("_reset_renovation_preview")
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_catalog_comfort_reset_1920x1080",Vector2i(1920,1080))) and ok
    # Actual empty inventory from the normal read-only catalogue.
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1280,720)
    ok=bool(shop.call("_toggle_renovation_owned_mode")) and ok
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_owned_empty_1280x720",Vector2i(1280,720))) and ok
    shop.call("_close_renovation_catalog")
    ok=ok and catalog_save==shop.call("_build_save_payload") and shop.get("renovation_preview_viewport")==null
    shop.call("_resume_pause")
    # QA-only data injected through the actual live decoder; no purchase,
    # no real save write, and the original payload is restored afterward.
    if not bool(shop.get("qa_mode")):
        return false
    var owned_fixture: Dictionary=catalog_save.duplicate(true)
    owned_fixture["renovation_ownership"]={"schema":1,"next_id":6,"records":[
        {"instance_id":1,"catalog_id":"DeskLamp","acquired_day":1,"cost":15,"state":"inventory"},
        {"instance_id":2,"catalog_id":"DeskLamp","acquired_day":1,"cost":20,"state":"inventory"},
        {"instance_id":3,"catalog_id":"DeskBooks","acquired_day":1,"cost":10,"state":"inventory"},
        {"instance_id":4,"catalog_id":"ReadingChair","acquired_day":1,"cost":30,"state":"inventory"},
        {"instance_id":5,"catalog_id":"ReadingChair","acquired_day":1,"cost":30,"state":"inventory"}
    ]}
    if not bool(shop.call("_apply_save_payload",owned_fixture)):
        return false
    shop.set("customer_timer",1000000.0)
    shop.call("_open_pause")
    var owned_before: Dictionary=shop.call("_build_save_payload")
    ok=bool(shop.call("_open_renovation_catalog")) and ok
    ok=bool(shop.call("_toggle_renovation_owned_mode")) and ok
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_owned_populated_1280x720",Vector2i(1280,720))) and ok
    ok=bool(shop.call("_select_renovation_index",1)) and ok
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_owned_second_instance_1280x720",Vector2i(1280,720))) and ok
    ok=bool(shop.call("_change_renovation_catalog_page",1)) and ok
    shop.set("high_contrast",true)
    shop.set("large_text",true)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1920,1080)
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_owned_page2_comfort_1920x1080",Vector2i(1920,1080))) and ok
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1280,720)
    ok=bool(shop.call("_filter_renovation_catalog","greenery")) and ok
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_owned_filter_empty_1280x720",Vector2i(1280,720))) and ok
    shop.call("_close_renovation_catalog")
    ok=ok and owned_before==shop.call("_build_save_payload") and shop.get("renovation_preview_viewport")==null
    shop.call("_resume_pause")
    ok=bool(shop.call("_apply_save_payload",catalog_save)) and ok
    ok=ok and not (shop.call("_build_save_payload") as Dictionary).has("renovation_ownership")
    root.size=Vector2i(1280,720)
    # DEV148 confirmation evidence from the actual authorized UI and writer.
    # Fixture amount is supplied only by this QA capture, never by the catalog.
    if not bool(shop.get("qa_mode")) or not str(shop.get("qa_isolated_save_path")).is_empty():
        return false
    var guard = preload("res://scripts/renovation_purchase_guard.gd")
    for suffix in ["", ".bak", ".pending", ".draft"]:
        var path: String = guard.QA_PATH + suffix
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    shop.set("cash",100)
    shop.set("customer_timer",1000000.0)
    shop.call("_open_pause")
    ok=bool(shop.call("_open_renovation_catalog")) and ok
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_purchase_closed_1280x720",Vector2i(1280,720))) and ok
    var confirmation_before: Dictionary=shop.call("_build_save_payload")
    shop.set("qa_enable_renovation_purchase",true)
    shop.set("qa_renovation_budget_policy",{"daily_cap":35,"cash_floor":65})
    shop.set("qa_isolated_save_path",guard.QA_PATH)
    ok=bool(shop.call("_write_save_safely",guard.QA_PATH,confirmation_before)) and ok
    ok=bool(shop.call("_qa_open_renovation_confirmation","DeskLamp",15)) and ok
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_confirmation_normal_1280x720",Vector2i(1280,720))) and ok
    shop.set("high_contrast",true)
    shop.set("large_text",true)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1920,1080)
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_confirmation_comfort_1920x1080",Vector2i(1920,1080))) and ok
    ok=bool(shop.call("_qa_cancel_renovation_confirmation")) and ok
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1280,720)
    ok=ok and confirmation_before==shop.call("_build_save_payload")
    shop.set("qa_save_fault_stage","before_publish")
    ok=bool(shop.call("_qa_open_renovation_confirmation","DeskLamp",15)) and ok
    ok=not bool(shop.call("_qa_confirm_renovation_confirmation")) and ok
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_confirmation_rejected_1280x720",Vector2i(1280,720))) and ok
    ok=ok and confirmation_before==shop.call("_build_save_payload")
    shop.set("qa_save_fault_stage","promote")
    ok=bool(shop.call("_qa_open_renovation_confirmation","DeskLamp",15)) and ok
    ok=bool(shop.call("_qa_confirm_renovation_confirmation")) and ok
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_confirmation_committed_pending_1280x720",Vector2i(1280,720))) and ok
    ok=ok and int(shop.get("cash"))==85 and FileAccess.file_exists(guard.QA_PATH + ".pending")
    # Actual second isolated acquisition, real report and ledger, with
    # explicitly controlled operating receipt (not a new player price).
    shop.set("qa_save_fault_stage","")
    ok=bool(shop.call("_qa_open_renovation_confirmation","DeskLamp",20)) and ok
    ok=bool(shop.call("_qa_confirm_renovation_confirmation")) and ok
    ok=ok and int(shop.get("cash"))==65
    shop.call("_hide_renovation_catalog")
    shop.call("_resume_pause")
    shop.set("cash",75)
    shop.set("day_sales",0)
    shop.set("day_revenue",10)
    shop.set("day_cost",0)
    shop.set("total_revenue",int(shop.get("total_revenue"))+10)
    shop.call("_finish_day")
    var financial_report: Label=shop.get("report_text")
    ok=ok and financial_report.text.contains("DECOR $-35") and financial_report.text.contains("TOTAL $-25")
    await create_timer(0.65).timeout
    ok=_financial_report_rects_ok(shop) and ok
    ok=(await _capture("dev148_financial_report_normal_1280x720",Vector2i(1280,720))) and ok
    shop.set("high_contrast",true)
    shop.set("large_text",true)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1920,1080)
    await create_timer(0.65).timeout
    ok=_financial_report_rects_ok(shop) and ok
    ok=(await _capture("dev148_financial_report_comfort_1920x1080",Vector2i(1920,1080))) and ok
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1280,720)
    shop.call("_close_report")
    shop.call("_open_ledger")
    shop.call("_toggle_ledger_trend")
    var financial_chart: Control=shop.get("ledger_trend_chart")
    ok=ok and bool(financial_chart.get("includes_decoration")) and str(financial_chart.call("readable_summary")).contains("Total cash -25 dollars")
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_financial_ledger_normal_1280x720",Vector2i(1280,720))) and ok
    shop.set("high_contrast",true)
    shop.set("large_text",true)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1920,1080)
    await create_timer(0.65).timeout
    ok=(await _capture("dev148_financial_ledger_comfort_1920x1080",Vector2i(1920,1080))) and ok
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.call("_apply_accessibility")
    root.size=Vector2i(1280,720)
    shop.call("_close_ledger")
    shop.call("_toggle_desk")
    shop.set("qa_save_fault_stage","")
    shop.set("qa_enable_renovation_purchase",false)
    shop.set("qa_renovation_budget_policy",{})
    shop.set("qa_isolated_save_path","")
    shop.call("_resume_pause")
    for suffix in ["", ".bak", ".pending", ".draft"]:
        var path: String = guard.QA_PATH + suffix
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
        ok=ok and not FileAccess.file_exists(path)
    ok=bool(shop.call("_apply_save_payload",catalog_save)) and ok
    ok=ok and not (shop.call("_build_save_payload") as Dictionary).has("renovation_ownership") and not bool(shop.get("renovation_confirmation_active"))
    root.size=Vector2i(1280,720)
    ok=(await _capture_dev149_preview(shop)) and ok
    ok=(await _capture_dev149_calibrated(shop)) and ok
    ok=(await _capture_tr18_owned_transaction(shop)) and ok
    print("TR-18 VISUAL CAPTURE: original theme frames plus DEV147 furnishing and DEV148 catalog/preview, owned inventory and isolated confirmation; human visual review still required; pass=",ok)
    return ok

# Geometry gate complements the actual PNG review; it must run after
# the frame has settled so accessibility font/layout changes are measured.
func _capture_dev149_preview(shop: Node3D) -> bool:
    var before: Dictionary = shop.call("_build_save_payload")
    var world: Node3D = shop.get("world")
    var children: int = world.get_child_count()
    var old_process: bool = shop.is_processing()
    var old_physics: bool = shop.is_physics_processing()
    var old_paused: bool = bool(shop.get("paused"))
    var ui: CanvasLayer = shop.get("ui_layer")
    var old_ui: bool = ui.visible
    var previous_camera: Camera3D = root.get_camera_3d()
    var old_size: Vector2i = root.size
    shop.set_process(false)
    shop.set_physics_process(false)
    shop.set("paused",true)
    var controller = PlacementPreview.new()
    controller.name = "DEV149VisualPreview"
    shop.add_child(controller)
    await physics_frame
    await physics_frame
    var found: Dictionary = controller.find_clear(shop,"EntryPlantStand",1.0,Vector2(-3,-2),true)
    var ok: bool = bool(found.get("ok",false)) and previous_camera != null
    var capture_camera := Camera3D.new()
    capture_camera.name = "DEV149EvidenceCamera"
    shop.add_child(capture_camera)
    if ok:
        var point: Vector2 = found["centre"]
        var first: Dictionary = controller.show_pose(shop,"EntryPlantStand",point,0,1.0,true)
        ok = bool(first.get("ok",false))
        if ok:
            var bounds: AABB = first["bounds"]
            var target: Vector3 = bounds.get_center()
            capture_camera.fov=50.0
            capture_camera.near=0.05
            capture_camera.global_position=target+Vector3(0.65,0.75,0.85)
            capture_camera.look_at(target,Vector3.UP)
            capture_camera.make_current()
            ui.visible=false
            root.size=Vector2i(1280,720)
            await create_timer(0.45).timeout
            ok=(await _capture("dev149_preview_floor_1280x720",Vector2i(1280,720))) and ok
            var rotated: Dictionary = controller.show_pose(shop,"EntryPlantStand",point,1,1.0,true)
            ok=bool(rotated.get("ok",false)) and controller.get_child_count()==1 and ok
            await create_timer(0.45).timeout
            ok=(await _capture("dev149_preview_rotated_1280x720",Vector2i(1280,720))) and ok
            controller.clear_preview()
            ok=controller.get_child_count()==0 and ok
            await create_timer(0.45).timeout
            ok=(await _capture("dev149_preview_cancelled_1280x720",Vector2i(1280,720))) and ok
    controller.clear_preview()
    controller.free()
    if is_instance_valid(previous_camera):
        previous_camera.make_current()
    capture_camera.free()
    ui.visible=old_ui
    root.size=old_size
    shop.set("paused",old_paused)
    shop.set_process(old_process)
    shop.set_physics_process(old_physics)
    ok=ok and world.get_child_count()==children and before==shop.call("_build_save_payload")
    print("DEV149 PHYSICS PREVIEW VISUAL QA: samples=",found.get("clear_count",0)," pass=",ok)
    return ok

func _capture_dev149_calibrated(shop: Node3D) -> bool:
    var before: Dictionary=shop.call("_build_save_payload")
    var world: Node3D=shop.get("world")
    var children: int=world.get_child_count()
    var old_process: bool=shop.is_processing()
    var old_physics: bool=shop.is_physics_processing()
    var old_paused: bool=bool(shop.get("paused"))
    var ui: CanvasLayer=shop.get("ui_layer")
    var old_ui: bool=ui.visible
    var previous_camera: Camera3D=root.get_camera_3d()
    var old_size: Vector2i=root.size
    shop.set_process(false)
    shop.set_physics_process(false)
    shop.set("paused",true)
    var controller=CalibratedLayout.new()
    shop.add_child(controller)
    await physics_frame
    await physics_frame
    var found: Dictionary=controller.find_floor(shop,"EntryPlantStand",Vector2(-3,-2),true)
    var ok: bool=bool(found.get("ok",false)) and previous_camera!=null
    var camera:=Camera3D.new()
    shop.add_child(camera)
    if ok:
        var centre: Vector2=found["centre"]
        var pair: Array=[
            {"key":"stand","id":"EntryPlantStand","centre":centre,"turn":0,"support":""},
            {"key":"plant","id":"EntryPlant","centre":centre+Vector2(-0.22,0),"turn":0,"support":"stand"},
            {"key":"books","id":"DeskBooks","centre":centre+Vector2(0.22,0),"turn":0,"support":"stand"}]
        var result: Dictionary=controller.show_layout(shop,pair,true)
        ok=bool(result.get("ok",false)) and int(result.get("count",0))==3
        if ok:
            var stand_box: AABB=result["records"]["stand"]["bounds"]
            var target: Vector3=stand_box.get_center()+Vector3(0,0.15,0)
            camera.fov=50.0
            camera.near=0.05
            camera.global_position=target+Vector3(1.15,0.95,1.35)
            camera.look_at(target,Vector3.UP)
            camera.make_current()
            ui.visible=false
            root.size=Vector2i(1280,720)
            await create_timer(0.45).timeout
            ok=(await _capture("dev149_calibrated_tabletop_1280x720",Vector2i(1280,720))) and ok
            var rotated: Array=pair.duplicate(true)
            rotated[0]["turn"]=1
            rotated[1]["turn"]=1
            rotated[1]["centre"]=centre+Vector2(0,0.22)
            rotated[2]["turn"]=1
            rotated[2]["centre"]=centre+Vector2(0,-0.22)
            var rotated_result: Dictionary=controller.show_layout(shop,rotated,true)
            ok=bool(rotated_result.get("ok",false)) and int(rotated_result.get("count",0))==3 and ok
            await create_timer(0.45).timeout
            ok=(await _capture("dev149_calibrated_rotated_1280x720",Vector2i(1280,720))) and ok
            controller.clear_layout()
            ok=controller.get_child_count()==0 and ok
            await create_timer(0.45).timeout
            ok=(await _capture("dev149_calibrated_cancelled_1280x720",Vector2i(1280,720))) and ok
            # MAT-D01: same actual camera and pose for all three named
            # palettes, compare normal/comfort without changing geometry.
            var old_contrast: bool=bool(shop.get("high_contrast"))
            var old_large: bool=bool(shop.get("large_text"))
            var old_soft: bool=bool(shop.get("soft_lighting"))
            var mat_pair: Array=pair.duplicate(true)
            mat_pair[2]["key"]="lamp"
            mat_pair[2]["id"]="DeskLamp"
            var mat_result: Dictionary=controller.show_layout(shop,mat_pair,true)
            ok=bool(mat_result.get("ok",false)) and int(mat_result.get("count",0))==3 and ok
            if bool(mat_result.get("ok",false)):
                for comfort in [false,true]:
                    shop.set("high_contrast",comfort)
                    shop.set("large_text",comfort)
                    shop.set("soft_lighting",comfort)
                    shop.call("_apply_accessibility")
                    await create_timer(0.55).timeout
                    var label: String="comfort" if comfort else "normal"
                    ok=(await _capture("mat_d01_staged_"+label+"_1280x720",Vector2i(1280,720))) and ok
            controller.clear_layout()
            shop.set("high_contrast",old_contrast)
            shop.set("large_text",old_large)
            shop.set("soft_lighting",old_soft)
            shop.call("_apply_accessibility")
            ok=controller.get_child_count()==0 and ok
    controller.clear_layout()
    controller.free()
    if is_instance_valid(previous_camera):
        previous_camera.make_current()
    camera.free()
    ui.visible=old_ui
    root.size=old_size
    shop.set("paused",old_paused)
    shop.set_process(old_process)
    shop.set_physics_process(old_physics)
    ok=ok and world.get_child_count()==children and before==shop.call("_build_save_payload")
    print("DEV149 CALIBRATED LAYOUT VISUAL QA: clear_samples=",found.get("clear_count",0)," pass=",ok)
    return ok

# Real owned transaction evidence, on a single fixed camera. No test file
# is overwritten if a previous session exists. Use guarded publication only.
func _capture_tr18_owned_transaction(shop: Node3D) -> bool:
    var path: String=OwnedPlacement.QA_PATH
    for suffix in ["",".pending",".bak",".draft"]:
        if FileAccess.file_exists(path+suffix):
            push_error("TR18 visual fixture already exists; refuse overwrite")
            return false
    var before: Dictionary=shop.call("_build_save_payload")
    var children: int=shop.get_child_count()
    var old_paused: bool=bool(shop.get("paused"))
    var old_process: bool=shop.is_processing()
    var old_physics: bool=shop.is_physics_processing()
    var old_fault: String=str(shop.get("qa_save_fault_stage"))
    var ui: CanvasLayer=shop.get("ui_layer")
    var old_ui: bool=ui.visible
    var previous_camera: Camera3D=root.get_camera_3d()
    var old_size: Vector2i=root.size
    shop.set("paused",true)
    shop.set_process(false)
    shop.set_physics_process(false)
    shop.set("qa_save_fault_stage","")
    var controller=CalibratedLayout.new()
    shop.add_child(controller)
    var camera:=Camera3D.new()
    shop.add_child(camera)
    await physics_frame
    await physics_frame
    var found: Dictionary=controller.find_floor(shop,"EntryPlantStand",Vector2(-3,-2),true)
    var seed: Dictionary=before.duplicate(true)
    seed.erase(OwnedRecords.LIVE_KEY)
    seed["cash"]=100
    var ok: bool=bool(found.get("ok",false)) and previous_camera!=null
    for id in ["EntryPlantStand","EntryPlant"]:
        var acquired: Dictionary=OwnedPurchase.prepare_qa(seed,id,5)
        if not bool(acquired.get("ok",false)):
            ok=false
            break
        seed=acquired["payload"]
    if ok:
        var centre: Vector2=found["centre"]
        ok=bool(controller.begin_owned_layout(shop,seed,true).get("ok",false))
        ok=bool(controller.change_owned_pose(shop,1,centre,0,0,false,true).get("ok",false)) and ok
        var placed: Dictionary=controller.change_owned_pose(shop,2,centre,0,1,false,true)
        ok=bool(placed.get("ok",false)) and ok
        if ok:
            var box: AABB=placed["records"]["1"]["bounds"]
            var focus: Vector3=box.get_center()+Vector3(0,0.15,0)
            camera.fov=55.0
            camera.near=0.05
            camera.global_position=focus+Vector3(1.7,1.25,2.0)
            camera.look_at(focus,Vector3.UP)
            camera.make_current()
            ui.visible=false
            root.size=Vector2i(1280,720)
            await create_timer(0.45).timeout
            ok=(await _capture("tr18_owned_initial_1280x720",Vector2i(1280,720))) and ok
            var original_group: Dictionary=controller.owned_snapshot()
            var original_bytes: String=FileAccess.get_file_as_string(path)
            var original_stage: int=controller.get_child(0).get_instance_id()
            var group_operations: Array=[{"instance_id":2,"centre":centre,"turn":0,"support":1,"retract":true},{"instance_id":1,"centre":centre,"turn":1,"support":0,"retract":false},{"instance_id":2,"centre":centre,"turn":1,"support":1,"retract":false}]
            shop.set("qa_save_fault_stage","before_publish")
            var rejected_group: Dictionary=controller.change_owned_batch(shop,group_operations,true)
            ok=rejected_group.get("reason")=="not_published" and controller.owned_snapshot()==original_group and FileAccess.get_file_as_string(path)==original_bytes and controller.get_child(0).get_instance_id()==original_stage and ok
            await create_timer(0.45).timeout
            ok=(await _capture("tr18_batch_failed_1280x720",Vector2i(1280,720))) and ok
            shop.set("qa_save_fault_stage","promote")
            var committed_group: Dictionary=controller.change_owned_batch(shop,group_operations,true)
            ok=bool(committed_group.get("ok",false)) and int(committed_group.get("count",0))==2 and FileAccess.file_exists(path+".pending") and ok
            var group_snapshot: Dictionary=controller.owned_snapshot()
            await create_timer(0.45).timeout
            ok=(await _capture("tr18_batch_committed_1280x720",Vector2i(1280,720))) and ok
            controller.clear_layout()
            var batch_reload: Dictionary=controller.restore_owned_layout(shop,true)
            ok=bool(batch_reload.get("ok",false)) and int(batch_reload.get("count",0))==2 and controller.owned_snapshot()==JSON.parse_string(JSON.stringify(group_snapshot)) and ok
            await create_timer(0.45).timeout
            ok=(await _capture("tr18_batch_reloaded_1280x720",Vector2i(1280,720))) and ok
            shop.set("qa_save_fault_stage","")
            var group_reset: Array=[{"instance_id":2,"centre":centre,"turn":1,"support":1,"retract":true},{"instance_id":1,"centre":centre,"turn":0,"support":0,"retract":false},{"instance_id":2,"centre":centre,"turn":0,"support":1,"retract":false}]
            ok=bool(controller.change_owned_batch(shop,group_reset,true).get("ok",false)) and ok
            var initial: Dictionary=controller.owned_snapshot()
            var primary: String=FileAccess.get_file_as_string(path)
            ok=controller.change_owned_pose(shop,1,centre,1,0,false,true).get("reason")=="support_has_dependents" and ok
            ok=controller.change_owned_pose(shop,1,centre,0,0,true,true).get("reason")=="support_has_dependents" and ok
            ok=controller.owned_snapshot()==initial and FileAccess.get_file_as_string(path)==primary and ok
            await create_timer(0.45).timeout
            ok=(await _capture("tr18_owned_dependency_blocked_1280x720",Vector2i(1280,720))) and ok
            shop.set("qa_save_fault_stage","before_publish")
            ok=controller.change_owned_pose(shop,2,centre,0,1,true,true).get("reason")=="not_published" and ok
            ok=controller.owned_snapshot()==initial and FileAccess.get_file_as_string(path)==primary and ok
            await create_timer(0.45).timeout
            ok=(await _capture("tr18_owned_failed_save_1280x720",Vector2i(1280,720))) and ok
            shop.set("qa_save_fault_stage","")
            ok=bool(controller.change_owned_pose(shop,2,centre,0,1,true,true).get("ok",false)) and ok
            await create_timer(0.45).timeout
            ok=(await _capture("tr18_owned_retracted_top_1280x720",Vector2i(1280,720))) and ok
            # Try short real translations within the unchanged camera frame.
            var moved: bool=false
            var target: Vector2=centre
            for delta in [Vector2(0.45,0),Vector2(-0.45,0),Vector2(0,0.45),Vector2(0,-0.45)]:
                var result: Dictionary=controller.change_owned_pose(shop,1,centre+delta,1,0,false,true)
                if bool(result.get("ok",false)):
                    target=centre+delta
                    moved=true
                    break
            ok=moved and ok
            await create_timer(0.45).timeout
            ok=(await _capture("tr18_owned_moved_rotated_1280x720",Vector2i(1280,720))) and ok
            shop.set("qa_save_fault_stage","promote")
            ok=bool(controller.change_owned_pose(shop,2,target,1,1,false,true).get("ok",false)) and FileAccess.file_exists(path+".pending") and ok
            var pending: Dictionary=controller.owned_snapshot()
            await create_timer(0.45).timeout
            ok=(await _capture("tr18_owned_pending_reused_1280x720",Vector2i(1280,720))) and ok
            controller.clear_layout()
            for repeat in range(2):
                var restored: Dictionary=controller.restore_owned_layout(shop,true)
                ok=bool(restored.get("ok",false)) and int(restored.get("count",0))==2 and controller.get_child_count()==1 and controller.get_child(0).get_child_count()==2 and controller.owned_snapshot()==JSON.parse_string(JSON.stringify(pending)) and ok
            await create_timer(0.45).timeout
            ok=(await _capture("tr18_owned_reloaded_1280x720",Vector2i(1280,720))) and ok
    controller.clear_layout()
    controller.free()
    if is_instance_valid(previous_camera):
        previous_camera.make_current()
    camera.free()
    ui.visible=old_ui
    root.size=old_size
    shop.set("qa_save_fault_stage",old_fault)
    shop.set("paused",old_paused)
    shop.set_process(old_process)
    shop.set_physics_process(old_physics)
    for suffix in ["",".pending",".bak",".draft"]:
        if FileAccess.file_exists(path+suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
        ok=not FileAccess.file_exists(path+suffix) and ok
    ok=before==shop.call("_build_save_payload") and children==shop.get_child_count() and ok
    print("TR18 OWNED TRANSACTION VISUAL QA: ten fixed-camera frames, atomic batch failure/commit/reload and original dependency/move/retract/reuse; pass=",ok)
    return ok

func _financial_report_rects_ok(shop: Node) -> bool:
    var panel: Control = shop.get("report_ui")
    var summary: Label = shop.get("report_text")
    var tomorrow: Label = shop.get("report_tomorrow")
    var proceed: Button = shop.get("report_continue")
    var reveal: Control = shop.get("ui_vfx").call("accent_for", "report_reveal") as Control
    var ok: bool = panel.visible and summary.size.y >= summary.get_combined_minimum_size().y and tomorrow.size.y >= tomorrow.get_combined_minimum_size().y and summary.get_rect().end.y + 8.0 <= tomorrow.position.y and tomorrow.get_rect().end.y + 8.0 <= proceed.position.y and proceed.get_rect().end.y + 30.0 <= panel.size.y and panel.size.y <= 680.0
    ok = ok and reveal != null and proceed.get_rect().end.y + 8.0 <= reveal.position.y and reveal.get_rect().end.y <= panel.size.y
    print("DEV148 FINANCIAL REPORT LAYOUT QA: large_text=", shop.get("large_text"), " summary=", summary.get_rect(), " tomorrow=", tomorrow.get_rect(), " continue=", proceed.get_rect(), " panel=", panel.size, " pass=", ok)
    return ok

# Actual workbench transactions, seeded purchases and a QA-only fixed camera.
# Captures are evidence for manual visual review, not a human playtest.
func _prepare_restoration_capture(shop: Node3D, sku: int, capture_day: int=1) -> bool:
    shop.call("_new_game")
    # Set the deterministic QA day before testing normal supplier availability.
    shop.set("day",capture_day)
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    shop.set("total_sales",1000)
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.set("reduced_motion",true)
    shop.set("soft_lighting",false)
    shop.call("_apply_accessibility")
    shop.call("_dismiss_customer")
    var remaining: Array=shop.get("supplier_remaining")
    remaining[sku]=maxi(1,int(remaining[sku]))
    var buy_block: String=shop.call("_catalogue_buy_block",sku)
    if not buy_block.is_empty():
        push_error("VISUAL QA FAILED: capture procurement blocked sku=%d day=%d reason=%s" % [sku,capture_day,buy_block])
        return false
    shop.call("_buy_product",sku)
    if int(shop.get("carrying"))!=sku:
        push_error("VISUAL QA FAILED: capture procurement did not produce held SKU %d" % sku)
        return false
    # Pick a known authored appearance and condition; the care steps below
    # use the real transaction methods and their existing QA save isolation.
    shop.set("held_textile_variant",1)
    shop.set("held_condition",0)
    shop.call("_set_carried_model",sku)
    shop.call("_hide_world_guides")
    var bench: Node3D=shop.get("backroom_receiving")
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    player.global_position=bench.global_position+Vector3(0,0.12,-2.35)
    player.rotation=Vector3.ZERO
    head.rotation=Vector3.ZERO
    camera.look_at(bench.global_position+Vector3(0,1.32,-0.20),Vector3.UP)
    return true

func _capture_restoration_evidence(shop: Node3D) -> bool:
    root.size=Vector2i(1280,720)
    if not _prepare_restoration_capture(shop,16):
        return false
    var camera: Camera3D=shop.get("camera")
    var held: Node3D=shop.get("held_item")
    var model: Node3D=held.get_child(0)
    var model_id: int=model.get_instance_id()
    var cash_before: int=int(shop.get("cash"))
    var actions: Array[String]=["_inspect_held_condition","_clean_held_condition","_repair_held_condition"]
    var names: Array[String]=["unchecked","inspected","cleaned","restored"]
    var records: Array[int]=[0,3,7,11]
    var states: Array=[["NEXT","WAIT","WAIT"],["DONE","NEXT","WAIT"],["DONE","DONE","OPTIONAL"],["DONE","DONE","DONE"]]
    var ok: bool=true
    var view: Transform3D=camera.global_transform
    for i in range(4):
        if i>0:
            ok=bool(shop.call(actions[i-1])) and ok
        shop.call("_hide_world_guides")
        var saved: Dictionary=shop.call("_build_save_payload")
        await create_timer(0.40).timeout
        ok=(await _capture("care_workbench_%s_1280x720" % names[i],Vector2i(1280,720))) and ok
        ok=ok and int(shop.get("held_condition"))==records[i] and shop.call("_restoration_progress_states")==states[i] and model.get_instance_id()==model_id and saved==shop.call("_build_save_payload") and camera.global_transform.is_equal_approx(view)
        for label in shop.get("restoration_progress_signs"):
            var point: Vector2=camera.unproject_position(label.global_position)
            ok=ok and not camera.is_position_behind(label.global_position) and Rect2(Vector2.ZERO,Vector2(1280,720)).has_point(point)
    ok=ok and int(shop.get("cash"))==cash_before-3
    shop.set("high_contrast",true)
    shop.set("large_text",true)
    shop.set("soft_lighting",true)
    shop.call("_apply_accessibility")
    shop.call("_hide_world_guides")
    root.size=Vector2i(1920,1080)
    await create_timer(0.75).timeout
    ok=(await _capture("care_workbench_restored_comfort_1920x1080",Vector2i(1920,1080))) and ok
    ok=ok and shop.call("_restoration_progress_states")==states[3]
    # Matched close views use the real held model, only repositioned for
    # evidence in this developer-only harness. No extra inventory unit.
    root.size=Vector2i(1280,720)
    for sku in [16,0,3,5]:
        camera.rotation=Vector3.ZERO
        if not _prepare_restoration_capture(shop,sku):
            return false
        held=shop.get("held_item")
        model=held.get_child(0)
        var original_held_position: Vector3=held.position
        var original_id: int=model.get_instance_id()
        held.position=Vector3(0,-0.05,-1.20)
        shop.call("_fit_reserve_model",model,Vector3(0.78,0.48,0.40),Vector3(0,-0.24,0))
        ok=bool(shop.call("_inspect_held_condition")) and ok
        ok=bool(shop.call("_clean_held_condition")) and ok
        shop.call("_hide_world_guides")
        await create_timer(0.40).timeout
        ok=(await _capture("care_sku_%02d_cleaned_1280x720" % (sku+1),Vector2i(1280,720))) and ok
        var item_transform: Transform3D=model.global_transform
        ok=bool(shop.call("_repair_held_condition")) and ok
        shop.call("_hide_world_guides")
        await create_timer(0.40).timeout
        ok=(await _capture("care_sku_%02d_restored_1280x720" % (sku+1),Vector2i(1280,720))) and ok
        ok=ok and int(shop.get("held_condition"))==11 and model.get_instance_id()==original_id and model.global_transform.is_equal_approx(item_transform)
        held.position=original_held_position
    camera.rotation=Vector3.ZERO
    print("RESTORATION VISUAL CAPTURE: 13 workbench/comfort/paired merchandise frames; human visual review still required; pass=",ok)
    return ok

# Developer-only, matched real-engine material and lighting evidence.
# Frame intervals include CI scheduling, synchronization and rendering;
# they are not GPU-only timing or an estimate of player hardware FPS.
func _sample_visual_frame_intervals(label: String, samples: int, output: Array[String], budget_rows: Array[String]) -> bool:
    for i in range(6):
        await RenderingServer.frame_post_draw
    var durations: Array[float]=[]
    var previous: int=Time.get_ticks_usec()
    for i in range(samples):
        await RenderingServer.frame_post_draw
        var now: int=Time.get_ticks_usec()
        var ms: float=float(now-previous)/1000.0
        if ms<=0.0:
            return false
        durations.append(ms)
        output.append("%s,%d,%.3f" % [label,i+1,ms])
        # Engine-wide counters at the same post-draw boundary. These include
        # UI and other renderer passes; primitives are not asset triangle totals.
        budget_rows.append("%s,%d,%d,%d,%d,%d,%d,%d,%d" % [
            label,i+1,
            int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
            int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
            int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
            int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
            int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
            int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
            int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))])
        previous=now
    durations.sort()
    var p95: float=durations[clampi(ceili(float(samples)*0.95)-1,0,samples-1)]
    var median: float=(durations[floori(float(samples-1)*0.5)]+durations[floori(float(samples)*0.5)])*0.5
    print("MATERIAL FRAME INTERVAL: %s samples=%d median_ms=%.3f p95_ms=%.3f" % [label,samples,median,p95])
    return true

# Cache cardinality is distinct from live resources and engine memory.
# Count nested variants/finishes rather than only top-level source keys.
func _asset_cache_snapshot(shop: Node3D) -> Dictionary:
    var snapshot: Dictionary={}
    for cache_name in ["merchandise_box_mesh_cache","radio_disc_mesh_cache","merchandise_frustum_mesh_cache","merchandise_frustum_material_cache","furniture_geometry_cache","furniture_surface_profile_cache","ceramic_geometry_cache","ceramic_surface_profile_cache"]:
        var cache: Dictionary=shop.get(cache_name)
        var entries: int=cache.size()
        if cache_name in ["merchandise_frustum_material_cache","furniture_geometry_cache"]:
            entries=0
            for value in cache.values():
                if value is Dictionary:
                    entries+=value.size()
        snapshot[cache_name]=entries
    return snapshot

func _capture_material_lighting_audit(shop: Node3D) -> bool:
    var ok: bool=true
    var timing_rows: Array[String]=["scenario,sample,frame_interval_ms"]
    var budget_rows: Array[String]=["scenario,sample,draw_calls,render_objects,render_primitives,nodes,resources,orphans,engine_video_bytes"]
    var cache_snapshots: Dictionary={}
    root.size=Vector2i(1280,720)
    # Actual catalogue SKUs: side table, radio, ceramic plant, old books.
    for sku in [15,0,4,1]:
        # Day 2 makes SKU 15 available under the unchanged 4-day supplier rotation.
        if not _prepare_restoration_capture(shop,sku,2):
            return false
        var camera: Camera3D=shop.get("camera")
        var held: Node3D=shop.get("held_item")
        var model: Node3D=held.get_child(0)
        var model_id: int=model.get_instance_id()
        var original_position: Vector3=held.position
        shop.call("_fit_reserve_model",model,Vector3(0.78,0.48,0.40),Vector3(0,-0.24,0))
        shop.set("day_event_id","none")
        shop.call("_apply_day_atmosphere")
        var saved: Dictionary=shop.call("_build_save_payload")
        var view: Transform3D=camera.global_transform
        for distance in ["near","far"]:
            held.position=Vector3(0,-0.05,-1.20 if distance=="near" else -2.35)
            await create_timer(0.25).timeout
            ok=(await _capture("mat122_sku_%02d_clear_%s_1280x720" % [sku+1,distance],Vector2i(1280,720))) and ok
            ok=ok and model.get_instance_id()==model_id and camera.global_transform.is_equal_approx(view) and saved==shop.call("_build_save_payload")
        held.position=Vector3(0,-0.05,-1.20)
        shop.set("day_event_id","rain")
        shop.call("_apply_day_atmosphere")
        var rain_save: Dictionary=shop.call("_build_save_payload")
        await create_timer(0.25).timeout
        ok=(await _capture("mat122_sku_%02d_rain_near_1280x720" % (sku+1),Vector2i(1280,720))) and ok
        shop.set("soft_lighting",true)
        shop.set("high_contrast",true)
        shop.call("_apply_accessibility")
        shop.call("_hide_world_guides")
        await create_timer(0.25).timeout
        ok=(await _capture("mat122_sku_%02d_rain_comfort_1280x720" % (sku+1),Vector2i(1280,720))) and ok
        ok=ok and model.get_instance_id()==model_id and rain_save==shop.call("_build_save_payload")
        held.position=original_position
    # Measure a fixed sales-floor view, not the last close-up in the backroom.
    # The capture harness has gameplay processing paused for determinism.
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    var perf_player: Node3D=shop.get("player")
    var perf_head: Node3D=shop.get("head")
    var perf_camera: Camera3D=shop.get("camera")
    perf_player.position=Vector3(0,0.12,6.8)
    perf_player.rotation=Vector3.ZERO
    perf_head.rotation=Vector3(0.07,0,0)
    perf_camera.rotation=Vector3.ZERO
    shop.call("_hide_world_guides")
    for resolution in [Vector2i(1280,720),Vector2i(1920,1080)]:
        root.size=resolution
        for comfort in [false,true]:
            shop.set("high_contrast",comfort)
            shop.set("soft_lighting",comfort)
            shop.set("day_event_id","none")
            shop.call("_apply_accessibility")
            shop.call("_hide_world_guides")
            await create_timer(0.40).timeout
            var label: String="%dx%d_%s" % [resolution.x,resolution.y,"comfort" if comfort else "normal"]
            ok=(await _sample_visual_frame_intervals(label,20,timing_rows,budget_rows)) and ok
            cache_snapshots[label]=_asset_cache_snapshot(shop)
    var timing_file: FileAccess=FileAccess.open(OUT_DIR.path_join("mat122_frame_intervals.csv"),FileAccess.WRITE)
    if timing_file==null:
        return false
    timing_file.store_string("\n".join(timing_rows)+"\n")
    timing_file.close()
    var budget_file: FileAccess=FileAccess.open(OUT_DIR.path_join("perf130_render_budget.csv"),FileAccess.WRITE)
    if budget_file==null:
        return false
    budget_file.store_string("\n".join(budget_rows)+"\n")
    budget_file.close()
    var cache_file: FileAccess=FileAccess.open(OUT_DIR.path_join("perf130_cache_budget.json"),FileAccess.WRITE)
    if cache_file==null:
        return false
    cache_file.store_string(JSON.stringify({"schema":1,"scope":"developer-only static sales-floor view; counts not bytes; no absolute performance gate","scenarios":cache_snapshots}, "  "))
    cache_file.close()
    ok=ok and budget_rows.size()==81 and cache_snapshots.size()==4
    print("RENDER RESOURCE AUDIT: ",budget_rows.size()-1," sampled frames, cache snapshots=",cache_snapshots.size())
    print("MATERIAL LIGHTING AUDIT: 16 planned matched PNG frames; 80 frame interval samples; human review required; pass=",ok)
    return ok

# Capture the current architecture at a fixed angle, separate from merchandise close-ups.
func _capture_retail_architecture_audit(shop: Node3D) -> bool:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.set("reduced_motion",true)
    shop.set("soft_lighting",false)
    shop.call("_apply_accessibility")
    shop.call("_hide_world_guides")
    root.size=Vector2i(1280,720)
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    var world: Node3D=shop.get("world")
    var frames: Node3D=world.get_node_or_null("RetailInsetFrames") as Node3D
    if frames==null or frames.get_child_count()!=12:
        push_error("VISUAL QA FAILED: retail inset frame resources")
        return false
    player.position=Vector3(-3.8,0.12,1.0)
    player.rotation=Vector3.ZERO
    head.rotation=Vector3.ZERO
    camera.rotation=Vector3.ZERO
    var target:=Vector3(-7.54,2.65,-0.5)
    camera.look_at(target,Vector3.UP)
    var view: Transform3D=camera.global_transform
    var before: Dictionary=shop.call("_build_save_payload")
    var ok: bool=not camera.is_position_behind(target)
    for comfort in [false,true]:
        shop.set("high_contrast",comfort)
        shop.set("soft_lighting",comfort)
        shop.call("_apply_accessibility")
        shop.call("_hide_world_guides")
        await create_timer(0.4).timeout
        ok=(await _capture("arch125_inset_%s_1280x720" % ("comfort" if comfort else "normal"),Vector2i(1280,720))) and ok
        ok=ok and camera.global_transform.is_equal_approx(view) and before==shop.call("_build_save_payload")
    camera.rotation=Vector3.ZERO
    print("RETAIL ARCHITECTURE AUDIT: two matched frames; human review required; pass=",ok)
    return ok

# Fixed-camera comparison of both actual ceramic SKUs and all four sculpted
# profiles. Use the same held model node; only its existing appearance changes.
func _capture_ceramic_geometry_audit(shop: Node3D) -> bool:
    root.size=Vector2i(1280,720)
    var ok: bool=true
    for sku in [4,13]:
        if not _prepare_restoration_capture(shop,sku,2):
            return false
        var camera: Camera3D=shop.get("camera")
        var held: Node3D=shop.get("held_item")
        var original_position: Vector3=held.position
        var model: Node3D=held.get_child(0)
        shop.call("_apply_ceramic_variant",model,sku,0)
        shop.call("_fit_reserve_model",model,Vector3(0.78,0.48,0.40),Vector3(0,-0.24,0))
        held.position=Vector3(0,-0.05,-1.20)
        var view: Transform3D=camera.global_transform
        var saved: Dictionary=shop.call("_build_save_payload")
        var model_id: int=model.get_instance_id()
        var pose: Transform3D=model.transform
        for style in [0,6,7,8,9]:
            shop.call("_apply_ceramic_variant",model,sku,style)
            shop.call("_hide_world_guides")
            await create_timer(0.35).timeout
            ok=(await _capture("cer128_sku_%02d_style_%02d_1280x720" % [sku+1,style],Vector2i(1280,720))) and ok
            ok=ok and int(model.get_meta("ceramic_style",-1))==style and model.get_instance_id()==model_id and model.transform.is_equal_approx(pose) and camera.global_transform.is_equal_approx(view) and saved==shop.call("_build_save_payload")
        # Restore the actual held appearance before leaving the audit.
        shop.call("_apply_ceramic_variant",model,sku,int(shop.get("held_textile_variant")))
        held.position=original_position
    camera_reset_after_ceramic_audit(shop)
    print("CERAMIC GEOMETRY AUDIT: ten matched native render frames; human review required; pass=",ok)
    return ok

func camera_reset_after_ceramic_audit(shop: Node3D) -> void:
    var camera: Camera3D=shop.get("camera")
    camera.rotation=Vector3.ZERO

# Reuse the existing catalogue capture fixtures. Draw calls are the
# rendered-frame counters, not an assumed saving from resource reuse.
func _catalogue_render_audit(shop: Node3D, label: String, expected_cards: int) -> bool:
    var rows: Array=shop.get("desk_rows")
    var visible_cards: int=0
    for row in rows:
        var card: Panel=row["card"] as Panel
        if card.is_visible_in_tree():
            visible_cards+=1
            if (row["picture"] as TextureRect).texture==null or (row["icon"] as TextureRect).texture==null:
                return false
    var draw_calls: int=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    var before_layout: int=int(shop.get("qa_catalogue_layout_calls"))
    var before_style: int=int(shop.get("qa_catalogue_style_changes"))
    shop.call("_refresh_ui")
    var layouts: int=int(shop.get("qa_catalogue_layout_calls"))-before_layout
    var styles: int=int(shop.get("qa_catalogue_style_changes"))-before_style
    print("CATALOGUE RENDER AUDIT: ",label," visible_cards=",visible_cards," draw_calls=",draw_calls," refresh_layouts=",layouts," style_replacements=",styles)
    return visible_cards==expected_cards and layouts==rows.size() and styles==0

# Matched actual Windows renders; capture both paths without changing the
# camera, materials, collision, or saved business data. Report observed draw
# counters, rather than equating instance count with FPS improvement.
func _capture_floor_batch_audit(shop: Node3D) -> bool:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    shop.set("high_contrast",false)
    shop.set("reduced_motion",true)
    shop.set("soft_lighting",false)
    shop.call("_apply_accessibility")
    shop.call("_hide_world_guides")
    root.size=Vector2i(1280,720)
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    var saved: Dictionary=shop.call("_build_save_payload")
    var ok: bool=true
    # Validate actual instance readback using the real renderer, rather than
    # relying solely on the headless CPU transform contract.
    var batches: Array=shop.get("interior_floor_batches")
    var verified: int=0
    for node in batches:
        var batch: MultiMeshInstance3D=node as MultiMeshInstance3D
        var submitted: Array=batch.get_meta("floor_submitted_transforms",[])
        if batch.multimesh==null or submitted.size()!=batch.multimesh.instance_count:
            ok=false
            continue
        for i in range(submitted.size()):
            var expected: Transform3D=submitted[i]
            if expected.is_equal_approx(batch.multimesh.get_instance_transform(i)):
                verified+=1
            else:
                ok=false
    ok=ok and batches.size()==8 and verified==31
    print("DEV 134 FLOOR RENDER READBACK: verified=",verified,"/31 batches=",batches.size())
    for view_id in range(2):
        player.position=Vector3(0,0.12,5.8) if view_id==0 else Vector3(-3.8,0.12,1.0)
        player.rotation=Vector3.ZERO
        head.rotation=Vector3.ZERO
        camera.rotation=Vector3.ZERO
        camera.look_at(Vector3(0,0.1,-2.0) if view_id==0 else Vector3(3.0,0.1,-4.0),Vector3.UP)
        var pose: Transform3D=camera.global_transform
        for enabled in [false,true]:
            shop.call("_set_floor_plank_batching",enabled)
            await create_timer(0.5).timeout
            var counters: Array[int]=[]
            for i in range(9):
                await RenderingServer.frame_post_draw
                counters.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
            counters.sort()
            var label: String="floor133_view%d_%s" % [view_id+1,"batched" if enabled else "reference"]
            ok=(await _capture(label+"_1280x720",Vector2i(1280,720))) and ok
            ok=ok and counters[4]>0 and camera.global_transform.is_equal_approx(pose) and saved==shop.call("_build_save_payload")
            print("FLOOR BATCH RENDER AUDIT: ",label," median_draw_calls=",counters[4]," samples=",counters.size()," sorted_draw_calls=",counters)
    shop.call("_set_floor_plank_batching",true)
    camera.rotation=Vector3.ZERO
    return ok

# DEV 135: compare fixed board batches against their original meshes
# with identical camera, stock, local finishes and saved business state.
# DEV 137: match actual reserve rack frames at three physical capacities.
# Seed only isolated QA stock, never the player's save or purchase flow.
# DEV 138: isolate resource identity rather than changing draw topology.
# Compare independent copies of immutable packaging assets with the cache.
# DEV 139: exercise real occupancy changes with rack-local instancing.
# Empty and single-item cases must fall back without phantom packaging.
# DEV 140: matched full-stock render regression at two real resolutions.
# Timing is observed wall-clock frame interval, not isolated GPU timing.
# DEV 141: reproducible scene-wide resource profile. This is a static
# rendered fixture matrix, not a live gameplay FPS certification.
func _capture_scene_budget_profile(shop: Node3D) -> bool:
    var timings: Array[String]=["scenario,sample,frame_interval_ms"]
    var budgets: Array[String]=["scenario,sample,draw_calls,render_objects,render_primitives,nodes,resources,orphans,engine_video_bytes"]
    var states: Dictionary={}
    var ok: bool=true
    var original_enabled: bool=bool(shop.get("reserve_inventory_batching"))
    var scenarios: Array[String]=["empty_floor","stocked_floor","customer","rain","desk","decor_preview","warehouse_full"]
    for scenario in scenarios:
        shop.call("_new_game")
        shop.set("tutorial_active",false)
        shop.set("customer_timer",1000000.0)
        shop.call("_dismiss_customer")
        shop.set("high_contrast",false)
        shop.set("large_text",false)
        shop.set("reduced_motion",true)
        shop.set("soft_lighting",false)
        shop.set("day_event_id","none")
        shop.call("_apply_accessibility")
        var player: Node3D=shop.get("player")
        var head: Node3D=shop.get("head")
        var camera: Camera3D=shop.get("camera")
        player.position=Vector3(0,0.12,6.8)
        player.rotation=Vector3.ZERO
        head.rotation=Vector3(0.07,0,0)
        camera.rotation=Vector3.ZERO
        var stock: Array=shop.get("stock")
        if scenario!="empty_floor" and scenario!="warehouse_full":
            for sku in [0,2,15,17,20,23,24,26]:
                stock[sku]=2
                shop.call("_refresh_shelf",sku)
        if scenario=="customer":
            shop.call("_spawn_customer")
            ok=ok and is_instance_valid(shop.get("customer"))
        if scenario=="rain":
            shop.set("day_event_id","rain")
            shop.call("_apply_day_atmosphere")
        if scenario=="desk":
            shop.call("_toggle_desk")
            ok=ok and (shop.get("desk_ui") as Control).visible
        var before_preview: Dictionary=shop.call("_build_save_payload")
        if scenario=="decor_preview":
            ok=bool(shop.call("_preview_decoration_style")) and ok
            ok=ok and before_preview==shop.call("_build_save_payload")
        var reserve: Array=shop.get("backroom_stock")
        if scenario=="warehouse_full":
            reserve.fill(0)
            if not bool(shop.call("_qa_set_backroom_layout_level",2)):
                return false
            reserve[3]=24
            reserve[4]=8
            reserve[0]=16
            shop.call("_refresh_backroom_room")
            player.position=Vector3(8.25,0.12,-9.6)
            head.rotation=Vector3.ZERO
            camera.look_at(Vector3(8.25,1.35,-13.85),Vector3.UP)
            var occupied: int=0
            for cell in shop.get("backroom_slots"):
                occupied+=int(cell.visible)
            ok=ok and occupied==48
        shop.call("_refresh_ui")
        shop.call("_hide_world_guides")
        var saved: Dictionary=shop.call("_build_save_payload")
        var pose: Transform3D=camera.global_transform
        for dims in [Vector2i(1280,720),Vector2i(1920,1080)]:
            root.size=dims
            await create_timer(0.40).timeout
            var label: String="scene141_%s_%dx%d" % [scenario,dims.x,dims.y]
            var before_rows: int=budgets.size()
            ok=(await _sample_visual_frame_intervals(label,12,timings,budgets)) and ok
            ok=ok and budgets.size()==before_rows+12 and saved==shop.call("_build_save_payload") and camera.global_transform.is_equal_approx(pose)
            ok=(await _capture(label,dims)) and ok
            states[label]={"stock_total":stock.reduce(func(a,b): return int(a)+int(b),0),"reserve_total":reserve.reduce(func(a,b): return int(a)+int(b),0),"reserve_capacity":(shop.get("backroom_slots") as Array).size(),"customer_present":is_instance_valid(shop.get("customer")),"desk_visible":(shop.get("desk_ui") as Control).visible,"inventory_batching":bool(shop.get("reserve_inventory_batching")),"cache_counts":_asset_cache_snapshot(shop)}
        if scenario=="decor_preview":
            ok=bool(shop.call("_cancel_decoration_preview")) and ok
            ok=ok and before_preview==shop.call("_build_save_payload")
        if scenario=="warehouse_full":
            reserve.fill(0)
            player.position=Vector3(0,0.12,5.2)
            ok=bool(shop.call("_qa_set_backroom_layout_level",0)) and ok
        shop.call("_dismiss_customer")
    shop.call("_new_game")
    shop.call("_set_reserve_inventory_batching",original_enabled)
    root.size=Vector2i(1280,720)
    var timing_file: FileAccess=FileAccess.open(OUT_DIR.path_join("scene141_frame_intervals.csv"),FileAccess.WRITE)
    var budget_file: FileAccess=FileAccess.open(OUT_DIR.path_join("scene141_render_budget.csv"),FileAccess.WRITE)
    var state_file: FileAccess=FileAccess.open(OUT_DIR.path_join("scene141_scenarios.json"),FileAccess.WRITE)
    if timing_file==null or budget_file==null or state_file==null:
        return false
    timing_file.store_string("\n".join(timings)+"\n")
    budget_file.store_string("\n".join(budgets)+"\n")
    state_file.store_string(JSON.stringify({"schema":1,"scope":"static rendered QA fixtures; relative observations, not player GPU budgets","samples_per_scenario":12,"scenarios":states},"  "))
    timing_file.close()
    budget_file.close()
    state_file.close()
    ok=ok and timings.size()==169 and budgets.size()==169 and states.size()==14
    print("DEV 141 SCENE BUDGET: scenarios=",states.size()," frames=",budgets.size()-1," pass=",ok)
    return ok

# DEV 142: paired same-run desk exposure profile. The closed bookends help
# identify runner drift; reversing focus/all order reduces order confounding.
# Frame intervals are wall-clock observations, not isolated CPU/GPU timings.
func _capture_desk_exposure_profile(shop: Node3D) -> bool:
    var timings: Array[String]=["scenario,sample,frame_interval_ms"]
    var budgets: Array[String]=["scenario,sample,draw_calls,render_objects,render_primitives,nodes,resources,orphans,engine_video_bytes"]
    var states: Dictionary={}
    var ok: bool=true
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.set("reduced_motion",true)
    shop.set("soft_lighting",false)
    shop.set("day_event_id","none")
    shop.call("_apply_accessibility")
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    var desk: Control=shop.get("desk_ui")
    player.position=Vector3(0,0.12,6.8)
    player.rotation=Vector3.ZERO
    head.rotation=Vector3(0.07,0,0)
    camera.rotation=Vector3.ZERO
    var stock: Array=shop.get("stock")
    for sku in [0,2,15,17,20,23,24,26]:
        stock[sku]=2
        shop.call("_refresh_shelf",sku)
    if desk.visible:
        shop.call("_toggle_desk")
    shop.set("desk_show_all",false)
    shop.set("desk_advanced",false)
    shop.call("_refresh_ui")
    shop.call("_hide_world_guides")
    var saved: Dictionary=shop.call("_build_save_payload")
    var pose: Transform3D=camera.global_transform
    for dims in [Vector2i(1280,720),Vector2i(1920,1080)]:
        root.size=dims
        await create_timer(0.40).timeout
        var modes: Array[String]=["closed_before","focus","all","closed_after"]
        if dims.x==1920:
            modes=["closed_before","all","focus","closed_after"]
        for mode in modes:
            var show_desk: bool=mode in ["focus","all"]
            if desk.visible!=show_desk:
                shop.call("_toggle_desk")
            if show_desk and bool(shop.get("desk_show_all"))!=(mode=="all"):
                shop.call("_toggle_desk_show_all")
            shop.call("_refresh_ui")
            shop.call("_hide_world_guides")
            await create_timer(0.40).timeout
            var cards: int=0
            for row in shop.get("desk_rows"):
                if (row["card"] as Control).is_visible_in_tree():
                    cards+=1
            var expected_cards: int=9 if mode=="all" else (3 if mode=="focus" else 0)
            ok=ok and desk.visible==show_desk and cards==expected_cards
            var label: String="desk142_%s_%dx%d" % [mode,dims.x,dims.y]
            var before_rows: int=budgets.size()
            ok=(await _sample_visual_frame_intervals(label,12,timings,budgets)) and ok
            ok=ok and budgets.size()==before_rows+12 and saved==shop.call("_build_save_payload") and camera.global_transform.is_equal_approx(pose)
            ok=(await _capture(label,dims)) and ok
            states[label]={"mode":mode,"visible_cards":cards,"desk_visible":desk.visible,"width":dims.x,"height":dims.y,"pixels":dims.x*dims.y,"stock_total":stock.reduce(func(a,b): return int(a)+int(b),0),"soft_lighting":bool(shop.get("soft_lighting")),"inventory_batching":bool(shop.get("reserve_inventory_batching"))}
    shop.call("_new_game")
    root.size=Vector2i(1280,720)
    var timing_file: FileAccess=FileAccess.open(OUT_DIR.path_join("desk142_frame_intervals.csv"),FileAccess.WRITE)
    var budget_file: FileAccess=FileAccess.open(OUT_DIR.path_join("desk142_render_budget.csv"),FileAccess.WRITE)
    var state_file: FileAccess=FileAccess.open(OUT_DIR.path_join("desk142_scenarios.json"),FileAccess.WRITE)
    if timing_file==null or budget_file==null or state_file==null:
        return false
    timing_file.store_string("\n".join(timings)+"\n")
    budget_file.store_string("\n".join(budgets)+"\n")
    state_file.store_string(JSON.stringify({"schema":1,"scope":"same-run static desk exposure; not isolated GPU timing","samples_per_scenario":12,"scenarios":states},"  "))
    timing_file.close()
    budget_file.close()
    state_file.close()
    ok=ok and timings.size()==97 and budgets.size()==97 and states.size()==8
    print("DEV 142 DESK EXPOSURE: scenarios=",states.size()," frames=",budgets.size()-1," pass=",ok)
    return ok

# DEV 142: developer-only, one-factor-at-a-time rendering cost isolation.
# Hiding glass/contact geometry includes submission and blending effects;
# this is NOT a direct measurement of fragment overdraw or GPU pass time.
func _capture_render_cost_isolation(shop: Node3D) -> bool:
    if not bool(shop.get("qa_mode")):
        return false
    var timing_rows: Array[String]=["scenario,sample,frame_interval_ms"]
    var budget_rows: Array[String]=["scenario,sample,draw_calls,render_objects,render_primitives,nodes,resources,orphans,engine_video_bytes"]
    var states: Dictionary={}
    var ok: bool=true
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.set("reduced_motion",true)
    shop.set("soft_lighting",false)
    shop.set("day_event_id","none")
    shop.call("_apply_accessibility")
    var stock: Array=shop.get("stock")
    for sku in [0,2,15,17,20,23,24,26]:
        stock[sku]=2
        shop.call("_refresh_shelf",sku)
    shop.call("_refresh_ui")
    shop.call("_hide_world_guides")
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    var panes: Array=shop.get("storefront_window_meshes")
    var fallbacks: Array=shop.get("weather_window_materials")
    if panes.size()!=2 or fallbacks.size()!=2:
        return false
    var original_materials: Array[Material]=[]
    var original_pane_visibility: Array[bool]=[]
    for pane in panes:
        original_materials.append((pane as MeshInstance3D).material_override)
        original_pane_visibility.append((pane as MeshInstance3D).visible)
    var contact_visibility: Dictionary={}
    var pools: Dictionary=shop.get("merchandise_contact_pools")
    for pool in pools.values():
        for mask in pool:
            if is_instance_valid(mask):
                contact_visibility[mask]=(mask as MeshInstance3D).visible
    var lamp_visibility: Dictionary={}
    for lamp in shop.get("shop_lamps"):
        if is_instance_valid(lamp) and bool(lamp.get_meta("interior_style_lamp",false)):
            lamp_visibility[lamp]=(lamp as Light3D).visible
    var active_contacts: int=0
    for mask in contact_visibility:
        active_contacts+=int(contact_visibility[mask] and (mask as MeshInstance3D).is_visible_in_tree())
    var active_lamps: int=0
    for lamp in lamp_visibility:
        active_lamps+=int(lamp_visibility[lamp] and (lamp as Light3D).is_visible_in_tree())
    if active_contacts<=0 or active_lamps<=0 or not original_pane_visibility[0]:
        return false
    var saved: Dictionary=shop.call("_build_save_payload")
    for fixture in ["glass","interior"]:
        if fixture=="glass":
            var pane_center: Vector3=(panes[0] as MeshInstance3D).global_position
            player.position=Vector3(pane_center.x,0.12,pane_center.z-3.0)
            player.rotation=Vector3(0,PI,0)
            head.rotation=Vector3.ZERO
            camera.look_at(pane_center,Vector3.UP)
            ok=ok and not camera.is_position_behind(pane_center)
        else:
            player.position=Vector3(0,0.12,6.8)
            player.rotation=Vector3.ZERO
            head.rotation=Vector3(0.07,0,0)
            camera.rotation=Vector3.ZERO
        var pose: Transform3D=camera.global_transform
        for dims in [Vector2i(1280,720),Vector2i(1920,1080)]:
            root.size=dims
            # Typed array assignment must not use an untyped ternary literal (Godot 4.4 runtime).
            var variants: Array[String]=["baseline_before","plain","hidden","baseline_after"]
            if fixture!="glass":
                variants[1]="contacts_hidden"
                variants[2]="lamps_hidden"
            if dims.x==1920:
                var swap: String=variants[1]
                variants[1]=variants[2]
                variants[2]=swap
            for variant in variants:
                # Restore every affected property first, then alter one factor.
                for i in range(panes.size()):
                    var pane: MeshInstance3D=panes[i]
                    pane.visible=original_pane_visibility[i] and variant!="hidden"
                    pane.material_override=fallbacks[i] if variant=="plain" else original_materials[i]
                for mask in contact_visibility:
                    (mask as MeshInstance3D).visible=bool(contact_visibility[mask]) and variant!="contacts_hidden"
                for lamp in lamp_visibility:
                    (lamp as Light3D).visible=bool(lamp_visibility[lamp]) and variant!="lamps_hidden"
                await create_timer(0.40).timeout
                var pane_count: int=0
                var plain_count: int=0
                var contact_count: int=0
                var lamp_count: int=0
                for i in range(panes.size()):
                    var pane: MeshInstance3D=panes[i]
                    pane_count+=int(pane.is_visible_in_tree())
                    plain_count+=int(pane.material_override==fallbacks[i])
                for mask in contact_visibility:
                    contact_count+=int((mask as MeshInstance3D).is_visible_in_tree())
                for lamp in lamp_visibility:
                    lamp_count+=int((lamp as Light3D).is_visible_in_tree())
                ok=ok and (pane_count==0 if variant=="hidden" else pane_count==2)
                ok=ok and (plain_count==2 if variant=="plain" else plain_count==0)
                ok=ok and contact_count==(0 if variant=="contacts_hidden" else active_contacts)
                ok=ok and lamp_count==(0 if variant=="lamps_hidden" else active_lamps)
                var label: String="cost142_%s_%s_%dx%d" % [fixture,variant,dims.x,dims.y]
                var before_rows: int=budget_rows.size()
                ok=(await _sample_visual_frame_intervals(label,12,timing_rows,budget_rows)) and ok
                ok=(await _capture(label,dims)) and ok
                ok=ok and budget_rows.size()==before_rows+12 and saved==shop.call("_build_save_payload") and camera.global_transform.is_equal_approx(pose)
                states[label]={"fixture":fixture,"variant":variant,"visible_panes":pane_count,"plain_panes":plain_count,"visible_contact_nodes":contact_count,"visible_retail_lights":lamp_count,"width":dims.x,"height":dims.y,"stock_total":stock.reduce(func(a,b): return int(a)+int(b),0)}
    # Last variant restores baseline, and explicit checks guard future edits.
    for i in range(panes.size()):
        var pane: MeshInstance3D=panes[i]
        ok=ok and pane.visible==original_pane_visibility[i] and pane.material_override==original_materials[i]
    for mask in contact_visibility:
        ok=ok and (mask as MeshInstance3D).visible==bool(contact_visibility[mask])
    for lamp in lamp_visibility:
        ok=ok and (lamp as Light3D).visible==bool(lamp_visibility[lamp])
    shop.call("_new_game")
    root.size=Vector2i(1280,720)
    var timing_file: FileAccess=FileAccess.open(OUT_DIR.path_join("cost142_frame_intervals.csv"),FileAccess.WRITE)
    var budget_file: FileAccess=FileAccess.open(OUT_DIR.path_join("cost142_render_budget.csv"),FileAccess.WRITE)
    var state_file: FileAccess=FileAccess.open(OUT_DIR.path_join("cost142_scenarios.json"),FileAccess.WRITE)
    if timing_file==null or budget_file==null or state_file==null:
        return false
    timing_file.store_string("\n".join(timing_rows)+"\n")
    budget_file.store_string("\n".join(budget_rows)+"\n")
    state_file.store_string(JSON.stringify({"schema":1,"scope":"static single-factor developer fixtures; wall-clock intervals, not GPU timestamps; visible counts not frustum counts","samples_per_scenario":12,"scenarios":states},"  "))
    timing_file.close()
    budget_file.close()
    state_file.close()
    ok=ok and timing_rows.size()==193 and budget_rows.size()==193 and states.size()==16
    print("DEV 142 RENDER COST ISOLATION: scenarios=",states.size()," frames=",budget_rows.size()-1," pass=",ok)
    return ok

# DEV 142: test a bounded retail-light radius candidate without changing
# player defaults. The pass marker certifies evidence/restore, not adoption.
# Coarse screen-content guard, calibrated against archived real floor and
# obstructed reverse fixtures. It detects the known uniform-surface failure,
# not semantic visibility or final human art approval. Ignore HUD margins.
func _retail_light_view_signature(frame: Image) -> Dictionary:
    var bins: Dictionary={}
    var pixels: Array[Vector3i]=[]
    var edges: int=0
    var comparisons: int=0
    var dominant: int=0
    for y in range(20):
        for x in range(32):
            var px: int=clampi(int(float(frame.get_width())*(0.15+0.70*(float(x)+0.5)/32.0)),0,frame.get_width()-1)
            var py: int=clampi(int(float(frame.get_height())*(0.25+0.60*(float(y)+0.5)/20.0)),0,frame.get_height()-1)
            var c: Color=frame.get_pixel(px,py)
            var rgb:=Vector3i(roundi(c.r*255.0),roundi(c.g*255.0),roundi(c.b*255.0))
            var key:=Vector3i(rgb.x>>4,rgb.y>>4,rgb.z>>4)
            var count: int=int(bins.get(key,0))+1
            bins[key]=count
            dominant=maxi(dominant,count)
            if x>0:
                var dx: Vector3i=rgb-pixels[pixels.size()-1]
                edges+=int(maxi(absi(dx.x),maxi(absi(dx.y),absi(dx.z)))>=12)
                comparisons+=1
            if y>0:
                var dy: Vector3i=rgb-pixels[pixels.size()-32]
                edges+=int(maxi(absi(dy.x),maxi(absi(dy.y),absi(dy.z)))>=12)
                comparisons+=1
            pixels.append(rgb)
    var dominant_fraction: float=float(dominant)/640.0
    var edge_fraction: float=float(edges)/float(maxi(comparisons,1))
    return {"sample_count":640,"quantized_colors":bins.size(),"dominant_fraction":dominant_fraction,"edge_fraction":edge_fraction,"pass":bins.size()>=12 and dominant_fraction<=0.75 and edge_fraction>=0.08}

func _capture_retail_range_candidate(shop: Node3D) -> bool:
    var timings: Array[String]=["scenario,sample,frame_interval_ms"]
    var budgets: Array[String]=["scenario,sample,draw_calls,render_objects,render_primitives,nodes,resources,orphans,engine_video_bytes"]
    var states: Dictionary={}
    var ok: bool=true
    for fixture in ["normal_floor","comfort_floor","normal_diagonal","comfort_diagonal"]:
        shop.call("_new_game")
        shop.set("tutorial_active",false)
        shop.set("customer_timer",1000000.0)
        shop.call("_dismiss_customer")
        shop.set("high_contrast",fixture.begins_with("comfort"))
        shop.set("large_text",false)
        shop.set("reduced_motion",true)
        shop.set("soft_lighting",fixture.begins_with("comfort"))
        shop.set("day_event_id","none")
        shop.call("_apply_accessibility")
        var player: Node3D=shop.get("player")
        var head: Node3D=shop.get("head")
        var camera: Camera3D=shop.get("camera")
        # Reuse the previously rendered floor133 view 2 rather than placing
        # the camera in the obstructed rear fixture. The same eye height is
        # maintained; neither world geometry nor gameplay camera is modified.
        var diagonal: bool=fixture.ends_with("diagonal")
        player.position=Vector3(-3.8,0.12,1.0) if diagonal else Vector3(0,0.12,6.8)
        player.rotation=Vector3.ZERO
        head.rotation=Vector3.ZERO if diagonal else Vector3(0.07,0,0)
        camera.rotation=Vector3.ZERO
        if diagonal:
            camera.look_at(Vector3(3.0,0.1,-4.0),Vector3.UP)
        var stock: Array=shop.get("stock")
        for sku in [0,2,15,17,20,23,24,26]:
            stock[sku]=2
            shop.call("_refresh_shelf",sku)
        shop.call("_refresh_ui")
        shop.call("_hide_world_guides")
        var lamps: Array[OmniLight3D]=[]
        var light_profiles: Array[Dictionary]=[]
        for lamp in shop.get("shop_lamps"):
            if is_instance_valid(lamp) and bool(lamp.get_meta("interior_style_lamp",false)):
                lamps.append(lamp)
                light_profiles.append({"energy":lamp.light_energy,"color":lamp.light_color,"specular":lamp.light_specular,"attenuation":lamp.omni_attenuation,"shadow":lamp.shadow_enabled,"visible":lamp.visible})
        if lamps.size()!=3:
            return false
        var save: Dictionary=shop.call("_build_save_payload")
        var pose: Transform3D=camera.global_transform
        for dims in [Vector2i(1280,720),Vector2i(1920,1080)]:
            root.size=dims
            var before_image: Image
            var first_candidate_image: Image
            # A-B-A-B-A: each candidate window is bracketed by baseline
            # windows, with independent warmup and exact restoration checks.
            for variant in ["baseline_before","candidate_1","baseline_middle","candidate_2","baseline_after"]:
                var candidate: bool=variant.begins_with("candidate")
                ok=bool(shop.call("_qa_set_retail_lamp_range_candidate",candidate)) and ok
                await create_timer(0.40).timeout
                var ranges: Array[float]=[]
                for i in range(lamps.size()):
                    var lamp: OmniLight3D=lamps[i]
                    var expected_range: float=float(lamp.get_meta("normal_range"))-(0.60 if candidate else 0.0)
                    ranges.append(lamp.omni_range)
                    ok=ok and is_equal_approx(lamp.omni_range,expected_range)
                    ok=ok and light_profiles[i]=={"energy":lamp.light_energy,"color":lamp.light_color,"specular":lamp.light_specular,"attenuation":lamp.omni_attenuation,"shadow":lamp.shadow_enabled,"visible":lamp.visible}
                var label: String="light142r_%s_%s_%dx%d" % [fixture,variant,dims.x,dims.y]
                var before_rows: int=budgets.size()
                ok=(await _sample_visual_frame_intervals(label,12,timings,budgets)) and ok
                ok=(await _capture(label,dims)) and ok
                var frame: Image=Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join(label+".png")))
                var visibility: Dictionary={}
                if frame==null or frame.is_empty():
                    ok=false
                else:
                    visibility=_retail_light_view_signature(frame)
                    var visible_ok: bool=bool(visibility["pass"])
                    if not visible_ok:
                        push_error("VISUAL QA FAILED: obstructed lighting fixture "+label)
                    ok=ok and visible_ok
                    if variant=="baseline_before":
                        before_image=frame
                    elif variant=="candidate_1":
                        first_candidate_image=frame
                    elif candidate:
                        ok=ok and first_candidate_image!=null and first_candidate_image.get_size()==frame.get_size() and first_candidate_image.get_data()==frame.get_data()
                    else:
                        ok=ok and before_image!=null and before_image.get_size()==frame.get_size() and before_image.get_data()==frame.get_data()
                ok=ok and budgets.size()==before_rows+12 and save==shop.call("_build_save_payload") and camera.global_transform.is_equal_approx(pose)
                states[label]={"fixture":fixture,"variant":variant,"width":dims.x,"height":dims.y,"lamp_ranges":ranges,"stock_total":stock.reduce(func(a,b): return int(a)+int(b),0),"high_contrast":bool(shop.get("high_contrast")),"soft_lighting":bool(shop.get("soft_lighting")),"visible_lamps":lamps.size(),"view_signature":visibility,"camera_origin":[pose.origin.x,pose.origin.y,pose.origin.z],"camera_forward":[-pose.basis.z.x,-pose.basis.z.y,-pose.basis.z.z]}
        ok=bool(shop.call("_qa_set_retail_lamp_range_candidate",false)) and ok
    shop.call("_new_game")
    root.size=Vector2i(1280,720)
    var timing_file: FileAccess=FileAccess.open(OUT_DIR.path_join("light142r_frame_intervals.csv"),FileAccess.WRITE)
    var budget_file: FileAccess=FileAccess.open(OUT_DIR.path_join("light142r_render_budget.csv"),FileAccess.WRITE)
    var state_file: FileAccess=FileAccess.open(OUT_DIR.path_join("light142r_scenarios.json"),FileAccess.WRITE)
    if timing_file==null or budget_file==null or state_file==null:
        return false
    timing_file.store_string("\n".join(timings)+"\n")
    budget_file.store_string("\n".join(budgets)+"\n")
    state_file.store_string(JSON.stringify({"schema":2,"scope":"developer-only representative views, A-B-A-B-A, human visual review and hardware validation still required","samples_per_scenario":12,"scenarios":states},"  "))
    timing_file.close()
    budget_file.close()
    state_file.close()
    ok=ok and timings.size()==481 and budgets.size()==481 and states.size()==40
    print("DEV 142 REPRESENTATIVE LIGHT CANDIDATE: scenarios=",states.size()," frames=",budgets.size()-1," pass=",ok)
    return ok

# DEV 143: measure synchronous atmosphere submission, not GPU time.
# No save writes, no changed light ranges, no player-facing candidate.
func _cpu143_set_state(shop: Node3D, fixture: String) -> void:
    shop.set("day_event_id","rain" if fixture in ["rain","contrast"] else "none")
    shop.set("soft_lighting",fixture in ["soft","contrast"])
    shop.set("high_contrast",fixture=="contrast")
    shop.set("interior_accessory_index",["normal","rain","soft","contrast"].find(fixture))

func _cpu143_snapshot(shop: Node3D) -> Array:
    var state: Array=[]
    var sun: DirectionalLight3D=shop.get("sunlight_light")
    var env: Environment=shop.get("shop_environment")
    if sun==null or env==null:
        return []
    state.append([sun.get_instance_id(),sun.light_energy,sun.light_color,sun.light_specular,sun.visible,env.get_instance_id(),env.ambient_light_energy,env.background_color])
    for lamp in shop.get("shop_lamps"):
        if not is_instance_valid(lamp):
            return []
        state.append([lamp.get_instance_id(),lamp.light_energy,lamp.light_color,lamp.light_specular,lamp.omni_range,lamp.omni_attenuation,lamp.shadow_enabled,lamp.visible])
    for name in ["shop_lamp_shade_finish","shop_lamp_shade_plain","weather_sidewalk_material"]:
        var material: StandardMaterial3D=shop.get(name)
        if material==null:
            return []
        state.append([material.get_instance_id(),material.albedo_color])
    for material in shop.get("weather_window_materials"):
        state.append([material.get_instance_id(),material.albedo_color])
    for name in ["storefront_glass_material","collectible_glass_material","weather_sidewalk_shader","textile_contact_material","merchandise_contact_material","showroom_shadow_material"]:
        var shader: ShaderMaterial=shop.get(name)
        if shader==null:
            return []
        var values: Array=[shader.get_instance_id()]
        var parameters: Array[String]=["strength"]
        if name=="storefront_glass_material":
            parameters=["pane_tint","reflection_strength","reflection_tint"]
        elif name=="collectible_glass_material":
            parameters=["reflection_strength","reflection_tint"]
        elif name=="weather_sidewalk_shader":
            parameters=["surface_tint","rainy"]
        for parameter in parameters:
            values.append(shader.get_shader_parameter(parameter))
        state.append(values)
    var sidewalk: MeshInstance3D=shop.get("weather_sidewalk_mesh")
    if not is_instance_valid(sidewalk) or sidewalk.material_override==null:
        return []
    state.append(sidewalk.material_override.get_instance_id())
    for name in ["weather_puddles","textile_contact_shadows","shop_lamp_shades","storefront_window_meshes"]:
        for node in shop.get(name):
            if is_instance_valid(node):
                state.append([node.get_instance_id(),node.visible,node.material_override.get_instance_id() if node.material_override!=null else 0])
    for name in ["textile_shelf_shadows","merchandise_contact_pools"]:
        var pools: Dictionary=shop.get(name)
        for masks in pools.values():
            for mask in masks:
                state.append([mask.get_instance_id(),mask.visible])
    var bays: Dictionary=shop.get("furniture_showroom")
    for bay in bays.values():
        var contact: MeshInstance3D=bay["contact_shadow"]
        if is_instance_valid(contact):
            state.append([contact.get_instance_id(),contact.visible])
    return state

func _cpu143_prepare(shop: Node3D, fixture: String) -> void:
    shop.call("_qa_set_atmosphere_profile_mode",1)
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    shop.set("large_text",false)
    shop.set("reduced_motion",true)
    shop.set("decoration_preview_active",false)
    _cpu143_set_state(shop,fixture)
    shop.call("_apply_accessibility")
    var stock: Array=shop.get("stock")
    for sku in [0,2,15,17,20,23,24,26]:
        stock[sku]=2
        shop.call("_refresh_shelf",sku)
    shop.call("_refresh_ui")
    shop.call("_hide_world_guides")
    # Static atmosphere profiling must not include the timed shop-opening HUD
    # accent triggered by _new_game. Its normal visual QA remains untouched.
    var manager: Node=shop.get("ui_vfx")
    manager.call("reset_session_feedback")
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    player.position=Vector3(0,0.12,6.8)
    player.rotation=Vector3.ZERO
    head.rotation=Vector3(0.07,0,0)
    camera.rotation=Vector3.ZERO
    if fixture=="rain":
        var panes: Array=shop.get("storefront_window_meshes")
        var pane_center: Vector3=(panes[0] as MeshInstance3D).global_position
        player.position=Vector3(pane_center.x,0.12,pane_center.z-3.0)
        player.rotation=Vector3(0,PI,0)
        head.rotation=Vector3.ZERO
        camera.look_at(pane_center,Vector3.UP)

func _capture_atmosphere_cpu_profile(shop: Node3D) -> bool:
    if not bool(shop.get("qa_mode")):
        return false
    var timings: Array[String]=["fixture,mode,window,sample,calls,elapsed_us"]
    var states: Dictionary={}
    var ok: bool=true
    var fixtures: Array[String]=["normal","rain","soft","contrast"]
    for fixture in fixtures:
        _cpu143_prepare(shop,fixture)
        var manager: Node=shop.get("ui_vfx")
        var opening: Control=manager.call("accent_for","shop_opening") as Control
        if not is_instance_valid(opening) or opening.visible:
            push_error("VISUAL QA FAILED: atmosphere fixture opening accent was not reset")
            return false
        var saved: Dictionary=shop.call("_build_save_payload")
        var camera: Camera3D=shop.get("camera")
        var pose: Transform3D=camera.global_transform
        ok=bool(shop.call("_qa_set_atmosphere_profile_mode",0)) and ok
        shop.call("_apply_day_atmosphere")
        var expected: Array=_cpu143_snapshot(shop)
        ok=ok and not expected.is_empty()
        for dims in [Vector2i(1280,720),Vector2i(1920,1080)]:
            root.size=dims
            var reference: Image
            for mode in [0,1,2]:
                ok=bool(shop.call("_qa_set_atmosphere_profile_mode",mode)) and ok
                shop.call("_apply_day_atmosphere")
                await create_timer(0.30).timeout
                var label: String="cpu143_%s_m%d_%dx%d" % [fixture,mode,dims.x,dims.y]
                ok=(await _capture(label,dims)) and ok
                var frame: Image=Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join(label+".png")))
                var pixels_match: bool=false
                if frame!=null and not frame.is_empty():
                    if mode==0:
                        reference=frame
                        pixels_match=true
                    else:
                        pixels_match=reference!=null and reference.get_size()==frame.get_size() and reference.get_data()==frame.get_data()
                var state_match: bool=expected==_cpu143_snapshot(shop)
                ok=ok and pixels_match and state_match and not opening.visible and saved==shop.call("_build_save_payload") and camera.global_transform.is_equal_approx(pose)
                states[label]={"fixture":fixture,"mode":mode,"width":dims.x,"height":dims.y,"pixels_match_reference":pixels_match,"state_match_reference":state_match,"snapshot_entries":expected.size()}
        root.size=Vector2i(1280,720)
        var order: Array[int]=[0,1,2,1,0,2]
        if fixtures.find(fixture)%2==1:
            order.reverse()
        for window in range(order.size()):
            var mode: int=order[window]
            ok=bool(shop.call("_qa_set_atmosphere_profile_mode",mode)) and ok
            for warmup in range(4):
                shop.call("_apply_day_atmosphere")
            for sample in range(8):
                await RenderingServer.frame_post_draw
                var started: int=Time.get_ticks_usec()
                for repeat in range(16):
                    shop.call("_apply_day_atmosphere")
                var elapsed: int=Time.get_ticks_usec()-started
                timings.append("%s,%d,%d,%d,16,%d" % [fixture,mode,window+1,sample+1,elapsed])
                ok=ok and elapsed>0
            ok=ok and expected==_cpu143_snapshot(shop) and saved==shop.call("_build_save_payload") and camera.global_transform.is_equal_approx(pose)
    # Explicit changed-state paths: all modes must reach the reference
    # rain/contrast state, then return to the same normal state and save.
    _cpu143_prepare(shop,"normal")
    root.size=Vector2i(1280,720)
    ok=bool(shop.call("_qa_set_atmosphere_profile_mode",0)) and ok
    shop.call("_apply_day_atmosphere")
    var normal: Array=_cpu143_snapshot(shop)
    var saved_normal: Dictionary=shop.call("_build_save_payload")
    _cpu143_set_state(shop,"contrast")
    shop.call("_apply_day_atmosphere")
    var changed: Array=_cpu143_snapshot(shop)
    ok=ok and not normal.is_empty() and not changed.is_empty() and normal!=changed
    _cpu143_set_state(shop,"normal")
    shop.call("_apply_day_atmosphere")
    ok=ok and normal==_cpu143_snapshot(shop)
    var transition_checks: Dictionary={}
    var transition_order: Array[int]=[2,0,1,2,1,0]
    for window in range(transition_order.size()):
        var mode: int=transition_order[window]
        ok=bool(shop.call("_qa_set_atmosphere_profile_mode",mode)) and ok
        _cpu143_set_state(shop,"contrast")
        shop.call("_apply_day_atmosphere")
        var changed_ok: bool=changed==_cpu143_snapshot(shop)
        _cpu143_set_state(shop,"normal")
        shop.call("_apply_day_atmosphere")
        var restored_ok: bool=normal==_cpu143_snapshot(shop)
        ok=ok and changed_ok and restored_ok
        for sample in range(8):
            await RenderingServer.frame_post_draw
            var started: int=Time.get_ticks_usec()
            for repeat in range(8):
                _cpu143_set_state(shop,"contrast")
                shop.call("_apply_day_atmosphere")
                _cpu143_set_state(shop,"normal")
                shop.call("_apply_day_atmosphere")
            var elapsed: int=Time.get_ticks_usec()-started
            timings.append("transition,%d,%d,%d,16,%d" % [mode,window+1,sample+1,elapsed])
            ok=ok and elapsed>0
        var final_ok: bool=normal==_cpu143_snapshot(shop) and saved_normal==shop.call("_build_save_payload")
        ok=ok and final_ok
        transition_checks[str(window+1)]={"mode":mode,"changed_match":changed_ok,"restored_match":restored_ok,"final_match":final_ok}
    ok=bool(shop.call("_qa_set_atmosphere_profile_mode",1)) and ok
    shop.call("_new_game")
    root.size=Vector2i(1280,720)
    var timing_file: FileAccess=FileAccess.open(OUT_DIR.path_join("cpu143_atmosphere_batches.csv"),FileAccess.WRITE)
    var state_file: FileAccess=FileAccess.open(OUT_DIR.path_join("cpu143_atmosphere_states.json"),FileAccess.WRITE)
    if timing_file==null or state_file==null:
        return false
    timing_file.store_string("\n".join(timings)+"\n")
    state_file.store_string(JSON.stringify({"schema":1,"scope":"synchronous wall-clock CPU submission batches; not GPU timestamps or per-frame FPS; transition timing includes fixture field assignments","modes":{"0":"reference lamp writes","1":"existing player guards","2":"developer-only resource guard candidate"},"calls_per_batch":16,"samples_per_window":8,"windows_per_fixture":6,"fixtures":fixtures,"scenarios":states,"transitions":transition_checks,"restored_mode":int(shop.get("qa_atmosphere_profile_mode"))},"  "))
    timing_file.close()
    state_file.close()
    ok=ok and timings.size()==241 and states.size()==24 and transition_checks.size()==6 and int(shop.get("qa_atmosphere_profile_mode"))==1
    print("DEV 143 ATMOSPHERE CPU PROFILE: screenshots=",states.size()," batches=",timings.size()-1," calls=",(timings.size()-1)*16," pass=",ok)
    return ok

# DEV 143: compare the whole synchronous visual-comfort entry point.
# Reuse the strict atmosphere snapshot; test real local fixture changes.
func _palette143_fixture(shop: Node3D, fixture: String) -> bool:
    _cpu143_prepare(shop,"rain" if fixture=="rain" else ("contrast" if fixture=="comfort" else "normal"))
    var ok: bool=true
    if fixture.begins_with("decor"):
        var committed: Dictionary=shop.call("_build_save_payload")
        ok=bool(shop.call("_preview_decoration_finish","accessory"))
        ok=ok and bool(shop.get("decoration_preview_active")) and int(shop.get("decoration_draft_accessory"))==1
        ok=ok and committed==shop.call("_build_save_payload")
        if fixture=="decor_cancelled":
            ok=bool(shop.call("_cancel_decoration_preview")) and ok
            ok=ok and not bool(shop.get("decoration_preview_active")) and committed==shop.call("_build_save_payload")
    if fixture=="inventory_changed":
        var stock: Array=shop.get("stock")
        stock[0]=0
        stock[26]=1
        shop.call("_refresh_shelf",0)
        shop.call("_refresh_shelf",26)
        ok=ok and int(stock[0])==0 and int(stock[26])==1 and int(stock.reduce(func(a,b):return int(a)+int(b),0))==13
    if fixture.begins_with("annex"):
        var reserve: Array=shop.get("backroom_stock")
        reserve.fill(0)
        ok=bool(shop.call("_qa_set_backroom_layout_level",1)) and ok
        reserve[0]=18
        shop.call("_refresh_backroom_room")
        ok=ok and (shop.get("backroom_slots") as Array).size()==36
        if fixture=="annex_removed":
            reserve.fill(0)
            ok=bool(shop.call("_qa_set_backroom_layout_level",0)) and ok
            shop.call("_refresh_backroom_room")
        var level: int=0 if fixture=="annex_removed" else 1
        var expected_capacity: int=24 if level==0 else 36
        ok=ok and int(shop.get("backroom_layout_level"))==level and (shop.get("backroom_slots") as Array).size()==expected_capacity
        var player: Node3D=shop.get("player")
        var head: Node3D=shop.get("head")
        var camera: Camera3D=shop.get("camera")
        player.position=Vector3(2.25,0.12,-9.05) if level==0 else Vector3(8.25,0.12,-9.6)
        player.rotation=Vector3.ZERO
        head.rotation=Vector3.ZERO
        camera.rotation=Vector3.ZERO
        camera.look_at(Vector3(2.25,1.35,-13.85) if level==0 else Vector3(8.25,1.35,-13.85),Vector3.UP)
    shop.call("_refresh_ui")
    shop.call("_hide_world_guides")
    var manager: Node=shop.get("ui_vfx")
    manager.call("reset_session_feedback")
    return ok

# Both modes must recover from the same deliberately changed light inputs.
# No artificial resource mutation or persistent state change is left behind.
func _palette143_changed_start(shop: Node3D) -> bool:
    var contrast: bool=bool(shop.get("high_contrast"))
    var soft: bool=bool(shop.get("soft_lighting"))
    var event: String=str(shop.get("day_event_id"))
    var style_field: String="decoration_draft_accessory" if bool(shop.get("decoration_preview_active")) else "interior_accessory_index"
    var style: int=int(shop.get(style_field))
    shop.set("high_contrast",not contrast)
    shop.set("soft_lighting",not soft)
    shop.set("day_event_id","none" if event=="rain" else "rain")
    shop.set(style_field,(style+1)%4)
    shop.call("_apply_visual_comfort",false)
    var changed: Array=_cpu143_snapshot(shop)
    shop.set("high_contrast",contrast)
    shop.set("soft_lighting",soft)
    shop.set("day_event_id",event)
    shop.set(style_field,style)
    return not changed.is_empty()

func _palette143_inventory_readback(shop: Node3D) -> Dictionary:
    var stock: Array=shop.get("stock")
    var reserve: Array=shop.get("backroom_stock")
    var slots: Array=shop.get("backroom_slots")
    var visible_reserve: int=0
    for slot in slots:
        visible_reserve+=int(slot.visible)
    return {"stock_total":stock.reduce(func(a,b):return int(a)+int(b),0),"reserve_total":reserve.reduce(func(a,b):return int(a)+int(b),0),"reserve_visible":visible_reserve,"capacity":slots.size(),"layout":int(shop.get("backroom_layout_level")),"preview":bool(shop.get("decoration_preview_active")),"accessory":int(shop.get("decoration_draft_accessory")) if bool(shop.get("decoration_preview_active")) else int(shop.get("interior_accessory_index")),"rain":str(shop.get("day_event_id"))=="rain","contrast":bool(shop.get("high_contrast")),"soft":bool(shop.get("soft_lighting"))}

func _capture_palette_dedup_profile(shop: Node3D) -> bool:
    if not bool(shop.get("qa_mode")):
        return false
    var rows: Array[String]=["fixture,mode,window,sample,calls,elapsed_us"]
    var states: Dictionary={}
    var fixtures: Array[String]=["normal","rain","comfort","decor_preview","decor_cancelled","inventory_changed","annex_expanded","annex_removed"]
    var ok: bool=true
    for fixture in fixtures:
        ok=_palette143_fixture(shop,fixture) and ok
        shop.call("_apply_visual_comfort",false)
        var expected: Array=_cpu143_snapshot(shop)
        var saved: Dictionary=shop.call("_build_save_payload")
        var inventory: Dictionary=_palette143_inventory_readback(shop)
        ok=ok and not expected.is_empty() and inventory["reserve_total"]==inventory["reserve_visible"]
        var camera: Camera3D=shop.get("camera")
        var pose: Transform3D=camera.global_transform
        var fov: float=camera.fov
        for dims in [Vector2i(1280,720),Vector2i(1920,1080)]:
            root.size=dims
            var reference: Image
            for mode in [0,1]:
                ok=_palette143_changed_start(shop) and ok
                var previous: Array=_cpu143_snapshot(shop)
                ok=ok and previous!=expected
                shop.set("qa_palette_call_count",0)
                shop.call("_apply_visual_comfort",mode==1)
                var count: int=int(shop.get("qa_palette_call_count"))
                shop.set("qa_palette_call_count",-1)
                var state_match: bool=expected==_cpu143_snapshot(shop) and inventory==_palette143_inventory_readback(shop) and saved==shop.call("_build_save_payload")
                await create_timer(0.40).timeout
                var label: String="palette143_%s_m%d_%dx%d" % [fixture,mode,dims.x,dims.y]
                ok=(await _capture(label,dims)) and ok
                var frame: Image=Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join(label+".png")))
                var exact: bool=false
                if frame!=null and not frame.is_empty():
                    if mode==0:
                        reference=frame
                        exact=true
                    else:
                        exact=reference!=null and reference.get_size()==frame.get_size() and reference.get_data()==frame.get_data()
                ok=ok and state_match and exact and count==2-mode and camera.global_transform.is_equal_approx(pose) and is_equal_approx(camera.fov,fov)
                states[label]={"fixture":fixture,"mode":mode,"width":dims.x,"height":dims.y,"palette_calls":count,"state_match":state_match,"rgba_exact":exact,"snapshot_entries":expected.size(),"inventory":inventory}
        root.size=Vector2i(1280,720)
        var order: Array[int]=[0,1,1,0]
        if fixtures.find(fixture)%2==1:
            order.reverse()
            order=[1,0,0,1]
        for window in range(order.size()):
            var mode: int=order[window]
            for warmup in range(3):
                shop.call("_apply_visual_comfort",mode==1)
            for sample in range(8):
                await RenderingServer.frame_post_draw
                var started: int=Time.get_ticks_usec()
                for repeat in range(8):
                    shop.call("_apply_visual_comfort",mode==1)
                var elapsed: int=Time.get_ticks_usec()-started
                rows.append("%s,%d,%d,%d,8,%d" % [fixture,mode,window+1,sample+1,elapsed])
                ok=ok and elapsed>0
            ok=ok and expected==_cpu143_snapshot(shop) and saved==shop.call("_build_save_payload") and inventory==_palette143_inventory_readback(shop)
    # Restore base fixture before returning to other visual QA.
    shop.set("qa_palette_call_count",-1)
    shop.call("_new_game")
    root.size=Vector2i(1280,720)
    var tf: FileAccess=FileAccess.open(OUT_DIR.path_join("palette143_batches.csv"),FileAccess.WRITE)
    var sf: FileAccess=FileAccess.open(OUT_DIR.path_join("palette143_states.json"),FileAccess.WRITE)
    if tf==null or sf==null:
        return false
    tf.store_string("\n".join(rows)+"\n")
    sf.store_string(JSON.stringify({"schema":1,"scope":"QA-only synchronous duplicate palette candidate; timed whole visual comfort call; not GPU or FPS","calls_per_batch":8,"samples_per_window":8,"windows_per_fixture":4,"fixtures":fixtures,"scenarios":states,"restored_counter":int(shop.get("qa_palette_call_count"))},"  "))
    tf.close()
    sf.close()
    ok=ok and rows.size()==257 and states.size()==32
    print("DEV 143 PALETTE DEDUP PROFILE: screenshots=",states.size()," batches=",rows.size()-1," calls=",(rows.size()-1)*8," pass=",ok)
    return ok

# DEV 144: measure real settings handlers, not an isolated empty function.
# Candidate is QA-only, and all other accessibility controls must retain
# their original complete visual-comfort path.
func _event144_toggle(shop: Node3D, event: String, candidate: bool) -> void:
    # DEV 144: mixed production repeat timings did not satisfy the gate.
    # Mode 0 is the restored actual player default; mode 1 is QA only.
    if event=="font":
        if candidate:
            shop.call("_toggle_ui_font",true)
        else:
            shop.call("_toggle_ui_font")
    else:
        var which: int={"large_text":0,"contrast":1,"motion":2,"pictures":3,"compact_hud":4,"camera":5,"soft":6}[event]
        if candidate:
            shop.call("_toggle_accessibility",which,true)
        else:
            shop.call("_toggle_accessibility",which)

func _event144_prefs(shop: Node3D) -> Array:
    var prefs: Array=[]
    for key in ["font_mode","large_text","high_contrast","reduced_motion","picture_guides","compact_hud","gentle_camera","soft_lighting"]:
        prefs.append(shop.get(key))
    return prefs

func _event144_ui_readback(shop: Node3D) -> Array:
    var state: Array=[]
    var hud: Control=shop.get("hud_help_panel")
    var text_label: Label=shop.get("hud_status")
    var font_button: Button=shop.get("font_style_button")
    var font: Font=text_label.get_theme_font("font")
    state.append([hud.visible,text_label.text,text_label.get_theme_font_size("font_size"),font.get_instance_id(),font_button.text])
    for button in shop.get("accessibility_buttons"):
        state.append([button.text,button.disabled,button.get_theme_font_size("font_size")])
    return state

func _capture_accessibility_event_profile(shop: Node3D) -> bool:
    if not bool(shop.get("qa_mode")):
        return false
    var rows: Array[String]=["fixture,mode,window,sample,calls,elapsed_us"]
    var states: Dictionary={}
    var controls: Dictionary={}
    var fixtures: Array[String]=["font_normal","font_comfort","large_text_normal","large_text_comfort","compact_hud_normal","compact_hud_comfort"]
    var ok: bool=true
    for fixture in fixtures:
        var comfort: bool=fixture.ends_with("_comfort")
        var event: String=fixture.trim_suffix("_comfort") if comfort else fixture.trim_suffix("_normal")
        _cpu143_prepare(shop,"contrast" if comfort else "normal")
        shop.set("font_mode",1)
        shop.set("large_text",false)
        shop.set("compact_hud",false)
        shop.set("picture_guides",true)
        shop.set("gentle_camera",true)
        # Use a real procurement action for the carried-item HUD fixture.
        # No player save or preference file is written in QA mode.
        if event=="compact_hud":
            shop.call("_buy_product",0)
            ok=ok and int(shop.get("carrying"))==0
        else:
            shop.call("_open_settings_menu")
        shop.call("_apply_accessibility")
        shop.call("_refresh_font_button")
        shop.call("_refresh_accessibility_buttons")
        shop.call("_refresh_ui")
        var manager: Node=shop.get("ui_vfx")
        manager.call("reset_session_feedback")
        var initial: Array=_event144_prefs(shop)
        var saved: Dictionary=shop.call("_build_save_payload")
        var expected: Array=_cpu143_snapshot(shop)
        var camera: Camera3D=shop.get("camera")
        var pose: Transform3D=camera.global_transform
        var fov: float=camera.fov
        ok=ok and not expected.is_empty()
        for dims in [Vector2i(1280,720),Vector2i(1920,1080)]:
            root.size=dims
            # A resized settings window may put the OS cursor over a button.
            # Park it away from controls in the static settings fixture only.
            # Do not warp the captured first-person cursor in the HUD fixture.
            await process_frame
            if event!="compact_hud":
                root.warp_mouse(Vector2(4,4))
                await process_frame
                await create_timer(0.40).timeout
            var reference: Image
            var reference_ui: Array=[]
            var reference_prefs: Array=[]
            for mode in [0,1]:
                shop.set("qa_accessibility_world_calls",0)
                _event144_toggle(shop,event,mode==1)
                var count: int=int(shop.get("qa_accessibility_world_calls"))
                shop.set("qa_accessibility_world_calls",-1)
                if event!="compact_hud":
                    root.warp_mouse(Vector2(4,4))
                    await process_frame
                await create_timer(0.40).timeout
                if event!="compact_hud":
                    var hovered: Control=root.gui_get_hovered_control()
                    if is_instance_valid(hovered) and not hovered.tooltip_text.is_empty():
                        push_error("VISUAL QA FAILED: accessibility fixture has a hovered tooltip control")
                        ok=false
                var label: String="event144_%s_m%d_%dx%d" % [fixture,mode,dims.x,dims.y]
                ok=(await _capture(label,dims)) and ok
                var frame: Image=Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join(label+".png")))
                var ui: Array=_event144_ui_readback(shop)
                var prefs: Array=_event144_prefs(shop)
                var exact: bool=false
                var ui_match: bool=false
                if frame!=null and not frame.is_empty():
                    if mode==0:
                        reference=frame
                        reference_ui=ui
                        reference_prefs=prefs
                        exact=true
                        ui_match=true
                    else:
                        exact=reference!=null and reference.get_size()==frame.get_size() and reference.get_data()==frame.get_data()
                        ui_match=reference_ui==ui and reference_prefs==prefs
                var world_match: bool=expected==_cpu143_snapshot(shop) and camera.global_transform.is_equal_approx(pose) and is_equal_approx(camera.fov,fov)
                var save_match: bool=saved==shop.call("_build_save_payload")
                var changed: bool=prefs!=initial
                var target_ok: bool=(int(shop.get("font_mode"))==0 if event=="font" else (bool(shop.get("large_text")) if event=="large_text" else bool(shop.get("compact_hud")) and not (shop.get("hud_help_panel") as Control).visible))
                ok=ok and exact and ui_match and world_match and save_match and changed and target_ok and count==1-mode
                states[label]={"fixture":fixture,"event":event,"mode":mode,"width":dims.x,"height":dims.y,"world_refresh_calls":count,"rgba_exact":exact,"ui_match":ui_match,"world_match":world_match,"save_match":save_match,"target_ok":target_ok,"snapshot_entries":expected.size()}
                # Restore via the same path, including the production default.
                shop.set("qa_accessibility_world_calls",0)
                _event144_toggle(shop,event,mode==1)
                var restore_calls: int=int(shop.get("qa_accessibility_world_calls"))
                shop.set("qa_accessibility_world_calls",-1)
                ok=ok and restore_calls==1-mode and initial==_event144_prefs(shop) and expected==_cpu143_snapshot(shop) and saved==shop.call("_build_save_payload")
        root.size=Vector2i(1280,720)
        await process_frame
        if event!="compact_hud":
            root.warp_mouse(Vector2(4,4))
            await process_frame
        var order: Array[int]=[0,1,1,0]
        if fixtures.find(fixture)%2!=0:
            order.assign([1,0,0,1])
        for window in range(order.size()):
            var mode: int=order[window]
            for warmup in range(2):
                _event144_toggle(shop,event,mode==1)
            for sample in range(8):
                await RenderingServer.frame_post_draw
                var started: int=Time.get_ticks_usec()
                _event144_toggle(shop,event,mode==1)
                var elapsed: int=Time.get_ticks_usec()-started
                rows.append("%s,%d,%d,%d,1,%d" % [fixture,mode,window+1,sample+1,elapsed])
                ok=ok and elapsed>0
            ok=ok and initial==_event144_prefs(shop) and expected==_cpu143_snapshot(shop) and saved==shop.call("_build_save_payload")
    # Exercise noncandidate switches through the actual production default
    # and the QA request. Both directions must still refresh the world.
    _cpu143_prepare(shop,"normal")
    shop.call("_open_settings_menu")
    for event in ["contrast","motion","pictures","camera","soft"]:
        var initial: Array=_event144_prefs(shop)
        var counts: Array[int]=[]
        for direction in range(2):
            shop.set("qa_accessibility_world_calls",0)
            _event144_toggle(shop,event,true)
            counts.append(int(shop.get("qa_accessibility_world_calls")))
            shop.set("qa_accessibility_world_calls",-1)
        var restored: bool=initial==_event144_prefs(shop)
        ok=ok and counts==[1,1] and restored
        var default_counts: Array[int]=[]
        for direction in range(2):
            shop.set("qa_accessibility_world_calls",0)
            _event144_toggle(shop,event,false)
            default_counts.append(int(shop.get("qa_accessibility_world_calls")))
            shop.set("qa_accessibility_world_calls",-1)
        var default_restored: bool=initial==_event144_prefs(shop)
        ok=ok and default_counts==[1,1] and default_restored
        controls[event]={"world_refresh_calls":counts,"restored":restored,"default_world_refresh_calls":default_counts,"default_restored":default_restored}
    shop.set("qa_accessibility_world_calls",-1)
    shop.call("_new_game")
    root.size=Vector2i(1280,720)
    var tf: FileAccess=FileAccess.open(OUT_DIR.path_join("event144_batches.csv"),FileAccess.WRITE)
    var sf: FileAccess=FileAccess.open(OUT_DIR.path_join("event144_states.json"),FileAccess.WRITE)
    if tf==null or sf==null:
        return false
    tf.store_string("\n".join(rows)+"\n")
    sf.store_string(JSON.stringify({"schema":1,"scope":"Restored production-default vs QA-only candidate setting event timing; excludes real preference disk write; not GPU or FPS","calls_per_batch":1,"samples_per_window":8,"windows_per_fixture":4,"fixtures":fixtures,"scenarios":states,"noncandidate_controls":controls,"restored_counter":int(shop.get("qa_accessibility_world_calls"))},"  "))
    tf.close()
    sf.close()
    ok=ok and rows.size()==193 and states.size()==24 and controls.size()==5
    print("DEV 144 ACCESSIBILITY EVENT PROFILE: screenshots=",states.size()," events=",rows.size()-1," pass=",ok)
    return ok

# DEV 145: bounded integrated business lifecycle profile. No player save
# or production runtime changes. Customer demand is controlled, not a claim
# of natural AI navigation or real-time long-duration gameplay.
func _runtime145_settle() -> void:
    for frame in range(3):
        await process_frame
        await RenderingServer.frame_post_draw

func _runtime145_sample(shop: Node3D, stage: String, completed_days: int, elapsed_us: int) -> Dictionary:
    var intervals: Array[int]=[]
    var previous: int=Time.get_ticks_usec()
    for i in range(5):
        await RenderingServer.frame_post_draw
        var now: int=Time.get_ticks_usec()
        intervals.append(now-previous)
        previous=now
    var payload: Dictionary=shop.call("_build_save_payload")
    var stock_total: int=0
    var reserve_total: int=0
    for count in payload["stock"]:
        stock_total+=int(count)
    for count in payload["backroom_stock"]:
        reserve_total+=int(count)
    return {"stage":stage,"completed_days":completed_days,"elapsed_us":elapsed_us,"day":int(payload["day"]),"cash":int(payload["cash"]),"sales":int(payload["total_sales"]),"revenue":int(payload["total_revenue"]),"wholesale":int(payload["total_wholesale"]),"bonuses":int(payload["total_goal_rewards"]),"visitors":int(payload["total_visitors"]),"ledger_days":(payload["daily_history"] as Array).size(),"stock":stock_total,"reserve":reserve_total,"carrying":int(payload["carrying"]),"memory_static_bytes":int(Performance.get_monitor(Performance.MEMORY_STATIC)),"objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"frame_intervals_us":intervals}

func _capture_runtime_lifecycle_profile(shop: Node3D) -> bool:
    if not bool(shop.get("qa_mode")) or not str(shop.get("qa_isolated_save_path")).is_empty():
        push_error("VISUAL QA FAILED: DEV 145 requires a nonpersistent QA fixture")
        return false
    root.size=Vector2i(1280,720)
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("high_contrast",false)
    shop.set("soft_lighting",false)
    shop.set("reduced_motion",true)
    shop.call("_dismiss_customer")
    shop.call("_apply_accessibility")
    var manager: Node=shop.get("ui_vfx")
    manager.call("reset_session_feedback")
    await _runtime145_settle()
    var start: int=Time.get_ticks_usec()
    var checkpoints: Array[Dictionary]=[]
    var trades: Array[Dictionary]=[]
    var baseline: Dictionary=await _runtime145_sample(shop,"baseline",0,0)
    checkpoints.append(baseline)
    var initial_cash: int=int(baseline["cash"])
    var ok: bool=int(baseline["stock"])==0 and int(baseline["reserve"])==0 and int(baseline["sales"])==0 and int(baseline["day"])==1 and int(baseline["carrying"])==-1
    var completed_days: int=0
    for business_day in range(1,13):
        if not ok:
            break
        for route in range(2):
            var ids: Dictionary={}
            var cash_before: int=int(shop.get("cash"))
            var cost: int=int(shop.call("_supplier_cost",0))
            var sales_before: int=int(shop.get("total_sales"))
            var revenue_before: int=int(shop.get("total_revenue"))
            var wholesale_before: int=int(shop.get("total_wholesale"))
            var visitors_before: int=int(shop.get("total_visitors"))
            var stock: Array=shop.get("stock")
            var reserve: Array=shop.get("backroom_stock")
            if int(stock[0])!=0 or int(reserve[0])!=0 or int(shop.get("carrying"))!=-1:
                ok=false
                break
            var started: int=Time.get_ticks_usec()
            var supply_ok: bool=true
            if route==0:
                shop.call("_buy_product",0)
                var held: Node3D=shop.get("held_item")
                supply_ok=int(shop.get("carrying"))==0 and held.get_child_count()>0
                if supply_ok:
                    ids["held"]=held.get_child(0).get_instance_id()
                    shop.call("_stock_from_desk",0)
            else:
                supply_ok=bool(shop.call("_buy_to_backroom",0))
                supply_ok=supply_ok and int(reserve[0])==1 and int(stock[0])==0
                if supply_ok:
                    supply_ok=bool(shop.call("_refill_from_backroom",0))
            supply_ok=supply_ok and int(stock[0])==1 and int(reserve[0])==0 and int(shop.get("carrying"))==-1 and int(shop.get("cash"))==cash_before-cost and int(shop.get("total_wholesale"))==wholesale_before+cost
            var holder: Node3D=(shop.get("product_visuals") as Array)[int(shop.call("_product_shelf",0))]
            for child in holder.get_children():
                if int(child.get_meta("stock_sku",-1))==0:
                    ids["shelf"]=child.get_instance_id()
            if not supply_ok or not ids.has("shelf"):
                ok=false
                break
            # Real spawned visitor and real checkout selection; control only
            # SKU and budget so every iteration exercises the same sale path.
            shop.call("_spawn_customer")
            var visitor: Node3D=shop.get("customer")
            if not is_instance_valid(visitor):
                ok=false
                break
            ids["customer"]=visitor.get_instance_id()
            shop.set("customer_target",0)
            shop.set("customer_budget",999)
            shop.set("customer_agreed_price",-1)
            shop.call("_route_customer_to_checkout")
            var basket: Node3D=visitor.get_node_or_null("CheckoutBasket") as Node3D
            if not is_instance_valid(basket):
                ok=false
                break
            ids["basket"]=basket.get_instance_id()
            shop.call("_begin_checkout_payment")
            var assessment: Dictionary=shop.call("_checkout_assessment")
            var price: int=int(assessment["price"])
            if str(assessment["status"])!="ready" or price<=0:
                ok=false
                break
            await _runtime145_settle()
            var sold: bool=bool(shop.call("_complete_sale"))
            var parcel: Node3D=visitor.get_node_or_null("PurchasedParcel") as Node3D
            if is_instance_valid(parcel):
                ids["parcel"]=parcel.get_instance_id()
            var sale_ok: bool=sold and int(stock[0])==0 and int(reserve[0])==0 and int(shop.get("total_sales"))==sales_before+1 and int(shop.get("total_revenue"))==revenue_before+price and int(shop.get("cash"))==cash_before-cost+price and int(shop.get("total_visitors"))==visitors_before+1 and ids.has("parcel")
            # Locked checkout is idempotent: a duplicate settlement must not
            # change the save payload, inventory, or cash a second time.
            var sold_payload: Dictionary=shop.call("_build_save_payload")
            var duplicate_ok: bool=bool(shop.call("_complete_sale")) and sold_payload==shop.call("_build_save_payload")
            shop.call("_dismiss_customer")
            manager.call("reset_session_feedback")
            await _runtime145_settle()
            var released: Dictionary={}
            for label in ids:
                released[label]=not is_instance_id_valid(int(ids[label]))
                ok=ok and bool(released[label])
            var cash_after: int=int(shop.get("cash"))
            var record: Dictionary={"day":business_day,"route":"held" if route==0 else "reserve","sku":0,"cost":cost,"price":price,"cash_before":cash_before,"cash_after":cash_after,"sales_before":sales_before,"sales_after":int(shop.get("total_sales")),"revenue_before":revenue_before,"revenue_after":int(shop.get("total_revenue")),"wholesale_before":wholesale_before,"wholesale_after":int(shop.get("total_wholesale")),"visitors_before":visitors_before,"visitors_after":int(shop.get("total_visitors")),"supply_ok":supply_ok,"sale_ok":sale_ok,"duplicate_ok":duplicate_ok,"released":released,"elapsed_us":Time.get_ticks_usec()-started}
            trades.append(record)
            ok=ok and sale_ok and duplicate_ok and released.size()==(5 if route==0 else 4) and shop.get("customer")==null
            if not ok:
                break
        if not ok:
            break
        shop.call("_finish_day")
        var report: Control=shop.get("report_ui")
        var closed: Dictionary=shop.call("_build_save_payload")
        var history: Array=closed["daily_history"]
        var ledger_ok: bool=report.visible and history.size()==business_day
        if ledger_ok:
            var last: Dictionary=history.back()
            ledger_ok=int(last["day"])==business_day and int(last["sales"])==2 and int(last["visitors"])==2 and int(last["cash_change"])==int(last["revenue"])-int(last["outlays"])+int(last["bonus"])
        shop.call("_close_report")
        manager.call("reset_session_feedback")
        await _runtime145_settle()
        var sample: Dictionary=await _runtime145_sample(shop,"day_closed",business_day,Time.get_ticks_usec()-start)
        sample["ledger_ok"]=ledger_ok
        checkpoints.append(sample)
        ok=ok and ledger_ok and not report.visible and int(sample["day"])==business_day+1 and int(sample["sales"])==business_day*2 and int(sample["visitors"])==business_day*2 and int(sample["ledger_days"])==business_day and int(sample["stock"])==0 and int(sample["reserve"])==0 and int(sample["carrying"])==-1 and int(sample["cash"])==initial_cash+int(sample["revenue"])-int(sample["wholesale"])+int(sample["bonuses"]) and int(sample["orphans"])<=int(baseline["orphans"])
        completed_days=business_day
        print("DEV 145 DAY CHECKPOINT: day=",business_day," sales=",sample["sales"]," nodes=",sample["nodes"]," resources=",sample["resources"]," orphans=",sample["orphans"]," static_bytes=",sample["memory_static_bytes"]," pass=",ok)
    # Matched empty inventory after a new session. Resource cache growth
    # is recorded, not automatically equated with a leak.
    shop.call("_dismiss_customer")
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.call("_apply_accessibility")
    manager.call("reset_session_feedback")
    await _runtime145_settle()
    var reset: Dictionary=await _runtime145_sample(shop,"reset",completed_days,Time.get_ticks_usec()-start)
    checkpoints.append(reset)
    ok=ok and completed_days==12 and trades.size()==24 and checkpoints.size()==14 and int(reset["day"])==1 and int(reset["sales"])==0 and int(reset["stock"])==0 and int(reset["reserve"])==0 and int(reset["carrying"])==-1 and int(reset["orphans"])<=int(baseline["orphans"])
    var output: FileAccess=FileAccess.open(OUT_DIR.path_join("runtime145_lifecycle.json"),FileAccess.WRITE)
    if output==null:
        return false
    output.store_string(JSON.stringify({"schema":1,"scope":"bounded accelerated real business handlers; seeded demand; no natural navigation, persistence or long real-time soak certification","days":completed_days,"trades":trades,"checkpoints":checkpoints,"elapsed_us":Time.get_ticks_usec()-start,"pass":ok},"  "))
    output.close()
    print("DEV 145 RUNTIME LIFECYCLE: days=",completed_days," trades=",trades.size()," checkpoints=",checkpoints.size()," pass=",ok)
    return ok

# DEV 145: exercise the real visitor state machine without assigning a
# customer SKU, budget, phase, position, sale or outcome. Fixed simulation
# ticks are accelerated, not an elapsed real-time soak or input test.
func _natural145_stock(shop: Node3D) -> int:
    var total: int=0
    for count in shop.get("stock"):
        total+=int(count)
    return total

func _natural145_track(visitor: Node3D, ids: Dictionary) -> void:
    if not is_instance_valid(visitor):
        return
    ids[str(visitor.get_instance_id())]="customer"
    for path in ["CheckoutBasket","CheckoutBasket/SelectedItemPreview","PurchasedParcel"]:
        var child: Node=visitor.get_node_or_null(path)
        if is_instance_valid(child):
            ids[str(child.get_instance_id())]=path

func _capture_natural_customer_profile(shop: Node3D) -> bool:
    if not bool(shop.get("qa_mode")) or not str(shop.get("qa_isolated_save_path")).is_empty() or shop.is_processing() or shop.is_physics_processing():
        push_error("VISUAL QA FAILED: natural customer profile requires isolated manually stepped QA")
        return false
    root.size=Vector2i(1280,720)
    var manager: Node=shop.get("ui_vfx")
    var scenarios: Array[String]=["empty","affordable","ordinary"]
    var records: Array[Dictionary]=[]
    var checkpoints: Array[Dictionary]=[]
    var summaries: Dictionary={}
    var coverage: Dictionary={}
    var started: int=Time.get_ticks_usec()
    var ok: bool=true
    for scenario in scenarios:
        shop.call("_new_game")
        shop.set("tutorial_active",false)
        shop.set("relaxed_mode",false)
        shop.set("spoken_ui",false)
        shop.set("reduced_motion",false)
        shop.set("high_contrast",false)
        shop.set("soft_lighting",false)
        shop.call("_apply_accessibility")
        var generator: RandomNumberGenerator=shop.get("rng")
        generator.seed=1452026+scenarios.find(scenario)
        # Real closing/reopening establishes day two, when optional help
        # and bargaining can occur. No manual change of the day counter.
        shop.call("_finish_day")
        shop.call("_close_report")
        manager.call("reset_session_feedback")
        await _runtime145_settle()
        var baseline: Dictionary=await _runtime145_sample(shop,"natural_start",0,Time.get_ticks_usec()-started)
        baseline["scenario"]=scenario
        checkpoints.append(baseline)
        ok=ok and int(baseline["day"])==2 and int(baseline["sales"])==0 and int(baseline["stock"])==0 and int(baseline["visitors"])==0
        if scenario=="affordable":
            # Price policy is a player action, not a change to visitor demand.
            for sku in range(3):
                var price: int=int((shop.get("prices") as Array)[sku])
                var target_price: int=int(shop.call("_supplier_cost",sku))+1
                shop.call("_change_price",sku,target_price-price)
        var completed: int=0
        var sold_count: int=0
        var restocks: int=0
        for visit in range(1,7):
            if not ok:
                break
            if scenario!="empty":
                # Only legal ordinary procurement and shelf placement.
                # Unlocked new products are not forcibly seeded or selected.
                for sku in range(3):
                    if int((shop.get("stock") as Array)[sku])==0 and str(shop.call("_catalogue_buy_block",sku)).is_empty():
                        shop.call("_buy_product",sku)
                        if int(shop.get("carrying"))!=sku:
                            ok=false
                            break
                        shop.call("_stock_from_desk",sku)
                        ok=ok and int((shop.get("stock") as Array)[sku])==1 and int(shop.get("carrying"))==-1
                        restocks+=1
            if not ok:
                break
            var before: Dictionary=shop.call("_build_save_payload")
            var stock_before: int=_natural145_stock(shop)
            var phases: Array[String]=[]
            var ids: Dictionary={}
            var outcome: String=""
            var target: int=-1
            var budget: int=-1
            var ticks: int=0
            var departed: bool=false
            var visitor_seen: bool=false
            for tick in range(1200):
                ticks=tick+1
                var visitor: Node3D=shop.get("customer")
                if is_instance_valid(visitor):
                    visitor_seen=true
                    _natural145_track(visitor,ids)
                    target=int(shop.get("customer_target"))
                    budget=int(shop.get("customer_budget"))
                    var phase: String=str(shop.get("customer_phase"))
                    if phases.is_empty() or phases.back()!=phase:
                        phases.append(phase)
                    coverage[phase]=int(coverage.get(phase,0))+1
                    if visitor.has_meta("visit_outcome"):
                        outcome=str(visitor.get_meta("visit_outcome"))
                    # Deterministic player policy: keep original price. Only
                    # answer real modal offers; never set an AI phase directly.
                    if phase=="negotiating":
                        shop.call("_decline_customer_bargain")
                shop.call("_advance_customer_flow",0.1)
                if visitor_seen and not is_instance_valid(shop.get("customer")):
                    departed=true
                    break
                if ticks%40==0:
                    await process_frame
                    await RenderingServer.frame_post_draw
            await _runtime145_settle()
            var after: Dictionary=shop.call("_build_save_payload")
            var stock_after: int=_natural145_stock(shop)
            var delta_sales: int=int(after["total_sales"])-int(before["total_sales"])
            var delta_revenue: int=int(after["total_revenue"])-int(before["total_revenue"])
            var released: Dictionary={}
            var customer_roots: int=0
            for id in ids:
                released[id]=not is_instance_id_valid(int(id))
                if ids[id]=="customer":
                    customer_roots+=1
                ok=ok and bool(released[id])
            var account_ok: bool=delta_sales in [0,1] and int(after["total_visitors"])==int(before["total_visitors"])+1 and int(after["total_wholesale"])==int(before["total_wholesale"]) and int(after["cash"])==int(before["cash"])+delta_revenue and stock_before-stock_after==delta_sales and ((delta_sales==1 and delta_revenue>0 and outcome=="sold") or (delta_sales==0 and delta_revenue==0 and outcome!="sold" and not outcome.is_empty()))
            var journey_ok: bool=departed and customer_roots==1 and "enter" in phases and "exit" in phases and target>=0 and budget>0 and not ids.is_empty() and str(shop.get("customer_phase"))=="idle"
            var orphan_count: int=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
            ok=ok and account_ok and journey_ok and orphan_count<=int(baseline["orphans"])
            records.append({"scenario":scenario,"visit":visit,"ticks":ticks,"target":target,"budget":budget,"phases":phases,"outcome":outcome,"sales_delta":delta_sales,"revenue_delta":delta_revenue,"cash_before":int(before["cash"]),"cash_after":int(after["cash"]),"wholesale_before":int(before["total_wholesale"]),"wholesale_after":int(after["total_wholesale"]),"visitors_before":int(before["total_visitors"]),"visitors_after":int(after["total_visitors"]),"stock_before":stock_before,"stock_after":stock_after,"tracked_instances":ids,"released":released,"orphans":orphan_count,"account_ok":account_ok,"journey_ok":journey_ok})
            completed+=1
            sold_count+=delta_sales
            print("DEV 145 NATURAL VISIT: scenario=",scenario," visit=",visit," target=",target," outcome=",outcome," ticks=",ticks," pass=",ok)
        var end: Dictionary=await _runtime145_sample(shop,"natural_end",completed,Time.get_ticks_usec()-started)
        end["scenario"]=scenario
        checkpoints.append(end)
        summaries[scenario]={"visits":completed,"sales":sold_count,"restocks":restocks,"bargains":int(shop.get("day_bargain_offers")),"helped_sales":int(shop.get("day_helped_sales"))}
        ok=ok and completed==6 and int(end["visitors"])==6 and int(end["sales"])==sold_count and int(end["cash"])==80+int(end["revenue"])-int(end["wholesale"])+int(end["bonuses"])
        if scenario=="empty":
            ok=ok and sold_count==0 and restocks==0
        elif scenario=="affordable":
            ok=ok and sold_count>0
        shop.call("_dismiss_customer")
        shop.call("_new_game")
        shop.set("tutorial_active",false)
        shop.call("_apply_accessibility")
        manager.call("reset_session_feedback")
        await _runtime145_settle()
        var reset: Dictionary=await _runtime145_sample(shop,"natural_reset",completed,Time.get_ticks_usec()-started)
        reset["scenario"]=scenario
        checkpoints.append(reset)
        ok=ok and int(reset["day"])==1 and int(reset["cash"])==80 and int(reset["stock"])==0 and int(reset["reserve"])==0 and int(reset["sales"])==0 and int(reset["visitors"])==0 and int(reset["orphans"])<=int(baseline["orphans"])
        if not ok:
            break
    ok=ok and records.size()==18 and checkpoints.size()==9 and summaries.size()==3 and coverage.has("browse") and coverage.has("pickup") and coverage.has("checkout") and coverage.has("pay") and coverage.has("exit") and coverage.has("decline")
    var output: FileAccess=FileAccess.open(OUT_DIR.path_join("runtime145_natural_customers.json"),FileAccess.WRITE)
    if output==null:
        return false
    output.store_string(JSON.stringify({"schema":1,"scope":"actual visitor state machine; fixed 0.1 simulated second ticks; no forced target, budget, route, phase or sale; controlled legal stock/price and decline policy; not wall-clock soak","records":records,"checkpoints":checkpoints,"summaries":summaries,"phase_ticks":coverage,"elapsed_us":Time.get_ticks_usec()-started,"pass":ok},"  "))
    output.close()
    print("DEV 145 NATURAL CUSTOMER PROFILE: visits=",records.size()," checkpoints=",checkpoints.size()," pass=",ok)
    return ok

func _capture_inventory_integration_regression(shop: Node3D) -> bool:
    var original_enabled: bool=bool(shop.get("reserve_inventory_batching"))
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    shop.set("reduced_motion",true)
    shop.set("soft_lighting",false)
    shop.set("high_contrast",false)
    shop.call("_apply_accessibility")
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    var reserve: Array=shop.get("backroom_stock")
    reserve.fill(0)
    player.position=Vector3(2.25,0.12,-9.05)
    if not bool(shop.call("_qa_set_backroom_layout_level",2)):
        return false
    reserve[3]=24
    reserve[4]=8
    reserve[0]=16
    shop.call("_refresh_backroom_room")
    shop.call("_refresh_ui")
    shop.call("_hide_world_guides")
    player.position=Vector3(8.25,0.12,-9.6)
    player.rotation=Vector3.ZERO
    head.rotation=Vector3.ZERO
    camera.rotation=Vector3.ZERO
    camera.look_at(Vector3(8.25,1.35,-13.85),Vector3.UP)
    var pose: Transform3D=camera.global_transform
    var saved: Dictionary=shop.call("_build_save_payload")
    var ok: bool=true
    var initial_groups: int=0
    for node in shop.call("_reserve_inventory_batches"):
        if (node as MultiMeshInstance3D).visible:
            initial_groups+=1
    print("DEV 140 INTEGRATION DEFAULT: enabled=",original_enabled," active_groups=",initial_groups)
    if original_enabled:
        ok=ok and initial_groups>0
    for resolution in [Vector2i(1280,720),Vector2i(1920,1080)]:
        root.size=resolution
        await create_timer(0.75).timeout
        var images: Array[Image]=[]
        var medians: Array[float]=[]
        for enabled in [true,false]:
            shop.call("_set_reserve_inventory_batching",enabled)
            await create_timer(0.5).timeout
            var draws: Array[int]=[]
            var intervals: Array[int]=[]
            var previous: int=Time.get_ticks_usec()
            for i in range(18):
                await RenderingServer.frame_post_draw
                var now: int=Time.get_ticks_usec()
                intervals.append(now-previous)
                previous=now
                draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
            var sorted_draws: Array[int]=draws.duplicate()
            var sorted_intervals: Array[int]=intervals.duplicate()
            sorted_draws.sort()
            sorted_intervals.sort()
            var median_draw: float=float(sorted_draws[8]+sorted_draws[9])/2.0
            var median_interval: float=float(sorted_intervals[8]+sorted_intervals[9])/2.0
            medians.append(median_draw)
            var occupied: int=0
            for cell in shop.get("backroom_slots"):
                occupied+=int(cell.visible)
            var label: String="integration140_%dx%d_%s" % [resolution.x,resolution.y,"batched" if enabled else "reference"]
            ok=(await _capture(label,resolution)) and ok
            var frame: Image=Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join(label+".png")))
            if frame==null or frame.is_empty():
                ok=false
            else:
                images.append(frame)
            ok=ok and occupied==48 and median_draw>0 and median_interval>0 and saved==shop.call("_build_save_payload") and camera.global_transform.is_equal_approx(pose)
            print("DEV 140 INTEGRATION PERF: ",label," occupied=",occupied," median_draw_calls=",median_draw," median_interval_us=",median_interval," max_interval_us=",sorted_intervals[17]," nodes=",int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))," resources=",int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))," orphans=",int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))," draws=",draws," intervals_us=",intervals)
        var identical: bool=images.size()==2 and images[0].get_size()==images[1].get_size() and images[0].get_data()==images[1].get_data()
        var draw_pass: bool=medians.size()==2 and medians[0]<medians[1]
        print("DEV 140 INTEGRATION PARITY: resolution=",resolution," identical=",identical," draw_reduction=",draw_pass)
        ok=ok and identical and draw_pass
    reserve.fill(0)
    shop.call("_refresh_backroom_room")
    player.position=Vector3(0,0.12,5.2)
    ok=bool(shop.call("_qa_set_backroom_layout_level",0)) and ok
    shop.call("_set_reserve_inventory_batching",original_enabled)
    shop.call("_new_game")
    camera.rotation=Vector3.ZERO
    root.size=Vector2i(1280,720)
    return ok

func _capture_dynamic_inventory_audit(shop: Node3D) -> bool:
    var original_enabled: bool=bool(shop.get("reserve_inventory_batching"))
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    shop.set("reduced_motion",true)
    shop.set("soft_lighting",false)
    root.size=Vector2i(1280,720)
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    var reserve: Array=shop.get("backroom_stock")
    var paths: Array[String]=["ReservePackage","ReservePackage/Tape","ReservePackage/TapeTop","StockLabelBacking","StockLabelFoot"]
    var ok: bool=true
    for scenario in range(5):
        var capacity: int=[24,24,24,36,48][scenario]
        var amount: int=[0,1,12,18,48][scenario]
        var level: int=int((capacity-24)/12)
        reserve.fill(0)
        player.position=Vector3(2.25,0.12,-9.05)
        if not bool(shop.call("_qa_set_backroom_layout_level",level)):
            ok=false
            break
        if amount>0:
            reserve[3]=int(amount/2)
            reserve[4]=amount-int(amount/2)-int(amount/3)
            reserve[0]=int(amount/3)
        shop.set("high_contrast",scenario==3)
        shop.call("_apply_accessibility")
        shop.call("_refresh_backroom_room")
        shop.call("_refresh_ui")
        shop.call("_hide_world_guides")
        var slots: Array=shop.get("backroom_slots")
        player.position=Vector3(2.25,0.12,-9.05) if level==0 else Vector3(8.25,0.12,-9.6)
        player.rotation=Vector3.ZERO
        head.rotation=Vector3.ZERO
        camera.rotation=Vector3.ZERO
        camera.look_at(Vector3(2.25,1.35,-13.85) if level==0 else Vector3(8.25,1.35,-13.85),Vector3.UP)
        var pose: Transform3D=camera.global_transform
        var saved: Dictionary=shop.call("_build_save_payload")
        var images: Array[Image]=[]
        for enabled in [false,true]:
            shop.call("_set_reserve_inventory_batching",enabled)
            var eligible: Dictionary={}
            var seen: Dictionary={}
            var active: int=0
            var verified: int=0
            var occupied: int=0
            for cell in slots:
                occupied+=int(cell.visible)
                var parcel: Node3D=cell.get_node("ReservePackage")
                for i in range(paths.size()):
                    var source: MeshInstance3D=cell.get_node(paths[i]).get_child(0) as MeshInstance3D
                    if cell.visible and (i>=3 or parcel.visible):
                        eligible[source.get_instance_id()]=source
            for node in shop.call("_reserve_inventory_batches"):
                var batch: MultiMeshInstance3D=node
                var sources: Array=batch.get_meta("reserve_inventory_sources",[])
                var transforms: Array=batch.get_meta("reserve_inventory_transforms",[])
                if not batch.visible:
                    ok=ok and batch.multimesh.visible_instance_count==0 and sources.is_empty()
                    continue
                active+=1
                if sources.size()!=transforms.size() or sources.size()!=batch.multimesh.visible_instance_count or sources.size()<2:
                    ok=false
                    continue
                for i in range(sources.size()):
                    var source: MeshInstance3D=sources[i]
                    var expected: Transform3D=transforms[i]
                    var id: int=source.get_instance_id()
                    if eligible.has(id) and not seen.has(id) and not source.visible and source.mesh==batch.multimesh.mesh and source.material_override==batch.material_override and source.global_transform.is_equal_approx(batch.global_transform*expected) and expected.is_equal_approx(batch.multimesh.get_instance_transform(i)):
                        verified+=1
                    else:
                        ok=false
                    seen[id]=true
            for id in eligible:
                var source: MeshInstance3D=eligible[id]
                ok=ok and source.visible!=seen.has(id)
            ok=ok and verified==seen.size() and occupied==amount and saved==shop.call("_build_save_payload")
            if not enabled or amount<=1:
                ok=ok and active==0
            elif amount==capacity:
                ok=ok and verified>0
            await create_timer(0.5).timeout
            var counters: Array[int]=[]
            for i in range(9):
                await RenderingServer.frame_post_draw
                counters.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
            counters.sort()
            var label: String="inventory139_%d_%02d_%s" % [capacity,amount,"batched" if enabled else "reference"]
            ok=(await _capture(label+"_1280x720",Vector2i(1280,720))) and ok
            var frame: Image=Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join(label+"_1280x720.png")))
            if frame==null or frame.is_empty():
                ok=false
            else:
                images.append(frame)
            ok=ok and counters[4]>0 and saved==shop.call("_build_save_payload") and camera.global_transform.is_equal_approx(pose)
            print("INVENTORY INSTANCE AUDIT: ",label," eligible=",eligible.size()," verified=",verified," groups=",active," median_draw_calls=",counters[4]," samples=",counters.size()," sorted_draw_calls=",counters)
        if images.size()==2 and images[0].get_size()==images[1].get_size():
            var identical: bool=images[0].get_data()==images[1].get_data()
            print("INVENTORY INSTANCE PIXEL AUDIT: capacity=",capacity," occupied=",amount," identical=",identical)
            ok=ok and identical
        else:
            ok=false
    reserve.fill(0)
    shop.call("_refresh_backroom_room")
    shop.call("_set_reserve_inventory_batching",false)
    player.position=Vector3(0,0.12,5.2)
    ok=bool(shop.call("_qa_set_backroom_layout_level",0)) and ok
    shop.set("high_contrast",false)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    shop.call("_set_reserve_inventory_batching",original_enabled)
    camera.rotation=Vector3.ZERO
    return ok

func _capture_packaging_resource_audit(shop: Node3D) -> bool:
    var original_enabled: bool=bool(shop.get("reserve_inventory_batching"))
    shop.call("_set_reserve_inventory_batching",false)
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    shop.set("reduced_motion",true)
    shop.set("soft_lighting",false)
    root.size=Vector2i(1280,720)
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    var reserve: Array=shop.get("backroom_stock")
    var ok: bool=true
    reserve.fill(0)
    player.position=Vector3(2.25,0.12,-9.05)
    if not bool(shop.call("_qa_set_backroom_layout_level",2)):
        shop.call("_set_reserve_inventory_batching",original_enabled)
        return false
    reserve[0]=24
    reserve[4]=24
    shop.call("_refresh_backroom_room")
    shop.call("_refresh_ui")
    player.position=Vector3(8.25,0.12,-9.6)
    player.rotation=Vector3.ZERO
    head.rotation=Vector3.ZERO
    camera.rotation=Vector3.ZERO
    camera.look_at(Vector3(8.25,1.35,-13.85),Vector3.UP)
    var pose: Transform3D=camera.global_transform
    var paths: Array[String]=["ReservePackage","ReservePackage/Tape","ReservePackage/TapeTop","StockLabelBacking","StockLabelFoot"]
    var slots: Array=shop.get("backroom_slots")
    for scenario in range(2):
        shop.set("high_contrast",scenario==1)
        shop.call("_apply_accessibility")
        shop.call("_refresh_backroom_room")
        shop.call("_hide_world_guides")
        var records: Array=[]
        for cell in slots:
            for i in range(paths.size()):
                var visual: MeshInstance3D=cell.get_node(paths[i]).get_child(0) as MeshInstance3D
                records.append([visual,visual.mesh,visual.material_override,i>=3,visual.global_transform])
        ok=ok and records.size()==240
        var saved: Dictionary=shop.call("_build_save_payload")
        var images: Array[Image]=[]
        for shared in [false,true]:
            var meshes: Dictionary={}
            var materials: Dictionary={}
            for record in records:
                var visual: MeshInstance3D=record[0]
                var original: Mesh=record[1]
                var original_material: Material=record[2]
                visual.mesh=original if shared else original.duplicate() as Mesh
                if bool(record[3]):
                    visual.material_override=original_material if shared else original_material.duplicate() as Material
                    materials[visual.material_override.get_instance_id()]=true
                meshes[visual.mesh.get_instance_id()]=true
                ok=ok and visual.global_transform.is_equal_approx(record[4])
            ok=ok and meshes.size()==(5 if shared else 240) and materials.size()==(2 if shared else 96)
            await create_timer(0.5).timeout
            var counters: Array[int]=[]
            for i in range(9):
                await RenderingServer.frame_post_draw
                counters.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
            counters.sort()
            var label: String="packaging138_%s_%s" % ["comfort" if scenario==1 else "normal","shared" if shared else "independent"]
            ok=(await _capture(label+"_1280x720",Vector2i(1280,720))) and ok
            var frame: Image=Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join(label+"_1280x720.png")))
            if frame==null or frame.is_empty():
                ok=false
            else:
                images.append(frame)
            ok=ok and counters[4]>0 and saved==shop.call("_build_save_payload") and camera.global_transform.is_equal_approx(pose)
            print("PACKAGING RESOURCE AUDIT: ",label," meshes=",meshes.size()," label_materials=",materials.size()," median_draw_calls=",counters[4]," samples=",counters.size()," sorted_draw_calls=",counters)
        if images.size()==2 and images[0].get_size()==images[1].get_size():
            var identical: bool=images[0].get_data()==images[1].get_data()
            print("PACKAGING PIXEL AUDIT: scenario=",scenario," identical=",identical)
            ok=ok and identical
        else:
            ok=false
    reserve.fill(0)
    player.position=Vector3(0,0.12,5.2)
    ok=bool(shop.call("_qa_set_backroom_layout_level",0)) and ok
    shop.set("high_contrast",false)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    shop.call("_set_reserve_inventory_batching",original_enabled)
    camera.rotation=Vector3.ZERO
    return ok

func _capture_reserve_structure_audit(shop: Node3D) -> bool:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    shop.set("reduced_motion",true)
    shop.set("high_contrast",false)
    shop.set("soft_lighting",false)
    shop.call("_apply_accessibility")
    shop.call("_hide_world_guides")
    root.size=Vector2i(1280,720)
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    var reserve: Array=shop.get("backroom_stock")
    var ok: bool=true
    for scenario in range(4):
        var capacity: int=[24,24,36,48][scenario]
        var amount: int=[0,24,18,48][scenario]
        var level: int=int((capacity-24)/12)
        reserve.fill(0)
        player.position=Vector3(2.25,0.12,-9.05)
        if not bool(shop.call("_qa_set_backroom_layout_level",level)):
            ok=false
            break
        reserve[0]=amount
        shop.set("high_contrast",scenario==2)
        shop.call("_apply_accessibility")
        shop.call("_refresh_backroom_room")
        shop.call("_refresh_ui")
        shop.call("_hide_world_guides")
        var slots: Array=shop.get("backroom_slots")
        var batches: Array=shop.call("_reserve_structure_batches")
        var expected: int=int(capacity/12)*8
        var verified: int=0
        for node in batches:
            var batch: MultiMeshInstance3D=node
            var submitted: Array=batch.get_meta("reserve_structure_transforms",[])
            var sources: Array=batch.get_meta("reserve_structure_sources",[])
            if batch.multimesh==null or submitted.size()!=4 or sources.size()!=4 or batch.multimesh.instance_count!=4:
                ok=false
                continue
            for i in range(4):
                var expected_pose: Transform3D=submitted[i]
                var source: MeshInstance3D=sources[i]
                if expected_pose.is_equal_approx(batch.multimesh.get_instance_transform(i)) and source.global_transform.is_equal_approx(batch.global_transform*expected_pose) and source.material_override==batch.material_override:
                    verified+=1
                else:
                    ok=false
        ok=ok and verified==expected and slots.size()==capacity
        print("DEV 137 RESERVE RENDER READBACK: capacity=",capacity," occupied=",amount," verified=",verified,"/",expected," batches=",batches.size())
        player.position=Vector3(2.25,0.12,-9.05) if level==0 else Vector3(8.25,0.12,-9.6)
        player.rotation=Vector3.ZERO
        head.rotation=Vector3.ZERO
        camera.rotation=Vector3.ZERO
        camera.look_at(Vector3(2.25,1.35,-13.85) if level==0 else Vector3(8.25,1.35,-13.85),Vector3.UP)
        var pose: Transform3D=camera.global_transform
        var snapshot: Dictionary=shop.call("_build_save_payload")
        var images: Array[Image]=[]
        for enabled in [false,true]:
            shop.call("_set_reserve_structure_batching",enabled)
            var visible_count: int=0
            for cell in slots:
                visible_count+=int(cell.visible)
            ok=ok and visible_count==amount and snapshot==shop.call("_build_save_payload")
            await create_timer(0.5).timeout
            var counters: Array[int]=[]
            for i in range(9):
                await RenderingServer.frame_post_draw
                counters.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
            counters.sort()
            var label: String="reserve137_%d_%02d_%s" % [capacity,amount,"batched" if enabled else "reference"]
            ok=(await _capture(label+"_1280x720",Vector2i(1280,720))) and ok
            var frame: Image=Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join(label+"_1280x720.png")))
            if frame==null or frame.is_empty():
                ok=false
            else:
                images.append(frame)
            ok=ok and counters[4]>0 and camera.global_transform.is_equal_approx(pose) and snapshot==shop.call("_build_save_payload")
            print("RESERVE STRUCTURE RENDER AUDIT: ",label," median_draw_calls=",counters[4]," samples=",counters.size()," sorted_draw_calls=",counters)
        if images.size()==2 and images[0].get_size()==images[1].get_size():
            var identical: bool=images[0].get_data()==images[1].get_data()
            print("RESERVE STRUCTURE PIXEL AUDIT: capacity=",capacity," occupied=",amount," identical=",identical)
            ok=ok and identical
        else:
            ok=false
    reserve.fill(0)
    player.position=Vector3(0,0.12,5.2)
    ok=bool(shop.call("_qa_set_backroom_layout_level",0)) and ok
    shop.call("_set_reserve_structure_batching",true)
    shop.set("high_contrast",false)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    camera.rotation=Vector3.ZERO
    return ok

func _capture_environment_inset_audit(shop: Node3D) -> bool:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    shop.set("reduced_motion",true)
    shop.call("_hide_world_guides")
    root.size=Vector2i(1280,720)
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    var batches: Array=shop.get("retail_inset_batches")
    var verified: int=0
    var ok: bool=batches.size()==6
    for node in batches:
        var batch: MultiMeshInstance3D=node
        var sources: Array=batch.get_meta("inset_sources",[])
        var submitted: Array=batch.get_meta("inset_transforms",[])
        if batch.multimesh==null or submitted.size()!=2 or sources.size()!=2 or batch.multimesh.instance_count!=2:
            ok=false
            continue
        for i in range(2):
            var expected: Transform3D=submitted[i]
            var source: MeshInstance3D=sources[i]
            if expected.is_equal_approx(batch.multimesh.get_instance_transform(i)) and source.global_transform.is_equal_approx(batch.global_transform*expected):
                verified+=1
            else:
                ok=false
    ok=ok and verified==12
    print("DEV 136 INSET RENDER READBACK: verified=",verified,"/12 batches=",batches.size())
    var old_contrast: bool=bool(shop.get("high_contrast"))
    var old_soft: bool=bool(shop.get("soft_lighting"))
    for scenario in range(2):
        shop.set("high_contrast",scenario==1)
        shop.set("soft_lighting",scenario==1)
        shop.call("_apply_accessibility")
        shop.call("_hide_world_guides")
        player.position=Vector3(-3.8,0.12,1.0) if scenario==0 else Vector3(-2.0,0.12,-3.3)
        player.rotation=Vector3.ZERO
        head.rotation=Vector3.ZERO
        camera.rotation=Vector3.ZERO
        camera.look_at(Vector3(-7.54,2.65,-0.5) if scenario==0 else Vector3(-7.54,1.8,-5.8),Vector3.UP)
        var pose: Transform3D=camera.global_transform
        var saved: Dictionary=shop.call("_build_save_payload")
        var images: Array[Image]=[]
        for enabled in [false,true]:
            shop.call("_set_retail_inset_batching",enabled)
            await create_timer(0.5).timeout
            var counters: Array[int]=[]
            for i in range(9):
                await RenderingServer.frame_post_draw
                counters.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
            counters.sort()
            var label: String="inset136_%s_%s" % ["normal" if scenario==0 else "comfort","batched" if enabled else "reference"]
            ok=(await _capture(label+"_1280x720",Vector2i(1280,720))) and ok
            var frame: Image=Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join(label+"_1280x720.png")))
            if frame==null or frame.is_empty():
                ok=false
            else:
                images.append(frame)
            ok=ok and counters[4]>0 and camera.global_transform.is_equal_approx(pose) and saved==shop.call("_build_save_payload")
            print("INSET BATCH RENDER AUDIT: ",label," median_draw_calls=",counters[4]," samples=",counters.size()," sorted_draw_calls=",counters)
        if images.size()==2 and images[0].get_size()==images[1].get_size():
            var identical: bool=images[0].get_data()==images[1].get_data()
            print("INSET BATCH PIXEL AUDIT: scenario=",scenario," identical=",identical)
            ok=ok and identical
        else:
            ok=false
    shop.set("high_contrast",old_contrast)
    shop.set("soft_lighting",old_soft)
    shop.call("_apply_accessibility")
    shop.call("_set_retail_inset_batching",true)
    camera.rotation=Vector3.ZERO
    return ok

func _capture_retail_fixed_board_audit(shop: Node3D) -> bool:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.call("_dismiss_customer")
    shop.set("reduced_motion",true)
    shop.set("soft_lighting",false)
    shop.call("_hide_world_guides")
    root.size=Vector2i(1280,720)
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    var shelves: Array=shop.get("shelves")
    var batches: Array=shop.get("retail_fixed_board_batches")
    var ok: bool=batches.size()==5
    var verified: int=0
    for node in batches:
        var batch: MultiMeshInstance3D=node
        var sources: Array=batch.get_meta("retail_board_sources",[])
        var submitted: Array=batch.get_meta("retail_board_transforms",[])
        if batch.multimesh==null or submitted.size()!=batch.multimesh.instance_count or sources.size()!=submitted.size():
            ok=false
            continue
        for i in range(submitted.size()):
            var expected: Transform3D=submitted[i]
            var source: MeshInstance3D=sources[i]
            if expected.is_equal_approx(batch.multimesh.get_instance_transform(i)) and source.global_transform.is_equal_approx(batch.global_transform*expected):
                verified+=1
            else:
                ok=false
    ok=ok and verified==12
    print("DEV 135 RETAIL RENDER READBACK: verified=",verified,"/12 batches=",batches.size())
    var local_finishes: Array=shop.get("retail_local_finishes")
    var old_local: int=int(local_finishes[0])
    var old_contrast: bool=bool(shop.get("high_contrast"))
    for scenario in range(3):
        shop.set("high_contrast",scenario==1)
        local_finishes[0]=1 if scenario==2 else old_local
        shop.call("_apply_accessibility")
        shop.call("_sync_shelf_wood_material")
        shop.call("_hide_world_guides")
        var shelf: Node3D=shelves[0 if scenario!=1 else 1]
        var target: Vector3=shelf.to_global(Vector3(0,0,0.45))
        var eye: Vector3=shelf.to_global(Vector3(0.55,-0.8,3.2))
        player.global_position=eye
        player.rotation=Vector3.ZERO
        head.rotation=Vector3.ZERO
        camera.rotation=Vector3.ZERO
        camera.look_at(target,Vector3.UP)
        var pose: Transform3D=camera.global_transform
        var saved: Dictionary=shop.call("_build_save_payload")
        var images: Array[Image]=[]
        for enabled in [false,true]:
            shop.call("_set_retail_fixed_board_batching",enabled)
            await create_timer(0.5).timeout
            var counters: Array[int]=[]
            for i in range(9):
                await RenderingServer.frame_post_draw
                counters.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
            counters.sort()
            var label: String="retail135_%s_%s" % [["wood","contrast","local"][scenario],"batched" if enabled else "reference"]
            ok=(await _capture(label+"_1280x720",Vector2i(1280,720))) and ok
            var frame: Image=Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join(label+"_1280x720.png")))
            if frame==null or frame.is_empty():
                ok=false
            else:
                images.append(frame)
            ok=ok and counters[4]>0 and camera.global_transform.is_equal_approx(pose) and saved==shop.call("_build_save_payload")
            print("RETAIL BATCH RENDER AUDIT: ",label," median_draw_calls=",counters[4]," samples=",counters.size()," sorted_draw_calls=",counters)
        if images.size()==2 and images[0].get_size()==images[1].get_size():
            # Compare exact frame bytes; also report any differences for
            # review instead of assuming visual equivalence.
            var identical: bool=images[0].get_data()==images[1].get_data()
            print("RETAIL BATCH PIXEL AUDIT: scenario=",scenario," identical=",identical)
            if not identical:
                ok=false
        else:
            ok=false
    local_finishes[0]=old_local
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_sync_shelf_wood_material")
    shop.call("_set_retail_fixed_board_batching",true)
    camera.rotation=Vector3.ZERO
    return ok

# Bounded visual layout fixture using the real shop and raycast at a shelf.
# The long QA notice is injected solely for layout stress, not a gameplay claim.
func _capture_readable_world_hud(shop: Node3D) -> bool:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("picture_guides",true)
    shop.set("tutorial_uses_controller",false)
    var old_font: int = int(shop.get("font_mode"))
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_camera: bool = bool(shop.get("gentle_camera"))
    var old_lights: bool = bool(shop.get("soft_lighting"))
    var player: CharacterBody3D = shop.get("player") as CharacterBody3D
    var head: Node3D = shop.get("head") as Node3D
    player.position = Vector3(0,0.12,-3.5)
    player.rotation = Vector3.ZERO
    head.rotation = Vector3(-0.13,0,0)
    var fixture_notice: String = "QA: long notice layout sample. The complete message remains readable at the bottom of the shop.\nVerify this second line and the interactive action above it without relying on colour."
    var ok: bool = true
    for mode in [false,true]:
        shop.set("large_text",mode)
        shop.set("high_contrast",mode)
        shop.set("reduced_motion",mode)
        shop.set("gentle_camera",mode)
        shop.set("soft_lighting",mode)
        shop.call("_apply_accessibility")
        shop.call("_message",fixture_notice)
        shop.call("_refresh_ui")
        await create_timer(0.35).timeout
        shop.call("_refresh_ui")
        var hit: int = int(shop.call("_looked_shelf"))
        var card: Control = shop.get("context_action_panel") as Control
        var notice: Control = shop.get("hud_bottom_panel") as Control
        ok = (hit >= 0 and card.visible and notice.visible and not card.get_rect().intersects(notice.get_rect())) and ok
        if hit < 0 or not card.visible:
            push_error("VISUAL QA FAILED: actual focused shelf for HUD reflow")
        var suffix: String = "comfort" if mode else "normal"
        ok = (await _capture("hud_readable_"+suffix+"_1280x720",Vector2i(1280,720))) and ok
        if mode:
            root.size = Vector2i(1920,1080)
            await create_timer(0.55).timeout
            ok = (await _capture("hud_readable_comfort_1920x1080",Vector2i(1920,1080))) and ok
            root.size = Vector2i(1280,720)
            await create_timer(0.55).timeout
    shop.set("font_mode",old_font)
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.set("reduced_motion",old_motion)
    shop.set("gentle_camera",old_camera)
    shop.set("soft_lighting",old_lights)
    shop.call("_apply_accessibility")
    return ok

func _run_capture() -> void:
    var out_path: String = ProjectSettings.globalize_path(OUT_DIR)
    var created: Error = DirAccess.make_dir_recursive_absolute(out_path)
    if created != OK:
        push_error("VISUAL QA FAILED: cannot make output folder " + out_path)
        quit(1)
        return
    var scene: PackedScene = load("res://main.tscn") as PackedScene
    if scene == null:
        push_error("VISUAL QA FAILED: main scene cannot be loaded")
        quit(1)
        return

    # Fixed viewport sizes provide comparable 720p and 1080p evidence.
    root.size = Vector2i(1280, 720)
    var shop: Node3D = scene.instantiate() as Node3D
    shop.set("qa_mode", true)
    root.add_child(shop)

    # Let the quiet 1.8-second studio ident finish before taking the menu.
    await create_timer(3.0).timeout
    var menu_ok: bool = await _capture("menu_1280x720", Vector2i(1280, 720))

    # Capture accessibility options before playing, including font/contrast toggles.
    # qa_mode ensures this screenshot test never persists simulated settings.
    shop.call("_open_settings_menu")
    await create_timer(0.4).timeout
    var settings_ok: bool = await _capture("settings_default_1280x720", Vector2i(1280, 720))
    # Render the actual 23-action keyboard panel before and during editing.
    shop.call("_open_keyboard_ui")
    await create_timer(0.3).timeout
    settings_ok = (await _capture("keyboard_bindings_normal_1280x720", Vector2i(1280, 720))) and settings_ok
    shop.call("_close_keyboard_ui")
    shop.set("large_text", true)
    shop.set("high_contrast", true)
    shop.call("_apply_accessibility")
    shop.call("_refresh_accessibility_buttons")
    await create_timer(0.4).timeout
    var settings_large_ok: bool = await _capture("settings_large_contrast_1280x720", Vector2i(1280, 720))
    shop.call("_open_keyboard_ui")
    settings_large_ok = bool(shop.call("_assign_keyboard_key", "price_up", KEY_C)) and settings_large_ok
    shop.call("_refresh_keyboard_keys")
    shop.call("_choose_keyboard_key", "back")
    await create_timer(0.3).timeout
    settings_large_ok = (await _capture("keyboard_bindings_capture_comfort_1280x720", Vector2i(1280, 720))) and settings_large_ok
    settings_large_ok = (await _responsive_capture(shop, "keyboard_bindings_comfort_960x540", Vector2i(960, 540), shop.get("keyboard_ui") as Control)) and settings_large_ok
    root.size = Vector2i(1920, 1080)
    await create_timer(0.55).timeout
    settings_large_ok = (await _capture("keyboard_bindings_capture_comfort_1920x1080", Vector2i(1920, 1080))) and settings_large_ok
    root.size = Vector2i(1280, 720)
    # Capture actual replacement mode after leaving the active capture target.
    var cancel_capture := InputEventKey.new()
    cancel_capture.keycode = KEY_ESCAPE
    cancel_capture.pressed = true
    shop.call("_capture_keyboard_binding",cancel_capture)
    settings_large_ok = bool(shop.call("_toggle_keyboard_replacement")) and settings_large_ok
    var sample_mapping: Dictionary = {"desk":KEY_F8,"toggle_read":KEY_F10,"read_catalogue":KEY_F9,"back":KEY_B,"forward":KEY_Q,"interact":KEY_W}
    for action_name in sample_mapping:
        settings_large_ok = bool(shop.call("_assign_keyboard_key",action_name,int(sample_mapping[action_name]))) and settings_large_ok
    shop.call("_refresh_keyboard_keys")
    await create_timer(0.35).timeout
    settings_large_ok = (await _capture("keyboard_replacement_comfort_1280x720",Vector2i(1280,720))) and settings_large_ok
    settings_large_ok = (await _responsive_capture(shop,"keyboard_replacement_comfort_960x540",Vector2i(960,540),shop.get("keyboard_ui") as Control)) and settings_large_ok
    root.size = Vector2i(1920,1080)
    await create_timer(0.55).timeout
    settings_large_ok = (await _capture("keyboard_replacement_comfort_1920x1080",Vector2i(1920,1080))) and settings_large_ok
    root.size = Vector2i(1280,720)
    shop.call("_reset_keyboard_keys")
    shop.call("_close_keyboard_ui")
    await create_timer(0.4).timeout
    shop.call("_close_settings")
    shop.call("_open_help")
    await create_timer(0.4).timeout
    var help_ok: bool = await _capture("help_keyboard_1280x720", Vector2i(1280, 720))
    shop.call("_close_help")
    shop.call("_open_healthy_play")
    await create_timer(0.3).timeout
    var healthy_ok: bool = await _capture("healthy_play_1280x720", Vector2i(1280, 720))
    (shop.get("healthy_play") as Control).call("close_panel")
    shop.call("_open_privacy_safety")
    await create_timer(0.3).timeout
    var privacy_ok: bool = await _capture("privacy_safety_1280x720", Vector2i(1280, 720))
    (shop.get("privacy_safety") as Control).call("close_panel")
    shop.set("large_text", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")

    # Actual production opening path, not the historical zero-stock QA fixture.
    shop.set("qa_stocked_opening",true)
    shop.call("_new_game")
    await create_timer(2.0).timeout
    var shop_720_ok: bool = await _capture("shop_1280x720", Vector2i(1280, 720))
    root.size = Vector2i(1920, 1080)
    await create_timer(0.75).timeout
    var shop_1080_ok: bool = await _capture("shop_1920x1080", Vector2i(1920, 1080))
    # Matched real shop/rack views before and after a single paid clothing sale.
    shop.set_process(false)
    shop.set_physics_process(false)
    var opening_camera: Camera3D=shop.get("camera")
    var rack_label: Label3D=shop.get("clothing_rack_label")
    var rack_parent: Node3D=rack_label.get_parent() as Node3D
    var opening_view: Transform3D=opening_camera.global_transform
    # Preserve the player entry screenshot above; close evidence uses a
    # fixed aisle camera and hides HUD so the merchandise itself is visible.
    var opening_ui: CanvasLayer=shop.get("ui_layer")
    var opening_ui_visible: bool=opening_ui.visible
    opening_ui.visible=false
    root.size=Vector2i(1280,720)
    var opening_shelves: Array=shop.get("shelves")
    var capacity_snapshot: Dictionary=shop.call("_build_save_payload")
    var capacity_reports: Array=[]
    var expansion_reports: Array=[]
    for slot in range(opening_shelves.size()):
        var measured_stock: Dictionary=shop.call("_qa_measured_stock_plan",slot)
        capacity_reports.append(measured_stock)
        shop_720_ok=shop_720_ok and bool(measured_stock.get("ok",false)) and measured_stock.get("stock_count")==5 and measured_stock.get("units",[]).size()==5
        var expansion: Dictionary=shop.call("_qa_measured_capacity_probe",slot,slot)
        expansion_reports.append(expansion)
        shop_720_ok=shop_720_ok and bool(expansion.get("ok",false)) and expansion.get("cases",[]).size()==4
        if bool(expansion.get("ok",false)) and expansion.get("cases",[]).size()==4:
            shop_720_ok=not bool(expansion["cases"][-1]["fits"]) and shop_720_ok
    # Reconstruct actual models on a known eligible opening fixture.
    # Detached staging never replaces inventory or creates a transaction.
    var staged_expansions: Array=[]
    for target_count in [7,8]:
        var staged_expansion: Dictionary=shop.call("_qa_stage_catalogue_expansion",4,4,target_count)
        shop_720_ok=shop_720_ok and bool(staged_expansion.get("ok",false)) and int(staged_expansion.get("units",0))==target_count
        if bool(staged_expansion.get("ok",false)):
            (staged_expansion["stage"] as Node3D).free()
            staged_expansion.erase("stage")
        staged_expansions.append(staged_expansion)
    var capacity_file: FileAccess=FileAccess.open(OUT_DIR.path_join("tr16_production_stock_preflight.json"),FileAccess.WRITE)
    if capacity_file==null:
        shop_720_ok=false
    else:
        capacity_file.store_string(JSON.stringify({"fixtures":capacity_reports,"actual_catalogue_expansion_probes":expansion_reports,"detached_catalogue_stages":staged_expansions},"\t"))
        capacity_file.close()
    shop_720_ok=shop_720_ok and capacity_snapshot==shop.call("_build_save_payload")
    print("TR16 PRODUCTION STOCK PREFLIGHT: ",JSON.stringify(capacity_reports))
    var sightline_reports: Array=[]
    var legacy_crate_report: Dictionary={}
    for slot in range(opening_shelves.size()):
        var fixture: Node3D=opening_shelves[slot] as Node3D
        var shelf_focus: Vector3=fixture.global_position+Vector3(0,0.15,0)
        opening_camera.global_position=shelf_focus+fixture.global_basis.z.normalized()*2.8+Vector3(0,0.48,0)
        opening_camera.look_at(shelf_focus,Vector3.UP)
        await create_timer(0.25).timeout
        shop_720_ok=(await _capture("tr16_opening_shelf_%02d_1280x720" % (slot+1),Vector2i(1280,720))) and shop_720_ok
        # A second actual camera angle is required for each dense fixture.
        opening_camera.global_position=shelf_focus+fixture.global_basis.z.normalized()*2.65+fixture.global_basis.x.normalized()*0.62+Vector3(0,0.50,0)
        opening_camera.look_at(shelf_focus,Vector3.UP)
        await create_timer(0.25).timeout
        shop_720_ok=(await _capture("tr16_opening_shelf_%02d_oblique_1280x720" % (slot+1),Vector2i(1280,720))) and shop_720_ok
        shop_720_ok=shop_720_ok and int(shop.call("_shelf_inventory_count",slot))==5
        # Same actual camera, stock, condition and shop. Toggle only the
        # explicit QA fixed-cell control, restore production immediately.
        if slot in [0,1,4]:
            var saved_business: Dictionary=shop.call("_build_save_payload")
            var saved_camera: Transform3D=opening_camera.global_transform
            shop.set("qa_fixed_shelf_presentation",true)
            shop.call("_refresh_shelf",slot)
            await create_timer(0.25).timeout
            shop_720_ok=(await _capture("tr16_width_%02d_fixed_1280x720" % (slot+1),Vector2i(1280,720))) and shop_720_ok
            shop.set("qa_fixed_shelf_presentation",false)
            shop.call("_refresh_shelf",slot)
            await create_timer(0.25).timeout
            shop_720_ok=(await _capture("tr16_width_%02d_adaptive_1280x720" % (slot+1),Vector2i(1280,720))) and shop_720_ok
            shop_720_ok=shop_720_ok and saved_business==shop.call("_build_save_payload") and saved_camera==opening_camera.global_transform
        # Targeted opposite aisle view for appliance facing and furniture/
        # kitchen sightline diagnosis. No prop hiding or world relocation.
        if slot in [5,6,8]:
            opening_camera.global_position=shelf_focus+fixture.global_basis.z.normalized()*2.05-fixture.global_basis.x.normalized()*0.66+Vector3(0,0.55,0)
            opening_camera.look_at(shelf_focus,Vector3.UP)
            await create_timer(0.25).timeout
            shop_720_ok=(await _capture("tr16_opening_shelf_%02d_aisle_1280x720" % (slot+1),Vector2i(1280,720))) and shop_720_ok
            var origins: Array[Vector3]=[
                shelf_focus+fixture.global_basis.z.normalized()*2.8+Vector3(0,0.48,0),
                shelf_focus+fixture.global_basis.z.normalized()*2.65+fixture.global_basis.x.normalized()*0.62+Vector3(0,0.50,0),
                opening_camera.global_position,
                fixture.to_global(Vector3(0,0.58,1.68))
            ]
            var report: Dictionary=RetailSightline.audit(shop,slot,origins)
            sightline_reports.append(report)
            shop_720_ok=shop_720_ok and bool(report.get("ok",false)) and report.get("rays",[]).size()==20
            if slot==6:
                # Reconstruct the exact legacy transform on this same
                # source instance, only while frozen in explicit QA.
                var world: Node3D=shop.get("world")
                var crate: Node3D=world.get_node_or_null("RetailReceivingCrate") as Node3D
                if crate==null or crate.get_child_count()!=1:
                    shop_720_ok=false
                else:
                    var crate_model: Node3D=crate.get_child(0) as Node3D
                    var fitted_pose: Transform3D=crate.transform
                    var original_pose: Transform3D=crate_model.transform
                    var view_pose: Transform3D=opening_camera.global_transform
                    var snapshot: Dictionary=shop.call("_build_save_payload")
                    var corrected_clear: bool=true
                    for line in report.get("rays",[]):
                        if not str(line.get("first_external_mesh","")).is_empty():
                            corrected_clear=false
                    opening_camera.global_position=origins[0]
                    opening_camera.look_at(shelf_focus,Vector3.UP)
                    crate.transform=Transform3D.IDENTITY
                    crate_model.position=Vector3(7.4,0.02,-5.5)
                    crate_model.scale=Vector3.ONE*1.6
                    await create_timer(0.25).timeout
                    legacy_crate_report=RetailSightline.audit(shop,slot,origins)
                    var legacy_hits: int=0
                    for line in legacy_crate_report.get("rays",[]):
                        if str(line.get("first_external_mesh","")).begins_with("RetailReceivingCrate/"):
                            legacy_hits+=1
                    shop_720_ok=(await _capture("tr16_crate_legacy_1280x720",Vector2i(1280,720))) and shop_720_ok
                    crate_model.transform=original_pose
                    crate.transform=fitted_pose
                    await create_timer(0.25).timeout
                    shop_720_ok=(await _capture("tr16_crate_repaired_1280x720",Vector2i(1280,720))) and shop_720_ok
                    opening_camera.global_transform=view_pose
                    shop_720_ok=shop_720_ok and corrected_clear and legacy_hits>0 and snapshot==shop.call("_build_save_payload") and crate.transform==fitted_pose and crate_model.transform==original_pose
                    print("TR16 CRATE REPAIR QA legacy_hits=",legacy_hits," repaired_clear=",corrected_clear)
    var sightline_file: FileAccess=FileAccess.open(OUT_DIR.path_join("tr16_sightlines.json"),FileAccess.WRITE)
    if sightline_file==null:
        shop_720_ok=false
    else:
        sightline_file.store_string(JSON.stringify({"reports":sightline_reports,"legacy_crate_report":legacy_crate_report}, "\t"))
        sightline_file.close()
    print("TR16 DENSE OPENING VISUAL: 21 original shelf views, six matched width views, 60 external sightline probes; no props hidden")
    var focus: Vector3=rack_label.global_position-Vector3(0,0.82,0)
    opening_camera.global_position=focus+rack_parent.global_basis.z.normalized()*3.4+Vector3(0,0.20,0)
    opening_camera.look_at(focus,Vector3.UP)
    await create_timer(0.5).timeout
    shop_720_ok=(await _capture("tr16_opening_rack_before_1280x720",Vector2i(1280,720))) and shop_720_ok
    shop.set("customer_target",25)
    shop.set("customer_budget",1000)
    shop.set("customer_agreed_price",-1)
    var sale_ok: bool=bool(shop.call("_complete_sale"))
    var rack_count: int=0
    for sample in shop.get("clothing_rack_samples"):
        if sample.visible:
            rack_count+=1
    await create_timer(0.5).timeout
    shop_720_ok=(await _capture("tr16_opening_rack_after_one_sale_1280x720",Vector2i(1280,720))) and shop_720_ok and sale_ok and rack_count==2 and int((shop.get("stock") as Array)[25])==2
    opening_camera.global_transform=opening_view
    opening_ui.visible=opening_ui_visible
    shop.set("qa_stocked_opening",false)
    shop.call("_new_game")
    shop.set_process(false)
    shop.set_physics_process(false)
    var trial_snapshot: Dictionary=shop.call("_build_save_payload")
    var asset_trial: Dictionary=RetailAssetTrial.build(shop,4)
    shop_720_ok=shop_720_ok and bool(asset_trial.get("ok",false)) and int(asset_trial.get("units",0))==8
    if bool(asset_trial.get("ok",false)):
        var trial_camera: Transform3D=opening_camera.global_transform
        var trial_ui_visible: bool=opening_ui.visible
        opening_ui.visible=false
        var trial_fixture: Node3D=opening_shelves[4]
        var trial_focus: Vector3=trial_fixture.global_position+Vector3(0,0.12,0)
        opening_camera.global_position=trial_focus+trial_fixture.global_basis.z.normalized()*2.8+Vector3(0,0.48,0)
        opening_camera.look_at(trial_focus,Vector3.UP)
        await create_timer(0.25).timeout
        shop_720_ok=(await _capture("tr21_actual_eight_trial_front_1280x720",Vector2i(1280,720))) and shop_720_ok
        opening_camera.global_position=trial_focus+trial_fixture.global_basis.z.normalized()*2.65+trial_fixture.global_basis.x.normalized()*0.62+Vector3(0,0.50,0)
        opening_camera.look_at(trial_focus,Vector3.UP)
        await create_timer(0.25).timeout
        shop_720_ok=(await _capture("tr21_actual_eight_trial_oblique_1280x720",Vector2i(1280,720))) and shop_720_ok
        (asset_trial["stage"] as Node3D).free()
        asset_trial.erase("stage")
        var polished_trial: Dictionary=RetailAssetTrial.build(shop,4,null,true,true)
        shop_720_ok=shop_720_ok and bool(polished_trial.get("ok",false)) and polished_trial.get("units")==8
        if bool(polished_trial.get("ok",false)):
            await create_timer(0.25).timeout
            shop_720_ok=(await _capture("tr21_polished_eight_oblique_1280x720",Vector2i(1280,720))) and shop_720_ok
            opening_camera.global_position=trial_focus+trial_fixture.global_basis.z.normalized()*2.8+Vector3(0,0.48,0)
            opening_camera.look_at(trial_focus,Vector3.UP)
            await create_timer(0.25).timeout
            shop_720_ok=(await _capture("tr21_polished_eight_front_1280x720",Vector2i(1280,720))) and shop_720_ok
            (polished_trial["stage"] as Node3D).free()
            polished_trial.erase("stage")
        asset_trial["polished_comparison"]=polished_trial
        var mixed_trial: Dictionary=RetailAssetTrial.build(shop,4,[{"id":0,"kind":0},{"id":1,"kind":2},{"id":2,"kind":4},{"id":3,"kind":1},{"id":4,"kind":3},{"id":5,"kind":3}],true,true,true)
        shop_720_ok=shop_720_ok and bool(mixed_trial.get("ok",false)) and mixed_trial.get("units")==6
        if bool(mixed_trial.get("ok",false)):
            opening_camera.global_position=trial_focus+trial_fixture.global_basis.z.normalized()*2.8+Vector3(0,0.48,0)
            opening_camera.look_at(trial_focus,Vector3.UP)
            await create_timer(0.25).timeout
            shop_720_ok=(await _capture("tr21_five_source_mixed_front_1280x720",Vector2i(1280,720))) and shop_720_ok
            opening_camera.global_position=trial_focus+trial_fixture.global_basis.z.normalized()*2.65+trial_fixture.global_basis.x.normalized()*0.62+Vector3(0,0.50,0)
            opening_camera.look_at(trial_focus,Vector3.UP)
            await create_timer(0.25).timeout
            shop_720_ok=(await _capture("tr21_five_source_mixed_oblique_1280x720",Vector2i(1280,720))) and shop_720_ok
            (mixed_trial["stage"] as Node3D).free()
            mixed_trial.erase("stage")
        asset_trial["five_source_mixed"]=mixed_trial
        opening_camera.global_transform=trial_camera
        opening_ui.visible=trial_ui_visible
        shop_720_ok=shop_720_ok and trial_snapshot==shop.call("_build_save_payload") and int(shop.call("_shelf_inventory_count",4))==0
    var trial_file: FileAccess=FileAccess.open(OUT_DIR.path_join("tr21_actual_model_trial.json"),FileAccess.WRITE)
    if trial_file==null:
        shop_720_ok=false
    else:
        trial_file.store_string(JSON.stringify(asset_trial,"\t"))
        trial_file.close()
    # Same real empty fixture, same camera through an actual isolated
    # transaction sequence. New revision is published before scene swap.
    var measured_clean: bool=MeasuredSession.clean_qa(shop)
    var measured=MeasuredSession.new()
    var measured_start: Dictionary=measured.begin(shop,4)
    shop_720_ok=shop_720_ok and measured_clean and bool(measured_start.get("ok",false))
    var measured_records: Array=[]
    if bool(measured_start.get("ok",false)):
        var measured_camera: Transform3D=opening_camera.global_transform
        var measured_ui: bool=opening_ui.visible
        opening_ui.visible=false
        var measured_fixture: Node3D=opening_shelves[4]
        var measured_focus: Vector3=measured_fixture.global_position+Vector3(0,0.12,0)
        opening_camera.global_position=measured_focus+measured_fixture.global_basis.z.normalized()*2.8+Vector3(0,0.48,0)
        opening_camera.look_at(measured_focus,Vector3.UP)
        await create_timer(0.25).timeout
        shop_720_ok=(await _capture("tr16_measured_seven_1280x720",Vector2i(1280,720))) and shop_720_ok
        measured_records.append({"event":"begin","state":measured.state.duplicate(true),"metrics":measured_start["metrics"]})
        var measured_buy: Dictionary=measured.buy(1)
        shop_720_ok=shop_720_ok and bool(measured_buy.get("ok",false)) and measured_buy.get("units")==8
        if bool(measured_buy.get("ok",false)):
            await create_timer(0.25).timeout
            shop_720_ok=(await _capture("tr16_measured_eight_1280x720",Vector2i(1280,720))) and shop_720_ok
            measured_records.append({"event":"purchase","state":measured.state.duplicate(true),"metrics":measured_buy["metrics"]})
            var measured_full: Dictionary=measured.state.duplicate(true)
            var measured_reject: Dictionary=measured.buy(1)
            shop_720_ok=shop_720_ok and not bool(measured_reject.get("ok",false)) and measured.state==measured_full
            measured_records.append({"event":"overflow","result":measured_reject,"state":measured.state.duplicate(true)})
            var measured_sale: Dictionary=measured.sell(7)
            shop_720_ok=shop_720_ok and bool(measured_sale.get("ok",false)) and measured_sale.get("units")==7
            if bool(measured_sale.get("ok",false)):
                await create_timer(0.25).timeout
                shop_720_ok=(await _capture("tr16_measured_after_sale_1280x720",Vector2i(1280,720))) and shop_720_ok
                measured_records.append({"event":"sale","state":measured.state.duplicate(true),"metrics":measured_sale["metrics"]})
        measured.close()
        opening_camera.global_transform=measured_camera
        opening_ui.visible=measured_ui
    var measured_file: FileAccess=FileAccess.open(OUT_DIR.path_join("tr16_measured_transactions.json"),FileAccess.WRITE)
    if measured_file==null:
        shop_720_ok=false
    else:
        measured_file.store_string(JSON.stringify({"records":measured_records},"\t"))
        measured_file.close()
    shop_720_ok=MeasuredSession.clean_qa(shop) and shop_720_ok and trial_snapshot==shop.call("_build_save_payload")
    shop.set_process(true)
    shop.set_physics_process(true)
    await create_timer(2.0).timeout

    # Inspect the new calm three-card shop desk AND the complete catalogue.
    # Automated screenshots do not replace eyes-on visual review.
    root.size = Vector2i(1280, 720)
    await create_timer(0.4).timeout
    shop.call("_toggle_desk")
    await create_timer(0.4).timeout
    var desk_focus_ok: bool = await _capture("desk_focus_1280x720", Vector2i(1280, 720))
    desk_focus_ok=_catalogue_render_audit(shop,"desk_focus_1280x720",3) and desk_focus_ok
    shop.call("_toggle_desk_show_all")
    await create_timer(0.4).timeout
    var desk_all_ok: bool = await _capture("desk_all_1280x720", Vector2i(1280, 720))
    desk_all_ok=_catalogue_render_audit(shop,"desk_all_1280x720",9) and desk_all_ok
    # Exercise the actual full catalogue on small, wide and tall windows.
    var desk: Control = shop.get("desk_ui") as Control
    var responsive_ok: bool = true
    for size in [Vector2i(960, 540), Vector2i(1280, 540), Vector2i(1024, 768), Vector2i(1280, 800)]:
        var requested: Vector2i = size
        var suffix: String = "%dx%d" % [requested.x, requested.y]
        if not await _responsive_capture(shop, "desk_responsive_" + suffix, requested, desk):
            responsive_ok = false
    root.size = Vector2i(1280, 720)
    await create_timer(0.4).timeout
    shop.call("_toggle_desk_show_all")
    shop.call("_toggle_desk")
    # Check the densest accessibility settings in a smaller real window.
    shop.call("_open_settings_menu")
    shop.set("large_text", true)
    shop.set("high_contrast", true)
    shop.call("_apply_accessibility")
    shop.call("_refresh_accessibility_buttons")
    if not await _responsive_capture(shop, "settings_large_responsive_960x540", Vector2i(960, 540), shop.get("settings_ui") as Control):
        responsive_ok = false
    root.size = Vector2i(1280, 720)
    shop.set("large_text", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    shop.call("_refresh_accessibility_buttons")
    shop.call("_close_settings")
    await create_timer(0.4).timeout

    # Extra rendered evidence for recent UX changes. The album fixture is
    # intentionally synthetic and confined to qa_mode; not a real player save.
    var player: Node3D = shop.get("player")
    var head: Node3D = shop.get("head")
    var old_position: Vector3 = player.position
    var old_rotation: Vector3 = player.rotation
    var old_head: Vector3 = head.rotation
    player.position = Vector3(0, 0.12, 0)
    player.rotation = Vector3(0, PI, 0)
    head.rotation = Vector3(0.04, 0, 0)
    await create_timer(0.4).timeout
    var storefront_ok: bool = await _capture("shop_front_trim_1280x720", Vector2i(1280, 720))
    player.position = Vector3(0, 0.12, 5.2)
    player.rotation = Vector3.ZERO
    head.rotation = Vector3(0.07, 0, 0)
    await create_timer(0.4).timeout
    var posters_ok: bool = await _capture("shop_back_wall_1280x720", Vector2i(1280, 720))
    player.position = old_position
    player.rotation = old_rotation
    head.rotation = old_head
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    shop.call("_open_ledger")
    var ledger_manager: Node = shop.get("ui_vfx") as Node
    var ledger_bookmark: Control = ledger_manager.get("ledger_bookmark") as Control
    var ledger_tween: Tween = ledger_bookmark.get("effect_tween") as Tween
    var ledger_transition_ok: bool = ledger_bookmark.is_visible_in_tree() and ledger_tween != null
    if ledger_transition_ok:
        ledger_tween.pause()
        ledger_tween.custom_step(0.13)
        ledger_transition_ok = absf(float(ledger_bookmark.get("progress")) - 0.875) < 0.015
        ledger_transition_ok = (await _capture("ledger_bookmark_1280x720", Vector2i(1280, 720))) and ledger_transition_ok
        var ledger_panel: Control = shop.get("ledger_ui") as Control
        for child in ledger_panel.get_children():
            if child != ledger_bookmark and child is Control and child.visible and ledger_bookmark.get_rect().intersects(child.get_rect()):
                ledger_transition_ok = false
        ledger_tween.custom_step(0.34)
        ledger_transition_ok = ledger_transition_ok and not ledger_bookmark.visible and ledger_bookmark.get("effect_tween") == null
    if not ledger_transition_ok:
        push_error("VISUAL QA FAILED: ledger entry bookmark")
    var discovered: Array = shop.get("discovered_keepsakes")
    var buyers: Array = shop.get("customer_last_purchase")
    var helped: Array = shop.get("customer_last_purchase_helped")
    var saved_discovered: Array = discovered.duplicate()
    var saved_buyers: Array = buyers.duplicate()
    var saved_helped: Array = helped.duplicate()
    var saved_font: int = int(shop.get("font_mode"))
    var saved_large: bool = bool(shop.get("large_text"))
    var saved_last: int = int(shop.get("last_keepsake_index"))
    discovered.clear()
    discovered.append(0)
    for i in range(buyers.size()):
        buyers[i] = 0
        helped[i] = true
    shop.set("last_keepsake_index", 0)
    shop.call("_toggle_keepsake_album")
    shop.set("font_mode", 1)
    shop.set("large_text", false)
    shop.call("_apply_accessibility")
    shop.call("_refresh_keepsake_album")
    await create_timer(0.4).timeout
    var album_ok: bool = await _capture("album_normal_1280x720", Vector2i(1280, 720))
    # Deliberate real album entry, using the saved QA-only discovered story.
    shop.call("_toggle_keepsake_album")
    shop.call("_toggle_keepsake_album")
    var fade_manager: Node = shop.get("ui_vfx") as Node
    var album_fade: Control = fade_manager.get("album_fade") as Control
    var fade_ok: bool = album_fade != null and album_fade.is_visible_in_tree()
    await create_timer(0.24).timeout
    fade_ok = fade_ok and album_fade.is_visible_in_tree() and float(album_fade.call("album_fade_alpha")) > 0.0
    fade_ok = (await _capture("album_fade_1280x720", Vector2i(1280, 720))) and fade_ok
    fade_manager.call("cancel_album_fade")
    if not fade_ok:
        push_error("VISUAL QA FAILED: actual album fade")
    shop.set("large_text", true)
    shop.call("_apply_accessibility")
    shop.call("_refresh_keepsake_album")
    await create_timer(0.4).timeout
    var album_large_ok: bool = await _capture("album_large_top_1280x720", Vector2i(1280, 720))
    var reading: ScrollContainer = shop.get("keepsake_album_scroll")
    # Force actual overflow in the QA-only view rather than treating two
    # identical frames as evidence that scrolling works.
    var caption: Label = shop.get("keepsake_album_caption")
    var actual_caption: String = caption.text
    caption.text += "\n\nQA SCROLL SAMPLE (not player content)"
    for i in range(14):
        caption.text += "\nSample paragraph %02d: Check that the reading area remains separate from navigation." % (i + 1)
    caption.text += "\nEND OF QA SCROLL SAMPLE"
    reading.scroll_vertical = 0
    await create_timer(0.4).timeout
    var album_stress_top_ok: bool = await _capture("album_scroll_sample_top_1280x720", Vector2i(1280, 720))
    var bar: VScrollBar = reading.get_v_scroll_bar()
    var overflow: float = bar.max_value - bar.page
    reading.scroll_vertical = ceili(maxf(0.0, overflow))
    await create_timer(0.3).timeout
    var scroll_reached: bool = overflow > 0.0 and reading.scroll_vertical > 0 and reading.scroll_vertical + bar.page >= bar.max_value - 2.0
    print("ALBUM QA SCROLL: overflow=%s position=%s reached_bottom=%s" % [overflow, reading.scroll_vertical, scroll_reached])
    var album_bottom_ok: bool = await _capture("album_large_bottom_1280x720", Vector2i(1280, 720))
    album_bottom_ok = album_bottom_ok and scroll_reached
    caption.text = actual_caption
    reading.scroll_vertical = 0
    discovered.clear()
    discovered.append_array(saved_discovered)
    for i in range(buyers.size()):
        buyers[i] = saved_buyers[i]
        helped[i] = saved_helped[i]
    shop.set("last_keepsake_index", saved_last)
    shop.set("font_mode", saved_font)
    shop.set("large_text", saved_large)
    shop.call("_apply_accessibility")
    shop.call("_toggle_keepsake_album")
    shop.call("_close_ledger")
    if (shop.get("desk_ui") as Panel).visible:
        shop.call("_toggle_desk")

    # Human-readable asset/choice audit from actual Godot-rendered pixels.
    # Same QA sandbox: no changes to real saves or external accounts.
    shop.call("_advance_day")
    shop.call("_advance_day")
    shop.call("_toggle_desk")
    var sorter: Control = shop.get("secondhand_events") as Control
    var sorting_ok: bool = false
    var sorting_result_ok: bool = false
    if sorter != null:
        sorter.call("open")
        await create_timer(0.35).timeout
        sorting_ok = await _capture("picture_first_sorting_1280x720", Vector2i(1280, 720))
        sorter.call("_choose", 0)
        await create_timer(0.35).timeout
        sorting_result_ok = await _capture("picture_first_sorting_result_1280x720", Vector2i(1280, 720))
        sorter.call("_close")
    # Verify the next-day promise on the actual rendered closing report.
    if (shop.get("desk_ui") as Panel).visible:
        shop.call("_toggle_desk")
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.set("large_text", false)
    shop.call("_apply_accessibility")
    shop.call("_finish_day")
    var report_manager: Node = shop.get("ui_vfx") as Node
    var report_reveal: Control = report_manager.get("report_reveal") as Control
    var report_motion: Tween = report_reveal.get("effect_tween") as Tween
    var report_transition_ok: bool = report_reveal.is_visible_in_tree() and report_motion != null
    if report_transition_ok:
        report_motion.pause()
        report_motion.custom_step(0.16)
        report_transition_ok = absf(float(report_reveal.get("progress")) - 0.875) < 0.015
        report_transition_ok = (await _capture("day_report_transition_1280x720", Vector2i(1280, 720))) and report_transition_ok
        # Validate actual rendered control rectangles after frame_post_draw.
        var rendered_report: Control = shop.get("report_ui") as Control
        var rendered_proceed: Button = shop.get("report_continue") as Button
        var rendered_icons: int = 0
        report_transition_ok = report_transition_ok and Rect2(Vector2.ZERO, rendered_report.size).encloses(report_reveal.get_rect()) and report_reveal.position.y >= rendered_proceed.position.y + rendered_proceed.size.y + 8.0
        for child in rendered_report.get_children():
            if child is TextureRect:
                rendered_icons += 1
                report_transition_ok = report_transition_ok and child.size.is_equal_approx(Vector2(39, 39))
            if child != report_reveal and child is Control and child.visible:
                if report_reveal.get_rect().intersects(child.get_rect()):
                    print("REPORT GEOMETRY OVERLAP: %s %s" % [child.name, child.get_rect()])
                    report_transition_ok = false
        report_transition_ok = report_transition_ok and rendered_icons == 3
        print("REPORT GEOMETRY QA: icons=%d footer=%s pass=%s" % [rendered_icons, report_reveal.get_rect(), report_transition_ok])
        report_motion.custom_step(0.50)
        report_transition_ok = report_transition_ok and not report_reveal.visible and report_reveal.get("effect_tween") == null
    if not report_transition_ok:
        push_error("VISUAL QA FAILED: real report transition")
    var day_report_ok: bool = await _capture("day_report_1280x720", Vector2i(1280, 720))
    # Complete the real report and capture the next-day HUD transition.
    var opening_day: int = int(shop.get("day"))
    (shop.get("report_continue") as Button).pressed.emit()
    var opening: Control = report_manager.get("shop_opening") as Control
    var opening_motion: Tween = opening.get("effect_tween") as Tween
    var opening_status: Label = shop.get("hud_status") as Label
    var opening_ok: bool = opening.is_visible_in_tree() and opening_motion != null and int(shop.get("day")) == opening_day + 1
    if opening_ok:
        opening_motion.pause()
        opening_motion.custom_step(0.14)
        opening_ok = absf(float(opening.get("progress")) - sqrt(0.5)) < 0.015
        opening_ok = (await _capture("shop_opening_transition_1280x720", Vector2i(1280, 720))) and opening_ok
        opening_ok = opening_ok and not opening.get_rect().intersects(opening_status.get_rect()) and opening_status.text.begins_with("DAY %d" % (opening_day + 1))
        opening_motion.custom_step(0.49)
        opening_ok = opening_ok and not opening.visible and opening.get("effect_tween") == null
    if not opening_ok:
        push_error("VISUAL QA FAILED: actual next-day opening")

    # Real checkout path in a QA-only new shop, not a mock VFX preview.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("large_text", false)
    shop.set("high_contrast", false)
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    shop.set("customer_target", 0)
    shop.set("customer_budget", 999)
    shop.set("customer_agreed_price", -1)
    shop.call("_complete_sale")
    await create_timer(0.3).timeout
    var credit: Label = shop.get("hud_credit") as Label
    var credit_ok: bool = credit != null and credit.is_visible_in_tree()
    var milestone: Panel = shop.get("first_sale_panel") as Panel
    var vfx: Node = shop.get("ui_vfx") as Node
    credit_ok = credit_ok and milestone.is_visible_in_tree() and bool(vfx.get("milestone_active")) and (milestone.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size > 0
    var halo: Control = vfx.get("keepsake_accent") as Control
    credit_ok = credit_ok and halo.is_visible_in_tree()
    credit_ok = (await _capture("paid_sale_credit_1280x720", Vector2i(1280, 720))) and credit_ok
    shop.set("large_text", true)
    shop.set("high_contrast", true)
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    await create_timer(0.2).timeout
    var credit_large_ok: bool = credit != null and credit.is_visible_in_tree()
    credit_large_ok = credit_large_ok and (milestone.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size == 0 and (milestone.get_theme_stylebox("panel") as StyleBoxFlat).border_color == Color.WHITE
    credit_large_ok = (await _capture("paid_sale_credit_large_contrast_1280x720", Vector2i(1280, 720))) and credit_large_ok
    shop.set("large_text", false)
    shop.set("high_contrast", false)
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    shop.call("_toggle_desk")
    shop.set("cash", 9999)
    shop.call("_buy_display_upgrade")
    await create_timer(0.42).timeout
    var sweep: Control = vfx.get("upgrade_accent") as Control
    var upgrade_ok: bool = sweep != null and sweep.is_visible_in_tree() and bool(sweep.get("active"))
    upgrade_ok = (await _capture("display_upgrade_sweep_1280x720", Vector2i(1280, 720))) and upgrade_ok

    # Native activation of a persistent catalogue navigation button.
    var motion_next: Button = shop.get("desk_next_button") as Button
    var press: Control = vfx.get("press_accent") as Control
    var motion_rect: Rect2 = motion_next.get_global_rect()
    motion_next.pressed.emit()
    var motion_ok: bool = press != null and press.is_visible_in_tree() and press.get_global_rect().is_equal_approx(motion_rect) and motion_next.get_global_rect().is_equal_approx(motion_rect)
    motion_ok = (await _capture("button_press_motion_1280x720", Vector2i(1280, 720))) and motion_ok
    vfx.call("cancel_press")
    shop.call("_message", "Community shelf ready for a new day.")
    var notice_marker: Control = vfx.get("notice_slide") as Control
    var notice_label: Label = shop.get("desk_notice_label") as Label
    var notice_rect: Rect2 = notice_label.get_rect()
    var notice_motion_ok: bool = notice_marker != null and notice_marker.is_visible_in_tree() and not notice_marker.get_rect().intersects(notice_rect)
    notice_motion_ok = (await _capture("notice_slide_1280x720", Vector2i(1280, 720))) and notice_motion_ok and notice_label.get_rect() == notice_rect
    vfx.call("cancel_notice_slide")
    if not notice_motion_ok:
        push_error("VISUAL QA FAILED: actual notice slide")
    if not motion_ok:
        push_error("VISUAL QA FAILED: actual catalogue button feedback")

    notice_motion_ok = (await _capture_readable_world_hud(shop)) and notice_motion_ok

    # Real OpenGL readback is mandatory, not a substitute screenshot of
    # a headless simulation. Use the live shop's exact reusable batch.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.set("soft_lighting", false)
    shop.call("_apply_accessibility")
    var ambient: MultiMeshInstance3D = shop.get("ambient_motes") as MultiMeshInstance3D
    var ambient_ok: bool = DisplayServer.get_name() != "headless" and ambient != null and ambient.multimesh != null
    if ambient_ok:
        ambient.call("reset_motion")
        shop.call("_sync_ambient_particles", true)
        ambient_ok = ambient.is_visible_in_tree() and ambient.is_processing() and ambient.multimesh.instance_count == 12
        var initial_ambient: Transform3D = ambient.multimesh.get_instance_transform(0)
        var initial_cpu: Transform3D = ambient.call("get_submitted_transform", 0)
        ambient_ok = ambient_ok and initial_ambient.is_equal_approx(initial_cpu)
        var ambient_steps: int = int(ambient.get("step_count"))
        ambient.call("_process", 0.02)
        ambient_ok = ambient_ok and int(ambient.get("step_count")) == ambient_steps
        ambient.call("_process", 0.08)
        ambient_ok = ambient_ok and int(ambient.get("step_count")) == ambient_steps + 1
        ambient_ok = ambient_ok and not ambient.multimesh.get_instance_transform(0).origin.is_equal_approx(initial_ambient.origin)
        for i in range(ambient.multimesh.instance_count):
            var actual: Transform3D = ambient.multimesh.get_instance_transform(i)
            var submitted: Transform3D = ambient.call("get_submitted_transform", i)
            var pos: Vector3 = actual.origin
            ambient_ok = ambient_ok and actual.is_equal_approx(submitted)
            ambient_ok = ambient_ok and absf(pos.x) >= 3.8 and absf(pos.x) <= 5.0 and pos.y >= 1.5 and pos.y <= 2.7 and pos.z >= 6.8 and pos.z <= 8.1
        # Freeze the gameplay clock during this QA-only frame so OS focus
        # cannot switch off decorations while a screenshot is being captured.
        shop.set_process(false)
        shop.set_physics_process(false)
        shop.call("_refresh_tutorial_ui")
        shop.call("_hide_world_guides")
        shop.call("_sync_ambient_particles", true)
        player.position = Vector3(0, 0.12, 0)
        player.rotation = Vector3(0, PI, 0)
        head.rotation = Vector3(0.04, 0, 0)
        ambient_ok = (await _capture("window_ambient_1280x720", Vector2i(1280, 720))) and ambient_ok and ambient.is_visible_in_tree()
        shop.call("_sync_ambient_particles", false)
        ambient_ok = ambient_ok and not ambient.visible and not ambient.is_processing()
        ambient_ok = (await _capture("window_ambient_disabled_1280x720", Vector2i(1280, 720))) and ambient_ok
        print("AMBIENT OPENGL QA: 12 submitted/readback transforms, movement, bounds and idle checked; pass=%s" % ambient_ok)
        shop.set_process(true)
        shop.set_physics_process(true)
    if not ambient_ok:
        push_error("VISUAL QA FAILED: actual OpenGL ambient transform or capture verification")

    # Verify outcome-specific feedback with the actual desk buttons.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    shop.call("_toggle_desk")
    var semantic_row: Dictionary = (shop.get("desk_rows") as Array)[0]
    var semantic_buy: Button = semantic_row["buy"] as Button
    var semantic_stock: Button = semantic_row["stock"] as Button
    var semantic_dust: Control = vfx.get("dust_accent") as Control
    var semantic_press_count: int = int(press.get("trigger_count"))
    var semantic_dust_count: int = int(semantic_dust.get("trigger_count"))
    var semantic_stock_before: int = int((shop.get("stock") as Array)[0])
    semantic_buy.pressed.emit()
    semantic_stock.pressed.emit()
    var semantic_ok: bool = int((shop.get("stock") as Array)[0]) == semantic_stock_before + 1 and int(semantic_dust.get("trigger_count")) == semantic_dust_count + 1 and semantic_dust.is_visible_in_tree() and not press.visible and int(press.get("trigger_count")) == semantic_press_count
    semantic_ok = (await _capture("stock_semantic_feedback_1280x720", Vector2i(1280, 720))) and semantic_ok
    if not semantic_ok:
        push_error("VISUAL QA FAILED: stock outcome feedback arbitration")

    # The real product anchor, not a mock model. Freeze the simulation
    # and step its production Tween to isolate the two rendered states.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    shop.set_process(false)
    shop.set_physics_process(false)
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    var settled_visual: Node3D = shop.get("stock_motion_target") as Node3D
    var settle_tween: Tween = shop.get("stock_motion_tween") as Tween
    var price_rail_ok: bool = false
    var wood_shader_ok: bool = false
    var glass_shader_ok: bool = false
    var metal_shader_ok: bool = false
    var vintage_shader_ok: bool = false
    var environment_shader_ok: bool = false
    var settle_ok: bool = DisplayServer.get_name() != "headless" and settled_visual != null and settle_tween != null
    if settle_ok:
        settle_tween.pause()
        var settle_home: Vector3 = shop.get("stock_motion_home")
        var settle_world: Vector3 = settled_visual.global_position
        var settle_shelf: Node3D = (shop.get("shelves") as Array)[0] as Node3D
        var settle_camera: Camera3D = shop.get("camera") as Camera3D
        player.rotation = Vector3.ZERO
        head.rotation = Vector3.ZERO
        player.position = Vector3(settle_world.x, 0.12, settle_world.z + 2.2)
        settle_camera.look_at(settle_world + Vector3(0, 0.12, 0), Vector3.UP)
        shop.call("_sync_ambient_particles", false)
        shop.call("_hide_world_guides")
        vfx.call("cancel_accents")
        var start_screen: Vector2 = settle_camera.unproject_position(settled_visual.global_position)
        var camera_transform: Transform3D = settle_camera.global_transform
        settle_ok = not settle_camera.is_position_behind(settled_visual.global_position) and Rect2(Vector2.ZERO, Vector2(1280, 720)).has_point(start_screen) and settled_visual.position.is_equal_approx(settle_home + Vector3(0, 0.025, 0))
        settle_ok = (await _capture("stock_motion_start_1280x720", Vector2i(1280, 720))) and settle_ok
        settle_tween.custom_step(0.21)
        var rest_screen: Vector2 = settle_camera.unproject_position(settled_visual.global_position)
        settle_ok = settle_ok and settled_visual.position.is_equal_approx(settle_home) and shop.get("stock_motion_tween") == null and start_screen.distance_to(rest_screen) > 0.2 and settle_shelf.is_ancestor_of(settled_visual) and settle_camera.global_transform.is_equal_approx(camera_transform)
        settle_ok = (await _capture("stock_motion_rest_1280x720", Vector2i(1280, 720))) and settle_ok
        # Require different actual rendered pixels in a region around the
        # projected item. Projection alone does not prove visible pixels.
        if settle_ok:
            var start_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("stock_motion_start_1280x720.png")))
            var rest_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("stock_motion_rest_1280x720.png")))
            if start_image == null or rest_image == null or start_image.is_empty() or rest_image.is_empty():
                settle_ok = false
            else:
                var crop_origin := Vector2i(roundi(start_screen.x) - 120, roundi(start_screen.y) - 120)
                var crop := Rect2i(crop_origin, Vector2i(240, 240))
                if not Rect2i(Vector2i.ZERO, start_image.get_size()).encloses(crop):
                    settle_ok = false
                else:
                    var start_crop: Image = start_image.get_region(crop)
                    var rest_crop: Image = rest_image.get_region(crop)
                    settle_ok = start_crop.get_data() != rest_crop.get_data()
        print("STOCK OPENGL QA: start=%s rest=%s projected_delta=%s pixel_crop_changed=%s" % [start_screen, rest_screen, start_screen.distance_to(rest_screen), settle_ok])
        # Check the actual priced shelf from the aisle, with depth testing.
        # Hide only the label in the second QA frame to isolate rendered
        # label pixels; the wooden rail, camera and products stay identical.
        var placard: Label3D = (shop.get("price_tags") as Array)[0] as Label3D
        if placard != null and placard.is_visible_in_tree() and not placard.no_depth_test:
            settle_camera.look_at(placard.global_position, Vector3.UP)
            var label_screen: Vector2 = settle_camera.unproject_position(placard.global_position)
            var label_camera: Transform3D = settle_camera.global_transform
            price_rail_ok = not settle_camera.is_position_behind(placard.global_position) and Rect2(Vector2.ZERO, Vector2(1280, 720)).has_point(label_screen)
            price_rail_ok = (await _capture("shelf_price_rail_1280x720", Vector2i(1280, 720))) and price_rail_ok
            placard.visible = false
            price_rail_ok = (await _capture("shelf_price_rail_hidden_1280x720", Vector2i(1280, 720))) and price_rail_ok
            placard.visible = true
            price_rail_ok = price_rail_ok and settle_camera.global_transform.is_equal_approx(label_camera)
            if price_rail_ok:
                var with_price: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("shelf_price_rail_1280x720.png")))
                var without_price: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("shelf_price_rail_hidden_1280x720.png")))
                var label_crop := Rect2i(Vector2i(roundi(label_screen.x) - 160, roundi(label_screen.y) - 50), Vector2i(320, 100))
                if with_price == null or without_price == null or with_price.is_empty() or without_price.is_empty() or not Rect2i(Vector2i.ZERO, with_price.get_size()).encloses(label_crop):
                    price_rail_ok = false
                else:
                    var changed_pixels: int = 0
                    for y in range(label_crop.position.y, label_crop.end.y):
                        for x in range(label_crop.position.x, label_crop.end.x):
                            if with_price.get_pixel(x, y) != without_price.get_pixel(x, y):
                                changed_pixels += 1
                    price_rail_ok = changed_pixels >= 100
                    print("SHELF PRICE OPENGL QA: visible label pixels=%d pass=%s" % [changed_pixels, price_rail_ok])
        # Compare shader versus plain material without changing the
        # camera, lighting, stock or UI; use production shared resources.
        var wood_boards: Array = shop.get("shelf_wood_meshes")
        var wood_material: ShaderMaterial = shop.get("shelf_wood_material") as ShaderMaterial
        var wood_plain: StandardMaterial3D = shop.get("shelf_wood_plain") as StandardMaterial3D
        wood_shader_ok = wood_boards.size() == 27 and wood_material != null and wood_plain != null
        if wood_shader_ok:
            # This legacy shader/plain comparison directly assigns materials
            # to reference boards. Keep the same visible geometry for it.
            shop.call("_set_retail_fixed_board_batching",false)
            var middle: MeshInstance3D = wood_boards[1] as MeshInstance3D
            var board_front: Vector3 = middle.to_global(Vector3(0, 0.01, 0.52))
            settle_camera.look_at(board_front, Vector3.UP)
            var wood_screen: Vector2 = settle_camera.unproject_position(board_front)
            var wood_transform: Transform3D = settle_camera.global_transform
            wood_shader_ok = not settle_camera.is_position_behind(board_front)
            for board in wood_boards:
                (board as MeshInstance3D).material_override = wood_material
            wood_shader_ok = (await _capture("shelf_wood_shader_1280x720", Vector2i(1280, 720))) and wood_shader_ok
            for board in wood_boards:
                (board as MeshInstance3D).material_override = wood_plain
            wood_shader_ok = (await _capture("shelf_wood_plain_1280x720", Vector2i(1280, 720))) and wood_shader_ok
            shop.call("_sync_shelf_wood_material")
            shop.call("_set_retail_fixed_board_batching",true)
            wood_shader_ok = wood_shader_ok and settle_camera.global_transform.is_equal_approx(wood_transform)
            var grain_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("shelf_wood_shader_1280x720.png")))
            var plain_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("shelf_wood_plain_1280x720.png")))
            var grain_crop := Rect2i(Vector2i(roundi(wood_screen.x) - 180, roundi(wood_screen.y) - 100), Vector2i(360, 200))
            if grain_image == null or plain_image == null or grain_image.is_empty() or plain_image.is_empty() or not Rect2i(Vector2i.ZERO, grain_image.get_size()).encloses(grain_crop):
                wood_shader_ok = false
            else:
                var grain_changed: int = 0
                for y in range(grain_crop.position.y, grain_crop.end.y):
                    for x in range(grain_crop.position.x, grain_crop.end.x):
                        if grain_image.get_pixel(x, y) != plain_image.get_pixel(x, y):
                            grain_changed += 1
                wood_shader_ok = wood_shader_ok and grain_changed >= 100
                print("WOOD OPENGL QA: boards=%d changed=%d pass=%s" % [wood_boards.size(), grain_changed, wood_shader_ok])
        # Isolate the existing storefront pane with a fixed inside view.
        var glass_panes: Array = shop.get("storefront_window_meshes")
        var glass_fallbacks: Array = shop.get("weather_window_materials")
        var glass_material: ShaderMaterial = shop.get("storefront_glass_material") as ShaderMaterial
        glass_shader_ok = glass_panes.size() == 2 and glass_fallbacks.size() == 2 and glass_material != null
        if glass_shader_ok:
            var target_pane: MeshInstance3D = glass_panes[0] as MeshInstance3D
            var pane_center: Vector3 = target_pane.global_position
            player.position = Vector3(pane_center.x, 0.12, pane_center.z - 3.0)
            player.rotation = Vector3(0, PI, 0)
            head.rotation = Vector3.ZERO
            settle_camera.look_at(pane_center, Vector3.UP)
            var pane_screen: Vector2 = settle_camera.unproject_position(pane_center)
            var glass_camera: Transform3D = settle_camera.global_transform
            glass_shader_ok = not settle_camera.is_position_behind(pane_center)
            for pane in glass_panes:
                (pane as MeshInstance3D).material_override = glass_material
            glass_shader_ok = (await _capture("storefront_glass_shader_1280x720", Vector2i(1280, 720))) and glass_shader_ok
            # Isolate the new reflection parameter from the existing Fresnel
            # and opacity effects. Preserve camera, shader and weather.
            var prior_reflection: float = float(glass_material.get_shader_parameter("reflection_strength"))
            glass_material.set_shader_parameter("reflection_strength",0.06)
            glass_shader_ok = (await _capture("mat07_glass_reflection_on_1280x720",Vector2i(1280,720))) and glass_shader_ok
            glass_material.set_shader_parameter("reflection_strength",0.0)
            glass_shader_ok = (await _capture("mat07_glass_reflection_off_1280x720",Vector2i(1280,720))) and glass_shader_ok
            glass_material.set_shader_parameter("reflection_strength",prior_reflection)
            for i in range(glass_panes.size()):
                (glass_panes[i] as MeshInstance3D).material_override = glass_fallbacks[i]
            glass_shader_ok = (await _capture("storefront_glass_plain_1280x720", Vector2i(1280, 720))) and glass_shader_ok
            shop.call("_sync_storefront_glass_material")
            glass_shader_ok = glass_shader_ok and settle_camera.global_transform.is_equal_approx(glass_camera)
            var glass_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("storefront_glass_shader_1280x720.png")))
            var plain_glass_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("storefront_glass_plain_1280x720.png")))
            var pane_crop := Rect2i(Vector2i(roundi(pane_screen.x) - 160, roundi(pane_screen.y) - 240), Vector2i(320, 480))
            if glass_image == null or plain_glass_image == null or glass_image.is_empty() or plain_glass_image.is_empty() or not Rect2i(Vector2i.ZERO, glass_image.get_size()).encloses(pane_crop):
                glass_shader_ok = false
            else:
                var glass_changed: int = 0
                for y in range(pane_crop.position.y, pane_crop.end.y):
                    for x in range(pane_crop.position.x, pane_crop.end.x):
                        if glass_image.get_pixel(x, y) != plain_glass_image.get_pixel(x, y):
                            glass_changed += 1
                glass_shader_ok = glass_shader_ok and glass_changed >= 100
                print("GLASS OPENGL QA: panes=%d changed=%d pass=%s" % [glass_panes.size(), glass_changed, glass_shader_ok])
        # Stocked chair: isolate the contact mask without changing lighting,
        # camera, merchandise, accessibility or the physical fixture.
        var showroom: Dictionary = shop.get("furniture_showroom")
        var sample_stock: Array = shop.get("stock")
        if not showroom.has(24):
            glass_shader_ok=false
        else:
            var chair_bay: Dictionary = showroom[24]
            var chair_body: Node3D = chair_bay["body"]
            var contact: MeshInstance3D = chair_bay["contact_shadow"]
            var previous_chair_stock: int = int(sample_stock[24])
            sample_stock[24]=1
            shop.call("_refresh_shelf",24)
            var chair_center: Vector3 = chair_body.global_position
            player.position=chair_center+Vector3(1.75,0.065,0.95)
            player.rotation=Vector3.ZERO
            head.rotation=Vector3.ZERO
            settle_camera.look_at(chair_center+Vector3(0,0.18,0),Vector3.UP)
            var chair_camera: Transform3D=settle_camera.global_transform
            var original_contact: bool=contact.visible
            contact.visible=true
            glass_shader_ok=(await _capture("mat07_chair_contact_on_1280x720",Vector2i(1280,720))) and glass_shader_ok
            contact.visible=false
            glass_shader_ok=(await _capture("mat07_chair_contact_off_1280x720",Vector2i(1280,720))) and glass_shader_ok
            glass_shader_ok=glass_shader_ok and settle_camera.global_transform.is_equal_approx(chair_camera)
            contact.visible=original_contact
            sample_stock[24]=previous_chair_stock
            shop.call("_refresh_shelf",24)
        # Existing crossbar, identical camera and lighting for shader/plain.
        var metal_meshes: Array = shop.get("storefront_metal_meshes")
        var metal_material: ShaderMaterial = shop.get("storefront_metal_material") as ShaderMaterial
        var metal_plain: StandardMaterial3D = shop.get("storefront_metal_plain") as StandardMaterial3D
        metal_shader_ok = metal_meshes.size() == 2 and metal_material != null and metal_plain != null
        if metal_shader_ok:
            var target_metal: MeshInstance3D = metal_meshes[0] as MeshInstance3D
            var metal_center: Vector3 = target_metal.global_position
            player.position = Vector3(metal_center.x, 0.12, metal_center.z - 2.0)
            player.rotation = Vector3(0, PI, 0)
            head.rotation = Vector3.ZERO
            settle_camera.look_at(metal_center, Vector3.UP)
            var metal_screen: Vector2 = settle_camera.unproject_position(metal_center)
            var metal_camera: Transform3D = settle_camera.global_transform
            metal_shader_ok = not settle_camera.is_position_behind(metal_center)
            for mesh in metal_meshes:
                (mesh as MeshInstance3D).material_override = metal_material
            metal_shader_ok = (await _capture("storefront_metal_shader_1280x720", Vector2i(1280, 720))) and metal_shader_ok
            for mesh in metal_meshes:
                (mesh as MeshInstance3D).material_override = metal_plain
            metal_shader_ok = (await _capture("storefront_metal_plain_1280x720", Vector2i(1280, 720))) and metal_shader_ok
            shop.call("_sync_storefront_metal_material")
            metal_shader_ok = metal_shader_ok and settle_camera.global_transform.is_equal_approx(metal_camera)
            var metal_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("storefront_metal_shader_1280x720.png")))
            var plain_metal_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("storefront_metal_plain_1280x720.png")))
            var metal_crop := Rect2i(Vector2i(roundi(metal_screen.x) - 110, roundi(metal_screen.y) - 16), Vector2i(220, 32))
            if metal_image == null or plain_metal_image == null or metal_image.is_empty() or plain_metal_image.is_empty() or not Rect2i(Vector2i.ZERO, metal_image.get_size()).encloses(metal_crop):
                metal_shader_ok = false
            else:
                var metal_changed: int = 0
                for y in range(metal_crop.position.y, metal_crop.end.y):
                    for x in range(metal_crop.position.x, metal_crop.end.x):
                        if metal_image.get_pixel(x, y) != plain_metal_image.get_pixel(x, y):
                            metal_changed += 1
                metal_shader_ok = metal_shader_ok and metal_changed >= 100
                print("METAL OPENGL QA: crossbars=%d changed=%d pass=%s" % [metal_meshes.size(), metal_changed, metal_shader_ok])
        # Use the actual merchandise shelf creation path with isolated QA stock.
        var vintage_stock: Array = shop.get("stock")
        vintage_stock[25] = 1
        var vintage_item: Node3D = shop.call("_refresh_shelf", 25) as Node3D
        var vintage_materials: Array = shop.get("vintage_cloth_materials")
        var vintage_plain: Array = shop.get("vintage_cloth_plain")
        vintage_shader_ok = vintage_item != null and vintage_materials.size() == 3 and vintage_plain.size() == 3
        if vintage_shader_ok:
            var vintage_center: Vector3 = vintage_item.to_global(Vector3(0, 0.21, 0))
            # Right-hand shelf faces toward negative world X.
            player.position = Vector3(vintage_center.x - 1.9, 0.12, vintage_center.z)
            player.rotation = Vector3(0, -PI / 2.0, 0)
            head.rotation = Vector3.ZERO
            settle_camera.look_at(vintage_center, Vector3.UP)
            var vintage_screen: Vector2 = settle_camera.unproject_position(vintage_center)
            var vintage_camera: Transform3D = settle_camera.global_transform
            vintage_shader_ok = not settle_camera.is_position_behind(vintage_center)
            vintage_shader_ok = (await _capture("vintage_cloth_shader_1280x720", Vector2i(1280, 720))) and vintage_shader_ok
            for garment in vintage_item.get_children():
                var mesh: MeshInstance3D = garment.get_child(0) as MeshInstance3D
                mesh.material_override = vintage_plain[int(mesh.get_meta("vintage_cloth_index"))]
            vintage_shader_ok = (await _capture("vintage_cloth_plain_1280x720", Vector2i(1280, 720))) and vintage_shader_ok
            shop.call("_sync_vintage_cloth_materials")
            vintage_shader_ok = vintage_shader_ok and settle_camera.global_transform.is_equal_approx(vintage_camera)
            var vintage_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("vintage_cloth_shader_1280x720.png")))
            var vintage_plain_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("vintage_cloth_plain_1280x720.png")))
            var vintage_crop := Rect2i(Vector2i(roundi(vintage_screen.x) - 90, roundi(vintage_screen.y) - 75), Vector2i(180, 150))
            if vintage_image == null or vintage_plain_image == null or vintage_image.is_empty() or vintage_plain_image.is_empty() or not Rect2i(Vector2i.ZERO, vintage_image.get_size()).encloses(vintage_crop):
                vintage_shader_ok = false
            else:
                var vintage_changed: int = 0
                for y in range(vintage_crop.position.y, vintage_crop.end.y):
                    for x in range(vintage_crop.position.x, vintage_crop.end.x):
                        if vintage_image.get_pixel(x, y) != vintage_plain_image.get_pixel(x, y):
                            vintage_changed += 1
                vintage_shader_ok = vintage_shader_ok and vintage_changed >= 100
                print("VINTAGE CLOTH OPENGL QA: changed=%d pass=%s" % [vintage_changed, vintage_shader_ok])
        vintage_stock[25] = 0
        shop.call("_refresh_shelf", 25)
        # Test the existing outdoor pavement in the real rainy atmosphere.
        var pavement: MeshInstance3D = shop.get("weather_sidewalk_mesh") as MeshInstance3D
        var pavement_shader: ShaderMaterial = shop.get("weather_sidewalk_shader") as ShaderMaterial
        var pavement_plain: StandardMaterial3D = shop.get("weather_sidewalk_material") as StandardMaterial3D
        var previous_weather: String = str(shop.get("day_event_id"))
        environment_shader_ok = pavement != null and pavement_shader != null and pavement_plain != null
        if environment_shader_ok:
            shop.set("day_event_id", "rain")
            shop.call("_apply_day_atmosphere")
            var pavement_center: Vector3 = pavement.to_global(Vector3(0, 0.18, 0))
            player.position = Vector3(pavement_center.x, 0.12, pavement_center.z - 2.0)
            player.rotation = Vector3(0, PI, 0)
            head.rotation = Vector3.ZERO
            settle_camera.look_at(pavement_center, Vector3.UP)
            var pavement_screen: Vector2 = settle_camera.unproject_position(pavement_center)
            var pavement_camera: Transform3D = settle_camera.global_transform
            environment_shader_ok = not settle_camera.is_position_behind(pavement_center) and pavement.material_override == pavement_shader and bool(pavement_shader.get_shader_parameter("rainy"))
            environment_shader_ok = (await _capture("rain_sidewalk_shader_1280x720", Vector2i(1280, 720))) and environment_shader_ok
            pavement.material_override = pavement_plain
            environment_shader_ok = (await _capture("rain_sidewalk_plain_1280x720", Vector2i(1280, 720))) and environment_shader_ok
            shop.call("_sync_weather_sidewalk", true)
            environment_shader_ok = environment_shader_ok and settle_camera.global_transform.is_equal_approx(pavement_camera)
            var rain_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("rain_sidewalk_shader_1280x720.png")))
            var plain_rain_image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIR.path_join("rain_sidewalk_plain_1280x720.png")))
            var pavement_crop := Rect2i(Vector2i(roundi(pavement_screen.x) - 140, roundi(pavement_screen.y) - 80), Vector2i(280, 160))
            if rain_image == null or plain_rain_image == null or rain_image.is_empty() or plain_rain_image.is_empty() or not Rect2i(Vector2i.ZERO, rain_image.get_size()).encloses(pavement_crop):
                environment_shader_ok = false
            else:
                var pavement_changed: int = 0
                for y in range(pavement_crop.position.y, pavement_crop.end.y):
                    for x in range(pavement_crop.position.x, pavement_crop.end.x):
                        if rain_image.get_pixel(x, y) != plain_rain_image.get_pixel(x, y):
                            pavement_changed += 1
                environment_shader_ok = environment_shader_ok and pavement_changed >= 100
                print("ENVIRONMENT OPENGL QA: rainy pavement changed=%d pass=%s" % [pavement_changed, environment_shader_ok])
        shop.set("day_event_id", previous_weather)
        shop.call("_apply_day_atmosphere")
        settle_camera.rotation = Vector3.ZERO
    if not environment_shader_ok:
        push_error("VISUAL QA FAILED: environment sidewalk shader evidence")
    if not vintage_shader_ok:
        push_error("VISUAL QA FAILED: vintage cloth shader evidence")
    if not metal_shader_ok:
        push_error("VISUAL QA FAILED: static storefront metal shader evidence")
    if not glass_shader_ok:
        push_error("VISUAL QA FAILED: static storefront glass shader evidence")
    if not wood_shader_ok:
        push_error("VISUAL QA FAILED: static shelf wood shader evidence")
    if not price_rail_ok:
        push_error("VISUAL QA FAILED: actual shelf price rail label pixel evidence")
    if not settle_ok:
        push_error("VISUAL QA FAILED: actual stock motion start/rest and crop evidence")
    # Existing render suite temporarily disabled shop processing; keep that
    # deterministic isolation for the final particle pairs as well.
    var particle_pairs_ok: bool = await _capture_final_particle_evidence(shop)
    if not particle_pairs_ok:
        push_error("VISUAL QA FAILED: final particle pairs")
    var cash_flow_ok: bool = await _capture_cash_flow(shop)
    if not cash_flow_ok:
        push_error("VISUAL QA FAILED: actual closed-day cash flow chart")
    var display_stock_ok: bool = await _capture_display_stock(shop)
    if not display_stock_ok:
        push_error("VISUAL QA FAILED: display stock chart")
    var market_ok: bool = await _capture_market(shop)
    if not market_ok:
        push_error("VISUAL QA FAILED: market overview chart")
    var customer_insight_ok: bool = await _capture_customer_insight(shop)
    if not customer_insight_ok:
        push_error("VISUAL QA FAILED: customer insight")
    var memory_day_ok: bool = await _capture_memory_and_day(shop)
    if not memory_day_ok:
        push_error("VISUAL QA FAILED: shopper memory or day overview")
    var world_events_ok: bool = await _capture_world_and_events(shop)
    if not world_events_ok:
        push_error("VISUAL QA FAILED: world or shop events overview")
    var backroom_ok: bool = await _capture_backroom_room(shop)
    if not backroom_ok:
        push_error("VISUAL QA FAILED: stockroom occupancy or reserve catalogue")
    var interior_styles_ok: bool=await _capture_interior_styles(shop)
    if not interior_styles_ok:
        push_error("VISUAL QA FAILED: TR-18 theme/comfort/cancel evidence")
    var restoration_visual_ok: bool=await _capture_restoration_evidence(shop)
    if not restoration_visual_ok:
        push_error("VISUAL QA FAILED: restoration workbench or paired material evidence")
    var material_lighting_ok: bool=await _capture_material_lighting_audit(shop)
    if not material_lighting_ok:
        push_error("VISUAL QA FAILED: material lighting evidence or frame interval collection")
    var architecture_ok: bool=await _capture_retail_architecture_audit(shop)
    if not architecture_ok:
        push_error("VISUAL QA FAILED: retail architecture evidence")
    var ceramic_geometry_ok: bool=await _capture_ceramic_geometry_audit(shop)
    if not ceramic_geometry_ok:
        push_error("VISUAL QA FAILED: ceramic geometry evidence")
    var floor_batch_ok: bool=await _capture_floor_batch_audit(shop)
    var retail_batch_ok: bool = await _capture_retail_fixed_board_audit(shop)
    var inset_batch_ok: bool = await _capture_environment_inset_audit(shop)
    var reserve_batch_ok: bool = await _capture_reserve_structure_audit(shop)
    var packaging_resource_ok: bool = await _capture_packaging_resource_audit(shop)
    var inventory_instance_ok: bool = await _capture_dynamic_inventory_audit(shop)
    var integration_regression_ok: bool = await _capture_inventory_integration_regression(shop)
    var scene_budget_ok: bool = await _capture_scene_budget_profile(shop)
    var desk_exposure_ok: bool = await _capture_desk_exposure_profile(shop)
    var render_cost_ok: bool = await _capture_render_cost_isolation(shop)
    var retail_range_ok: bool = await _capture_retail_range_candidate(shop)
    var atmosphere_cpu_ok: bool = await _capture_atmosphere_cpu_profile(shop)
    var palette_dedup_ok: bool = await _capture_palette_dedup_profile(shop)
    var accessibility_event_ok: bool = await _capture_accessibility_event_profile(shop)
    var runtime_lifecycle_ok: bool = await _capture_runtime_lifecycle_profile(shop)
    var natural_customer_ok: bool = await _capture_natural_customer_profile(shop)
    if not natural_customer_ok:
        push_error("VISUAL QA FAILED: DEV 145 natural customer lifecycle evidence")
    if not runtime_lifecycle_ok:
        push_error("VISUAL QA FAILED: DEV 145 bounded business lifecycle evidence")
    if not accessibility_event_ok:
        push_error("VISUAL QA FAILED: accessibility event state or pixel evidence")
    if not palette_dedup_ok:
        push_error("VISUAL QA FAILED: synchronous palette dedup state or pixel evidence")
    if not atmosphere_cpu_ok:
        push_error("VISUAL QA FAILED: atmosphere CPU profile or exact state/pixel restoration")
    if not retail_range_ok:
        push_error("VISUAL QA FAILED: retail range candidate evidence or restoration")
    if not render_cost_ok:
        push_error("VISUAL QA FAILED: independent render cost isolation")
    if not desk_exposure_ok:
        push_error("VISUAL QA FAILED: paired desk exposure profile")
    if not scene_budget_ok:
        push_error("VISUAL QA FAILED: scene-wide budget profile")
    if not integration_regression_ok:
        push_error("VISUAL QA FAILED: inventory integration performance regression")
    if not inventory_instance_ok:
        push_error("VISUAL QA FAILED: dynamic inventory instance evidence")
    if not packaging_resource_ok:
        push_error("VISUAL QA FAILED: packaging resource evidence")
    if not reserve_batch_ok:
        push_error("VISUAL QA FAILED: reserve rack batching evidence")
    if not inset_batch_ok:
        push_error("VISUAL QA FAILED: environment inset batching evidence")
    if not floor_batch_ok:
        push_error("VISUAL QA FAILED: floor batching matched render evidence")
    shop.set_process(true)
    shop.set_physics_process(true)

    root.remove_child(shop)
    shop.free()
    shop = null
    scene = null
    # Let deferred resource releases settle before the GLES3 renderer shuts down.
    await process_frame
    await process_frame
    if menu_ok and settings_ok and settings_large_ok and help_ok and healthy_ok and privacy_ok and shop_720_ok and shop_1080_ok and desk_focus_ok and desk_all_ok and sorting_ok and sorting_result_ok and day_report_ok and storefront_ok and posters_ok and album_ok and album_large_ok and album_stress_top_ok and album_bottom_ok and responsive_ok and credit_ok and credit_large_ok and upgrade_ok and ambient_ok and motion_ok and notice_motion_ok and fade_ok and semantic_ok and settle_ok and report_transition_ok and price_rail_ok and ledger_transition_ok and opening_ok and wood_shader_ok and glass_shader_ok and metal_shader_ok and vintage_shader_ok and environment_shader_ok and particle_pairs_ok and cash_flow_ok and display_stock_ok and market_ok and customer_insight_ok and memory_day_ok and world_events_ok and backroom_ok and interior_styles_ok and restoration_visual_ok and material_lighting_ok and architecture_ok and ceramic_geometry_ok and floor_batch_ok and retail_batch_ok and inset_batch_ok and reserve_batch_ok and packaging_resource_ok and inventory_instance_ok and integration_regression_ok and scene_budget_ok and desk_exposure_ok and render_cost_ok and retail_range_ok and atmosphere_cpu_ok and palette_dedup_ok and accessibility_event_ok and runtime_lifecycle_ok and natural_customer_ok:
        print("VISUAL QA CAPTURE PASSED: twenty-four accessibility event comparison frames plus thirty-two palette dedup comparison frames plus twenty-four atmosphere CPU comparison frames plus forty representative retail range candidate frames plus sixteen render cost isolation frames plus eight paired desk exposure frames plus fourteen scene profile frames plus four integration performance frames plus ten dynamic inventory frames plus four packaging resource frames plus eight reserve structure batching frames plus four environment inset batching frames plus six retail batching frames plus four floor batching frames plus ten ceramic geometry frames plus two architecture frames plus 16 material lighting frames plus 13 restoration frames plus ten TR-18 theme frames plus 81 existing Godot PNG cases plus four MAT-07 comparison frames including five stockroom and reserve catalogue views and four world and event overview views and two shopper memory and two day overview views and three customer insight views and including two market overview views and including two display stock views and including three cash-flow views and including four normal/comfort particle pairs and including rain sidewalk shader/plain, vintage cloth shader/plain, storefront metal shader/plain, storefront glass shader/plain, shelf wood shader/plain, shop opening, ledger bookmark, shelf price rail on/off, report transition, semantic stock feedback, stock start/rest, album fade, notice slide, button press and ambient on/off, paid-sale halo, display upgrade sweep and five responsive cases (visual review still required)")
        quit(0)
    else:
        push_error("VISUAL QA FAILED: one or more captured frames unavailable")
        quit(1)
