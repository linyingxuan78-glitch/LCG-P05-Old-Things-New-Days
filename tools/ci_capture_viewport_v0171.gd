extends SceneTree
## Developer-only render capture for W3 visual QA.
## Uses qa_mode so personal saves and preferences are not read or written.
## Not a player feature, store screenshot, or evidence of human playability.

const OUT_DIR: String = "res://documentation/windows_visual_previews"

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
    shop.set("large_text", true)
    shop.set("high_contrast", true)
    shop.call("_apply_accessibility")
    shop.call("_refresh_accessibility_buttons")
    await create_timer(0.4).timeout
    var settings_large_ok: bool = await _capture("settings_large_contrast_1280x720", Vector2i(1280, 720))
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

    # Enter the game through the same method used in native smoke tests.
    shop.call("_new_game")
    await create_timer(2.0).timeout
    var shop_720_ok: bool = await _capture("shop_1280x720", Vector2i(1280, 720))
    root.size = Vector2i(1920, 1080)
    await create_timer(0.75).timeout
    var shop_1080_ok: bool = await _capture("shop_1920x1080", Vector2i(1920, 1080))

    # Inspect the new calm three-card shop desk AND the complete catalogue.
    # Automated screenshots do not replace eyes-on visual review.
    root.size = Vector2i(1280, 720)
    await create_timer(0.4).timeout
    shop.call("_toggle_desk")
    await create_timer(0.4).timeout
    var desk_focus_ok: bool = await _capture("desk_focus_1280x720", Vector2i(1280, 720))
    shop.call("_toggle_desk_show_all")
    await create_timer(0.4).timeout
    var desk_all_ok: bool = await _capture("desk_all_1280x720", Vector2i(1280, 720))
    shop.call("_toggle_desk_show_all")
    shop.call("_toggle_desk")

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
    shop.call("_open_ledger")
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
    shop.call("_finish_day")
    await create_timer(0.4).timeout
    var day_report_ok: bool = await _capture("day_report_1280x720", Vector2i(1280, 720))

    root.remove_child(shop)
    shop.free()
    shop = null
    scene = null
    # Let deferred resource releases settle before the GLES3 renderer shuts down.
    await process_frame
    await process_frame
    if menu_ok and settings_ok and settings_large_ok and help_ok and healthy_ok and privacy_ok and shop_720_ok and shop_1080_ok and desk_focus_ok and desk_all_ok and sorting_ok and sorting_result_ok and day_report_ok and storefront_ok and posters_ok and album_ok and album_large_ok and album_stress_top_ok and album_bottom_ok:
        print("VISUAL QA CAPTURE PASSED: 19 actual Godot PNGs including normal/large album and explicit overflow QA sample (visual review still required)")
        quit(0)
    else:
        push_error("VISUAL QA FAILED: one or more captured frames unavailable")
        quit(1)
