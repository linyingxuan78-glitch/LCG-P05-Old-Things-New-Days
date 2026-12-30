extends SceneTree
## To run after importing assets:
## godot --headless --path . --script res://tests/qa_customer_flow.gd
## QA mode prevents writes to the player's saved game.

func _initialize() -> void:
    call_deferred("_run")

func _assert_true(condition: bool, reason: String, failures: Array[String]) -> void:
    if not condition:
        failures.append(reason)

func _drain_route(shop: Node, max_steps: int = 900) -> Array[String]:
    var visited_phases: Array[String] = []
    for _i in range(max_steps):
        var phase: String = str(shop.get("customer_phase"))
        if not visited_phases.has(phase):
            visited_phases.append(phase)
        if phase == "idle":
            break
        shop.call("_update_customer", 0.10)
    return visited_phases

func _set_up_visitor(shop: Node, index: int, budget: int) -> void:
    shop.call("_spawn_customer")
    shop.set("customer_target", index)
    shop.set("customer_budget", budget)
    shop.call("_route_customer_to_shelf")

# The display plan is live, but browsing never modifies it. Focus the
# same last unit convention as checkout, even if a restock rearranges cells.
func _check_merchandise_focus(shop: Node, failures: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var stock: Array=shop.get("stock")
    stock[0]=1
    stock[9]=2
    stock[18]=3
    shop.call("_refresh_shelf",0)
    var holder: Node3D=(shop.get("product_visuals") as Array)[0]
    var shelf: Node3D=(shop.get("shelves") as Array)[0]
    var before: Dictionary=shop.call("_build_save_payload")
    var rng: RandomNumberGenerator=shop.get("rng")
    var random_state: int=rng.state
    var moved_centres: int=0
    for sku in [0,9,18]:
        var selected: Node3D=null
        for visual in holder.get_children():
            if int(visual.get_meta("stock_sku",-1))==sku:
                selected=visual
        if selected==null:
            failures.append("Merchandise focus fixture missing SKU %d" % sku)
            continue
        var offset: int=int(selected.get_meta("fixture_slot"))
        var cell: Vector3=shop.call("_fixture_cell_layout","tech_bench",offset,false)
        # Independent rendered geometry, not the focus method's metadata.
        var local_bounds: AABB=shop.call("_preview_mesh_bounds",selected,selected.transform)
        var actual_x: float=local_bounds.get_center().x
        if absf(actual_x-cell.x)>0.002:
            moved_centres+=1
        var expected: Vector3=holder.to_global(Vector3(actual_x,cell.y+0.15,0.48))
        var actual: Vector3=shop.call("_customer_merchandise_focus",sku)
        _assert_true(actual.distance_to(expected)<=0.002,"Focus did not select final displayed unit: SKU %d" % sku,failures)
        var labels: Array=(shop.get("retail_slot_labels") as Array)[0]
        var label: Label3D=labels[offset]
        _assert_true(label.visible and int(label.get_meta("stock_sku",-1))==sku and absf(label.position.x-actual_x)<=0.002,"Adaptive focus/price label disagrees with actual geometry: SKU %d" % sku,failures)
    _assert_true(moved_centres>0,"Six-stock adaptive focus fixture never actually moved",failures)
    _assert_true(before==shop.call("_build_save_payload") and rng.state==random_state,"Merchandise focus modified commerce or RNG",failures)
    _set_up_visitor(shop,18,100)
    var actor: Node3D=shop.get("customer")
    var route: Array=shop.get("customer_route")
    var arrival: Vector3=shop.call("_customer_shelf_arrival",0)
    _assert_true(not route.is_empty() and (route.back() as Vector3).is_equal_approx(arrival),"Merchandise focus changed safe arrival route",failures)
    actor.position=arrival
    shop.set("customer_phase","face_shelf")
    # Restock/rearrange during the facing phase; no stale Node reference.
    stock[0]=0
    shop.call("_refresh_shelf",0)
    var focus: Vector3=shop.call("_customer_merchandise_focus",18)
    var balance: int=int(shop.get("cash"))
    for step in range(100):
        if shop.get("customer_phase")=="browse":
            break
        shop.call("_update_customer",0.016)
    var direction: Vector3=focus-actor.position
    direction.y=0.0
    _assert_true(shop.get("customer_phase")=="browse" and (-actor.global_transform.basis.z).dot(direction.normalized())>0.99,"Shopper did not face current merchandise cell",failures)
    _assert_true(actor.position.is_equal_approx(arrival) and int(shop.get("cash"))==balance and int(shop.get("total_sales"))==0,"Facing merchandise moved shopper or settled sale",failures)
    # During browse, the last keyboard moves from column 2 to column 1.
    stock[18]=2
    shop.call("_refresh_shelf",18)
    var moved_focus: Vector3=shop.call("_customer_merchandise_focus",18)
    var browse_wait: float=float(shop.get("customer_wait"))
    var browse_state: Dictionary=shop.call("_build_save_payload")
    var browse_rng: int=rng.state
    _assert_true(absf(moved_focus.x-focus.x)>0.1,"Browse fixture did not move target column",failures)
    shop.call("_update_customer",0.001)
    _assert_true(shop.get("customer_phase")=="browse" and is_equal_approx(float(shop.get("customer_wait")),browse_wait),"Browse timer consumed during turn",failures)
    for step in range(100):
        if float(shop.get("customer_wait"))<browse_wait:
            break
        shop.call("_update_customer",0.016)
    var browse_direction: Vector3=moved_focus-actor.position
    browse_direction.y=0.0
    _assert_true((-actor.global_transform.basis.z).dot(browse_direction.normalized())>0.99 and float(shop.get("customer_wait"))<browse_wait,"Browse did not resume aligned gesture",failures)
    _assert_true(actor.position.is_equal_approx(arrival) and browse_state==shop.call("_build_save_payload") and rng.state==browse_rng,"Browse reorientation mutated economy or RNG",failures)
    # During pickup, remove a group and leave one keyboard in column 0.
    shop.call("_begin_customer_pickup")
    stock[9]=0
    stock[18]=1
    shop.call("_refresh_shelf",18)
    var pickup_focus: Vector3=shop.call("_customer_merchandise_focus",18)
    var pickup_wait: float=float(shop.get("customer_wait"))
    var pickup_state: Dictionary=shop.call("_build_save_payload")
    _assert_true(absf(pickup_focus.x-moved_focus.x)>0.1,"Pickup fixture did not move target column",failures)
    shop.call("_update_customer",0.001)
    _assert_true(shop.get("customer_phase")=="pickup" and is_equal_approx(float(shop.get("customer_wait")),pickup_wait) and not actor.has_node("CheckoutBasket"),"Pickup proceeded before alignment",failures)
    for step in range(100):
        if shop.get("customer_phase")=="checkout":
            break
        shop.call("_update_customer",0.016)
    var basket: Node3D=actor.get_node_or_null("CheckoutBasket") as Node3D
    _assert_true(shop.get("customer_phase")=="checkout" and basket!=null and int(basket.get_meta("preview_product",-1))==18 and int(basket.get_meta("preview_ordinal",-1))==0,"Aligned pickup did not hand off correct unpaid preview",failures)
    # Checkout intentionally records one readable notice in the save.
    # Compare the entire expected payload, including that exact append.
    var expected_notices: Array=pickup_state["notice_history"]
    var checkout_notice: String="Shopper is heading to the checkout counter."
    if expected_notices.is_empty() or expected_notices.back()!=checkout_notice:
        expected_notices.append(checkout_notice)
        if expected_notices.size()>50:
            expected_notices.pop_front()
    var actual_pickup_state: Dictionary=shop.call("_build_save_payload")
    var changed_fields: Array[String]=[]
    for key in pickup_state:
        if pickup_state[key]!=actual_pickup_state.get(key):
            changed_fields.append(str(key))
    _assert_true(actor.position.is_equal_approx(arrival) and pickup_state==actual_pickup_state and rng.state==browse_rng,"Pickup handoff changed unexpected fields: "+str(changed_fields),failures)
    stock[18]=0
    shop.call("_refresh_shelf",18)
    var unavailable: Vector3=shop.call("_customer_merchandise_focus",18)
    _assert_true(unavailable.is_equal_approx(shelf.global_position),"Unavailable SKU did not fall back to shelf center",failures)
    var invalid: Vector3=shop.call("_customer_merchandise_focus",-1)
    _assert_true(invalid.is_equal_approx(actor.position),"Invalid focus target did not safely fall back",failures)
    shop.call("_new_game")
    print("MERCHANDISE FOCUS QA: live cells, last unit, safe route, read-only facing and unavailable fallback")

func _check_visit_outcomes(shop: Node, failures: Array[String]) -> void:
    var scenarios: Array[String]=["out_of_stock","selection_missing","supplier_minimum","over_budget","declined","sold"]
    var captions: Array[String]=[]
    for scenario in scenarios:
        shop.call("_new_game")
        shop.set("tutorial_active",false)
        _set_up_visitor(shop,0,1000)
        var actor: Node3D=shop.get("customer")
        _assert_true(not actor.has_meta("visit_outcome"),"New visitor inherited previous outcome",failures)
        var stock: Array=shop.get("stock")
        stock[0]=1
        shop.call("_refresh_shelf",0)
        actor.position=shop.call("_customer_shelf_arrival",0)
        shop.call("_route_customer_to_checkout")
        match scenario:
            "out_of_stock":
                stock[0]=0
            "selection_missing":
                var basket: Node3D=actor.get_node_or_null("CheckoutBasket") as Node3D
                if basket!=null:
                    basket.remove_meta("preview_condition")
            "supplier_minimum":
                var consignment: Array=shop.get("consignment_stock")
                consignment[0]=1
                shop.set("customer_agreed_price",1)
            "over_budget":
                shop.set("customer_budget",0)
        var before: Dictionary=shop.call("_build_save_payload")
        var active_insight: Dictionary=shop.call("_customer_insight_snapshot")
        if scenario=="selection_missing":
            _assert_true(active_insight.get("condition")=="Selected item is no longer available." and not active_insight.has("price"),"Active insight advertised unavailable selection",failures)
        elif scenario=="supplier_minimum":
            _assert_true(active_insight.get("condition")=="Price is below supplier settlement minimum.","Active insight hid supplier settlement failure",failures)
        shop.set("customer_phase","pay")
        shop.call("_complete_sale",scenario!="declined")
        shop.set("customer_phase","paid_reaction")
        var caption: Label3D=shop.get("shopper_speech")
        var reaction: String=caption.text
        var after: Dictionary=shop.call("_build_save_payload")
        var outcome: Dictionary=shop.call("_customer_insight_snapshot")
        _assert_true(str(actor.get_meta("visit_outcome",""))==scenario and outcome.get("condition")==actor.get_meta("visit_outcome_text",""),"Visit outcome mismatch: "+scenario,failures)
        _assert_true(not reaction in captions,"Distinct outcome reused caption: "+scenario,failures)
        captions.append(reaction)
        if scenario=="sold":
            _assert_true(actor.has_node("PurchasedParcel") and int(after["total_sales"])==int(before["total_sales"])+1,"Successful outcome did not settle sale",failures)
        else:
            for key in ["cash","stock","total_sales","total_revenue","day_revenue","day_cost","condition_shelf","textile_stock_variants","consignment_stock"]:
                _assert_true(after[key]==before[key],"Refusal modified "+key+": "+scenario,failures)
            _assert_true(not actor.has_node("PurchasedParcel"),"Refusal created paid parcel",failures)
            _assert_true(int(after["day_no_stock"])==int(before["day_no_stock"])+(1 if scenario=="out_of_stock" else 0),"Refusal changed shortage classification",failures)
            _assert_true(int(after["day_over_budget"])==int(before["day_over_budget"])+(1 if scenario=="over_budget" else 0),"Refusal changed budget classification",failures)
        _assert_true(not after.has("visit_outcome") and not after.has("visit_outcome_text"),"Transient visit outcome leaked into save schema",failures)
        actor.position=shop.get("customer_checkout")
        shop.call("_route_customer_to_exit")
        var exit_insight: Dictionary=shop.call("_customer_insight_snapshot")
        _assert_true(caption.text==reaction and exit_insight.get("condition")==outcome.get("condition"),"Exit replaced actual reaction: "+scenario,failures)
        shop.call("_dismiss_customer")
    shop.call("_new_game")
    print("VISIT OUTCOME QA: distinct reactions, actual insight, refusal ledger protection and exit continuity")

# Full-scene regression: condition diversity, budget, actual shelf target,
# spoken quote, locked basket, paid reserve and the player's next decision.
func _check_fun_integration(shop: Node, failures: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var stock: Array=shop.get("stock")
    var prices: Array=shop.get("prices")
    stock[0]=2
    prices[0]=18
    shop.set("condition_shelf",{"0":[3,5]})
    shop.call("_refresh_shelf",0)
    _set_up_visitor(shop,0,18)
    var actor: Node3D=shop.get("customer")
    var before: Dictionary=shop.call("_build_save_payload")
    _assert_true(bool(shop.call("_requested_item_available")),"Mixed-condition budget should allow the original",failures)
    _assert_true("16 dollars" in str(shop.call("_customer_request_summary")),"Spoken request omitted actual affordable unit price",failures)
    var holder: Node3D=(shop.get("product_visuals") as Array)[0]
    var cheap: Node3D=null
    for visual in holder.get_children():
        if int(visual.get_meta("stock_sku",-1))==0 and int(visual.get_meta("condition_record",-1))==3:
            cheap=visual
            break
    if cheap!=null:
        var offset: int=int(cheap.get_meta("fixture_slot",-1))
        var cell: Vector3=shop.call("_fixture_cell_layout","tech_bench",offset,false)
        var expected: Vector3=holder.to_global(Vector3(float(cheap.get_meta("fixture_display_x",cell.x)),cell.y+0.15,0.48))
        _assert_true((shop.call("_customer_merchandise_focus",0) as Vector3).distance_to(expected)<0.002,"Customer did not face affordable unit",failures)
    else:
        failures.append("Mixed-grade physical fixture missing")
    _assert_true(before==shop.call("_build_save_payload"),"Budget browsing mutated commerce",failures)
    shop.call("_route_customer_to_checkout")
    var basket: Node3D=actor.get_node_or_null("CheckoutBasket") as Node3D
    _assert_true(basket!=null and int(basket.get_meta("preview_ordinal",-1))==0 and int(basket.get_meta("preview_condition",-1))==3 and int(basket.get_meta("preview_asking_price",-1))==16,"Basket did not retain affordable physical unit",failures)
    var quote: Dictionary=shop.call("_checkout_assessment")
    _assert_true(quote.get("status")=="ready" and quote.get("price")==16,"Checkout disagrees with budget-aware quote",failures)
    var cash_before: int=shop.get("cash")
    shop.set("customer_phase","pay")
    shop.set("qa_force_save_failure",true)
    _assert_true(not bool(shop.call("_complete_sale")) and stock[0]==2 and int(shop.get("cash"))==cash_before and actor.get_node_or_null("CheckoutBasket")==basket and shop.call("_community_purchase_memory")=="","Failed checkout leaked payment, basket or buyer memory",failures)
    shop.set("qa_force_save_failure",false)
    shop.call("_complete_sale")
    shop.call("_complete_sale")
    _assert_true("Retro Radio" in str(shop.call("_community_purchase_memory")) and int(shop.get("total_sales"))==1,"Retry must create exactly one purchase memory",failures)
    var remaining: Dictionary=shop.get("condition_shelf")
    _assert_true(stock[0]==1 and remaining.get("0")==[5] and int(shop.get("cash"))==cash_before+16,"Actual settlement must remove affordable unit and retain premium unit",failures)
    shop.call("_dismiss_customer")
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var reserve: Array=shop.get("backroom_stock")
    reserve[0]=1
    shop.set("condition_reserve",{"0":[4]})
    shop.set("cash",0)
    _set_up_visitor(shop,0,30)
    shop.call("_start_customer_help")
    _assert_true(bool(shop.call("_can_recover_customer_request")) and "refill" in str(shop.call("_customer_help_recovery_hint")).to_lower(),"Paid reserve should help without new spending",failures)
    shop.call("_toggle_desk")
    shop.call("_jump_to_customer_request")
    _assert_true(bool(shop.get("desk_backroom_mode")),"Find Item did not navigate to paid reserve",failures)
    shop.call("_desk_stock_action",0)
    _assert_true(int((shop.get("stock") as Array)[0])==1 and reserve[0]==0 and int(shop.get("cash"))==0,"Refill charged twice or moved wrong stock",failures)
    shop.call("_jump_to_customer_request")
    _assert_true(not bool(shop.get("desk_backroom_mode")) and bool(shop.call("_requested_item_available")),"Back to Help lost the recovered original",failures)
    shop.call("_assist_from_desk")
    _assert_true(bool(shop.get("customer_helped_this_visit")),"Successful paid reserve recovery did not preserve help outcome",failures)
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("day_product_demand",{"0":{"missing":2},"1":{"expensive":1}})
    _assert_true("Retro Radio" in str(shop.call("_day_coaching_tip",2,1,0)),"Report did not name observed missing item",failures)
    _assert_true(str(shop.call("_day_coaching_tip",0,0,0)).is_empty(),"Report invented an issue",failures)
    _assert_true("Old Book Set" in str(shop.call("_day_coaching_tip",1,0,0,{"1":{"missing":1}})),"Yesterday's advice used today's misses",failures)
    var last_items: Array=shop.get("customer_last_purchase")
    var counts: Array=shop.get("customer_purchase_counts")
    last_items[0]=1
    counts[0]=1
    var project_before: Dictionary=shop.call("_build_save_payload")
    shop.call("_refresh_ledger_memory")
    _assert_true(shop.call("_home_project_lead",0)==2 and "Possible next find: Table Lamp" in (shop.get("ledger_text") as Label).text,"Book purchase did not produce a lamp lead",failures)
    _assert_true("Possible interest" in str(shop.call("_project_interest",2)) and "No order placed" in str(shop.call("_desk_catalogue_readout")),"Uncertain lead missing from accessible catalogue",failures)
    _assert_true(project_before==shop.call("_build_save_payload"),"Looking at a lead modified the shop",failures)
    shop.set("total_sales",40)
    for prior in range(27):
        last_items[0]=prior
        var pair: Array=[]
        for stage in [1,2]:
            counts[0]=stage
            var next_item: int=shop.call("_home_project_lead",0)
            _assert_true(next_item>=0 and next_item<27 and next_item!=prior and not next_item in pair and not str(shop.call("_project_line",prior,next_item)).is_empty(),"Missing follow-up for %d at %d" % [prior,stage],failures)
            pair.append(next_item)
    shop.call("_new_game")
    print("FUN INTEGRATION QA: budget-aware assortment, physical checkout, paid reserve help and evidence-led coaching")

func _run() -> void:
    var packed: PackedScene = load("res://main.tscn") as PackedScene
    if packed == null:
        push_error("QA CUSTOMER FAILED: main scene missing")
        quit(1)
        return
    var shop: Node = packed.instantiate()
    shop.set("qa_mode", true) # Protect local player settings and saves before _ready().
    root.add_child(shop)
    await process_frame
    shop.set("qa_mode", true)
    var failures: Array[String] = []
    _check_merchandise_focus(shop,failures)
    _check_visit_outcomes(shop,failures)
    _check_fun_integration(shop,failures)

    # Route motion uses actual elapsed time, including the last few centimetres.
    shop.call("_new_game")
    shop.call("_spawn_customer")
    var route_actor: Node3D = shop.get("customer")
    var route_points: Array = shop.get("customer_route")
    route_points.clear()
    route_actor.position = Vector3.ZERO
    route_actor.rotation.y = 0.0
    route_points.append(Vector3(0, 0, -0.10))
    shop.set("customer_waypoint", 0)
    _assert_true(not bool(shop.call("_walk_customer", 0.0)) and route_actor.position == Vector3.ZERO, "Zero-time update moved shopper", failures)
    var close_arrival: bool = bool(shop.call("_walk_customer", 0.016))
    _assert_true(not close_arrival and route_actor.position.distance_to(Vector3.ZERO) <= 1.65 * 0.016 + 0.0001, "Near-waypoint travel exceeded frame budget", failures)
    for frame_index in range(10):
        if bool(shop.call("_walk_customer", 0.016)):
            break
    _assert_true(route_actor.position.is_equal_approx(Vector3(0, 0, -0.10)), "Short route failed to reach exact target", failures)
    route_points.clear()
    route_points.append(Vector3(0, 0, 0.5))
    shop.set("customer_waypoint", 0)
    route_actor.rotation.y = 0.0
    var corner_start: Vector3 = route_actor.position
    shop.call("_walk_customer", 0.016)
    _assert_true(route_actor.position.is_equal_approx(corner_start) and absf(route_actor.rotation.y) > 0.01, "Sharp turn moved before facing next aisle", failures)
    for frame_index in range(120):
        var frame_start: Vector3 = route_actor.position
        var arrived: bool = bool(shop.call("_walk_customer", 0.016))
        _assert_true(route_actor.position.distance_to(frame_start) <= 1.65 * 0.016 + 0.0001, "Turn route exceeded frame travel budget", failures)
        if arrived:
            break
    _assert_true(route_actor.position.is_equal_approx(Vector3(0, 0, 0.5)), "Shopper stalled after sharp turn", failures)
    _assert_true(int(shop.get("cash")) == 80 and int(shop.get("total_sales")) == 0, "Route-only movement changed commerce", failures)
    shop.call("_dismiss_customer")

    # Milestone classification is deterministic and uses post-payment counts.
    _assert_true(shop.call("_sale_progress_cue", 1, 1, 3, false) == "achievement", "First paid sale needs progress feedback", failures)
    _assert_true(shop.call("_sale_progress_cue", 5, 3, 3, true) == "achievement", "Coincident milestones must resolve to one achievement", failures)
    _assert_true(shop.call("_sale_progress_cue", 9, 3, 3, false) == "notification", "Daily target crossing needs distinct feedback", failures)
    _assert_true(shop.call("_sale_progress_cue", 10, 4, 3, false) == "", "Sales beyond target must not repeat progress feedback", failures)
    _assert_true(shop.call("_sale_progress_cue", 11, 1, 3, true) == "achievement", "New neighbour note needs progress feedback", failures)

    # Happy path: a sale must happen at checkout rather than on the shelf.
    shop.call("_new_game")
    var progress_master: float = float(shop.get("master_volume"))
    var progress_ui: float = float(shop.get("ui_volume"))
    shop.set("master_volume", 1.0)
    shop.set("ui_volume", 1.0)
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    _set_up_visitor(shop, 0, 100)
    var progress_history: Array = shop.get("qa_cue_history")
    var achievement_count: int = progress_history.count("achievement")
    _assert_true(int(shop.get("total_sales")) == 0, "Progress fixture already settled a sale", failures)
    shop.call("_refresh_ui")
    _assert_true(progress_history.count("achievement") == achievement_count, "Browsing or UI refresh emitted progress before payment", failures)
    var phases: Array[String] = _drain_route(shop)
    _assert_true(phases.has("enter"), "Missing walk-in state", failures)
    _assert_true(phases.has("face_shelf"), "Missing shelf-facing state", failures)
    _assert_true(phases.has("browse"), "Missing shelf browse state", failures)
    _assert_true(phases.has("checkout"), "Missing travel-to-checkout state", failures)
    _assert_true(phases.has("face_checkout"), "Missing counter-facing state", failures)
    _assert_true(phases.has("pay"), "Missing checkout payment state", failures)
    _assert_true(phases.has("exit"), "Missing leave-shop state", failures)
    _assert_true(shop.get("customer_phase") == "idle", "Shopper did not leave", failures)
    _assert_true(int(shop.get("total_sales")) == 1, "Paid sale missing", failures)
    _assert_true(int(shop.get("cash")) == 91, "Expected $80-$7+$18=$91", failures)
    _assert_true(progress_history.count("achievement") == achievement_count + 1, "First completed checkout must emit exactly one achievement cue", failures)
    shop.call("_refresh_ui")
    _assert_true(progress_history.count("achievement") == achievement_count + 1, "UI refresh replayed an already-earned milestone", failures)
    shop.set("ui_volume", 0.0)
    shop.call("_play_sale", "achievement")
    _assert_true(progress_history.count("achievement") == achievement_count + 1, "UI mute failed to suppress milestone cue", failures)
    shop.set("ui_volume", progress_ui)
    shop.set("master_volume", progress_master)

    # A missing imported gesture must not leave the last walking clip active.
    # Use an isolated animation library, independent of the six shipped models.
    shop.call("_new_game")
    shop.call("_spawn_customer")
    var fallback_actor: Node3D = shop.get("customer")
    var fallback_player := AnimationPlayer.new()
    fallback_actor.add_child(fallback_player)
    var fallback_library := AnimationLibrary.new()
    fallback_library.add_animation("walk", Animation.new())
    fallback_library.add_animation("idle", Animation.new())
    fallback_player.add_animation_library("", fallback_library)
    shop.set("customer_animation_player", fallback_player)
    shop.set("customer_animation_state", "")
    shop.call("_play_customer_animation", "walk")
    _assert_true(fallback_player.current_animation == "walk", "Fallback fixture did not start walking", failures)
    shop.call("_play_customer_animation", "interact-left")
    _assert_true(fallback_player.current_animation == "idle" and str(shop.get("customer_animation_state")) == "idle", "Missing gesture left stale walking animation", failures)
    # Use a separate player with no idle clip. Removing a clip from a live
    # blend would itself cause engine errors, unrelated to missing imports.
    fallback_player.stop()
    var walk_only_player := AnimationPlayer.new()
    fallback_actor.add_child(walk_only_player)
    var walk_only_library := AnimationLibrary.new()
    walk_only_library.add_animation("walk", Animation.new())
    walk_only_player.add_animation_library("", walk_only_library)
    shop.set("customer_animation_player", walk_only_player)
    shop.set("customer_animation_state", "")
    shop.call("_play_customer_animation", "walk")
    _assert_true(walk_only_player.is_playing(), "Walk-only fixture did not start walking", failures)
    shop.call("_play_customer_animation", "interact-left")
    _assert_true(not walk_only_player.is_playing() and str(shop.get("customer_animation_state")).is_empty(), "Missing idle fallback did not stop stale clip", failures)

    # Validate real world orientation when each interaction starts.
    shop.call("_new_game")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    _set_up_visitor(shop, 0, 100)
    var actor: Node3D = shop.get("customer")
    var shelf_faced: bool = false
    var counter_faced: bool = false
    var saw_checkout_basket: bool = false
    var saw_placement: bool = false
    shop.set("reduced_motion", false)
    for _step in range(900):
        var phase: String = str(shop.get("customer_phase"))
        if phase == "browse" and not shelf_faced:
            var target: Vector3 = shop.call("_customer_merchandise_focus",0)
            var direction: Vector3 = target - actor.global_position
            direction.y = 0.0
            shelf_faced = (-actor.global_transform.basis.z).dot(direction.normalized()) > 0.99
        if phase == "checkout" and not saw_checkout_basket:
            var basket: Node3D = actor.get_node_or_null("CheckoutBasket")
            saw_checkout_basket = basket != null and int(basket.get_meta("preview_product", -1)) == 0 and basket.has_node("SelectedItemPreview")
            _assert_true(not actor.has_node("PurchasedParcel") and int(shop.get("cash")) == 73 and int((shop.get("stock") as Array)[0]) == 1, "Unpaid basket changed inventory or cash", failures)
            _assert_true(basket != null and not basket.top_level and not basket.has_meta("on_counter"), "Walking basket must follow shopper", failures)
            shop.call("_show_checkout_basket")
            var basket_count: int = 0
            for child in actor.get_children():
                if child.name == "CheckoutBasket":
                    basket_count += 1
            _assert_true(basket_count == 1, "Checkout preview duplicated", failures)
        if phase == "place_basket" and not saw_placement:
            var moving_basket: Node3D = actor.get_node_or_null("CheckoutBasket")
            if moving_basket != null:
                var start: Vector3 = moving_basket.global_position
                shop.call("_update_customer", 0.10)
                saw_placement = moving_basket.global_position.y > start.y and absf(moving_basket.global_position.x - start.x) < 0.001 and absf(moving_basket.global_position.z - start.z) < 0.001
                _assert_true(not moving_basket.has_meta("on_counter") and int(shop.get("total_sales")) == 0 and int(shop.get("cash")) == 73, "Basket placement charged before payment", failures)
                var frozen: Transform3D = moving_basket.global_transform
                shop.call("_toggle_desk")
                shop.call("_process", 1.0)
                _assert_true(moving_basket.global_transform.is_equal_approx(frozen) and str(shop.get("customer_phase")) == "place_basket", "Basket moved behind shop desk", failures)
                shop.call("_toggle_desk")
        if phase == "pay":
            var direction: Vector3 = Vector3(4.0, 0.0, 5.3) - actor.position
            direction.y = 0.0
            counter_faced = (-actor.transform.basis.z).dot(direction.normalized()) > 0.99
            _assert_true(int(shop.get("total_sales")) == 0, "Facing register must not settle sale", failures)
            var payment_caption: Label3D = shop.get("shopper_speech")
            _assert_true(payment_caption != null and payment_caption.text == "Ready to pay: $18.", "Checkout caption must show the actual asking price", failures)
            var counter_basket: Node3D = actor.get_node_or_null("CheckoutBasket")
            _assert_true(counter_basket != null and counter_basket.top_level and bool(counter_basket.get_meta("on_counter", false)), "Payment did not place unpaid basket on counter", failures)
            if counter_basket != null:
                var placed_bounds: AABB = shop.call("_preview_mesh_bounds", counter_basket, counter_basket.global_transform)
                _assert_true(absf(placed_bounds.position.y - 1.445) < 0.002, "Basket base must rest on countertop", failures)
                _assert_true(placed_bounds.position.x >= 2.335 and placed_bounds.end.x <= 5.665 and placed_bounds.position.z >= 4.62 and placed_bounds.end.z <= 5.98, "Basket extends beyond countertop", failures)
            _assert_true(int(shop.get("cash")) == 73 and int((shop.get("stock") as Array)[0]) == 1, "Placing basket settled payment early", failures)
            break
        shop.call("_update_customer", 0.10)
    _assert_true(shelf_faced, "Browse gesture did not face the shelf", failures)
    _assert_true(counter_faced, "Payment gesture did not face the counter", failures)
    _assert_true(saw_checkout_basket, "Checkout did not show selected merchandise", failures)
    _assert_true(saw_placement, "Basket did not lift before reaching the counter", failures)
    shop.call("_update_customer", 1.0)
    _assert_true(not actor.has_node("CheckoutBasket") and actor.has_node("PurchasedParcel"), "Successful payment did not exchange preview for parcel", failures)
    var paid_parcel: Node3D = actor.get_node_or_null("PurchasedParcel")
    if paid_parcel != null:
        _assert_true(paid_parcel.top_level and paid_parcel.has_meta("handoff_start"), "Paid parcel did not start on counter", failures)
        var parcel_start: Vector3 = paid_parcel.global_position
        _assert_true(absf(parcel_start.y - 1.590) < 0.002 and int(shop.get("cash")) == 91 and int(shop.get("total_sales")) == 1, "Parcel started before payment or at wrong counter height", failures)
        shop.call("_update_customer", 0.08)
        _assert_true(paid_parcel.global_position.y > parcel_start.y, "Parcel did not lift clear of countertop", failures)
        var frozen_parcel: Transform3D = paid_parcel.global_transform
        shop.call("_toggle_desk")
        shop.call("_process", 1.0)
        _assert_true(paid_parcel.global_transform.is_equal_approx(frozen_parcel), "Paid parcel moved behind shop desk", failures)
        shop.call("_toggle_desk")
        shop.call("_update_customer", 0.42)
        _assert_true(not paid_parcel.top_level and not paid_parcel.has_meta("handoff_start") and paid_parcel.position.is_equal_approx(Vector3(0.38, 0.90, -0.30)), "Paid parcel failed to attach to shopper", failures)
        _assert_true(int(shop.get("cash")) == 91 and int(shop.get("total_sales")) == 1, "Parcel animation repeated payment", failures)
    _drain_route(shop)
    _assert_true(int(shop.get("total_sales")) == 1, "Facing transitions changed settlement", failures)

    # Reduced motion skips the optional basket movement, but never payment.
    shop.call("_new_game")
    shop.set("reduced_motion", true)
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    _set_up_visitor(shop, 0, 100)
    var calm_phases: Array[String] = []
    for _step in range(900):
        var calm_phase: String = str(shop.get("customer_phase"))
        if calm_phase not in calm_phases:
            calm_phases.append(calm_phase)
        if calm_phase == "pay":
            break
        shop.call("_update_customer", 0.10)
    _assert_true("pay" in calm_phases and "place_basket" not in calm_phases and int(shop.get("total_sales")) == 0, "Reduced motion did not skip placement safely", failures)
    shop.call("_update_customer", 1.0)
    var calm_actor: Node3D = shop.get("customer")
    var calm_parcel: Node3D = calm_actor.get_node_or_null("PurchasedParcel")
    _assert_true(calm_parcel != null and not calm_parcel.top_level and not calm_parcel.has_meta("handoff_start") and calm_parcel.position.is_equal_approx(Vector3(0.38, 0.90, -0.30)), "Reduced motion did not skip paid parcel handoff", failures)
    _drain_route(shop)
    _assert_true(int(shop.get("total_sales")) == 1, "Reduced motion altered payment", failures)
    shop.set("reduced_motion", false)

    # The real customer clock cannot spawn another visitor in the same frame
    # as departure, even if the original interval expired while browsing.
    shop.call("_new_game")
    _set_up_visitor(shop, 0, 100)
    shop.set("customer_timer", 0.0)
    var gap: float = float(shop.get("customer_departure_gap"))
    _assert_true(gap > 0.0, "Spawn did not establish a departure gap", failures)
    var visitor_count: int = int(shop.get("day_visitors"))
    _drain_route(shop)
    _assert_true(float(shop.get("customer_timer")) >= gap, "Departure failed to restore minimum interval", failures)
    shop.call("_advance_customer_flow", gap * 0.5)
    _assert_true(str(shop.get("customer_phase")) == "idle" and int(shop.get("day_visitors")) == visitor_count, "New visitor arrived during departure gap", failures)
    shop.call("_advance_customer_flow", gap)
    _assert_true(str(shop.get("customer_phase")) == "enter" and int(shop.get("day_visitors")) == visitor_count + 1, "Next visitor did not arrive after gap", failures)
    shop.call("_finish_day")
    shop.call("_close_report")
    _assert_true(is_equal_approx(float(shop.get("customer_timer")), 4.0), "New day inherited previous visitor timer", failures)

    # Restore the original sale setup for the keepsake/repeat-sale checks.
    shop.call("_new_game")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    _set_up_visitor(shop, 0, 100)
    _drain_route(shop)
    # A real successful checkout unlocks exactly one keepsake and creates a parcel.
    _assert_true((shop.get("discovered_keepsakes") as Array).has(0), "First sale must discover its actual product", failures)
    _assert_true((shop.get("discovered_keepsakes") as Array).size() == 1, "First sale must discover exactly one product", failures)
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    _set_up_visitor(shop, 0, 100)
    var buyer: int = int(shop.get("last_customer_appearance"))
    var count_before: int = int((shop.get("customer_purchase_counts") as Array)[buyer])
    for _step in range(900):
        shop.call("_update_customer", 0.10)
        if str(shop.get("customer_phase")) == "paid_reaction":
            break
    var shopper: Node = shop.get("customer") as Node
    _assert_true(shopper != null and shopper.has_node("PurchasedParcel"), "Successful checkout must show one parcel", failures)
    var receipt: Label3D = shop.get("shopper_reaction")
    _assert_true(receipt != null and receipt.text == "+$18", "World receipt must match actual cash credit", failures)
    _assert_true(int((shop.get("customer_purchase_counts") as Array)[buyer]) == count_before + 1, "Purchase count must increment once", failures)
    _assert_true((shop.get("discovered_keepsakes") as Array).size() == 1, "Repeat sale must not duplicate collection", failures)
    _drain_route(shop)
    _assert_true(int(shop.get("total_sales")) == 2, "Departure must not repeat sale", failures)
    shop.call("_open_ledger")
    shop.call("_toggle_keepsake_album")
    var album: Label = shop.get("keepsake_album_caption") as Label
    _assert_true(album.visible and album.text.contains("1 / 27 discovered"), "Album must display real discovery count", failures)
    var ledger_heading: Label = shop.get("ledger_heading")
    var album_prev: Button = shop.get("keepsake_album_prev")
    var album_next: Button = shop.get("keepsake_album_next")
    var album_scroll: ScrollContainer = shop.get("keepsake_album_scroll")
    _assert_true(ledger_heading.text == "OLD THINGS ALBUM", "Album heading must match visible page", failures)
    _assert_true(album_prev.tooltip_text.is_empty() and album_next.tooltip_text.is_empty() and album_scroll.tooltip_text.is_empty(), "Album must not overlay its story with hover tooltips", failures)
    var album_names: Array[String] = ["Sam", "Mina", "Nora", "June", "Lina", "Alex"]
    _assert_true(album.text.contains("Latest find for:") and album.text.contains(album_names[buyer]), "Album must remember the actual completed buyer", failures)
    var album_before: Dictionary = shop.call("_build_save_payload")
    shop.call("_refresh_keepsake_album")
    _assert_true((shop.call("_build_save_payload") as Dictionary) == album_before, "Reading album changed progress", failures)
    var remembered_buyers: Array = shop.get("customer_last_purchase")
    var remembered_help: Array = shop.get("customer_last_purchase_helped")
    var saved_buyers: Array = remembered_buyers.duplicate()
    var saved_help: Array = remembered_help.duplicate()
    var saved_album_font: int = int(shop.get("font_mode"))
    var saved_album_large: bool = bool(shop.get("large_text"))
    # Worst-case caption: all six shoppers recently bought this product with help.
    for person in range(album_names.size()):
        remembered_buyers[person] = 0
        remembered_help[person] = true
    for font_index in range(2):
        shop.set("font_mode", font_index)
        for enlarged in [false, true]:
            shop.set("large_text", enlarged)
            shop.call("_apply_accessibility")
            shop.call("_refresh_keepsake_album")
            await process_frame
            _assert_true(album.text.contains("Latest find for: Sam, Mina, Nora, June, Lina, Alex") and album.text.contains("You helped: Sam, Mina, Nora, June, Lina, Alex"), "Album omitted remembered recipients or assistance", failures)
            await process_frame
            var footer: Button = shop.get("keepsake_album_prev")
            var reading_area: ScrollContainer = shop.get("keepsake_album_scroll")
            _assert_true(reading_area != null and reading_area.is_visible_in_tree() and reading_area.clip_contents and album.get_parent() == reading_area, "Album needs a visible clipped reading area", failures)
            if reading_area != null:
                _assert_true(reading_area.position.y + reading_area.size.y <= footer.position.y, "Album reading area overlaps navigation at accessible font size", failures)
                _assert_true(reading_area.focus_mode == Control.FOCUS_ALL and reading_area.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "Album reading area is not keyboard/controller focusable", failures)
                var scroll_bar: VScrollBar = reading_area.get_v_scroll_bar()
                _assert_true(album.size.y + 1.0 >= album.get_combined_minimum_size().y, "Album content was truncated", failures)
                _assert_true(scroll_bar.max_value + 1.0 >= album.size.y, "Album scrollbar cannot reach all content", failures)
                if scroll_bar.max_value > scroll_bar.page + 1.0:
                    reading_area.scroll_vertical = ceili(scroll_bar.max_value - scroll_bar.page)
                    await process_frame
                    _assert_true(reading_area.scroll_vertical > 0 and reading_area.scroll_vertical + scroll_bar.page + 2.0 >= album.size.y, "Bottom of album story cannot be reached", failures)
                reading_area.scroll_vertical = 0
    remembered_buyers[buyer] = 1
    shop.call("_refresh_keepsake_album")
    _assert_true(not str(shop.call("_keepsake_recipient_line", 0)).contains(album_names[buyer]), "Album invented outdated last purchase", failures)
    _assert_true(str(shop.call("_keepsake_recipient_line", 1)).is_empty(), "Undiscovered story must not reveal recipients", failures)
    for person in range(album_names.size()):
        remembered_buyers[person] = saved_buyers[person]
        remembered_help[person] = saved_help[person]
    shop.set("font_mode", saved_album_font)
    shop.set("large_text", saved_album_large)
    shop.call("_apply_accessibility")
    shop.call("_refresh_keepsake_album")
    shop.call("_turn_keepsake_page", 1)
    _assert_true(album.text.contains("Story undiscovered"), "Unsold item story must remain locked", failures)
    _assert_true(album_prev.tooltip_text.is_empty() and album_next.tooltip_text.is_empty(), "Page turn restored an obstructive tooltip", failures)
    shop.call("_toggle_keepsake_album")
    _assert_true(ledger_heading.text == "BUSINESS LEDGER" and not album_scroll.visible, "Ledger heading and reading area did not restore", failures)
    shop.call("_toggle_notice_history")
    _assert_true(ledger_heading.text == "RECENT NOTICES" and album_prev.tooltip_text == "Previous notice" and album_next.tooltip_text == "Next notice", "Notice history context is inconsistent", failures)
    shop.call("_toggle_keepsake_album")
    _assert_true(ledger_heading.text == "BUSINESS LEDGER", "Leaving notices must restore ledger heading", failures)
    shop.call("_toggle_keepsake_album")
    _assert_true(ledger_heading.text == "OLD THINGS ALBUM" and album_prev.tooltip_text.is_empty() and album_next.tooltip_text.is_empty(), "Returning from notices restored obstructive tooltips", failures)
    shop.call("_close_ledger")

    # Missing stock: visitor leaves without a sale or charge.
    shop.call("_new_game")
    _set_up_visitor(shop, 0, 100)
    var rejected: Array[String] = _drain_route(shop)
    _assert_true(not rejected.has("checkout"), "Out-of-stock visitor should not pay", failures)
    _assert_true(int(shop.get("day_no_stock")) == 1, "Missing out-of-stock feedback", failures)
    _assert_true(int(shop.get("cash")) == 80, "Empty shelf incorrectly paid", failures)
    _assert_true((shop.get("discovered_keepsakes") as Array).is_empty(), "Refusal must not discover a keepsake", failures)

    # A price change while walking to the register can prevent a sale.
    # The unpaid preview disappears, without creating a paid parcel.
    shop.call("_new_game")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    _set_up_visitor(shop, 0, 100)
    for _step in range(900):
        if str(shop.get("customer_phase")) == "checkout":
            break
        shop.call("_update_customer", 0.10)
    var unpaid_actor: Node3D = shop.get("customer")
    _assert_true(unpaid_actor.has_node("CheckoutBasket"), "Refusal fixture missing unpaid preview", failures)
    shop.call("_change_price", 0, 200)
    for _step in range(900):
        if str(shop.get("customer_phase")) == "pay":
            break
        shop.call("_update_customer", 0.10)
    var unavailable_caption: Label3D = shop.get("shopper_speech")
    _assert_true(str(shop.get("customer_phase")) == "pay" and unavailable_caption != null and unavailable_caption.text == "Checking price.", "Over-budget checkout must not advertise an affordable payment", failures)
    for _step in range(900):
        if str(shop.get("customer_phase")) == "paid_reaction":
            break
        shop.call("_update_customer", 0.10)
    _assert_true(not unpaid_actor.has_node("CheckoutBasket") and not unpaid_actor.has_node("PurchasedParcel"), "Failed checkout retained merchandise preview or paid parcel", failures)
    _assert_true(int(shop.get("cash")) == 73 and int((shop.get("stock") as Array)[0]) == 1 and int(shop.get("total_sales")) == 0, "Rejected checkout transferred unpaid goods", failures)
    _drain_route(shop)

    # Too expensive: visitor must not enter checkout.
    shop.call("_new_game")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    _set_up_visitor(shop, 0, 1)
    rejected = _drain_route(shop)
    _assert_true(not rejected.has("checkout"), "Over-budget visitor should not pay", failures)
    _assert_true(int(shop.get("day_over_budget")) == 1, "Missing price feedback", failures)
    _assert_true(int(shop.get("cash")) == 73, "Over-budget visitor incorrectly paid", failures)

    # A rejected offer must remain a refusal even if the shelf price changed
    # before the decision. No money, stock, parcel or keepsake may be awarded.
    shop.call("_new_game")
    shop.set("day", 2)
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    _set_up_visitor(shop, 0, 16)
    shop.call("_open_customer_bargain")
    _assert_true(str(shop.get("customer_phase")) == "negotiating", "Bargain did not open", failures)
    shop.call("_change_price", 0, -3)
    var cash_before: int = int(shop.get("cash"))
    var stock_before: int = int((shop.get("stock") as Array)[0])
    shop.call("_decline_customer_bargain")
    _assert_true(str(shop.get("customer_phase")) == "decline", "Rejected bargain did not enter refusal", failures)
    _assert_true(int(shop.get("day_bargain_rejected")) == 1, "Rejected bargain not counted", failures)
    _assert_true(int(shop.get("cash")) == cash_before and int((shop.get("stock") as Array)[0]) == stock_before, "Rejected bargain settled an unwanted transaction", failures)
    _assert_true(int(shop.get("total_sales")) == 0 and (shop.get("discovered_keepsakes") as Array).is_empty(), "Rejected bargain earned sale or keepsake", failures)
    var refused_shopper: Node = shop.get("customer")
    _assert_true(refused_shopper != null and not refused_shopper.has_node("PurchasedParcel"), "Rejected bargain created parcel", failures)
    receipt = shop.get("shopper_reaction")
    _assert_true(receipt != null and not receipt.text.contains("$"), "Refusal displayed a sale receipt", failures)
    _drain_route(shop)
    _assert_true(int(shop.get("total_sales")) == 0, "Rejected visitor settled on departure", failures)

    # Normal accepted offer still settles exactly once at the register.
    shop.call("_new_game")
    shop.set("day", 2)
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    _set_up_visitor(shop, 0, 16)
    shop.call("_open_customer_bargain")
    shop.call("_accept_customer_bargain")
    _assert_true(int(shop.get("cash")) == 73 and int(shop.get("total_sales")) == 0, "Accepted offer settled before checkout", failures)
    var quote_summary: String = str(shop.call("_customer_request_summary"))
    _assert_true(quote_summary.contains("Checkout price 16 dollars."), "Accessible context omitted the negotiated price", failures)
    var accepted_phases: Array[String] = []
    for _step in range(900):
        var phase: String = str(shop.get("customer_phase"))
        if phase not in accepted_phases:
            accepted_phases.append(phase)
        if phase == "pay":
            var agreed_caption: Label3D = shop.get("shopper_speech")
            _assert_true(agreed_caption != null and agreed_caption.text == "Ready to pay: $16.", "Negotiated checkout caption differs from agreed price", failures)
        if phase == "paid_reaction":
            break
        shop.call("_update_customer", 0.1)
    receipt = shop.get("shopper_reaction")
    _assert_true(receipt != null and receipt.text == "+$16", "Negotiated receipt must reflect actual accepted amount", failures)
    _drain_route(shop)
    _assert_true(accepted_phases.has("checkout") and accepted_phases.has("pay"), "Accepted offer bypassed register", failures)
    _assert_true(int(shop.get("cash")) == 89 and int(shop.get("total_sales")) == 1, "Accepted offer must settle exactly $16 once", failures)

    # Supplier-funded stock credits only the amount left after settlement.
    shop.call("_new_game")
    shop.set("cash", 0)
    shop.call("_request_consignment")
    _set_up_visitor(shop, 1, 100)
    var expected_credit: int = int((shop.get("prices") as Array)[1]) - 5
    for _step in range(900):
        if str(shop.get("customer_phase")) == "paid_reaction":
            break
        shop.call("_update_customer", 0.1)
    receipt = shop.get("shopper_reaction")
    _assert_true(receipt != null and receipt.text == "+$%d" % expected_credit and int(shop.get("cash")) == expected_credit, "Consignment receipt must show net cash credit", failures)
    _drain_route(shop)

    # Exercise actual audio controls in silent QA, without opening a decoder.
    shop.set("master_volume", 0.75)
    shop.set("music_volume", 0.5)
    shop.set("sfx_volume", 0.0)
    shop.call("_apply_audio")
    _assert_true(not bool(shop.call("_sfx_enabled")), "Zero sounds slider allowed effects", failures)
    shop.set("sfx_volume", 0.7)
    shop.set("master_volume", 0.0)
    shop.call("_apply_audio")
    _assert_true(not bool(shop.call("_sfx_enabled")), "Zero master slider allowed effects", failures)
    shop.set("master_volume", 0.75)
    shop.call("_apply_audio")
    _assert_true(bool(shop.call("_sfx_enabled")), "Unmuting failed to restore sound permission", failures)

    # Every actual catalogue model must fit inside the symbolic basket
    # footprint, including tall furniture and procedural clothes.
    shop.call("_new_game")
    shop.call("_spawn_customer")
    var all_stock: Array = shop.get("stock")
    var fit_actor: Node3D = shop.get("customer")
    var fit_cash: int = int(shop.get("cash"))
    for sku in range(all_stock.size()):
        all_stock[sku] = 1
        shop.set("customer_target", sku)
        shop.call("_show_checkout_basket")
        var fit_basket: Node3D = fit_actor.get_node_or_null("CheckoutBasket")
        if fit_basket == null:
            failures.append("Missing basket for SKU %d" % sku)
            continue
        var fit_preview: Node3D = fit_basket.get_node_or_null("SelectedItemPreview")
        if fit_preview == null:
            failures.append("Missing preview for SKU %d" % sku)
            continue
        var box: AABB = shop.call("_preview_mesh_bounds", fit_preview, fit_preview.transform)
        _assert_true(box.size.length_squared() > 0.000001, "Empty mesh bounds for SKU %d" % sku, failures)
        _assert_true(box.position.x >= -0.146 and box.end.x <= 0.146 and box.position.z >= -0.101 and box.end.z <= 0.101, "Basket footprint exceeded for SKU %d" % sku, failures)
        _assert_true(absf(box.position.y + 0.034) < 0.002 and box.end.y <= 0.267, "Basket vertical fit failed for SKU %d" % sku, failures)
        _assert_true(int(all_stock[sku]) == 1 and int(shop.get("cash")) == fit_cash and int(shop.get("total_sales")) == 0, "Preview altered economy for SKU %d" % sku, failures)
        all_stock[sku] = 0
    shop.call("_dismiss_customer")

    # Exercise all six appearance IDs for every participating SKU.
    shop.call("_new_game")
    shop.call("_spawn_customer")
    var appearance_actor: Node3D=shop.get("customer")
    var appearance_stock: Array=shop.get("stock")
    var appearance_ledger: Dictionary=shop.get("textile_stock_variants")
    var appearance_cash: int=int(shop.get("cash"))
    for sku in [0,1,2,4,10,11,13,15,16,19,20,22,23,24,25,26]:
        for style in range(int(shop.call("_appearance_variant_count",sku))):
            appearance_stock[sku]=2
            appearance_ledger[str(sku)]=[0,style]
            shop.set("customer_target",sku)
            shop.call("_show_checkout_basket")
            var basket: Node3D=appearance_actor.get_node_or_null("CheckoutBasket") as Node3D
            var preview: Node3D=basket.get_node_or_null("SelectedItemPreview") as Node3D if basket!=null else null
            if preview==null:
                failures.append("Missing appearance preview for SKU %d style %d" % [sku,style])
                continue
            _assert_true(int(basket.get_meta("preview_appearance",-1))==style and int(preview.get_meta("textile_display_variant",-1))==style,"Checkout appearance mismatch for SKU %d style %d" % [sku,style],failures)
            var bounds: AABB=shop.call("_preview_mesh_bounds",preview,preview.transform)
            _assert_true(bounds.position.x>=-0.146 and bounds.end.x<=0.146 and bounds.position.z>=-0.101 and bounds.end.z<=0.101 and absf(bounds.position.y+0.034)<0.002 and bounds.end.y<=0.267,"Appearance exceeds basket bounds for SKU %d style %d" % [sku,style],failures)
            _assert_true(appearance_stock[sku]==2 and appearance_ledger[str(sku)]==[0,style] and int(shop.get("cash"))==appearance_cash,"Appearance preview altered stock or cash",failures)
        appearance_stock[sku]=0
        appearance_ledger.erase(str(sku))
    shop.call("_dismiss_customer")

    # A new supplier unit arriving during checkout must not replace the
    # selected appearance or be removed instead of the selected one.
    shop.call("_new_game")
    shop.call("_spawn_customer")
    shop.set("customer_target",16)
    shop.set("customer_budget",1000)
    var variant_stock: Array=shop.get("stock")
    var variant_ledger: Dictionary=shop.get("textile_stock_variants")
    variant_stock[16]=2
    variant_ledger["16"]=[1,9]
    shop.call("_show_checkout_basket")
    variant_stock[16]=3
    variant_ledger["16"]=[1,9,5]
    var variant_cash: int=int(shop.get("cash"))
    var variant_price: int=int(shop.call("_customer_checkout_price"))
    shop.call("_complete_sale")
    var variant_actor: Node3D=shop.get("customer")
    var variant_parcel: Node3D=variant_actor.get_node_or_null("PurchasedParcel") as Node3D
    _assert_true(variant_stock[16]==2 and variant_ledger.get("16",[])==[1,5],"Sale removed wrong appearance after restock",failures)
    _assert_true(variant_parcel!=null and int(variant_parcel.get_meta("sold_appearance",-1))==9 and int(variant_parcel.get_meta("sold_product",-1))==16,"Paid parcel did not retain purchased appearance",failures)
    _assert_true(int(shop.get("cash"))==variant_cash+variant_price and int(shop.get("total_sales"))==1,"Appearance settlement altered economy",failures)
    shop.call("_dismiss_customer")

    # If the chosen appearance disappears, do not silently swap another.
    shop.call("_new_game")
    shop.call("_spawn_customer")
    shop.set("customer_target",19)
    shop.set("customer_budget",1000)
    var changed_stock: Array=shop.get("stock")
    var changed_ledger: Dictionary=shop.get("textile_stock_variants")
    changed_stock[19]=2
    changed_ledger["19"]=[2,5]
    shop.call("_show_checkout_basket")
    changed_stock[19]=1
    changed_ledger["19"]=[2]
    var changed_cash: int=int(shop.get("cash"))
    shop.call("_complete_sale")
    var changed_actor: Node3D=shop.get("customer")
    _assert_true(changed_stock[19]==1 and changed_ledger.get("19",[])==[2] and int(shop.get("cash"))==changed_cash and int(shop.get("total_sales"))==0 and not changed_actor.has_node("PurchasedParcel"),"Missing appearance caused a silent substitution or charge",failures)
    shop.call("_dismiss_customer")

    # Real checkout selection must survive repeated presentation refreshes.
    shop.call("_new_game")
    _set_up_visitor(shop,16,1000)
    var locked_actor: Node3D=shop.get("customer")
    var locked_stock: Array=shop.get("stock")
    var locked_variants: Dictionary=shop.get("textile_stock_variants")
    var locked_conditions: Dictionary=shop.get("condition_shelf")
    locked_stock[16]=2
    locked_variants["16"]=[1,9]
    locked_conditions["16"]=[7,11]
    shop.call("_refresh_shelf",16)
    locked_actor.position=shop.call("_customer_shelf_arrival",7)
    shop.call("_route_customer_to_checkout")
    var locked_basket: Node3D=locked_actor.get_node_or_null("CheckoutBasket") as Node3D
    _assert_true(locked_basket!=null and int(locked_basket.get_meta("preview_appearance",-1))==9 and int(locked_basket.get_meta("preview_condition",-1))==11,"Real checkout did not capture original appearance and condition",failures)
    locked_stock[16]=3
    locked_variants["16"]=[1,9,5]
    locked_conditions["16"]=[7,11,8]
    shop.call("_refresh_shelf",16)
    var locked_before: Dictionary=shop.call("_build_save_payload")
    shop.call("_show_checkout_basket")
    _assert_true(locked_actor.get_node_or_null("CheckoutBasket")==locked_basket and locked_before==shop.call("_build_save_payload"),"Repeated checkout preview replaced locked selection or modified state",failures)
    var locked_price: int=int(shop.call("_customer_checkout_price"))
    var locked_cash: int=int(shop.get("cash"))
    var locked_caption: Label3D=shop.get("shopper_speech")
    var assessment: Dictionary=shop.call("_checkout_assessment")
    shop.call("_refresh_checkout_caption")
    _assert_true(assessment.get("status")=="ready" and assessment.get("ordinal")==1 and assessment.get("condition")==11 and assessment.get("price")==locked_price and locked_caption.text=="Ready to pay: $%d." % locked_price,"Assessment and caption disagree on selected unit",failures)
    # Missing metadata is not a wildcard for an already locked purchase.
    locked_basket.remove_meta("preview_condition")
    assessment=shop.call("_checkout_assessment")
    shop.call("_refresh_checkout_caption")
    _assert_true(assessment.get("status")=="selection_missing" and locked_caption.text=="Checking item.","Missing condition metadata was accepted",failures)
    locked_basket.set_meta("preview_condition",11)
    locked_basket.set_meta("preview_appearance",-1)
    assessment=shop.call("_checkout_assessment")
    _assert_true(assessment.get("status")=="selection_missing","Missing appearance metadata was accepted",failures)
    locked_basket.set_meta("preview_appearance",9)
    shop.set("customer_budget",locked_price-1)
    assessment=shop.call("_checkout_assessment")
    shop.call("_refresh_checkout_caption")
    _assert_true(assessment.get("status")=="over_budget" and locked_caption.text=="Checking price.","Budget check and caption disagree",failures)
    shop.set("customer_budget",1000)
    var consignment: Array=shop.get("consignment_stock")
    consignment[16]=1
    shop.set("customer_agreed_price",1)
    assessment=shop.call("_checkout_assessment")
    shop.call("_refresh_checkout_caption")
    _assert_true(assessment.get("status")=="supplier_minimum" and locked_caption.text=="Checking price.","Supplier minimum incorrectly advertised payment",failures)
    consignment[16]=0
    shop.set("customer_agreed_price",-1)
    _assert_true(locked_before==shop.call("_build_save_payload"),"Read-only checkout assessment altered persistent state",failures)
    shop.call("_complete_sale")
    var locked_parcel: Node3D=locked_actor.get_node_or_null("PurchasedParcel") as Node3D
    _assert_true(locked_stock[16]==2 and locked_variants.get("16",[])==[1,5] and locked_conditions.get("16",[])==[7,8] and int(shop.get("cash"))==locked_cash+locked_price and int(shop.get("total_sales"))==1,"Real checkout removed wrong appearance or condition",failures)
    _assert_true(locked_parcel!=null and int(locked_parcel.get_meta("sold_appearance",-1))==9 and int(locked_parcel.get_meta("sold_condition",-1))==11 and int(locked_parcel.get_meta("sold_price",-1))==locked_price,"Paid parcel lost settled item identity",failures)
    var settled_state: Dictionary=shop.call("_build_save_payload")
    shop.call("_complete_sale")
    _assert_true(settled_state==shop.call("_build_save_payload") and locked_actor.get_node_or_null("PurchasedParcel")==locked_parcel,"Repeated payment mutated completed checkout",failures)
    shop.call("_dismiss_customer")

    # If the item vanished before the checkout handoff, later restocking
    # must not create an unseen purchase or charge an empty basket.
    shop.call("_new_game")
    _set_up_visitor(shop,16,1000)
    var empty_actor: Node3D=shop.get("customer")
    var empty_stock: Array=shop.get("stock")
    empty_stock[16]=0
    empty_actor.position=shop.call("_customer_shelf_arrival",7)
    shop.call("_route_customer_to_checkout")
    _assert_true(not empty_actor.has_node("CheckoutBasket"),"Empty checkout unexpectedly created a basket",failures)
    var empty_assessment: Dictionary=shop.call("_checkout_assessment")
    _assert_true(empty_assessment.get("status")=="out_of_stock","Empty checkout assessment did not report stock shortage",failures)
    empty_stock[16]=1
    shop.call("_refresh_shelf",16)
    var empty_cash: int=int(shop.get("cash"))
    shop.call("_show_checkout_basket")
    _assert_true(not empty_actor.has_node("CheckoutBasket"),"Late restock silently selected an item",failures)
    empty_assessment=shop.call("_checkout_assessment")
    _assert_true(empty_assessment.get("status")=="selection_missing","Late restock incorrectly passed identity assessment",failures)
    shop.call("_complete_sale")
    _assert_true(empty_stock[16]==1 and int(shop.get("cash"))==empty_cash and int(shop.get("total_sales"))==0 and not empty_actor.has_node("PurchasedParcel"),"Empty checkout silently purchased later restock",failures)
    var rejected_state: Dictionary=shop.call("_build_save_payload")
    shop.call("_complete_sale")
    _assert_true(rejected_state==shop.call("_build_save_payload"),"Repeated rejected checkout mutated saved state",failures)
    shop.call("_dismiss_customer")
    print("CHECKOUT ASSESSMENT QA: exact unit, metadata, budget, supplier minimum, parcel identity and once-only resolution")

    # Closing with a basket already on the counter must remove the visual
    # immediately, and cannot silently charge the unpaid shopper.
    shop.call("_new_game")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    _set_up_visitor(shop, 0, 100)
    for _step in range(900):
        if str(shop.get("customer_phase")) == "pay":
            break
        shop.call("_update_customer", 0.1)
    var closing_actor: Node3D = shop.get("customer")
    _assert_true(closing_actor != null and closing_actor.has_node("CheckoutBasket"), "Closing fixture has no counter basket", failures)
    shop.call("_finish_day")
    if is_instance_valid(closing_actor):
        _assert_true(not closing_actor.has_node("CheckoutBasket"), "Closing left a stale counter basket", failures)
    _assert_true(int(shop.get("total_sales")) == 0 and int(shop.get("cash")) == 73 and int((shop.get("stock") as Array)[0]) == 1, "Closing charged an unpaid shopper", failures)

    # Closing while a visitor is browsing should safely clear their visual and state.
    shop.call("_new_game")
    _set_up_visitor(shop, 0, 100)
    shop.call("_finish_day")
    _assert_true(shop.get("customer_phase") == "idle", "Customer survives closing", failures)
    _assert_true(shop.get("customer") == null, "Stale customer node after closing", failures)
    _assert_true(int(shop.get("day_unserved_at_close")) == 1, "Closing visitor not counted", failures)
    shop.call("_close_report")
    _assert_true(int(shop.get("day_unserved_at_close")) == 0, "Closing stats not reset", failures)

    # Accelerated multi-day soak through the real purchase, shelf, shopper,
    # settlement, closing and report code. No real player save is touched.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("tutorial_step", 5)
    var expected_cash: int = 80
    var expected_sales: int = 0
    var expected_revenue: int = 0
    var expected_outlay: int = 0
    var expected_bonus: int = 0
    var soak_world: Node3D = shop.get("world")
    for trading_day in range(1, 17):
        for trade in range(2):
            var cost: int = int(shop.call("_supplier_cost", 0))
            var asking: int = int((shop.get("prices") as Array)[0])
            shop.call("_buy_product", 0)
            shop.call("_stock_from_desk", 0)
            var display: Node3D = (shop.get("product_visuals") as Array)[0]
            _assert_true(display.get_child_count() == 1, "Soak: stock visual count before sale", failures)
            _set_up_visitor(shop, 0, 100)
            var live_actor: Node3D = shop.get("customer")
            _assert_true(live_actor != null and soak_world.get_node_or_null("VisitingShopper") == live_actor, "Soak: new visitor not uniquely attached", failures)
            _drain_route(shop)
            expected_sales += 1
            expected_revenue += asking
            expected_outlay += cost
            expected_cash += asking - cost
            _assert_true(str(shop.get("customer_phase")) == "idle" and shop.get("customer") == null and soak_world.get_node_or_null("VisitingShopper") == null, "Soak: departed visitor remained in scene", failures)
            _assert_true(int(shop.get("total_sales")) == expected_sales and int(shop.get("cash")) == expected_cash, "Soak: incorrect sale or cash balance", failures)
            _assert_true(int((shop.get("stock") as Array)[0]) == 0 and display.get_child_count() == 0, "Soak: stock or visual survived sale", failures)
            await process_frame
            _assert_true(not is_instance_valid(live_actor), "Soak: departed visitor was not freed", failures)
        var bonus: int = 8 + mini(trading_day, 10) * 2 if 2 >= int(shop.call("_daily_sales_target")) else 0
        expected_bonus += bonus
        expected_cash += bonus
        shop.call("_finish_day")
        shop.call("_finish_day")
        _assert_true(int(shop.get("cash")) == expected_cash and int(shop.get("total_goal_rewards")) == expected_bonus, "Soak: duplicate or incorrect daily bonus", failures)
        var history: Array = shop.get("daily_history")
        _assert_true(history.size() == mini(trading_day, 14), "Soak: ledger bound or duplicate day", failures)
        if not history.is_empty():
            _assert_true(int(history.back().get("day", 0)) == trading_day and int(history.back().get("sales", 0)) == 2, "Soak: incorrect closed-day ledger", failures)
        shop.call("_close_report")
        shop.call("_close_report")
        _assert_true(int(shop.get("day")) == trading_day + 1 and int(shop.get("day_sales")) == 0, "Soak: next day advanced incorrectly", failures)
        # Exercise the real staged write/read code in an isolated QA file.
        var path: String = "user://qa_customer_session_soak.json"
        var snapshot: Dictionary = shop.call("_build_save_payload")
        _assert_true(bool(shop.call("_write_save_safely", path, snapshot)), "Soak: staged save failed", failures)
        var restored: Dictionary = shop.call("_select_valid_save_data", path)
        _assert_true(not restored.is_empty() and int(restored.get("cash", -1)) == expected_cash and int(restored.get("total_sales", -1)) == expected_sales, "Soak: save round-trip mismatch", failures)
        if trading_day % 4 == 0 and not restored.is_empty():
            _assert_true(bool(shop.call("_apply_save_payload", restored)), "Soak: saved state failed to load", failures)
            shop.call("_recreate_shelf_views")
            _assert_true(int(shop.get("cash")) == expected_cash and int(shop.get("day")) == trading_day + 1, "Soak: reload changed cash or day", failures)
    _assert_true(expected_sales == 32 and int(shop.get("total_sales")) == 32 and int(shop.get("total_visitors")) == 32, "Soak: final sale/visitor count mismatch", failures)
    _assert_true(int(shop.get("total_revenue")) == expected_revenue and int(shop.get("total_wholesale")) == expected_outlay and int(shop.get("cash")) == 80 + expected_revenue - expected_outlay + expected_bonus, "Soak: final accounting identity failed", failures)
    var soak_history: Array = shop.get("daily_history")
    _assert_true(soak_history.size() == 14 and int(soak_history.front().get("day", 0)) == 3 and int(soak_history.back().get("day", 0)) == 16, "Soak: retained ledger window incorrect", failures)
    for suffix in ["", ".bak", ".pending"]:
        var cleanup_path: String = "user://qa_customer_session_soak.json" + suffix
        if FileAccess.file_exists(cleanup_path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(cleanup_path))

    # Parseable but structurally damaged JSON must not outrank a valid backup.
    var recovery_path: String = "user://qa_customer_bad_core.json"
    for recovery_suffix in ["", ".bak", ".pending"]:
        var stale_path: String = recovery_path + recovery_suffix
        if FileAccess.file_exists(stale_path):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(stale_path))
    var recovery_good: Dictionary = shop.call("_build_save_payload")
    var recovery_latest: Dictionary = recovery_good.duplicate(true)
    recovery_latest["cash"] = int(recovery_good["cash"]) + 1
    _assert_true(bool(shop.call("_write_save_safely", recovery_path, recovery_good)), "Recovery: initial fixture write failed", failures)
    _assert_true(bool(shop.call("_write_save_safely", recovery_path, recovery_latest)), "Recovery: backup fixture write failed", failures)
    # Round-trip through JSON to obtain an untyped array, just as disk
    # loading does. A typed Array[int] rejects corruption before the test.
    var malformed_core: Dictionary = JSON.parse_string(JSON.stringify(recovery_latest))
    malformed_core["stock"][0] = {"bad": 1}
    _assert_true(malformed_core["stock"][0] is Dictionary, "Recovery: damaged stock fixture was not created", failures)
    var bad_pending: FileAccess = FileAccess.open(recovery_path + ".pending", FileAccess.WRITE)
    _assert_true(bad_pending != null, "Recovery: could not create damaged pending fixture", failures)
    if bad_pending != null:
        bad_pending.store_string(JSON.stringify(malformed_core))
        bad_pending.close()
    var chosen_primary: Dictionary = shop.call("_select_valid_save_data", recovery_path)
    _assert_true(int(chosen_primary.get("cash", -1)) == int(recovery_latest["cash"]), "Recovery: invalid pending displaced valid primary", failures)
    var bad_cash: Dictionary = recovery_latest.duplicate(true)
    bad_cash["cash"] = []
    var bad_primary: FileAccess = FileAccess.open(recovery_path, FileAccess.WRITE)
    _assert_true(bad_primary != null, "Recovery: could not create damaged primary fixture", failures)
    if bad_primary != null:
        bad_primary.store_string(JSON.stringify(bad_cash))
        bad_primary.close()
    shop.set("recovered_save", false)
    var chosen_backup: Dictionary = shop.call("_select_valid_save_data", recovery_path)
    _assert_true(int(chosen_backup.get("cash", -1)) == int(recovery_good["cash"]) and bool(shop.get("recovered_save")), "Recovery: damaged primary did not fall back to backup", failures)
    var live_before: Dictionary = shop.call("_build_save_payload")
    _assert_true(not bool(shop.call("_apply_save_payload", malformed_core)), "Recovery: malformed stock accepted", failures)
    _assert_true(not bool(shop.call("_apply_save_payload", bad_cash)), "Recovery: malformed cash accepted", failures)
    _assert_true((shop.call("_build_save_payload") as Dictionary) == live_before, "Recovery: rejected payload mutated live progress", failures)
    for recovery_suffix in ["", ".bak", ".pending"]:
        var recovery_cleanup: String = recovery_path + recovery_suffix
        if FileAccess.file_exists(recovery_cleanup):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(recovery_cleanup))

    if failures.size() > 0:
        for failure in failures:
            push_error("QA CUSTOMER FAILED: " + failure)
        quit(1)
    else:
        print("QA CUSTOMER PASSED: aisle route, browsing, register payment, refusals, day closing.")
        quit(0)
