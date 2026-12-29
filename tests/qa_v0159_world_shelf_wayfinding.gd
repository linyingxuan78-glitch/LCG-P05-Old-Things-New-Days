extends SceneTree
## Native Godot 4 QA, not executed until a compatible engine is available.
## Tests that in-world target signs make shelving less text-dependent.

func _initialize() -> void:
    call_deferred("_run")

func _check(condition: bool, label: String, issues: Array[String]) -> void:
    if not condition:
        issues.append(label)

func _run() -> void:
    var packed: PackedScene = load("res://main.tscn") as PackedScene
    if packed == null:
        push_error("QA 0159 FAIL: main.tscn could not be loaded")
        quit(1)
        return
    var shop: Node = packed.instantiate()
    shop.set("qa_mode", true) # Protect local player settings and saves before _ready().
    root.add_child(shop)
    await process_frame
    shop.set("qa_mode", true)
    shop.call("_new_game")
    var issues: Array[String] = []
    var guide: Label3D = shop.get("stock_wayfinder") as Label3D
    var card: Panel = shop.get("context_action_panel") as Panel
    var card_image: TextureRect = shop.get("context_action_icon") as TextureRect
    var card_key: Label = shop.get("context_action_key") as Label
    var shelved: Array = shop.get("shelves")
    var gamer: CharacterBody3D = shop.get("player") as CharacterBody3D
    _check(guide != null, "3D nonflashing target sign must exist", issues)
    _check(card != null and card_image != null and card_key != null, "Picture and single-key prompt must exist", issues)
    _check(shelved.size() == 9, "Existing nine physical shelves must remain", issues)
    _check(gamer != null, "Player body missing", issues)
    if guide != null and card != null and shelved.size() == 9 and gamer != null:
        shop.set("carrying", 0)
        gamer.position = Vector3(0, 0.12, 4.8)
        gamer.rotation.y = PI
        shop.call("_refresh_ui")
        _check(not shop.call("_near_matching_shelf"), "Cannot stock from across the shop", issues)
        var remote_qty: int = int((shop.get("stock") as Array)[0])
        shop.call("_interact_shelf")
        _check(int(shop.get("carrying")) == 0 and int((shop.get("stock") as Array)[0]) == remote_qty, "Remote E cannot place goods", issues)
        _check(guide.visible and guide.text.contains("▼"), "Sign must show pictorial down arrow", issues)
        _check(card.visible and card_image.texture != null, "Carrying should show a picture context prompt", issues)
        var shelf0: StaticBody3D = shelved[0] as StaticBody3D
        gamer.global_position = shelf0.global_position + Vector3(0.0, -0.83, 1.60)
        gamer.rotation.y = PI # Face AWAY to test forgiving interaction without ray precision.
        shop.call("_refresh_ui")
        _check(shop.call("_near_matching_shelf"), "Near shelf should count even without direct gaze", issues)
        _check(card_key.text.contains("E"), "Nearby icon should state the one-key action", issues)
        var spoken_near: String=str(shop.call("_spoken_world_target",shelf0))
        _check(spoken_near.contains("Shelf 1") and spoken_near.contains("Matching shelf nearby") and spoken_near.contains("Press E"),"Read-aloud identifies nearby matching display without aiming",issues)
        _check(str(shop.call("_spoken_shelf_summary",-1)).is_empty(),"Invalid narration shelf rejected",issues)
        var controller := InputEventJoypadButton.new()
        controller.button_index = JOY_BUTTON_A
        controller.pressed = true
        shop.call("_track_tutorial_input", controller)
        var world_hint: Label = shop.get("hud_hint") as Label
        _check(guide.text.contains("A · PLACE") and card_key.text.begins_with("A ") and world_hint.text.contains("[A]"), "Controller prompts must agree across shelf, picture and HUD", issues)
        var keyboard := InputEventKey.new()
        keyboard.keycode = KEY_E
        keyboard.pressed = true
        shop.call("_track_tutorial_input", keyboard)
        _check(guide.text.contains("E · PLACE") and card_key.text.begins_with("E ") and world_hint.text.contains("[E]"), "Keyboard must restore all world prompts immediately", issues)
        # Test the actual floor-travel predicate without relying on audio hardware.
        _check(not bool(shop.call("_has_walked", Vector3.ZERO, 0.016)), "Stationary body must not produce a step", issues)
        _check(not bool(shop.call("_has_walked", Vector3(0, -0.02, 0), 0.016)), "Gravity alone must not produce a step", issues)
        _check(not bool(shop.call("_has_walked", Vector3(0.0001, 0, 0), 0.016)), "Collision jitter must not produce a step", issues)
        _check(bool(shop.call("_has_walked", Vector3(0.03, 0, 0.02), 0.016)), "Actual walking should permit footsteps", issues)
        var before: int = (shop.get("stock") as Array)[0]
        shop.call("_interact_shelf")
        _check(int(shop.get("carrying")) == -1, "E should put down carried goods by matching shelf", issues)
        _check(int((shop.get("stock") as Array)[0]) == before + 1, "E must increase inventory exactly once", issues)
        shop.call("_refresh_ui")
        _check(not guide.visible, "Guide should disappear when hands are empty", issues)
        # Repricing should update the sign immediately without recreating any
        # existing merchandise mesh, or changing stock/cash.
        var holder: Node3D = (shop.get("product_visuals") as Array)[0]
        var placard: Label3D = (shop.get("price_tags") as Array)[0]
        var previous_models: Array = holder.get_children()
        var old_cash: int = int(shop.get("cash"))
        var old_price: int = int((shop.get("prices") as Array)[0])
        shop.call("_change_price", 0, 1)
        _check(holder.get_children() == previous_models and not previous_models.is_empty(), "Repricing recreated displayed models", issues)
        _check(placard.text.contains("$%d" % (old_price + 1)), "Repricing did not update shelf placard", issues)
        _check(int(shop.get("cash")) == old_cash and int((shop.get("stock") as Array)[0]) == before + 1, "Repricing altered inventory or cash", issues)
        var speech_snapshot: Dictionary=shop.call("_build_save_payload")
        var spoken_stock: String=str(shop.call("_spoken_shelf_summary",0))
        _check(spoken_stock.contains("Retro Radio") and spoken_stock.contains("%d available" % (before+1)) and spoken_stock.contains("%d dollars" % (old_price+1)),"Read-aloud follows actual product count and repriced amount",issues)
        _check(speech_snapshot==shop.call("_build_save_payload"),"Read-aloud must not alter game ledger or save",issues)
        # Repeated stock refreshes in one frame must not leave queued models visible.
        var quantities: Array = shop.get("stock")
        var saved_quantities: Array = quantities.duplicate()
        var other_sku: int = -1
        for sku in range(quantities.size()):
            if int(shop.call("_product_shelf", sku)) == 0:
                quantities[sku] = 0
                if sku != 0:
                    other_sku = sku
        quantities[0] = 1
        shop.call("_refresh_shelf", 0)
        _check(holder.get_child_count() == 1, "A refreshed shelf must contain exactly one visual", issues)
        if holder.get_child_count() == 1:
            var first_visual: Node = holder.get_child(0)
            shop.call("_refresh_shelf", 0)
            _check(holder.get_child_count() == 1 and holder.get_child(0) == first_visual, "Unchanged stock must reuse its visual", issues)
            quantities[0] = 2
            shop.call("_refresh_shelf", 0)
            _check(holder.get_child_count() == 2 and holder.get_child(0) == first_visual, "Adding stock recreated existing merchandise or duplicated visuals", issues)
            quantities[0] = 1
            shop.call("_refresh_shelf", 0)
            _check(holder.get_child_count() == 1 and holder.get_child(0) == first_visual, "Removing stock must immediately detach only the surplus visual", issues)
            if other_sku >= 0:
                quantities[other_sku] = 1
                shop.call("_refresh_shelf", other_sku)
                _check(holder.get_child_count() == 2, "Mixed shelf must display both products", issues)
                if holder.get_child_count() == 2:
                    var retained: Node = holder.get_child(1)
                    quantities[0] = 0
                    shop.call("_refresh_shelf", 0)
                    _check(holder.get_child_count() == 1 and holder.get_child(0) == retained, "Selling a different product must retain the remaining SKU visual", issues)
        for sku in range(quantities.size()):
            quantities[sku] = saved_quantities[sku]
        shop.call("_refresh_shelf", 0)
        var hands: Node3D = shop.get("held_item")
        shop.call("_set_carried_model", 0)
        shop.call("_set_carried_model", 1)
        _check(hands.get_child_count() == 1, "Changing carried item must not overlap old and new models", issues)
        shop.call("_set_carried_model", -1)
        _check(hands.get_child_count() == 0 and not hands.visible, "Clearing carried item must detach immediately", issues)
        shop.set("carrying", 1)
        shop.set("picture_guides", false)
        shop.call("_refresh_ui")
        _check(not guide.visible and not card.visible, "Optional picture guides OFF must hide both overlays", issues)
        var spoken_without_pictures: String=str(shop.call("_spoken_world_target",null))
        _check(spoken_without_pictures.contains("Target shelf 2") and spoken_without_pictures.contains("Stock without aiming"),"Spoken destination and desk alternative independent of picture setting",issues)
        # Current shelf state must be readable in screen space, without the
        # optional pictograms or a permanent expanded HUD. No save mutation.
        shop.set("carrying",-1)
        shop.set("tutorial_active",false)
        shop.set("compact_hud",true)
        var visual_snapshot: Dictionary = shop.call("_build_save_payload")
        var visual_hint: String = str(shop.call("_visual_shelf_hint",0))
        _check(visual_hint.contains("Shelf 1:") and visual_hint.contains("Retro Radio") and visual_hint.contains("%d in stock" % int(quantities[0])) and visual_hint.contains("Next $%d" % int(shop.call("_next_unit_price",0))), "Focused visual hint shows shared shelf and exact selected SKU quantity and next price",issues)
        _check(bool(shop.call("_world_hud_hint_visible",0,false,false,false,false,false)), "Focused shelf text stays available with compact HUD and pictures off",issues)
        _check(bool(shop.call("_world_hud_hint_visible",-1,true,false,false,false,false)), "Counter text remains available with pictures off",issues)
        _check(visual_snapshot==shop.call("_build_save_payload"),"Visual summary does not change save or economy",issues)
        var status_hint: Label = shop.get("hud_hint") as Label
        var status_panel: Panel = shop.get("hud_help_panel") as Panel
        status_hint.text = visual_hint
        shop.call("_layout_world_hint")
        _check(status_panel.size.y >= status_hint.size.y+16.0 and status_panel.size.y > 58.0,"Four-line shelf text expands the panel instead of clipping",issues)
        var normal_hint_height: float = status_panel.size.y
        status_hint.add_theme_font_size_override("font_size", 20)
        shop.call("_layout_world_hint")
        _check(status_panel.size.y >= normal_hint_height,"Larger font does not shrink the shelf hint panel",issues)
        var before_empty: Array = quantities.duplicate()
        for sku in range(quantities.size()):
            if int(shop.call("_product_shelf",sku)) == 0:
                quantities[sku] = 0
        var empty_hint: String = str(shop.call("_visual_shelf_hint",0))
        _check(empty_hint.contains("0/6 EMPTY") and empty_hint.contains("0 in stock") and empty_hint.contains("Asking $") and not empty_hint.contains("Next $"),"Empty shelf clearly distinguished from a stock unit available for purchase",issues)
        for sku in range(quantities.size()):
            quantities[sku] = before_empty[sku]
    if issues.is_empty():
        print("QA 0159 PASSED: 3D location sign, no remote stock, forgiving E placement, visual cues, opt-out")
        quit(0)
    else:
        for issue in issues:
            push_error("QA 0159 FAIL: " + issue)
        quit(1)
