extends SceneTree
## Requires a real Godot 4.4 editor import, then headless execution.
## Does not claim visual accessibility or photosensitivity certification.

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, reason: String, problems: Array[String]) -> void:
    if not ok:
        problems.append(reason)

# Use relative luminance from linearized sRGB rather than requiring
# identical RGB values for different interaction states.
func _contrast_ratio(foreground: Color, background: Color) -> float:
    var a: float = foreground.srgb_to_linear().get_luminance()
    var b: float = background.srgb_to_linear().get_luminance()
    return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)

func _run() -> void:
    var scene: PackedScene = load("res://main.tscn") as PackedScene
    if scene == null:
        push_error("Main scene not available")
        quit(1)
        return
    var shop: Node = scene.instantiate()
    shop.set("qa_mode", true) # Protect local player settings and saves before _ready().
    root.add_child(shop)
    await process_frame
    shop.set("qa_mode", true)
    var problems: Array[String] = []
    var controls: Array = shop.get("accessibility_buttons")
    _check(controls.size() == 7, "Seven independently selectable accessibility controls required", problems)
    if controls.size() == 7:
        var contrast_button: Button = controls[1] as Button
        shop.set("high_contrast", false)
        shop.call("_apply_accessibility")
        var original_styles: Dictionary = {}
        for state in ["normal", "hover", "pressed"]:
            original_styles[state] = (contrast_button.get_theme_stylebox(state) as StyleBoxFlat).duplicate()
        shop.set("high_contrast", true)
        shop.call("_apply_accessibility")
        var dark_normal: StyleBoxFlat = contrast_button.get_theme_stylebox("normal") as StyleBoxFlat
        var dark_hover: StyleBoxFlat = contrast_button.get_theme_stylebox("hover") as StyleBoxFlat
        var dark_pressed: StyleBoxFlat = contrast_button.get_theme_stylebox("pressed") as StyleBoxFlat
        _check(dark_normal.bg_color == Color("0d0d0d"), "High-contrast resting background must retain the near-black design", problems)
        _check(dark_hover.border_color == Color.WHITE and dark_normal.border_color == Color.WHITE, "High-contrast resting and hover states need a clear white border", problems)
        _check(dark_normal.bg_color != dark_hover.bg_color and dark_hover.bg_color != dark_pressed.bg_color and dark_pressed.bg_color != dark_normal.bg_color, "High-contrast states must be visually distinct without movement", problems)
        for state in ["normal", "hover", "pressed"]:
            var style: StyleBoxFlat = contrast_button.get_theme_stylebox(state) as StyleBoxFlat
            var background: Color = style.bg_color
            var color_name: String = "font_color" if state == "normal" else "font_" + state + "_color"
            _check(maxf(background.r, maxf(background.g, background.b)) <= 0.26, "High-contrast surface must remain dark: " + state, problems)
            _check(_contrast_ratio(contrast_button.get_theme_color(color_name), background) >= 7.0, "High-contrast text must retain at least 7:1 contrast: " + state, problems)
            _check(_contrast_ratio(style.border_color, background) >= 3.0, "High-contrast state border must retain at least 3:1 contrast: " + state, problems)
        shop.set("high_contrast", false)
        shop.call("_apply_accessibility")
        for state in ["normal", "hover", "pressed"]:
            var current: StyleBoxFlat = contrast_button.get_theme_stylebox(state) as StyleBoxFlat
            var original: StyleBoxFlat = original_styles[state] as StyleBoxFlat
            _check(current.bg_color == original.bg_color and current.border_color == original.border_color, "Disabling high contrast must restore the original button palette: " + state, problems)
    shop.set("gentle_camera", true)
    shop.set("soft_lighting", true)
    shop.set("reduced_motion", true)
    shop.set("picture_guides", true)
    shop.call("_apply_accessibility")
    var camera: Camera3D = shop.get("camera") as Camera3D
    var sun: DirectionalLight3D = shop.get("sunlight_light") as DirectionalLight3D
    var environment: Environment = shop.get("shop_environment") as Environment
    _check(camera != null and is_equal_approx(camera.fov, 70.0), "Gentle camera should have 70 FOV", problems)
    _check(sun != null and is_equal_approx(sun.light_energy, 0.72), "Soft sunlight setting missing", problems)
    _check(environment != null and is_equal_approx(environment.ambient_light_energy, 0.74), "Soft ambient setting missing", problems)
    shop.call("_toggle_accessibility", 5)
    _check(not bool(shop.get("gentle_camera")) and is_equal_approx(camera.fov, 74.0), "Camera toggle ineffective", problems)
    shop.call("_toggle_accessibility", 6)
    _check(not bool(shop.get("soft_lighting")) and is_equal_approx(sun.light_energy, 0.95), "Lighting toggle ineffective", problems)
    # All existing indoor lamps must respect the comfort option; decorative
    # fittings must not add collision bodies or new light sources.
    var lamps: Array = shop.get("shop_lamps")
    _check(lamps.size() == 3, "Shop should retain its original three indoor lights", problems)
    var fittings: int = 0
    var world: Node3D = shop.get("world")
    for child in world.get_children():
        if child is Node3D and child.has_node("WarmLampShade"):
            fittings += 1
            _check(not child is CollisionObject3D and not child.get_node("WarmLampShade") is CollisionObject3D, "Lamp decoration must not obstruct movement", problems)
    _check(fittings == lamps.size(), "Each indoor lamp needs a visible ceiling fitting", problems)
    # Permanent decoration is separate from trade inventory and earned upgrades.
    var personality: Node3D = world.get_node_or_null("ShopPersonality")
    _check(personality != null, "Shop personality group missing", problems)
    if personality != null:
        _check(personality.get_child_count() == 4, "Expected two window frames and two framed posters", problems)
        for i in range(1, 3):
            var frame: Node3D = personality.get_node_or_null("WindowFrame%d" % i)
            var poster: Node3D = personality.get_node_or_null("ShopPoster%d" % i)
            _check(frame != null and poster != null, "Permanent decor missing", problems)
            if frame != null:
                _check(frame.get_child_count() == 5 and is_equal_approx(frame.position.z, 8.53), "Window trim should stay at the existing pane", problems)
            if poster != null:
                _check(poster.has_node("DecorativeMessage") and absf(poster.position.x) > 6.0 and is_equal_approx(poster.position.z, -8.43), "Poster should stay outside upgrade plaque area", problems)
        _check(personality.find_children("*", "CollisionObject3D", true, false).is_empty(), "Permanent decor must not add collision bodies", problems)
        _check(personality.find_children("*", "Light3D", true, false).is_empty(), "Permanent decor must not add light sources", problems)
        var decor_before: Dictionary = shop.call("_build_save_payload")
        shop.call("_create_shop_personality")
        _check(world.get_node_or_null("ShopPersonality") == personality and personality.get_child_count() == 4, "Repeated creation must not duplicate decor", problems)
        shop.call("_update_display_decor")
        _check(is_instance_valid(personality) and personality.get_parent() == world, "Refreshing earned upgrades must not remove permanent decor", problems)
        _check((shop.call("_build_save_payload") as Dictionary) == decor_before, "Permanent decor must not alter save data", problems)

    for lamp in lamps:
        _check(is_equal_approx(lamp.light_energy, float(lamp.get_meta("normal_energy"))) and not lamp.shadow_enabled, "Normal lighting must restore original shadow-free lamp energy", problems)
    shop.set("soft_lighting", true)
    shop.call("_apply_visual_comfort")
    for lamp in lamps:
        _check(is_equal_approx(lamp.light_energy, float(lamp.get_meta("normal_energy")) * 0.78), "Soft lighting ignored indoor lamp", problems)
    shop.call("_apply_visual_comfort")
    for lamp in lamps:
        _check(is_equal_approx(lamp.light_energy, float(lamp.get_meta("normal_energy")) * 0.78), "Repeated comfort refresh compounded lamp dimming", problems)
    shop.set("soft_lighting", false)
    shop.call("_apply_visual_comfort")
    for lamp in lamps:
        _check(is_equal_approx(lamp.light_energy, float(lamp.get_meta("normal_energy"))), "Indoor lamp failed to restore original brightness", problems)
    # Godot 4.4 keyboard focus must be explicit, including settings before play.
    shop.call("_show_title")
    var main_menu: Panel = shop.get("title_ui") as Panel
    var focus_owner: Control = root.gui_get_focus_owner()
    _check(focus_owner is Button and (focus_owner as Button).text == "NEW GAME", "Title menu must focus NEW GAME for keyboard users", problems)
    if focus_owner != null:
        _check(not focus_owner.focus_next.is_empty() and not focus_owner.focus_previous.is_empty(), "Title menu needs explicit Tab and Shift+Tab focus order", problems)
    shop.call("_open_settings_menu")
    var settings_panel: Panel = shop.get("settings_ui") as Panel
    focus_owner = root.gui_get_focus_owner()
    _check(focus_owner != null and focus_owner.get_parent() == settings_panel, "Settings must focus a visible control", problems)
    shop.call("_close_settings")
    focus_owner = root.gui_get_focus_owner()
    _check(focus_owner is Button and (focus_owner as Button).text == "OPTIONS  ⚙", "Returning to title must restore settings button focus", problems)
    shop.call("_open_help")
    var guide_panel: Panel = shop.get("help_ui") as Panel
    focus_owner = root.gui_get_focus_owner()
    _check(focus_owner != null and focus_owner.get_parent() == guide_panel, "Help panel needs a keyboard focus target", problems)
    shop.call("_close_help")
    focus_owner = root.gui_get_focus_owner()
    _check(focus_owner is Button and (focus_owner as Button).text == "HOW TO PLAY  (F1)", "Closing help must restore title controls focus", problems)
    shop.call("_new_game")
    var windows: Array = shop.get("weather_window_materials")
    var puddles: Array = shop.get("weather_puddles")
    var sidewalk: StandardMaterial3D = shop.get("weather_sidewalk_material")
    _check(windows.size() == 2 and puddles.size() == 3 and sidewalk != null, "Weather scene resources missing", problems)
    var normal_sky: Color = environment.background_color
    var normal_sun: float = sun.light_energy
    shop.set("day_event_id", "rain")
    shop.call("_apply_day_atmosphere")
    _check(environment.background_color != normal_sky and sun.light_energy < normal_sun, "Rain did not change exterior atmosphere", problems)
    _check(is_equal_approx(environment.ambient_light_energy, 0.82), "Rain changed indoor comfort brightness", problems)
    for lamp in lamps:
        _check(is_equal_approx(lamp.light_energy, float(lamp.get_meta("normal_energy"))), "Rain should not dim indoor lamps", problems)
    for puddle in puddles:
        _check(puddle.visible and puddle is MeshInstance3D, "Rain puddle not visible or not decorative", problems)
    _check(sidewalk.albedo_color == Color("a2aaa9"), "Wet sidewalk tint missing", problems)
    var snapshot: Dictionary = shop.call("_build_save_payload")
    shop.set("day_event_id", "none")
    shop.call("_apply_day_atmosphere")
    _check(environment.background_color == normal_sky and is_equal_approx(sun.light_energy, normal_sun), "Clear day did not restore lighting", problems)
    for puddle in puddles:
        _check(not puddle.visible, "Dry weather retained puddles", problems)
    _check(bool(shop.call("_apply_save_payload", snapshot)), "Rain save restoration failed", problems)
    shop.call("_enter_game")
    _check(str(shop.get("day_event_id")) == "rain" and (puddles[0] as MeshInstance3D).visible, "Loaded weather did not restore scene", problems)
    shop.set("soft_lighting", true)
    shop.call("_apply_visual_comfort")
    _check(is_equal_approx(sun.light_energy, 0.72 * 0.88), "Rain ignored soft lighting", problems)
    shop.call("_new_game")
    _check(not (puddles[0] as MeshInstance3D).visible and is_equal_approx(sun.light_energy, 0.72), "New game retained rainy atmosphere", problems)
    shop.call("_open_pause")
    var paused_panel: Panel = shop.get("pause_ui") as Panel
    focus_owner = root.gui_get_focus_owner()
    _check(focus_owner is Button and focus_owner.get_parent() == paused_panel and (focus_owner as Button).text == "RESUME", "Pause screen needs keyboard RESUME focus", problems)
    shop.call("_resume_pause")

    # Exercise the actual ambience eligibility predicate without opening
    # audio decoders in a headless process. Audible output requires real QA.
    var previous_master: float = float(shop.get("master_volume"))
    var previous_sfx: float = float(shop.get("sfx_volume"))
    var previous_music: float = float(shop.get("music_volume"))
    shop.set("master_volume", 0.8)
    shop.set("sfx_volume", 0.6)
    shop.set("music_volume", 0.5)
    shop.call("_apply_audio")
    var room_tone: AudioStreamPlayer = shop.get("audio_shop_room")
    var outdoors: AudioStreamPlayer = shop.get("audio_outdoors")
    var music: AudioStreamPlayer = shop.get("audio_music")
    _check(bool(shop.call("_shop_ambience_allowed", true)), "Active shop should allow environmental audio", problems)
    _check(not bool(shop.call("_shop_ambience_allowed", false)), "Unfocused shop must suspend ambience", problems)
    _check(room_tone != null and outdoors != null and music != null, "Expected separate ambience and music players", problems)
    if room_tone != null and outdoors != null:
        _check(is_equal_approx(db_to_linear(room_tone.volume_db), 0.8 * 0.6 * 0.075), "Room ambience ignores volume settings", problems)
        _check(is_equal_approx(db_to_linear(outdoors.volume_db), 0.8 * 0.6 * 0.10), "Outdoor ambience ignores volume settings", problems)
    var audio_snapshot: Dictionary = shop.call("_build_save_payload")
    shop.call("_toggle_desk")
    _check(not bool(shop.call("_shop_ambience_allowed", true)), "Desk must suspend shop ambience", problems)
    shop.call("_toggle_desk")
    _check(bool(shop.call("_shop_ambience_allowed", true)), "Closing desk must restore ambience eligibility", problems)
    shop.call("_open_pause")
    _check(not bool(shop.call("_shop_ambience_allowed", true)), "Pause must suspend shop ambience", problems)
    shop.call("_resume_pause")
    _check(bool(shop.call("_shop_ambience_allowed", true)), "Resume must restore ambience eligibility", problems)
    shop.set("control_practice_stage", 1)
    _check(not bool(shop.call("_shop_ambience_allowed", true)), "Control practice must suspend ambience", problems)
    shop.set("control_practice_stage", 0)
    var report_panel: Control = shop.get("report_ui")
    report_panel.visible = true
    _check(not bool(shop.call("_shop_ambience_allowed", true)), "Closing report must suspend ambience", problems)
    report_panel.visible = false
    shop.set("sfx_volume", 0.0)
    shop.call("_apply_audio")
    _check(not bool(shop.call("_shop_ambience_allowed", true)), "Muted effects must suspend ambience", problems)
    if music != null:
        _check(not music.stream_paused, "SFX mute incorrectly paused music", problems)
    shop.set("sfx_volume", 0.6)
    shop.set("music_volume", 0.0)
    shop.call("_apply_audio")
    _check(bool(shop.call("_shop_ambience_allowed", true)), "Music mute incorrectly suspended ambience", problems)
    shop.set("master_volume", 0.0)
    shop.call("_apply_audio")
    _check(not bool(shop.call("_shop_ambience_allowed", true)), "Master mute must suspend ambience", problems)
    shop.set("master_volume", 0.8)
    shop.set("playing", false)
    _check(not bool(shop.call("_shop_ambience_allowed", true)), "Title mode must not allow ambience", problems)
    shop.set("playing", true)
    shop.set("master_volume", previous_master)
    shop.set("sfx_volume", previous_sfx)
    shop.set("music_volume", previous_music)
    shop.call("_apply_audio")
    shop.call("_sync_shop_ambience", true)
    if room_tone != null and outdoors != null:
        _check(not room_tone.playing and not outdoors.playing, "Headless QA must not start ambience decoders", problems)
    var after_audio: Dictionary = shop.call("_build_save_payload")
    for key in ["cash", "stock", "prices", "total_sales", "day", "day_clock"]:
        _check(after_audio[key] == audio_snapshot[key], "Audio state changes modified " + key, problems)

    var tutorial: Panel = shop.get("tutorial_panel") as Panel
    var picture: Panel = shop.get("pictogram_panel") as Panel
    var illustration: TextureRect = shop.get("tutorial_icon") as TextureRect
    var keycap: Label = shop.get("tutorial_keycap") as Label
    _check(tutorial != null and picture != null and tutorial.offset_top >= picture.offset_bottom, "Tutorial overlaps upper-right pictograms", problems)
    _check(tutorial.visible, "New game must offer the optional first-session tutorial", problems)
    _check(illustration != null and illustration.texture != null, "Tutorial missing its pictogram", problems)
    _check(keycap != null and keycap.text.find("TAB") >= 0, "First tutorial stage should show a keyboard action", problems)
    var status_labels: Array = shop.get("pictogram_labels")
    _check(status_labels.size() == 4, "Four status pictograms must be present", problems)
    _check((status_labels[0] as Label).text.find("OK") >= 0, "Pictograms must have status text, not color alone", problems)
    var help: Control = shop.get("help_ui") as Control
    var has_scroll: bool = false
    for child in help.get_children():
        if child is ScrollContainer:
            has_scroll = true
    _check(has_scroll, "Long help should be scrollable", problems)
    _check(int(shop.get("cash")) == 80, "Accessibility controls must not affect starting cash", problems)
    # Player comfort: no timer pressure, manual progression stays available,
    # and relaxing does not alter money, inventory or saved-game format.
    var original_day_clock: float = float(shop.get("day_clock"))
    shop.set("relaxed_mode", true)
    _check(not bool(shop.call("_advance_day_clock", 300.0)), "Relaxed day should not expire automatically", problems)
    _check(is_equal_approx(float(shop.get("day_clock")), original_day_clock), "Relaxed day must not advance the countdown", problems)
    var relaxed_button: Button = shop.get("relaxed_button") as Button
    _check(relaxed_button != null, "Relaxed mode button missing", problems)
    shop.call("_update_relaxed_button")
    _check(relaxed_button != null and relaxed_button.text.find("ON") >= 0, "Relaxed button did not label active state", problems)
    shop.call("_toggle_relaxed_mode")
    _check(not bool(shop.get("relaxed_mode")), "Relaxed mode toggle should restore timed play", problems)
    shop.set("day_clock", 139.0)
    _check(bool(shop.call("_advance_day_clock", 2.0)), "Normal timed day should close at limit", problems)
    shop.set("day_clock", original_day_clock)
    # The HEAR STEP control is opt-in and a visible fallback icon/cue persists.
    # Physical system speech is deliberately not invoked from headless QA.
    var hear_button_found: bool = false
    for child in tutorial.get_children():
        if child is Button and (child as Button) == shop.get("tutorial_hear_button") and (child as Button).text.begins_with("HEAR"):
            hear_button_found = true
    _check(hear_button_found, "Optional tutorial narration button missing", problems)
    shop.set("qa_mode", true)
    shop.call("_speak_tutorial_step")
    # First-sale announcement is deliberately non-blocking and multimodal.
    var celebrate: Panel = shop.get("first_sale_panel") as Panel
    _check(celebrate != null and celebrate.mouse_filter == Control.MOUSE_FILTER_IGNORE, "First-sale panel should never capture gameplay input", problems)
    shop.call("_show_first_sale_feedback")
    _check(celebrate != null and celebrate.visible, "First sale needs visible success feedback", problems)
    _check(float(shop.get("first_sale_remaining")) >= 4.0, "First sale feedback must remain legible rather than flash", problems)
    shop.call("_show_title")
    _check(celebrate != null and not celebrate.visible, "Returning to title must clear first sale overlay", problems)
    # Keyboard access: actual alternate keys, focusable icon-first controls,
    # no shortcut conflicts, no playing clock while remapping, and reset.
    var keyboard: Panel = shop.get("keyboard_ui") as Panel
    _check(keyboard != null, "Pictographic alternate keyboard controls missing", problems)
    if keyboard != null:
        shop.call("_open_settings_menu")
        shop.call("_open_keyboard_ui")
        _check(keyboard.visible and not (shop.get("settings_ui") as Panel).visible, "Key mapping panel must take focus without overlapping settings", problems)
        _check(bool(shop.call("_world_ui_blocks_gameplay")), "Key mapping must pause simulation", problems)
        _check(bool(shop.call("_assign_keyboard_key", "desk", KEY_Q)), "Unused letter should map desk shortcut", problems)
        _check(bool(shop.call("_alternate_pressed", "desk", KEY_Q)), "Mapped desk key must be executable", problems)
        _check(not bool(shop.call("_assign_keyboard_key", "interact", KEY_Q)), "Duplicate shortcut must be rejected", problems)
        _check(not bool(shop.call("_assign_keyboard_key", "interact", KEY_W)), "Reserved movement keys must be rejected", problems)
        shop.call("_reset_keyboard_keys")
        _check(not bool(shop.call("_alternate_pressed", "desk", KEY_Q)), "Restore defaults did not clear shortcut", problems)
        shop.call("_close_keyboard_ui")
        _check(not keyboard.visible and (shop.get("settings_ui") as Panel).visible, "Key mapping must return to settings", problems)
    var story_card: Panel = shop.get("memory_card") as Panel
    _check(story_card != null and story_card.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Non-blocking illustrated keepsake feedback missing", problems)
    if story_card != null:
        shop.call("_show_memory_card", 0)
        var memory_image: TextureRect = shop.get("memory_card_image") as TextureRect
        _check(story_card.visible and memory_image != null and memory_image.texture != null, "Memory card needs a real product picture", problems)
        _check(float(shop.get("memory_card_remaining")) >= 10.0, "Keepsake must remain readable without flashing", problems)
        shop.call("_show_memory_card", 0, true)
        var story_caption: Label = shop.get("memory_card_caption") as Label
        _check(story_caption != null and story_caption.text.contains("TODAY'S FIND"), "First featured find must receive a distinct story reward", problems)
        _check(int(shop.get("last_keepsake_index")) == 0 and bool(shop.get("last_keepsake_featured")), "Keepsake replay metadata must update", problems)
    if problems.is_empty():
        print("QA 0158 PASSED: tutorial icons, no-overlap, scrollable help, comfort controls and no economy change")
        quit(0)
    else:
        for issue in problems:
            push_error("QA 0158 FAIL: " + issue)
        quit(1)
