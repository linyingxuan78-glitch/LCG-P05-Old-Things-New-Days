extends SceneTree
## Internal rendered evidence only; qa_mode avoids personal saves/preferences.
const OUT_DIR: String = "res://documentation/windows_visual_previews"

func _initialize() -> void:
    call_deferred("_run_capture")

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
        if child is BaseButton or child is Slider or child is Label:
            var control: Control = child as Control
            if control.is_visible_in_tree() and not Rect2(Vector2.ZERO, panel.size).encloses(control.get_rect()):
                push_error("VISUAL QA FAILED: responsive control outside panel: %s %s %s" % [label, control.name, control.get_rect()])
                return false
    if panel == shop.get("controller_ui") or panel == shop.get("controller_pick_ui"):
        var rows: Dictionary = shop.get("controller_action_buttons") if panel == shop.get("controller_ui") else shop.get("controller_choice_buttons")
        for entry in rows.values():
            var button: Button = entry as Button
            if button.size.x > 282.5 or button.get_combined_minimum_size().x > 282.5:
                push_error("INPUT VISUAL QA: oversized dense button %s %s" % [button.text,button.size])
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


func _shot(shop: Node3D, label: String, size: Vector2i, panel_name: String) -> bool:
    var panel: Control = shop.get(panel_name) as Control
    if panel == null:
        push_error("INPUT VISUAL QA: missing panel " + panel_name)
        return false
    return await _responsive_capture(shop, "input_" + label + "_%dx%d" % [size.x,size.y], size, panel)

func _run_capture() -> void:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR)) != OK:
        quit(1)
        return
    var scene: PackedScene = load("res://main.tscn") as PackedScene
    var shop: Node3D = scene.instantiate() as Node3D
    root.size = Vector2i(1280,720)
    shop.set("qa_mode",true)
    root.add_child(shop)
    await create_timer(3.0).timeout
    var normal := Vector2i(1280,720)
    var compact := Vector2i(960,540)
    var large := Vector2i(1920,1080)
    var ok: bool = true
    shop.call("_open_settings_menu")
    ok = (await _shot(shop,"settings_default",normal,"settings_ui")) and ok
    shop.call("_open_controller_ui")
    ok = (await _shot(shop,"controller_default",normal,"controller_ui")) and ok
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.set("reduced_motion",true)
    shop.call("_apply_accessibility")
    shop.call("_refresh_accessibility_buttons")
    shop.call("_open_controller_picker","use")
    ok = (await _shot(shop,"controller_picker_comfort",compact,"controller_pick_ui")) and ok
    ok = (await _shot(shop,"controller_picker_comfort",normal,"controller_pick_ui")) and ok
    ok = bool(shop.call("_choose_controller_button",JOY_BUTTON_Y)) and ok
    var sample: Dictionary = {"desk":JOY_BUTTON_RIGHT_STICK,"page_next":JOY_BUTTON_X,"back":JOY_BUTTON_RIGHT_SHOULDER,"end_day":JOY_BUTTON_LEFT_STICK,"read_catalogue":JOY_BUTTON_B}
    for action in sample:
        shop.call("_open_controller_picker",action)
        ok = bool(shop.call("_choose_controller_button",int(sample[action]))) and ok
    var pad_buttons: Dictionary = shop.get("controller_action_buttons")
    var pad_binding: Button = pad_buttons["desk"] as Button
    pad_binding.mouse_entered.emit()
    ok = pad_binding.tooltip_text.is_empty() and (shop.get("controller_status") as Label).text.contains("R3") and ok
    ok = (await _shot(shop,"controller_rebound_comfort",compact,"controller_ui")) and ok
    ok = (await _shot(shop,"controller_rebound_comfort",normal,"controller_ui")) and ok
    ok = (await _shot(shop,"controller_rebound_comfort",large,"controller_ui")) and ok
    shop.call("_open_controller_sticks")
    for key in ["swap_sticks","move_invert_x","look_invert_y","deadzone","look_speed"]:
        shop.call("_cycle_controller_axis",key)
    ok = (await _shot(shop,"controller_sticks_comfort",compact,"controller_sticks_ui")) and ok
    ok = (await _shot(shop,"controller_sticks_comfort",normal,"controller_sticks_ui")) and ok
    shop.call("_close_controller_sticks")
    shop.call("_reset_controller_profile")
    shop.call("_close_controller_ui")
    ok = (await _shot(shop,"settings_comfort",normal,"settings_ui")) and ok
    shop.call("_open_keyboard_ui")
    ok = bool(shop.call("_toggle_keyboard_replacement")) and ok
    var mapping: Dictionary = {"desk":KEY_F8,"toggle_read":KEY_F10,"read_catalogue":KEY_F9,"back":KEY_B,"forward":KEY_Q,"interact":KEY_W}
    for action in mapping:
        ok = bool(shop.call("_assign_keyboard_key",action,int(mapping[action]))) and ok
    shop.call("_refresh_keyboard_keys")
    var keys: Dictionary = shop.get("keyboard_buttons")
    var move_binding: Button = keys["right"] as Button
    move_binding.mouse_entered.emit()
    ok = move_binding.tooltip_text.is_empty() and (shop.get("keyboard_status") as Label).text.contains("Original") and ok
    ok = (await _shot(shop,"keyboard_replacement_comfort",compact,"keyboard_ui")) and ok
    ok = (await _shot(shop,"keyboard_replacement_comfort",normal,"keyboard_ui")) and ok
    ok = (await _shot(shop,"keyboard_replacement_comfort",large,"keyboard_ui")) and ok
    shop.call("_reset_keyboard_keys")
    shop.call("_close_keyboard_ui")
    shop.call("_close_settings")
    if ok:
        print("INPUT VISUAL QA PASS: 13 target frames; panel and direct control bounds")
    else:
        push_error("INPUT VISUAL QA FAILED")
    quit(0 if ok else 1)
