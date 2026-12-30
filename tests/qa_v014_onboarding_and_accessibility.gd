extends SceneTree
const PAD_PROFILE_TEST = preload("res://scripts/controller_profile.gd")
## Requires Godot 4.x with editor imports complete.
## godot --headless --path . --script res://tests/qa_v014_onboarding_and_accessibility.gd
## Test mode: no gameplay / audio-preference saves written to user's files.

func _initialize() -> void:
    call_deferred("_run")

func _check(value: bool, description: String, errors: Array[String]) -> void:
    if not value:
        errors.append(description)

func _run() -> void:
    var scene: PackedScene = load("res://main.tscn") as PackedScene
    if scene == null:
        push_error("Cannot open main scene")
        quit(1)
        return
    var shop: Node = scene.instantiate()
    shop.set("qa_mode", true) # Protect local player settings and saves before _ready().
    root.add_child(shop)
    await process_frame
    shop.set("qa_mode", true)
    shop.call("_new_game")
    var problems: Array[String] = []
    _qa_volume_slider_theme(shop,problems)
    _check(bool(shop.get("tutorial_active")), "New Game should start the tutorial", problems)
    _check(int(shop.get("tutorial_step")) == 0, "Step 0 should teach the desk", problems)
    var tutorial_key: Label = shop.get("tutorial_keycap")
    var tutorial_read: Button = shop.get("tutorial_hear_button")
    shop.set("tutorial_uses_controller", false)
    shop.call("_refresh_tutorial_ui")
    _check(tutorial_key.text == "TAB" and tutorial_read.text.contains("F2"), "Keyboard tutorial prompts missing", problems)
    var drift := InputEventJoypadMotion.new()
    drift.axis = JOY_AXIS_LEFT_X
    drift.axis_value = 0.1
    shop.call("_track_tutorial_input", drift)
    _check(tutorial_key.text == "TAB", "Controller drift changed instructional device", problems)
    var guide_pad := InputEventJoypadButton.new()
    guide_pad.button_index = JOY_BUTTON_X
    guide_pad.pressed = true
    shop.call("_track_tutorial_input", guide_pad)
    _check(tutorial_key.text == "X" and tutorial_read.text.contains("Y") and str(shop.call("_tutorial_instruction", true)).contains("Press X"), "Controller guide and speech disagree", problems)
    guide_pad.pressed = false
    shop.call("_track_tutorial_input", guide_pad)
    _check(tutorial_key.text == "X", "Controller release changed prompts", problems)
    var guide_keyboard := InputEventKey.new()
    guide_keyboard.keycode = KEY_TAB
    guide_keyboard.pressed = true
    shop.call("_track_tutorial_input", guide_keyboard)
    _check(tutorial_key.text == "TAB", "Keyboard did not restore its tutorial prompts", problems)
    # Practise actual pose changes without changing commerce progress.
    shop.call("_open_help")
    var practice_button: Button = shop.get("help_practice_button")
    var help_scroll: ScrollContainer = shop.get("help_guide_scroll")
    _check(help_scroll.focus_mode == Control.FOCUS_ALL, "Help guide must be reachable by keyboard/controller", problems)
    help_scroll.grab_focus()
    _check(root.gui_get_focus_owner() == help_scroll and not help_scroll.focus_next.is_empty(), "Help text is outside the menu focus chain", problems)
    _check((shop.get("help_guide_text") as Label).text.contains("CONTROLLER"), "Help omitted controller instructions", problems)
    _check(practice_button.visible and practice_button.focus_mode != Control.FOCUS_NONE, "Control practice must be accessible through Help", problems)
    var saved_cash: int = int(shop.get("cash"))
    var saved_stock: Array = (shop.get("stock") as Array).duplicate()
    var saved_prices: Array = (shop.get("prices") as Array).duplicate()
    var saved_clock: float = float(shop.get("day_clock"))
    var saved_timer: float = float(shop.get("customer_timer"))
    practice_button.pressed.emit()
    _check(int(shop.get("control_practice_stage")) == 1 and tutorial_key.text == "WASD / ARROWS", "Practice must begin with walking", problems)
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("large_text", true)
    shop.call("_apply_accessibility")
    var practice_body: Label = shop.get("tutorial_body")
    var practice_panel: Panel = shop.get("tutorial_panel")
    _check(practice_body.position.y + practice_body.size.y <= tutorial_read.position.y, "Large-text practice instruction overlaps its read button", problems)
    _check(tutorial_read.position.y + tutorial_read.size.y <= practice_panel.size.y, "Practice read button extends beyond panel", problems)
    var practice_skip: Button = shop.get("tutorial_skip_button")
    _check(practice_skip.position.y + practice_skip.size.y <= practice_panel.size.y, "Practice exit button extends beyond panel", problems)
    _check(practice_panel.size.y >= maxf(tutorial_read.position.y + tutorial_read.size.y, practice_skip.position.y + practice_skip.size.y) + 8.0, "Practice panel lost bottom padding", problems)
    # A repeated frame should neither relayout nor hide/show the active practice panel.
    shop.call("_refresh_tutorial_ui")
    var layout_before: int = int(shop.get("tutorial_layout_passes"))
    var practice_visibility_changes: Array[int] = [0]
    practice_panel.visibility_changed.connect(func(): practice_visibility_changes[0] += 1)
    var practice_texture: Texture2D = (shop.get("tutorial_icon") as TextureRect).texture
    for frame_index in range(120):
        shop.call("_hide_world_guides", true)
        shop.call("_refresh_tutorial_ui")
    _check(int(shop.get("tutorial_layout_passes")) == layout_before, "Unchanged practice frames performed redundant layout", problems)
    _check(practice_visibility_changes[0] == 0 and practice_panel.visible, "Unchanged practice frames toggled guide visibility", problems)
    _check((shop.get("tutorial_icon") as TextureRect).texture == practice_texture, "Practice icon changed without new instruction", problems)
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    _check(int(shop.get("tutorial_layout_passes")) > layout_before, "Accessibility change must invalidate layout cache", problems)
    shop.call("_advance_control_practice")
    _check(int(shop.get("control_practice_stage")) == 1, "Stationary player completed movement practice", problems)
    shop.call("_advance_day_clock", 500.0)
    shop.call("_advance_customer_flow", 500.0)
    shop.call("_change_price", 0, 1)
    shop.call("_request_finish_day")
    _check(is_equal_approx(float(shop.get("day_clock")), saved_clock) and is_equal_approx(float(shop.get("customer_timer")), saved_timer), "Practice advanced trading clocks", problems)
    _check((shop.get("prices") as Array) == saved_prices and not (shop.get("close_day_confirm_ui") as Control).visible, "Practice permitted a commerce action", problems)
    var practice_player: Node3D = shop.get("player")
    var practice_head: Node3D = shop.get("head")
    var original_position: Vector3 = practice_player.position
    var original_rotation: Vector3 = practice_player.rotation
    practice_player.position += Vector3(0.5, 0, 0)
    shop.call("_advance_control_practice")
    _check(int(shop.get("control_practice_stage")) == 2 and tutorial_key.text == "MOUSE / IJKL", "Walking did not unlock camera practice", problems)
    shop.call("_advance_control_practice")
    _check(int(shop.get("control_practice_stage")) == 2, "Stationary camera completed look practice", problems)
    guide_pad.pressed = true
    shop.call("_track_tutorial_input", guide_pad)
    _check(tutorial_key.text == "RIGHT STICK" and str(shop.call("_practice_instruction", true)).contains("right stick"), "Practice instructions did not follow controller", problems)
    practice_player.rotate_y(0.25)
    shop.call("_advance_control_practice")
    _check(int(shop.get("control_practice_stage")) == 0 and int(shop.get("tutorial_step")) == 0, "Practice completion changed commerce tutorial", problems)
    _check(int(shop.get("cash")) == saved_cash and (shop.get("stock") as Array) == saved_stock, "Practice changed money or inventory", problems)
    practice_player.position = original_position
    practice_player.rotation = original_rotation
    shop.call("_track_tutorial_input", guide_keyboard)
    shop.call("_open_help")
    practice_button.pressed.emit()
    shop.call("_toggle_desk")
    _check(int(shop.get("control_practice_stage")) == 0 and not (shop.get("desk_ui") as Control).visible and int(shop.get("tutorial_step")) == 0, "Leaving practice must not activate desk or skip a tutorial step", problems)
    # Show Me uses only illustrated example data, never the real shop.
    shop.call("_open_help")
    var demo_help: Control = shop.get("help_ui")
    var demo_button: Button = shop.get("help_show_me_button")
    var demo_before: Dictionary = shop.call("_build_save_payload")
    _check(demo_button.visible and demo_button.focus_mode != Control.FOCUS_NONE, "Show Me not reachable from Help", problems)
    demo_button.pressed.emit()
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("high_contrast", true)
    shop.call("_apply_accessibility")
    for transfer_slot in (shop.get("show_me_slots") as Array):
        var slot_style: StyleBoxFlat = transfer_slot.get_theme_stylebox("panel") as StyleBoxFlat
        _check(slot_style.border_color == Color.WHITE and slot_style.border_width_left >= 2, "High contrast erased the transfer destination outline", problems)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    var demo_action: Label = shop.get("show_me_action")
    var demo_state: Label = shop.get("show_me_state")
    var demo_next: Button = shop.get("show_me_next")
    var demo_previous: Button = shop.get("show_me_previous")
    _check(bool(shop.get("show_me_active")) and demo_action.text == "TAB" and demo_previous.disabled, "Show Me first frame incorrect", problems)
    _check(not demo_button.visible and not practice_button.visible and root.gui_get_focus_owner() == demo_next, "Demo must own focus and hide normal help actions", problems)
    shop.call("_track_tutorial_input", guide_pad)
    _check(demo_action.text == "X", "Show Me did not adapt to controller", problems)
    shop.call("_track_tutorial_input", guide_keyboard)
    var demo_picture: TextureRect = shop.get("show_me_picture")
    var replay_button: Button = shop.get("show_me_replay_button")
    var previous_motion_setting: bool = bool(shop.get("reduced_motion"))
    shop.set("reduced_motion", false)
    for frame in range(1, 10):
        demo_next.pressed.emit()
        _check(int(shop.get("show_me_frame")) == frame, "Demonstration skipped a frame", problems)
        var transfer: Tween = shop.get("show_me_motion")
        if frame in [3, 5, 9]:
            _check(transfer != null and not replay_button.disabled and is_equal_approx(demo_picture.position.x, 17.0), "Transfer should begin at the origin", problems)
            if transfer != null and transfer.is_valid():
                transfer.custom_step(0.60)
                _check(is_equal_approx(demo_picture.position.x, 173.0), "Transfer did not reach the destination", problems)
        else:
            _check(transfer == null and replay_button.disabled, "A static frame unexpectedly animated", problems)
    _check(demo_state.text.contains("Cash $92") and demo_state.text.contains("Stock 0") and demo_next.disabled, "Final demonstration state incorrect", problems)
    replay_button.pressed.emit()
    _check(int(shop.get("show_me_frame")) == 9 and is_equal_approx(demo_picture.position.x, 17.0), "Replay changed lesson progress or failed to restart the transfer", problems)
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    _check(shop.get("show_me_motion") == null and is_equal_approx(demo_picture.position.x, 173.0) and replay_button.disabled, "Reduced motion did not settle the result immediately", problems)
    demo_previous.pressed.emit()
    demo_next.pressed.emit()
    _check(shop.get("show_me_motion") == null and is_equal_approx(demo_picture.position.x, 173.0), "Reduced motion started a new transfer", problems)
    shop.set("reduced_motion", previous_motion_setting)
    shop.call("_refresh_show_me")
    _check((shop.call("_build_save_payload") as Dictionary) == demo_before, "Illustrated demonstration changed saved shop state", problems)
    demo_previous.pressed.emit()
    _check(int(shop.get("show_me_frame")) == 8 and not demo_next.disabled, "Demonstration cannot rewind", problems)
    shop.call("_close_help")
    _check(not bool(shop.get("show_me_active")) and demo_help.visible and demo_button.visible, "Back must return to Help before closing", problems)
    demo_button.pressed.emit()
    _check(int(shop.get("show_me_frame")) == 0, "Demonstration did not restart", problems)
    shop.call("_close_help")
    shop.call("_close_help")
    _check(not demo_help.visible and int(shop.get("tutorial_step")) == 0, "Demonstration exit changed tutorial progress", problems)
    shop.call("_toggle_desk")
    _check(int(shop.get("tutorial_step")) == 1, "Opening desk must complete step 0", problems)
    var desk_instruction: Label = shop.get("desk_tutorial_label")
    _check(desk_instruction.text.contains("Choose BUY") and str(shop.call("_desk_accessible_context")).contains("Choose Buy"), "Desk lost purchase instruction", problems)
    var initial_buy: Button = (shop.get("desk_rows") as Array)[0]["buy"]
    _check(root.gui_get_focus_owner() == initial_buy, "Opening desk should guide the first affordable purchase", problems)
    # A stranded novice gets a real recovery option, not an impossible BUY prompt.
    var recovery_cash: int = int(shop.get("cash"))
    shop.set("cash", 0)
    shop.call("_refresh_ui")
    var recovery_before: Dictionary = shop.call("_build_save_payload")
    _check(desk_instruction.text.contains("CONSIGNMENT") and str(shop.call("_tutorial_instruction", true)).contains("CONSIGNMENT"), "Stranded novice lacks visible or spoken recovery hint", problems)
    _check(bool(shop.call("_focus_tutorial_desk_action")) and root.gui_get_focus_owner() == shop.get("desk_consignment_button"), "Recovery must focus the existing consignment action", problems)
    _check((shop.call("_build_save_payload") as Dictionary) == recovery_before, "Recovery suggestion must not transact or advance the tutorial", problems)
    var recovery_stock: Array = shop.get("stock")
    var recovery_original_stock: int = recovery_stock[0]
    recovery_stock[0] = 1
    shop.call("_refresh_ui")
    _check(desk_instruction.text.contains("Sell stock first"), "Existing stock should be sold before suggesting consignment", problems)
    _check(bool(shop.call("_focus_tutorial_desk_action")) and root.gui_get_focus_owner() == shop.get("desk_close_button"), "Stock recovery should guide closing the desk", problems)
    recovery_stock[0] = recovery_original_stock
    shop.set("cash", recovery_cash)
    shop.call("_refresh_ui")
    _check(desk_instruction.text.contains("Choose BUY"), "Normal tutorial did not return after recovery", problems)
    # Later tutorial stages can have missing stock after a real sale or reload.
    # Recovery must point at an executable action, without marking the lesson done.
    for missing_step in [2, 3, 4]:
        shop.set("tutorial_step", missing_step)
        shop.call("_refresh_ui")
        var missing_before: Dictionary = shop.call("_build_save_payload")
        _check(str(shop.call("_tutorial_next_desk_action")) == "buy", "Missing stock recovery must select BUY", problems)
        _check(bool(shop.call("_focus_tutorial_desk_action")) and root.gui_get_focus_owner() == initial_buy, "Missing stock recovery did not focus BUY", problems)
        _check((shop.call("_build_save_payload") as Dictionary) == missing_before, "Recovery focus changed saved state", problems)
    shop.set("tutorial_step", 2)
    shop.set("cash", 0)
    shop.call("_refresh_ui")
    _check(str(shop.call("_tutorial_next_desk_action")) == "consignment", "Empty-handed stocking lesson should offer consignment when stranded", problems)
    _check(bool(shop.call("_focus_tutorial_desk_action")) and root.gui_get_focus_owner() == shop.get("desk_consignment_button"), "Stocking recovery did not focus consignment", problems)
    shop.set("cash", recovery_cash)
    shop.set("tutorial_step", 1)
    shop.call("_refresh_ui")
    # Skip a depleted supplier without purchasing anything or changing progress.
    var supply: Array = shop.get("supplier_remaining")
    var original_supply: int = supply[0]
    supply[0] = 0
    shop.call("_refresh_ui")
    var next_target: int = int(shop.call("_tutorial_desk_target"))
    _check(next_target > 0, "Tutorial suggested an unavailable supplier", problems)
    shop.call("_open_help")
    demo_button.pressed.emit()
    var try_button: Button = shop.get("show_me_try_button")
    var live_before: Dictionary = shop.call("_build_save_payload")
    _check(try_button.visible and try_button.focus_mode != Control.FOCUS_NONE, "Let Me Try must be accessible from Show Me", problems)
    try_button.pressed.emit()
    var next_buy: Button = (shop.get("desk_rows") as Array)[next_target % 9]["buy"]
    _check(not demo_help.visible and (shop.get("desk_ui") as Control).visible and root.gui_get_focus_owner() == next_buy and not next_buy.disabled, "Let Me Try failed to focus an available live action", problems)
    _check((shop.call("_build_save_payload") as Dictionary) == live_before, "Let Me Try changed business data or tutorial progress", problems)
    supply[0] = original_supply
    shop.call("_refresh_ui")
    shop.call("_buy_product", 0)
    _check(int(shop.get("tutorial_step")) == 2, "Buying should complete step 1", problems)
    _check(int(shop.get("cash")) == 73, "Cash mismatch after buying radio", problems)
    # Returning to a different catalogue page must reveal the carried item.
    shop.set("desk_page", 1)
    shop.call("_refresh_ui")
    shop.call("_open_help")
    demo_button.pressed.emit()
    try_button.pressed.emit()
    _check(int(shop.get("desk_page")) == 0, "Guided return did not reveal carried item", problems)
    var first_row: Dictionary = (shop.get("desk_rows") as Array)[0]
    var stock_control: Button = first_row["stock"]
    var plus_control: Button = first_row["plus"]
    _check(root.gui_get_focus_owner() == stock_control, "Buying must focus the corresponding Stock button", problems)
    shop.call("_stock_from_desk", 0)
    _check(not stock_control.visible, "Stock button should hide after placement", problems)
    _check(root.gui_get_focus_owner() == plus_control, "Tutorial stocking must focus the next step: price", problems)
    _check(desk_instruction.text.contains("Choose + or -"), "Desk did not explain pricing step", problems)
    _check(int(shop.get("tutorial_step")) == 3, "Stocking should complete step 2", problems)
    shop.call("_change_price", 0, 1)
    _check(int(shop.get("tutorial_step")) == 4, "Price change should complete step 3", problems)
    _check(root.gui_get_focus_owner() == shop.get("desk_close_button"), "Pricing should guide Close so customers can shop", problems)
    _check(desk_instruction.text.contains("Close the desk"), "Tutorial must explain why the customer is waiting", problems)
    shop.set("customer_target", 0)
    shop.set("customer_budget", 99)
    shop.call("_complete_sale")
    _check(not bool(shop.get("tutorial_active")), "Tutorial must complete on real sale", problems)
    _check(int(shop.get("tutorial_step")) == 5, "All five steps must complete", problems)
    _check(int(shop.get("cash")) == 92, "A completed tutorial sale should maintain economy", problems)
    shop.call("_start_tutorial")
    _check(int(shop.get("tutorial_step")) == 0, "Tutorial replay should return to first step", problems)
    shop.call("_open_help")
    var skip_control: Button = shop.get("help_skip_tutorial_button")
    _check(skip_control.visible and skip_control.focus_mode != Control.FOCUS_NONE, "Skip tutorial must be accessible from help", problems)
    skip_control.pressed.emit()
    _check(not bool(shop.get("tutorial_active")) and not (shop.get("help_ui") as Control).visible, "Help skip must end tutorial and return to play", problems)
    _check(int(shop.get("tutorial_step")) == 5, "Skipped tutorial should remain complete", problems)
    # Help must not force a restart or overwrite the shop economy.
    shop.call("_open_help")
    var help: Control = shop.get("help_ui")
    _check(help.visible, "Help page didn't open", problems)
    shop.call("_close_help")
    _check(not help.visible, "Help page didn't close", problems)
    _check(int(shop.get("cash")) == 92, "Help changed player cash", problems)
    # General usability controls are independent of gameplay progress.
    var title: Label = shop.get("tutorial_heading") as Label
    var font_before: int = title.get_theme_font_size("font_size")
    shop.set("large_text", false)
    shop.call("_apply_accessibility")
    font_before = title.get_theme_font_size("font_size")
    shop.call("_toggle_accessibility", 0)
    _check(int(title.get_theme_font_size("font_size")) > font_before, "Larger UI text toggle ineffective", problems)
    var contrast_before: bool = bool(shop.get("high_contrast"))
    shop.call("_toggle_accessibility", 1)
    _check(bool(shop.get("high_contrast")) != contrast_before, "Contrast preference toggle ineffective", problems)
    var motion_before: bool = bool(shop.get("reduced_motion"))
    shop.call("_toggle_accessibility", 2)
    _check(bool(shop.get("reduced_motion")) != motion_before, "Reduce-motion preference toggle ineffective", problems)
    _check(int(shop.get("cash")) == 92, "Accessibility changes touched game state", problems)
    # New narration preferences must cycle, display their state, and wrap.
    shop.set("spoken_ui", false)
    shop.set("narration_rate_index", 1)
    for expected in [2, 3, 0, 1]:
        shop.call("_cycle_narration_rate")
        _check(int(shop.get("narration_rate_index")) == expected, "Narration speed cycle incorrect", problems)
    var speed: Button = shop.get("narration_rate_button")
    _check(speed.text.contains("NORMAL"), "Narration speed label not updated", problems)
    shop.set("narration_pitch_index", 1)
    for expected in [2, 0, 1]:
        shop.call("_cycle_narration_pitch")
        _check(int(shop.get("narration_pitch_index")) == expected, "Narration pitch cycle incorrect", problems)
    var pitch: Button = shop.get("narration_pitch_button")
    _check(pitch.text.contains("NORMAL"), "Narration pitch label not updated", problems)
    # Alternate camera and reading controls accept distinct unused letters.
    shop.call("_reset_keyboard_keys")
    _check(bool(shop.call("_assign_keyboard_key", "turn_left", KEY_Q)), "Camera alternate assignment failed", problems)
    _check(not bool(shop.call("_assign_keyboard_key", "read", KEY_Q)), "Duplicate shortcut accepted", problems)
    _check(not bool(shop.call("_assign_keyboard_key", "read", KEY_I)), "Reserved camera shortcut accepted", problems)
    _check(bool(shop.call("_assign_keyboard_key", "read", KEY_R)), "Read-aloud alternate assignment failed", problems)
    _check(bool(shop.call("_alternate_pressed", "read", KEY_R)), "Read-aloud alternate not recognized", problems)
    _check(bool(shop.call("_assign_keyboard_key", "forward", KEY_KP_8)), "Numeric keypad movement binding failed", problems)
    _check(bool(shop.call("_assign_keyboard_key", "desk", KEY_8)), "Main keyboard number binding failed", problems)
    _check(not bool(shop.call("_assign_keyboard_key", "read", KEY_KP_8)), "Duplicate numeric keypad binding accepted", problems)
    _check(bool(shop.call("_alternate_pressed", "desk", KEY_8)), "Number shortcut not recognized", problems)
    _check(str(shop.call("_alternate_key_label", KEY_KP_8)) == "NUM 8", "Numeric keypad label incorrect", problems)
    _check(not bool(shop.call("_assign_keyboard_key", "desk", KEY_ESCAPE)), "Reserved Escape key accepted", problems)
    _check(bool(shop.call("_clear_alternate_key", "forward")), "Individual key removal failed", problems)
    _check(not bool(shop.call("_alternate_pressed", "forward", KEY_KP_8)), "Removed key remained active", problems)
    _check(bool(shop.call("_alternate_pressed", "desk", KEY_8)), "Removing one key changed another", problems)
    shop.call("_reset_keyboard_keys")
    _check((shop.get("alternate_keys") as Dictionary).is_empty(), "Shortcut reset failed", problems)
    _check(bool(shop.call("_apply_keyboard_preset", "left")), "Left-hand preset failed", problems)
    _check(bool(shop.call("_alternate_pressed", "desk", KEY_F)), "Left-hand desk shortcut missing", problems)
    _check((shop.get("alternate_keys") as Dictionary).size() == 10, "Left-hand preset incomplete", problems)
    _check(bool(shop.call("_apply_keyboard_preset", "right")), "Right-hand preset failed", problems)
    _check((shop.get("alternate_keys") as Dictionary).size() == 12, "Right-hand preset incomplete", problems)
    _check(bool(shop.call("_alternate_pressed", "forward", KEY_KP_8)), "Right-hand movement missing", problems)
    _check(not bool(shop.call("_alternate_pressed", "desk", KEY_F)), "Preset retained stale keys", problems)
    _check(not bool(shop.call("_apply_keyboard_preset", "invalid")), "Unknown preset accepted", problems)
    _check((shop.get("alternate_keys") as Dictionary).size() == 12, "Invalid preset changed existing keys", problems)
    shop.call("_reset_keyboard_keys")
    _check((shop.get("alternate_keys") as Dictionary).is_empty(), "Preset reset failed", problems)
    # Expanded keys retain the original actions and take the same guarded path.
    var extra_bindings: Dictionary = {"back":KEY_B,"price_up":KEY_C,"price_down":KEY_F,"page_prev":KEY_G,"page_next":KEY_H,"help":KEY_M,"memory":KEY_O,"stop_read":KEY_P,"notice":KEY_Q}
    var extra_defaults: Dictionary = {"back":KEY_ESCAPE,"price_up":KEY_EQUAL,"price_down":KEY_MINUS,"help":KEY_F1,"memory":KEY_F3,"stop_read":KEY_F4,"notice":KEY_F5}
    var key_buttons: Dictionary = shop.get("keyboard_buttons")
    _check(key_buttons.size() == 23, "All 23 keyboard actions must have settings buttons", problems)
    var extra_event := InputEventKey.new()
    extra_event.pressed = true
    for action_name in extra_bindings:
        _check(key_buttons.has(action_name) and bool(shop.call("_assign_keyboard_key",action_name,int(extra_bindings[action_name]))), "Extra shortcut assignment failed: "+str(action_name), problems)
        extra_event.keycode = int(extra_bindings[action_name])
        if extra_defaults.has(action_name):
            _check(int(shop.call("_resolved_extra_key",extra_event)) == int(extra_defaults[action_name]), "Extra shortcut did not resolve to original action: "+str(action_name), problems)
            extra_event.ctrl_pressed = true
            _check(int(shop.call("_resolved_extra_key",extra_event)) == extra_event.keycode, "Modifier chord must not trigger an extra shortcut", problems)
            extra_event.ctrl_pressed = false
            extra_event.echo = true
            _check(int(shop.call("_resolved_extra_key",extra_event)) == extra_event.keycode, "Held key repeat must not trigger an extra action", problems)
            extra_event.echo = false
    _check(not bool(shop.call("_assign_keyboard_key","read",KEY_Q)), "Duplicate expanded shortcut accepted", problems)
    shop.call("_refresh_keyboard_keys")
    var price_binding: Button = key_buttons["price_up"] as Button
    _check(price_binding.text.contains("C") and price_binding.tooltip_text.is_empty() and str(price_binding.get_meta("input_detail","")).contains("Original"), "Remap needs original and custom mapping without an obscuring popup", problems)
    var detail_panel: Control = shop.get("keyboard_ui")
    var detail_was_visible: bool = detail_panel.visible
    detail_panel.visible = true
    price_binding.grab_focus()
    _check((shop.get("keyboard_status") as Label).text.contains("Original") and str(shop.call("_accessible_button_description",price_binding)).contains("Original"), "Remap detail must remain visually and audibly available", problems)
    detail_panel.visible = detail_was_visible
    _check(str(shop.call("_display_binding","price_up","+")) == "C", "Visible price prompt does not reflect mapping", problems)
    var old_page: int = int(shop.get("desk_page"))
    shop.call("_change_catalog_page",-old_page)
    extra_event.keycode = KEY_H
    _check(bool(shop.call("_handle_desk_page_shortcut",extra_event)) and int(shop.get("desk_page")) == 1, "Mapped next page did not change catalogue", problems)
    extra_event.keycode = KEY_G
    _check(bool(shop.call("_handle_desk_page_shortcut",extra_event)) and int(shop.get("desk_page")) == 0, "Mapped previous page did not change catalogue", problems)
    shop.call("_change_catalog_page",old_page)
    shop.call("_open_help")
    extra_event.keycode = KEY_B
    shop.call("_unhandled_input",extra_event)
    _check(not (shop.get("help_ui") as Control).visible, "Mapped back must use the normal Escape path", problems)
    var keys_panel: Control = shop.get("keyboard_ui")
    var prior_panel_visibility: bool = keys_panel.visible
    keys_panel.visible = true
    shop.call("_choose_keyboard_key","price_up")
    _check((shop.get("keyboard_status") as Label).text.contains("EDIT PRICE UP") and root.gui_get_focus_owner() == key_buttons["price_up"], "Capture must identify and focus the selected action", problems)
    var binding_snapshot: Dictionary = (shop.get("alternate_keys") as Dictionary).duplicate()
    extra_event.keycode = KEY_B # Existing back key must be rejected as duplicate, not close the panel.
    shop.call("_input",extra_event)
    _check(keys_panel.visible and str(shop.get("keyboard_pending")) == "price_up" and shop.get("alternate_keys") == binding_snapshot, "Capture escaped or changed an existing mapping", problems)
    _check((shop.get("keyboard_status") as Label).text.contains("EDIT PRICE UP"), "Conflict feedback lost the current action label", problems)
    extra_event.keycode = KEY_F5 # Unsupported default action key during capture.
    shop.call("_input",extra_event)
    _check(str(shop.get("keyboard_pending")) == "price_up" and shop.get("alternate_keys") == binding_snapshot, "F5 must not escape capture", problems)
    extra_event.keycode = KEY_Z
    extra_event.ctrl_pressed = true
    shop.call("_input",extra_event)
    _check(str(shop.get("keyboard_pending")) == "price_up" and shop.get("alternate_keys") == binding_snapshot, "Modified key accepted during capture", problems)
    extra_event.ctrl_pressed = false
    shop.call("_input",extra_event)
    _check(str(shop.get("keyboard_pending")).is_empty() and bool(shop.call("_alternate_pressed","price_up",KEY_Z)), "Capture did not save a free key", problems)
    shop.call("_choose_keyboard_key","price_up")
    extra_event.keycode = KEY_ESCAPE
    shop.call("_input",extra_event)
    _check(keys_panel.visible and str(shop.get("keyboard_pending")).is_empty() and bool(shop.call("_alternate_pressed","price_up",KEY_Z)), "Escape must cancel capture without losing binding", problems)
    shop.call("_choose_keyboard_key","price_up")
    extra_event.keycode = KEY_DELETE
    shop.call("_input",extra_event)
    _check(not bool(shop.call("_alternate_pressed","price_up",KEY_Z)) and str(shop.call("_display_binding","price_up","+")) == "+", "Delete must restore default action", problems)
    keys_panel.visible = prior_panel_visibility
    shop.call("_reset_keyboard_keys")
    # Test actual control rectangles rather than only planned geometry.
    var former_font: int = int(shop.get("font_mode"))
    var former_large: bool = bool(shop.get("large_text"))
    var former_contrast: bool = bool(shop.get("high_contrast"))
    for key_font in [0,1]:
        for key_large in [false,true]:
            shop.set("font_mode",key_font)
            shop.set("large_text",key_large)
            shop.set("high_contrast",key_large)
            shop.call("_apply_accessibility",true)
            var key_rects: Array[Rect2] = []
            for key_button in key_buttons.values():
                var kb: Button = key_button as Button
                var kr := Rect2(kb.position,kb.size.max(kb.get_combined_minimum_size()))
                _check(kr.position.x >= 0 and kr.end.x <= keys_panel.size.x and kr.end.y < 546.0, "Keyboard action overflows panel: "+kb.text, problems)
                for other_rect in key_rects:
                    _check(not kr.grow(1.9).intersects(other_rect),"Keyboard actions overlap: "+kb.text,problems)
                key_rects.append(kr)
    shop.set("font_mode",former_font)
    shop.set("large_text",former_large)
    shop.set("high_contrast",former_contrast)
    shop.call("_apply_accessibility",true)
    _check(int(shop.get("cash")) == 92, "Binding capture or page change altered cash", problems)
    # Test the actual menu input handler on a controlled focus chain.
    var menu_probe: Control = shop.get("desk_ui")
    var first := Button.new()
    var second := Button.new()
    menu_probe.add_child(first)
    menu_probe.add_child(second)
    first.focus_next = first.get_path_to(second)
    second.focus_previous = second.get_path_to(first)
    first.grab_focus()
    shop.call("_apply_keyboard_preset", "right")
    var nav := InputEventKey.new()
    nav.pressed = true
    nav.keycode = KEY_KP_2
    _check(bool(shop.call("_handle_alternate_menu_input", nav)), "Alternate menu navigation ignored", problems)
    _check(root.gui_get_focus_owner() == second, "Alternate menu navigation did not advance focus", problems)
    second.disabled = true
    nav.keycode = KEY_KP_5
    _check(not bool(shop.call("_handle_alternate_menu_input", nav)), "Disabled menu action was activated", problems)
    second.disabled = false
    second.grab_focus()
    var activation: Array[int] = [0]
    second.pressed.connect(func(): activation[0] += 1)
    _check(bool(shop.call("_handle_alternate_menu_input", nav)) and activation[0] == 1, "Alternate confirm did not activate exactly once", problems)
    # Mapped controller buttons use the same isolated focus chain.
    var pad := InputEventJoypadButton.new()
    pad.pressed = true
    pad.button_index = JOY_BUTTON_DPAD_UP
    _check(bool(shop.call("_handle_joypad_button", pad)) and root.gui_get_focus_owner() == first, "Controller previous focus failed", problems)
    pad.button_index = JOY_BUTTON_DPAD_DOWN
    _check(bool(shop.call("_handle_joypad_button", pad)) and root.gui_get_focus_owner() == second, "Controller next focus failed", problems)
    pad.button_index = JOY_BUTTON_A
    _check(bool(shop.call("_handle_joypad_button", pad)) and activation[0] == 2, "Controller confirm did not activate exactly once", problems)
    second.disabled = true
    shop.call("_handle_joypad_button", pad)
    _check(activation[0] == 2, "Controller activated disabled control", problems)
    second.disabled = false
    first.free()
    second.free()
    shop.call("_open_help")
    _check(bool(shop.call("_alternate_menu_back")), "Alternate back did not handle Help", problems)
    _check(not (shop.get("help_ui") as Control).visible, "Alternate back failed to close Help", problems)
    _check(int(shop.get("cash")) == 92, "Alternate back changed cash", problems)
    var underlying: Button = (shop.get("desk_rows") as Array)[0]["buy"]
    var modal: Control = shop.get("close_day_confirm_ui")
    modal.visible = true
    underlying.grab_focus()
    _check(shop.call("_active_alternate_menu") == modal, "Confirmation must own alternate input", problems)
    nav.keycode = KEY_KP_2
    shop.call("_handle_alternate_menu_input", nav)
    var owner: Control = root.gui_get_focus_owner()
    _check(owner != null and modal.is_ancestor_of(owner), "Alternate navigation escaped confirmation", problems)
    underlying.grab_focus()
    pad.button_index = JOY_BUTTON_A
    _check(bool(shop.call("_handle_joypad_button", pad)), "Controller confirm escaped active modal", problems)
    owner = root.gui_get_focus_owner()
    _check(owner != null and modal.is_ancestor_of(owner) and modal.visible, "Controller confirm must restore focus without accepting confirmation", problems)
    modal.visible = false
    shop.call("_reset_keyboard_keys")
    # Controller math is tested without requiring physical hardware in CI.
    _check((shop.call("_joypad_deadzone", Vector2(0.1, 0.1)) as Vector2).is_zero_approx(), "Controller drift was not suppressed", problems)
    _check((shop.call("_joypad_deadzone", Vector2(1.0, 1.0)) as Vector2).length() <= 1.001, "Controller diagonal exceeded maximum speed", problems)
    _check(is_equal_approx((shop.call("_joypad_deadzone", Vector2(0.625, 0.0)) as Vector2).x, 0.5), "Controller analog response incorrect", problems)
    var release := InputEventJoypadButton.new()
    release.button_index = JOY_BUTTON_A
    release.pressed = false
    _check(not bool(shop.call("_handle_joypad_button", release)), "Controller release activated an action", problems)
    # Independent panels must own controller input even if a background
    # merchandise button is still focused. Never activate the delete action.
    var privacy_probe: Control = shop.get("privacy_safety")
    var privacy_panel: Control = privacy_probe.get("panel")
    var erase_panel: Control = privacy_probe.get("confirm_panel")
    privacy_panel.visible = false
    erase_panel.visible = true
    underlying.grab_focus()
    _check(shop.call("_active_controller_menu") == erase_panel, "Privacy confirmation must own controller input", problems)
    pad.button_index = JOY_BUTTON_A
    _check(bool(shop.call("_handle_joypad_button", pad)), "Controller confirm ignored privacy modal", problems)
    owner = root.gui_get_focus_owner()
    _check(owner != null and erase_panel.is_ancestor_of(owner) and erase_panel.visible, "Controller confirm escaped privacy modal", problems)
    pad.button_index = JOY_BUTTON_B
    _check(bool(shop.call("_handle_joypad_button", pad)) and not erase_panel.visible and privacy_panel.visible, "Controller back must cancel save deletion", problems)
    _check(shop.call("_active_controller_menu") == privacy_panel, "Privacy notice must retain controller ownership", problems)
    var privacy_scroll: ScrollContainer
    for child in privacy_panel.get_children():
        if child is ScrollContainer:
            privacy_scroll = child
    _check(privacy_scroll != null and privacy_scroll.focus_mode == Control.FOCUS_ALL, "Privacy text must be keyboard/controller focusable", problems)
    privacy_probe.call("hide_panel")
    var health_probe: Control = shop.get("healthy_play")
    var health_panel: Control = health_probe.get("panel")
    health_panel.visible = true
    _check(shop.call("_active_controller_menu") == health_panel, "Health panel must own controller input", problems)
    underlying.grab_focus()
    pad.button_index = JOY_BUTTON_DPAD_DOWN
    shop.call("_handle_joypad_button", pad)
    owner = root.gui_get_focus_owner()
    _check(owner != null and health_panel.is_ancestor_of(owner), "Controller navigation escaped health panel", problems)
    health_panel.visible = false
    var events_probe: Control = shop.get("secondhand_events")
    var events_panel: Control = events_probe.get("panel")
    events_panel.visible = true
    _check(shop.call("_active_controller_menu") == events_panel, "Story event must own controller input", problems)
    underlying.grab_focus()
    pad.button_index = JOY_BUTTON_A
    shop.call("_handle_joypad_button", pad)
    owner = root.gui_get_focus_owner()
    _check(owner != null and events_panel.is_ancestor_of(owner) and events_panel.visible, "Controller activated an unfocused story choice", problems)
    events_panel.visible = false
    _check(int(shop.get("cash")) == 92, "Controller modal navigation changed cash", problems)
    # Reading time does not depend on completing an interaction quickly.
    shop.set("relaxed_mode", true)
    shop.set("day_clock", 139.0)
    _check(not bool(shop.call("_advance_day_clock", 30.0)), "Relaxed mode closed the shop", problems)
    _check(is_equal_approx(float(shop.get("day_clock")), 139.0), "Relaxed clock advanced", problems)
    shop.call("_show_first_sale_feedback")
    _check(float(shop.get("first_sale_remaining")) == 50.0, "Extended first-sale time missing", problems)
    shop.call("_message", "QA replayable notice")
    _check(float(shop.get("message_time")) == 60.0, "Extended notice time missing", problems)
    var message: Label = shop.get("hud_message")
    message.text = ""
    shop.set("message_time", 0.0)
    var replay := InputEventKey.new()
    replay.keycode = KEY_F5
    replay.pressed = true
    _check(bool(shop.call("_handle_read_aloud_hotkey", replay)), "Notice replay shortcut ignored", problems)
    _check(message.text == "QA replayable notice", "Notice not restored", problems)
    shop.call("_show_memory_card", 0)
    _check(float(shop.get("memory_card_remaining")) == 0.0, "Relaxed story card has a countdown", problems)
    shop.set("relaxed_mode", false)
    shop.set("day_clock", 139.0)
    _check(bool(shop.call("_advance_day_clock", 2.0)), "Standard clock no longer ends day", problems)
    _check(int(shop.get("cash")) == 92, "New accessibility preferences changed cash", problems)
    # Narration exposes the same actual merchandise and budget as the visual world.
    shop.set("customer_target", 0)
    shop.set("customer_budget", 37)
    var request: String = shop.call("_customer_request_summary")
    _check(request.contains("37 dollars") and request.contains("in stock") and request.contains("selling price"), "Customer request narration incomplete", problems)
    shop.set("spoken_ui", true)
    shop.set("relaxed_mode", false)
    shop.set("customer_phase", "needs_help")
    shop.set("customer_wait", 20.0)
    shop.set("day_clock", 139.0)
    _check(not bool(shop.call("_advance_customer_help_wait", 90.0)), "Narrated request expired", problems)
    _check(is_equal_approx(float(shop.get("customer_wait")), 20.0), "Narrated request countdown advanced", problems)
    _check(not bool(shop.call("_advance_day_clock", 90.0)), "Shop closed during narrated help request", problems)
    shop.set("spoken_ui", false)
    _check(bool(shop.call("_advance_customer_help_wait", 21.0)), "Standard request no longer expires", problems)
    shop.set("customer_phase", "idle")
    # Desk context must be independent of the selected visual catalogue view.
    shop.set("customer_target", 0)
    shop.set("customer_budget", 37)
    shop.set("customer_phase", "needs_help")
    shop.set("carrying", 0)
    shop.set("desk_show_all", true)
    var desk_context: String = shop.call("_desk_accessible_context")
    _check(desk_context.contains("Cash 92 dollars") and desk_context.contains("Catalogue page") and desk_context.contains("Carrying") and desk_context.contains("37 dollars") and desk_context.contains("Help Shopper") and desk_context.contains("Find Item") and desk_context.contains("Back to Help"), "Desk context omitted essential nonvisual information", problems)
    shop.set("carrying", -1)
    shop.set("customer_phase", "idle")
    shop.set("desk_show_all", false)
    var unavailable := Button.new()
    unavailable.text = "BUY"
    unavailable.disabled = true
    _check(str(shop.call("_accessible_button_description", unavailable)).contains("Unavailable"), "Disabled control narration missing", problems)
    unavailable.free()
    # Notice history: bound, deduplicate, review without overwriting the report,
    # restore through the actual save payload, and isolate new shops.
    for i in range(55):
        shop.call("_message", "Notice %d" % i)
    shop.call("_message", "Notice 54")
    var notices: Array = shop.get("notice_history")
    _check(notices.size() == 50 and notices[0] == "Notice 5" and notices.back() == "Notice 54", "Notice history limit or deduplication failed", problems)
    shop.call("_open_ledger")
    shop.call("_toggle_notice_history")
    var ledger: Label = shop.get("ledger_text")
    _check(ledger.text.contains("Notice 54"), "Latest notice not displayed", problems)
    shop.call("_turn_keepsake_page", -1)
    _check(ledger.text.contains("Notice 53"), "Previous notice missing", problems)
    shop.call("_refresh_ledger")
    _check(ledger.text.contains("Notice 53"), "Ledger refresh overwrote notice", problems)
    shop.call("_toggle_keepsake_album")
    _check(not bool(shop.get("notice_history_mode")) and ledger.text.contains("Cash"), "Return to business ledger failed", problems)
    var payload: Dictionary = shop.call("_build_save_payload")
    shop.call("_reset_model")
    _check((shop.get("notice_history") as Array).is_empty(), "New game retained prior notices", problems)
    _check(bool(shop.call("_apply_save_payload", payload)), "Notice save restore failed", problems)
    _check((shop.get("notice_history") as Array).size() == 50 and str(shop.get("last_status_message")) == "Notice 54", "Notice save lost history", problems)
    payload.erase("notice_history")
    _check(bool(shop.call("_apply_save_payload", payload)) and (shop.get("notice_history") as Array).is_empty(), "Legacy save retained unrelated notices", problems)
    # Legacy save payloads may lack the new tutorial keys; older saves are not forced to restart onboarding.
    _qa_nonvisual_business(shop, problems)
    _qa_nonvisual_reserve(shop, problems)
    _qa_nonvisual_customer(shop, problems)
    await _qa_trade_offer_zoom(shop, problems)
    await _qa_report_zoom(shop, problems)
    _qa_keyboard_replacement(shop, problems)
    _qa_controller_profile(shop, problems)
    await _qa_settings_zoom(shop, problems)
    await _qa_focus_precedence(shop, problems)
    await _qa_desk_zoom(shop, problems)
    await _qa_ledger_zoom(shop, problems)
    await _qa_hud_reader(shop, problems)
    if problems.is_empty():
        print("v0.14 QA PASS: tutorial events, skip/replay, help and accessibility controls")
        quit(0)
    else:
        for problem in problems:
            push_error("v0.14 QA FAIL: " + problem)
        quit(1)

# Silent QA checks the text sent to narration and real menu activation paths.
# It does not certify OS voice playback or a blind participant's experience.
func _qa_key(code: int) -> InputEventKey:
    var event := InputEventKey.new()
    event.keycode = code
    event.pressed = true
    return event

func _qa_activate_by_focus(shop: Node, target: Control) -> bool:
    if target == null or not target.is_visible_in_tree() or (target is BaseButton and target.disabled):
        return false
    for i in range(90):
        if root.gui_get_focus_owner() == target:
            return bool(shop.call("_handle_alternate_menu_input", _qa_key(KEY_B)))
        if not bool(shop.call("_handle_alternate_menu_input", _qa_key(KEY_T))):
            return false
    return false

func _qa_nonvisual_business(shop: Node, problems: Array[String]) -> void:
    shop.set("spoken_ui", false)
    shop.set("reduced_motion", false)
    shop.set("master_volume", 1.0)
    shop.call("_change_narration_volume", 1.0)
    shop.call("_show_splash")
    var before_requests: int = int(shop.get("qa_narration_requests"))
    _check(bool(shop.call("_handle_accessible_global_hotkey", _qa_key(KEY_F6))), "Startup narration shortcut ignored", problems)
    _check(bool(shop.get("spoken_ui")) and (shop.get("title_ui") as Control).visible and not (shop.get("splash_ui") as Control).visible, "F6 cannot reach a narrated title from startup", problems)
    _check(int(shop.get("qa_narration_requests")) > before_requests and not str(shop.get("last_narration_text")).is_empty(), "F6 supplied no narration", problems)
    var music: float = float(shop.get("music_volume"))
    shop.call("_change_narration_volume", 0.4)
    _check(int(shop.call("_effective_narration_volume")) == 26 and is_equal_approx(float(shop.get("music_volume")), music) and float(shop.get("master_volume")) == 1.0, "Independent narration level altered other channels", problems)
    shop.call("_change_narration_volume", 0.0)
    before_requests = int(shop.get("qa_narration_requests"))
    shop.call("_speak_short", "Muted narration probe")
    _check(int(shop.get("qa_narration_requests")) == before_requests, "Narration mute leaked a speech request", problems)
    shop.call("_change_narration_volume", 1.0)
    shop.set("alternate_keys", {"backward":KEY_T,"interact":KEY_B})
    shop.set("relaxed_mode", true)
    shop.set("picture_guides", false)
    shop.call("_new_game")
    shop.call("_unhandled_input", _qa_key(KEY_TAB))
    var desk: Control = shop.get("desk_ui")
    _check(desk.visible, "Keyboard could not open business desk", problems)
    var before_cash: int = int(shop.get("cash"))
    var before_clock: float = float(shop.get("day_clock"))
    var before_stock: Array = (shop.get("stock") as Array).duplicate()
    _check(bool(shop.call("_handle_accessible_global_hotkey", _qa_key(KEY_F7))), "Catalogue narration shortcut unavailable", problems)
    var readout: String = str(shop.get("last_narration_text"))
    _check(readout.contains("Catalogue page 1") and readout.contains("Cost") and readout.contains("No unit on sale") and readout.contains("in reserve") and readout.contains("Reveal with All 9"), "Full catalogue omitted stock, cost or hidden products", problems)
    _check(int(shop.get("cash")) == before_cash and shop.get("stock") == before_stock and float(shop.get("day_clock")) == before_clock, "Catalogue narration changed business state", problems)
    var rows: Array = shop.get("desk_rows")
    var first: Dictionary = rows[0]
    if not _qa_activate_by_focus(shop, first["buy"]):
        problems.append("Nonvisual focus could not activate BUY")
        return
    _check(int(shop.get("cash")) < before_cash and int(shop.get("carrying")) == 0, "Keyboard BUY did not procure the item", problems)
    if not _qa_activate_by_focus(shop, first["stock"]):
        problems.append("Nonvisual focus could not activate STOCK")
        return
    _check(int((shop.get("stock") as Array)[0]) == int(before_stock[0]) + 1 and int(shop.get("carrying")) == -1, "Keyboard STOCK did not place the item", problems)
    var old_price: int = int((shop.get("prices") as Array)[0])
    if not _qa_activate_by_focus(shop, first["plus"]):
        problems.append("Nonvisual focus could not activate price increase")
        return
    _check(int((shop.get("prices") as Array)[0]) == old_price + 1, "Keyboard price adjustment failed", problems)
    if not _qa_activate_by_focus(shop, shop.get("desk_close_button")):
        problems.append("Nonvisual focus could not close desk")
        return
    _check(not desk.visible and not bool(shop.call("_handle_accessible_global_hotkey", _qa_key(KEY_F7))), "Catalogue reads over closed desk", problems)
    # Deterministic shopper fixture; actual checkout transaction, not a claim of
    # an end-to-end human customer-navigation or bargaining test.
    shop.set("customer_target", 0)
    shop.set("customer_budget", 99)
    var cash_before_sale: int = int(shop.get("cash"))
    shop.call("_complete_sale")
    _check(int(shop.get("cash")) > cash_before_sale and int((shop.get("stock") as Array)[0]) == int(before_stock[0]), "Checkout fixture did not decrement stock and credit cash", problems)
    shop.call("_message", "QA nonvisual sale notice")
    before_requests = int(shop.get("qa_narration_requests"))
    shop.call("_announce_latest_notice", "QA nonvisual sale notice", int(shop.get("narration_generation")))
    _check(int(shop.get("qa_narration_requests")) > before_requests and str(shop.get("last_narration_text")) == "QA nonvisual sale notice", "Status notification not narrated", problems)
    shop.call("_unhandled_input", _qa_key(KEY_TAB))
    var close_button: Button = null
    for control in desk.get_children():
        if control is Button and control.text == "CLOSE DAY":
            close_button = control
            break
    if not _qa_activate_by_focus(shop, close_button):
        problems.append("Nonvisual focus could not request day closure")
        return
    var confirmation: Control = shop.get("close_day_confirm_ui")
    var safe: Control = root.gui_get_focus_owner()
    _check(confirmation.visible and safe is Button and (safe as Button).text == "KEEP SHOPPING / ESC", "Day closure did not focus safe cancel", problems)
    _check(str(shop.call("_focused_readout")).contains("KEEP SHOPPING"), "Confirmation does not describe selected action", problems)
    if not _qa_activate_by_focus(shop, safe):
        problems.append("Nonvisual focus could not cancel closure")
        return
    _check(desk.visible and root.gui_get_focus_owner() == close_button and int(shop.get("day")) == 1, "Cancel did not return to business focus", problems)
    if not _qa_activate_by_focus(shop, close_button):
        problems.append("Nonvisual focus could not reopen confirmation")
        return
    var confirm: Button = null
    for control in confirmation.get_children():
        if control is Button and control.text == "YES, CLOSE DAY":
            confirm = control
            break
    if not _qa_activate_by_focus(shop, confirm):
        problems.append("Nonvisual focus could not confirm day closure")
        return
    _check((shop.get("report_ui") as Control).visible and str(shop.call("_focused_readout")).contains("SOLD"), "Day report was not available to narration", problems)
    if not _qa_activate_by_focus(shop, shop.get("report_continue")):
        problems.append("Nonvisual focus could not continue next day")
        return
    _check(int(shop.get("day")) == 2, "Report continuation did not advance day", problems)
    var payload: Dictionary = shop.call("_build_save_payload")
    var final_cash: int = int(shop.get("cash"))
    var final_stock: Array = (shop.get("stock") as Array).duplicate()
    shop.call("_reset_model")
    _check(bool(shop.call("_apply_save_payload", payload)) and int(shop.get("day")) == 2 and int(shop.get("cash")) == final_cash and shop.get("stock") == final_stock, "Nonvisual business state did not survive save payload restore", problems)

# Nonvisual reserve transactions use the same buttons and handlers as players.
# No direct transaction calls: keyboard focus navigation and controller use.
func _qa_nonvisual_reserve(shop: Node, problems: Array[String]) -> void:
    shop.call("_reset_keyboard_keys")
    shop.call("_reset_controller_profile")
    shop.set("alternate_keys", {"backward":KEY_T,"interact":KEY_B})
    shop.set("spoken_ui", true)
    shop.set("picture_guides", false)
    shop.call("_change_narration_volume",1.0)
    shop.call("_new_game")
    shop.call("_skip_tutorial")
    var desk: Control = shop.get("desk_ui")
    if not desk.visible:
        shop.call("_unhandled_input",_qa_key(KEY_TAB))
    var mode: Button = shop.get("desk_backroom_button")
    if not _qa_activate_by_focus(shop,mode):
        problems.append("Keyboard could not enter reserve catalogue")
        return
    var rows: Array = shop.get("desk_rows")
    var first: Dictionary = rows[0]
    var item_name: String = (first["name"] as Label).text.strip_edges().trim_prefix("* ").trim_suffix(" *")
    var buy: Button = first["buy"]
    var move: Button = first["stock"]
    var opening_cash: int = int(shop.get("cash"))
    var opening_stock: int = int((shop.get("stock") as Array)[0])
    var opening_reserve: int = int((shop.get("backroom_stock") as Array)[0])
    var cost: int = int(shop.call("_supplier_cost",0))
    var description: String = str(shop.call("_accessible_button_description",buy))
    _check(description.contains("BUY IN") and description.contains(item_name) and description.contains("%d dollars" % cost) and description.contains("%d paid reserve units" % opening_reserve),"Reserve BUY IN lacks named item, cost or quantity",problems)
    _check(bool(shop.call("_handle_accessible_global_hotkey",_qa_key(KEY_F7))),"Reserve F7 ignored",problems)
    var catalogue: String = str(shop.get("last_narration_text"))
    _check(catalogue.contains(item_name) and catalogue.contains("Reserve catalogue") and catalogue.contains("Refill unavailable: no paid reserve stock"),"Reserve F7 lacks product/action availability",problems)
    if not _qa_activate_by_focus(shop,buy):
        problems.append("Keyboard could not BUY IN")
        return
    _check(int(shop.get("cash")) == opening_cash-cost and int((shop.get("backroom_stock") as Array)[0]) == opening_reserve+1 and int((shop.get("stock") as Array)[0]) == opening_stock,"BUY IN did not preserve paid reserve transaction",problems)
    _check(root.gui_get_focus_owner() == move and move.text == "REFILL","BUY IN did not restore focus to same item's REFILL",problems)
    shop.call("_handle_read_aloud_hotkey",_qa_key(KEY_F2))
    description = str(shop.get("last_narration_text"))
    _check(description.contains(item_name) and description.contains("REFILL") and description.contains("at no additional cost"),"Focused REFILL speech lacks product or no-charge rule",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check(int(shop.get("cash")) == opening_cash-cost and int((shop.get("backroom_stock") as Array)[0]) == opening_reserve and int((shop.get("stock") as Array)[0]) == opening_stock+1,"Controller REFILL charged again or moved wrong stock",problems)
    _check(root.gui_get_focus_owner() == buy and not move.visible,"Last REFILL did not restore available same-product BUY IN",problems)
    if not _qa_activate_by_focus(shop,mode) or not _qa_activate_by_focus(shop,buy):
        problems.append("Keyboard could not buy a held sales item")
        return
    _check(int(shop.get("carrying")) == 0,"Sales BUY did not put product in hand",problems)
    var paid_cash: int = int(shop.get("cash"))
    # Browse a different page before switching modes; STORE must return to
    # the actual held product, not leave the player stranded on another page.
    shop.call("_change_catalog_page",1)
    if not _qa_activate_by_focus(shop,mode):
        problems.append("Keyboard could not return to reserve with carried item")
        return
    _check(int(shop.get("desk_page")) == 0 and root.gui_get_focus_owner() == move and move.text == "STORE","Reserve switch did not reveal and focus held item",problems)
    shop.call("_handle_read_aloud_hotkey",_qa_key(KEY_F2))
    description = str(shop.get("last_narration_text"))
    _check(description.contains("STORE") and description.contains(item_name) and description.contains("without another charge"),"STORE speech lacks named item or payment rule",problems)
    shop.call("_handle_accessible_global_hotkey",_qa_key(KEY_F7))
    _check(str(shop.get("last_narration_text")).contains("Refill unavailable: place or store the item in hand first"),"Reserve F7 does not explain carrying block",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check(int(shop.get("cash")) == paid_cash and int(shop.get("carrying")) == -1 and int((shop.get("backroom_stock") as Array)[0]) == opening_reserve+1,"STORE charged again or lost held item",problems)
    _check(root.gui_get_focus_owner() == move and move.text == "REFILL","STORE did not keep actionable focus on same product",problems)
    if not _qa_activate_by_focus(shop,move):
        problems.append("Keyboard could not REFILL stored item")
        return
    _check(int(shop.get("cash")) == paid_cash and int((shop.get("stock") as Array)[0]) == opening_stock+2 and int((shop.get("backroom_stock") as Array)[0]) == opening_reserve,"Stored item could not be refilled without another payment",problems)
    var payload: Dictionary = shop.call("_build_save_payload")
    var expected_stock: Array = (shop.get("stock") as Array).duplicate()
    var expected_reserve: Array = (shop.get("backroom_stock") as Array).duplicate()
    shop.call("_reset_model")
    _check(bool(shop.call("_apply_save_payload",payload)) and int(shop.get("cash")) == paid_cash and shop.get("stock") == expected_stock and shop.get("backroom_stock") == expected_reserve,"Reserve workflow lost stock or cash on save restore",problems)
    print("RESERVE NONVISUAL: item=%s, keyboard BUY IN/REFILL, controller REFILL/STORE, focus and save checked" % item_name)

# Exercise the nonvisual customer control paths and the real checkout commit.
# The fixture fixes shopper intent and skips walking time, not payment rules.
func _qa_nonvisual_customer(shop: Node, problems: Array[String]) -> void:
    shop.call("_reset_keyboard_keys")
    shop.call("_reset_controller_profile")
    shop.set("alternate_keys", {"backward":KEY_T,"interact":KEY_B})
    shop.set("spoken_ui",true)
    shop.set("picture_guides",false)
    shop.call("_change_narration_volume",1.0)
    shop.call("_new_game")
    shop.call("_skip_tutorial")
    shop.set("day",2)
    var stock: Array = shop.get("stock")
    stock[1]=1
    stock[2]=1
    shop.call("_spawn_customer")
    shop.set("customer_target",1)
    shop.set("customer_budget",100)
    shop.call("_start_customer_help")
    var desk: Control = shop.get("desk_ui")
    if not desk.visible:
        shop.call("_unhandled_input",_qa_key(KEY_TAB))
    var other: Button = shop.get("desk_next_alternative")
    var assist: Button = shop.get("desk_assist_button")
    var before_cash: int = int(shop.get("cash"))
    var before_sales: int = int(shop.get("total_sales"))
    shop.call("_handle_accessible_global_hotkey",_qa_key(KEY_F7))
    var readout: String = str(shop.get("last_narration_text"))
    _check(readout.contains("2 available choices") and readout.contains("Selected: Old Book Set") and readout.contains("No time limit"),"F7 omitted selected help choice or request deadline",problems)
    if not _qa_activate_by_focus(shop,other):
        problems.append("Keyboard could not cycle shopper choices")
        return
    _check(int(shop.get("desk_alternative_index"))==2 and other.tooltip_text.contains("Table Lamp"),"Other Item did not identify the selected replacement",problems)
    shop.call("_handle_read_aloud_hotkey",_qa_key(KEY_F2))
    readout = str(shop.get("last_narration_text"))
    _check(readout.contains("Selected: Table Lamp") and readout.contains("2 available choices"),"F2 omitted selected substitute",problems)
    if not _qa_activate_by_focus(shop,assist):
        problems.append("Keyboard could not activate Help Shopper")
        return
    _check(int(shop.get("customer_target"))==2 and int(shop.get("cash"))==before_cash and int(shop.get("total_sales"))==before_sales and int(stock[2])==1,"Customer help prematurely settled or changed selected product",problems)
    if not _qa_activate_by_focus(shop,shop.get("desk_close_button")):
        problems.append("Keyboard could not close desk after help")
        return
    shop.call("_route_customer_to_checkout")
    var quote: int = int(shop.call("_customer_checkout_price"))
    shop.call("_begin_checkout_payment")
    readout = str(shop.get("last_narration_text"))
    _check(readout.contains("Checkout pending: Table Lamp") and readout.contains("%d dollars" % quote) and readout.contains("No payment yet"),"Checkout arrival omitted pending quote",problems)
    _check(int(shop.get("cash"))==before_cash and int(stock[2])==1,"Checkout announcement changed economy",problems)
    shop.call("_update_customer",1.0)
    _check(int(shop.get("cash"))==before_cash+quote and int(stock[2])==0 and int(shop.get("total_sales"))==before_sales+1,"Help checkout did not settle exactly once",problems)
    _check(str(shop.call("_customer_accessible_summary")).contains("Purchased Table Lamp"),"Completed checkout readout lost purchase outcome",problems)
    # A second real visit opens a deterministic bargain. Accepting the quote
    # must not change cash until the actual locked basket pays.
    shop.call("_dismiss_customer")
    stock[0]=1
    shop.call("_spawn_customer")
    shop.set("customer_target",0)
    var asking: int = int(shop.call("_next_unit_price",0))
    var offer: int = asking-1
    shop.set("customer_budget",offer)
    shop.call("_open_customer_bargain")
    var bargain: Control = shop.get("customer_bargain_ui")
    var accept: Button = shop.get("customer_bargain_accept")
    var keep: Control = root.gui_get_focus_owner()
    _check(bargain.visible and keep is Button and (keep as Button).text=="KEEP ORIGINAL PRICE","Bargaining did not start with safe decline focus",problems)
    _check(keep is Button and str(shop.call("_accessible_button_description",keep)).contains("without a purchase"),"Decline bargain lacks no-sale consequence",problems)
    _check(accept.tooltip_text.contains("Retro Radio") and accept.tooltip_text.contains("%d dollars" % offer) and accept.tooltip_text.contains("No payment until checkout"),"Bargain accept lacks named price and pending payment",problems)
    before_cash = int(shop.get("cash"))
    if not _qa_activate_by_focus(shop,accept):
        problems.append("Keyboard could not accept bargain")
        return
    _check(int(shop.get("customer_agreed_price"))==offer and int(shop.get("cash"))==before_cash and int(stock[0])==1,"Bargain acceptance charged before checkout",problems)
    shop.call("_route_customer_to_checkout")
    shop.call("_begin_checkout_payment")
    readout = str(shop.get("last_narration_text"))
    _check(readout.contains("Retro Radio") and readout.contains("%d dollars" % offer) and readout.contains("No payment yet"),"Agreed price was not announced at checkout",problems)
    shop.call("_update_customer",1.0)
    _check(int(shop.get("cash"))==before_cash+offer and int(stock[0])==0,"Bargain checkout did not honor agreed amount",problems)
    # Fresh daily bargain fixture exercises controller decline and refusal.
    shop.call("_dismiss_customer")
    shop.set("day_bargain_offers",0)
    stock[0]=1
    shop.call("_spawn_customer")
    shop.set("customer_target",0)
    shop.set("customer_budget",int(shop.call("_next_unit_price",0))-1)
    shop.call("_open_customer_bargain")
    before_cash = int(shop.get("cash"))
    before_sales = int(shop.get("total_sales"))
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check(not bargain.visible and str(shop.get("customer_phase"))=="decline" and int(shop.get("cash"))==before_cash and int(shop.get("total_sales"))==before_sales and int(stock[0])==1,"Controller decline caused a phantom sale or stock change",problems)
    _check(str(shop.call("_customer_accessible_summary")).contains("No sale"),"Declined offer lacked spoken outcome",problems)
    # Check an invalid quote against actual settlement assessment, not a
    # simulated message. No sale after the price moves over budget.
    shop.call("_dismiss_customer")
    shop.call("_spawn_customer")
    shop.set("customer_target",0)
    shop.set("customer_budget",1)
    shop.call("_route_customer_to_checkout")
    shop.call("_begin_checkout_payment")
    _check(str(shop.get("last_narration_text")).contains("over budget") and str(shop.get("last_narration_text")).contains("No payment yet"),"Over-budget checkout had no accessible refusal warning",problems)
    shop.call("_update_customer",1.0)
    _check(int(shop.get("cash"))==before_cash and int(stock[0])==1 and int(shop.get("total_sales"))==before_sales,"Blocked payment changed cash or inventory",problems)
    print("CUSTOMER NONVISUAL: F2/F7, keyboard help and bargain, controller decline, real pending and settled checkout checked")

# Dedicated geometry and interactive zoom regression for the two trade modals.
func _qa_trade_offer_geometry(shop: Node,panel: Panel,body: Label,problems: Array[String]) -> void:
    var scroll: ScrollContainer=panel.get_node("TradeOfferText")
    _check(Rect2(Vector2.ZERO,Vector2(1280,720)).encloses(panel.get_rect()),"Trade offer exceeds logical canvas",problems)
    var seen: Array[Control]=[]
    for child in panel.get_children():
        if child is Control and child.visible:
            _check(Rect2(Vector2.ZERO,panel.size).grow(1.0).encloses(child.get_rect()),"Trade offer control outside panel: "+str(child.name),problems)
            for prior in seen:
                _check(not child.get_rect().intersects(prior.get_rect()),"Trade offer controls overlap: %s / %s" % [child.name,prior.name],problems)
            seen.append(child)
    _check(scroll.horizontal_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED and scroll.size.y>=120 and scroll.is_ancestor_of(body) and not body.clip_text,"Trade offer reading lane unavailable",problems)
    _check(body.get_theme_font_size("font_size")==2*int(body.get_meta("ui_original_font_size")),"Trade offer body did not double font",problems)
    _check((panel.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.r<0.03 and body.get_theme_color("font_color")==Color.WHITE,"Trade offer high contrast not applied",problems)

func _qa_trade_offer_zoom(shop: Node,problems: Array[String]) -> void:
    shop.call("_reset_keyboard_keys")
    shop.call("_reset_controller_profile")
    shop.set("alternate_keys",{"backward":KEY_T,"interact":KEY_B})
    shop.set("spoken_ui",true)
    shop.set("desk_zoom_200",false)
    shop.set("high_contrast",true)
    shop.set("large_text",true)
    shop.call("_new_game")
    shop.call("_skip_tutorial")
    shop.set("day",2)
    shop.call("_apply_accessibility",true)
    var stock: Array=shop.get("stock")
    stock[0]=1
    shop.call("_spawn_customer")
    shop.set("customer_target",0)
    shop.set("customer_budget",int(shop.call("_next_unit_price",0))-1)
    shop.call("_open_customer_bargain")
    var bargain: Panel=shop.get("customer_bargain_ui")
    var body: Label=shop.get("customer_bargain_description")
    var zoom: Button=bargain.get_node("TradeOfferZoom")
    var cash_before: int=int(shop.get("cash"))
    var sale_before: int=int(shop.get("total_sales"))
    var offer_before: int=int(shop.get("customer_bargain_offer"))
    if not _qa_activate_by_focus(shop,zoom):
        problems.append("Keyboard could not activate trade offer zoom")
        return
    await process_frame
    await process_frame
    _qa_trade_offer_geometry(shop,bargain,body,problems)
    _check(root.gui_get_focus_owner()==zoom and bool(shop.get("desk_zoom_200")) and int(shop.get("customer_bargain_offer"))==offer_before and int(shop.get("cash"))==cash_before and int(stock[0])==1,"Bargain zoom changed offer, transaction or focus",problems)
    var original: String=body.text
    body.text=original+"\n"+("Full transaction information stays available. ".repeat(25))+"END OF OFFER"
    await process_frame
    await process_frame
    var scroll: ScrollContainer=bargain.get_node("TradeOfferText")
    scroll.grab_focus()
    _check(scroll.get_v_scroll_bar().max_value>scroll.size.y,"Long trade text was not scrollable",problems)
    _check(bool(shop.call("_handle_trade_offer_scroll",_qa_key(KEY_PAGEDOWN))) and scroll.scroll_vertical>0,"Keyboard could not scroll trade text",problems)
    shop.call("_handle_read_aloud_hotkey",_qa_key(KEY_F2))
    _check(str(shop.get("last_narration_text")).contains("END OF OFFER"),"F2 omitted full scrollable offer",problems)
    body.text=original
    var decline: Button=null
    for child in bargain.get_children():
        if child is Button and child.text=="KEEP ORIGINAL PRICE":
            decline=child
    if not _qa_activate_by_focus(shop,decline):
        problems.append("Zoomed bargain could not be declined")
        return
    _check(not bargain.visible and int(shop.get("cash"))==cash_before and int(shop.get("total_sales"))==sale_before,"Zoomed decline caused sale",problems)
    shop.call("_dismiss_customer")
    shop.set("resident_offer_index",1)
    shop.set("resident_offer_cost",5)
    shop.set("resident_offer_decided",false)
    shop.call("_open_resident_offer")
    var resident: Panel=shop.get("resident_offer_ui")
    var resident_body: Label=shop.get("resident_offer_description")
    await process_frame
    await process_frame
    _qa_trade_offer_geometry(shop,resident,resident_body,problems)
    _check(root.gui_get_focus_owner() is Button and (root.gui_get_focus_owner() as Button).text=="BACK","Zoomed resident offer lost safe Back focus",problems)
    var resident_zoom: Button=resident.get_node("TradeOfferZoom")
    if not _qa_activate_by_focus(shop,resident_zoom):
        problems.append("Resident offer zoom toggle inaccessible")
        return
    await process_frame
    await process_frame
    _check(not bool(shop.get("desk_zoom_200")) and resident.size.x==880 and int(shop.get("cash"))==cash_before,"Compact resident restoration changed cash",problems)
    shop.call("_close_resident_offer")
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.call("_apply_accessibility",true)
    print("TRADE OFFER ZOOM: actual bargain and resident dialogs, 200 percent, scroll, focus and transaction isolation checked")

func _qa_report_zoom(shop: Node,problems: Array[String]) -> void:
    shop.call("_reset_keyboard_keys")
    shop.call("_reset_controller_profile")
    shop.set("alternate_keys",{"backward":KEY_T,"interact":KEY_B})
    shop.set("spoken_ui",true)
    shop.set("desk_zoom_200",false)
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.call("_new_game")
    shop.call("_skip_tutorial")
    shop.set("day",2)
    shop.set("day_sales",2)
    shop.set("day_visitors",3)
    shop.set("day_revenue",34)
    shop.set("qa_force_save_failure",true)
    shop.call("_finish_day")
    var report: Panel=shop.get("report_ui")
    var zoom: Button=report.get_node_or_null("ReportZoom")
    var reader: ScrollContainer=report.get_node_or_null("ReportReader")
    var action: Button=shop.get("report_continue")
    _check(report.visible and bool(shop.get("report_save_pending")) and action.text=="RETRY SAVE","Real close-day failure did not keep report open",problems)
    if zoom==null or reader==null:
        problems.append("Day report lacks 200 percent reading controls")
        shop.set("qa_force_save_failure",false)
        shop.call("_close_report")
        return
    var cash_before: int=int(shop.get("cash"))
    var history_before: Array=(shop.get("daily_history") as Array).duplicate(true)
    if not _qa_activate_by_focus(shop,zoom):
        problems.append("Keyboard could not activate report zoom")
        shop.set("qa_force_save_failure",false)
        shop.call("_close_report")
        return
    await process_frame
    await process_frame
    var body: Label=reader.get_node("ReportColumn/ReportReadout")
    _check(reader.visible and body.text.begins_with("SAVE FAILED") and body.text.contains("2 SOLD") and body.text.contains("34 INCOME"),"Zoomed retry report omitted or delayed essential information",problems)
    _check(body.get_theme_font_size("font_size")==46 and (shop.get("report_title") as Label).get_theme_font_size("font_size")==2*int((shop.get("report_title") as Label).get_meta("ui_original_font_size")) and action.get_theme_font_size("font_size")==36,"Report heading, figures or action not 200 percent",problems)
    _check(reader.get_rect().end.y<=action.position.y and action.get_rect().end.y<=report.size.y and report.size.y<=720 and reader.horizontal_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED,"Report reading lane or retry action clipped",problems)
    _check(root.gui_get_focus_owner()==zoom and int(shop.get("day"))==2 and int(shop.get("cash"))==cash_before and shop.get("daily_history")==history_before and bool(shop.get("report_save_pending")),"Report zoom changed ledger, cash, day, retry or focus",problems)
    var source: Label=shop.get("report_tomorrow")
    var before: String=source.text
    source.text=before+"\n"+("Storage details remain readable without advancing the day. ".repeat(25))+"END OF RETRY"
    shop.call("_layout_financial_report")
    await process_frame
    await process_frame
    reader.grab_focus()
    _check(reader.get_v_scroll_bar().max_value>reader.size.y,"Long retry report was not scrollable",problems)
    _check(bool(shop.call("_handle_trade_offer_scroll",_qa_key(KEY_PAGEDOWN))) and reader.scroll_vertical>0,"Keyboard could not scroll long report",problems)
    shop.call("_handle_read_aloud_hotkey",_qa_key(KEY_F2))
    _check(str(shop.get("last_narration_text")).contains("END OF RETRY") and str(shop.get("last_narration_text")).contains("2 SOLD"),"F2 did not read full report",problems)
    source.text=before
    shop.call("_layout_financial_report")
    if not _qa_activate_by_focus(shop,zoom):
        problems.append("Keyboard could not restore compact report")
    await process_frame
    _check(not reader.visible and (shop.get("report_text") as Label).visible and action.text=="RETRY SAVE" and bool(shop.get("report_save_pending")) and int(shop.get("day"))==2,"Compact restoration lost retry or changed day",problems)
    shop.set("qa_force_save_failure",false)
    if not _qa_activate_by_focus(shop,action):
        problems.append("Explicit retry save could not be activated")
        shop.call("_close_report")
    _check(not report.visible and int(shop.get("day"))==3 and (shop.get("daily_history") as Array).size()==1,"Explicit retry did not advance exactly once",problems)
    shop.set("large_text",false)
    shop.set("high_contrast",false)
    shop.call("_apply_accessibility",true)
    print("REPORT ZOOM: actual close-day failure, figures, F2, scroll, zoom and single explicit retry checked")

# Real input handlers plus atomic preference validation. Native GUI navigation
# remains a recovery channel, not proof of full keyboard/controller remapping.
func _qa_keyboard_replacement(shop: Node, problems: Array[String]) -> void:
    shop.call("_reset_keyboard_keys")
    shop.set("spoken_ui", false)
    shop.set("reduced_motion", true)
    shop.call("_new_game")
    var desk: Control = shop.get("desk_ui")
    var mode: Button = shop.get("keyboard_mode_button")
    _check(mode != null and mode.text.contains("KEEP ORIGINALS"), "Missing default additive mode", problems)
    _check(bool(shop.call("_assign_keyboard_key", "desk", KEY_F8)), "Free function key could not be assigned", problems)
    _check(bool(shop.call("_keyboard_action_matches","desk",KEY_TAB)) and bool(shop.call("_keyboard_action_matches","desk",KEY_F8)), "Additive mode lost a default", problems)
    _check(bool(shop.call("_toggle_keyboard_replacement")), "Replacement mode unavailable", problems)
    _check(mode.text.contains("REPLACE") and not bool(shop.call("_keyboard_action_matches","desk",KEY_TAB)), "Replacement mode retained original desk key", problems)
    var mapped: Dictionary = {"forward":KEY_Q,"interact":KEY_W,"toggle_read":KEY_F10,"read_catalogue":KEY_F9,"page_next":KEY_H,"back":KEY_B,"end_day":KEY_V,"help":KEY_M,"read":KEY_R}
    for action_name in mapped:
        _check(bool(shop.call("_assign_keyboard_key", action_name, int(mapped[action_name]))), "Replacement assignment rejected: " + str(action_name), problems)
    _check(not bool(shop.call("_keyboard_action_matches","forward",KEY_W)) and not bool(shop.call("_keyboard_action_matches","forward",KEY_UP)) and bool(shop.call("_keyboard_action_matches","interact",KEY_W)), "Retired movement key could not be reused without conflict", problems)
    _check(not bool(shop.call("_clear_alternate_key","forward")), "Clearing a reused original created a collision", problems)
    _check(not bool(shop.call("_toggle_keyboard_replacement")) and bool(shop.get("replace_original_keys")), "Switch to additive mode introduced a collision", problems)
    shop.call("_refresh_keyboard_keys")
    var configured: Dictionary = (shop.get("alternate_keys") as Dictionary).duplicate()
    shop.call("_restore_keyboard_preferences", {"alternate_keys":configured,"replace_original_keys":true})
    _check(shop.get("alternate_keys") == configured and bool(shop.get("replace_original_keys")), "Valid replacement preference failed round trip", problems)
    shop.call("_restore_keyboard_preferences", {"alternate_keys":{"forward":KEY_Q,"interact":KEY_Q},"replace_original_keys":true})
    _check((shop.get("alternate_keys") as Dictionary).is_empty() and not bool(shop.get("replace_original_keys")), "Corrupt preferences did not recover safe defaults", problems)
    shop.call("_restore_keyboard_preferences", {"alternate_keys":configured,"replace_original_keys":true})
    shop.call("_refresh_keyboard_keys")
    _check((shop.get("keyboard_title_hint") as Label).text.contains("F10") and (shop.get("keyboard_speech_help") as Label).text.contains("F9") and str(shop.call("_tutorial_keycap_text")).contains("F8"), "Visible keycap or narration guidance was not updated", problems)
    # Original global keys must do nothing after replacement; new keys work.
    var before_requests: int = int(shop.get("qa_narration_requests"))
    shop.call("_input",_qa_key(KEY_F6))
    _check(not bool(shop.get("spoken_ui")), "Old narration toggle still active", problems)
    shop.call("_input",_qa_key(KEY_F10))
    _check(bool(shop.get("spoken_ui")), "Replacement narration toggle failed", problems)
    shop.call("_unhandled_input",_qa_key(KEY_TAB))
    _check(not desk.visible, "Old desk key still opens shop desk", problems)
    shop.call("_unhandled_input",_qa_key(KEY_F8))
    _check(desk.visible, "Replacement desk key did not open shop desk", problems)
    var page: int = int(shop.get("desk_page"))
    _check(not bool(shop.call("_handle_desk_page_shortcut",_qa_key(KEY_PAGEDOWN))) and int(shop.get("desk_page")) == page, "Retired page key remained active", problems)
    _check(bool(shop.call("_handle_desk_page_shortcut",_qa_key(KEY_H))) and int(shop.get("desk_page")) == page+1, "Replacement page key did not navigate", problems)
    before_requests = int(shop.get("qa_narration_requests"))
    _check(not bool(shop.call("_handle_accessible_global_hotkey",_qa_key(KEY_F7))), "Old catalogue shortcut still reads", problems)
    _check(bool(shop.call("_handle_accessible_global_hotkey",_qa_key(KEY_F9))) and int(shop.get("qa_narration_requests")) > before_requests and str(shop.get("last_narration_text")).contains("Catalogue page"), "Replacement catalogue read failed", problems)
    var help: Control = shop.get("help_ui")
    shop.call("_open_help")
    shop.call("_unhandled_input",_qa_key(KEY_ESCAPE))
    _check(help.visible, "Retired Escape still closes Help", problems)
    shop.call("_unhandled_input",_qa_key(KEY_B))
    _check(not help.visible, "Replacement back did not close Help", problems)
    if desk.visible:
        shop.call("_toggle_desk")
    shop.call("_unhandled_input",_qa_key(KEY_N))
    var confirmation: Control = shop.get("close_day_confirm_ui")
    _check(not confirmation.visible, "Retired end-day key triggered confirmation", problems)
    shop.call("_unhandled_input",_qa_key(KEY_V))
    _check(confirmation.visible, "Replacement end-day key did not open safe confirmation", problems)
    shop.call("_unhandled_input",_qa_key(KEY_B))
    _check(not confirmation.visible and int(shop.get("day")) == 1, "Replacement back failed safe cancellation", problems)
    shop.call("_reset_keyboard_keys")
    _check(not bool(shop.get("replace_original_keys")) and bool(shop.call("_keyboard_action_matches","desk",KEY_TAB)) and bool(shop.call("_keyboard_action_matches","toggle_read",KEY_F6)), "Reset did not restore original bindings", problems)

func _qa_pad(button: int) -> InputEventJoypadButton:
    var event := InputEventJoypadButton.new()
    event.button_index = button
    event.pressed = true
    return event

func _qa_controller_profile(shop: Node, problems: Array[String]) -> void:
    var defaults: Dictionary = PAD_PROFILE_TEST.defaults()
    var bindings: Dictionary = defaults["bindings"]
    _check(bindings.size() == 22 and PAD_PROFILE_TEST.valid_bindings(bindings),"Controller action registry invalid",problems)
    _check(PAD_PROFILE_TEST.rebind(bindings,"back",-1).is_empty(),"Required Back can be unbound",problems)
    _check(PAD_PROFILE_TEST.rebind(bindings,"end_day",JOY_BUTTON_A).is_empty(),"Optional binding orphaned required Select",problems)
    var swapped: Dictionary = PAD_PROFILE_TEST.rebind(bindings,"use",JOY_BUTTON_Y)
    _check(not swapped.is_empty() and swapped.get("use") == JOY_BUTTON_Y and swapped.get("read") == JOY_BUTTON_A,"Controller swap failed",problems)
    var bad: Dictionary = bindings.duplicate()
    bad["use"] = JOY_BUTTON_B
    _check(PAD_PROFILE_TEST.restore({"bindings":bad})["bindings"] == bindings,"Controller duplicate did not recover defaults",problems)
    var transformed: Dictionary = PAD_PROFILE_TEST.transform(Vector2(0.1,0.1),Vector2(0.625,0),defaults)
    _check((transformed["move"] as Vector2).is_zero_approx() and is_equal_approx((transformed["look"] as Vector2).x,0.5),"Default controller response changed",problems)
    var axes: Dictionary = PAD_PROFILE_TEST.restore({"bindings":swapped,"swap_sticks":true,"move_invert_x":true,"move_invert_y":true,"look_invert_x":true,"look_invert_y":true,"look_speed":0,"deadzone":2})
    transformed = PAD_PROFILE_TEST.transform(Vector2(1,0),Vector2(0,1),axes)
    _check((transformed["move"] as Vector2).is_equal_approx(Vector2(0,-1)) and (transformed["look"] as Vector2).is_equal_approx(Vector2(-0.65,0)),"Stick swap/inversion/speed not applied",problems)
    axes["deadzone"] = 2
    transformed = PAD_PROFILE_TEST.transform(Vector2(0.3,0),Vector2.ZERO,axes)
    _check((transformed["look"] as Vector2).is_zero_approx(),"Selected dead zone ignored",problems)
    shop.call("_reset_controller_profile")
    shop.set("spoken_ui",false)
    shop.set("reduced_motion",true)
    shop.call("_new_game")
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_X))
    var desk: Control = shop.get("desk_ui")
    _check(desk.visible,"Default controller desk failed",problems)
    shop.call("_open_settings_menu")
    shop.call("_open_controller_ui")
    var editor: Control = shop.get("controller_ui")
    var keys: Dictionary = shop.get("controller_action_buttons")
    _check(editor.visible and keys.size() == 22 and bool(shop.call("_world_ui_blocks_gameplay")),"Controller editor not isolated",problems)
    var use_binding: Button = keys["use"] as Button
    use_binding.grab_focus()
    _check(use_binding.tooltip_text.is_empty() and (shop.get("controller_status") as Label).text.contains("SELECT") and str(shop.call("_accessible_button_description",use_binding)).contains("Editor uses default"),"Controller binding detail must stay in the status lane and readout",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    var picker: Control = shop.get("controller_pick_ui")
    var choices: Dictionary = shop.get("controller_choice_buttons")
    _check(picker.visible and not editor.visible,"Fixed editor navigation did not open picker",problems)
    (choices[JOY_BUTTON_Y] as Button).grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check(editor.visible and not picker.visible and str(shop.call("_pad_label","use")) == "Y" and str(shop.call("_pad_label","read")) == "A","Actual picker did not apply valid swap",problems)
    # A remains editor Select even after live Select moved to Y.
    (keys["desk"] as Button).grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check(picker.visible,"Editing recovery navigation changed with live Select",problems)
    (choices[JOY_BUTTON_RIGHT_STICK] as Button).grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    var changes: Dictionary = {"page_next":JOY_BUTTON_X,"back":JOY_BUTTON_RIGHT_SHOULDER,"end_day":JOY_BUTTON_LEFT_STICK,"read_catalogue":JOY_BUTTON_B}
    for action in changes:
        shop.call("_open_controller_picker",action)
        _check(bool(shop.call("_choose_controller_button",int(changes[action]))),"Controller action could not be rebound: "+str(action),problems)
    var saved: Dictionary = (shop.get("controller_profile") as Dictionary).duplicate(true)
    _check(PAD_PROFILE_TEST.restore(saved) == saved,"Controller preferences lost remaps",problems)
    shop.call("_open_controller_sticks")
    var stick_panel: Control = shop.get("controller_sticks_ui")
    var stick_buttons: Dictionary = shop.get("controller_axis_buttons")
    _check(stick_panel.visible and stick_buttons.size() == 7,"Controller axis options missing",problems)
    (stick_buttons["swap_sticks"] as Button).grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    (stick_buttons["look_invert_y"] as Button).grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    shop.set("tutorial_uses_controller",true)
    _check(str(shop.call("_pad_stick_name",true)) == "RIGHT STICK" and bool((shop.get("controller_profile") as Dictionary)["look_invert_y"]),"Controller axis UI did not update profile",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_B))
    _check(editor.visible and not stick_panel.visible,"Fixed editor Back could not close axis panel",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_B))
    _check((shop.get("settings_ui") as Control).visible and not editor.visible,"Fixed editor Back could not exit after rebinding B",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_RIGHT_SHOULDER))
    _check(desk.visible,"Replacement Back did not return from settings",problems)
    var page: int = int(shop.get("desk_page"))
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_X))
    _check(desk.visible and int(shop.get("desk_page")) == page+1,"Retired desk button did not execute its new page action",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_RIGHT_STICK))
    _check(not desk.visible,"Replacement desk button did not close it",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_X))
    _check(not desk.visible,"Retired desk button opened world desk",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_BACK))
    _check(bool(shop.get("spoken_ui")),"Controller speech toggle route failed",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_RIGHT_STICK))
    _check(desk.visible and str(shop.call("_tutorial_keycap_text")).contains("R3"),"Custom controller keycap or desk route failed",problems)
    var speech_count: int = int(shop.get("qa_narration_requests"))
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_B))
    _check(desk.visible and int(shop.get("qa_narration_requests")) > speech_count and str(shop.get("last_narration_text")).contains("Catalogue page"),"Mapped controller catalogue narration failed",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_LEFT_STICK))
    var confirm: Control = shop.get("close_day_confirm_ui")
    _check(confirm.visible and int(shop.get("day")) == 1,"End-day button bypassed confirmation",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_RIGHT_SHOULDER))
    _check(not confirm.visible and desk.visible and int(shop.get("day")) == 1,"Remapped back did not safely cancel day closure",problems)
    shop.call("_reset_controller_profile")
    _check(str(shop.call("_pad_label","use")) == "A" and str(shop.call("_pad_label","desk")) == "X" and str(shop.call("_pad_stick_name",true)) == "LEFT STICK","Controller reset did not restore defaults",problems)

func _qa_volume_slider_theme(shop: Node, problems: Array[String]) -> void:
    var previous: bool = bool(shop.get("high_contrast"))
    var sliders: Array = (shop.get("volume_sliders") as Array).duplicate()
    sliders.append(shop.get("narration_volume_slider"))
    _check(sliders.size() == 6,"Six audio sliders required",problems)
    for child in (shop.get("settings_ui") as Control).get_children():
        if child is Button or child is HSlider:
            _check((child as Control).tooltip_text.is_empty() and child.has_meta("input_detail"),"Settings descriptions must not cover other controls",problems)
    for mode in [false,true,false]:
        shop.set("high_contrast",mode)
        shop.call("_apply_accessibility_node",shop.get("settings_ui"))
        for item in sliders:
            var slider: HSlider = item as HSlider
            var track: StyleBoxFlat = slider.get_theme_stylebox("slider") as StyleBoxFlat
            var filled: StyleBoxFlat = slider.get_theme_stylebox("grabber_area") as StyleBoxFlat
            _check(track != null and filled != null,"Native volume slider tracks missing",problems)
            if track != null and filled != null:
                _check(track.bg_color == (Color("b8b8b8") if mode else Color("9baa9f")) and filled.bg_color == (Color.WHITE if mode else Color("f7e9c8")),"Slider theme not reversibly applied",problems)
            var grip: Image = slider.get_theme_icon("grabber").get_image()
            var focus: Image = slider.get_theme_icon("grabber_highlight").get_image()
            _check(grip.get_size() == Vector2i(18,18) and focus.get_size() == grip.get_size(),"Slider thumb dimensions changed",problems)
            _check(grip.get_pixel(8,8).is_equal_approx(Color("111111")) and focus.get_pixel(8,8).is_equal_approx(Color.WHITE),"Focus grip must visibly change shape, not just color",problems)
            _check(slider.focus_mode != Control.FOCUS_NONE and slider.min_value == 0.0 and slider.max_value == 1.0 and is_equal_approx(slider.step,0.05),"Volume slider input contract changed",problems)
            var previous_value: float = slider.value
            for value in [0.0,0.5,1.0]:
                slider.set_value_no_signal(value)
                _check(is_equal_approx(slider.value,value),"Volume slider endpoint or midpoint unreachable",problems)
            slider.set_value_no_signal(previous_value)
    shop.set("high_contrast",previous)
    shop.call("_apply_accessibility_node",shop.get("settings_ui"))

# True 200% in the settings page only; other menus must retain their own scale.
func _qa_settings_zoom(shop: Node, problems: Array[String]) -> void:
    shop.call("_open_settings_menu")
    var panel: Control = shop.get("settings_ui")
    var zoom: Button = shop.get("settings_zoom_button")
    var done: Button = shop.get("settings_done_button")
    var scroll: ScrollContainer = shop.get("settings_zoom_scroll")
    var column: VBoxContainer = shop.get("settings_zoom_column")
    var items: Array = shop.get("settings_zoom_items")
    var detail: Label = shop.get("settings_detail_label")
    var original_rects: Dictionary = {}
    for item in items:
        original_rects[item] = item.position
    var initial_count: int = 0
    for child in panel.get_children():
        if child is Button or child is HSlider:
            initial_count += 1
    var original_hud_size: int = (shop.get("hud_crosshair") as Label).get_theme_font_size("font_size")
    zoom.pressed.emit()
    await process_frame
    await process_frame
    _check(bool(shop.get("settings_zoom_200")) and panel.size.is_equal_approx(Vector2(1160,680)), "Settings 200% mode did not activate", problems)
    _check(scroll.visible and scroll.follow_focus and scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and column.size.x <= scroll.size.x and scroll.get_v_scroll_bar().max_value > scroll.size.y, "Zoom must use one vertical scroll lane", problems)
    _check((shop.get("hud_crosshair") as Label).get_theme_font_size("font_size") == original_hud_size,"Settings-only zoom affected gameplay HUD",problems)
    var controls: Array[Control] = []
    for item in items:
        var control: Control = item as Control
        _check(control.get_parent() == column and control.size.x <= scroll.size.x + 0.5, "Zoom row outside scroll width: " + str(control.name), problems)
        if control.has_meta("ui_original_font_size"):
            _check(control.get_theme_font_size("font_size") == int(control.get_meta("ui_original_font_size"))*2,"Zoom row not doubled: " + str(control.name),problems)
        if control is HSlider:
            _check(control.get_theme_icon("grabber").get_size() == Vector2(36,36),"Zoom slider grip did not double",problems)
        if control.focus_mode != Control.FOCUS_NONE:
            controls.append(control)
    controls.append(zoom)
    controls.append(done)
    # One additional focus stop is the readable speech guide.
    _check(controls.size() == initial_count + 1, "Zoom lost an existing input control", problems)
    for index in range(controls.size()):
        var control: Control = controls[index]
        control.grab_focus()
        await process_frame
        _check(root.gui_get_focus_owner() == control,"Zoom focus not reachable: " + str(control.name),problems)
        _check(control.find_next_valid_focus() == controls[(index+1)%controls.size()] and control.find_prev_valid_focus() == controls[(index+controls.size()-1)%controls.size()],"Zoom focus chain out of order",problems)
        if column.is_ancestor_of(control):
            var rect: Rect2 = control.get_global_rect()
            var lane: Rect2 = scroll.get_global_rect()
            _check(lane.grow(1.0).encloses(rect),"Focused zoom row not visible: " + str(control.name),problems)
        if control is Button or control is HSlider:
            shop.call("_show_settings_detail",control)
            await process_frame
            _check(detail.position.y + maxf(detail.size.y,detail.get_combined_minimum_size().y) <= 615.5,"Zoom explanation overlaps footer: %s / %s / min=%s" % [str(control.name),detail.text,detail.get_combined_minimum_size()],problems)
    var master: HSlider = (shop.get("volume_sliders") as Array)[0]
    (shop.get("font_style_button") as Button).grab_focus()
    await process_frame
    master.grab_focus()
    await process_frame
    await process_frame
    var master_heading: Label = (shop.get("volume_labels") as Array)[0]
    _check(scroll.get_global_rect().grow(1.0).encloses(master_heading.get_global_rect().merge(master.get_global_rect())),"Zoom slider heading scrolled out when returning from bottom",problems)
    _check(scroll.get_v_scroll_bar().get_theme_stylebox("grabber") is StyleBoxFlat,"Zoom scrollbar needs explicit visible thumb",problems)
    master.value = 0.5
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_DPAD_RIGHT))
    _check(is_equal_approx(master.value,0.55),"Zoom slider D-pad input changed",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_DPAD_DOWN))
    _check(root.gui_get_focus_owner() == controls[1],"Zoom D-pad navigation failed",problems)
    zoom.grab_focus()
    zoom.pressed.emit()
    await process_frame
    await process_frame
    _check(not bool(shop.get("settings_zoom_200")) and not scroll.visible and panel.size.is_equal_approx(Vector2(820,680)), "Settings compact mode did not restore",problems)
    for item in items:
        _check(item.get_parent() == panel and item.position.is_equal_approx(original_rects[item]),"Settings compact coordinates not restored",problems)
    _check(master.get_theme_icon("grabber").get_size() == Vector2(18,18),"Compact slider grip did not restore",problems)
    done.pressed.emit()
    _check(not panel.visible,"Settings Done no longer closes the menu",problems)

# Separate the real activation target from a pointer preview in both layouts.
func _qa_focus_precedence(shop: Node, problems: Array[String]) -> void:
    shop.call("_open_settings_menu")
    var panel: Control = shop.get("settings_ui")
    var heading: Label = shop.get("settings_zoom_detail_heading")
    var detail: Label = shop.get("settings_detail_label")
    var sliders: Array = (shop.get("volume_sliders") as Array).duplicate()
    sliders.append(shop.get("narration_volume_slider"))
    var master: HSlider = sliders[0]
    var music: HSlider = sliders[1]
    var sounds: HSlider = sliders[2]
    var old_master: float = master.value
    var old_music: float = music.value
    var prior_contrast: bool = bool(shop.get("high_contrast"))
    var motion := InputEventMouseMotion.new()
    motion.relative = Vector2(4,2)
    for zoom in [false,true]:
        if zoom != bool(shop.get("settings_zoom_200")):
            shop.call("_toggle_settings_zoom")
            await process_frame
        master.grab_focus()
        await process_frame
        await process_frame
        _check(heading.text == "FOCUSED CONTROL" and detail.text.begins_with("MASTER"),"Focus lane does not identify the real target",problems)
        var mark: Panel = master.get_node_or_null("InputFocusOutline") as Panel
        var other: Panel = music.get_node_or_null("InputFocusOutline") as Panel
        _check(mark != null and other != null and mark.visible and not other.visible and mark.mouse_filter == Control.MOUSE_FILTER_IGNORE and mark.focus_mode == Control.FOCUS_NONE and mark.size.is_equal_approx(master.size),"Focus-only slider marker must not consume input or change geometry",problems)
        # A stationary cursor can enter a new element when layout scrolls,
        # but must not overwrite the real selection's details.
        music.mouse_entered.emit()
        _check(detail.text.begins_with("MASTER"),"Passive hover overwrote focused slider",problems)
        music.gui_input.emit(motion)
        var generation: int = int(shop.get("ui_detail_generation"))
        _check(root.gui_get_focus_owner() == master and heading.text == "POINTER PREVIEW" and detail.text.begins_with("MUSIC") and mark.visible and not other.visible,"Pointer preview changed the input focus or lost its own label",problems)
        var value: float = master.value
        var untouched: float = music.value
        shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_DPAD_LEFT if value > 0.0 else JOY_BUTTON_DPAD_RIGHT))
        _check(not is_equal_approx(master.value,value) and is_equal_approx(music.value,untouched) and heading.text == "FOCUSED CONTROL" and detail.text.begins_with("MASTER"),"D-pad adjustment used preview instead of focus",problems)
        shop.call("_preview_ui_detail",music,generation)
        _check(heading.text == "FOCUSED CONTROL" and detail.text.begins_with("MASTER"),"Stale deferred pointer preview replaced new focus",problems)
        music.gui_input.emit(motion)
        music.mouse_exited.emit()
        _check(heading.text == "FOCUSED CONTROL" and detail.text.begins_with("MASTER"),"Pointer exit left an unrelated preview",problems)
        music.gui_input.emit(motion)
        shop.call("_track_ui_detail_input",_qa_key(KEY_TAB))
        _check(heading.text == "FOCUSED CONTROL" and detail.text.begins_with("MASTER"),"Keyboard navigation did not restore focus before GUI dispatch",problems)
        sounds.grab_focus()
        _check((sounds.get_node("InputFocusOutline") as Panel).visible and not mark.visible and detail.text.begins_with("SOUNDS"),"Focus outline or detail did not follow selection",problems)
        for mode in [false,true]:
            shop.set("high_contrast",mode)
            shop.call("_apply_accessibility_node",panel)
            var style: StyleBoxFlat = (sounds.get_node("InputFocusOutline") as Panel).get_theme_stylebox("panel") as StyleBoxFlat
            _check(style.border_width_left == 3 and style.bg_color.a == 0.0 and style.border_color == (Color("fff19a") if mode else Color("f4d186")),"Slider focus outline style not distinct or reversible",problems)
    if bool(shop.get("settings_zoom_200")):
        shop.call("_toggle_settings_zoom")
    master.value = old_master
    music.value = old_music
    shop.set("high_contrast",prior_contrast)
    shop.call("_apply_accessibility_node",panel)
    shop.call("_open_controller_ui")
    var mappings: Dictionary = shop.get("controller_action_buttons")
    var selected: Button = mappings["use"]
    var preview: Button = mappings["desk"]
    selected.grab_focus()
    var status: Label = shop.get("controller_status")
    _check(status.text.begins_with("Focus:") and status.text.contains("SELECT"),"Controller focus description absent",problems)
    preview.gui_input.emit(motion)
    _check(status.text.begins_with("Preview:") and root.gui_get_focus_owner() == selected,"Controller preview stole selected binding",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check((shop.get("controller_pick_ui") as Control).visible and str(shop.get("controller_pending")) == "use","Controller A selected hovered rather than focused binding",problems)
    shop.call("_close_controller_picker")
    shop.call("_close_controller_ui")
    shop.call("_close_settings")

# Exercise real existing purchase/stock/price/reserve callbacks in an enlarged
# catalogue. The fixture uses deterministic tutorial and unlocked reserve state.
func _qa_desk_zoom(shop: Node, problems: Array[String]) -> void:
    shop.call("_reset_keyboard_keys")
    shop.call("_reset_controller_profile")
    shop.call("_new_game")
    var desk: Control = shop.get("desk_ui") as Control
    if not desk.visible:
        shop.call("_toggle_desk")
    var zoom: Button = shop.get("desk_zoom_button") as Button
    var scroll: ScrollContainer = shop.get("desk_zoom_scroll") as ScrollContainer
    var content: Control = shop.get("desk_zoom_content") as Control
    var rows: Array = shop.get("desk_rows")
    var first: Dictionary = rows[0]
    var start_cash: int = int(shop.get("cash"))
    var start_stock: int = int((shop.get("stock") as Array)[0])
    var start_page: int = int(shop.get("desk_page"))
    var compact_pos: Vector2 = (first["card"] as Control).position
    zoom.pressed.emit()
    await process_frame
    await process_frame
    _check(bool(shop.get("desk_zoom_200")) and desk.size.is_equal_approx(Vector2(1160,690)), "Desk 200% not enabled",problems)
    _check(scroll.visible and scroll.follow_focus and scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and content.size.x <= scroll.size.x and scroll.get_v_scroll_bar().max_value > scroll.size.y,"Desk zoom must scroll vertically only",problems)
    _check(int(shop.get("cash")) == start_cash and int((shop.get("stock") as Array)[0]) == start_stock and int(shop.get("desk_page")) == start_page,"Zoom toggle changed transaction or page state",problems)
    var buy: Button = first["buy"] as Button
    buy.grab_focus()
    await process_frame
    await process_frame
    _check(scroll.get_global_rect().grow(1.5).encloses((first["card"] as Control).get_global_rect()),"First zoomed card not wholly visible with focused BUY",problems)
    _check(str(shop.call("_focused_readout")).contains(str((first["name"] as Label).text).strip_edges().trim_prefix("* ").trim_suffix(" *")) or str(shop.call("_focused_readout")).contains("Supplier price"),"Zoomed BUY lost readout",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check(int(shop.get("cash")) < start_cash and int(shop.get("carrying")) == 0,"Zoomed BUY did not use real purchase",problems)
    var stock_button: Button = first["stock"] as Button
    stock_button.grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check(int((shop.get("stock") as Array)[0]) == start_stock+1 and int(shop.get("carrying")) == -1,"Zoomed STOCK did not place paid item",problems)
    var plus: Button = first["plus"] as Button
    var before_price: int = int((shop.get("prices") as Array)[0])
    plus.grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check(int((shop.get("prices") as Array)[0]) == before_price+1,"Zoomed PRICE did not adjust one dollar",problems)
    # Test all nine cards, including the end of the scroll, in a controlled
    # unlocked fixture. Gameplay is tested through normal action callbacks.
    shop.set("tutorial_active",false)
    shop.set("total_sales",100)
    shop.set("cash",999)
    shop.set("desk_show_all",true)
    shop.set("desk_advanced",true)
    shop.call("_refresh_ui")
    shop.call("_focus_menu_controls",desk,"",true)
    await process_frame
    for row in rows:
        var card: Control = row["card"] as Control
        _check(card.visible and card.get_parent() == content,"All 9 zoomed cards not reachable",problems)
        for field in ["name","price","label","supplier","picture","icon","buy","stock","minus","plus","bulk"]:
            var control: Control = row[field] as Control
            if control.visible:
                _check(card.get_rect().grow(1.0).encloses(control.get_rect()),"Zoom card overlaps other card: %s / %s / %s" % [(row["name"] as Label).text,field,control.get_rect()],problems)
            if control.has_meta("ui_original_font_size"):
                _check(control.get_theme_font_size("font_size") == 2*int(control.get_meta("ui_original_font_size")),"Desk card text not doubled: " + field,problems)
    var last: Dictionary = rows[8]
    var last_plus: Button = last["plus"] as Button
    last_plus.grab_focus()
    await process_frame
    await process_frame
    _check(scroll.get_global_rect().grow(1.5).encloses((last["card"] as Control).get_global_rect()),"Last zoomed card focus did not scroll into view",problems)
    var next_focus: Control = last_plus.find_next_valid_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_DPAD_DOWN))
    _check(root.gui_get_focus_owner() == next_focus,"Desk zoom D-pad focus order changed",problems)
    shop.call("_change_catalog_page",1)
    _check(int(shop.get("desk_page")) == start_page+1,"Zoomed page navigation failed",problems)
    shop.call("_change_catalog_page",-1)
    shop.call("_toggle_backroom_desk")
    _check(bool(shop.get("desk_backroom_mode")) and buy.text == "BUY IN","Zoomed reserve catalogue did not switch",problems)
    var before_reserve: int = int((shop.get("backroom_stock") as Array)[0])
    start_cash = int(shop.get("cash"))
    buy.grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check(int((shop.get("backroom_stock") as Array)[0]) == before_reserve+1 and int(shop.get("cash")) < start_cash,"Zoomed reserve BUY IN failed",problems)
    _check(root.gui_get_focus_owner() == stock_button and str(shop.call("_focused_readout")).contains("REFILL"),"Zoomed reserve purchase did not focus REFILL",problems)
    start_cash = int(shop.get("cash"))
    start_stock = int((shop.get("stock") as Array)[0])
    stock_button.grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check(int((shop.get("backroom_stock") as Array)[0]) == before_reserve and int((shop.get("stock") as Array)[0]) == start_stock+1 and int(shop.get("cash")) == start_cash,"Zoomed REFILL changed payment or stock incorrectly",problems)
    _check(before_reserve > 0 or root.gui_get_focus_owner() == buy,"Zoomed last REFILL did not return to BUY IN",problems)
    shop.call("_message","Zoomed transaction notice stays readable.")
    shop.set("message_time",0.0)
    shop.call("_sync_desk_hud")
    var notice: ScrollContainer = shop.get("desk_zoom_notice_scroll") as ScrollContainer
    _check(notice.visible and (shop.get("desk_notice_label") as Label).text.contains("Zoomed transaction"),"Zoomed notice timed out or disappeared",problems)
    shop.call("_toggle_backroom_desk")
    zoom.pressed.emit()
    await process_frame
    await process_frame
    _check(not bool(shop.get("desk_zoom_200")) and not scroll.visible and desk.size.is_equal_approx(Vector2(942,690)) and (first["card"] as Control).position.is_equal_approx(compact_pos) and buy.get_parent() == desk,"Compact desk did not restore",problems)
    _check(not notice.visible and not bool(shop.get("settings_zoom_200")),"Desk preference interfered with settings or notice",problems)
    shop.call("_toggle_desk")

# Target-native acceptance of the enlarged reader; each action is an existing
# catalogue/ledger callback. No new or duplicated business model.
func _qa_ledger_zoom_bounds(shop: Node, problems: Array[String]) -> void:
    var panel: Control = shop.get("ledger_ui")
    var scroll: ScrollContainer = shop.get("ledger_zoom_scroll")
    var column: VBoxContainer = shop.get("ledger_zoom_column")
    var body: Label = shop.get("ledger_zoom_readout")
    var title: Label = shop.get("ledger_heading")
    await process_frame
    await process_frame
    var rect := Rect2(Vector2.ZERO,panel.size)
    _check(panel.size.is_equal_approx(Vector2(1160,690)) and scroll.visible and scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED and column.size.x <= scroll.size.x and body.get_parent()==column and not body.clip_text and scroll.size.y>=160.0,"Ledger zoom lane invalid: "+title.text,problems)
    _check(body.get_theme_font_size("font_size")==2*int(body.get_meta("ui_original_font_size")) and body.text == str(shop.call("_ledger_zoom_text")) and not body.text.is_empty(),"Ledger zoom text not doubled or missing current snapshot: "+title.text,problems)
    var surfaces: Array = [title,shop.get("ledger_zoom_hint"),scroll,shop.get("ledger_zoom_button"),shop.get("ledger_back_button")]
    _check(str(shop.call("_accessible_button_description",shop.get("ledger_zoom_button"))).contains("Restore regular ledger charts"),"Zoom action lost its explicit reading detail",problems)
    for button in shop.get("ledger_zoom_actions"):
        if button.visible:
            surfaces.append(button)
            _check(button.get_theme_font_size("font_size")==2*int(button.get_meta("ui_original_font_size")),"Ledger button not doubled: "+button.text,problems)
    for i in range(surfaces.size()):
        var item: Control = surfaces[i]
        var extent := Rect2(item.position,item.size.max(item.get_combined_minimum_size()))
        if item is Button:
            _check(item.tooltip_text.is_empty() and item.has_meta("input_detail"),"Ledger tooltips must not overlay 200% controls: "+item.text,problems)
        _check(rect.grow(0.5).encloses(extent),"Ledger zoom target outside panel: %s / %s" % [title.text,item.name],problems)
        for j in range(i):
            _check(not Rect2(surfaces[j].position,surfaces[j].size.max(surfaces[j].get_combined_minimum_size())).intersects(extent),"Ledger zoom overlap: %s / %s %s / %s %s" % [title.text,item.name,extent,surfaces[j].name,surfaces[j].get_rect()],problems)
    for source in ["ledger_text","ledger_trend_chart","ledger_stock_chart","ledger_market_chart","ledger_customer_chart","ledger_memory_panel","ledger_day_panel","ledger_world_panel","ledger_events_panel","ledger_product_panel","keepsake_album_scroll","keepsake_album_picture"]:
        _check(not (shop.get(source) as Control).visible,"Old fixed data surface visible in zoom: "+source,problems)
    var focused: Control=root.gui_get_focus_owner()
    _check(focused!=null and panel.is_ancestor_of(focused) and focused.is_visible_in_tree(),"Ledger focus not reachable: "+title.text,problems)

func _qa_ledger_press(shop: Node, property: String, expected: String, problems: Array[String]) -> void:
    var button: Button=shop.get(property)
    _check(button.visible and not button.disabled,"Ledger action unavailable: "+property,problems)
    button.grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    await _qa_ledger_zoom_bounds(shop,problems)
    _check((shop.get("ledger_heading") as Label).text==expected,"Ledger navigation did not reach "+expected,problems)

func _qa_ledger_zoom(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var history: Array=shop.get("daily_history")
    var original_font: int=int(shop.get("font_mode"))
    var original_large: bool=bool(shop.get("large_text"))
    var original_contrast: bool=bool(shop.get("high_contrast"))
    for day_index in range(1,8):
        history.append({"day":day_index,"revenue":day_index*10,"cash_change":(day_index-4)*8,"sales":day_index,"visitors":day_index+3,"hot_sales":1,"trend":"Home","product_demand":{"0":{"sold":2,"missing":1}}})
    history[6].erase("cash_change")
    shop.set("day",8)
    shop.set("cash",1234)
    var notices: Array=shop.get("notice_history")
    notices.append("Long notice. "+"A full transaction detail remains readable at this scale. ".repeat(30)+"END OF NOTICE")
    var discovered: Array=shop.get("discovered_keepsakes")
    if not 0 in discovered:
        discovered.append(0)
    shop.set("last_keepsake_index",0)
    shop.call("_open_ledger")
    var panel: Control=shop.get("ledger_ui")
    var zoom: Button=shop.get("ledger_zoom_button")
    var back: Button=shop.get("ledger_back_button")
    var scroll: ScrollContainer=shop.get("ledger_zoom_scroll")
    var body: Label=shop.get("ledger_zoom_readout")
    var prior: Dictionary=shop.call("_build_save_payload")
    var rng_before: int=(shop.get("rng") as RandomNumberGenerator).state
    zoom.grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    await _qa_ledger_zoom_bounds(shop,problems)
    _check(body.text.contains("Cash $1234") and body.text.contains("Day 7") and not bool(shop.get("desk_zoom_200")) and not bool(shop.get("settings_zoom_200")),"Ledger zoom does not show real summary or changed a different preference",problems)
    shop.call("_sync_desk_hud")
    _check(not (shop.get("hud_ui") as Control).visible,"Enlarged ledger must not stack the world HUD",problems)
    await _qa_ledger_press(shop,"ledger_trend_button","CASH FLOW",problems)
    _check(body.text.contains("Cash change not recorded") and body.text.contains("not accounting profit"),"Cash-flow text lost missing data or qualifier",problems)
    await _qa_ledger_press(shop,"ledger_day_button","DAY OVERVIEW",problems)
    _check(body.text.contains("Daily goal") and body.text.contains("Trading paused"),"Day data missing",problems)
    await _qa_ledger_press(shop,"ledger_day_button","CASH FLOW",problems)
    await _qa_ledger_press(shop,"ledger_stock_button","STOCK",problems)
    _check(body.text.contains("on shelf") and body.text.contains("reserved") and body.text.contains("free"),"Stock quantities missing in text view",problems)
    await _qa_ledger_press(shop,"ledger_product_button","PRODUCTS",problems)
    var item_before: int=int(shop.get("ledger_product_index"))
    await _qa_ledger_press(shop,"ledger_product_next","PRODUCTS",problems)
    _check(int(shop.get("ledger_product_index"))==item_before+1 and body.text.contains("Unknown dates"),"Product page or acquisition data missing",problems)
    await _qa_ledger_press(shop,"ledger_product_prev","PRODUCTS",problems)
    await _qa_ledger_press(shop,"ledger_product_priority","PRODUCTS",problems)
    await _qa_ledger_press(shop,"ledger_events_button","EVENTS",problems)
    _check(body.text.contains("Backroom storage") and (body.text.contains("Latest result") or body.text.contains("No decision result")),"Event snapshot missing",problems)
    await _qa_ledger_press(shop,"ledger_market_button","MARKET OVERVIEW",problems)
    _check(body.text.contains("Featured sales") and body.text.contains("All sales"),"Market rows missing",problems)
    await _qa_ledger_press(shop,"ledger_world_button","WORLD OVERVIEW",problems)
    _check(body.text.contains("not a guaranteed visitor count"),"World snapshot qualifier missing",problems)
    await _qa_ledger_press(shop,"ledger_customer_button","CUSTOMER INSIGHT",problems)
    _check(body.text.contains("NOW:") and body.text.contains("Snapshot"),"Shopper phase data missing",problems)
    await _qa_ledger_press(shop,"ledger_memory_button","SHOPPER MEMORY",problems)
    _check(body.text.contains("Preference:") and body.text.contains("Last item:"),"Shopper memory records missing",problems)
    for font_choice in [0,1]:
        for comfort in [false,true]:
            shop.set("font_mode",font_choice)
            shop.set("high_contrast",comfort)
            shop.set("large_text",comfort)
            shop.call("_apply_accessibility",true)
            await _qa_ledger_zoom_bounds(shop,problems)
    await _qa_ledger_press(shop,"ledger_trend_button","BUSINESS LEDGER",problems)
    await _qa_ledger_press(shop,"notice_history_tab","RECENT NOTICES",problems)
    _check(body.text.contains("END OF NOTICE"),"Long notice truncated or unavailable",problems)
    scroll.grab_focus()
    await process_frame
    _check(root.gui_get_focus_owner()==scroll and scroll.get_v_scroll_bar().max_value>scroll.size.y,"Long ledger page must be vertically scrollable and focusable",problems)
    var old_scroll: int=scroll.scroll_vertical
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_DPAD_RIGHT))
    _check(scroll.scroll_vertical>old_scroll,"Controller cannot scroll ledger text",problems)
    old_scroll=scroll.scroll_vertical
    _check(bool(shop.call("_handle_ledger_zoom_scroll",_qa_key(KEY_PAGEDOWN))) and scroll.scroll_vertical>old_scroll,"Keyboard cannot page ledger text",problems)
    _check(str(shop.call("_focused_readout")).contains("END OF NOTICE"),"Read focus lost part of the notice",problems)
    await _qa_ledger_press(shop,"keepsake_album_tab","BUSINESS LEDGER",problems)
    await _qa_ledger_press(shop,"keepsake_album_tab","OLD THINGS ALBUM",problems)
    _check(body.text.contains("OLD THINGS, NEW HOMES") and (shop.get("ledger_zoom_picture") as TextureRect).visible and body.get_theme_font_size("font_size")==46,"Album image or enlarged caption missing",problems)
    await _qa_ledger_press(shop,"keepsake_album_next","OLD THINGS ALBUM",problems)
    await _qa_ledger_press(shop,"keepsake_album_prev","OLD THINGS ALBUM",problems)
    await _qa_ledger_press(shop,"keepsake_album_tab","BUSINESS LEDGER",problems)
    await _qa_ledger_press(shop,"ledger_trend_button","CASH FLOW",problems)
    zoom.pressed.emit()
    await process_frame
    await process_frame
    _check(not bool(shop.get("ledger_zoom_200")) and panel.size.is_equal_approx(Vector2(770,565)) and not scroll.visible and (shop.get("ledger_trend_chart") as Control).visible and bool(shop.get("ledger_trend_mode")),"Compact chart or page not restored",problems)
    _check(back.position.is_equal_approx(Vector2(619,20)),"Compact return control position changed",problems)
    _check(back.tooltip_text=="Return to shop desk." and not back.has_meta("input_detail") and zoom.tooltip_text.contains("Switch to 200%"),"Regular tooltips were not restored",problems)
    var after: Dictionary=shop.call("_build_save_payload")
    _check(prior==after and (shop.get("rng") as RandomNumberGenerator).state==rng_before,"Ledger reader modified business save or RNG",problems)
    shop.set("font_mode",original_font)
    shop.set("large_text",original_large)
    shop.set("high_contrast",original_contrast)
    shop.call("_apply_accessibility",true)
    back.pressed.emit()
    _check(not panel.visible,"Ledger back did not return to game",problems)

# Exact target-engine checks; synthetic keyboard/controller events and
# deterministic shopper fixture are not physical device or human acceptance.
func _qa_hud_reader_bounds(shop: Node, problems: Array[String]) -> void:
    await process_frame
    await process_frame
    var panel: Control = shop.get("hud_reader_ui")
    var scroll: ScrollContainer = shop.get("hud_reader_scroll")
    var body: Label = shop.get("hud_reader_body")
    var column: VBoxContainer = shop.get("hud_reader_column")
    _check(panel.visible and panel.size.is_equal_approx(Vector2(1160,690)) and scroll.size.y>=160 and scroll.horizontal_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED and column.size.x<=scroll.size.x and not body.clip_text,"World HUD reader viewport invalid",problems)
    var controls: Array = [shop.get("hud_reader_title"),shop.get("hud_reader_hint"),scroll,shop.get("hud_reader_back"),shop.get("hud_reader_resume")]
    for i in range(controls.size()):
        var item: Control = controls[i]
        var extent := Rect2(item.position,item.size.max(item.get_combined_minimum_size()))
        _check(Rect2(Vector2.ZERO,panel.size).grow(0.5).encloses(extent),"World reader target outside panel: "+str(item.name),problems)
        for j in range(i):
            var other: Control = controls[j]
            _check(not Rect2(other.position,other.size.max(other.get_combined_minimum_size())).intersects(extent),"World reader targets overlap: %s %s / %s %s" % [item.name,extent,other.name,other.get_rect()],problems)
        if item.has_meta("hud_reader_scalable"):
            _check(item.get_theme_font_size("font_size")==2*int(item.get_meta("ui_original_font_size")),"World reader control font not doubled",problems)
        if item is Button:
            _check(item.tooltip_text.is_empty() and item.has_meta("input_detail"),"World reader button overlay or description lost",problems)
    _check(body.get_theme_font_size("font_size")==38 and root.gui_get_focus_owner()!=null and panel.is_ancestor_of(root.gui_get_focus_owner()),"World reader body not doubled or focus escaped",problems)

func _qa_hud_reader(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var old_font: int = int(shop.get("font_mode"))
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_relaxed: bool = bool(shop.get("relaxed_mode"))
    shop.set("relaxed_mode",false)
    shop.call("_reset_keyboard_keys")
    shop.call("_reset_controller_profile")
    _check(str(shop.call("_keyboard_controls_guide")).contains("HUD DETAILS 200%: review"),"HUD reader keyboard guide format or instructions are invalid",problems)
    # Run existing production transaction functions, with a deterministic checkout.
    shop.call("_toggle_desk")
    var opening_cash: int = int(shop.get("cash"))
    shop.call("_buy_product",0)
    _check(int(shop.get("cash"))<opening_cash and int(shop.get("carrying"))==0,"HUD reader fixture purchase failed",problems)
    shop.call("_stock_from_desk",0)
    shop.call("_change_price",0,1)
    shop.call("_toggle_desk")
    shop.set("customer_target",0)
    shop.set("customer_budget",99)
    var before_sale: int = int(shop.get("cash"))
    shop.call("_complete_sale")
    var cash: int = int(shop.get("cash"))
    var sales: int = int(shop.get("day_sales"))
    _check(cash>before_sale and sales==1,"HUD reader fixture checkout failed",problems)
    var status: Label = shop.get("hud_status")
    status.text = "STALE QA FIXTURE"
    shop.call("_open_ledger")
    _check(status.text.contains("CASH $%d" % cash) and status.text.contains("SALES %d" % sales),"Ledger opened before world status synchronized",problems)
    shop.call("_close_ledger")
    shop.call("_toggle_desk")
    # An expired notice remains available without replay or reading deadline.
    var long_notice: String = "Checkout completed. "+"Complete transaction details remain available after the world notice expires. ".repeat(28)+"END OF HUD NOTICE"
    var live_notice: Label = shop.get("hud_message")
    var more: Label = shop.get("hud_notice_more")
    var live_panel: Control = shop.get("hud_bottom_panel")
    var context: Control = shop.get("context_action_panel")
    var reticle: Control = shop.get("hud_crosshair")
    for face in [0,1]:
        for enlarged in [false,true]:
            shop.set("font_mode",face)
            shop.set("large_text",enlarged)
            shop.set("high_contrast",enlarged)
            shop.call("_apply_accessibility",true)
            shop.call("_message","Short notice")
            var short_height: float = live_panel.size.y
            _check(not more.visible and short_height<=60.0 and live_notice.get_visible_line_count()==1,"Short HUD notice must stay compact",problems)
            shop.call("_message","One\nTwo\nThree\nFour")
            var four_visible: int = live_notice.get_visible_line_count()
            _check(four_visible>=2 and four_visible<=4 and more.visible==(four_visible<4),"Four lines must show overflow guidance only when actual font metrics require it",problems)
            shop.call("_message","One\nTwo\nThree\nFour\nFive")
            _check(more.visible and live_notice.get_visible_line_count()>=2 and live_notice.get_visible_line_count()<=4,"Five lines must expose the full-reading route",problems)
            shop.call("_message",long_notice)
            shop.call("_refresh_context_action_hint",-1,true)
            _check(live_notice.text==long_notice and str(shop.get("last_status_message"))==long_notice and (shop.get("notice_history") as Array).back()==long_notice,"World preview must preserve raw notice and history",problems)
            _check(more.visible and more.text.contains("HUD DETAILS 200%") and live_notice.get_visible_line_count()>=2 and live_notice.get_visible_line_count()<=4 and live_notice.get_line_count()>4,"Long HUD notice must expose up to four visible rows and full-reading route",problems)
            _check(live_panel.size.y<=180.0 and is_equal_approx(live_panel.get_rect().end.y,702.0) and not live_panel.get_rect().intersects(reticle.get_rect()),"Long HUD notice covers the centre or exceeds the screen budget: face=%d large=%s panel=%s reticle=%s rows=%d" % [face,enlarged,live_panel.get_rect(),reticle.get_rect(),live_notice.get_visible_line_count()],problems)
            _check(Rect2(Vector2.ZERO,live_panel.size).encloses(more.get_rect()) and not more.get_rect().intersects(live_notice.get_rect()) and context.position.y>=0 and not context.get_rect().intersects(live_panel.get_rect()),"Long HUD notice and context cue overlap",problems)
            shop.call("_message","Short notice")
            _check(not more.visible and is_equal_approx(live_panel.size.y,short_height),"HUD notice must shrink after long message",problems)
    # Deliberately tall metrics: font size stays unchanged; fewer preview
    # lines may fit, but the raw message and reading route must remain intact.
    var original_spacing: int = live_notice.get_theme_constant("line_spacing")
    var had_spacing_override: bool = live_notice.has_theme_constant_override("line_spacing")
    var original_size: int = live_notice.get_theme_font_size("font_size")
    live_notice.add_theme_constant_override("line_spacing",28)
    shop.call("_message",long_notice)
    # Up to four rows, not a two-row minimum: at artificially tall line
    # metrics a single intact line plus the reading route remains valid.
    var stress_rows: int = live_notice.get_visible_line_count()
    var stress_fit: bool = Rect2(Vector2.ZERO,live_panel.size).encloses(more.get_rect()) and not live_notice.get_rect().intersects(more.get_rect())
    print("HUD STRESS: font=%d rows=%d panel=%s route=%s" % [live_notice.get_theme_font_size("font_size"),stress_rows,live_panel.get_rect(),more.get_rect()])
    _check(live_notice.get_theme_font_size("font_size")==original_size and stress_rows>=1 and stress_rows<=4 and live_panel.size.y<=180.0 and live_notice.text==long_notice and more.visible and stress_fit,"Tall fallback line metrics must preserve readable preview and route: original=%d actual=%d rows=%d height=%f more=%s fit=%s" % [original_size,live_notice.get_theme_font_size("font_size"),stress_rows,live_panel.size.y,more.visible,stress_fit],problems)
    if had_spacing_override:
        live_notice.add_theme_constant_override("line_spacing",original_spacing)
    else:
        live_notice.remove_theme_constant_override("line_spacing")
    shop.call("_message",long_notice)
    shop.set("message_time",0.001)
    shop.call("_advance_world_notice",0.02)
    _check(live_notice.text.is_empty() and not more.visible and float(shop.get("message_time"))==0.0 and str(shop.call("_focused_readout")).contains("END OF HUD NOTICE"),"Expired preview must hide while full notice remains readable",problems)
    var history_count: int = (shop.get("notice_history") as Array).size()
    _check(bool(shop.call("_handle_read_aloud_hotkey",_qa_key(KEY_F5))) and live_notice.text==long_notice and more.visible,"Keyboard replay must restore bounded full-source notice",problems)
    shop.set("message_time",0.001)
    shop.call("_advance_world_notice",0.02)
    var profile: Dictionary = (shop.get("controller_profile") as Dictionary).duplicate(true)
    var replay_profile: Dictionary = profile.duplicate(true)
    replay_profile["bindings"]["notice"] = JOY_BUTTON_LEFT_STICK
    shop.set("controller_profile",replay_profile)
    _check(bool(shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_LEFT_STICK))) and live_notice.text==long_notice and more.visible,"Remapped controller replay must restore bounded notice",problems)
    shop.set("controller_profile",profile)
    _check((shop.get("notice_history") as Array).size()==history_count,"Repeating a notice must not duplicate history",problems)
    shop.set("message_time",0.001)
    shop.call("_advance_world_notice",0.02)
    _check(live_notice.text.is_empty() and not more.visible,"Expired replay did not clear the preview",problems)
    shop.set("day_clock",30.0)
    var payload: Dictionary = shop.call("_build_save_payload")
    var rng_state: int = (shop.get("rng") as RandomNumberGenerator).state
    shop.call("_open_pause")
    var entry: Button = shop.get("hud_reader_entry")
    var body: Label = shop.get("hud_reader_body")
    var panel: Control = shop.get("hud_reader_ui")
    var scroll: ScrollContainer = shop.get("hud_reader_scroll")
    var pause: Control = shop.get("pause_ui")
    entry.grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    await _qa_hud_reader_bounds(shop,problems)
    _check(panel.visible and not pause.visible and bool(shop.get("paused")) and not (shop.get("hud_ui") as Control).visible and shop.call("_active_controller_menu")==panel,"World reader must own pause, focus and HUD",problems)
    _check(body.text.contains("Cash $%d" % cash) and body.text.contains("Sales %d /" % sales) and body.text.contains("Trading time left: %d seconds" % int((shop.call("_day_overview_snapshot") as Dictionary)["remaining"])) and body.text.contains("END OF HUD NOTICE") and body.text.contains("World context before pause"),"World reader lost current model data, remaining time or expired notice",problems)
    _check(root.gui_get_focus_owner()==scroll and scroll.get_v_scroll_bar().max_value>scroll.size.y,"World reader must focus a scrollable complete text",problems)
    for font_choice in [0,1]:
        for comfort in [false,true]:
            shop.set("font_mode",font_choice)
            shop.set("large_text",comfort)
            shop.set("high_contrast",comfort)
            shop.call("_apply_accessibility",true)
            await _qa_hud_reader_bounds(shop,problems)
    var old_scroll: int = scroll.scroll_vertical
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_DPAD_RIGHT))
    _check(scroll.scroll_vertical>old_scroll,"World reader controller scroll failed",problems)
    old_scroll=scroll.scroll_vertical
    _check(bool(shop.call("_handle_hud_reader_scroll",_qa_key(KEY_PAGEDOWN))) and scroll.scroll_vertical>old_scroll,"World reader keyboard paging failed",problems)
    scroll.scroll_vertical = int(ceil(scroll.get_v_scroll_bar().max_value))
    await process_frame
    await process_frame
    _check(body.get_global_rect().end.y <= scroll.get_global_rect().end.y-20.0,"World reader final wrapped line cannot scroll clear of bottom clip edge",problems)
    _check(str(shop.call("_focused_readout")).contains("END OF HUD NOTICE"),"World reader F2 text omitted expired notice tail",problems)
    var clock: float = float(shop.get("day_clock"))
    var visit_clock: float = float(shop.get("customer_timer"))
    shop.call("_process",8.0)
    _check(float(shop.get("day_clock"))==clock and float(shop.get("customer_timer"))==visit_clock and float(shop.get("message_time"))==0.0,"World reader advanced a time limit",problems)
    _check(payload==shop.call("_build_save_payload") and rng_state==(shop.get("rng") as RandomNumberGenerator).state,"World reader changed business save or RNG",problems)
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_B))
    _check(not panel.visible and pause.visible and bool(shop.get("paused")) and root.gui_get_focus_owner()==entry,"World reader back did not restore pause/focus",problems)
    entry.grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    await process_frame
    await process_frame
    _check(scroll.scroll_vertical==0,"World reader did not restore top of page",problems)
    (shop.get("hud_reader_resume") as Button).grab_focus()
    shop.call("_handle_joypad_button",_qa_pad(JOY_BUTTON_A))
    _check(not panel.visible and not pause.visible and not bool(shop.get("paused")) and (shop.get("hud_ui") as Control).visible and (shop.get("hud_crosshair") as Control).visible,"World reader resume did not restore HUD and aim",problems)
    shop.set("font_mode",old_font)
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.set("relaxed_mode",old_relaxed)
    shop.call("_apply_accessibility",true)
