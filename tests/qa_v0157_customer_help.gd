extends SceneTree
## Native Godot QA: no forced modal, safe substitute, no phantom sales.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var packed: PackedScene = load("res://main.tscn") as PackedScene
    if packed == null:
        push_error("QA CUSTOMER HELP 0157 FAILED: scene missing")
        quit(1)
        return
    var shop: Node = packed.instantiate()
    shop.set("qa_mode", true) # Protect local player settings and saves before _ready().
    root.add_child(shop)
    await process_frame
    shop.set("qa_mode", true)
    shop.call("_new_game")
    var failures: Array[String] = []
    # Real catalog: book set index 1 and table lamp index 2 share category 1.
    var inventory: Array = shop.get("stock")
    inventory[2] = 1
    shop.set("stock", inventory)
    shop.call("_spawn_customer")
    shop.set("customer_target", 1)
    shop.set("customer_budget", 40)
    var customer: Node3D = shop.get("customer")
    var player: CharacterBody3D = shop.get("player")
    customer.global_position = player.global_position
    shop.set("customer_phase", "needs_help")
    if int(shop.call("_find_customer_alternative")) != 2:
        failures.append("Did not find a real in-stock same-category substitute")
    var before_cash: int = int(shop.get("cash"))
    shop.call("_assist_customer")
    if int(shop.get("customer_target")) != 2 or str(shop.get("customer_phase")) != "enter":
        failures.append("Shopper was not routed to the alternative item")
    if int(shop.get("total_assisted_shoppers")) != 1:
        failures.append("Assistance was not recorded once")
    if int(shop.get("cash")) != before_cash:
        failures.append("Assisting a shopper should not charge cash automatically")
    shop.call("_assist_customer")
    if int(shop.get("total_assisted_shoppers")) != 1:
        failures.append("Multiple presses duplicated a help action")
    shop.set("customer_target", 1)
    shop.set("customer_phase", "needs_help")
    inventory = shop.get("stock")
    inventory[2] = 0
    shop.set("stock", inventory)
    shop.call("_assist_customer")
    if int(shop.get("total_assisted_shoppers")) != 1 or int(shop.get("cash")) != before_cash:
        failures.append("An unavailable substitute caused a phantom transaction")
    # Relaxed play must not silently expire a pending request.
    shop.set("customer_phase", "needs_help")
    shop.set("customer_wait", 2.0)
    shop.set("relaxed_mode", true)
    shop.call("_update_customer", 10.0)
    if str(shop.get("customer_phase")) != "needs_help" or not is_equal_approx(float(shop.get("customer_wait")), 2.0):
        failures.append("Relaxed mode expired a customer request")
    shop.set("relaxed_mode", false)
    shop.call("_update_customer", 1.0)
    if not is_equal_approx(float(shop.get("customer_wait")), 1.0):
        failures.append("Standard mode did not advance customer wait")
    # The desk alternative must preserve the same trade rules without requiring movement.
    inventory = shop.get("stock")
    inventory[2] = 1
    shop.set("stock", inventory)
    shop.set("customer_target", 1)
    shop.set("customer_budget", 40)
    shop.set("customer_phase", "needs_help")
    customer.global_position = player.global_position + Vector3(10.0, 0.0, 0.0)
    shop.call("_assist_customer")
    if str(shop.get("customer_phase")) != "needs_help":
        failures.append("Physical assistance worked outside its permitted range")
    shop.call("_assist_customer", true)
    if int(shop.get("customer_target")) != 2 or str(shop.get("customer_phase")) != "enter":
        failures.append("Desk alternative did not route shopper without movement")
    if int(shop.get("total_assisted_shoppers")) != 2 or int(shop.get("cash")) != before_cash:
        failures.append("Desk alternative changed cash or duplicated assistance")
    # Restocking or repricing the original gives the player a genuine choice.
    shop.call("_new_game")
    inventory = shop.get("stock")
    inventory[1] = 1
    inventory[2] = 1
    shop.call("_spawn_customer")
    shop.set("customer_target", 1)
    shop.set("customer_budget", 100)
    shop.set("customer_phase", "needs_help")
    shop.set("desk_alternative_index", -1)
    var choices: Array = shop.call("_customer_help_choices")
    if choices.size() < 2 or choices[0] != 1 or not choices.has(2):
        failures.append("Restocked original and substitute were not both offered")
    shop.call("_toggle_desk")
    var caption: Label = shop.get("desk_feature_caption")
    var picture: TextureRect = shop.get("desk_feature_picture")
    var requested_picture: Texture2D = picture.texture
    if int(shop.get("desk_alternative_index")) != 1 or not caption.text.contains("Available now"):
        failures.append("Restocked original was not the default choice")
    shop.call("_cycle_desk_alternative")
    if int(shop.get("desk_alternative_index")) != 2 or picture.texture == requested_picture:
        failures.append("Alternative choice did not update its image")
    shop.call("_cycle_desk_alternative")
    shop.call("_assist_from_desk")
    if str(shop.get("customer_phase")) != "pickup" or int(shop.get("customer_target")) != 1 or int(shop.get("cash")) != 80 or int(shop.get("total_sales")) != 0:
        failures.append("Original assistance did not preserve item and checkout rules")
    shop.call("_toggle_desk")
    shop.set("customer_phase", "needs_help")
    shop.call("_assist_customer", true, 2)
    if int(shop.get("customer_target")) != 2 or str(shop.get("customer_phase")) != "enter":
        failures.append("Explicit substitute selection was overridden by original")
    shop.set("customer_target", 1)
    shop.set("customer_phase", "needs_help")
    var current_prices: Array = shop.get("prices")
    current_prices[1] = 999
    shop.call("_assist_customer", true, 1)
    if str(shop.get("customer_phase")) != "needs_help" or int(shop.get("cash")) != 80:
        failures.append("Stale original selection was accepted")
    # Exercise the actual browse branch without substitutes. Day one remains
    # unchanged, and deterministic QA picks a random seed that offers help.
    shop.call("_new_game")
    shop.set("day", 2)
    shop.set("tutorial_active", false)
    shop.call("_spawn_customer")
    shop.set("customer_target", 1)
    shop.set("customer_budget", 100)
    shop.set("customer_phase", "browse")
    shop.set("customer_wait", 0.0)
    if not bool(shop.call("_can_recover_customer_request")) or int(shop.call("_find_customer_alternative")) != -1:
        failures.append("Empty restockable request not recognized")
    var generator: RandomNumberGenerator = shop.get("rng")
    for seed_value in range(100):
        generator.seed = seed_value
        if generator.randf() < 0.28:
            generator.seed = seed_value
            break
    shop.call("_update_customer", 0.1)
    if str(shop.get("customer_phase")) != "needs_help":
        failures.append("Restockable request did not enter actual help state")
    shop.call("_toggle_desk")
    var help_button: Button = shop.get("desk_assist_button")
    if help_button.text != "LET SHOPPER GO":
        failures.append("No-stock request did not offer explicit release")
    var recovery_caption: Label = shop.get("desk_feature_caption")
    if not recovery_caption.text.contains("Budget $100") or not recovery_caption.text.contains("FIND ITEM: buy and stock"):
        failures.append("Recoverable request did not explain budget and next action")
    var request_snapshot: Dictionary = shop.call("_build_save_payload")
    shop.call("_refresh_ui")
    if (shop.call("_build_save_payload") as Dictionary) != request_snapshot:
        failures.append("Customer help refresh changed live progress")
    shop.call("_buy_product", 1)
    if not recovery_caption.text.contains("FIND ITEM: place item"):
        failures.append("Carried requested item did not explain placement")
    shop.call("_stock_from_desk", 1)
    if help_button.text != "USE REQUESTED ITEM":
        failures.append("Actual restock did not restore requested item option")
    if not recovery_caption.text.contains("Available now") or not help_button.tooltip_text.contains("Budget $100"):
        failures.append("Restored request did not explain offer and budget")
    var restock_cash: int = int(shop.get("cash"))
    shop.call("_assist_from_desk")
    if str(shop.get("customer_phase")) != "pickup" or int(shop.get("cash")) != restock_cash or int(shop.get("total_sales")) != 0:
        failures.append("Restocking help bypassed checkout")
    shop.call("_new_game")
    shop.set("customer_target", 1)
    shop.set("customer_budget", 100)
    shop.set("cash", 0)
    if bool(shop.call("_can_recover_customer_request")):
        failures.append("Unfunded restock was presented as recoverable")
    shop.set("carrying", 1)
    if not bool(shop.call("_can_recover_customer_request")):
        failures.append("Already carried requested item should be recoverable")
    # The requested SKU may be hidden on the third catalogue page.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("day", 2)
    shop.call("_spawn_customer")
    shop.set("customer_target", 22)
    shop.set("customer_budget", 100)
    shop.set("customer_phase", "needs_help")
    shop.set("desk_page", 0)
    shop.call("_toggle_desk")
    var find_button: Button = shop.get("desk_find_request")
    var before_jump_cash: int = int(shop.get("cash"))
    var before_jump_stock: Array = (shop.get("stock") as Array).duplicate()
    if not find_button.visible or find_button.text != "FIND ITEM":
        failures.append("Find Item shortcut not exposed during customer help")
    find_button.pressed.emit()
    var rows: Array = shop.get("desk_rows")
    var requested_row: Dictionary = rows[4]
    if int(shop.get("desk_page")) != 2 or not bool(shop.get("desk_show_all")) or not (requested_row["card"] as Panel).visible or not (requested_row["name"] as Label).text.contains("Soft Cushion"):
        failures.append("Shortcut did not reveal exact hidden requested product")
    if find_button.text != "BACK TO HELP" or int(shop.get("cash")) != before_jump_cash or shop.get("stock") != before_jump_stock:
        failures.append("Catalogue navigation changed economy or lacked reversible return")
    find_button.pressed.emit()
    if bool(shop.get("desk_show_all")) or not (shop.get("desk_assist_button") as Button).visible:
        failures.append("Return shortcut failed to restore help choices")
    # Price recovery exposes the existing price controls, without changing price.
    inventory = shop.get("stock")
    inventory[22] = 1
    var price_list: Array = shop.get("prices")
    price_list[22] = 50
    shop.set("customer_budget", 20)
    shop.set("desk_advanced", false)
    shop.call("_refresh_ui")
    find_button.pressed.emit()
    if not (requested_row["minus"] as Button).visible or int(price_list[22]) != 50:
        failures.append("Price shortcut did not reveal adjustment or changed price automatically")
    shop.set("customer_phase", "pickup")
    shop.call("_refresh_ui")
    if find_button.visible:
        failures.append("Find Item remained visible after help ended")
    # In-world restocking must work even while the waiting shopper is close.
    # SKU 22 is unavailable on day 2 (22 + 2 is divisible by 4).
    # Choose a real supplier day rather than bypassing the purchase rules.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("day", 3)
    shop.call("_spawn_customer")
    shop.set("customer_target", 22)
    shop.set("customer_budget", 100)
    shop.set("customer_phase", "needs_help")
    shop.set("picture_guides", true)
    var marker: Label3D = shop.get("stock_wayfinder")
    shop.call("_refresh_world_wayfinder")
    var requested_slot: int = int(shop.call("_product_shelf", 22))
    if not marker.visible or not marker.text.contains("REQUEST") or int(shop.call("_world_shelf_product", requested_slot)) != 22:
        failures.append("World request marker or exact shelf SKU missing")
    if not bool(shop.call("_supplier_available", 22)):
        failures.append("World restocking fixture must have real supplier stock")
    shop.call("_buy_product", 22)
    if int(shop.get("carrying")) != 22:
        failures.append("World restocking fixture could not purchase requested item")
    shop.call("_refresh_world_wayfinder")
    if not marker.text.contains("PLACE"):
        failures.append("Carried stock did not take priority over request marker")
    var live_customer: Node3D = shop.get("customer")
    var arrival: Vector3 = shop.call("_customer_shelf_arrival", requested_slot)
    player.position = arrival + Vector3(0, 0.12, 0)
    player.rotation = Vector3.ZERO
    live_customer.position = arrival
    shop.call("_refresh_context_action_hint")
    if not (shop.get("context_action_key") as Label).text.contains("PLACE"):
        failures.append("Nearby customer obscured the physical stock prompt")
    shop.call("_interact_shelf")
    if int(shop.get("carrying")) != -1 or int((shop.get("stock") as Array)[22]) != 1 or (shop.get("desk_ui") as Panel).visible:
        failures.append("Physical restock opened help instead of placing stock")
    shop.call("_refresh_world_wayfinder")
    if not marker.visible or not marker.text.contains("REQUEST"):
        failures.append("Request marker did not resume after stocking")
    shop.call("_toggle_desk")
    shop.call("_refresh_world_wayfinder")
    if marker.visible:
        failures.append("Request marker remained visible behind desk")
    shop.call("_toggle_desk")
    shop.set("picture_guides", false)
    shop.call("_refresh_world_wayfinder")
    if marker.visible:
        failures.append("Request marker ignored picture guide preference")
    shop.set("picture_guides", true)
    shop.set("customer_phase", "pickup")
    shop.call("_refresh_world_wayfinder")
    if marker.visible or int(shop.call("_world_shelf_product", requested_slot)) != 22:
        failures.append("Request marker persisted after help or shelf lost stocked item")
    # Resolve the actual waiting state, including its visible request cues.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.call("_spawn_customer")
    shop.set("customer_target", 1)
    shop.set("customer_budget", 100)
    inventory = shop.get("stock")
    inventory[1] = 1
    shop.call("_start_customer_help")
    var reaction: Label3D = shop.get("shopper_reaction")
    var speech: Label3D = shop.get("shopper_speech")
    var help_pad := InputEventJoypadButton.new()
    help_pad.button_index = JOY_BUTTON_A
    help_pad.pressed = true
    shop.call("_track_tutorial_input", help_pad)
    if reaction.text != "A ?":
        failures.append("Shopper help cue did not switch to gamepad")
    var help_key := InputEventKey.new()
    help_key.keycode = KEY_E
    help_key.pressed = true
    shop.call("_track_tutorial_input", help_key)
    if reaction.text != "E ?":
        failures.append("Shopper help cue did not return to keyboard")
    var initial_cash: int = int(shop.get("cash"))
    shop.call("_assist_customer", true, 1)
    if reaction.text != "+" or not speech.text.contains("Thank you") or str(shop.get("customer_phase")) != "pickup":
        failures.append("Resolved request retained the help cue")
    if int(shop.get("cash")) != initial_cash or int(inventory[1]) != 1:
        failures.append("Resolved request settled before checkout")
    shop.call("_start_customer_help")
    shop.set("relaxed_mode", false)
    shop.set("spoken_ui", false)
    shop.call("_update_customer", 21.0)
    if reaction.text != "+" or not speech.text.contains("Thank you") or str(shop.get("customer_phase")) != "pickup":
        failures.append("Timed-out but restored request retained the help cue")
    # SKU 10 shares the physical shelf of SKU 1 and is in the same category.
    inventory[10] = 1
    var waiting_actor: Node3D = shop.get("customer")
    var original_slot: int = int(shop.call("_product_shelf", 1))
    waiting_actor.position = shop.call("_customer_shelf_arrival", original_slot)
    var still_position: Vector3 = waiting_actor.position
    shop.call("_start_customer_help")
    shop.call("_assist_customer", true, 10)
    if str(shop.get("customer_phase")) != "face_shelf" or not (shop.get("customer_route") as Array).is_empty() or waiting_actor.position != still_position:
        failures.append("Same-display substitute triggered an unnecessary walk")
    if int(shop.get("cash")) != initial_cash or int(inventory[10]) != 1:
        failures.append("Same-display selection bypassed checkout")
    # A player who has restocked the exact requested item can now answer
    # the shopper in-world without opening the catalogue.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("picture_guides", true)
    shop.call("_spawn_customer")
    shop.set("customer_target", 1)
    shop.set("customer_budget", 100)
    inventory = shop.get("stock")
    inventory[1] = 1
    inventory[10] = 1
    waiting_actor = shop.get("customer")
    waiting_actor.position = shop.call("_customer_shelf_arrival", 1)
    player.position = waiting_actor.position + Vector3(0.0, 0.12, 0.0)
    player.rotation = Vector3.ZERO
    shop.call("_start_customer_help")
    shop.call("_refresh_ui")
    if not (shop.get("context_action_key") as Label).text.contains("FOUND IT"):
        failures.append("Direct requested-item action did not explain itself")
    initial_cash = int(shop.get("cash"))
    shop.call("_interact_shelf")
    if (shop.get("desk_ui") as Panel).visible or str(shop.get("customer_phase")) != "pickup" or int(shop.get("customer_target")) != 1:
        failures.append("Direct assistance opened menu or changed the requested item")
    if int(shop.get("cash")) != initial_cash or int(inventory[1]) != 1 or int(inventory[10]) != 1:
        failures.append("Direct assistance settled an unpaid transaction")
    # If the exact request is unavailable, E must still open the menu
    # rather than silently selecting the alternative or rejecting the shopper.
    inventory[1] = 0
    shop.call("_start_customer_help")
    shop.call("_interact_shelf")
    if not (shop.get("desk_ui") as Panel).visible or str(shop.get("customer_phase")) != "needs_help":
        failures.append("Unavailable request did not retain explicit choice menu")
    # Count community service only after the actual checkout, not on
    # selecting a suggestion. Exercise both original and alternative paths.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.call("_spawn_customer")
    inventory = shop.get("stock")
    inventory[1] = 1
    shop.set("customer_target", 1)
    shop.set("customer_budget", 100)
    shop.call("_start_customer_help")
    shop.call("_assist_customer", true, 1)
    var note_cards: Array = shop.get("community_note_cards")
    if note_cards.size() != 3:
        failures.append("Community board needs three persistent cards")
    for card in note_cards:
        if card.visible or card is CollisionObject3D:
            failures.append("Unearned note or colliding wall decoration")
    if int(shop.get("total_helped_sales")) != 0:
        failures.append("Assistance counted before payment")
    shop.set("customer_phase", "pay")
    shop.set("customer_wait", 0.0)
    shop.call("_update_customer", 0.1)
    if int(shop.get("total_helped_sales")) != 1 or int(shop.get("day_helped_sales")) != 1 or not str(shop.get("last_status_message")).contains("HELPED & SOLD"):
        failures.append("Original request checkout was not credited")
    if note_cards.size() == 3 and (not note_cards[0].visible or note_cards[1].visible or note_cards[2].visible):
        failures.append("First assisted checkout did not unlock only the first note")
    if not str(shop.get("last_status_message")).contains("New neighbour note"):
        failures.append("Newly earned note did not announce its location")
    shop.call("_dismiss_customer")
    shop.call("_spawn_customer")
    inventory[10] = 1
    shop.set("customer_target", 1)
    shop.set("customer_budget", 100)
    shop.call("_start_customer_help")
    shop.call("_assist_customer", true, 10)
    if int(shop.get("total_helped_sales")) != 1:
        failures.append("Substitute counted before checkout")
    shop.set("customer_phase", "pay")
    shop.set("customer_wait", 0.0)
    shop.call("_update_customer", 0.1)
    if int(shop.get("total_helped_sales")) != 2:
        failures.append("Substitute checkout was not credited")
    shop.call("_dismiss_customer")
    shop.call("_spawn_customer")
    inventory[1] = 1
    shop.set("customer_target", 1)
    shop.set("customer_budget", 100)
    shop.call("_start_customer_help")
    shop.call("_assist_customer", true, 1)
    shop.set("customer_budget", 0)
    shop.set("customer_phase", "pay")
    shop.set("customer_wait", 0.0)
    shop.call("_update_customer", 0.1)
    if int(shop.get("total_helped_sales")) != 2:
        failures.append("Failed checkout incorrectly earned assistance credit")
    shop.call("_dismiss_customer")
    shop.call("_spawn_customer")
    shop.set("customer_target", 1)
    shop.set("customer_budget", 100)
    shop.set("customer_phase", "pay")
    shop.set("customer_wait", 0.0)
    shop.call("_update_customer", 0.1)
    if int(shop.get("total_helped_sales")) != 2:
        failures.append("Ordinary shopper inherited previous assistance credit")
    var helped_save: Dictionary = shop.call("_build_save_payload")
    if not bool(shop.call("_apply_save_payload", helped_save)) or int(shop.get("total_helped_sales")) != 2 or int(shop.get("day_helped_sales")) != 2:
        failures.append("Assisted checkout counters did not round trip")
    shop.call("_finish_day")
    var history: Array = shop.get("daily_history")
    if history.is_empty() or int(history.back().get("helped_sales", -1)) != 2:
        failures.append("Daily report lost assisted checkout totals")
    shop.call("_close_report")
    if int(shop.get("day_helped_sales")) != 0 or int(shop.get("total_helped_sales")) != 2:
        failures.append("Day rollover did not preserve lifetime assisted checkouts")
    helped_save.erase("day_helped_sales")
    helped_save.erase("total_helped_sales")
    if not bool(shop.call("_apply_save_payload", helped_save)) or int(shop.get("total_helped_sales")) != 0:
        failures.append("Legacy save fabricated assisted checkout totals")
    for card in note_cards:
        if card.visible:
            failures.append("Legacy save incorrectly retained earned notes")
    # Check later milestones using a valid saved lifetime total; no economy
    # mutation is needed to exercise the derived visual state.
    helped_save["total_sales"] = 5
    helped_save["total_helped_sales"] = 3
    if not bool(shop.call("_apply_save_payload", helped_save)):
        failures.append("Milestone fixture failed to restore")
    if note_cards.size() == 3 and (not note_cards[0].visible or not note_cards[1].visible or note_cards[2].visible):
        failures.append("Three assisted checkouts did not reveal two notes")
    helped_save["total_helped_sales"] = 5
    shop.call("_apply_save_payload", helped_save)
    for card in note_cards:
        if not card.visible:
            failures.append("Five assisted checkouts did not reveal all notes")
    shop.call("_new_game")
    if (shop.get("community_note_cards") as Array) != note_cards:
        failures.append("Community cards were unnecessarily recreated")
    for card in note_cards:
        if card.visible:
            failures.append("New game retained a previously earned note")
    # Reading is an optional, non-modal, repeatable world interaction.
    shop.set("tutorial_active", false)
    shop.set("picture_guides", true)
    shop.set("total_helped_sales", 3)
    shop.set("total_sales", 5)
    shop.call("_refresh_community_notes")
    player.position = Vector3(-6.7, 0.12, 6.65)
    player.rotation.y = PI
    if not bool(shop.call("_can_read_community_notes")):
        failures.append("Nearby player facing note board cannot read")
    shop.call("_refresh_ui")
    if not (shop.get("context_action_key") as Label).text.contains("READ NOTES"):
        failures.append("Note board lacks contextual prompt")
    initial_cash = int(shop.get("cash"))
    shop.call("_interact_shelf")
    if not str(shop.get("last_status_message")).contains("THANK YOU (1/2)"):
        failures.append("First earned note was not read")
    shop.call("_interact_shelf")
    if not str(shop.get("last_status_message")).contains("A KIND SHOP (2/2)"):
        failures.append("Second earned note was not read")
    shop.call("_interact_shelf")
    if not str(shop.get("last_status_message")).contains("THANK YOU (1/2)"):
        failures.append("Note reader did not wrap or exposed locked card")
    if int(shop.get("cash")) != initial_cash or int(shop.get("total_helped_sales")) != 3 or (shop.get("desk_ui") as Panel).visible:
        failures.append("Reading notes changed economy or opened a menu")
    player.rotation.y = 0.0
    if bool(shop.call("_can_read_community_notes")):
        failures.append("Note interaction allowed facing away")
    player.rotation.y = PI
    shop.set("carrying", 0)
    if bool(shop.call("_can_read_community_notes")):
        failures.append("Note reader interrupted carrying goods")
    shop.set("carrying", -1)
    shop.call("_toggle_desk")
    if bool(shop.call("_can_read_community_notes")):
        failures.append("Note reader available behind desk")
    shop.call("_toggle_desk")
    shop.set("picture_guides", false)
    shop.call("_refresh_ui")
    if not (shop.get("hud_help_panel") as Panel).visible or not (shop.get("hud_hint") as Label).text.contains("READ NEIGHBOUR NOTES"):
        failures.append("Text-only note interaction hint missing")
    # Returning residents remember only a real completed assisted purchase.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.call("_spawn_customer")
    var remembered_buyer: int = int(shop.get("last_customer_appearance"))
    inventory = shop.get("stock")
    inventory[1] = 2
    shop.set("customer_target", 1)
    shop.set("customer_budget", 100)
    shop.call("_start_customer_help")
    shop.call("_assist_customer", true, 1)
    if (shop.get("customer_last_purchase_helped") as Array)[remembered_buyer]:
        failures.append("Pending help created a premature resident memory")
    shop.set("customer_phase", "pay")
    shop.set("customer_wait", 0.0)
    shop.call("_update_customer", 0.1)
    if not (shop.get("customer_last_purchase_helped") as Array)[remembered_buyer]:
        failures.append("Assisted checkout did not create resident memory")
    var greeting: String = shop.call("_shopper_greeting", remembered_buyer, true, "Retro Radio")
    if not greeting.contains("Thanks for your help last time") or not greeting.contains("Retro Radio"):
        failures.append("Return greeting omitted remembered help or new request")
    for avatar in range(6):
        if avatar != remembered_buyer and (shop.get("customer_last_purchase_helped") as Array)[avatar]:
            failures.append("Assisted purchase memory leaked to another resident")
    var memory_save: Dictionary = shop.call("_build_save_payload")
    shop.call("_dismiss_customer")
    shop.call("_new_game")
    if not bool(shop.call("_apply_save_payload", memory_save)) or not (shop.get("customer_last_purchase_helped") as Array)[remembered_buyer]:
        failures.append("Resident help memory did not survive save restoration")
    # Simulate the same resident's later ordinary checkout.
    shop.call("_spawn_customer")
    shop.set("last_customer_appearance", remembered_buyer)
    shop.set("customer_target", 1)
    shop.set("customer_budget", 100)
    shop.set("customer_phase", "pay")
    shop.set("customer_wait", 0.0)
    shop.call("_update_customer", 0.1)
    if (shop.get("customer_last_purchase_helped") as Array)[remembered_buyer]:
        failures.append("Ordinary purchase did not replace previous help memory")
    if str(shop.call("_shopper_greeting", remembered_buyer, true, "Retro Radio")).contains("Thanks for your help last time"):
        failures.append("Greeting inaccurately described the latest ordinary purchase")
    memory_save.erase("customer_last_purchase_helped")
    shop.call("_apply_save_payload", memory_save)
    for remembered in (shop.get("customer_last_purchase_helped") as Array):
        if remembered:
            failures.append("Legacy save fabricated personal assistance memories")
    if failures.is_empty():
        print("QA CUSTOMER HELP 0157 PASSED: in-person optional assistance, in-stock substitutions, no duplicate offers or unwanted charges")
        quit(0)
    else:
        for failure in failures:
            push_error("QA CUSTOMER HELP 0157 FAILED: " + failure)
        quit(1)
