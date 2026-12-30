extends SceneTree
## Internal rendered evidence only; qa_mode avoids personal saves/preferences.
const OUT_DIR: String = "res://documentation/windows_visual_previews"

func _initialize() -> void:
    call_deferred("_run_capture")

func _slinear(channel: float) -> float:
    return channel / 12.92 if channel <= 0.04045 else pow((channel + 0.055)/1.055,2.4)

func _luminance(c: Color) -> float:
    return 0.2126*_slinear(c.r)+0.7152*_slinear(c.g)+0.0722*_slinear(c.b)

func _contrast(a: Color,b: Color) -> float:
    var la: float = _luminance(a)
    var lb: float = _luminance(b)
    return (maxf(la,lb)+0.05)/(minf(la,lb)+0.05)

func _sample(img: Image, p: Vector2) -> Color:
    var image_pos := Vector2i(roundi(p.x * img.get_width()/1280.0),roundi(p.y * img.get_height()/720.0))
    return img.get_pixelv(image_pos)

func _volume_controls(shop: Node3D) -> Array:
    var sliders: Array = (shop.get("volume_sliders") as Array).duplicate()
    sliders.append(shop.get("narration_volume_slider"))
    return sliders

func _volume_pixels(shop: Node3D, img: Image, label: String) -> bool:
    var high: bool = bool(shop.get("high_contrast"))
    var limit: float = 7.0 if high else 4.5
    var expected_empty := Color("b8b8b8") if high else Color("9baa9f")
    var expected_fill := Color.WHITE if high else Color("f7e9c8")
    var ok: bool = true
    for item in _volume_controls(shop):
        var slider: HSlider = item as HSlider
        var rect: Rect2 = slider.get_global_rect()
        var center_y: float = rect.get_center().y
        var bg: Color = _sample(img,Vector2(rect.end.x+12.0,center_y))
        var left: Color = _sample(img,Vector2(rect.position.x+rect.size.x*0.18,center_y))
        var right: Color = _sample(img,Vector2(rect.position.x+rect.size.x*0.82,center_y))
        var expect_left: Color = expected_fill if slider.value > 0.25 else expected_empty
        var expect_right: Color = expected_fill if slider.value > 0.75 else expected_empty
        var left_ratio: float = _contrast(left,bg)
        var right_ratio: float = _contrast(right,bg)
        # Verify actual rendered RGB, not just declared theme values.
        var color_ok: bool = Vector3(left.r,left.g,left.b).distance_to(Vector3(expect_left.r,expect_left.g,expect_left.b)) < 0.06 and Vector3(right.r,right.g,right.b).distance_to(Vector3(expect_right.r,expect_right.g,expect_right.b)) < 0.06
        print("VOLUME PIXELS %s %s value=%.2f left=%.2f:1 right=%.2f:1 bg=%s left_rgb=%s right_rgb=%s" % [label,slider.get_meta("read_aloud_label"),slider.value,left_ratio,right_ratio,bg.to_html(false),left.to_html(false),right.to_html(false)])
        if not color_ok or left_ratio < limit or right_ratio < limit:
            push_error("VOLUME CONTRAST FAILED %s %s" % [label,slider.get_meta("read_aloud_label")])
            ok = false
        var outline: Panel = slider.get_node_or_null("InputFocusOutline") as Panel
        if outline == null or outline.visible != slider.has_focus():
            push_error("VOLUME FOCUS OUTLINE STATE FAILED " + label)
            ok = false
        if slider.has_focus():
            var outline_pixel: Color = _sample(img,Vector2(rect.position.x+rect.size.x*0.18,rect.position.y+1.5))
            var expected_outline := Color("fff19a") if high else Color("f4d186")
            var outline_ratio: float = _contrast(outline_pixel,bg)
            print("VOLUME FOCUS OUTLINE %s %s ratio=%.2f rgb=%s" % [label,slider.get_meta("read_aloud_label"),outline_ratio,outline_pixel.to_html(false)])
            if outline_ratio < 3.0 or Vector3(outline_pixel.r,outline_pixel.g,outline_pixel.b).distance_to(Vector3(expected_outline.r,expected_outline.g,expected_outline.b)) > 0.18:
                push_error("VOLUME FOCUS OUTLINE PIXELS FAILED " + label)
                ok = false
        if slider.has_focus() and is_equal_approx(slider.value,0.5):
            var grip_mark: Color = _sample(img,rect.get_center())
            print("VOLUME FOCUS MARK %s %s rgb=%s" % [label,slider.get_meta("read_aloud_label"),grip_mark.to_html(false)])
            if grip_mark.r < 0.93 or grip_mark.g < 0.93 or grip_mark.b < 0.93:
                push_error("VOLUME FOCUS MARK FAILED " + label)
                ok = false
    return ok

func _responsive_capture(shop: Node3D, label: String, window_size: Vector2i, panel: Control) -> bool:
    root.size = window_size
    await create_timer(0.55).timeout
    if label.contains("hud_reader_notice_end"):
        var reading_lane: ScrollContainer = shop.get("hud_reader_scroll")
        reading_lane.scroll_vertical = int(ceil(reading_lane.get_v_scroll_bar().max_value))
        await process_frame
        await process_frame
    if label.contains("incident_zoom_end"):
        var lane: ScrollContainer=(shop.get("secondhand_events") as Control).get("detail_scroll")
        lane.grab_focus()
        lane.scroll_vertical=int(ceil(lane.get_v_scroll_bar().max_value))
        await process_frame
        await process_frame
        if lane.scroll_vertical<=0:
            push_error("INCIDENT VISUAL QA: lower choice text could not be reached")
            return false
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
    if label.contains("notice_live_"):
        var live: Label = shop.get("hud_message")
        var more: Label = shop.get("hud_notice_more")
        var aim: Control = shop.get("hud_crosshair")
        var context: Control = shop.get("context_action_panel")
        if panel.size.y>180.0 or not is_equal_approx(panel.get_rect().end.y,702.0) or panel.get_rect().intersects(aim.get_rect()):
            push_error("LIVE NOTICE QA: world view obscured")
            return false
        if label.contains("notice_live_short"):
            if more.visible or live.get_visible_line_count()!=1 or panel.size.y>60.0:
                push_error("LIVE NOTICE QA: short notice expanded")
                return false
        else:
            if not more.visible or live.get_visible_line_count()<2 or live.get_visible_line_count()>4 or live.get_line_count()<=4 or not live.text.ends_with("END OF HUD NOTICE") or not more.text.contains("HUD DETAILS 200%") or more.get_rect().intersects(live.get_rect()) or context.position.y<0 or context.get_rect().intersects(panel.get_rect()):
                push_error("LIVE NOTICE QA: bounded preview or full reading route invalid")
                return false
        print("LIVE NOTICE QA: up-to-four-row preview budget and full-reading route verified")
    var event_panel: Control = (shop.get("secondhand_events") as Control).get("panel")
    if panel==event_panel:
        var incident: Control=shop.get("secondhand_events")
        var reader_button: Button=incident.get("speech_button")
        var incident_heading: Label=incident.get("heading")
        var back_button: Button=incident.get("done_button")
        if reader_button.text!="READ" or reader_button.size.x<reader_button.get_combined_minimum_size().x or (incident_heading.visible and reader_button.get_rect().intersects(incident_heading.get_rect())) or not back_button.is_visible_in_tree():
            push_error("INCIDENT VISUAL QA: reader label or action clipped")
            return false
        if label.contains("incident") and label.contains("retry"):
            var metric: Label = incident.get("outcome_number")
            if back_button.text != "RETRY SAVE" or metric.text != "1" or not metric.tooltip_text.contains("Stored boxes increased by 1"):
                push_error("INCIDENT VISUAL QA: retry action or actual box delta missing")
                return false
        # The compact incident deliberately hides its reading lane; only
        # the expanded version is subject to the scroll extent contract.
        if label.contains("incident_zoom"):
            var event_reader: ScrollContainer=incident.get("detail_scroll")
            var event_body: Label=incident.get("detail_body")
            var first_action: Button=incident.get("first")
            var second_action: Button=incident.get("second")
            var zoom_control: Button=incident.get("zoom_button")
            var reader_title: Label=incident.get("detail_heading")
            if not event_reader.visible or incident_heading.visible or reader_title.get_theme_font_size("font_size")!=60 or event_body.get_theme_font_size("font_size")!=38 or zoom_control.text!="200%: ON" or event_reader.horizontal_scroll_mode!=ScrollContainer.SCROLL_MODE_DISABLED or event_reader.get_rect().end.y>back_button.position.y or first_action.visible and (event_reader.get_rect().end.y>first_action.position.y or first_action.get_rect().intersects(second_action.get_rect())):
                push_error("INCIDENT VISUAL QA: 200% content or fixed actions invalid")
                return false
            if label.contains("retry"):
                if not event_body.text.begins_with("SAVE FAILED") or not event_body.text.contains("Stored boxes increased by 1") or back_button.text!="RETRY SAVE" or first_action.visible or second_action.visible:
                    push_error("INCIDENT VISUAL QA: expanded retry state invalid")
                    return false
            elif not event_body.text.contains("Requires 2 dollars in cash") or not event_body.text.contains("SET ASIDE"):
                push_error("INCIDENT VISUAL QA: enlarged choice context incomplete")
                return false
            var visible_controls: Array[Control]=[]
            for child in panel.get_children():
                if child is Control and child.visible:
                    for prior in visible_controls:
                        if child.get_rect().intersects(prior.get_rect()):
                            push_error("INCIDENT VISUAL QA: expanded overlap %s %s %s" % [label,child.name,prior.name])
                            return false
                    visible_controls.append(child)
    if panel == shop.get("report_ui"):
        var report_reader: ScrollContainer=panel.get_node("ReportReader")
        var report_body: Label=report_reader.get_node("ReportColumn/ReportReadout")
        var report_action: Button=shop.get("report_continue")
        if bool(shop.get("desk_zoom_200")):
            if not report_reader.visible or report_body.get_theme_font_size("font_size")!=46 or report_reader.get_rect().end.y>report_action.position.y or report_action.get_rect().end.y>panel.size.y or report_reader.horizontal_scroll_mode!=ScrollContainer.SCROLL_MODE_DISABLED:
                push_error("REPORT VISUAL QA: enlarged report reading lane or action invalid")
                return false
            if label.contains("report_retry") and (not report_body.text.begins_with("SAVE FAILED") or report_action.text!="RETRY SAVE"):
                push_error("REPORT VISUAL QA: retry warning hidden")
                return false
        elif report_reader.visible or not (shop.get("report_text") as Label).visible:
            push_error("REPORT VISUAL QA: compact report missing")
            return false
    if panel.has_meta("trade_offer_body") and panel != event_panel:
        var scroll: ScrollContainer = panel.get_node("TradeOfferText")
        var body: Label = panel.get_meta("trade_offer_body")
        if scroll.horizontal_scroll_mode!=ScrollContainer.SCROLL_MODE_DISABLED or scroll.size.y<120 or not scroll.is_ancestor_of(body) or body.clip_text:
            push_error("TRADE OFFER VISUAL QA: unreadable lane")
            return false
        if bool(shop.get("desk_zoom_200")) and body.get_theme_font_size("font_size")!=2*int(body.get_meta("ui_original_font_size")):
            push_error("TRADE OFFER VISUAL QA: font not doubled")
            return false
        var seen: Array[Control]=[]
        for child in panel.get_children():
            if child is Control and child.visible:
                for prior in seen:
                    if child.get_rect().intersects(prior.get_rect()):
                        push_error("TRADE OFFER VISUAL QA: overlap %s %s" % [child.name,prior.name])
                        return false
                seen.append(child)
    if panel == shop.get("settings_ui"):
        var guidance: Label = shop.get("keyboard_speech_help") as Label
        var detail: Label = shop.get("settings_detail_label") as Label
        if bool(shop.get("settings_zoom_200")):
            var scroll: ScrollContainer = shop.get("settings_zoom_scroll") as ScrollContainer
            var column: VBoxContainer = shop.get("settings_zoom_column") as VBoxContainer
            var focused: Control = root.gui_get_focus_owner()
            if not scroll.visible or scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED or column.size.x > scroll.size.x or detail.position.y+maxf(detail.size.y,detail.get_combined_minimum_size().y) > 615.5:
                push_error("SETTINGS ZOOM QA: horizontal overflow or explanation covers footer")
                return false
            if focused == null or not column.is_ancestor_of(focused) or not scroll.get_global_rect().grow(1.0).encloses(focused.get_global_rect()):
                push_error("SETTINGS ZOOM QA: focused row outside scroll viewport")
                return false
            if focused is HSlider:
                var headings: Array = (shop.get("volume_labels") as Array).duplicate()
                headings.append(shop.get("narration_volume_label"))
                var index: int = _volume_controls(shop).find(focused)
                if index < 0 or not scroll.get_global_rect().grow(1.0).encloses((headings[index] as Label).get_global_rect().merge(focused.get_global_rect())):
                    push_error("SETTINGS ZOOM QA: focused slider heading outside scroll viewport")
                    return false
            for item in shop.get("settings_zoom_items"):
                if item.has_meta("ui_original_font_size") and item.get_theme_font_size("font_size") != 2*int(item.get_meta("ui_original_font_size")):
                    push_error("SETTINGS ZOOM QA: row not doubled")
                    return false
        elif guidance.position.y+maxf(guidance.size.y,guidance.get_combined_minimum_size().y) > 357.0 or detail.position.y+maxf(detail.size.y,detail.get_combined_minimum_size().y) > 588.0:
            push_error("SETTINGS DETAILS QA: explanation overlaps next control")
            return false
    if panel == shop.get("desk_ui") and bool(shop.get("desk_zoom_200")):
        var desk_scroll: ScrollContainer = shop.get("desk_zoom_scroll") as ScrollContainer
        var desk_content: Control = shop.get("desk_zoom_content") as Control
        var focus: Control = root.gui_get_focus_owner()
        if not desk_scroll.visible or desk_scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED or desk_content.size.x > desk_scroll.size.x or focus == null or not desk_scroll.get_global_rect().grow(1.5).encloses(focus.get_global_rect()):
            push_error("DESK ZOOM QA: focus, scroll or horizontal bounds invalid")
            return false
        for row in shop.get("desk_rows"):
            var card: Control = row["card"] as Control
            if not card.visible:
                continue
            if card.position.x < 0 or card.position.x+card.size.x > desk_content.size.x+0.5:
                push_error("DESK ZOOM QA: card outside content width")
                return false
            for field in ["name","price","label","supplier","picture","icon","buy","stock","minus","plus","bulk"]:
                var control: Control = row[field] as Control
                if control.visible and not card.get_rect().grow(1.0).encloses(control.get_rect()):
                    push_error("DESK ZOOM QA: card field overflow %s / %s" % [field,control.name])
                    return false
                if control.has_meta("ui_original_font_size") and control.get_theme_font_size("font_size") != 2*int(control.get_meta("ui_original_font_size")):
                    push_error("DESK ZOOM QA: card type not doubled")
                    return false
                if control == focus and not desk_scroll.get_global_rect().grow(1.5).encloses(card.get_global_rect()):
                    push_error("DESK ZOOM QA: selected card is partially hidden")
                    return false
        print("DESK ZOOM QA: single-axis, card bounds, doubled fonts and whole focused card")
    if panel == shop.get("ledger_ui") and bool(shop.get("ledger_zoom_200")):
        var lane: ScrollContainer = shop.get("ledger_zoom_scroll")
        var column: VBoxContainer = shop.get("ledger_zoom_column")
        var body: Label = shop.get("ledger_zoom_readout")
        var controls: Array = [shop.get("ledger_heading"),shop.get("ledger_zoom_hint"),lane,shop.get("ledger_zoom_button"),shop.get("ledger_back_button")]
        for button in shop.get("ledger_zoom_actions"):
            if button.visible:
                controls.append(button)
                if not button.tooltip_text.is_empty() or not button.has_meta("input_detail"):
                    push_error("LEDGER ZOOM QA: hover tooltip could obscure controls")
                    return false
                if button.get_theme_font_size("font_size")!=2*int(button.get_meta("ui_original_font_size")):
                    push_error("LEDGER ZOOM QA: action font not doubled")
                    return false
        for i in range(controls.size()):
            var control: Control = controls[i]
            var bounds := Rect2(control.position,control.size.max(control.get_combined_minimum_size()))
            if not Rect2(Vector2.ZERO,panel.size).grow(0.5).encloses(bounds):
                push_error("LEDGER ZOOM QA: target outside panel " + str(control.name))
                return false
            for j in range(i):
                if Rect2(controls[j].position,controls[j].size.max(controls[j].get_combined_minimum_size())).intersects(bounds):
                    push_error("LEDGER ZOOM QA: target overlap %s %s / %s %s" % [control.name,bounds,controls[j].name,controls[j].get_rect()])
                    return false
        if lane.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED or lane.size.y < 160.0 or column.size.x > lane.size.x or body.clip_text or body.get_theme_font_size("font_size") != 2*int(body.get_meta("ui_original_font_size")) or body.text.is_empty() or body.text!=str(shop.call("_ledger_zoom_text")):
            push_error("LEDGER ZOOM QA: text bounds or content invalid")
            return false
        print("LEDGER ZOOM QA: single-axis readout and all active controls fit")
    if panel == shop.get("hud_reader_ui"):
        var lane: ScrollContainer = shop.get("hud_reader_scroll")
        var column: VBoxContainer = shop.get("hud_reader_column")
        var body: Label = shop.get("hud_reader_body")
        var controls: Array = [shop.get("hud_reader_title"),shop.get("hud_reader_hint"),lane,shop.get("hud_reader_back"),shop.get("hud_reader_resume")]
        if lane.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED or lane.size.y<160 or column.size.x>lane.size.x or body.clip_text or body.get_theme_font_size("font_size")!=38 or not body.text.contains("END OF HUD NOTICE") or (shop.get("hud_ui") as Control).visible:
            push_error("HUD READER QA: invalid text, world HUD or viewport")
            return false
        for i in range(controls.size()):
            var item: Control = controls[i]
            var extent := Rect2(item.position,item.size.max(item.get_combined_minimum_size()))
            if not Rect2(Vector2.ZERO,panel.size).grow(0.5).encloses(extent):
                push_error("HUD READER QA: target outside panel %s %s" % [item.name,extent])
                return false
            for j in range(i):
                var other: Control = controls[j]
                if Rect2(other.position,other.size.max(other.get_combined_minimum_size())).intersects(extent):
                    push_error("HUD READER QA: overlapping targets %s / %s" % [item.name,other.name])
                    return false
            if item.has_meta("hud_reader_scalable") and item.get_theme_font_size("font_size")!=2*int(item.get_meta("ui_original_font_size")):
                push_error("HUD READER QA: control not doubled")
                return false
        if label.contains("hud_reader_notice_end") and body.get_global_rect().end.y > lane.get_global_rect().end.y-20.0:
            push_error("HUD READER QA: final text line cannot clear bottom clip edge")
            return false
        print("HUD READER QA: focused single-axis reader, full notice and all targets fit")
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
    if label.begins_with("input_slider_"):
        return _volume_pixels(shop,img,label)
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
    var sliders: Array = _volume_controls(shop)
    var initial_values: Array[float] = []
    for item in sliders:
        var slider: HSlider = item as HSlider
        initial_values.append(slider.value)
        slider.value = 0.5
    (sliders[0] as HSlider).grab_focus()
    ok = (await _shot(shop,"slider_mid_normal",normal,"settings_ui")) and ok
    for i in range(sliders.size()):
        (sliders[i] as HSlider).value = initial_values[i]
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
    pad_binding.grab_focus()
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
    for item in sliders:
        (item as HSlider).value = 0.5
    (sliders[0] as HSlider).grab_focus()
    ok = (await _shot(shop,"slider_mid_comfort",compact,"settings_ui")) and ok
    (sliders[5] as HSlider).grab_focus()
    ok = (await _shot(shop,"slider_mid_comfort",normal,"settings_ui")) and ok
    (sliders[2] as HSlider).grab_focus()
    (sliders[3] as HSlider).mouse_entered.emit()
    var detail: Label = shop.get("settings_detail_label") as Label
    var detail_heading: Label = shop.get("settings_zoom_detail_heading") as Label
    ok = (sliders[3] as HSlider).tooltip_text.is_empty() and detail.text.begins_with("SOUNDS") and detail_heading.text == "FOCUSED CONTROL" and ok
    ok = (await _shot(shop,"slider_mid_comfort",large,"settings_ui")) and ok
    var motion := InputEventMouseMotion.new()
    motion.relative = Vector2(4,2)
    # Exercise the real connected GUI input signal. This is a synthetic
    # mouse motion event, not a physical-device usability test.
    (sliders[3] as HSlider).gui_input.emit(motion)
    ok = detail.text.begins_with("VOICES") and detail_heading.text == "POINTER PREVIEW" and root.gui_get_focus_owner() == sliders[2] and ok
    ok = (await _shot(shop,"slider_pointer_preview_comfort",large,"settings_ui")) and ok
    var key := InputEventKey.new()
    key.keycode = KEY_RIGHT
    key.pressed = true
    shop.call("_track_ui_detail_input",key)
    ok = detail.text.begins_with("SOUNDS") and detail_heading.text == "FOCUSED CONTROL" and ok
    for i in range(sliders.size()):
        (sliders[i] as HSlider).value = 0.0 if i % 2 == 0 else 1.0
    ok = (await _shot(shop,"slider_limits_comfort",normal,"settings_ui")) and ok
    for i in range(sliders.size()):
        (sliders[i] as HSlider).value = 1.0 if i % 2 == 0 else 0.0
    ok = (await _shot(shop,"slider_limits_reverse_comfort",normal,"settings_ui")) and ok
    for i in range(sliders.size()):
        (sliders[i] as HSlider).value = initial_values[i]
    shop.call("_open_keyboard_ui")
    ok = bool(shop.call("_toggle_keyboard_replacement")) and ok
    var mapping: Dictionary = {"desk":KEY_F8,"toggle_read":KEY_F10,"read_catalogue":KEY_F9,"back":KEY_B,"forward":KEY_Q,"interact":KEY_W}
    for action in mapping:
        ok = bool(shop.call("_assign_keyboard_key",action,int(mapping[action]))) and ok
    shop.call("_refresh_keyboard_keys")
    var keys: Dictionary = shop.get("keyboard_buttons")
    var move_binding: Button = keys["right"] as Button
    move_binding.grab_focus()
    ok = move_binding.tooltip_text.is_empty() and (shop.get("keyboard_status") as Label).text.contains("Original") and ok
    ok = (await _shot(shop,"keyboard_replacement_comfort",compact,"keyboard_ui")) and ok
    ok = (await _shot(shop,"keyboard_replacement_comfort",normal,"keyboard_ui")) and ok
    ok = (await _shot(shop,"keyboard_replacement_comfort",large,"keyboard_ui")) and ok
    shop.call("_reset_keyboard_keys")
    shop.call("_close_keyboard_ui")
    shop.call("_toggle_settings_zoom")
    await process_frame
    await process_frame
    var zoom_scroll: ScrollContainer = shop.get("settings_zoom_scroll") as ScrollContainer
    var last_setting: Button = shop.get("font_style_button") as Button
    for res in [compact,normal,large]:
        (sliders[0] as HSlider).grab_focus()
        await process_frame
        zoom_scroll.ensure_control_visible(sliders[0])
        ok = (await _shot(shop,"settings_zoom_top",res,"settings_ui")) and ok
        last_setting.grab_focus()
        await process_frame
        zoom_scroll.ensure_control_visible(last_setting)
        ok = (await _shot(shop,"settings_zoom_bottom",res,"settings_ui")) and ok
    root.size = normal
    await create_timer(0.55).timeout
    (sliders[0] as HSlider).grab_focus()
    await process_frame
    await process_frame
    (sliders[1] as HSlider).gui_input.emit(motion)
    ok = detail.text.begins_with("MUSIC") and detail_heading.text == "POINTER PREVIEW" and root.gui_get_focus_owner() == sliders[0] and ok
    ok = (await _shot(shop,"settings_zoom_preview",normal,"settings_ui")) and ok
    shop.call("_track_ui_detail_input",key)
    ok = detail.text.begins_with("MASTER") and detail_heading.text == "FOCUSED CONTROL" and ok
    ok = (await _shot(shop,"settings_zoom_focus_return",normal,"settings_ui")) and ok
    shop.set("high_contrast",false)
    shop.call("_apply_accessibility")
    (sliders[0] as HSlider).grab_focus()
    await process_frame
    zoom_scroll.ensure_control_visible(sliders[0])
    ok = (await _shot(shop,"settings_zoom_standard",normal,"settings_ui")) and ok
    shop.call("_toggle_settings_zoom")
    shop.call("_close_settings")
    # Real desk controls, deterministic state for visual coverage.
    shop.call("_new_game")
    shop.call("_toggle_desk")
    var desk_rows: Array = shop.get("desk_rows")
    var first: Dictionary = desk_rows[0]
    (shop.get("desk_zoom_button") as Button).pressed.emit()
    await process_frame
    await process_frame
    (first["buy"] as Button).grab_focus()
    await process_frame
    await process_frame
    ok = (await _shot(shop,"desk_zoom_standard",normal,"desk_ui")) and ok
    shop.set("tutorial_active",false)
    shop.set("total_sales",100)
    shop.set("cash",999)
    shop.set("desk_show_all",true)
    shop.set("desk_advanced",true)
    shop.set("high_contrast",true)
    shop.call("_apply_accessibility")
    shop.call("_refresh_ui")
    shop.call("_focus_menu_controls",shop.get("desk_ui"),"",true)
    for res in [compact,normal,large]:
        var index: int = 8 if res == normal else 0
        (desk_rows[index]["plus"] as Button).grab_focus()
        await process_frame
        await process_frame
        ok = (await _shot(shop,"desk_zoom_sales",res,"desk_ui")) and ok
    shop.call("_toggle_backroom_desk")
    (shop.get("backroom_stock") as Array)[0]=1
    shop.call("_refresh_ui")
    shop.call("_focus_menu_controls",shop.get("desk_ui"),"",true)
    shop.call("_message","One paid reserve item ready. Refill at no additional charge.")
    for res in [compact,normal,large]:
        (first["stock"] as Button).grab_focus()
        await process_frame
        await process_frame
        ok = (await _shot(shop,"desk_zoom_reserve",res,"desk_ui")) and ok
    shop.call("_toggle_desk_zoom")
    shop.call("_toggle_desk")
    # Deterministic synthetic past-day fixture. Original chart and readable
    # alternative use the very same data; these are not actual player results.
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("day",8)
    shop.set("cash",1234)
    var history: Array = shop.get("daily_history")
    for day_index in range(1,8):
        history.append({"day":day_index,"revenue":day_index*10,"cash_change":(day_index-4)*8,"visitors":day_index+3,"sales":day_index,"hot_sales":1,"trend":"Home","product_demand":{"0":{"sold":2,"missing":1}}})
    history[6].erase("cash_change")
    var notices: Array = shop.get("notice_history")
    notices.append("Restock complete. " + "The transaction remains available for review without a reading deadline. ".repeat(15) + "END OF NOTICE")
    var discovered: Array = shop.get("discovered_keepsakes")
    if not 0 in discovered:
        discovered.append(0)
    shop.set("last_keepsake_index",0)
    shop.call("_open_ledger")
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.call("_apply_accessibility")
    ok = (await _shot(shop,"ledger_standard",normal,"ledger_ui")) and ok
    (shop.get("ledger_zoom_button") as Button).pressed.emit()
    var ledger_reader: ScrollContainer=shop.get("ledger_zoom_scroll")
    ledger_reader.grab_focus()
    ok = (await _shot(shop,"ledger_zoom_summary",normal,"ledger_ui")) and ok
    shop.set("high_contrast",true)
    shop.set("large_text",true)
    shop.call("_apply_accessibility")
    for res in [compact,large]:
        ok = (await _shot(shop,"ledger_zoom_summary",res,"ledger_ui")) and ok
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    ok = (await _shot(shop,"ledger_zoom_cash_flow",normal,"ledger_ui")) and ok
    (shop.get("ledger_day_button") as Button).pressed.emit()
    ok = (await _shot(shop,"ledger_zoom_day",normal,"ledger_ui")) and ok
    (shop.get("ledger_stock_button") as Button).pressed.emit()
    ok = (await _shot(shop,"ledger_zoom_stock",compact,"ledger_ui")) and ok
    (shop.get("ledger_product_button") as Button).pressed.emit()
    ok = (await _shot(shop,"ledger_zoom_products",normal,"ledger_ui")) and ok
    (shop.get("ledger_events_button") as Button).pressed.emit()
    ok = (await _shot(shop,"ledger_zoom_events",normal,"ledger_ui")) and ok
    (shop.get("ledger_market_button") as Button).pressed.emit()
    ok = (await _shot(shop,"ledger_zoom_market",normal,"ledger_ui")) and ok
    (shop.get("ledger_world_button") as Button).pressed.emit()
    ok = (await _shot(shop,"ledger_zoom_world",normal,"ledger_ui")) and ok
    (shop.get("ledger_customer_button") as Button).pressed.emit()
    ok = (await _shot(shop,"ledger_zoom_shopper",normal,"ledger_ui")) and ok
    (shop.get("ledger_memory_button") as Button).pressed.emit()
    ok = (await _shot(shop,"ledger_zoom_memory",large,"ledger_ui")) and ok
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    (shop.get("notice_history_tab") as Button).pressed.emit()
    ledger_reader.grab_focus()
    ok = (await _shot(shop,"ledger_zoom_notices",compact,"ledger_ui")) and ok
    (shop.get("keepsake_album_tab") as Button).pressed.emit()
    (shop.get("keepsake_album_tab") as Button).pressed.emit()
    ok = (await _shot(shop,"ledger_zoom_album",normal,"ledger_ui")) and ok
    shop.call("_toggle_ledger_zoom")
    shop.call("_close_ledger")
    shop.call("_toggle_desk")
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.call("_apply_accessibility")
    # Use real purchase/placement/price/checkout functions with a deterministic shopper.
    shop.call("_toggle_desk")
    shop.call("_buy_product",0)
    shop.call("_stock_from_desk",0)
    shop.call("_change_price",0,1)
    shop.call("_toggle_desk")
    shop.set("customer_target",0)
    shop.set("customer_budget",99)
    shop.call("_complete_sale")
    var long_hud_notice: String = "Checkout completed. " + "Transaction details remain available after the short world notice expires. ".repeat(22) + "END OF HUD NOTICE"
    var previous_relaxed: bool = bool(shop.get("relaxed_mode"))
    shop.set("relaxed_mode",true)
    shop.call("_message","Checkout completed.")
    shop.call("_refresh_ui")
    ok = (await _shot(shop,"notice_live_short",normal,"hud_bottom_panel")) and ok
    shop.call("_message",long_hud_notice)
    shop.call("_refresh_ui")
    ok = (await _shot(shop,"notice_live_long",normal,"hud_bottom_panel")) and ok
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.call("_apply_accessibility")
    for res in [compact,large]:
        ok = (await _shot(shop,"notice_live_comfort",res,"hud_bottom_panel")) and ok
    shop.set("large_text",false)
    shop.set("high_contrast",false)
    shop.call("_apply_accessibility")
    shop.set("relaxed_mode",previous_relaxed)
    shop.set("message_time",0.0)
    (shop.get("hud_message") as Label).text = ""
    shop.call("_layout_world_notice")
    shop.call("_refresh_ui")
    shop.call("_open_pause")
    var hud_entry: Button = shop.get("hud_reader_entry")
    hud_entry.grab_focus()
    ok = (await _shot(shop,"hud_reader_entry",normal,"pause_ui")) and ok
    hud_entry.pressed.emit()
    var world_reader: ScrollContainer = shop.get("hud_reader_scroll")
    world_reader.grab_focus()
    ok = (await _shot(shop,"hud_reader_standard",normal,"hud_reader_ui")) and ok
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.call("_apply_accessibility")
    for res in [compact,large]:
        ok = (await _shot(shop,"hud_reader_comfort",res,"hud_reader_ui")) and ok
    world_reader.scroll_vertical = int(world_reader.get_v_scroll_bar().max_value)
    await process_frame
    ok = (await _shot(shop,"hud_reader_notice_end",normal,"hud_reader_ui")) and ok
    shop.call("_resume_from_hud_reader")
    # Actual modal fixtures; fixed intent, original trade logic.
    shop.call("_new_game")
    shop.call("_skip_tutorial")
    shop.set("day",2)
    shop.set("desk_zoom_200",false)
    shop.set("large_text",false)
    shop.set("high_contrast",false)
    shop.call("_apply_accessibility")
    var offer_stock: Array=shop.get("stock")
    offer_stock[0]=1
    shop.call("_spawn_customer")
    shop.set("customer_target",0)
    shop.set("customer_budget",int(shop.call("_next_unit_price",0))-1)
    shop.call("_open_customer_bargain")
    var bargain: Panel=shop.get("customer_bargain_ui")
    ok = (await _shot(shop,"bargain_standard",normal,"customer_bargain_ui")) and ok
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.call("_apply_accessibility")
    (bargain.get_node("TradeOfferZoom") as Button).pressed.emit()
    shop.call("_focus_menu_controls",bargain,"KEEP ORIGINAL PRICE")
    for res in [compact,normal,large]:
        ok = (await _shot(shop,"bargain_zoom",res,"customer_bargain_ui")) and ok
    shop.call("_decline_customer_bargain")
    shop.call("_dismiss_customer")
    shop.set("resident_offer_index",1)
    shop.set("resident_offer_cost",5)
    shop.set("resident_offer_decided",false)
    shop.set("large_text",false)
    shop.set("high_contrast",false)
    shop.set("desk_zoom_200",false)
    shop.call("_apply_accessibility")
    shop.call("_open_resident_offer")
    var resident: Panel=shop.get("resident_offer_ui")
    ok = (await _shot(shop,"resident_standard",normal,"resident_offer_ui")) and ok
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.call("_apply_accessibility")
    (resident.get_node("TradeOfferZoom") as Button).pressed.emit()
    shop.call("_focus_menu_controls",resident,"BACK")
    for res in [compact,normal,large]:
        ok = (await _shot(shop,"resident_zoom",res,"resident_offer_ui")) and ok
    shop.call("_close_resident_offer")
    # Real closed-day report and a controlled failure-response retry fixture.
    shop.call("_new_game")
    shop.call("_skip_tutorial")
    shop.set("day",2)
    shop.set("day_sales",2)
    shop.set("day_visitors",3)
    shop.set("day_revenue",34)
    shop.set("desk_zoom_200",false)
    shop.set("large_text",false)
    shop.set("high_contrast",false)
    shop.call("_apply_accessibility")
    shop.call("_finish_day")
    var daily_report: Panel=shop.get("report_ui")
    ok = (await _shot(shop,"report_standard",normal,"report_ui")) and ok
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.call("_apply_accessibility")
    (daily_report.get_node("ReportZoom") as Button).pressed.emit()
    (daily_report.get_node("ReportReader") as ScrollContainer).grab_focus()
    for res in [compact,normal,large]:
        ok = (await _shot(shop,"report_zoom",res,"report_ui")) and ok
    shop.call("_close_report")
    shop.set("qa_force_save_failure",true)
    shop.call("_finish_day")
    for res in [compact,normal]:
        ok = (await _shot(shop,"report_retry",res,"report_ui")) and ok
    shop.set("qa_force_save_failure",false)
    shop.call("_close_report")
    # Actual optional incident from the desk. One case has a blocked cost
    # and the result uses the same controlled QA failure path as other saves.
    shop.call("_new_game")
    shop.call("_skip_tutorial")
    shop.set("day",6)
    shop.set("cash",1)
    shop.set("desk_zoom_200",false)
    shop.set("large_text",false)
    shop.set("high_contrast",false)
    shop.call("_apply_accessibility")
    var event_module: Control=shop.get("secondhand_events")
    event_module.call("new_day",6,0)
    shop.call("_toggle_desk")
    event_module.call("open")
    var incident_panel: Panel=event_module.get("panel")
    ok = (await _responsive_capture(shop,"input_incident_standard_1280x720",normal,incident_panel)) and ok
    shop.set("large_text",true)
    shop.set("high_contrast",true)
    shop.call("_apply_accessibility")
    for res in [compact,normal,large]:
        ok = (await _responsive_capture(shop,"input_incident_comfort_%dx%d" % [res.x,res.y],res,incident_panel)) and ok
    (event_module.get("zoom_button") as Button).pressed.emit()
    for res in [compact,normal,large]:
        ok = (await _responsive_capture(shop,"input_incident_zoom_%dx%d" % [res.x,res.y],res,incident_panel)) and ok
    ok = (await _responsive_capture(shop,"input_incident_zoom_end_1280x720",normal,incident_panel)) and ok
    (event_module.get("zoom_button") as Button).pressed.emit()
    shop.set("qa_force_save_failure",true)
    event_module.call("_choose",1)
    for res in [compact,normal]:
        ok = (await _responsive_capture(shop,"input_incident_retry_%dx%d" % [res.x,res.y],res,incident_panel)) and ok
    (event_module.get("zoom_button") as Button).pressed.emit()
    for res in [compact,normal]:
        ok = (await _responsive_capture(shop,"input_incident_zoom_retry_%dx%d" % [res.x,res.y],res,incident_panel)) and ok
    shop.set("qa_force_save_failure",false)
    event_module.call("_close")
    if ok:
        print("INPUT VISUAL QA PASS: 86 target frames; panel bounds, 200% settings, desk, ledger and HUD reader reflow, bounded live notice, daily report and incident 200% reflow/retry, focus precedence and sampled volume contrast")
    else:
        push_error("INPUT VISUAL QA FAILED")
    quit(0 if ok else 1)
