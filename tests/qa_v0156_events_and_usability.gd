extends SceneTree
## Godot 4.4 headless QA, not a substitute for visual usability / photosensitivity testing.
## Run after actual Godot import: godot --headless --path . --script res://tests/qa_v0156_events_and_usability.gd

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var packed: PackedScene = load("res://main.tscn") as PackedScene
    if packed == null:
        push_error("QA 0156 FAILED: Could not import the main scene")
        quit(1)
        return
    var shop: Node = packed.instantiate()
    shop.set("qa_mode", true) # Protect local player settings and saves before _ready().
    root.add_child(shop)
    await process_frame
    shop.set("qa_mode", true) # Never write a player's save while testing.
    shop.call("_new_game")
    var issues: Array[String] = []
    if str(shop.get("day_event_id")) != "none":
        issues.append("Tutorial day must start without surprise events")
    if (shop.get("pictogram_icons") as Array).size() != 4:
        issues.append("Four picture cues must be present")
    for i in range(4):
        var icon: TextureRect = (shop.get("pictogram_icons") as Array)[i]
        if icon.texture == null:
            issues.append("Picture cue %d has a missing texture" % i)
    var initial_icon_state: bool = bool(shop.get("picture_guides"))
    shop.call("_toggle_accessibility", 3)
    if bool(shop.get("picture_guides")) == initial_icon_state:
        issues.append("Picture cue preference did not toggle")
    shop.call("_toggle_accessibility", 3)
    shop.call("_toggle_accessibility", 4)
    if not bool(shop.get("compact_hud")) or (shop.get("hud_help_panel") as Panel).visible:
        issues.append("Compact HUD did not hide the long help strip")
    shop.call("_toggle_accessibility", 4)
    shop.call("_advance_day")
    if str(shop.get("day_event_id")) != "none":
        issues.append("Second day should not force a surprise event")
    # An opt-in visitor negotiation is only offered once per day.
    shop.set("customer_target", 0)
    shop.set("customer_budget", 10)
    var inventory: Array = shop.get("stock")
    inventory[0] = 1
    shop.set("stock", inventory)
    var prices: Array = shop.get("prices")
    prices[0] = 12
    shop.set("prices", prices)
    if not bool(shop.call("_can_offer_bargain")):
        issues.append("A small price difference should allow one polite offer")
    var old_cash: int = int(shop.get("cash"))
    shop.call("_open_customer_bargain")
    if not (shop.get("customer_bargain_ui") as Panel).visible or str(shop.get("customer_phase")) != "negotiating":
        issues.append("Customer offer did not open and pause the visit")
    shop.call("_accept_customer_bargain")
    if int(shop.get("customer_agreed_price")) != 10:
        issues.append("Accepted price did not match the visitor's offer")
    shop.call("_complete_sale")
    if int(shop.get("cash")) != old_cash + 10 or int(shop.get("day_revenue")) != 10 or int((shop.get("stock") as Array)[0]) != 0:
        issues.append("Discounted sale did not update cash, revenue and stock consistently")
    if int(shop.get("day_bargain_offers")) != 1 or int(shop.get("day_bargain_accepted")) != 1:
        issues.append("Negotiation counters are incorrect")
    if bool(shop.call("_can_offer_bargain")):
        issues.append("A second negotiation should not be allowed on the same day")
    shop.call("_dismiss_customer")
    # Check at least 80 days for event throttling; actual distribution remains random.
    var previous_event_day: int = -100
    var event_count: int = 0
    for i in range(80):
        shop.call("_advance_day")
        var current_event: String = str(shop.get("day_event_id"))
        if current_event != "none":
            event_count += 1
            if int(shop.get("day")) - previous_event_day < 3:
                issues.append("Too-frequent event days")
            previous_event_day = int(shop.get("day"))
            if current_event not in ["rain","delivery_delay","neighbour_tip","donation_day"]:
                issues.append("Unexpected event identifier")
    if event_count > 27:
        issues.append("More events than the hard cooldown allows")
    # Multiple people may share one style, but never consecutive copies by default.
    shop.call("_new_game")
    var prev_appearance: int = -1
    for i in range(14):
        shop.call("_spawn_customer")
        var current_appearance: int = int(shop.get("last_customer_appearance"))
        if current_appearance == prev_appearance:
            issues.append("Identical visitor model spawned back-to-back")
        prev_appearance = current_appearance
        shop.call("_dismiss_customer")
    # Returning regulars remember a category as well as their previous visits.
    # This makes NPC preferences affect what they seek, not only their greeting.
    var regular_visits: Array = shop.get("customer_visit_counts")
    var regular_favourites: Array = shop.get("customer_favourite_categories")
    if regular_visits.size() != 6 or regular_favourites.size() != 6:
        issues.append("Regular shopper memory arrays must represent all six appearances")
    else:
        var seen_regular: bool = false
        for avatar in range(6):
            var visits: int = int(regular_visits[avatar])
            var preference: int = int(regular_favourites[avatar])
            if visits > 0 and (preference < 0 or preference >= 6):
                issues.append("Visited shopper has no valid remembered product preference")
            if visits >= 2:
                seen_regular = true
        if not seen_regular:
            issues.append("Repeated shoppers must build persistent visitor memory")
    # New picture-first store decisions share the old economy and safe-save path.
    # A scenario is optional; no forced modal or long story text interrupts day 1.
    shop.call("_new_game")
    var sorter: Control = shop.get("secondhand_events") as Control
    if sorter == null:
        issues.append("Optional sorting and free-rack module missing")
    else:
        var display_boxes: Array = shop.get("sorting_display_boxes")
        var display_sign: Label3D = shop.get("sorting_display_sign")
        if display_boxes.size() != 8 or display_sign == null:
            issues.append("Physical sorting display missing its eight visual slots")
        for box in display_boxes:
            if box.visible or box is CollisionObject3D:
                issues.append("Empty sorting display contains visible boxes or collision")
        var start_state: Dictionary = sorter.call("export_state")
        if str(start_state.get("active_id", "")) != "" or int(start_state.get("boxes", 0)) != 0:
            issues.append("Tutorial must begin without donation events")
        shop.call("_advance_day")  # Day 2: remain calm.
        if str((sorter.call("export_state") as Dictionary).get("active_id", "")) != "":
            issues.append("First two days must not force a sorting event")
        shop.call("_advance_day")  # Day 3: first optional scenario.
        var event_state: Dictionary = sorter.call("export_state")
        if str(event_state.get("active_id", "")) != "textile_surplus" or int(event_state.get("boxes", 0)) != 2:
            issues.append("Day 3 must offer the optional overflow/free-rack problem")
        var shown: int = 0
        for box in display_boxes:
            shown += int(box.visible)
        if shown != 2 or display_sign == null or display_sign.text != "SORT · 2/8":
            issues.append("Day 3 storage state not reflected in the world")
        # The physical entrance must reject distance and wrong-facing attempts.
        var owner: CharacterBody3D = shop.get("player")
        var head_node: Node3D = shop.get("head")
        var old_position: Vector3 = owner.position
        var old_rotation: Vector3 = owner.rotation
        var old_head: Vector3 = head_node.rotation
        sorter.call("open", true)
        if bool(sorter.call("is_open")):
            issues.append("Remote world sorting entry was accepted")
            sorter.call("_close")
        owner.position = Vector3(6.7, 0.12, 6.5)
        owner.rotation = Vector3.ZERO
        head_node.rotation = Vector3.ZERO
        if bool(shop.call("_can_use_sorting_display")):
            issues.append("Sorting entry accepted a player facing away")
        owner.rotation.y = PI
        if not bool(shop.call("_can_use_sorting_display")):
            issues.append("Nearby facing player could not use sorting display")
        shop.set("carrying", 0)
        if bool(shop.call("_can_use_sorting_display")):
            issues.append("Sorting entry interrupted carried stock")
        shop.set("carrying", -1)
        shop.call("_interact_shelf")
        if not bool(sorter.call("is_open")) or not bool(shop.call("_world_ui_blocks_gameplay")):
            issues.append("World interaction did not open and pause sorting")
        sorter.call("_close")
        if (shop.get("desk_ui") as Panel).visible or bool(sorter.call("is_open")) or bool(shop.call("_world_ui_blocks_gameplay")) or bool(sorter.get("return_to_desk")):
            issues.append("World sorting did not return to unblocked 3D gameplay")
        # Both CI platforms execute this suite using --headless. The dummy
        # display server cannot validate OS pointer capture. Keep the check
        # for a focused real window, and test the modal state on every run.
        if DisplayServer.get_name() != "headless" and DisplayServer.window_is_focused() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            issues.append("World sorting did not restore mouse capture in a focused window")
        if (sorter.call("export_state") as Dictionary) != event_state:
            issues.append("Opening or cancelling sorting changed the stored decision")
        owner.position = old_position
        owner.rotation = old_rotation
        head_node.rotation = old_head
        shop.call("_toggle_desk")
        sorter.call("open")
        if not bool(sorter.call("is_open")):
            issues.append("Picture-first sorting panel cannot open from shop desk")
        else:
            if (sorter.get("item_picture") as TextureRect).texture == null or (sorter.get("action_icon") as TextureRect).texture == null:
                issues.append("Sorting panel lacks recognizable item and action pictures")
            if (sorter.get("first") as Button).icon == null or (sorter.get("second") as Button).icon == null:
                issues.append("Decision buttons need original, action-specific pictograms")
            var speaker: Button = sorter.get("speech_button") as Button
            if speaker == null or speaker.icon == null:
                issues.append("Optional listening icon must be visible for players who prefer voice")
            if speaker != null and speaker.disabled != DisplayServer.tts_get_voices_for_language("en").is_empty():
                issues.append("Optional English system speech must disable when no voice is installed")
            var stat_boxes: Array = sorter.get("stat_labels")
            if stat_boxes.size() != 3:
                issues.append("Money, storage, and goodwill need three separate symbol-aligned counters")
            else:
                for stat_index in range(3):
                    var field: Label = stat_boxes[stat_index] as Label
                    if field == null or field.position.x < 270 or field.position.x > 630:
                        issues.append("Decision counters are not aligned with their distinct pictograms")
                    elif field.size.x > 120:
                        issues.append("A long counter could overlap the next pictogram")
            if root.gui_get_focus_owner() == null:
                issues.append("Sorting panel needs keyboard focus for non-mouse users")
        # Real event context is read-only, uses actual displayed choices and
        # shared narration settings (silent QA sink, not speaker hardware).
        var event_before_read: Dictionary = sorter.call("export_state")
        var read_cash: int = int(shop.get("cash"))
        var previous_speech: bool = bool(shop.get("spoken_ui"))
        var previous_narration: float = float(shop.get("narration_volume"))
        var previous_master: float = float(shop.get("master_volume"))
        shop.set("spoken_ui",true)
        shop.set("narration_volume",1.0)
        shop.set("master_volume",1.0)
        var back: Button = sorter.get("done_button")
        if root.gui_get_focus_owner()!=back or back.text!="BACK":
            issues.append("Optional event initial focus is not safe Back")
        var reader_button: Button = sorter.get("speech_button")
        if reader_button.text!="READ":
            issues.append("Optional event speaker lacks visible action name")
        shop.call("_read_focused_control")
        var spoken: String = str(shop.get("last_narration_text"))
        if not spoken.contains("Cash:") or not spoken.contains("Stored boxes: 2 of 8") or not spoken.contains("Neighbour goodwill:") or not spoken.contains("FREE RACK") or not spoken.contains("KEEP BOX"):
            issues.append("F2 did not expose named resources and both choices")
        var requests: int = int(shop.get("qa_narration_requests"))
        sorter.call("_speak_event")
        if int(shop.get("qa_narration_requests"))!=requests+1 or not str(shop.get("last_narration_text")).contains("KEEP BOX"):
            issues.append("Explicit event reader bypassed shared narrator")
        shop.set("narration_volume",0.0)
        sorter.call("_speak_event")
        if int(shop.get("qa_narration_requests"))!=requests+1:
            issues.append("Event reader ignored the independent narration mute")
        shop.set("narration_volume",1.0)
        # Controlled alternative incident: no money for inspection. The same
        # validation that disables the action supplies the spoken reason.
        sorter.set("active_id","appliance_check")
        shop.set("cash",1)
        sorter.call("_refresh_panel")
        (sorter.get("done_button") as Button).grab_focus()
        shop.call("_read_focused_control")
        spoken=str(shop.get("last_narration_text"))
        if not (sorter.get("first") as Button).disabled or not spoken.contains("Requires 2 dollars in cash") or not spoken.contains("SET ASIDE") or not spoken.contains("Cash: 1 dollar"):
            issues.append("Nonvisual event reader omitted the reason for an unavailable choice")
        var incident_zoom: Button = sorter.get("zoom_button")
        var incident_text: Label = sorter.get("detail_body")
        var incident_scroll: ScrollContainer = sorter.get("detail_scroll")
        var incident_panel: Panel = sorter.get("panel")
        var incident_fixture_before: Dictionary = sorter.call("export_state")
        if not bool(shop.get("desk_zoom_200")):
            incident_zoom.grab_focus()
            incident_zoom.pressed.emit()
        await process_frame
        await process_frame
        if not incident_scroll.visible or incident_text.get_theme_font_size("font_size")!=38 or (sorter.get("first") as Button).get_theme_font_size("font_size")!=44 or incident_panel.size!=Vector2(1160,690):
            issues.append("Incident 200% zoom did not reflow text and actual decisions")
        if not incident_text.text.contains("Requires 2 dollars in cash") or not incident_text.text.contains("SET ASIDE") or not incident_text.text.contains("Stored boxes:"):
            issues.append("Zoomed incident omitted choice reasons or named resources")
        var incident_title: Label = sorter.get("detail_heading")
        var incident_original_heading: Label = sorter.get("heading")
        if not incident_title.is_visible_in_tree() or incident_title.get_theme_font_size("font_size")!=60 or incident_original_heading.visible:
            issues.append("Enlarged incident heading did not reflow into the reading column")
        var expanded_controls: Array[Control] = []
        for child in incident_panel.get_children():
            if child is Control and child.visible:
                for prior in expanded_controls:
                    if prior.get_rect().intersects(child.get_rect()):
                        issues.append("Expanded incident controls overlap: %s and %s" % [prior.name,child.name])
                expanded_controls.append(child)
        if incident_scroll.get_v_scroll_bar().max_value<=incident_scroll.get_v_scroll_bar().page:
            issues.append("Long incident text cannot reach its continuation")
        if incident_text.get_global_rect().position.x < incident_scroll.get_global_rect().position.x + 10 or incident_text.text.contains(".. Available"):
            issues.append("Incident reading text touches focus border or has duplicate punctuation")
        var focus_requests: int = int(shop.get("qa_narration_requests"))
        incident_scroll.grab_focus()
        var auto_read: String = str(shop.get("last_narration_text"))
        if int(shop.get("qa_narration_requests")) != focus_requests + 1 or not auto_read.contains("Requires 2 dollars in cash") or not auto_read.contains("SET ASIDE") or not auto_read.contains("scrolls the text"):
            issues.append("Incident reader focus should announce options, blocked reason and scrolling once")
        var incident_scroll_key := InputEventKey.new()
        incident_scroll_key.keycode = KEY_PAGEDOWN
        incident_scroll_key.pressed = true
        if not bool(shop.call("_handle_trade_offer_scroll",incident_scroll_key)) or incident_scroll.scroll_vertical<=0:
            issues.append("Keyboard cannot scroll the enlarged incident text")
        shop.call("_read_focused_control")
        if not str(shop.get("last_narration_text")).contains("Requires 2 dollars in cash"):
            issues.append("F2 on expanded incident scroll omitted actual choices")
        if sorter.call("export_state")!=incident_fixture_before or int(shop.get("cash"))!=1:
            issues.append("Incident zoom or reading mutated the business state")
        incident_zoom.grab_focus()
        incident_zoom.pressed.emit()
        if incident_scroll.visible or incident_panel.size!=Vector2(750,526) or incident_zoom.text!="200%: OFF":
            issues.append("Incident compact UI was not restored")
        shop.set("cash",read_cash)
        sorter.set("active_id",str(event_before_read.get("active_id")))
        sorter.call("_refresh_panel")
        shop.call("_focus_menu_controls",sorter.get("panel"),"BACK")
        if sorter.call("export_state")!=event_before_read or int(shop.get("cash"))!=read_cash:
            issues.append("Reading or previewing event state changed business data")
        var before_choice: Dictionary = sorter.call("export_state")
        sorter.call("_choose", -1)
        sorter.call("_choose", 2)
        if (sorter.call("export_state") as Dictionary) != before_choice:
            issues.append("Invalid decision index changed the event")
        shop.set("qa_force_save_failure", true)
        sorter.call("_choose", 0)
        var after_choice: Dictionary = sorter.call("export_state")
        if not bool(after_choice.get("handled", false)):
            issues.append("Sorting decision should be marked resolved before saving")
        if not (sorter.get("outcome") as Label).visible or not (sorter.get("done_button") as Button).visible:
            issues.append("Sorting consequence must be shown in a persistent, visible result panel")
        var result_picture: TextureRect = sorter.get("outcome_picture") as TextureRect
        var result_number: Label = sorter.get("outcome_number") as Label
        if result_picture == null or result_number == null:
            issues.append("Outcome must have a distinct visual symbol and readable number for players who do not read")
        elif not result_picture.visible or result_picture.texture == null or not result_number.visible or result_number.text.is_empty():
            issues.append("Choice result relies on a paragraph instead of a large symbol and count")
        var retry_button: Button = sorter.get("done_button")
        if not bool(sorter.get("result_save_pending")) or retry_button.text != "RETRY SAVE":
            issues.append("Failed decision save did not expose retry")
        shop.call("_read_focused_control")
        var retry_read: String = str(shop.get("last_narration_text"))
        if not retry_read.contains("Save failed") or not retry_read.contains("already applied") or not retry_read.contains(str(sorter.get("outcome_summary"))) or retry_read.contains("First choice:"):
            issues.append("Decision result and pending save were not narrated as settled")
        incident_zoom.grab_focus()
        incident_zoom.pressed.emit()
        await process_frame
        if not incident_text.text.begins_with("SAVE FAILED") or not incident_text.text.contains("already applied") or retry_button.text!="RETRY SAVE" or (sorter.get("first") as Button).visible or (sorter.get("second") as Button).visible:
            issues.append("Expanded save-failure result missing message or shows stale decisions")
        if sorter.call("export_state")!=after_choice:
            issues.append("Zooming pending save repeated the incident")
        incident_zoom.pressed.emit()
        if incident_scroll.visible or not (sorter.get("outcome") as Label).visible:
            issues.append("Compact pending result was not restored")
        incident_zoom.pressed.emit()
        incident_scroll.grab_focus()
        var auto_retry: String = str(shop.get("last_narration_text"))
        if not auto_retry.begins_with("Save failed") or not auto_retry.contains("already applied") or auto_retry.contains("First choice:"):
            issues.append("Incident reader focus did not prioritize the settled save failure")
        incident_zoom.pressed.emit()
        var cash_after_choice: int = int(shop.get("cash"))
        var cost_after_choice: int = int(shop.get("day_cost"))
        var stock_after_choice: Array = (shop.get("stock") as Array).duplicate()
        sorter.call("_close")
        sorter.call("_close")
        if not bool(sorter.call("is_open")) or not bool(shop.call("_world_ui_blocks_gameplay")):
            issues.append("Failed save allowed leaving the result")
        if (sorter.call("export_state") as Dictionary) != after_choice or int(shop.get("cash")) != cash_after_choice or int(shop.get("day_cost")) != cost_after_choice or shop.get("stock") != stock_after_choice:
            issues.append("Save retry repeated a community transaction")
        shop.set("qa_force_save_failure", false)
        if not bool(sorter.call("_retry_result_save")) or bool(sorter.get("result_save_pending")) or retry_button.text != "CONTINUE":
            issues.append("Successful save retry did not restore continuation")
        var original_boxes: int = int(after_choice.get("boxes", 0))
        var original_goodwill: int = int(after_choice.get("goodwill", 0))
        sorter.call("_choose", 0)
        var twice: Dictionary = sorter.call("export_state")
        if int(twice.get("boxes", 0)) != original_boxes or int(twice.get("goodwill", 0)) != original_goodwill:
            issues.append("One event must not reward the same choice twice")
        sorter.call("import_state", after_choice, int(shop.get("day")), int(shop.get("total_sales")))
        var restored: Dictionary = sorter.call("export_state")
        if restored != after_choice:
            issues.append("Sorting outcome was not restored by save-data import")
        # Imported and updated states use the same eight prebuilt boxes.
        var visual_probe: Dictionary = after_choice.duplicate(true)
        visual_probe["boxes"] = 5
        sorter.call("import_state", visual_probe, int(shop.get("day")), int(shop.get("total_sales")))
        shown = 0
        for box in display_boxes:
            shown += int(box.visible)
        if shown != 5:
            issues.append("Imported storage did not show five boxes")
        sorter.call("import_state", after_choice, int(shop.get("day")), int(shop.get("total_sales")))
        shown = 0
        for box in display_boxes:
            shown += int(box.visible)
        if shown != original_boxes or shop.get("sorting_display_boxes") != display_boxes:
            issues.append("Storage restore did not reuse and synchronize display nodes")
        sorter.call("_close")
        if not (shop.get("desk_ui") as Panel).visible:
            issues.append("Closing optional incident should return to the shop desk")
        shop.set("spoken_ui",previous_speech)
        shop.set("narration_volume",previous_narration)
        shop.set("master_volume",previous_master)
        print("INCIDENT SPEECH QA: safe focus, two choices, named resources, shared mute, unavailable reason, retry and read-only accounting checked; INCIDENT REFLOW QA: 200% text, keyboard scroll, F2, compact/retry restore")
        # Paid cleanup must also remain a single transaction across save failure.
        sorter.call("import_state", {"active_id":"","handled":true,"boxes":2,"goodwill":0,"outcome":""}, int(shop.get("day")), int(shop.get("total_sales")))
        sorter.call("open")
        var cash_before_cleanup: int = int(shop.get("cash"))
        shop.set("qa_force_save_failure", true)
        sorter.call("_choose", 1)
        var cleanup_read: String = str(sorter.call("accessible_context_text"))
        if not cleanup_read.contains("Stored boxes decreased by 1.") or not cleanup_read.contains("Cash decreased by 1 dollar."):
            issues.append("Paid cleanup omitted fee or box change from narration")
        print("INCIDENT FOCUS QA: automatic decision and retry context, paid cleanup fee and storage changes checked")
        sorter.call("_choose", 1)
        sorter.call("_close")
        if int(shop.get("cash")) != cash_before_cleanup - 1 or int(sorter.get("backroom_boxes")) != 1 or not bool(sorter.call("is_open")):
            issues.append("Paid cleanup was repeated or dismissed before save")
        shop.set("qa_force_save_failure", false)
        sorter.call("_close")
        if bool(sorter.call("is_open")) or not (shop.get("desk_ui") as Panel).visible or int(shop.get("cash")) != cash_before_cleanup - 1:
            issues.append("Paid cleanup recovery did not return safely")
        # Pixel review caught a zero result counter when Set Aside increased
        # actual stored boxes. Assert named delta, image, and state here.
        sorter.call("import_state", {"active_id":"appliance_check","handled":false,"boxes":0,"goodwill":0,"outcome":""}, int(shop.get("day")), int(shop.get("total_sales")))
        sorter.call("open")
        var appliance_cash: int = int(shop.get("cash"))
        sorter.call("_choose",1)
        var appliance_number: Label = sorter.get("outcome_number")
        var appliance_picture: TextureRect = sorter.get("outcome_picture")
        if int(sorter.get("backroom_boxes")) != 1 or int(shop.get("cash")) != appliance_cash or appliance_number.text != "1" or not appliance_number.tooltip_text.contains("Stored boxes increased by 1") or appliance_picture.texture == null or not appliance_picture.texture.resource_path.ends_with("box.svg"):
            issues.append("Appliance Set Aside result did not match actual box delta")
        if not str(sorter.call("accessible_context_text")).contains("Stored boxes increased by 1"):
            issues.append("Appliance result delta missing from narration")
        sorter.call("_close")
        print("INCIDENT METRIC QA: actual Set Aside added one box, correct icon/count/narration, no cash change")
        # Unpriced and keepsake cases should never sell a privately owned or unchecked item.
        for index in range(1, 7):
            shop.call("_advance_day")
        var current_event: Dictionary = sorter.call("export_state")
        if int(current_event.get("goodwill", 0)) < 0 or int(current_event.get("goodwill", 0)) > 12:
            issues.append("Goodwill should be bounded")
        if int(current_event.get("boxes", 0)) < 0 or int(current_event.get("boxes", 0)) > 8:
            issues.append("Backroom must never exceed physical storage limit")
        shop.call("_new_game")
        for box in display_boxes:
            if box.visible:
                issues.append("New game retained previous sorting boxes")
    # Existing 23 native QA suites remain unchanged in number.
    if issues.is_empty():
        print("QA 0156 PASSED: picture HUD preferences, low-frequency events, visitor negotiation and stock accounting, and varied adjacent character appearances")
        quit(0)
    else:
        for issue in issues:
            push_error("QA 0156 FAILED: " + issue)
        quit(1)
