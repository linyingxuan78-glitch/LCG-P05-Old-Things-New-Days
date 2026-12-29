extends SceneTree
## Native HUD input regression. Run with Godot 4 after import.
## Must report failure rather than printing PASS on an invalid scene.
func _initialize() -> void:
    call_deferred("_run")

# Check real Control rectangles, not just the requested minimum dimensions.
# All card fields are siblings in the desk panel's coordinate space.
func _check_catalogue_targets(rows: Array, mode: String, problems: Array[String]) -> void:
    for row in rows:
        var card: Panel = row["card"] as Panel
        if not card.visible:
            continue
        var card_rect: Rect2 = card.get_rect()
        var action_rects: Array[Rect2] = []
        for key in ["buy", "stock", "minus", "plus", "bulk"]:
            var button: Button = row[key] as Button
            if not button.visible:
                continue
            var rect: Rect2 = button.get_rect()
            if rect.size.x < 39.99 or rect.size.y < 39.99:
                problems.append(mode + ": " + key + " target below 40px")
            if not card_rect.encloses(rect):
                problems.append(mode + ": " + key + " extends outside its card")
            for other in action_rects:
                if rect.grow(1.99).intersects(other):
                    problems.append(mode + ": catalogue actions overlap or lack spacing")
            for field in ["name", "price", "label", "supplier", "picture", "icon"]:
                var content: Control = row[field] as Control
                if content.visible and rect.intersects(content.get_rect()):
                    problems.append(mode + ": " + key + " overlaps " + field)
            action_rects.append(rect)

func _relative_luminance(color: Color) -> float:
    var linear: Array[float] = []
    for channel in [color.r, color.g, color.b]:
        var value: float = float(channel)
        linear.append(value / 12.92 if value <= 0.04045 else pow((value + 0.055) / 1.055, 2.4))
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]

func _text_contrast(foreground: Color, background: Color) -> float:
    var a: float = _relative_luminance(foreground)
    var b: float = _relative_luminance(background)
    return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)

func _check_button_roles(shop: Node, problems: Array[String]) -> void:
    var fixtures: Array = [
        ["title_ui", "NEW GAME", "primary"],
        ["title_ui", "CONTINUE", "primary"],
        ["title_ui", "OPTIONS  ⚙", "secondary"],
        ["title_ui", "QUIT GAME", "navigation"],
        ["desk_ui", "CLOSE DAY", "caution"],
        ["desk_ui", "MAIN MENU", "navigation"],
        ["report_ui", "CONTINUE SHOPPING", "primary"],
        ["pause_ui", "RESUME", "primary"],
        ["new_game_confirm_ui", "CANCEL", "primary"],
        ["new_game_confirm_ui", "OVERWRITE & START", "destructive"]
    ]
    var original_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var checked: Array[Button] = []
    for fixture in fixtures:
        var panel: Control = shop.get(str(fixture[0])) as Control
        var found: Button = null
        for child in panel.get_children():
            if child is Button and child.text == str(fixture[1]):
                found = child as Button
                break
        if found == null:
            problems.append("Missing semantic button: " + str(fixture[1]))
            continue
        if str(found.get_meta("ui_button_role", "")) != str(fixture[2]):
            problems.append("Incorrect semantic role: " + found.text)
        checked.append(found)
    var normal_colors: Array[Color] = []
    for button in checked:
        normal_colors.append((button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color)
        for state in ["normal", "hover", "pressed"]:
            var background: Color = (button.get_theme_stylebox(state) as StyleBoxFlat).bg_color
            var color_name: String = "font_color" if state == "normal" else "font_" + state + "_color"
            if _text_contrast(button.get_theme_color(color_name), background) < 4.5:
                problems.append("Button text contrast below 4.5:1: " + button.text + " " + state)
    shop.set("high_contrast", true)
    shop.call("_apply_accessibility")
    for button in checked:
        if _text_contrast(button.get_theme_color("font_color"), (button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color) < 7.0:
            problems.append("High contrast regression: " + button.text)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    for i in range(checked.size()):
        if (checked[i].get_theme_stylebox("normal") as StyleBoxFlat).bg_color != normal_colors[i]:
            problems.append("Semantic palette not restored: " + checked[i].text)
    shop.set("high_contrast", original_contrast)
    shop.call("_apply_accessibility")

# Verify real and intrinsic target rectangles. The previous large-text
# Community Day / Close and Local Offer / All controls visibly overlapped.
func _check_desk_header_targets(shop: Node, problems: Array[String]) -> void:
    var desk: Control = shop.get("desk_ui") as Control
    var community: Button = shop.get("community_finale_access") as Button
    var old_font: int = int(shop.get("font_mode"))
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_text: String = community.text
    for font_choice in [0,1]:
        for enlarged in [false,true]:
            shop.set("font_mode",font_choice)
            shop.set("large_text",enlarged)
            shop.set("high_contrast",enlarged)
            shop.call("_apply_accessibility",true)
            for finale_text in ["COMMUNITY DAY","REPLAY FINALE"]:
                community.text = finale_text
                var rectangles: Array[Rect2] = []
                var count: int = 0
                for child in desk.get_children():
                    if not child is Button or child.position.y != 17.0:
                        continue
                    var b: Button = child as Button
                    var rect: Rect2 = Rect2(b.position, b.size.max(b.get_combined_minimum_size()))
                    if rect.end.x > desk.size.x or rect.position.x < 0:
                        problems.append("Desk header outside panel: " + b.text)
                    for other in rectangles:
                        if rect.grow(1.99).intersects(other):
                            problems.append("Desk header overlap: " + b.text + " font=" + str(font_choice) + " large=" + str(enlarged) + " finale=" + finale_text)
                    rectangles.append(rect)
                    count += 1
                # The compact header retains seven existing actions and adds
                # the 200% catalogue toggle. Check all eight rectangles above.
                var zoom: Button = shop.get("desk_zoom_button") as Button
                if count != 8 or zoom == null or zoom.get_parent() != desk or zoom.position.y != 17.0 or zoom.text != "200%":
                    problems.append("Desk header must retain seven original actions plus the text zoom toggle")
    community.text = old_text
    shop.set("font_mode",old_font)
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility",true)

func _check_type_and_focus_tokens(shop: Node, problems: Array[String]) -> void:
    _check_desk_header_targets(shop,problems)
    var original_large: bool = bool(shop.get("large_text"))
    var original_contrast: bool = bool(shop.get("high_contrast"))
    var headings: Array[Label] = [
        shop.get("report_title") as Label,
        shop.get("ledger_heading") as Label
    ]
    var action: Button = shop.get("title_continue") as Button
    if action == null:
        problems.append("Continue button unavailable for typography QA")
        return
    for large in [false, true]:
        shop.set("large_text", large)
        shop.set("high_contrast", large)
        shop.call("_apply_accessibility")
        var expected_page: int = 34 if large else 30
        var expected_button: int = 20 if large else 18
        for heading in headings:
            if heading == null or heading.get_theme_font_size("font_size") != expected_page:
                problems.append("Page typography token or large-text scale inconsistent")
        if action.get_theme_font_size("font_size") != expected_button:
            problems.append("Standard action font size inconsistent")
        var focus: StyleBoxFlat = action.get_theme_stylebox("focus") as StyleBoxFlat
        if focus == null or focus.border_width_left != 3 or focus.bg_color.a != 0.0:
            problems.append("Focus ring must remain a visible outline")
        else:
            var expected_color: Color = Color("fff19a") if large else Color("f4d186")
            if focus.border_color != expected_color:
                problems.append("Focus ring did not switch or restore contrast color")
            for state in ["normal", "hover", "pressed"]:
                var bg: Color = (action.get_theme_stylebox(state) as StyleBoxFlat).bg_color
                if _text_contrast(focus.border_color, bg) < 3.0:
                    problems.append("Focus ring contrast below 3:1")
    shop.set("large_text", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    if (action.get_theme_stylebox("focus") as StyleBoxFlat).border_color != Color("f4d186"):
        problems.append("Original focus color not restored")
    shop.set("large_text", original_large)
    shop.set("high_contrast", original_contrast)
    shop.call("_apply_accessibility")

func _check_visual_feedback(shop: Node, problems: Array[String]) -> void:
    var old_reduced: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var button: Button = shop.get("title_continue") as Button
    var milestone: Panel = shop.get("first_sale_panel") as Panel
    if button == null or milestone == null:
        problems.append("Visual feedback controls missing")
        return
    var home: Vector2 = shop.get("first_sale_home")
    var previous_visible: bool = milestone.visible
    var previous_remaining: float = float(shop.get("first_sale_remaining"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", true)
    shop.call("_apply_accessibility")
    var state_colors: Array[Color] = []
    for state in ["normal", "hover", "pressed"]:
        var style: StyleBoxFlat = button.get_theme_stylebox(state) as StyleBoxFlat
        state_colors.append(style.bg_color)
        var color_name: String = "font_color" if state == "normal" else "font_" + state + "_color"
        if _text_contrast(button.get_theme_color(color_name), style.bg_color) < 7.0:
            problems.append("High contrast feedback text below 7:1: " + state)
    if state_colors[0] == state_colors[1] or state_colors[0] == state_colors[2] or state_colors[1] == state_colors[2]:
        problems.append("High contrast hover/pressed/normal must be visually distinct")
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var initial_rect: Rect2 = button.get_rect()
    button.mouse_entered.emit()
    button.mouse_exited.emit()
    if button.scale != Vector2.ONE or not button.get_rect().is_equal_approx(initial_rect):
        problems.append("Pointer feedback must never resize interactive targets")
    shop.call("_show_first_sale_feedback")
    var intro: Tween = shop.get("first_sale_intro") as Tween
    if intro == null or not intro.is_running() or not milestone.position.is_equal_approx(home + Vector2(0, 6)):
        problems.append("Normal first-sale entrance must start once at the six-pixel offset")
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    if shop.get("first_sale_intro") != null or not milestone.position.is_equal_approx(home):
        problems.append("Reduced motion must stop an in-flight entrance immediately")
    shop.call("_show_first_sale_feedback")
    if shop.get("first_sale_intro") != null or not milestone.position.is_equal_approx(home):
        problems.append("Reduced motion first-sale card must appear statically")
    shop.set("reduced_motion", false)
    shop.set("high_contrast", true)
    shop.call("_apply_accessibility")
    shop.call("_show_first_sale_feedback")
    if shop.get("first_sale_intro") != null or not milestone.position.is_equal_approx(home):
        problems.append("High contrast milestone must stay static")
    shop.call("_reset_first_sale_motion")
    milestone.visible = previous_visible
    shop.set("first_sale_remaining", previous_remaining)
    shop.set("reduced_motion", old_reduced)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")

# Exercise the real frame refresh entry point without introducing a delay
# or depending on runner speed. Keep game state and direct refresh behavior.
# Exercise unchanged refreshes on real cards, with the existing focus,
# advanced and reserve modes. Never skip transaction eligibility checks.
func _check_catalogue_resource_reuse(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("control_practice_stage",0)
    var old_large: bool=bool(shop.get("large_text"))
    var old_contrast: bool=bool(shop.get("high_contrast"))
    shop.call("_toggle_desk")
    if not (shop.get("desk_ui") as Control).visible:
        problems.append("Catalogue reuse fixture could not open desk")
        return
    var rows: Array=shop.get("desk_rows")
    for enlarged in [false,true]:
        shop.set("large_text",enlarged)
        shop.set("high_contrast",enlarged)
        shop.call("_apply_accessibility")
        for mode in ["focus","advanced","all","reserve"]:
            shop.set("desk_show_all",mode in ["all","reserve"])
            shop.set("desk_advanced",mode=="advanced")
            shop.set("desk_backroom_mode",mode=="reserve")
            shop.call("_refresh_ui")
            var layouts: int=int(shop.get("qa_catalogue_layout_calls"))
            var styles: int=int(shop.get("qa_catalogue_style_changes"))
            var cache: Dictionary=shop.get("catalogue_category_texture_cache")
            var warm_count: int=cache.size()
            var old_styles: Array[StyleBox]=[]
            var old_icons: Array[Texture2D]=[]
            for row in rows:
                old_styles.append((row["card"] as Panel).get_theme_stylebox("panel"))
                old_icons.append((row["icon"] as TextureRect).texture)
            var saved: Dictionary=shop.call("_build_save_payload")
            var visibility_events: Dictionary={"count":0}
            var on_visibility: Callable=func(): visibility_events["count"]=int(visibility_events["count"])+1
            var watched: Array[Control]=[]
            for row in rows:
                for field in ["stock","minus","plus","bulk"]:
                    var control: Control=row[field] as Control
                    watched.append(control)
                    control.visibility_changed.connect(on_visibility)
            var refresh_times: Array[int]=[]
            for repeat in range(4):
                var started: int=Time.get_ticks_usec()
                shop.call("_refresh_ui")
                refresh_times.append(Time.get_ticks_usec()-started)
            for control in watched:
                control.visibility_changed.disconnect(on_visibility)
            if int(visibility_events["count"])!=0:
                problems.append("DEV 141 unchanged catalogue refresh toggled action visibility")
            print("DEV 141 DESK REFRESH: mode=",mode," enlarged=",enlarged," visibility_events=",visibility_events["count"]," refresh_us=",refresh_times)
            if int(shop.get("qa_catalogue_layout_calls"))-layouts!=rows.size()*4:
                problems.append("Catalogue repeated refresh did not use one final layout per row")
            if int(shop.get("qa_catalogue_style_changes"))!=styles or cache.size()!=warm_count:
                problems.append("Unchanged catalogue refresh recreated style or category resource")
            for i in range(rows.size()):
                if (rows[i]["card"] as Panel).get_theme_stylebox("panel")!=old_styles[i] or (rows[i]["icon"] as TextureRect).texture!=old_icons[i] or old_icons[i]==null:
                    problems.append("Catalogue card resource identity changed during unchanged refresh")
            _check_catalogue_targets(rows,"catalogue reuse "+mode,problems)
            if shop.call("_build_save_payload")!=saved:
                problems.append("Catalogue resource refresh changed business state")
    shop.set("desk_backroom_mode",false)
    shop.set("desk_show_all",true)
    shop.set("desk_advanced",false)
    shop.call("_change_catalog_page",1)
    shop.call("_change_catalog_page",-1)
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("CATALOGUE REUSE QA: eight configurations, four repeated refreshes each, resource identity and final card layout checked")

func _check_idle_desk_work(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("control_practice_stage", 0)
    shop.call("_toggle_desk")
    var desk: Panel = shop.get("desk_ui") as Panel
    var status: Label = shop.get("desk_stats") as Label
    var notice: Label = shop.get("desk_notice_label") as Label
    if not desk.visible:
        problems.append("Idle desk performance fixture failed to open the desk")
        return
    var before: int = int(shop.get("qa_world_hud_refreshes"))
    var skips: int = int(shop.get("qa_desk_idle_skips"))
    var layout_before: int = int(shop.get("tutorial_layout_passes"))
    var stats_before: String = status.text
    var syncs_before: int = int(shop.get("qa_desk_hud_syncs"))
    var day_before: float = float(shop.get("day_clock"))
    var timer_before: float = float(shop.get("customer_timer"))
    var notice_before: float = float(shop.get("message_time"))
    for i in range(120):
        shop.call("_process", 0.01)
    if int(shop.get("qa_desk_hud_syncs")) - syncs_before != 120:
        problems.append("Actual idle desk process must synchronize exactly once per frame")
    if float(shop.get("day_clock")) != day_before or float(shop.get("customer_timer")) != timer_before or float(shop.get("message_time")) != notice_before:
        problems.append("Idle desk process must preserve frozen day, customer and notice timers")
    if int(shop.get("qa_world_hud_refreshes")) != before or int(shop.get("tutorial_layout_passes")) != layout_before or status.text != stats_before:
        problems.append("Actual idle desk process must not refresh hidden world or change layout/finances")
    skips = int(shop.get("qa_desk_idle_skips"))
    syncs_before = int(shop.get("qa_desk_hud_syncs"))
    for i in range(120):
        shop.call("_refresh_ui", false)
    if int(shop.get("qa_world_hud_refreshes")) != before or int(shop.get("qa_desk_idle_skips")) - skips != 120:
        problems.append("Idle desk must skip all 120 hidden world HUD refreshes")
    if int(shop.get("qa_desk_hud_syncs")) - syncs_before != 120:
        problems.append("Explicit idle desk refresh must still synchronize each call")
    if int(shop.get("tutorial_layout_passes")) != layout_before or status.text != stats_before:
        problems.append("Idle desk must not invalidate layout or change financial state")
    shop.call("_message", "QA idle desk notice")
    shop.call("_refresh_ui", false)
    if not notice.is_visible_in_tree() or not notice.text.contains("QA idle desk notice"):
        problems.append("Idle optimization must preserve timely desk notices")
    var old_cash: int = int(shop.get("cash"))
    shop.set("cash", old_cash + 1)
    shop.call("_refresh_ui")
    if not status.text.contains("CASH $%d" % (old_cash + 1)):
        problems.append("Explicit financial refresh must still update the desk immediately")
    shop.set("cash", old_cash)
    shop.call("_toggle_desk")
    var resume_before: int = int(shop.get("qa_world_hud_refreshes"))
    shop.call("_refresh_ui", false)
    if int(shop.get("qa_world_hud_refreshes")) != resume_before + 1 or not (shop.get("hud_ui") as Control).is_visible_in_tree():
        problems.append("World HUD frame updates must resume after closing the desk")
    print("UI WORK QA: 120 real desk process calls + 120 explicit idle refreshes; one sync per call; frozen timers, notices, finances and world resume checked")
    shop.call("_new_game")

# Ledger keeps business status, but never submits the occluded aiming glyph.
# Verify fitted labels and the overflow fallback using the real ledger nodes.
func _check_ledger_render_budget(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var old_large: bool=bool(shop.get("large_text"))
    var old_contrast: bool=bool(shop.get("high_contrast"))
    var cross: Label=shop.get("hud_crosshair") as Label
    var hud: Control=shop.get("hud_ui") as Control
    var status: Label=shop.get("hud_status") as Label
    var saved: Dictionary=shop.call("_build_save_payload")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    if cross==null or cross.visible or not hud.is_visible_in_tree() or not status.is_visible_in_tree():
        problems.append("Ledger render isolation lost business status or drew aiming glyph")
    var memory: Array=shop.get("ledger_memory_labels")
    var events: Array=shop.get("ledger_events_labels")
    if memory.is_empty() or events.size()!=8:
        problems.append("Ledger render audit missing authored text")
    else:
        for enlarged in [false,true]:
            shop.set("large_text",enlarged)
            shop.set("high_contrast",enlarged)
            shop.call("_apply_accessibility")
            shop.call("_refresh_ledger_memory")
            shop.call("_refresh_ledger_events")
            var lab: Label=memory[0]
            var original_text: String=lab.text
            var original_rect: Rect2=lab.get_rect()
            var original_summary: String=(shop.get("ledger_text") as Label).text
            lab.text="QA"
            shop.call("_layout_ledger_memory")
            if lab.clip_text:
                problems.append("Fitting ledger text still requests individual clipping")
            lab.text="W".repeat(180)
            shop.call("_layout_ledger_memory")
            if not lab.clip_text or lab.position!=Vector2.ZERO or not is_equal_approx(lab.size.x,405.0):
                problems.append("Long ledger text lost overflow protection or column alignment")
            lab.text=original_text
            shop.call("_layout_ledger_memory")
            if lab.get_rect()!=original_rect or (shop.get("ledger_text") as Label).text!=original_summary:
                problems.append("Ledger clipping optimization changed layout or narration")
            if (events[6] as Label).autowrap_mode!=TextServer.AUTOWRAP_WORD_SMART:
                problems.append("Ledger event outcome lost wrapped reading area")
    shop.call("_close_ledger")
    shop.call("_toggle_desk")
    if cross!=null and not cross.is_visible_in_tree():
        problems.append("World aiming glyph did not return after ledger close")
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    if saved!=shop.call("_build_save_payload"):
        problems.append("Ledger render optimization changed business state")
    print("LEDGER RENDER QA: visible status, hidden aiming glyph, fitted and overflowing text, large text and world resume")
    shop.call("_new_game")

func _check_reading_modal_isolation(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var hud: Control = shop.get("hud_ui") as Control
    var desk: Control = shop.get("desk_ui") as Control
    var settings: Control = shop.get("settings_ui") as Control
    var report: Control = shop.get("report_ui") as Control
    var report_body: Label = shop.get("report_text") as Label
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("large_text", true)
    shop.call("_apply_accessibility")
    shop.call("_message", "QA previous world notice")
    shop.call("_toggle_desk")
    shop.call("_open_settings_menu")
    if not settings.visible or hud.is_visible_in_tree():
        problems.append("Settings must not display the underlying world HUD")
    shop.call("_close_settings")
    if not desk.visible or hud.is_visible_in_tree():
        problems.append("Closing settings must return to isolated desk")
    shop.call("_toggle_desk")
    if not hud.is_visible_in_tree() or (shop.get("hud_message") as Label).text != "QA previous world notice":
        problems.append("Closing the desk must restore the previous world notice")
    shop.set("qa_force_save_failure", true)
    shop.call("_finish_day")
    if not report.visible or hud.is_visible_in_tree():
        problems.append("Daily report must isolate world HUD")
    if report_body.get_theme_font_size("font_size") != roundi(float(report_body.get_meta("ui_original_font_size", 23)) * 1.12):
        problems.append("Daily report population must respect large-text scale")
    if not (shop.get("report_tomorrow") as Label).text.contains("SAVE FAILED"):
        problems.append("Report-local save warning must remain visible without world HUD")
    shop.set("qa_force_save_failure", false)
    shop.call("_close_report")
    if report.visible or not hud.is_visible_in_tree():
        problems.append("Successful retry must restore world HUD on the next day")
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_paid_sale_vfx(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_reduced: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var vfx: Node = shop.get("ui_vfx") as Node
    var credit: Label = shop.get("hud_credit") as Label
    var status: Label = shop.get("hud_status") as Label
    if vfx == null or credit == null:
        problems.append("Paid-sale VFX dispatcher not mounted in the live HUD")
        return
    var initial_count: int = int(vfx.get("trigger_count"))
    var gold: Control = vfx.get("gold_accent") as Control
    if gold == null:
        problems.append("Golden particle slot missing")
        return
    var gold_count: int = int(gold.get("trigger_count"))
    shop.set("customer_target", 0)
    shop.set("customer_agreed_price", -1)
    shop.set("customer_budget", 999)
    var initial_cash: int = int(shop.get("cash"))
    shop.call("_complete_sale")
    if int(vfx.get("trigger_count")) != initial_count or int(shop.get("cash")) != initial_cash:
        problems.append("Out-of-stock checkout must not trigger a cash effect")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    var before_sale: int = int(shop.get("cash"))
    shop.set("customer_budget", 0)
    shop.call("_complete_sale")
    shop.set("customer_budget", 999)
    shop.call("_complete_sale", false)
    if int(vfx.get("trigger_count")) != initial_count or int(shop.get("cash")) != before_sale:
        problems.append("Unaffordable or declined checkout must not trigger a cash effect")
    if int(gold.get("trigger_count")) != gold_count or gold.visible:
        problems.append("Failed checkout must not emit milestone particles")
    var asking: int = int((shop.get("prices") as Array)[0])
    shop.call("_complete_sale")
    if int(vfx.get("trigger_count")) != initial_count + 1 or not credit.is_visible_in_tree() or int(vfx.get("last_credit")) != asking or int(shop.get("cash")) != before_sale + asking:
        problems.append("Actual paid sale must show one exact credit after balance mutation")
    if vfx.get("intro") == null:
        problems.append("Normal paid-sale credit should use a short non-flashing entrance")
    var milestone: Panel = shop.get("first_sale_panel") as Panel
    var glow: StyleBoxFlat = milestone.get_theme_stylebox("panel") as StyleBoxFlat
    var milestone_count: int = int(vfx.get("milestone_count"))
    if not bool(vfx.get("milestone_active")) or glow.shadow_size != 10 or vfx.get("milestone_tween") == null:
        problems.append("Actual first paid sale must trigger the local one-shot glow")
    var milestone_text: Label = shop.get("first_sale_text") as Label
    if not gold.is_visible_in_tree() or int(gold.get("trigger_count")) != gold_count + 1 or bool(gold.get("static_mode")):
        problems.append("First paid sale must emit one golden particle sequence")
    if gold.get_rect().intersects(milestone_text.get_rect()) or not Rect2(Vector2.ZERO, milestone.size).encloses(gold.get_rect()) or gold.mouse_filter != Control.MOUSE_FILTER_IGNORE:
        problems.append("Golden particles must stay inside the reserved noninteractive margin")
    var slot_count: int = credit.get_parent().get_child_count()
    shop.set("reduced_motion", true)
    shop.set("large_text", true)
    shop.set("high_contrast", true)
    shop.call("_apply_accessibility")
    # Accessibility may change both line height and the reserved row's home.
    # Validate the updated target, not the pre-font-change coordinates.
    var home: Vector2 = vfx.get("credit_home")
    if vfx.get("intro") != null or not credit.position.is_equal_approx(home) or not credit.visible:
        problems.append("Comfort settings must stop motion without removing credit information")
    glow = milestone.get_theme_stylebox("panel") as StyleBoxFlat
    if vfx.get("milestone_tween") != null or glow.shadow_size != 0 or glow.border_color != Color.WHITE or not bool(vfx.get("milestone_active")):
        problems.append("Comfort mode must keep static milestone border and cancel glow")
    if not bool(gold.get("static_mode")) or float(gold.get("progress")) != 0.0 or gold.get_rect().intersects(milestone_text.get_rect()):
        problems.append("Golden particles need static, nonoverlapping comfort fallback")
    var stock: Array = shop.get("stock")
    var consignment: Array = shop.get("consignment_stock")
    stock[0] = 1
    consignment[0] = 1
    var products: Array = shop.get_script().get_script_constant_map()["PRODUCTS"]
    var net: int = asking - int(products[0]["cost"])
    var before_consignment: int = int(shop.get("cash"))
    shop.call("_complete_sale")
    if int(vfx.get("trigger_count")) != initial_count + 2 or int(vfx.get("last_credit")) != net or int(shop.get("cash")) != before_consignment + net or vfx.get("intro") != null:
        problems.append("Consignment must display actual net credit with static fallback")
    if int(vfx.get("milestone_count")) != milestone_count:
        problems.append("Second sale must not replay first-sale glow")
    if int(gold.get("trigger_count")) != gold_count + 1:
        problems.append("Second sale must not replay golden particles")
    if credit.get_parent().get_child_count() != slot_count:
        problems.append("Credit must reuse its single slot")
    var cash_panel: Control = credit.get_parent() as Control
    var hint_panel: Control = shop.get("hud_help_panel") as Control
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.call("_apply_accessibility")
        var status_rect: Rect2 = status.get_rect()
        var credit_rect: Rect2 = credit.get_rect()
        var bounds: Rect2 = Rect2(Vector2.ZERO, cash_panel.size)
        if status_rect.intersects(credit_rect) or not bounds.encloses(credit_rect) or not bounds.encloses(status_rect):
            problems.append("Cash HUD rows overlap or exceed panel: large=%s status=%s credit=%s panel=%s" % [enlarged, status_rect, credit_rect, bounds])
        if status_rect.size.y < status.get_combined_minimum_size().y or credit_rect.size.y < credit.get_combined_minimum_size().y:
            problems.append("Cash HUD clips actual font line height")
        if cash_panel.get_rect().intersects(hint_panel.get_rect()):
            problems.append("Cash HUD must not overlap the contextual hint")
    shop.call("_toggle_desk")
    if bool(vfx.get("active")) or credit.visible or vfx.is_processing():
        problems.append("Opening the desk must cancel and recycle the credit")
    if bool(vfx.get("milestone_active")) or vfx.get("milestone_tween") != null or (milestone.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size != 0:
        problems.append("Opening the desk must cancel milestone light and restore base style")
    if gold.visible or bool(gold.get("active")) or gold.get("effect_tween") != null:
        problems.append("Opening desk must cancel golden particles")
    shop.call("_toggle_desk")
    if credit.visible or gold.visible:
        problems.append("Closing the desk must not replay a sale")
    vfx.call("play_cash_credit", 12)
    vfx.call("_process", 20.0)
    if credit.visible or vfx.is_processing():
        problems.append("Expired credit must return to idle without frame work")
    shop.set("reduced_motion", old_reduced)
    shop.set("high_contrast", old_contrast)
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_light_accent_events(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var original_motion: bool = bool(shop.get("reduced_motion"))
    var original_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var vfx: Node = shop.get("ui_vfx")
    var sweep: Control = vfx.get("upgrade_accent")
    var halo: Control = vfx.get("keepsake_accent")
    if sweep == null or halo == null:
        problems.append("Reusable light accents missing")
        return
    var sweep_count: int = int(sweep.get("trigger_count"))
    var halo_count: int = int(halo.get("trigger_count"))
    shop.call("_toggle_desk")
    shop.set("cash", 0)
    var original_level: int = int(shop.get("display_level"))
    shop.call("_buy_display_upgrade")
    if int(sweep.get("trigger_count")) != sweep_count or int(shop.get("display_level")) != original_level:
        problems.append("Unaffordable upgrade must not trigger light sweep")
    shop.set("cash", 9999)
    shop.call("_buy_display_upgrade")
    if not sweep.is_visible_in_tree() or int(sweep.get("trigger_count")) != sweep_count + 1 or int(shop.get("display_level")) != original_level + 1:
        problems.append("Real successful upgrade must trigger one sweep")
    var desk: Control = shop.get("desk_ui")
    var notice: Label = shop.get("desk_notice_label")
    if sweep.get_rect().intersects(notice.get_rect()) or not Rect2(Vector2.ZERO, desk.size).encloses(sweep.get_rect()):
        problems.append("Upgrade sweep must remain in reserved strip")
    for child in desk.get_children():
        if child is Button and child.visible and sweep.get_rect().intersects(child.get_rect()):
            problems.append("Upgrade light overlaps a button")
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    if not bool(sweep.get("static_mode")) or float(sweep.get("progress")) != 0.0:
        problems.append("Active sweep must switch to static feedback")
    shop.call("_toggle_desk")
    if bool(sweep.get("active")) or sweep.visible or sweep.get("effect_tween") != null:
        problems.append("Closed desk must cancel and recycle the sweep")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    shop.set("customer_target", 0)
    shop.set("customer_budget", 999)
    shop.set("customer_agreed_price", -1)
    shop.call("_complete_sale", false)
    if int(halo.get("trigger_count")) != halo_count:
        problems.append("Declined sale must not trigger collection halo")
    shop.call("_complete_sale")
    if not halo.is_visible_in_tree() or int(halo.get("trigger_count")) != halo_count + 1 or not bool(halo.get("static_mode")):
        problems.append("New keepsake must show one static halo in reduced motion")
    var caption: Label = shop.get("memory_card_caption")
    if halo.get_rect().intersects(caption.get_rect()):
        problems.append("Collection halo must not cover the story text")
    var stock: Array = shop.get("stock")
    stock[0] = 1
    shop.call("_complete_sale")
    if int(halo.get("trigger_count")) != halo_count + 1:
        problems.append("Repeat sale of a discovered product must not replay halo")
    shop.call("_toggle_desk")
    if bool(halo.get("active")) or halo.visible or halo.get("effect_tween") != null:
        problems.append("Hidden collection card must cancel the halo")
    shop.set("reduced_motion", original_motion)
    shop.set("high_contrast", original_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_daily_goal_light(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var vfx: Node = shop.get("ui_vfx") as Node
    var burst: Control = vfx.get("goal_accent") as Control
    if burst == null:
        problems.append("Daily goal light slot missing")
        return
    var initial: int = int(burst.get("trigger_count"))
    var target: int = int(shop.call("_daily_sales_target"))
    shop.set("customer_target", 0)
    shop.set("customer_budget", 999)
    shop.set("customer_agreed_price", -1)
    var stock: Array = shop.get("stock")
    stock[0] = 1
    shop.call("_complete_sale")
    if int(burst.get("trigger_count")) != initial:
        problems.append("Below-goal sale must not trigger burst")
    stock[0] = 1
    shop.call("_complete_sale", false)
    if int(burst.get("trigger_count")) != initial:
        problems.append("Declined sale must not trigger daily goal burst")
    shop.call("_complete_sale")
    if int(shop.get("day_sales")) != target or int(burst.get("trigger_count")) != initial + 1 or not burst.is_visible_in_tree() or bool(burst.get("static_mode")):
        problems.append("Paid sale reaching day-one target must trigger one animated burst")
    if not str(shop.get("last_status_message")).contains("DAILY GOAL"):
        problems.append("Daily goal needs text feedback independent of animation")
    stock[0] = 1
    shop.call("_complete_sale")
    shop.call("_refresh_ui")
    if int(burst.get("trigger_count")) != initial + 1:
        problems.append("Extra sale or refresh must not replay daily goal burst")
    var credit: Label = shop.get("hud_credit") as Label
    var status: Label = shop.get("hud_status") as Label
    var panel: Control = credit.get_parent() as Control
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.set("high_contrast", enlarged)
        shop.set("reduced_motion", enlarged)
        shop.call("_apply_accessibility")
        if burst.get_rect().intersects(credit.get_rect()) or burst.get_rect().intersects(status.get_rect()) or not Rect2(Vector2.ZERO, panel.size).encloses(burst.get_rect()):
            problems.append("Goal burst must stay in HUD margin at both text sizes")
    if not bool(burst.get("static_mode")) or float(burst.get("progress")) != 0.0:
        problems.append("Goal burst must become static with comfort settings")
    shop.call("_toggle_desk")
    if burst.visible or bool(burst.get("active")) or burst.get("effect_tween") != null:
        problems.append("Opening desk must cancel goal burst")
    shop.call("_toggle_desk")
    if burst.visible:
        problems.append("Closing desk must not replay daily goal burst")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_featured_sparkle(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var vfx: Node = shop.get("ui_vfx") as Node
    var halo: Control = vfx.get("keepsake_accent") as Control
    if halo == null:
        problems.append("Featured sparkle requires reusable halo slot")
        return
    var featured: int = -1
    var ordinary: int = -1
    var products: Array = shop.get_script().get_script_constant_map()["PRODUCTS"]
    for i in range(products.size()):
        if bool(shop.call("_is_featured_product", i)):
            if featured == -1:
                featured = i
        elif ordinary == -1:
            ordinary = i
    if featured == -1 or ordinary == -1:
        problems.append("Featured sparkle fixture requires two product categories")
        return
    var count: int = int(halo.get("sparkle_count"))
    var children: int = halo.get_parent().get_child_count()
    var stock: Array = shop.get("stock")
    shop.set("customer_target", ordinary)
    shop.set("customer_budget", 999)
    shop.set("customer_agreed_price", -1)
    stock[ordinary] = 1
    shop.call("_complete_sale")
    if bool(halo.get("sparkle_active")) or int(halo.get("sparkle_count")) != count:
        problems.append("Ordinary discovery must retain plain halo")
    shop.set("customer_target", featured)
    stock[featured] = 1
    shop.call("_complete_sale", false)
    if int(halo.get("sparkle_count")) != count:
        problems.append("Declined featured sale must not trigger sparkles")
    shop.call("_complete_sale")
    if not bool(halo.get("sparkle_active")) or int(halo.get("sparkle_count")) != count + 1 or not halo.is_visible_in_tree():
        problems.append("First paid featured discovery must show sparkle once")
    var caption: Label = shop.get("memory_card_caption") as Label
    if not caption.text.contains("TODAY'S FIND") or halo.get_rect().intersects(caption.get_rect()):
        problems.append("Featured sparkle needs clear text and separate frame")
    shop.set("high_contrast", true)
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    if not bool(halo.get("static_mode")) or not bool(halo.get("sparkle_active")) or float(halo.get("progress")) != 0.0:
        problems.append("Comfort setting must retain static sparkle shape")
    stock[featured] = 1
    shop.call("_complete_sale")
    shop.call("_refresh_ui")
    if int(halo.get("sparkle_count")) != count + 1 or halo.get_parent().get_child_count() != children:
        problems.append("Repeat featured sale must not replay or allocate sparkle nodes")
    shop.call("_show_memory_card", ordinary, false)
    if bool(halo.get("sparkle_active")) or halo.visible or halo.get("effect_tween") != null:
        problems.append("Reused memory card must clear previous sparkle")
    shop.call("_toggle_desk")
    shop.call("_toggle_desk")
    if halo.visible:
        problems.append("Reopening desk must not replay featured sparkle")
    shop.set("high_contrast", old_contrast)
    shop.set("reduced_motion", old_motion)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_recommendation_border(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var vfx: Node = shop.get("ui_vfx") as Node
    var border: Control = vfx.get("recommendation_accent") as Control
    if border == null:
        problems.append("Missing reusable catalogue border")
        return
    var count: int = int(border.get("trigger_count"))
    shop.set("cash", 0)
    shop.set("desk_show_all", true)
    shop.call("_toggle_desk")
    if bool(border.get("active")) or int(border.get("trigger_count")) != count:
        problems.append("Unaffordable items must not receive recommendation animation")
    shop.set("cash", 9999)
    shop.set("total_sales", 100)
    var target: int = -1
    var rows: Array = shop.get("desk_rows")
    var products: Array = shop.get_script().get_script_constant_map()["PRODUCTS"]
    for i in range(products.size()):
        if bool(shop.call("_is_featured_product", i)) and str(shop.call("_catalogue_buy_block", i)).is_empty():
            target = i
            break
    if target < 0:
        problems.append("No eligible featured product in recommendation fixture")
        return
    var page: int = floori(float(target) / float(rows.size()))
    shop.set("desk_page", page)
    shop.call("_refresh_ui")
    var card: Control = rows[target % rows.size()]["card"] as Control
    if not border.is_visible_in_tree() or border.get_parent() != card or int(border.get("trigger_count")) != count + 1:
        problems.append("Eligible featured card must receive one reusable border")
    if border.mouse_filter != Control.MOUSE_FILTER_IGNORE or border.focus_mode != Control.FOCUS_NONE or not Rect2(Vector2.ZERO, card.size).encloses(border.get_rect()):
        problems.append("Recommendation border must remain inside card and ignore input")
    shop.call("_refresh_ui")
    if int(border.get("trigger_count")) != count + 1:
        problems.append("Refreshing catalogue must not replay recommendation")
    shop.set("reduced_motion", true)
    shop.set("high_contrast", true)
    shop.call("_apply_accessibility")
    if not bool(border.get("static_mode")) or float(border.get("progress")) != 0.0:
        problems.append("Recommendation animation must become static in comfort mode")
    shop.set("carrying", target)
    shop.call("_refresh_ui")
    if bool(border.get("active")) or border.visible:
        problems.append("Stocking must take priority over recommendation")
    shop.set("carrying", -1)
    shop.call("_refresh_ui")
    if int(border.get("trigger_count")) != count + 1:
        problems.append("Same page must not replay after stocking")
    shop.call("_toggle_desk")
    shop.call("_toggle_desk")
    if border.visible or int(border.get("trigger_count")) != count + 1:
        problems.append("Reopening same page must not replay recommendation")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_stock_dust(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var vfx: Node = shop.get("ui_vfx") as Node
    var dust: Control = vfx.get("dust_accent") as Control
    if dust == null:
        problems.append("Stock dust must use a reusable slot")
        return
    var count: int = int(dust.get("trigger_count"))
    shop.call("_stock_from_desk", 0)
    if int(dust.get("trigger_count")) != count:
        problems.append("Invalid stock action must not emit dust")
    shop.set("cash", 9999)
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    var world: Control = shop.get("hud_bottom_panel") as Control
    var message: Label = shop.get("hud_message") as Label
    if int(dust.get("trigger_count")) != count + 1 or not dust.is_visible_in_tree() or dust.get_parent() != world or dust.get_rect().intersects(message.get_rect()):
        problems.append("Successful world placement must show dust outside notice text")
    shop.call("_toggle_desk")
    if dust.visible or bool(dust.get("active")):
        problems.append("Opening desk must cancel world dust")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    var desk: Control = shop.get("desk_ui") as Control
    var notice: Label = shop.get("desk_notice_label") as Label
    if int(dust.get("trigger_count")) != count + 2 or dust.get_parent() != desk or not dust.is_visible_in_tree() or dust.get_rect().intersects(notice.get_rect()):
        problems.append("Desk placement must reuse dust slot outside notice text")
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.set("reduced_motion", enlarged)
        shop.set("high_contrast", enlarged)
        shop.call("_apply_accessibility")
        if not Rect2(Vector2.ZERO, desk.size).encloses(dust.get_rect()) or dust.get_rect().intersects(notice.get_rect()):
            problems.append("Stock dust must remain in desk margin")
        for child in desk.get_children():
            if child is Button and child.visible and dust.get_rect().intersects(child.get_rect()):
                problems.append("Stock dust must not overlap a desk button")
    if not bool(dust.get("static_mode")) or float(dust.get("progress")) != 0.0 or dust.mouse_filter != Control.MOUSE_FILTER_IGNORE:
        problems.append("Dust comfort mode must be static and noninteractive")
    shop.call("_message", "Another notice")
    if dust.visible or dust.get("effect_tween") != null:
        problems.append("New notice must clear previous stock dust")
    shop.call("_toggle_desk")
    shop.call("_refresh_ui")
    if int(dust.get("trigger_count")) != count + 2 or dust.visible:
        problems.append("Desk closing or refresh must not replay dust")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_collection_stars(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var vfx: Node = shop.get("ui_vfx") as Node
    var halo: Control = vfx.get("keepsake_accent") as Control
    if halo == null:
        problems.append("Collection stars require reusable halo slot")
        return
    var count: int = int(halo.get("star_count"))
    var children: int = halo.get_parent().get_child_count()
    var discovered: Array = shop.get("discovered_keepsakes")
    var stock: Array = shop.get("stock")
    shop.set("customer_budget", 999)
    shop.set("customer_agreed_price", -1)
    for threshold in [9, 18, 27]:
        discovered.clear()
        for i in range(threshold - 1):
            discovered.append(i)
        var item: int = threshold - 1
        shop.set("customer_target", item)
        stock[item] = 1
        shop.call("_complete_sale", false)
        if int(halo.get("star_count")) != count:
            problems.append("Declined sale must not emit collection milestone stars")
        shop.call("_complete_sale")
        count += 1
        if discovered.size() != threshold or int(halo.get("star_count")) != count or not bool(halo.get("star_active")) or not halo.is_visible_in_tree():
            problems.append("New paid discovery at %d must emit collection stars once" % threshold)
        stock[item] = 1
        shop.call("_complete_sale")
        if int(halo.get("star_count")) != count:
            problems.append("Repeat sale must not replay collection stars")
    var caption: Label = shop.get("memory_card_caption") as Label
    if halo.get_rect().intersects(caption.get_rect()) or halo.get_parent().get_child_count() != children:
        problems.append("Collection stars must remain in reusable frame outside story text")
    # Trigger a clean milestone again, then change settings mid-effect.
    discovered.clear()
    for i in range(8):
        discovered.append(i)
    shop.set("customer_target", 8)
    stock[8] = 1
    shop.call("_complete_sale")
    count += 1
    shop.set("high_contrast", true)
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    if not bool(halo.get("static_mode")) or not bool(halo.get("star_active")) or float(halo.get("progress")) != 0.0:
        problems.append("Collection stars must retain static equivalent in comfort mode")
    shop.call("_show_memory_card", 0, false)
    if bool(halo.get("star_active")) or halo.visible or halo.get("effect_tween") != null:
        problems.append("Replacing collection card must cancel stars")
    shop.call("_toggle_desk")
    shop.call("_toggle_desk")
    if halo.visible or int(halo.get("star_count")) != count:
        problems.append("Reopening desk must not replay collection stars")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_album_paper(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var vfx: Node = shop.get("ui_vfx") as Node
    var paper: Control = vfx.get("paper_accent") as Control
    if paper == null:
        problems.append("Album paper requires reusable control")
        return
    var discovered: Array = shop.get("discovered_keepsakes")
    discovered.clear()
    discovered.append(0)
    discovered.append(1)
    shop.set("last_keepsake_index", 0)
    var count: int = int(paper.get("trigger_count"))
    var cash_before: int = int(shop.get("cash"))
    var ledger: Control = shop.get("ledger_ui") as Control
    var children: int = ledger.get_child_count()
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    shop.call("_toggle_keepsake_album")
    if paper.visible or int(paper.get("trigger_count")) != count:
        problems.append("Opening album must not play paper")
    shop.call("_turn_keepsake_page", 1)
    if int(paper.get("trigger_count")) != count + 1 or not paper.is_visible_in_tree() or bool(paper.get("static_mode")):
        problems.append("Intentional turn to discovered story must play paper once")
    var picture: Control = shop.get("keepsake_album_picture") as Control
    var scroll: Control = shop.get("keepsake_album_scroll") as Control
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.set("high_contrast", enlarged)
        shop.set("reduced_motion", enlarged)
        shop.call("_apply_accessibility")
        if not Rect2(Vector2.ZERO, ledger.size).encloses(paper.get_rect()) or paper.get_rect().intersects(picture.get_rect()) or paper.get_rect().intersects(scroll.get_rect()):
            problems.append("Paper must stay outside illustration and story reading lane")
        for child in ledger.get_children():
            if child is Button and child.visible and paper.get_rect().intersects(child.get_rect()):
                problems.append("Paper must not overlap album navigation")
    if not bool(paper.get("static_mode")) or float(paper.get("progress")) != 0.0 or paper.mouse_filter != Control.MOUSE_FILTER_IGNORE:
        problems.append("Album paper comfort fallback must be static and noninteractive")
    shop.call("_turn_keepsake_page", 1)
    if paper.visible or int(paper.get("trigger_count")) != count + 1:
        problems.append("Locked story must not play paper")
    shop.call("_turn_keepsake_page", -1)
    if not paper.visible or int(paper.get("trigger_count")) != count + 2:
        problems.append("Returning deliberately to discovered story may play once")
    shop.call("_refresh_keepsake_album")
    if paper.visible or int(paper.get("trigger_count")) != count + 2:
        problems.append("Refresh must clear paper without replay")
    shop.call("_turn_keepsake_page", -1)
    shop.call("_close_ledger")
    if paper.visible or bool(paper.get("active")) or paper.get("effect_tween") != null:
        problems.append("Closing ledger must cancel paper")
    if int(shop.get("cash")) != cash_before or discovered.size() != 2 or ledger.get_child_count() != children:
        problems.append("Album animation must not mutate economy, discovery or allocate nodes")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_community_confetti(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var vfx: Node = shop.get("ui_vfx") as Node
    var confetti: Control = vfx.get("confetti_accent") as Control
    if confetti == null:
        problems.append("Community confetti requires one reusable slot")
        return
    var count: int = int(confetti.get("trigger_count"))
    var desk: Control = shop.get("desk_ui") as Control
    var finale: Control = shop.get("community_finale_ui") as Control
    var scenes: Array = shop.get_script().get_script_constant_map()["COMMUNITY_FINALE_SCENES"]
    var cash_before: int = int(shop.get("cash"))
    shop.call("_open_community_finale")
    if finale.visible or int(confetti.get("trigger_count")) != count:
        problems.append("Locked finale must not start or emit confetti")
    shop.set("day", 4)
    shop.set("total_sales", 8)
    shop.set("display_level", 1)
    shop.call("_open_community_finale")
    if not finale.visible:
        problems.append("Eligible community finale must open")
    shop.call("_close_community_finale")
    if bool(shop.get("community_finale_seen")) or int(confetti.get("trigger_count")) != count:
        problems.append("Abandoned finale must not count or celebrate completion")
    shop.call("_open_community_finale")
    for i in range(scenes.size() - 1):
        shop.call("_advance_community_finale")
        if int(confetti.get("trigger_count")) != count:
            problems.append("Intermediate chapter must not celebrate completion")
    shop.call("_advance_community_finale")
    if not bool(shop.get("community_finale_seen")) or finale.visible or not desk.visible or not confetti.is_visible_in_tree() or int(confetti.get("trigger_count")) != count + 1:
        problems.append("First real finale completion must return to trading with one confetti effect")
    var children: int = desk.get_child_count()
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.set("reduced_motion", enlarged)
        shop.set("high_contrast", enlarged)
        shop.call("_apply_accessibility")
        if not Rect2(Vector2.ZERO, desk.size).encloses(confetti.get_rect()):
            problems.append("Confetti must stay inside desk")
        for child in desk.get_children():
            if child != confetti and child is Control and child.visible and confetti.get_rect().intersects(child.get_rect()):
                problems.append("Confetti must remain outside visible desk content: %s" % child.name)
    if not bool(confetti.get("static_mode")) or float(confetti.get("progress")) != 0.0 or confetti.mouse_filter != Control.MOUSE_FILTER_IGNORE or confetti.focus_mode != Control.FOCUS_NONE:
        problems.append("Confetti comfort mode must be static and noninteractive")
    shop.call("_toggle_desk")
    if confetti.visible or bool(confetti.get("active")) or confetti.get("effect_tween") != null:
        problems.append("Closing desk must cancel confetti")
    shop.call("_open_community_finale")
    for i in range(scenes.size()):
        shop.call("_advance_community_finale")
    if int(confetti.get("trigger_count")) != count + 1 or confetti.visible:
        problems.append("Replaying finale must not celebrate again")
    if int(shop.get("cash")) != cash_before or desk.get_child_count() != children:
        problems.append("Confetti must not change economy or allocate extra controls")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_window_ambient_motes(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_soft: bool = bool(shop.get("soft_lighting"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.set("soft_lighting", false)
    shop.call("_apply_accessibility")
    var motes: MultiMeshInstance3D = shop.get("ambient_motes") as MultiMeshInstance3D
    if motes == null or motes.multimesh == null:
        problems.append("Ambient motes require a reusable world batch")
        return
    var world: Node3D = shop.get("world") as Node3D
    var count: int = world.get_child_count()
    var cash_before: int = int(shop.get("cash"))
    shop.call("_sync_ambient_particles", true)
    if not motes.visible or not motes.is_processing() or motes.multimesh.instance_count != 12:
        problems.append("Ambient motes must activate as exactly twelve instances during normal world play")
    # Headless has a dummy RenderingServer. Verify the exact CPU transforms
    # submitted to it; require real GPU-side readback in the Windows capture gate.
    var initial: Transform3D = motes.call("get_submitted_transform", 0)
    var steps: int = int(motes.get("step_count"))
    motes.call("_process", 0.02)
    if int(motes.get("step_count")) != steps:
        problems.append("Ambient updates must honor the 15Hz threshold")
    motes.call("_process", 0.08)
    var moved: Transform3D = motes.call("get_submitted_transform", 0)
    if int(motes.get("step_count")) != steps + 1 or moved.origin.is_equal_approx(initial.origin):
        problems.append("Active ambient motes must move at bounded update intervals")
    # Sample a full cycle of phase with the same production update function,
    # preserving the original spatial limits at every sampled position.
    for sample in range(61):
        motes.set("phase", TAU * float(sample) / 60.0)
        motes.call("_update_motes")
        for i in range(motes.multimesh.instance_count):
            var submitted: Transform3D = motes.call("get_submitted_transform", i)
            var pos: Vector3 = submitted.origin
            if absf(pos.x) < 3.8 or absf(pos.x) > 5.0 or pos.y < 1.5 or pos.y > 2.7 or pos.z < 6.8 or pos.z > 8.1:
                problems.append("Ambient mote escaped storefront window bounds")
            if DisplayServer.get_name() != "headless" and not motes.multimesh.get_instance_transform(i).is_equal_approx(submitted):
                problems.append("Real renderer disagrees with submitted ambient transform")
    shop.call("_sync_ambient_particles", false)
    steps = int(motes.get("step_count"))
    motes.call("_process", 1.0)
    if motes.visible or motes.is_processing() or int(motes.get("step_count")) != steps:
        problems.append("Unfocused ambient motes must be hidden and idle")
    shop.call("_sync_ambient_particles", true)
    shop.call("_toggle_desk")
    shop.call("_sync_ambient_particles", true)
    if motes.visible or motes.is_processing():
        problems.append("Desk must stop ambient motes")
    shop.call("_toggle_desk")
    for setting in ["reduced_motion", "high_contrast", "soft_lighting"]:
        shop.set(setting, true)
        shop.call("_apply_accessibility")
        shop.call("_sync_ambient_particles", true)
        if motes.visible or motes.is_processing():
            problems.append("Comfort option must disable decorative ambient motes: %s" % setting)
        shop.set(setting, false)
    shop.call("_sync_ambient_particles", true)
    if not motes.visible or not motes.is_processing() or world.get_child_count() != count or int(shop.get("cash")) != cash_before:
        problems.append("Ambient motes must resume without allocating nodes or changing economy")
    shop.set("tutorial_active", true)
    shop.call("_sync_ambient_particles", true)
    if motes.visible or motes.is_processing():
        problems.append("Tutorial must suppress ambient decorations")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.set("soft_lighting", old_soft)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_button_press_motion(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    shop.call("_toggle_desk")
    var next: Button = shop.get("desk_next_button") as Button
    var prev: Button = shop.get("desk_prev_button") as Button
    var vfx: Node = shop.get("ui_vfx") as Node
    var feedback: Control = vfx.get("press_accent") as Control
    if feedback == null:
        problems.append("Button motion requires a reusable overlay")
        return
    var count: int = int(feedback.get("trigger_count"))
    var target_rect: Rect2 = next.get_global_rect()
    var target_min: Vector2 = next.custom_minimum_size
    var focus_style: StyleBox = next.get_theme_stylebox("focus")
    next.grab_focus()
    next.button_down.emit()
    next.button_up.emit()
    if int(feedback.get("trigger_count")) != count:
        problems.append("Cancelled button press must not animate")
    next.pressed.emit()
    if int(shop.get("desk_page")) != 1 or int(feedback.get("trigger_count")) != count + 1 or not feedback.is_visible_in_tree():
        problems.append("Real next-page activation must execute once and animate once")
    if not feedback.get_global_rect().is_equal_approx(target_rect) or not next.get_global_rect().is_equal_approx(target_rect) or next.scale != Vector2.ONE or next.custom_minimum_size != target_min or next.get_theme_stylebox("focus") != focus_style:
        problems.append("Press motion must not alter button geometry or focus style")
    if feedback.mouse_filter != Control.MOUSE_FILTER_IGNORE or feedback.focus_mode != Control.FOCUS_NONE or bool(feedback.get("static_mode")):
        problems.append("Normal motion must be noninteractive")
    prev.pressed.emit()
    if int(shop.get("desk_page")) != 0 or int(feedback.get("trigger_count")) != count + 1 or feedback.visible:
        problems.append("Disabled destination must not leave an overlay")
    next.pressed.emit()
    count = int(feedback.get("trigger_count"))
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    if not bool(feedback.get("static_mode")) or float(feedback.get("progress")) != 0.0 or int(feedback.get("trigger_count")) != count:
        problems.append("Comfort switch must replace motion without replay")
    shop.call("_toggle_desk")
    shop.call("_sync_desk_hud")
    if feedback.visible or feedback.get("effect_tween") != null:
        problems.append("Closing menu must cancel button motion")
    shop.call("_toggle_desk")
    shop.call("_sync_desk_hud")
    if feedback.visible or int(feedback.get("trigger_count")) != count:
        problems.append("Reopening menu must not replay motion")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_readable_world_hud(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var old_font: int = int(shop.get("font_mode"))
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_gentle: bool = bool(shop.get("gentle_camera"))
    var old_guides: bool = bool(shop.get("picture_guides"))
    var old_controller: bool = bool(shop.get("tutorial_uses_controller"))
    var old_keys: Dictionary = (shop.get("alternate_keys") as Dictionary).duplicate()
    shop.set("alternate_keys",{})
    shop.set("tutorial_uses_controller",false)
    shop.set("picture_guides",true)
    shop.set("reduced_motion",true)
    shop.call("_assign_keyboard_key","interact",KEY_B)
    var panel: Control = shop.get("hud_bottom_panel") as Control
    var notice: Label = shop.get("hud_message") as Label
    var card: Control = shop.get("context_action_panel") as Control
    var action: Label = shop.get("context_action_key") as Label
    var detail: Label = shop.get("context_action_text") as Label
    var reticle: Label = shop.get("hud_crosshair") as Label
    var status: Label = shop.get("hud_status") as Label
    var cash_before: int = int(shop.get("cash"))
    var long_notice: String = "SAVE FAILED. Your current session is still active; check disk space or permissions.\nYour unsaved progress is still present.\nUse the notice history to review the complete message."
    for face in [0,1]:
        for enlarged in [false,true]:
            shop.set("font_mode",face)
            shop.set("large_text",enlarged)
            shop.set("high_contrast",enlarged)
            shop.set("gentle_camera",enlarged)
            shop.call("_apply_accessibility")
            shop.call("_refresh_ui")
            if not status.text.contains("CASH $%d" % cash_before) or not status.text.contains("SALES 0"):
                problems.append("HUD must name cash and sales explicitly")
            if reticle.get_theme_color("font_outline_color") != Color.BLACK or reticle.get_theme_constant("outline_size") < 4 or not reticle.get_rect().get_center().is_equal_approx(Vector2(640,360)):
                problems.append("Reticle must remain centered with a static contrasting outline")
            if not is_equal_approx((shop.get("camera") as Camera3D).fov,70.0 if enlarged else 74.0):
                problems.append("Existing gentle camera setting no longer controls field of view")
            shop.call("_message","Short notice")
            var short_height: float = panel.size.y
            shop.call("_message",long_notice)
            shop.call("_refresh_context_action_hint",-1,true)
            if notice.text != long_notice or notice.get_line_count() < 3 or panel.size.y <= short_height or not is_equal_approx(panel.get_rect().end.y,702.0):
                problems.append("Long notice must reflow upward, preserve all text, and anchor to the bottom")
            if notice.size.y + 0.01 < notice.get_combined_minimum_size().y or not Rect2(Vector2.ZERO,panel.size).encloses(notice.get_rect()):
                problems.append("World notice no longer fits in its panel")
            if not card.visible or not action.text.begins_with("B "):
                problems.append("Picture action prompt must show the configured keyboard key")
            # Stress the two wrapped rows independently of gameplay; the real
            # production prompt is restored immediately after measuring.
            action.text = "B   INTERACT WITH THE CURRENT SELECTED DISPLAY"
            detail.text = "Choose the visible display or use the shop desk to manage stocked goods and prices."
            shop.call("_layout_context_action")
            if action.get_rect().intersects(detail.get_rect()) or not Rect2(Vector2.ZERO,card.size).encloses(detail.get_rect()) or card.get_rect().intersects(panel.get_rect()) or card.position.y < 0:
                problems.append("Context rows or notice overlap after reflow")
            shop.call("_refresh_context_action_hint",-1,true)
            shop.call("_message","Short notice")
            if not is_equal_approx(panel.size.y,short_height):
                problems.append("World notice must return to short height")
    shop.call("_open_help")
    if reticle.visible:
        problems.append("Aiming glyph must be hidden during help")
    shop.call("_close_help")
    if not reticle.is_visible_in_tree():
        problems.append("Aiming glyph must return after help")
    if int(shop.get("cash")) != cash_before:
        problems.append("Readability changes must not alter business cash")
    shop.set("font_mode",old_font)
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.set("reduced_motion",old_motion)
    shop.set("gentle_camera",old_gentle)
    shop.set("picture_guides",old_guides)
    shop.set("tutorial_uses_controller",old_controller)
    shop.set("alternate_keys",old_keys)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_notice_slide(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var vfx: Node = shop.get("ui_vfx") as Node
    var marker: Control = vfx.get("notice_slide") as Control
    if marker == null:
        problems.append("Notice slide requires a reusable marker")
        return
    var count: int = int(marker.get("trigger_count"))
    var hud: Control = shop.get("hud_bottom_panel") as Control
    var label: Label = shop.get("hud_message") as Label
    # Measure the same content before playing its accent. A different notice
    # may legitimately reflow the panel, but animation must never move text.
    label.text = "A new world notice"
    shop.call("_layout_world_notice")
    var rect_before: Rect2 = label.get_rect()
    var cash_before: int = int(shop.get("cash"))
    var dust: Control = vfx.get("dust_accent") as Control
    shop.call("_message", "A new world notice")
    count += 1
    if int(marker.get("trigger_count")) != count or marker.get_parent() != hud or not marker.is_visible_in_tree() or bool(marker.get("static_mode")):
        problems.append("Fresh world notice must play once on world HUD")
    if label.text != "A new world notice" or label.get_rect() != rect_before or marker.get_rect().intersects(label.get_rect()) or (dust.get_parent() == hud and marker.get_rect().intersects(dust.get_rect())):
        problems.append("Notice marker must never move or overlap text or dust")
    shop.call("_message", "A new world notice")
    if int(marker.get("trigger_count")) != count:
        problems.append("Repeated notice must not restart animation")
    shop.call("_toggle_desk")
    shop.call("_sync_desk_hud")
    if marker.visible or marker.get("effect_tween") != null:
        problems.append("Changing notice surface must cancel without replay")
    var desk: Control = shop.get("desk_ui") as Control
    var desk_label: Label = shop.get("desk_notice_label") as Label
    shop.call("_message", "A fresh desk notice")
    count += 1
    if int(marker.get("trigger_count")) != count or marker.get_parent() != desk or not marker.is_visible_in_tree():
        problems.append("Fresh desk notice must use the same marker")
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.set("high_contrast", enlarged)
        shop.set("reduced_motion", enlarged)
        shop.call("_apply_accessibility")
        if not Rect2(Vector2.ZERO, desk.size).encloses(marker.get_rect()) or marker.get_rect().intersects(desk_label.get_rect()):
            problems.append("Notice marker must remain inside its reserved margin")
        for child in desk.get_children():
            if child != marker and child is Control and child.visible and marker.get_rect().intersects(child.get_rect()):
                problems.append("Notice marker overlaps visible desk content")
    if not bool(marker.get("static_mode")) or float(marker.get("progress")) != 0.0 or marker.mouse_filter != Control.MOUSE_FILTER_IGNORE or marker.focus_mode != Control.FOCUS_NONE or int(marker.get("trigger_count")) != count:
        problems.append("Comfort mode must keep a stationary noninteractive marker")
    shop.call("_open_ledger")
    shop.call("_message", "Notice during ledger")
    if marker.visible or marker.get("effect_tween") != null or int(marker.get("trigger_count")) != count:
        problems.append("Reading modal must suppress notice motion")
    shop.call("_close_ledger")
    shop.call("_sync_desk_hud")
    if marker.visible or int(marker.get("trigger_count")) != count or int(shop.get("cash")) != cash_before:
        problems.append("Returning to desk must not replay or change cash")
    shop.call("_message", "Fresh notice after ledger")
    count += 1
    shop.set("message_time", 0.0)
    shop.call("_sync_desk_hud")
    if marker.visible or int(marker.get("trigger_count")) != count:
        problems.append("Expired notice must cancel marker")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_album_fade(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var vfx: Node = shop.get("ui_vfx") as Node
    var fade: Control = vfx.get("album_fade") as Control
    if fade == null:
        problems.append("Album fade requires a reusable accent")
        return
    var paper: Control = vfx.get("paper_accent") as Control
    var ledger: Control = shop.get("ledger_ui") as Control
    var picture: Control = shop.get("keepsake_album_picture") as Control
    var scroll: Control = shop.get("keepsake_album_scroll") as Control
    var caption: Control = shop.get("keepsake_album_caption") as Control
    var discovered: Array = shop.get("discovered_keepsakes")
    discovered.clear()
    discovered.append(0)
    discovered.append(1)
    shop.set("last_keepsake_index", 0)
    var count: int = int(fade.get("trigger_count"))
    var children: int = ledger.get_child_count()
    var cash_before: int = int(shop.get("cash"))
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    if fade.visible or int(fade.get("trigger_count")) != count:
        problems.append("Opening ordinary ledger must not play album fade")
    shop.call("_toggle_keepsake_album")
    count += 1
    if not fade.is_visible_in_tree() or int(fade.get("trigger_count")) != count or bool(fade.get("static_mode")) or paper.visible:
        problems.append("Opening a discovered album story must play only fade once")
    var picture_rect: Rect2 = picture.get_rect()
    var scroll_rect: Rect2 = scroll.get_rect()
    var picture_color: Color = picture.modulate
    var caption_color: Color = caption.modulate
    fade.set("progress", 0.0)
    var initial_alpha: float = float(fade.call("album_fade_alpha"))
    fade.set("progress", 0.35)
    var peak_alpha: float = float(fade.call("album_fade_alpha"))
    fade.set("progress", 1.0)
    var final_alpha: float = float(fade.call("album_fade_alpha"))
    if not is_zero_approx(initial_alpha) or not is_equal_approx(peak_alpha, 0.82) or not is_zero_approx(final_alpha):
        problems.append("Album opacity envelope must rise and return to zero")
    if picture.get_rect() != picture_rect or scroll.get_rect() != scroll_rect or picture.modulate != picture_color or caption.modulate != caption_color:
        problems.append("Album fade must not change illustration or story opacity or geometry")
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.set("reduced_motion", enlarged)
        shop.set("high_contrast", enlarged)
        shop.call("_apply_accessibility")
        if not Rect2(Vector2.ZERO, ledger.size).encloses(fade.get_rect()) or fade.get_rect().intersects(picture.get_rect()) or fade.get_rect().intersects(scroll.get_rect()) or fade.get_rect().intersects(paper.get_rect()):
            problems.append("Fade must stay in its separate decoration lane")
        for child in ledger.get_children():
            if child is Button and child.visible and fade.get_rect().intersects(child.get_rect()):
                problems.append("Fade must not overlap navigation")
    if not bool(fade.get("static_mode")) or not is_equal_approx(float(fade.call("album_fade_alpha")), 1.0) or int(fade.get("trigger_count")) != count or fade.mouse_filter != Control.MOUSE_FILTER_IGNORE or fade.focus_mode != Control.FOCUS_NONE:
        problems.append("Comfort mode must replace fading without replay or input interference")
    shop.call("_turn_keepsake_page", 1)
    if fade.visible or fade.get("effect_tween") != null or int(fade.get("trigger_count")) != count or not paper.visible:
        problems.append("Page turn must cancel fade and retain paper feedback")
    shop.call("_refresh_keepsake_album")
    if fade.visible or int(fade.get("trigger_count")) != count:
        problems.append("Ordinary refresh must not replay fade")
    shop.call("_toggle_keepsake_album")
    shop.set("last_keepsake_index", 2)
    shop.call("_toggle_keepsake_album")
    if fade.visible or int(fade.get("trigger_count")) != count:
        problems.append("Undiscovered story must not play fade")
    shop.call("_toggle_keepsake_album")
    shop.set("last_keepsake_index", 0)
    shop.call("_toggle_keepsake_album")
    count += 1
    if not fade.visible or int(fade.get("trigger_count")) != count:
        problems.append("Deliberately reopening an unlocked album may play fade")
    shop.call("_close_ledger")
    if fade.visible or fade.get("effect_tween") != null or ledger.get_child_count() != children or int(shop.get("cash")) != cash_before or discovered.size() != 2:
        problems.append("Closing must cancel fade without allocating nodes or changing economy")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_motion_profiles(shop: Node, problems: Array[String]) -> void:
    # Exercise production Tweens with deterministic manually advanced time.
    # Expected timings and midpoint values are independent of the profile.
    var surface := Control.new()
    surface.size = Vector2(320, 200)
    # This isolated Control belongs to the already QA-initialized scene.
    shop.add_child(surface)
    var effect: Control = preload("res://scripts/ui_light_accent.gd").new() as Control
    effect.size = Vector2(100, 40)
    surface.add_child(effect)
    var fixtures: Array = [
        ["press", 0.12, 0.75, 0.24],
        ["notice_slide", 0.11, 0.875, 0.72],
        ["album_fade", 0.11, 0.35 * sqrt(0.5), 0.82],
        ["sweep", 0.425, 0.5, 1.40],
        ["halo", 0.425, 0.5, 1.40],
        ["burst", 0.425, 0.5, 1.40],
        ["border", 0.425, 0.5, 1.40],
        ["gold", 0.425, 0.5, 1.40],
        ["dust", 0.425, 0.5, 1.40],
        ["paper", 0.425, 0.5, 1.40],
        ["confetti", 0.425, 0.5, 1.40]
    ]
    effect.call("configure", "press")
    for fixture in fixtures:
        var name: String = str(fixture[0])
        var midpoint: float = float(fixture[1])
        var expected: float = float(fixture[2])
        var duration: float = float(fixture[3])
        effect.set("kind", name)
        effect.call("play", false)
        var motion: Tween = effect.get("effect_tween") as Tween
        if motion == null:
            problems.append("Motion profile must allocate one live Tween: " + name)
            continue
        motion.pause()
        motion.custom_step(midpoint)
        if absf(float(effect.get("progress")) - expected) > 0.015:
            problems.append("Motion profile midpoint changed: " + name)
        motion.custom_step(duration - midpoint - 0.015)
        if not bool(effect.get("active")):
            problems.append("Motion profile ended early: " + name)
        motion.custom_step(0.045)
        if bool(effect.get("active")) or effect.visible or effect.get("effect_tween") != null:
            problems.append("Motion profile must finish and release: " + name)
        effect.call("play", true)
        var still: Tween = effect.get("effect_tween") as Tween
        if still == null:
            problems.append("Static profile must provide a bounded hold: " + name)
            continue
        still.pause()
        still.custom_step(duration - 0.015)
        if not bool(effect.get("active")) or not is_zero_approx(float(effect.get("progress"))):
            problems.append("Static profile must hold without motion: " + name)
        still.custom_step(0.045)
        if effect.visible or effect.get("effect_tween") != null:
            problems.append("Static profile must finish: " + name)
    var marker := Control.new()
    surface.add_child(marker)
    var intro: Tween = marker.create_tween()
    preload("res://scripts/ui_motion_profile.gd").append_intro(intro, marker, Vector2(0, 6))
    intro.pause()
    intro.custom_step(0.09)
    if absf(marker.position.y - 6.0 * sqrt(0.5)) > 0.03:
        problems.append("Shared intro midpoint changed")
    intro.custom_step(0.12)
    if not marker.position.is_equal_approx(Vector2(0, 6)):
        problems.append("Shared intro must reach exact destination")
    surface.free()

func _check_stock_object_motion(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var visuals: Array = shop.get("product_visuals")
    var shelves: Array = shop.get("shelves")
    var slot: int = int(shop.call("_product_shelf", 0))
    var holder: Node3D = visuals[slot] as Node3D
    var shelf: Node3D = shelves[slot] as Node3D
    var shelf_transform: Transform3D = shelf.transform
    var stock: Array = shop.get("stock")
    var original_qty: int = int(stock[0])
    var original_count: int = holder.get_child_count()
    var count: int = int(shop.get("stock_motion_count"))
    shop.call("_buy_product", 0)
    var cash_after_buy: int = int(shop.get("cash"))
    shop.call("_stock_from_desk", 0)
    var target: Node3D = shop.get("stock_motion_target") as Node3D
    var motion: Tween = shop.get("stock_motion_tween") as Tween
    if target == null or motion == null or int(shop.get("stock_motion_count")) != count + 1:
        problems.append("World stock placement must animate its newly added merchandise")
    else:
        var home: Vector3 = shop.get("stock_motion_home")
        if target.get_parent() != holder or int(target.get_meta("stock_sku", -1)) != 0 or not target.position.is_equal_approx(home + Vector3(0, 0.025, 0)):
            problems.append("Stock motion must start at its bounded visual offset")
        motion.pause()
        motion.custom_step(0.09)
        var expected_y: float = home.y + 0.025 * (1.0 - sqrt(0.5))
        if absf(target.position.y - expected_y) > 0.001 or not is_equal_approx(target.position.x, home.x) or not is_equal_approx(target.position.z, home.z):
            problems.append("Stock motion must use the expected easing and fixed horizontal position")
        motion.custom_step(0.12)
        if not target.position.is_equal_approx(home) or shop.get("stock_motion_target") != null or shop.get("stock_motion_tween") != null:
            problems.append("Stock motion must return exactly home and release its Tween")
    if int(stock[0]) != original_qty + 1 or holder.get_child_count() != original_count + 1 or int(shop.get("cash")) != cash_after_buy or shelf.transform != shelf_transform:
        problems.append("Stock animation must preserve transaction and shelf geometry")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    target = shop.get("stock_motion_target") as Node3D
    if target == null:
        problems.append("Second successful world stock must animate")
    else:
        var home: Vector3 = shop.get("stock_motion_home")
        shop.call("_sync_stock_object_motion", false)
        if not target.position.is_equal_approx(home) or shop.get("stock_motion_tween") != null:
            problems.append("Unfocused stock motion must settle immediately")
    count = int(shop.get("stock_motion_count"))
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    if shop.get("stock_motion_target") != null or int(shop.get("stock_motion_count")) != count:
        problems.append("Reduced motion must retain static stocking")
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    shop.call("_toggle_desk")
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    if shop.get("stock_motion_target") != null or int(shop.get("stock_motion_count")) != count:
        problems.append("Desk stocking must not animate hidden world merchandise")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_microinteraction_priority(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_volume: float = float(shop.get("ui_volume"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.set("ui_volume", 0.0)
    shop.set("cash", 9999)
    shop.call("_apply_accessibility")
    shop.call("_toggle_desk")
    var manager: Node = shop.get("ui_vfx") as Node
    var press: Control = manager.get("press_accent") as Control
    var dust: Control = manager.get("dust_accent") as Control
    var notice: Control = manager.get("notice_slide") as Control
    var sweep: Control = manager.get("upgrade_accent") as Control
    var next: Button = shop.get("desk_next_button") as Button
    var prev: Button = shop.get("desk_prev_button") as Button
    var upgrade: Button = shop.get("desk_upgrade_button") as Button
    if press == null or dust == null or notice == null or sweep == null:
        problems.append("Microinteractions require existing reusable feedback slots")
        return
    var count: int = int(press.get("trigger_count"))
    var dust_count: int = int(dust.get("trigger_count"))
    var sweep_count: int = int(sweep.get("trigger_count"))
    var notice_count: int = int(notice.get("trigger_count"))
    # Actual product purchase and placement use their semantic feedback.
    var rows: Array = shop.get("desk_rows")
    var buy: Button = rows[0]["buy"] as Button
    var stock_button: Button = rows[0]["stock"] as Button
    var before_cash: int = int(shop.get("cash"))
    var before_stock: int = int((shop.get("stock") as Array)[0])
    buy.pressed.emit()
    if int(shop.get("carrying")) != 0 or int(shop.get("cash")) >= before_cash or int(notice.get("trigger_count")) <= notice_count or int(press.get("trigger_count")) != count or press.visible:
        problems.append("Purchase must retain readable semantic feedback without redundant button animation")
    stock_button.pressed.emit()
    if int(shop.get("carrying")) != -1 or int((shop.get("stock") as Array)[0]) != before_stock + 1 or int(dust.get("trigger_count")) != dust_count + 1 or int(press.get("trigger_count")) != count or press.visible:
        problems.append("Stock transaction must play dust without redundant button animation")
    var level: int = int(shop.get("display_level"))
    upgrade.pressed.emit()
    if int(shop.get("display_level")) != level + 1 or int(sweep.get("trigger_count")) != sweep_count + 1 or int(press.get("trigger_count")) != count or press.visible:
        problems.append("Upgrade must play its achievement feedback without redundant press")
    # A previously active semantic effect does not block an unrelated action.
    next.pressed.emit()
    count += 1
    if int(shop.get("desk_page")) != 1 or int(press.get("trigger_count")) != count or not press.visible:
        problems.append("Prior active upgrade effect must not suppress independent navigation")
    # Simulate a blocked action through the same real activation wrapper.
    # Use the existing button as a stable visible target, not a new fixture.
    shop.call("_activate_ui_button", func(): shop.call("_request_ui_cue", "error"), next)
    if int(press.get("trigger_count")) != count or press.visible:
        problems.append("Error outcome must cancel generic motion even when audio muted")
    shop.call("_activate_ui_button", func(): shop.call("_request_ui_cue", "notification"), next)
    if int(press.get("trigger_count")) != count or press.visible:
        problems.append("Blocked notification outcome must not imply success")
    shop.call("_toggle_desk")
    shop.call("_sync_desk_hud")
    if press.visible or dust.visible or notice.visible:
        problems.append("Changing surface must clear transient microinteraction feedback")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.set("ui_volume", old_volume)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_report_transition(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.set("large_text", false)
    shop.call("_apply_accessibility")
    var manager: Node = shop.get("ui_vfx") as Node
    var reveal: Control = manager.get("report_reveal") as Control
    var report: Control = shop.get("report_ui") as Control
    var proceed: Button = shop.get("report_continue") as Button
    if reveal == null:
        problems.append("Report transition requires one reusable accent")
        return
    var count: int = int(reveal.get("trigger_count"))
    var children: int = report.get_child_count()
    var day_before: int = int(shop.get("day"))
    var history: Array = shop.get("daily_history")
    var history_before: int = history.size()
    shop.call("_finish_day")
    if not report.is_visible_in_tree() or not reveal.is_visible_in_tree() or int(reveal.get("trigger_count")) != count + 1 or not proceed.is_visible_in_tree() or proceed.disabled:
        problems.append("Committed report must be readable and actionable immediately during reveal")
    var cash_closed: int = int(shop.get("cash"))
    var content: Label = shop.get("report_text") as Label
    var content_text: String = content.text
    var content_color: Color = content.modulate
    var motion: Tween = reveal.get("effect_tween") as Tween
    if motion == null:
        problems.append("Report reveal must have a bounded Tween")
    else:
        motion.pause()
        motion.custom_step(0.16)
        if absf(float(reveal.get("progress")) - 0.875) > 0.015:
            problems.append("Report reveal must use cubic easing")
    shop.call("_finish_day")
    if int(reveal.get("trigger_count")) != count + 1 or history.size() != history_before + 1 or int(shop.get("cash")) != cash_closed or content.text != content_text:
        problems.append("Duplicate day closure must not replay reveal or duplicate ledger or reward")
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.set("high_contrast", enlarged)
        shop.set("reduced_motion", enlarged)
        shop.call("_apply_accessibility")
        if not Rect2(Vector2.ZERO, report.size).encloses(reveal.get_rect()):
            problems.append("Report transition escaped its panel")
        var icon_count: int = 0
        for child in report.get_children():
            if child is TextureRect:
                icon_count += 1
                if not child.size.is_equal_approx(Vector2(39, 39)):
                    problems.append("Report pictogram must retain exact 39px size: %s %s" % [child.name, child.get_rect()])
            if child != reveal and child is Control and child.visible and reveal.get_rect().intersects(child.get_rect()):
                problems.append("Report transition overlaps readable content: %s %s (large=%s)" % [child.name, child.get_rect(), enlarged])
        if icon_count != 3:
            problems.append("Report must retain its three pictograms")
        if reveal.position.y < proceed.position.y + proceed.size.y + 8.0:
            problems.append("Report reveal must remain below the Continue button")
    if not bool(reveal.get("static_mode")) or not is_zero_approx(float(reveal.get("progress"))) or int(reveal.get("trigger_count")) != count + 1 or content.modulate != content_color or proceed.scale != Vector2.ONE or reveal.mouse_filter != Control.MOUSE_FILTER_IGNORE or reveal.focus_mode != Control.FOCUS_NONE:
        problems.append("Report comfort transition must not animate or capture input")
    proceed.pressed.emit()
    if report.visible or reveal.visible or reveal.get("effect_tween") != null or int(shop.get("day")) != day_before + 1 or history.size() != history_before + 1:
        problems.append("Continue must advance exactly once and cancel report reveal")
    shop.call("_finish_day")
    if int(reveal.get("trigger_count")) != count + 2 or not reveal.visible:
        problems.append("Next committed day may replay once")
    shop.call("_show_report_save_failure")
    if reveal.visible or reveal.get("effect_tween") != null or proceed.text != "RETRY SAVE":
        problems.append("Save failure must clear celebratory report transition")
    if report.get_child_count() != children:
        problems.append("Report transition must reuse its original slot")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_shelf_price_rails(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var shelves: Array = shop.get("shelves")
    var tags: Array = shop.get("price_tags")
    if shelves.size() != 9 or tags.size() != 9:
        problems.append("Price rails require all nine existing shelf groups")
        return
    for i in range(shelves.size()):
        var shelf: Node3D = shelves[i] as Node3D
        var tag: Label3D = tags[i] as Label3D
        var rail: Node3D = shelf.get_node_or_null("ShelfPriceRail") as Node3D
        if rail == null or tag == null:
            problems.append("Shelf must have its own price rail and label: %d" % i)
            continue
        var mesh_instance: MeshInstance3D = rail.get_child(0) as MeshInstance3D
        var mesh: BoxMesh = mesh_instance.mesh as BoxMesh if mesh_instance != null else null
        if mesh == null:
            problems.append("Price rail backing must be a visual box")
            continue
        var rail_front: float = rail.position.z + mesh.size.z * 0.5
        if not is_equal_approx(rail.position.z - mesh.size.z * 0.5, 0.97) or tag.position.z < rail_front + 0.02 or not is_equal_approx(tag.position.y, rail.position.y) or tag.get_parent() != shelf or tag.no_depth_test or rail is CollisionObject3D:
            problems.append("Price tag must face the aisle ahead of the existing middle board: %d" % i)
        if tag.visible or not tag.text.is_empty():
            problems.append("Empty shelf must not display a price")
        if rail.get_child_count() != 1 or mesh.size.x > 1.91 or tag.font_size != 26 or not is_equal_approx(tag.pixel_size, 0.004):
            problems.append("Price rail must stay bounded and visual-only")
    var stock: Array = shop.get("stock")
    var prices: Array = shop.get("prices")
    shop.set("cash", 9999)
    shop.call("_buy_product", 0)
    shop.call("_stock_from_desk", 0)
    var first: Label3D = tags[0] as Label3D
    var initial_transform: Transform3D = first.transform
    var before_price: int = int(prices[0])
    var first_id: int = first.get_instance_id()
    if not first.visible or not first.text.contains("$%d" % before_price):
        problems.append("Stocked rail must show the actual selling price")
    shop.call("_change_price", 0, 1)
    if first.get_instance_id() != first_id or first.transform != initial_transform or not first.text.contains("$%d" % int(prices[0])) or int(prices[0]) != before_price + 1 or int(stock[0]) != 1:
        problems.append("Repricing must update text without moving label or modifying stock")
    shop.call("_new_game")

func _check_ledger_bookmark_transition(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.set("large_text", false)
    shop.call("_apply_accessibility")
    var manager: Node = shop.get("ui_vfx") as Node
    var bookmark: Control = manager.get("ledger_bookmark") as Control
    var ledger: Control = shop.get("ledger_ui") as Control
    var summary: Label = shop.get("ledger_text") as Label
    var desk: Control = shop.get("desk_ui") as Control
    if bookmark == null:
        problems.append("Ledger transition needs one reusable bookmark")
        return
    var count: int = int(bookmark.get("trigger_count"))
    var children: int = ledger.get_child_count()
    var cash_before: int = int(shop.get("cash"))
    var day_before: int = int(shop.get("day"))
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    if not ledger.is_visible_in_tree() or desk.visible or not bookmark.is_visible_in_tree() or int(bookmark.get("trigger_count")) != count + 1 or not summary.visible:
        problems.append("Ledger must immediately show its content with one transition")
    var content_rect: Rect2 = summary.get_rect()
    var content_text: String = summary.text
    var content_color: Color = summary.modulate
    var anim: Tween = bookmark.get("effect_tween") as Tween
    if anim == null:
        problems.append("Ledger transition requires bounded motion")
    else:
        anim.pause()
        anim.custom_step(0.13)
        if absf(float(bookmark.get("progress")) - 0.875) > 0.015:
            problems.append("Ledger bookmark cubic midpoint changed")
    shop.call("_refresh_ledger")
    if int(bookmark.get("trigger_count")) != count + 1 or summary.get_rect() != content_rect or summary.text != content_text or summary.modulate != content_color:
        problems.append("Ledger refresh must not replay or alter readable geometry")
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.set("high_contrast", enlarged)
        shop.set("reduced_motion", enlarged)
        shop.call("_apply_accessibility")
        if not Rect2(Vector2.ZERO, ledger.size).encloses(bookmark.get_rect()):
            problems.append("Bookmark must remain within ledger")
        for child in ledger.get_children():
            if child != bookmark and child is Control and child.visible and bookmark.get_rect().intersects(child.get_rect()):
                problems.append("Bookmark overlaps ledger child: %s" % child.name)
    if not bool(bookmark.get("static_mode")) or not is_zero_approx(float(bookmark.get("progress"))) or bookmark.mouse_filter != Control.MOUSE_FILTER_IGNORE or bookmark.focus_mode != Control.FOCUS_NONE:
        problems.append("Comfort bookmark must be stationary and noninteractive")
    shop.call("_toggle_notice_history")
    if bookmark.visible or bookmark.get("effect_tween") != null:
        problems.append("Notice tab must cancel prior entry transition")
    shop.call("_toggle_notice_history")
    if int(bookmark.get("trigger_count")) != count + 1:
        problems.append("Returning from a tab must not replay entry")
    shop.call("_close_ledger")
    shop.call("_open_ledger")
    if int(bookmark.get("trigger_count")) != count + 2 or not bookmark.visible or ledger.get_child_count() != children:
        problems.append("Explicit re-entry must reuse the same bookmark once")
    shop.call("_open_ledger")
    if int(bookmark.get("trigger_count")) != count + 2 or bookmark.visible:
        problems.append("Duplicate open must not replay entry")
    shop.call("_close_ledger")
    if ledger.visible or not desk.visible or bookmark.visible or bookmark.get("effect_tween") != null or int(shop.get("cash")) != cash_before or int(shop.get("day")) != day_before:
        problems.append("Closing ledger must immediately return to desk without economy change")
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_shop_opening_transition(shop: Node, problems: Array[String]) -> void:
    var manager: Node = shop.get("ui_vfx") as Node
    var opening: Control = manager.get("shop_opening") as Control
    if opening == null:
        problems.append("Shop opening requires one reusable HUD accent")
        return
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_large: bool = bool(shop.get("large_text"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.set("large_text", false)
    shop.call("_apply_accessibility")
    var count: int = int(opening.get("trigger_count"))
    shop.call("_new_game")
    if not opening.is_visible_in_tree() or int(opening.get("trigger_count")) != count + 1 or not bool(shop.get("playing")):
        problems.append("Successfully saved new shop must play opening once")
    count += 1
    var status: Label = shop.get("hud_status") as Label
    var credit: Label = shop.get("hud_credit") as Label
    var top: Control = status.get_parent() as Control
    var original_text: String = status.text
    var original_color: Color = status.modulate
    var motion: Tween = opening.get("effect_tween") as Tween
    if motion == null:
        problems.append("Opening needs a bounded Tween")
    else:
        motion.pause()
        motion.custom_step(0.14)
        if absf(float(opening.get("progress")) - sqrt(0.5)) > 0.015:
            problems.append("Opening must use sine ease-out")
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.set("high_contrast", enlarged)
        shop.set("reduced_motion", enlarged)
        shop.call("_apply_accessibility")
        if not Rect2(Vector2.ZERO, top.size).encloses(opening.get_rect()) or opening.get_rect().intersects(status.get_rect()) or opening.get_rect().intersects(credit.get_rect()):
            problems.append("Opening must remain outside HUD text even at large size")
        var goal: Control = manager.get("goal_accent") as Control
        if opening.get_rect().intersects(goal.get_rect()):
            problems.append("Opening must not overlap goal feedback")
    if not bool(opening.get("static_mode")) or not is_zero_approx(float(opening.get("progress"))) or opening.mouse_filter != Control.MOUSE_FILTER_IGNORE or opening.focus_mode != Control.FOCUS_NONE or status.text != original_text or status.modulate != original_color or int(opening.get("trigger_count")) != count:
        problems.append("Opening comfort mode must not alter content or replay")
    shop.set("tutorial_active", false)
    shop.call("_toggle_desk")
    if opening.visible or opening.get("effect_tween") != null:
        problems.append("Entering desk must cancel world opening")
    shop.call("_toggle_desk")
    shop.call("_refresh_ui")
    if opening.visible or int(opening.get("trigger_count")) != count:
        problems.append("Returning to shop must not replay opening")
    shop.call("_finish_day")
    var closed_day: int = int(shop.get("day"))
    var closed_cash: int = int(shop.get("cash"))
    var history: Array = shop.get("daily_history")
    var history_count: int = history.size()
    shop.set("qa_force_save_failure", true)
    shop.call("_close_report")
    if opening.visible or int(opening.get("trigger_count")) != count or not (shop.get("report_ui") as Control).visible:
        problems.append("Failed next-day save must not show successful opening")
    shop.set("qa_force_save_failure", false)
    shop.call("_close_report")
    count += 1
    if not opening.visible or int(opening.get("trigger_count")) != count or int(shop.get("day")) != closed_day + 1 or int(shop.get("cash")) != closed_cash or history.size() != history_count:
        problems.append("Successful retry must reopen once without duplicate ledger or cash")
    shop.call("_close_report")
    if int(opening.get("trigger_count")) != count:
        problems.append("Duplicate report close must not replay opening")
    shop.set("qa_force_save_failure", true)
    shop.call("_new_game")
    if opening.visible or int(opening.get("trigger_count")) != count:
        problems.append("Failed new-game save must not show successful opening")
    shop.set("qa_force_save_failure", false)
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.set("large_text", old_large)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_fixed_retail_board_batches(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var boards: Array=shop.get("shelf_wood_meshes")
    var batches: Array=shop.get("retail_fixed_board_batches")
    var shelves: Array=shop.get("shelves")
    var included: Dictionary={}
    var slots: Dictionary={}
    if batches.size()!=5:
        problems.append("DEV 135 expected five fixed fixture batches")
    for node in batches:
        var batch: MultiMeshInstance3D=node as MultiMeshInstance3D
        var slot: int=int(batch.get_meta("retail_finish_slot",-1))
        var sources: Array=batch.get_meta("retail_board_sources",[])
        var submitted: Array=batch.get_meta("retail_board_transforms",[])
        if slot<0 or slot>=shelves.size() or slots.has(slot) or batch.get_parent()!=shelves[slot] or str(shelves[slot].get_meta("fixture_profile",""))=="open_display":
            problems.append("DEV 135 batch crossed fixture or adjustable display")
            continue
        slots[slot]=true
        if batch.multimesh==null or sources.size()!=submitted.size() or sources.size()!=batch.multimesh.instance_count or sources.size()<2:
            problems.append("DEV 135 invalid instance contract")
            continue
        for i in range(sources.size()):
            var visual: MeshInstance3D=sources[i]
            var pose: Transform3D=submitted[i]
            if not boards.has(visual) or included.has(visual.get_instance_id()) or visual.mesh!=batch.multimesh.mesh or visual.material_override!=batch.material_override:
                problems.append("DEV 135 duplicated or incompatible board")
            included[visual.get_instance_id()]=true
            if not visual.global_transform.is_equal_approx(batch.global_transform*pose):
                problems.append("DEV 135 board transform mismatch")
            if DisplayServer.get_name()!="headless" and not pose.is_equal_approx(batch.multimesh.get_instance_transform(i)):
                problems.append("DEV 135 renderer readback mismatch")
    if included.size()!=12 or boards.size()!=27:
        problems.append("DEV 135 expected twelve fixed boards and fifteen independent boards")
    var before: Dictionary=shop.call("_build_save_payload")
    for enabled in [false,true]:
        shop.call("_set_retail_fixed_board_batching",enabled)
        for node in batches:
            if (node as MultiMeshInstance3D).visible!=enabled:
                problems.append("DEV 135 batch visibility mismatch")
        for node in boards:
            var visual: MeshInstance3D=node as MeshInstance3D
            if visual.visible!=(not enabled or not included.has(visual.get_instance_id())):
                problems.append("DEV 135 source visibility mismatch")
        if before!=shop.call("_build_save_payload"):
            problems.append("DEV 135 visibility changed saved state")
    var old_contrast: bool=bool(shop.get("high_contrast"))
    var local_finishes: Array=shop.get("retail_local_finishes")
    var old_local: int=int(local_finishes[0])
    local_finishes[0]=1
    for contrast in [false,true,false]:
        shop.set("high_contrast",contrast)
        shop.call("_sync_shelf_wood_material")
        for node in batches:
            var batch: MultiMeshInstance3D=node
            var slot: int=int(batch.get_meta("retail_finish_slot",-1))
            if batch.material_override!=shop.call("_shelf_wood_finish_for_slot",slot):
                problems.append("DEV 135 independent finish or contrast fallback mismatch")
            for source in batch.get_meta("retail_board_sources",[]):
                if (source as MeshInstance3D).material_override!=batch.material_override:
                    problems.append("DEV 135 reference material mismatch")
    local_finishes[0]=old_local
    shop.set("high_contrast",old_contrast)
    shop.call("_sync_shelf_wood_material")
    if before!=shop.call("_build_save_payload"):
        problems.append("DEV 135 temporary finish test changed saved state")
    print("DEV 135 RETAIL BATCH QA: fixed_boards=",included.size()," batches=",batches.size()," independent=",boards.size()-included.size())

func _check_shelf_wood_shader(shop: Node, problems: Array[String]) -> void:
    _check_fixed_retail_board_batches(shop, problems)
    shop.call("_new_game")
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var boards: Array = shop.get("shelf_wood_meshes")
    var material: ShaderMaterial = shop.get("shelf_wood_material") as ShaderMaterial
    var plain: StandardMaterial3D = shop.get("shelf_wood_plain") as StandardMaterial3D
    if boards.size() != 27 or material == null or plain == null or material.shader == null:
        problems.append("Wood shader must reuse the original 27 board meshes and two shared resources")
        return
    var transforms: Array[Transform3D] = []
    var ids: Array[int] = []
    for board in boards:
        var mesh: MeshInstance3D = board as MeshInstance3D
        transforms.append(mesh.global_transform)
        ids.append(mesh.get_instance_id())
        if mesh.material_override != material or not (mesh.mesh is BoxMesh):
            problems.append("Normal mode must share the single static board shader")
    if not is_equal_approx(float(material.get_shader_parameter("grain_strength")), 0.09):
        problems.append("Board grain must stay bounded")
    for contrast in [true, false, true, false]:
        shop.set("high_contrast", contrast)
        shop.call("_apply_accessibility")
        var expected: Material = plain if contrast else material
        for i in range(boards.size()):
            var board: MeshInstance3D = boards[i] as MeshInstance3D
            if board.material_override != expected or board.get_instance_id() != ids[i] or board.global_transform != transforms[i]:
                problems.append("Contrast fallback must preserve board identity and transform")
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_storefront_glass_shader(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_event: String = str(shop.get("day_event_id"))
    var old_soft: bool = bool(shop.get("soft_lighting"))
    var panes: Array = shop.get("storefront_window_meshes")
    var fallbacks: Array = shop.get("weather_window_materials")
    var glass: ShaderMaterial = shop.get("storefront_glass_material") as ShaderMaterial
    if panes.size() != 2 or fallbacks.size() != 2 or glass == null or glass.shader == null:
        problems.append("Glass must reuse two storefront panes and the existing fallbacks")
        return
    if not is_equal_approx(float(glass.get_shader_parameter("fresnel_strength")),0.05) or not is_equal_approx(float(glass.get_shader_parameter("glass_roughness")),0.16) or not is_equal_approx(float(glass.get_shader_parameter("alpha_limit")),0.42) or bool(glass.get_shader_parameter("side_pane")) or glass.get_shader_parameter("pane_half_extent")!=Vector2(0.65,1.45):
        problems.append("Storefront Fresnel profile mismatch")
    var identities: Array[int] = []
    var transforms: Array[Transform3D] = []
    for pane in panes:
        identities.append(pane.get_instance_id())
        transforms.append(pane.global_transform)
    for weather in ["", "rain", ""]:
        shop.set("day_event_id", weather)
        var tint := Color(0.47, 0.62, 0.69, 0.34) if weather == "rain" else Color(0.55, 0.79, 0.79, 0.24)
        for contrast in [false, true, false]:
            shop.set("high_contrast", contrast)
            shop.call("_apply_accessibility")
            if not (glass.get_shader_parameter("pane_tint") as Color).is_equal_approx(tint) or not is_equal_approx(float(glass.get_shader_parameter("edge_strength")), 0.06):
                problems.append("Shared glass tint must follow existing day weather")
            for i in range(panes.size()):
                var pane: MeshInstance3D = panes[i] as MeshInstance3D
                var fallback: StandardMaterial3D = fallbacks[i] as StandardMaterial3D
                var expected: Material = fallback if contrast else glass
                if pane.material_override != expected or pane.global_transform != transforms[i] or pane.get_instance_id() != identities[i] or not fallback.albedo_color.is_equal_approx(tint) or fallback.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
                    problems.append("Glass mode switch must preserve weather, pane geometry and identity")
    # Independent profiles share code, not weather or comfort parameters.
    var case_glass: ShaderMaterial = shop.get("collectible_glass_material")
    var previous_save: Dictionary = shop.call("_build_save_payload")
    for weather in ["", "rain"]:
        shop.set("day_event_id", weather)
        for soft in [false,true]:
            shop.set("soft_lighting",soft)
            for contrast in [false,true]:
                shop.set("high_contrast",contrast)
                shop.call("_apply_accessibility")
                var factor: float = 0.0 if contrast else (0.60 if soft else 1.0)
                var expected_strength: float = (0.035 if weather=="rain" else 0.06)*factor
                if not is_equal_approx(float(glass.get_shader_parameter("reflection_strength")),expected_strength):
                    problems.append("Storefront reflection profile mismatch")
                if not (glass.get_shader_parameter("reflection_tint") as Color).is_equal_approx(Color("d4e3e9") if weather=="rain" else Color("f5e8d1")):
                    problems.append("Storefront reflection weather color mismatch")
                if case_glass==null or not is_equal_approx(float(case_glass.get_shader_parameter("reflection_strength")),0.035*factor) or not (case_glass.get_shader_parameter("reflection_tint") as Color).is_equal_approx(Color("f5e8d1")):
                    problems.append("Indoor reflection profile mismatch")
                if not is_equal_approx(float(glass.get_shader_parameter("alpha_limit")),0.42):
                    problems.append("Reflection must preserve storefront opacity limit")
    shop.set("day_event_id", previous_save.get("day_event_id",old_event))
    shop.set("soft_lighting",old_soft)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    if previous_save!=shop.call("_build_save_payload"):
        problems.append("Glass reflection changed saved business state")
    print("MAT-07 GLASS REFLECTION QA: eight weather and comfort combinations, independent profiles and unchanged opacity")
    shop.set("day_event_id", old_event)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_storefront_metal_shader(shop: Node, problems: Array[String]) -> void:
    var meshes: Array = shop.get("storefront_metal_meshes")
    var metal: ShaderMaterial = shop.get("storefront_metal_material") as ShaderMaterial
    var plain: StandardMaterial3D = shop.get("storefront_metal_plain") as StandardMaterial3D
    if meshes.size() != 2 or metal == null or metal.shader == null or plain == null:
        problems.append("Metal must reuse two storefront mullions with shared materials")
        return
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var identities: Array[int] = []
    var transforms: Array[Transform3D] = []
    for mesh in meshes:
        identities.append(mesh.get_instance_id())
        transforms.append(mesh.global_transform)
    for contrast in [false, true, false]:
        for reduced in [false, true]:
            shop.set("high_contrast", contrast)
            shop.set("reduced_motion", reduced)
            shop.call("_apply_accessibility")
            var expected: Material = plain if contrast else metal
            for i in range(meshes.size()):
                var mesh: MeshInstance3D = meshes[i] as MeshInstance3D
                if mesh.material_override != expected or mesh.get_instance_id() != identities[i] or mesh.global_transform != transforms[i] or mesh.get_parent().name != "Mullion":
                    problems.append("Metal comfort switch must preserve original mullion geometry and identity")
    if not plain.albedo_color.is_equal_approx(Color("bea16e")) or not is_equal_approx(plain.roughness, 0.78) or not is_zero_approx(plain.metallic):
        problems.append("Metal fallback must preserve original opaque trim material")
    shop.set("high_contrast", old_contrast)
    shop.set("reduced_motion", old_motion)
    shop.call("_apply_accessibility")

# The imported garment rack is a sample fixture, never a second inventory.
# Actual imported mesh contact, clearance and capacity across every SKU.
# Glass panels and display stock are independent of accessibility mode.
func _check_collectibles_case(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var original_contrast: bool = bool(shop.get("high_contrast"))
    var shelves: Array = shop.get("shelves")
    var holder: Node3D = (shop.get("product_visuals") as Array)[1]
    var panes: Array = shop.get("collectible_glass_meshes")
    if str(shelves[1].get_meta("fixture_profile","")) != "collectibles_case" or panes.size() != 4:
        problems.append("Collectible case missing its four glass side panes")
        return
    var case_glass: ShaderMaterial = shop.get("collectible_glass_material") as ShaderMaterial
    var storefront_glass: ShaderMaterial = shop.get("storefront_glass_material") as ShaderMaterial
    if case_glass==null or storefront_glass==null or case_glass==storefront_glass or case_glass.shader!=storefront_glass.shader:
        problems.append("Case must share shader code but preserve its independent glass profile")
    elif not bool(case_glass.get_shader_parameter("side_pane")) or case_glass.get_shader_parameter("pane_half_extent")!=Vector2(0.50,0.31) or not is_equal_approx(float(case_glass.get_shader_parameter("fresnel_strength")),0.04) or not is_equal_approx(float(case_glass.get_shader_parameter("glass_roughness")),0.32) or not is_equal_approx(float(case_glass.get_shader_parameter("alpha_limit")),0.30):
        problems.append("Case Fresnel profile mismatch")
    var stock: Array = shop.get("stock")
    for sku in [1,10,19]:
        stock[sku] = 2
    shop.call("_refresh_shelf",1)
    var before: Dictionary = shop.call("_build_save_payload")
    var ids: Array[int] = []
    for pane in panes:
        ids.append(pane.get_instance_id())
        if pane.get_parent() is CollisionObject3D or pane.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
            problems.append("Case glazing must be visual-only and shadow-free")
    for contrast in [false,true,false]:
        shop.set("high_contrast",contrast)
        shop.call("_apply_accessibility")
        for i in range(panes.size()):
            var pane: MeshInstance3D = panes[i]
            if pane.visible == contrast or pane.get_instance_id() != ids[i] or pane.material_override!=case_glass:
                problems.append("Collectible case glass failed comfort toggle or resource reuse")
        if holder.get_child_count() != 6 or int(shop.call("_shelf_inventory_count",1)) != 6:
            problems.append("Collectible case changed shared stock capacity")
    shop.set("high_contrast",original_contrast)
    shop.call("_apply_accessibility")
    if before != shop.call("_build_save_payload"):
        problems.append("Collectible case changed saved business state")
    stock[19] = 0
    shop.call("_refresh_shelf",19)
    if holder.get_child_count() != 4 or int(shop.call("_shelf_inventory_count",1)) != 4:
        problems.append("Collectible case failed removal of sold merchandise")
    shop.call("_new_game")
    print("COLLECTIBLES CASE QA: four reused panes, three actual SKUs, six stock slots, comfort and removal checked")

# Floor samples reference real SKU counts; no second inventory.
# Paid reserve inventory is never counted as stock available to shoppers.
# Real scene geometry, deterministic reserve counts and physical entry.
# Bulk-lot models are representative, not independently purchasable stock.
# Verify the imported carton, genuine paid-item transfer and shutter inspection.
func _check_packing_preparation(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var bench: StaticBody3D = shop.get("backroom_receiving")
    var carton: MeshInstance3D = shop.get("packing_supply_carton")
    var status: Label3D = shop.get("packing_status_sign")
    var tapes: Array = shop.get("packing_tape_meshes")
    var paper: ShaderMaterial = shop.get("packing_paper")
    var tape: StandardMaterial3D = shop.get("packing_tape")
    if carton==null or status==null or paper==null or tape==null or tapes.size()!=50:
        problems.append("Packing supplies or shared tape missing")
        return
    if not status.text.contains("NOT STOCK") or int(shop.call("_backroom_total"))!=0:
        problems.append("Packing supplies falsely represented paid stock")
    if paper.shader.resource_path!="res://scripts/reserve_paper.gdshader" or not is_equal_approx(float(paper.get_shader_parameter("fibre_strength")),0.025) or not is_equal_approx(tape.roughness,0.44) or not is_equal_approx(tape.metallic,0.0):
        problems.append("Packing paper or dielectric tape material mismatch")
    var bounds: AABB = shop.call("_preview_mesh_bounds",carton.get_parent(),carton.get_parent().transform)
    if bounds.position.y<0.283 or bounds.end.y>0.55 or bounds.position.x< -0.65 or bounds.end.x>0.65 or bounds.position.z< -0.30 or bounds.end.z>0.30:
        problems.append("Packing supplies exceeded lower shelf envelope")
    var before: Dictionary = shop.call("_build_save_payload")
    var original_contrast: bool = bool(shop.get("high_contrast"))
    var ids: Array[int] = []
    for mesh in tapes:
        ids.append(mesh.get_instance_id())
    for contrast in [false,true,false]:
        shop.set("high_contrast",contrast)
        shop.call("_sync_reserve_paper_materials")
        if carton.material_override!=(shop.get("packing_paper_plain") if contrast else paper):
            problems.append("Packing carton contrast material mismatch")
        for i in range(tapes.size()):
            if tapes[i].get_instance_id()!=ids[i] or tapes[i].material_override!=(shop.get("packing_tape_plain") if contrast else tape):
                problems.append("Packing tape resource reuse or contrast mismatch")
    shop.set("high_contrast",original_contrast)
    shop.call("_sync_reserve_paper_materials")
    if before!=shop.call("_build_save_payload"):
        problems.append("Packing material changed saved data")
    var reserve: Array = shop.get("backroom_stock")
    for sku in range(27):
        var expected: bool = not sku in [0,1,7,9,10,15,16,17,18,19,20,23,24,25,26]
        if bool(shop.call("_uses_reserve_carton",sku))!=expected:
            problems.append("Packing classification mismatch: %d" % sku)
        shop.set("carrying",sku)
        shop.call("_refresh_packing_status")
        if not status.text.begins_with("CARTON STORAGE" if expected else "DIRECT STORAGE"):
            problems.append("Packing readout mismatch: %d" % sku)
    reserve[2]=24
    shop.call("_refresh_packing_status")
    if not status.text.begins_with("RESERVE FULL"):
        problems.append("Packing full capacity warning missing")
    reserve[2]=0
    shop.set("carrying",-1)
    shop.call("_refresh_packing_status")
    if not status.text.contains("NOT STOCK"):
        problems.append("Packing supply readout failed to reset")
    shop.call("_new_game")
    print("PACKING PREPARATION QA: 27 SKU classifications, shelf envelope, 50 shared tape strips, comfort settings, capacity and immutable saved state")

func _check_backroom_workstations(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var receiving: StaticBody3D = shop.get("backroom_receiving")
    var cabinet: StaticBody3D = shop.get("backroom_cabinet")
    var lots: Dictionary = shop.get("backroom_cabinet_lots")
    var shutter: Node3D = shop.get("backroom_cabinet_shutter")
    var contents: Node3D = shop.get("backroom_cabinet_contents")
    var player: CharacterBody3D = shop.get("player")
    var reserve: Array = shop.get("backroom_stock")
    if receiving==null or cabinet==null or lots.size()!=4 or shutter==null or contents==null:
        problems.append("Missing receiving bench or four electronics storage lots")
        return
    var carton: Node3D = receiving.get_node_or_null("Worktop/ReceivingOpenCarton") as Node3D
    if carton==null or carton.get_child_count()!=1 or carton.get_child(0).scene_file_path!="res://assets/models/cardboardBoxOpen.glb":
        problems.append("Receiving bench did not use the imported original carton")
    else:
        var bounds: AABB = shop.call("_preview_mesh_bounds",carton,carton.transform)
        if absf(bounds.position.y-0.04)>0.002 or bounds.size.x>0.602 or bounds.size.y>0.402 or bounds.size.z>0.492:
            problems.append("Imported carton exceeded its worktop limits")
    if not shutter.visible or contents.visible or bool(shop.get("backroom_cabinet_open")):
        problems.append("Fresh cabinet must start closed")
    # Purchase via real transaction, then store using the world interaction ray.
    shop.call("_buy_product",0)
    if int(shop.get("carrying"))!=0:
        problems.append("Ordinary paid item unavailable for receiving QA")
        return
    var cash_after: int = int(shop.get("cash"))
    var cost_after: int = int(shop.get("day_cost"))
    var quota_after: int = int((shop.get("supplier_remaining") as Array)[0])
    player.position=Vector3(0.08,0.12,-10.85)
    player.rotation=Vector3(0,PI,0)
    (shop.get("head") as Node3D).rotation=Vector3.ZERO
    await physics_frame
    await physics_frame
    var collider: Object = shop.call("_query_view_collider")
    if collider!=receiving or str(shop.call("_reserve_action_label",collider))!="STORE ITEM":
        problems.append("Actual receiving workbench ray or store prompt failed")
    else:
        shop.call("_interact_shelf")
    if reserve[0]!=1 or int(shop.get("carrying"))!=-1 or int(shop.get("cash"))!=cash_after or int(shop.get("day_cost"))!=cost_after or int((shop.get("supplier_remaining") as Array)[0])!=quota_after:
        problems.append("Physical receiving changed paid inventory or charged twice")
    if int(shop.call("_shelf_inventory_count",0))!=0:
        problems.append("Received stock leaked into saleable shelf")
    # Open and close on the real cabinet collider, with immutable inventory.
    for sku in [0,7,9,18]:
        reserve[sku]=2
    shop.call("_refresh_backroom_room")
    player.position=Vector3(2.85,0.12,-12.02)
    player.rotation=Vector3(0,-PI/2.0,0)
    await physics_frame
    await physics_frame
    collider=shop.call("_query_view_collider")
    var snapshot: Dictionary = shop.call("_build_save_payload")
    if collider!=cabinet:
        problems.append("Actual camera ray did not identify electronics cabinet")
    else:
        shop.call("_interact_shelf")
        if not bool(shop.get("backroom_cabinet_open")) or shutter.visible or not contents.visible:
            problems.append("Cabinet shutter did not open")
        for sku in [0,7,9,18]:
            var lot: Dictionary = lots[sku]
            if not (lot["model"] as Node3D).is_visible_in_tree() or not (lot["label"] as Label3D).text.ends_with("2"):
                problems.append("Open cabinet lot incorrect: %d" % sku)
        shop.call("_interact_shelf")
        if bool(shop.get("backroom_cabinet_open")) or not shutter.visible or contents.visible:
            problems.append("Cabinet shutter did not close")
    if snapshot!=shop.call("_build_save_payload"):
        problems.append("Opening/closing cabinet mutated saved business state")
    var slots: Array = shop.get("backroom_slots")
    for cell in slots:
        if cell.visible and int(cell.get_meta("reserve_sku",-1)) in [0,7,9,18]:
            if (cell.get_node("ReservePackage") as Node3D).visible:
                problems.append("Cabinet unit incorrectly shown as a second carton")
    # Refill from the actual reserve, not the cabinet sample.
    if not bool(shop.call("_refill_from_backroom",0)) or reserve[0]!=1 or (shop.get("stock") as Array)[0]!=1:
        problems.append("Refill failed to remove an electronics reserve unit")
    if not (lots[0]["label"] as Label3D).text.ends_with("1"):
        problems.append("Cabinet count did not follow refill")
    shop.call("_new_game")
    if bool(shop.get("backroom_cabinet_open")) or int(shop.call("_backroom_total"))!=0:
        problems.append("Fresh game retained cabinet state or reserve")
    print("BACKROOM WORKSTATIONS QA: imported carton, paid-item transfer, real cabinet ray, four lots, no duplication, refill and reset")

# Bin inserts are presentation only; verify shared capacity and sample reuse.
func _check_dispatch_trolley(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var trolley: StaticBody3D = shop.get("backroom_dispatch") as StaticBody3D
    var sign: Label3D = shop.get("backroom_dispatch_sign") as Label3D
    var paper: MeshInstance3D = shop.get("backroom_dispatch_card") as MeshInstance3D
    var reserve: Array = shop.get("backroom_stock")
    var stock: Array = shop.get("stock")
    if trolley==null or sign==null or paper==null:
        problems.append("Missing reserve dispatch trolley")
        return
    var model: Node3D = trolley.get_node_or_null("ImportedHandTruck") as Node3D
    if model==null or model.get_child_count()!=1 or model.get_child(0).scene_file_path!="res://assets/curated_v0147/mini_shop/hand-truck.glb":
        problems.append("Dispatch must reuse exact original imported hand truck")
    else:
        var bounds: AABB = shop.call("_preview_mesh_bounds",model,model.transform)
        if absf(bounds.position.y)>0.002 or bounds.size.x>0.682 or bounds.size.y>1.252 or bounds.size.z>0.642:
            problems.append("Dispatch hand truck exceeds parked envelope")
    var mat: StandardMaterial3D = paper.material_override as StandardMaterial3D
    if mat==null or not is_equal_approx(mat.roughness,0.94) or not is_zero_approx(mat.metallic):
        problems.append("Dispatch paper card lacks matte dielectric finish")
    var initial: Dictionary = shop.call("_build_save_payload")
    var empty_take: bool = bool(shop.call("_take_dispatch_item"))
    var empty_after: Dictionary = shop.call("_build_save_payload")
    # A rejected action intentionally records a user-facing notice.
    initial.erase("notice_history")
    empty_after.erase("notice_history")
    if not sign.text.contains("EMPTY") or empty_take or initial!=empty_after:
        problems.append("Empty dispatch should not create inventory")
    # A real paid order; no test-only reserve mutation for the transfer.
    if not bool(shop.call("_buy_to_backroom",0)):
        problems.append("Could not order paid reserve item for dispatch QA")
        return
    var cash_after: int = int(shop.get("cash"))
    var costs_after: int = int(shop.get("day_cost"))
    var quota_after: int = int((shop.get("supplier_remaining") as Array)[0])
    var sales_before: int = int(stock[0])
    if not sign.text.contains("1 RESERVE") or int(shop.call("_dispatch_next_sku"))!=0:
        problems.append("Dispatch label does not identify actual paid item")
    var player: CharacterBody3D = shop.get("player")
    player.position=Vector3(2.30,0.12,-9.20)
    player.velocity=Vector3.ZERO
    player.rotation=Vector3(0,-PI/2.0,0)
    var dispatch_head: Node3D = shop.get("head")
    dispatch_head.rotation=Vector3.ZERO
    await physics_frame
    await physics_frame
    # Aim at the actual dispatch sign, not a horizontal ray above the
    # 1.62-unit trolley collider while the teleported player settles.
    dispatch_head.look_at(trolley.global_position+Vector3(0,1.43,0),Vector3.UP)
    var hit: Object = shop.call("_query_view_collider")
    if hit!=trolley or str(shop.call("_reserve_action_label",hit))!="TAKE RESERVE":
        problems.append("Actual dispatch camera ray or action label failed: "+str(hit)+" eye "+str(dispatch_head.global_position))
    else:
        shop.call("_interact_shelf")
    if reserve[0]!=0 or int(shop.get("carrying"))!=0 or stock[0]!=sales_before or int(shop.get("cash"))!=cash_after or int(shop.get("day_cost"))!=costs_after or int((shop.get("supplier_remaining") as Array)[0])!=quota_after:
        problems.append("Dispatch must transfer one paid item to hand without extra charge")
    var held_snapshot: Dictionary = shop.call("_build_save_payload")
    var second_take: bool = bool(shop.call("_take_dispatch_item"))
    var held_after: Dictionary = shop.call("_build_save_payload")
    held_snapshot.erase("notice_history")
    held_after.erase("notice_history")
    if second_take or held_snapshot!=held_after:
        problems.append("Dispatch must reject another pickup while holding an item")
    if not bool(shop.call("_store_carried_backroom",0)) or reserve[0]!=1 or int(shop.get("carrying"))!=-1:
        problems.append("Dispatched item must be returnable at receiving")
    if not bool(shop.call("_take_dispatch_item")):
        problems.append("Returned paid item could not be collected again")
    else:
        shop.call("_stock_from_desk",0)
        if stock[0]!=sales_before+1 or reserve[0]!=0 or int(shop.get("carrying"))!=-1 or int(shop.get("cash"))!=cash_after or int(shop.get("day_cost"))!=costs_after:
            problems.append("Dispatch to sales shelf must preserve paid item and finances")
    shop.call("_new_game")
    if not sign.text.contains("EMPTY"):
        problems.append("Dispatch label must reset with new game")
    print("DISPATCH QA: imported trolley, matte paper, real ray, paid pickup, hands-full rejection, return and shelf transfer")

func _check_bulk_pickup_and_paper(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var reserve: Array = shop.get("backroom_stock")
    var stock: Array = shop.get("stock")
    var bays: Dictionary = shop.get("backroom_bulk_bays")
    var slots: Array = shop.get("backroom_slots")
    var paper: Array = shop.get("backroom_slot_paper_materials")
    var plain: Array = shop.get("backroom_slot_materials")
    var old_contrast: bool = bool(shop.get("high_contrast"))
    reserve[15]=1
    reserve[17]=1
    reserve[2]=2
    shop.call("_refresh_backroom_room")
    var before_cash: int = int(shop.get("cash"))
    var before_cost: int = int(shop.get("day_cost"))
    var before_stock: Array = stock.duplicate()
    var before_quota: Array = (shop.get("supplier_remaining") as Array).duplicate()
    var body: StaticBody3D = bays[17]["body"]
    var receiving: Label3D = shop.get("backroom_receiving_sign")
    if str(shop.call("_reserve_action_label",body))!="TAKE RESERVE":
        problems.append("Occupied bulk bay must expose pickup action")
    shop.call("_use_backroom_fixture",body)
    if int(shop.get("carrying"))!=17 or reserve[17]!=0 or reserve[15]!=1 or stock!=before_stock:
        problems.append("Selected bulk bay must transfer its own SKU, not dispatch priority")
    if not receiving.text.contains("SKU 18") or not receiving.text.contains("CONDITION:"):
        problems.append("Receiving readout must show held catalogue condition")
    if not bool(shop.call("_store_carried_backroom",17)) or reserve[17]!=1 or int(shop.get("carrying"))!=-1 or not receiving.text.contains("RECEIVE / CHECK"):
        problems.append("Bulk pickup return or receiving status reset failed")
    if int(shop.get("cash"))!=before_cash or int(shop.get("day_cost"))!=before_cost or (shop.get("supplier_remaining") as Array)!=before_quota:
        problems.append("Bulk transfer changed finances or supplier quota")
    if paper.size()!=6 or plain.size()!=6:
        problems.append("Paper must use six shared category profiles")
    else:
        var found: int = 0
        var snapshot: Dictionary = shop.call("_build_save_payload")
        for contrast in [false,true,false]:
            shop.set("high_contrast",contrast)
            shop.call("_sync_reserve_paper_materials")
            found=0
            for cell in slots:
                if not cell.visible or int(cell.get_meta("reserve_sku",-1))!=2:
                    continue
                found+=1
                var mesh: MeshInstance3D = cell.get_node("ReservePackage").get_child(0)
                var category: int = plain.find(mesh.material_override) if contrast else paper.find(mesh.material_override)
                if category<0 or not is_equal_approx(float((paper[category] as ShaderMaterial).get_shader_parameter("fibre_strength")),0.025):
                    problems.append("Paper finish or high contrast fallback failed")
            if found!=2:
                problems.append("Paper refinement altered reserve carton count")
        if snapshot!=shop.call("_build_save_payload"):
            problems.append("Paper finish changed saved business state")
    shop.set("high_contrast",old_contrast)
    shop.call("_sync_reserve_paper_materials")
    shop.call("_new_game")
    print("BULK PICKUP AND PAPER QA: exact SKU transfer, return, catalogue condition, material profiles and financial invariants")

func _check_backroom_bins(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var reserve: Array = shop.get("backroom_stock")
    var slots: Array = shop.get("backroom_slots")
    var labels: Array = shop.get("backroom_slot_labels")
    reserve[1]=6
    reserve[10]=6
    reserve[19]=6
    reserve[0]=2
    reserve[16]=2
    reserve[15]=2
    var snapshot: Dictionary = shop.call("_build_save_payload")
    shop.call("_refresh_backroom_room")
    var ids: Dictionary = {}
    var counted: int = 0
    for i in range(slots.size()):
        var cell: Node3D = slots[i]
        var sku: int = int(cell.get_meta("reserve_sku",-1))
        var bin: Node3D = cell.get_node_or_null("ReserveBin") as Node3D
        if sku in [1,10,19]:
            counted+=1
            if bin==null or not bin.visible or (cell.get_node("ReservePackage") as Node3D).visible:
                problems.append("Bin SKU missing its dedicated insert or duplicated carton")
                continue
            var sample: Node3D = bin.get_node_or_null("BinSample_%02d" % (19 if sku==19 else 1)) as Node3D
            if sample==null or not sample.is_visible_in_tree():
                problems.append("Bin SKU missing its existing product sample")
            else:
                var bounds: AABB = shop.call("_preview_mesh_bounds",sample,sample.transform)
                if absf(bounds.position.y-0.05)>0.002 or bounds.size.x>0.482 or bounds.size.y>0.292 or bounds.size.z>0.442:
                    problems.append("Bin sample exceeds interior dimensions")
            if not (labels[i] as Label3D).text.contains("BIN STORAGE"):
                problems.append("Bin reserve label missing storage type")
            ids[cell.get_instance_id()]=bin.get_instance_id()
        elif bin!=null and bin.visible:
            problems.append("Non-bin SKU retained visible bin insert")
    if counted!=18 or int(shop.call("_backroom_total"))!=24:
        problems.append("Bins changed shared reserve capacity or unit count")
    shop.call("_refresh_backroom_room")
    for cell in slots:
        if ids.has(cell.get_instance_id()):
            var bin: Node3D = cell.get_node_or_null("ReserveBin") as Node3D
            if bin==null or bin.get_instance_id()!=int(ids[cell.get_instance_id()]):
                problems.append("Bin refresh replaced cached geometry")
    if snapshot!=shop.call("_build_save_payload"):
        problems.append("Bin display altered saved business state")
    reserve.fill(0)
    shop.call("_refresh_backroom_room")
    for cell in slots:
        var bin: Node3D = cell.get_node_or_null("ReserveBin") as Node3D
        if cell.visible or (bin!=null and bin.visible):
            problems.append("Empty reserve retained visible bin stock")
    if not bool(shop.call("_apply_save_payload",snapshot)):
        problems.append("Bin reserve save rejected")
    else:
        shop.call("_recreate_shelf_views")
        for cell in slots:
            if ids.has(cell.get_instance_id()):
                var bin: Node3D = cell.get_node_or_null("ReserveBin") as Node3D
                if bin==null or not bin.visible or bin.get_instance_id()!=int(ids[cell.get_instance_id()]):
                    problems.append("Bin save restoration or reuse failed")
        var cash_before: int = int(shop.get("cash"))
        if not bool(shop.call("_refill_from_backroom",1)) or (shop.get("backroom_stock") as Array)[1]!=5 or (shop.get("stock") as Array)[1]!=1 or int(shop.get("cash"))!=cash_before:
            problems.append("Bin refill did not transfer existing paid stock")
    shop.call("_new_game")
    print("BACKROOM BIN QA: mixed 24 units, 18 bins, model bounds, reuse, save restore and paid refill")

# Verify that the new pallet visuals preserve original collision and stock.
func _check_bulk_pallets(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var bays: Dictionary = shop.get("backroom_bulk_bays")
    var reserve: Array = shop.get("backroom_stock")
    var ids: Dictionary = {}
    var shared_deck: Mesh
    var shared_runner: Mesh
    var original_contrast: bool = bool(shop.get("high_contrast"))
    var grain: Material = shop.get("pallet_wood_material")
    var plain: Material = shop.get("pallet_wood_plain")
    if not grain is ShaderMaterial or not plain is StandardMaterial3D:
        problems.append("Missing shared pallet wood material and contrast fallback")
    for sku in [15,17,20,23,24,26]:
        if not bays.has(sku):
            problems.append("Missing pallet bay %d" % sku)
            continue
        var body: StaticBody3D = bays[sku]["body"]
        var pallet: Node3D = body.get_node_or_null("WoodenPallet") as Node3D
        if pallet==null or pallet.get_child_count()!=10:
            problems.append("Missing ten pallet pieces %d" % sku)
            continue
        ids[sku]=pallet.get_instance_id()
        for i in range(10):
            var piece: MeshInstance3D = pallet.get_child(i) as MeshInstance3D
            if piece==null or not piece.mesh is BoxMesh:
                problems.append("Missing dimensioned pallet piece")
                continue
            if i<7:
                if shared_deck==null:
                    shared_deck=piece.mesh
                elif piece.mesh!=shared_deck:
                    problems.append("Pallet deck mesh not shared")
            else:
                if shared_runner==null:
                    shared_runner=piece.mesh
                elif piece.mesh!=shared_runner:
                    problems.append("Pallet runner mesh not shared")
            var bounds: AABB = piece.transform * piece.mesh.get_aabb()
            var low: Vector3 = bounds.position
            var high: Vector3 = bounds.end
            if low.x< -0.711 or low.y< -0.046 or low.z< -0.711 or high.x>0.711 or high.y>0.046 or high.z>0.711:
                problems.append("Pallet plank outside platform bounds")
            if i<7 and absf(high.y-0.045)>0.001:
                problems.append("Pallet deck changed product support height")
            if piece.material_override!=(plain if original_contrast else grain):
                problems.append("Pallet material not matched to contrast setting")
        var platform: CollisionShape3D = body.get_child(0) as CollisionShape3D
        var shape: BoxShape3D = platform.shape as BoxShape3D if platform!=null else null
        if shape==null or not shape.size.is_equal_approx(Vector3(1.42,0.09,1.42)) or platform.disabled:
            problems.append("Pallet changed original platform collision")
        if not pallet.visible or not (bays[sku]["label"] as Label3D).text.contains("PALLET"):
            problems.append("Empty pallet or label missing")
        reserve[sku]=2
    shop.set("high_contrast",not original_contrast)
    shop.call("_sync_pallet_wood_material")
    for piece in shop.get("pallet_wood_meshes"):
        if piece.material_override!=(grain if original_contrast else plain):
            problems.append("Pallet contrast switch failed")
    shop.set("high_contrast",original_contrast)
    shop.call("_sync_pallet_wood_material")
    var snapshot: Dictionary = shop.call("_build_save_payload")
    shop.call("_refresh_backroom_room")
    shop.call("_refresh_backroom_room")
    for sku in ids:
        var body: StaticBody3D = bays[sku]["body"]
        var pallet: Node3D = body.get_node_or_null("WoodenPallet") as Node3D
        if pallet==null or pallet.get_instance_id()!=int(ids[sku]):
            problems.append("Pallet geometry recreated by stock refresh")
        if not (bays[sku]["model"] as Node3D).visible or not (bays[sku]["label"] as Label3D).text.contains("2 RESERVE"):
            problems.append("Pallet stock count does not match paid reserve")
    if snapshot!=shop.call("_build_save_payload") or int(shop.call("_backroom_total"))!=12:
        problems.append("Pallet visual changed business state")
    shop.call("_new_game")
    print("BULK PALLET QA: all 60 real mesh bounds, shared wood grain, contrast, collision, labels, reuse and unchanged inventory")

# Material refinement must remain cosmetic, shared and reversible.
func _check_backroom_surface_finishes(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var reserve: Array = shop.get("backroom_stock")
    reserve[1]=3
    reserve[10]=3
    reserve[19]=3
    shop.call("_refresh_backroom_room")
    var cache: Dictionary = shop.get("backroom_surface_materials")
    var visuals: Array = shop.get("backroom_surface_meshes")
    var original_contrast: bool = bool(shop.get("high_contrast"))
    var snapshot: Dictionary = shop.call("_build_save_payload")
    var material_ids: Dictionary = {}
    var wood_count: int = 0
    var paint_count: int = 0
    var bin_count: int = 0
    for visual in visuals:
        if not is_instance_valid(visual):
            problems.append("Invalid backroom surface visual")
            continue
        var key: String = str(visual.get_meta("backroom_surface_key",""))
        if not cache.has(key):
            problems.append("Backroom finish missing shared material pair")
            continue
        var pair: Dictionary = cache[key]
        var plain: Material = pair["plain"]
        var refined: Material = pair["refined"]
        material_ids[visual.get_instance_id()]=refined.get_instance_id()
        if visual.material_override!=(plain if original_contrast else refined):
            problems.append("Backroom finish mismatch at creation")
        if key.begins_with("wood:"):
            wood_count+=1
            if not refined is ShaderMaterial or (refined as ShaderMaterial).shader.resource_path!="res://scripts/shelf_wood.gdshader":
                problems.append("Backroom wood must reuse original wood shader")
        elif key.begins_with("paint:"):
            paint_count+=1
            var painted: StandardMaterial3D = refined as StandardMaterial3D
            if painted==null or not is_equal_approx(painted.metallic,0.0) or not is_equal_approx(painted.roughness,0.62):
                problems.append("Painted backroom finish must remain dielectric")
        else:
            problems.append("Unexpected backroom finish type")
        if str(visual.get_parent().name).begins_with("Bin"):
            bin_count+=1
    if wood_count!=14 or paint_count<30 or bin_count<45:
        problems.append("Missing wood, painted steel or bin surface coverage")
    var cache_count: int = cache.size()
    shop.set("high_contrast",not original_contrast)
    shop.call("_sync_backroom_surface_materials")
    for visual in visuals:
        var pair: Dictionary = cache[str(visual.get_meta("backroom_surface_key"))]
        if visual.material_override!=(pair["refined"] if original_contrast else pair["plain"]):
            problems.append("Backroom contrast material swap failed")
    shop.set("high_contrast",original_contrast)
    shop.call("_sync_backroom_surface_materials")
    shop.call("_refresh_backroom_room")
    if cache.size()!=cache_count or visuals.size()!=material_ids.size():
        problems.append("Repeated stock refresh recreated fixture surfaces")
    for visual in visuals:
        var pair: Dictionary = cache[str(visual.get_meta("backroom_surface_key"))]
        if pair["refined"].get_instance_id()!=int(material_ids.get(visual.get_instance_id(),-1)):
            problems.append("Fixture refresh replaced shared finish")
        if visual.material_override!=(pair["plain"] if original_contrast else pair["refined"]):
            problems.append("Fixture finish restoration failed")
    if snapshot!=shop.call("_build_save_payload"):
        problems.append("Cosmetic finish changed saved business state")
    shop.call("_new_game")
    print("BACKROOM SURFACE QA: wood shader, dielectric paint, bin coverage, contrast, reuse and unchanged save")

func _check_backroom_storage_types(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var reserve: Array = shop.get("backroom_stock")
    var slots: Array = shop.get("backroom_slots")
    var bays: Dictionary = shop.get("backroom_bulk_bays")
    if bays.size()!=6 or slots.size()!=24:
        problems.append("Typed storage requires six bulk bays and unchanged 24 shared slots")
        return
    var bulk_skus: Array[int] = [15,17,20,23,24,26]
    var model_ids: Dictionary = {}
    for sku in bulk_skus:
        if not bays.has(sku):
            problems.append("Missing bulk SKU %d" % sku)
            return
        model_ids[sku]=(bays[sku]["model"] as Node3D).get_instance_id()
        reserve[sku]=2
    reserve[16]=6
    reserve[25]=6
    # Physics frames settle collision changes, but the trading clock must
    # not advance during this read-only visual refresh assertion.
    var was_processing: bool = shop.is_processing()
    shop.set_process(false)
    var saved: Dictionary = shop.call("_build_save_payload")
    shop.call("_refresh_backroom_room")
    await physics_frame
    await physics_frame
    var counted: Dictionary = {}
    var textile_ids: Dictionary = {}
    for cell in slots:
        var sku: int = int(cell.get_meta("reserve_sku",-1))
        counted[sku]=int(counted.get(sku,0))+1
        if not cell.visible or (cell.get_node("ReservePackage") as Node3D).visible:
            problems.append("Bulk and textile units must not be represented as cartons")
        if sku in [16,25]:
            var textile: Node3D = cell.get_node_or_null("ReserveTextile_%d" % sku) as Node3D
            if textile==null or not textile.visible:
                problems.append("Textile reserve unit lacks actual garment or luggage geometry")
            else:
                textile_ids[cell.get_instance_id()]=textile.get_instance_id()
                var bounds: AABB = shop.call("_preview_mesh_bounds",textile,textile.transform)
                if absf(bounds.position.y)>0.002 or bounds.size.x>0.572 or bounds.size.y>0.362 or bounds.size.z>0.522:
                    problems.append("Textile model exceeds shelf footprint")
    for sku in bulk_skus+[16,25]:
        if int(counted.get(sku,0))!=reserve[sku]:
            problems.append("Typed storage count mismatch for SKU %d" % sku)
    for sku in bulk_skus:
        var bay: Dictionary = bays[sku]
        var model: Node3D = bay["model"]
        var label: Label3D = bay["label"]
        var collision: CollisionShape3D = bay["collision"]
        var bounds: AABB = shop.call("_preview_mesh_bounds",model,model.transform)
        if not model.visible or collision.disabled or not label.text.contains("2 RESERVE") or absf(bounds.position.y-0.045)>0.002 or bounds.size.x>1.242 or bounds.size.z>1.162:
            problems.append("Bulk lot count, floor contact or collision mismatch for SKU %d" % sku)
        if not bool(shop.call("_backroom_from_collider",bay["body"])):
            problems.append("Bulk bay must open reserve management")
    shop.call("_refresh_backroom_room")
    for cell in slots:
        var sku: int = int(cell.get_meta("reserve_sku",-1))
        if sku in [16,25]:
            var textile: Node3D = cell.get_node_or_null("ReserveTextile_%d" % sku) as Node3D
            if textile==null or textile.get_instance_id()!=int(textile_ids.get(cell.get_instance_id(),-1)):
                problems.append("Textile refresh replaced cached mesh node")
    var refreshed: Dictionary = shop.call("_build_save_payload")
    shop.set_process(was_processing)
    if saved!=refreshed:
        var changed: Array[String] = []
        for key in saved:
            if not refreshed.has(key) or saved[key]!=refreshed[key]:
                changed.append(str(key))
        for key in refreshed:
            if not saved.has(key):
                changed.append(str(key))
        problems.append("Typed storage mutated inventory, finances or saved progress: "+", ".join(changed))
    var player: CharacterBody3D = shop.get("player")
    var entry: Transform3D = Transform3D(Basis.IDENTITY,Vector3(2.25,0.12,-11.55))
    var exit: Transform3D = Transform3D(Basis.IDENTITY,Vector3(-3.75,0.12,-11.55))
    if player.test_move(entry,Vector3(-6,0,0)) or player.test_move(exit,Vector3(6,0,0)):
        problems.append("Bulk annex aisle does not fit the actual player capsule")
    # Clear real reserve stock, not merely the visible model nodes.
    reserve.fill(0)
    shop.call("_refresh_backroom_room")
    await physics_frame
    await physics_frame
    for sku in bulk_skus:
        var bay: Dictionary = bays[sku]
        if (bay["model"] as Node3D).visible or not (bay["collision"] as CollisionShape3D).disabled or not (bay["label"] as Label3D).text.contains("0 RESERVE"):
            problems.append("Empty bulk lot left visible goods or collision")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Typed reserve save rejected")
    else:
        shop.call("_recreate_shelf_views")
        for sku in bulk_skus:
            var bay: Dictionary = bays[sku]
            if not (bay["model"] as Node3D).visible or (bay["model"] as Node3D).get_instance_id()!=int(model_ids[sku]) or not (bay["label"] as Label3D).text.contains("2 RESERVE"):
                problems.append("Bulk lot failed save restore/reuse")
    shop.call("_new_game")
    print("TYPED BACKROOM QA: 24 mixed units, six bulk models, 12 textile/luggage units, geometry, collision, access, cache and save restore")

func _check_backroom_room(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var slots: Array = shop.get("backroom_slots")
    var labels: Array = shop.get("backroom_slot_labels")
    var sign: Label3D = shop.get("backroom_count_sign")
    var player: CharacterBody3D = shop.get("player")
    var reserve: Array = shop.get("backroom_stock")
    if slots.size()!=24 or labels.size()!=24 or sign==null:
        problems.append("Backroom must contain 24 reusable physical slots and a count sign")
        return
    var ids: Array[int] = []
    for cell in slots:
        ids.append(cell.get_instance_id())
        if cell.visible:
            problems.append("Fresh backroom displayed phantom reserve stock")
    for amount in [0,1,4,12,23,24,13,0]:
        reserve.fill(0)
        for i in range(amount):
            reserve[i%27]+=1
        var snapshot: Dictionary = shop.call("_build_save_payload")
        shop.call("_refresh_backroom_room")
        var counted: Array[int] = []
        counted.resize(27)
        counted.fill(0)
        var occupied: int = 0
        for i in range(slots.size()):
            var cell: Node3D = slots[i]
            if cell.get_instance_id()!=ids[i]:
                problems.append("Backroom rebuilt its fixed physical slots")
            if cell.visible:
                occupied+=1
                var sku: int = int(cell.get_meta("reserve_sku",-1))
                if sku<0 or sku>=27:
                    problems.append("Reserve package has no real SKU")
                else:
                    counted[sku]+=1
                    if not (labels[i] as Label3D).text.contains("SKU %02d" % (sku+1)):
                        problems.append("Reserve package label mismatched SKU")
            elif int(cell.get_meta("reserve_sku",-1))!=-1:
                problems.append("Empty reserve location retained a product")
        if occupied!=amount or not sign.text.contains("%d/24" % amount):
            problems.append("Physical reserve occupancy or sign mismatch at %d" % amount)
        for i in range(27):
            if counted[i]!=reserve[i]:
                problems.append("Physical reserve count did not match SKU %d" % i)
        if snapshot!=shop.call("_build_save_payload"):
            problems.append("Rendering backroom altered business state")
    # Check actual player capsule movement against collision shapes.
    await physics_frame
    await physics_frame
    var entry: Transform3D = Transform3D(Basis.IDENTITY,Vector3(2.25,0.12,-4.8))
    if player.test_move(entry,Vector3(0,0,-5.7)):
        problems.append("Staff doorway is not traversable with the player capsule")
    var inside: Transform3D = Transform3D(Basis.IDENTITY,Vector3(2.25,0.12,-10.5))
    if player.test_move(inside,Vector3(0,0,5.7)):
        problems.append("Stockroom return path is blocked")
    var wall: Transform3D = Transform3D(Basis.IDENTITY,Vector3(-2.25,0.12,-7.5))
    if not player.test_move(wall,Vector3(0,0,-2.0)):
        problems.append("Back wall outside staff doorway lost collision")
    # Aim the real camera toward a reserve rack from the room aisle.
    player.position=Vector3(0.70,0.12,-11.5)
    player.rotation=Vector3.ZERO
    (shop.get("head") as Node3D).rotation=Vector3.ZERO
    await physics_frame
    var hit: Object = shop.call("_query_view_collider")
    if not bool(shop.call("_backroom_from_collider",hit)):
        problems.append("Actual camera ray did not identify reserve rack")
    else:
        shop.call("_interact_shelf")
        if not (shop.get("desk_ui") as Control).visible or not bool(shop.get("desk_backroom_mode")):
            problems.append("World interaction did not open reserve catalogue")
    shop.call("_new_game")
    print("BACKROOM ROOM QA: 24 persistent slots, 8 occupancy states, exact SKU counts, capsule entry and exit, wall and real ray interaction")

# This exercise uses the actual shop world, not stand-alone fixture factories.
# The expanded tier is intentionally QA-only and cannot be purchased or saved.
# DEV 138: immutable shared geometry and label finishes, not shared stock state.
func _check_reserve_packaging_resources(shop: Node, problems: Array[String], capacity: int) -> void:
    var slots: Array=shop.get("backroom_slots")
    var cache: Dictionary=shop.get("reserve_packaging_mesh_cache")
    var label_cache: Dictionary=shop.get("reserve_label_material_cache")
    var paths: Array[String]=["ReservePackage","ReservePackage/Tape","ReservePackage/TapeTop","StockLabelBacking","StockLabelFoot"]
    var dimensions: Array[Vector3]=[Vector3(0.62,0.40,0.66),Vector3(0.09,0.40,0.006),Vector3(0.09,0.006,0.66),Vector3(0.58,0.22,0.018),Vector3(0.58,0.04,0.12)]
    var mesh_ids: Dictionary={}
    var label_ids: Dictionary={}
    var node_ids: Dictionary={}
    var records: Array=[]
    var snapshot: Dictionary=shop.call("_build_save_payload")
    if slots.size()!=capacity or cache.size()!=5 or label_cache.size()!=2:
        problems.append("DEV 138 invalid packaging cache or capacity")
    for cell in slots:
        for i in range(paths.size()):
            var holder: Node3D=cell.get_node_or_null(paths[i]) as Node3D
            var visual: MeshInstance3D=holder.get_child(0) as MeshInstance3D if holder!=null and holder.get_child_count()>0 else null
            if visual==null or not visual.mesh is BoxMesh or visual.mesh!=cache.get(dimensions[i]):
                problems.append("DEV 138 missing or non-shared packaging geometry")
                continue
            if (visual.mesh as BoxMesh).size!=dimensions[i] or node_ids.has(visual.get_instance_id()):
                problems.append("DEV 138 incorrect geometry or shared scene node")
            node_ids[visual.get_instance_id()]=true
            mesh_ids[visual.mesh.get_instance_id()]=true
            if i>=3:
                label_ids[visual.material_override.get_instance_id()]=true
                if not label_cache.values().has(visual.material_override):
                    problems.append("DEV 138 label finish is not cached")
            records.append([visual,visual.mesh,visual.global_transform])
    var contrast: bool=bool(shop.get("high_contrast"))
    for value in [not contrast,contrast]:
        shop.set("high_contrast",value)
        shop.call("_sync_reserve_paper_materials")
        shop.call("_refresh_backroom_room")
        for cell in slots:
            var sku: int=int(cell.get_meta("reserve_sku",-1))
            var parcel: Node3D=cell.get_node("ReservePackage")
            if cell.visible!=(sku>=0) or parcel.visible!=bool(shop.call("_uses_reserve_carton",sku)):
                problems.append("DEV 138 stock visibility mismatch")
            var tape_finish: Material=shop.get("packing_tape_plain") if value else shop.get("packing_tape")
            for path in ["Tape","TapeTop"]:
                if (parcel.get_node(path).get_child(0) as MeshInstance3D).material_override!=tape_finish:
                    problems.append("DEV 138 tape contrast mismatch")
    for record in records:
        var visual: MeshInstance3D=record[0]
        if visual.mesh!=record[1] or not visual.global_transform.is_equal_approx(record[2]):
            problems.append("DEV 138 stock refresh rebuilt or moved packaging")
    if node_ids.size()!=capacity*5 or mesh_ids.size()!=5 or label_ids.size()!=2 or snapshot!=shop.call("_build_save_payload"):
        problems.append("DEV 138 packaging resource or save contract mismatch")
    print("DEV 138 PACKAGING QA: capacity=",capacity," nodes=",node_ids.size()," meshes=",mesh_ids.size()," label_materials=",label_ids.size())

# DEV 139: every eligible mesh is either an independent fallback or one
# active rack-local instance, never both. Empty cells and hidden cartons
# must not appear in any batch.
func _check_inventory_instance_coverage(shop: Node, problems: Array[String]) -> Dictionary:
    var slots: Array=shop.get("backroom_slots")
    var batches: Array=shop.call("_reserve_inventory_batches")
    var paths: Array[String]=["ReservePackage","ReservePackage/Tape","ReservePackage/TapeTop","StockLabelBacking","StockLabelFoot"]
    var eligible: Dictionary={}
    var grouped: Dictionary={}
    var active: Dictionary={}
    for cell in slots:
        var parcel: Node3D=cell.get_node("ReservePackage")
        for i in range(paths.size()):
            var source: MeshInstance3D=cell.get_node(paths[i]).get_child(0) as MeshInstance3D
            if cell.visible and (i>=3 or parcel.visible):
                eligible[source.get_instance_id()]=source
    for node in batches:
        var batch: MultiMeshInstance3D=node
        var sources: Array=batch.get_meta("reserve_inventory_sources",[])
        var poses: Array=batch.get_meta("reserve_inventory_transforms",[])
        if not batch.visible:
            if batch.multimesh.visible_instance_count!=0 or not sources.is_empty():
                problems.append("DEV 139 inactive group retained visible inventory")
            continue
        active[str(batch.get_meta("reserve_inventory_group",""))]=batch.get_instance_id()
        if sources.size()<2 or sources.size()>12 or sources.size()!=poses.size() or batch.multimesh.visible_instance_count!=sources.size() or batch.multimesh.instance_count!=12:
            problems.append("DEV 139 invalid active group capacity")
            continue
        for i in range(sources.size()):
            var source: MeshInstance3D=sources[i]
            var id: int=source.get_instance_id()
            var pose: Transform3D=poses[i]
            if not eligible.has(id) or grouped.has(id) or source.visible or source.mesh!=batch.multimesh.mesh or source.material_override!=batch.material_override:
                problems.append("DEV 139 duplicate, hidden or incompatible source")
            if not batch.get_parent().is_ancestor_of(source) or not source.global_transform.is_equal_approx(batch.global_transform*pose):
                problems.append("DEV 139 rack-local transform mismatch")
            if DisplayServer.get_name()!="headless" and not pose.is_equal_approx(batch.multimesh.get_instance_transform(i)):
                problems.append("DEV 139 renderer transform mismatch")
            grouped[id]=true
    for id in eligible:
        var source: MeshInstance3D=eligible[id]
        if source.visible==grouped.has(id):
            problems.append("DEV 139 independent versus batched visibility mismatch")
    return {"active":active,"eligible":eligible.size(),"grouped":grouped.size()}

func _check_dynamic_inventory_batches(shop: Node, problems: Array[String], capacity: int) -> void:
    var reserve: Array=shop.get("backroom_stock")
    var original: Array=reserve.duplicate()
    var before: Dictionary=shop.call("_build_save_payload")
    var contrast: bool=bool(shop.get("high_contrast"))
    var original_enabled: bool=bool(shop.get("reserve_inventory_batching"))
    shop.call("_set_reserve_inventory_batching",true)
    for amount in [0,1,int(capacity/2),capacity,0]:
        reserve.fill(0)
        # SKU 3 and 4 use cartons of different categories, SKU 0 uses a cabinet.
        if amount>0:
            reserve[3]=int(amount/2)
            reserve[4]=amount-int(amount/2)-int(amount/3)
            reserve[0]=int(amount/3)
        shop.call("_refresh_backroom_room")
        var saved: Dictionary=shop.call("_build_save_payload")
        var first: Dictionary=_check_inventory_instance_coverage(shop,problems)
        if amount==0 and (first["eligible"]!=0 or not first["active"].is_empty()):
            problems.append("DEV 139 empty rack rendered stock")
        if amount==1 and not first["active"].is_empty():
            problems.append("DEV 139 singleton should use independent rendering")
        if amount==capacity and first["grouped"]<=0:
            problems.append("DEV 139 full inventory failed to batch")
        shop.call("_refresh_backroom_room")
        var repeated: Dictionary=_check_inventory_instance_coverage(shop,problems)
        if first!=repeated:
            problems.append("DEV 139 unchanged inventory rebuilt batches")
        shop.set("high_contrast",not contrast)
        shop.call("_sync_reserve_paper_materials")
        _check_inventory_instance_coverage(shop,problems)
        shop.set("high_contrast",contrast)
        shop.call("_sync_reserve_paper_materials")
        if saved!=shop.call("_build_save_payload"):
            problems.append("DEV 139 render update changed saved inventory")
        print("DEV 139 INVENTORY QA: capacity=",capacity," occupied=",amount," eligible=",first["eligible"]," grouped=",first["grouped"]," active_groups=",first["active"].size())
    reserve.assign(original)
    shop.call("_refresh_backroom_room")
    shop.call("_set_reserve_inventory_batching",false)
    _check_inventory_instance_coverage(shop,problems)
    shop.call("_set_reserve_inventory_batching",original_enabled)
    _check_inventory_instance_coverage(shop,problems)
    if before!=shop.call("_build_save_payload"):
        problems.append("DEV 139 test restoration changed saved data")

# DEV 140: bounded accelerated lifecycle regression. Warm the finite set
# of rack/category groups, then check stable batch identity across 32 changes.
func _check_inventory_batch_stress(shop: Node, problems: Array[String], capacity: int) -> void:
    var reserve: Array=shop.get("backroom_stock")
    var original: Array=reserve.duplicate()
    var before: Dictionary=shop.call("_build_save_payload")
    var original_contrast: bool=bool(shop.get("high_contrast"))
    var original_enabled: bool=bool(shop.get("reserve_inventory_batching"))
    shop.call("_set_reserve_inventory_batching",true)
    var warm_ids: Dictionary={}
    var elapsed: Array[int]=[]
    var cases: Array[int]=[0,1,int(capacity/2),capacity,capacity-1,2,capacity,0]
    for step in range(40):
        var phase: int=step%cases.size()
        var amount: int=cases[phase]
        reserve.fill(0)
        if phase in [3,6]:
            reserve[3]=int(amount/2)
            reserve[4]=amount-int(amount/2)
        elif phase==4:
            reserve[0]=int(amount/3)
            reserve[5]=amount-int(amount/3)
        else:
            reserve[3]=amount
        var t: int=Time.get_ticks_usec()
        shop.call("_refresh_backroom_room")
        elapsed.append(Time.get_ticks_usec()-t)
        var snapshot: Dictionary=shop.call("_build_save_payload")
        var state: Dictionary=_check_inventory_instance_coverage(shop,problems)
        var occupied: int=0
        for cell in shop.get("backroom_slots"):
            occupied+=int(cell.visible)
        if occupied!=amount:
            problems.append("DEV 140 stock occupancy drift")
        if amount<=1 and not state["active"].is_empty():
            problems.append("DEV 140 empty or singleton active batch")
        shop.set("high_contrast",step%2==0)
        shop.call("_sync_reserve_paper_materials")
        _check_inventory_instance_coverage(shop,problems)
        shop.set("high_contrast",original_contrast)
        shop.call("_sync_reserve_paper_materials")
        if snapshot!=shop.call("_build_save_payload"):
            problems.append("DEV 140 render stress changed saved state")
        var current: Dictionary={}
        for node in shop.call("_reserve_inventory_batches"):
            var batch: MultiMeshInstance3D=node
            current[str(batch.get_meta("reserve_inventory_group",""))]=batch.get_instance_id()
        if current.size()>int(capacity/12)*10:
            problems.append("DEV 140 exceeded finite per-rack batch bound")
        if step==7:
            warm_ids=current.duplicate()
        elif step>=8 and current!=warm_ids:
            problems.append("DEV 140 post-warmup batch identity or count drift")
    elapsed=elapsed.slice(8)
    elapsed.sort()
    reserve.assign(original)
    shop.call("_refresh_backroom_room")
    shop.call("_set_reserve_inventory_batching",original_enabled)
    _check_inventory_instance_coverage(shop,problems)
    if before!=shop.call("_build_save_payload"):
        problems.append("DEV 140 stress restoration changed saved state")
    print("DEV 140 INVENTORY STRESS: capacity=",capacity," warmup=8 measured=32 retained_groups=",warm_ids.size()," refresh_median_us=",elapsed[16]," refresh_max_us=",elapsed[31])

func _check_reserve_structure_batches(shop: Node, problems: Array[String], capacity: int) -> void:
    if not bool(shop.get("reserve_inventory_batching")):
        problems.append("DEV 140 default inventory rendering mode is disabled")
    var coverage: Dictionary=_check_inventory_instance_coverage(shop,problems)
    if coverage["eligible"]>=24 and coverage["grouped"]<=0:
        problems.append("DEV 140 default stock rendering did not activate any compatible batches")
    _check_inventory_batch_stress(shop,problems,capacity)
    _check_dynamic_inventory_batches(shop,problems,capacity)
    _check_reserve_packaging_resources(shop,problems,capacity)
    var batches: Array=shop.call("_reserve_structure_batches")
    var expected: int=int(capacity/12)*2
    var seen: Dictionary={}
    var snapshot: Dictionary=shop.call("_build_save_payload")
    if batches.size()!=expected:
        problems.append("DEV 137 reserve batch count mismatch")
    for node in batches:
        var batch: MultiMeshInstance3D=node
        var sources: Array=batch.get_meta("reserve_structure_sources",[])
        var submitted: Array=batch.get_meta("reserve_structure_transforms",[])
        var rack: Node3D=batch.get_parent()
        if rack.get_meta("kind","")!="reserve_rack" or batch.multimesh==null or batch.multimesh.instance_count!=4 or sources.size()!=4 or submitted.size()!=4:
            problems.append("DEV 137 invalid rack batch contract")
            continue
        for i in range(4):
            var source: MeshInstance3D=sources[i]
            var expected_pose: Transform3D=submitted[i]
            if source.get_parent().get_parent()!=rack or seen.has(source.get_instance_id()) or source.material_override!=batch.material_override or not source.global_transform.is_equal_approx(batch.global_transform*expected_pose):
                problems.append("DEV 137 source identity, material or transform mismatch")
            seen[source.get_instance_id()]=true
            if DisplayServer.get_name()!="headless" and not expected_pose.is_equal_approx(batch.multimesh.get_instance_transform(i)):
                problems.append("DEV 137 real renderer transform mismatch")
    if seen.size()!=expected*4:
        problems.append("DEV 137 source count mismatch")
    var slots: Array=shop.get("backroom_slots")
    var visible_before: Array[bool]=[]
    for cell in slots:
        visible_before.append(cell.visible)
    for enabled in [false,true]:
        shop.call("_set_reserve_structure_batching",enabled)
        for node in batches:
            var batch: MultiMeshInstance3D=node
            if batch.visible!=enabled:
                problems.append("DEV 137 batch visibility mismatch")
            for source in batch.get_meta("reserve_structure_sources",[]):
                if (source as MeshInstance3D).visible==enabled:
                    problems.append("DEV 137 source visibility mismatch")
        for i in range(slots.size()):
            if slots[i].visible!=visible_before[i]:
                problems.append("DEV 137 structural toggle altered stock visibility")
    var contrast: bool=bool(shop.get("high_contrast"))
    for value in [not contrast,contrast]:
        shop.set("high_contrast",value)
        shop.call("_sync_backroom_surface_materials")
        for node in batches:
            var batch: MultiMeshInstance3D=node
            for source in batch.get_meta("reserve_structure_sources",[]):
                if (source as MeshInstance3D).material_override!=batch.material_override:
                    problems.append("DEV 137 contrast batch material mismatch")
    if snapshot!=shop.call("_build_save_payload"):
        problems.append("DEV 137 cosmetic changes altered save")
    print("DEV 137 RESERVE QA: capacity=",capacity," batches=",batches.size()," sources=",seen.size())

func _check_live_backroom_expansion(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var room: Node3D = (shop.get("world") as Node3D).get_node("BackroomRoom")
    var wall: StaticBody3D = room.get_node("StockroomRight")
    var wall_shape: CollisionShape3D = wall.get_child(0) as CollisionShape3D
    var cabinet: StaticBody3D = shop.get("backroom_cabinet")
    var player: CharacterBody3D = shop.get("player")
    var reserve: Array = shop.get("backroom_stock")
    var original_cabinet: Vector3 = cabinet.position
    var original_lamps: int = (shop.get("shop_lamps") as Array).size()
    var base_ids: Array[int] = []
    for cell in shop.get("backroom_slots"):
        base_ids.append(cell.get_instance_id())
    reserve[0]=24
    shop.call("_refresh_backroom_room")
    _check_reserve_structure_batches(shop,problems,24)
    var before: Dictionary = shop.call("_build_save_payload")
    for level in [1,2]:
        var capacity: int = 24+level*12
        if not bool(shop.call("_qa_set_backroom_layout_level",level)):
            problems.append("Live annex scene staging failed for level %d" % level)
            break
        var annex: Node3D = room.get_node_or_null("EastReserveAnnex")
        if annex==null:
            problems.append("Live annex was not published")
            break
        var slots: Array = shop.get("backroom_slots")
        var labels: Array = shop.get("backroom_slot_labels")
        if slots.size()!=capacity or labels.size()!=capacity or wall.visible or not wall_shape.disabled:
            problems.append("Live annex capacity or former wall collision mismatch")
        if cabinet.position.is_equal_approx(original_cabinet) or not cabinet.position.is_equal_approx(Vector3(10.73,0,-10.0)):
            problems.append("Live annex cabinet relocation mismatch")
        if (shop.get("shop_lamps") as Array).size()!=original_lamps+1:
            problems.append("Live annex light missing or duplicated")
        if before!=shop.call("_build_save_payload"):
            problems.append("Internal layout preview changed persisted business state")
        for i in range(mini(24,slots.size())):
            if slots[i].get_instance_id()!=base_ids[i]:
                problems.append("Expansion rebuilt original reserve locations")
        reserve[0]=capacity
        shop.call("_refresh_backroom_room")
        var occupied: int = 0
        for cell in slots:
            if cell.visible:
                occupied+=1
                if int(cell.get_meta("reserve_sku",-1))!=0:
                    problems.append("Annex displayed wrong reserve SKU")
        if occupied!=capacity or not (shop.get("backroom_count_sign") as Label3D).text.contains("%d/%d" % [capacity,capacity]):
            problems.append("Live annex full-stock display mismatch")
        _check_reserve_structure_batches(shop,problems,capacity)
        if bool(shop.call("_qa_set_backroom_layout_level",0)):
            problems.append("Expansion downgrade discarded stock")
        if int(shop.call("_backroom_total"))!=capacity:
            problems.append("Rejected downgrade changed stock")
        reserve[0]=24
        shop.call("_refresh_backroom_room")
        await physics_frame
        await physics_frame
        var entry := Transform3D(Basis.IDENTITY,Vector3(3.0,0.12,-11.95))
        if player.test_move(entry,Vector3(3.4,0,0)):
            problems.append("Live annex doorway blocks real player capsule")
        var inside := Transform3D(Basis.IDENTITY,Vector3(6.4,0.12,-11.95))
        if player.test_move(inside,Vector3(-3.4,0,0)):
            problems.append("Live annex return path blocks real player capsule")
        player.position=Vector3(6.8,0.12,-12.65)
        player.rotation=Vector3.ZERO
        (shop.get("head") as Node3D).rotation=Vector3.ZERO
        await physics_frame
        var hit: Object = shop.call("_query_view_collider")
        if not bool(shop.call("_backroom_from_collider",hit)):
            problems.append("Actual camera cannot identify annex rack")
        if bool(shop.call("_qa_set_backroom_layout_level",0)):
            problems.append("Layout downgrade stranded player inside annex")
        player.position=Vector3(3.0,0.12,-11.95)
    reserve.fill(0)
    player.position=Vector3(0,0.12,5.2)
    if not bool(shop.call("_qa_set_backroom_layout_level",0)):
        problems.append("Live annex could not revert to base layout")
    if room.has_node("EastReserveAnnex") or not wall.visible or wall_shape.disabled or not cabinet.position.is_equal_approx(original_cabinet):
        problems.append("Base room architecture not restored")
    if (shop.get("backroom_slots") as Array).size()!=24 or (shop.get("shop_lamps") as Array).size()!=original_lamps:
        problems.append("Base rack or lamp count not restored")
    _check_reserve_structure_batches(shop,problems,24)
    shop.call("_new_game")
    print("LIVE ANNEX QA: real scene 36/48 slots, SKU counts, unchanged save, capsule access, ray and base restoration")

func _check_backroom_stock(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("cash",10000)
    shop.set("total_sales",30)
    shop.call("_toggle_desk")
    var stock: Array = shop.get("stock")
    var reserve: Array = shop.get("backroom_stock")
    var quotas: Array = shop.get("supplier_remaining")
    var toggle: Button = shop.get("desk_backroom_button")
    var rows: Array = shop.get("desk_rows")
    if reserve.size()!=27 or int(shop.call("_backroom_total"))!=0:
        problems.append("New game did not initialize empty reserve stock")
        return
    var cash_before: int = int(shop.get("cash"))
    var cost: int = int(shop.call("_supplier_cost",0))
    var quota: int = int(quotas[0])
    var expenses: int = int(shop.get("day_cost"))
    var wholesale: int = int(shop.get("total_wholesale"))
    toggle.pressed.emit()
    if not bool(shop.get("desk_backroom_mode")) or (rows[0]["buy"] as Button).text!="BUY IN":
        problems.append("Explicit backroom mode did not activate")
    var tiers_button: Button = shop.get("desk_advanced_button")
    var capacity_label: Label = shop.get("desk_price_legend")
    var preview_before: Dictionary = shop.call("_build_save_payload")
    if tiers_button.disabled or tiers_button.text!="TIERS" or capacity_label.text!="LV1 | RESERVE 0/24 | 24 FREE":
        problems.append("Warehouse capacity summary or tier preview unavailable")
    tiers_button.pressed.emit()
    if tiers_button.text!="CAPACITY" or capacity_label.text!="TIERS: 24 / 36 / 48\nNEXT $45 | 8 SALES (TEST)":
        problems.append("Warehouse tier preview did not show planned capacities and quote")
    var expansion_button: Button = shop.get("desk_upgrade_button")
    if not expansion_button.disabled or expansion_button.text!="PREVIEW ONLY":
        problems.append("Normal warehouse purchase gate must remain closed")
    expansion_button.pressed.emit()
    if preview_before!=shop.call("_build_save_payload"):
        problems.append("Warehouse preview changed persistent gameplay data")
    tiers_button.pressed.emit()
    if tiers_button.text!="TIERS" or capacity_label.text!="LV1 | RESERVE 0/24 | 24 FREE":
        problems.append("Warehouse preview did not return to current capacity")
    (rows[0]["buy"] as Button).pressed.emit()
    if capacity_label.text!="LV1 | RESERVE 1/24 | 23 FREE":
        problems.append("Warehouse capacity summary did not reflect reserve purchase")
    if int(shop.get("cash"))!=cash_before-cost or int(shop.get("day_cost"))!=expenses+cost or int(shop.get("total_wholesale"))!=wholesale+cost or int(quotas[0])!=quota-1 or reserve[0]!=1 or stock[0]!=0 or int(shop.get("carrying"))!=-1:
        problems.append("Reserve purchase did not charge once without creating saleable stock")
    if int(shop.call("_shelf_inventory_count",0))!=0:
        problems.append("Reserve stock leaked into sales display")
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    for enabled in [false,true,false]:
        shop.set("large_text",enabled)
        shop.set("high_contrast",enabled)
        shop.call("_apply_accessibility")
        _check_catalogue_targets(rows,"backroom catalogue",problems)
        var legend: Label = shop.get("desk_price_legend")
        if toggle.get_rect().intersects(legend.get_rect()) or not (shop.get("desk_ui") as Control).get_rect().size.x >= toggle.position.x+toggle.size.x:
            problems.append("Backroom header overlaps price/reserve legend")
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    # A full display blocks refills; a paid reserve order is still allowed.
    stock[0]=6
    shop.call("_refresh_shelf",0)
    shop.call("_refresh_ui")
    if not (rows[0]["stock"] as Button).disabled or bool(shop.call("_refill_from_backroom",0)) or reserve[0]!=1 or stock[0]!=6:
        problems.append("Full shelf consumed reserve stock")
    stock[0]=0
    shop.call("_refresh_shelf",0)
    shop.call("_refresh_ui")
    var paid_cash: int = int(shop.get("cash"))
    var paid_cost: int = int(shop.get("day_cost"))
    var paid_quota: int = int(quotas[0])
    (rows[0]["stock"] as Button).pressed.emit()
    if reserve[0]!=0 or stock[0]!=1 or int(shop.get("cash"))!=paid_cash or int(shop.get("day_cost"))!=paid_cost or int(quotas[0])!=paid_quota:
        problems.append("Refill duplicated a charge or lost a unit")
    tiers_button.pressed.emit()
    toggle.pressed.emit()
    if bool(shop.get("desk_backroom_preview")) or capacity_label.text!="CARD PRICES: COST > ASKING PRICE":
        problems.append("Warehouse preview leaked into sales catalogue")
    if bool(shop.get("desk_backroom_mode")) or (rows[0]["buy"] as Button).text!="BUY":
        problems.append("Return to sales floor failed")
    shop.call("_buy_product",0)
    paid_cash=int(shop.get("cash"))
    paid_cost=int(shop.get("day_cost"))
    paid_quota=int(quotas[0])
    if int(shop.get("carrying"))!=0:
        problems.append("Original carried purchase failed")
    toggle.pressed.emit()
    if (rows[0]["stock"] as Button).text!="STORE":
        problems.append("Backroom held item transfer not exposed")
    (rows[0]["stock"] as Button).pressed.emit()
    if reserve[0]!=1 or stock[0]!=1 or int(shop.get("carrying"))!=-1 or int(shop.get("cash"))!=paid_cash or int(shop.get("day_cost"))!=paid_cost or int(quotas[0])!=paid_quota:
        problems.append("Storing paid carried stock did not conserve inventory/cash")
    reserve[1]=23
    if int(shop.call("_backroom_total"))!=24 or str(shop.call("_backroom_buy_block",0))!="storage_full" or bool(shop.call("_buy_to_backroom",0)):
        problems.append("Full backroom accepted new purchase")
    if int(shop.get("cash"))!=paid_cash or reserve[0]!=1:
        problems.append("Rejected reserve purchase charged cash")
    # Round-trip a valid full reserve. Legacy saves omit the additive field.
    var saved: Dictionary = shop.call("_build_save_payload")
    var json_copy: Dictionary = JSON.parse_string(JSON.stringify(saved))
    if not bool(shop.call("_apply_save_payload",json_copy)) or int(shop.call("_backroom_total"))!=24 or (shop.get("backroom_stock") as Array)[1]!=23:
        problems.append("JSON round-trip lost paid reserve inventory")
    var malformed: Dictionary = saved.duplicate(true)
    malformed["backroom_stock"][1]=24
    var snapshot: Dictionary = shop.call("_build_save_payload")
    if bool(shop.call("_apply_save_payload",malformed)) or snapshot!=shop.call("_build_save_payload"):
        problems.append("Malformed reserve mutated live state")
    var legacy: Dictionary = saved.duplicate(true)
    legacy.erase("backroom_stock")
    if not bool(shop.call("_apply_save_payload",legacy)) or int(shop.call("_backroom_total"))!=0 or (shop.get("stock") as Array)[0]!=1:
        problems.append("Legacy save did not preserve sales stock with empty reserve")
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("cash",0)
    (shop.get("backroom_stock") as Array)[0]=1
    if bool(shop.call("_is_stranded")):
        problems.append("Consignment recovery ignored already-paid reserve stock")
    shop.call("_new_game")
    _check_backroom_confirmation(shop,problems)
    print("BACKROOM QA: paid orders, held transfer, free refill, full shelf/warehouse rejection, UI modes, JSON and legacy saves")

func _check_backroom_confirmation(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("cash",200)
    shop.set("total_sales",20)
    shop.set("qa_enable_backroom_upgrades",true)
    shop.call("_toggle_desk")
    var backroom: Button = shop.get("desk_backroom_button")
    var tiers: Button = shop.get("desk_advanced_button")
    var purchase: Button = shop.get("desk_upgrade_button")
    var legend: Label = shop.get("desk_price_legend")
    backroom.pressed.emit()
    tiers.pressed.emit()
    var original: Dictionary = shop.call("_build_save_payload")
    if bool(shop.call("_commit_confirmed_backroom_upgrade")) or original!=shop.call("_build_save_payload"):
        problems.append("Unconfirmed player transaction was not rejected")
    if purchase.disabled or purchase.text!="TEST BUY $45":
        problems.append("Eligible internal expansion quote not exposed")
    purchase.pressed.emit()
    if purchase.text!="CONFIRM $45" or legend.text!="CONFIRM 36 SLOTS | $45\nCASH AFTER $155" or original!=shop.call("_build_save_payload"):
        problems.append("First confirmation must display quote without charge")
    tiers.pressed.emit()
    tiers.pressed.emit()
    if not (shop.get("desk_backroom_confirm_quote") as Dictionary).is_empty() or purchase.text!="TEST BUY $45":
        problems.append("Leaving preview did not cancel confirmation")
    purchase.pressed.emit()
    shop.set("cash",190)
    purchase.pressed.emit()
    if int(shop.get("cash"))!=190 or int(shop.get("backroom_persisted_level"))!=0 or legend.text!="CONFIRM 36 SLOTS | $45\nCASH AFTER $145":
        problems.append("Changed wallet did not require fresh confirmation")
    shop.set("qa_force_save_failure",true)
    purchase.pressed.emit()
    shop.set("qa_force_save_failure",false)
    if int(shop.get("cash"))!=190 or int(shop.get("day_cost"))!=int(original["day_cost"]) or int(shop.get("backroom_persisted_level"))!=0 or (shop.get("backroom_slots") as Array).size()!=24:
        problems.append("Failed confirmed expansion did not roll back")
    purchase.pressed.emit()
    purchase.pressed.emit()
    if int(shop.get("cash"))!=145 or int(shop.get("day_cost"))!=int(original["day_cost"])+45 or int(shop.get("backroom_persisted_level"))!=1 or (shop.get("backroom_slots") as Array).size()!=36 or purchase.text!="TEST BUY $85":
        problems.append("Confirmed first expansion did not charge once and build 36 slots")
    # The next rack replaces annex geometry. No purchase while occupied.
    var player: CharacterBody3D = shop.get("player")
    var safe_position: Vector3 = player.position
    player.position=Vector3(8.0,0.12,-11.95)
    shop.call("_refresh_ui")
    var occupied: Dictionary = shop.call("_build_save_payload")
    if not purchase.disabled or bool(shop.call("_commit_backroom_upgrade",2,85)):
        problems.append("Expansion allowed while player occupies annex")
    purchase.pressed.emit()
    if occupied!=shop.call("_build_save_payload") or (shop.get("backroom_slots") as Array).size()!=36:
        problems.append("Occupied annex purchase changed live data")
    player.position=safe_position
    player.velocity=Vector3.ZERO
    shop.call("_refresh_ui")
    purchase.pressed.emit()
    purchase.pressed.emit()
    if int(shop.get("cash"))!=60 or int(shop.get("day_cost"))!=int(original["day_cost"])+130 or int(shop.get("total_wholesale"))!=int(original["total_wholesale"]) or int(shop.get("backroom_persisted_level"))!=2 or (shop.get("backroom_slots") as Array).size()!=48 or not purchase.disabled:
        problems.append("Confirmed second expansion did not reach 48 slots or preserve wholesale")
    var expanded: Dictionary = shop.call("_build_save_payload")
    purchase.pressed.emit()
    if expanded!=shop.call("_build_save_payload"):
        problems.append("Maximum tier allowed another charge")
    shop.call("_new_game")
    shop.set("qa_enable_backroom_upgrades",false)
    shop.set("tutorial_active",false)
    shop.set("cash",200)
    shop.set("total_sales",20)
    var locked: Dictionary = shop.call("_build_save_payload")
    if bool(shop.call("_commit_backroom_upgrade",1,45)) or locked!=shop.call("_build_save_payload"):
        problems.append("Shared transaction bypassed disabled purchase permission")
    shop.call("_new_game")
    print("WAREHOUSE CONFIRMATION QA: gated quote, cancellation, stale quote, rollback, occupied annex and sequential purchase")

func _check_furniture_showroom(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var bays: Dictionary = shop.get("furniture_showroom")
    var stock: Array = shop.get("stock")
    var prices: Array = shop.get("prices")
    if bays.size() != 5:
        problems.append("Furniture showroom must contain five existing SKU bays")
        return
    for sku in [15,17,20,23,24]:
        if not bays.has(sku):
            problems.append("Missing furniture bay: %d" % sku)
            continue
        var bay: Dictionary = bays[sku]
        var body: StaticBody3D = bay["body"]
        var visual: Node3D = bay["visual"]
        var label: Label3D = bay["sign"]
        var collision: CollisionShape3D = bay["collision"]
        var mesh_bounds: AABB = shop.call("_preview_mesh_bounds",visual,visual.transform)
        if absf(mesh_bounds.position.y-0.045)>0.002 or mesh_bounds.size.x>0.822 or mesh_bounds.size.z>0.822:
            problems.append("Furniture floor contact or footprint mismatch: %d" % sku)
        if body.position.x-0.50<=-4.55 or body.position.x+0.53>=-0.35 or body.position.z-0.50<=2.35:
            problems.append("Furniture bay encroaches on protected aisle: %d" % sku)
        if int(shop.call("_shelf_from_view_collider",body))!=sku or visual.visible or not label.text.contains("OUT OF STOCK"):
            problems.append("Furniture empty state or exact SKU interaction failed: %d" % sku)
        var id: int = visual.get_instance_id()
        for quantity in [1,2,6,0]:
            stock[sku] = quantity
            var snapshot: Dictionary = shop.call("_build_save_payload")
            shop.call("_refresh_shelf",sku)
            if visual.visible!=(quantity>0) or visual.get_instance_id()!=id:
                problems.append("Furniture sample visibility/reuse failed: %d" % sku)
            if quantity>0 and (not label.text.contains("%d STOCK" % quantity) or not label.text.contains("$%d" % prices[sku])):
                problems.append("Furniture sample label stale: %d" % sku)
            if quantity==0 and not label.text.contains("OUT OF STOCK"):
                problems.append("Furniture sample remained stocked: %d" % sku)
            if snapshot!=shop.call("_build_save_payload") or int(shop.call("_shelf_inventory_count",shop.call("_product_shelf",sku)))!=quantity:
                problems.append("Floor sample changed shared stock: %d" % sku)
        stock[sku] = 1
        shop.call("_refresh_shelf",sku)
        shop.call("_change_price",sku,1)
        if not label.text.contains("$%d" % prices[sku]):
            problems.append("Furniture sample failed repricing: %d" % sku)
        await process_frame
        if collision.disabled:
            problems.append("Stocked furniture model has no physical collision: %d" % sku)
        stock[sku] = 0
        shop.call("_refresh_shelf",sku)
        await process_frame
        if not collision.disabled:
            problems.append("Empty showroom has invisible merchandise collision: %d" % sku)
    stock[24] = 2
    shop.call("_refresh_shelf",24)
    var saved: Dictionary = shop.call("_build_save_payload")
    shop.call("_new_game")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Furniture stock restore failed")
    else:
        shop.call("_recreate_shelf_views")
        var chair: Dictionary = bays[24]
        if not (chair["visual"] as Node3D).visible or not (chair["sign"] as Label3D).text.contains("2 STOCK"):
            problems.append("Restored showroom count stale")
    shop.call("_new_game")
    await process_frame
    for bay in bays.values():
        if (bay["visual"] as Node3D).visible or not (bay["collision"] as CollisionShape3D).disabled:
            problems.append("Fresh game retained furniture samples")
    # Contact masks are visual-only, reused and synchronized with stocked samples.
    var shadow_material: ShaderMaterial = shop.get("showroom_shadow_material")
    var shadow_mesh: PlaneMesh = shop.get("showroom_shadow_mesh")
    var old_shadow_contrast: bool = bool(shop.get("high_contrast"))
    var old_shadow_soft: bool = bool(shop.get("soft_lighting"))
    if shadow_material==null or shadow_mesh==null:
        problems.append("Shared showroom contact shadow resources missing")
    else:
        for sku in bays:
            var contact: MeshInstance3D = bays[sku]["contact_shadow"]
            if contact==null or contact.mesh!=shadow_mesh or contact.material_override!=shadow_material or contact.get_parent()!=bays[sku]["body"]:
                problems.append("Furniture contact shadow must share resources and move with display")
                continue
            if contact.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not is_equal_approx(contact.position.y,0.047) or contact.scale.x>0.88 or contact.scale.z>0.88:
                problems.append("Furniture contact shadow outside visual envelope")
            var contact_id: int=contact.get_instance_id()
            for quantity in [1,0]:
                stock[sku]=quantity
                shop.call("_refresh_shelf",sku)
                var before_shadow: Dictionary=shop.call("_build_save_payload")
                for contrast in [false,true]:
                    for soft in [false,true]:
                        shop.set("high_contrast",contrast)
                        shop.set("soft_lighting",soft)
                        shop.call("_sync_showroom_contact_shadows")
                        if contact.visible!=(quantity>0 and not contrast) or contact.get_instance_id()!=contact_id:
                            problems.append("Furniture contact shadow visibility or reuse failed")
                        if not is_equal_approx(float(shadow_material.get_shader_parameter("strength")),0.14 if soft else 0.22):
                            problems.append("Furniture contact shadow soft lighting mismatch")
                if before_shadow!=shop.call("_build_save_payload"):
                    problems.append("Contact shadows changed saved business state")
    shop.set("high_contrast",old_shadow_contrast)
    shop.set("soft_lighting",old_shadow_soft)
    shop.call("_sync_showroom_contact_shadows")
    print("CONTACT SHADOW QA: five bays, shared mesh/material, footprint, stock visibility, contrast, soft lighting and save invariants")
    # Exercise the three global wood presets with both accessibility modes.
    var original_finish: int = int(shop.get("retail_finish_index"))
    var original_contrast: bool = bool(shop.get("high_contrast"))
    var original_local: Array = shop.get("retail_local_finishes").duplicate()
    var plinth_ids: Dictionary = {}
    for sku in bays:
        var plinth: MeshInstance3D = bays[sku]["plinth"]
        plinth_ids[sku] = plinth.get_instance_id()
    for preset in range(3):
        shop.set("retail_finish_index",preset)
        for contrast in [false,true]:
            shop.set("high_contrast",contrast)
            var before_sync: Dictionary = shop.call("_build_save_payload")
            shop.call("_sync_retail_finish")
            var expected: Material = shop.get("shelf_wood_plain") if contrast else shop.get("shelf_wood_material")
            for sku in bays:
                var plinth: MeshInstance3D = bays[sku]["plinth"]
                if plinth.material_override != expected or plinth.get_instance_id() != plinth_ids[sku]:
                    problems.append("Furniture plinth finish or reuse mismatch: %d" % sku)
                if not plinth.mesh is BoxMesh or (plinth.mesh as BoxMesh).size != Vector3(0.95,0.09,0.95):
                    problems.append("Furniture plinth geometry changed: %d" % sku)
            if before_sync != shop.call("_build_save_payload"):
                problems.append("Showroom finish synchronization changed saved data")
            if original_local != shop.get("retail_local_finishes"):
                problems.append("Showroom finish altered local shelf overrides")
    shop.set("retail_finish_index",original_finish)
    shop.set("high_contrast",original_contrast)
    shop.call("_sync_retail_finish")
    # Both presets must occupy the identical five physical footprints.
    var chair_body: StaticBody3D = bays[24]["body"]
    var table_body: StaticBody3D = bays[15]["body"]
    var chair_home: Vector3 = chair_body.position
    var table_home: Vector3 = table_body.position
    var actor: CharacterBody3D = shop.get("player")
    var original_position: Vector3 = actor.position
    shop.set("tutorial_active",false)
    actor.position=Vector3(0,0,5.2)
    shop.set("qa_force_save_failure",true)
    if bool(shop.call("_cycle_showroom_layout")) or chair_body.position!=chair_home or int(shop.get("showroom_layout_index"))!=0:
        problems.append("Furniture layout failed save rollback")
    shop.set("qa_force_save_failure",false)
    actor.position=chair_home
    if bool(shop.call("_cycle_showroom_layout")) or chair_body.position!=chair_home:
        problems.append("Furniture layout changed around player")
    actor.position=Vector3(0,0,5.2)
    var original_stock: Array = shop.get("stock").duplicate()
    var original_cash: int = int(shop.get("cash"))
    var original_prices: Array = shop.get("prices").duplicate()
    if not bool(shop.call("_cycle_showroom_layout")) or chair_body.position!=table_home or table_body.position!=chair_home:
        problems.append("Furniture layout did not swap the intended bays")
    if int(shop.call("_shelf_from_view_collider",chair_body))!=24 or int(shop.call("_shelf_from_view_collider",table_body))!=15:
        problems.append("Furniture layout lost exact SKU interaction")
    if original_cash!=int(shop.get("cash")) or original_stock!=shop.get("stock") or original_prices!=shop.get("prices"):
        problems.append("Furniture layout changed stock, price or cash")
    var layout_save: Dictionary = shop.call("_build_save_payload")
    shop.call("_new_game")
    if chair_body.position!=chair_home or table_body.position!=table_home:
        problems.append("New game retained customized showroom layout")
    if not bool(shop.call("_apply_save_payload",layout_save)):
        problems.append("Furniture layout save restore failed")
    shop.call("_recreate_shelf_views")
    if chair_body.position!=table_home or table_body.position!=chair_home:
        problems.append("Furniture layout positions not restored")
    layout_save.erase("showroom_layout_index")
    if not bool(shop.call("_apply_save_payload",layout_save)):
        problems.append("Legacy furniture layout save rejected")
    shop.call("_recreate_shelf_views")
    if chair_body.position!=chair_home or table_body.position!=table_home:
        problems.append("Legacy save did not restore classic furniture layout")
    layout_save["showroom_layout_index"]=99
    shop.call("_apply_save_payload",layout_save)
    shop.call("_recreate_shelf_views")
    if int(shop.get("showroom_layout_index"))!=0 or chair_body.position!=chair_home:
        problems.append("Invalid furniture layout was not rejected")
    # The third layout must reuse the same five footprints and retain SKU identity.
    actor.position=Vector3(0,0,5.2)
    var lamp_body: StaticBody3D=bays[20]["body"]
    var lamp_home: Vector3=lamp_body.position
    var homes: Array=[]
    var model_ids: Dictionary={}
    for sku in bays:
        homes.append(bays[sku]["home_position"])
        model_ids[sku]=(bays[sku]["visual"] as Node3D).get_instance_id()
    if not bool(shop.call("_cycle_showroom_layout")):
        problems.append("Chair layout could not be selected before lamp layout")
    actor.position=lamp_home
    if bool(shop.call("_cycle_showroom_layout")) or int(shop.get("showroom_layout_index"))!=1:
        problems.append("Lamp layout changed while player occupied lamp bay")
    actor.position=Vector3(0,0,5.2)
    var before_lamp: Dictionary=shop.call("_build_save_payload")
    shop.set("qa_force_save_failure",true)
    var lamp_failed: bool=shop.call("_cycle_showroom_layout")
    shop.set("qa_force_save_failure",false)
    if lamp_failed or int(shop.get("showroom_layout_index"))!=1 or lamp_body.position!=lamp_home or chair_body.position!=table_home:
        problems.append("Lamp layout failed save rollback")
    if not bool(shop.call("_cycle_showroom_layout")) or int(shop.get("showroom_layout_index"))!=2 or lamp_body.position!=chair_home or chair_body.position!=lamp_home or table_body.position!=table_home:
        problems.append("Lamp focus layout did not move the intended bays")
    var occupied: Array=[]
    for sku in bays:
        var body: StaticBody3D=bays[sku]["body"]
        if body.position in occupied or body.position not in homes or int(shop.call("_shelf_from_view_collider",body))!=int(sku) or (bays[sku]["visual"] as Node3D).get_instance_id()!=model_ids[sku]:
            problems.append("Lamp focus layout altered footprint or SKU identity")
        occupied.append(body.position)
    var lamp_save: Dictionary=shop.call("_build_save_payload")
    var comparable: Dictionary=lamp_save.duplicate(true)
    for key in ["showroom_layout_index","notice_history"]:
        before_lamp.erase(key)
        comparable.erase(key)
    if comparable!=before_lamp:
        problems.append("Lamp focus layout altered unrelated save fields")
    if not bool(shop.call("_cycle_showroom_layout")) or int(shop.get("showroom_layout_index"))!=0 or lamp_body.position!=lamp_home or chair_body.position!=chair_home:
        problems.append("Third layout did not cycle back to classic")
    if not bool(shop.call("_apply_save_payload",lamp_save)):
        problems.append("Lamp focus save rejected")
    else:
        shop.call("_recreate_shelf_views")
        if int(shop.get("showroom_layout_index"))!=2 or lamp_body.position!=chair_home or chair_body.position!=lamp_home:
            problems.append("Lamp focus layout not restored from save")
    actor.position=original_position
    shop.call("_new_game")
    await process_frame
    print("FURNITURE SHOWROOM QA: five SKU bays, stock, exact interaction, footprint, price, collision, reuse, material combinations, three layouts, save rollback and legacy restore")

func _check_retail_slot_prices(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var labels: Array = shop.get("retail_slot_labels")
    var rails: Array = shop.get("retail_slot_rails")
    var holders: Array = shop.get("product_visuals")
    var stock: Array = shop.get("stock")
    var prices: Array = shop.get("prices")
    var paper: ShaderMaterial = shop.get("retail_slot_paper")
    var plain: StandardMaterial3D = shop.get("retail_slot_plain")
    var old_contrast: bool = bool(shop.get("high_contrast"))
    if labels.size()!=9 or rails.size()!=18 or paper==null or plain==null:
        problems.append("Missing modular retail price strips or shared finish")
        return
    for sku in [0,9,18]:
        stock[sku]=2
    shop.call("_refresh_shelf",0)
    var before: Dictionary = shop.call("_build_save_payload")
    var ids: Array[int] = []
    for row in labels:
        if row.size()!=6:
            problems.append("Each fixture must expose six price positions")
        for label in row:
            ids.append(label.get_instance_id())
    var tech_panels: Array = shop.get("retail_tech_panels")
    var tech_painted: StandardMaterial3D = shop.get("retail_tech_painted")
    var tech_plain: StandardMaterial3D = shop.get("retail_tech_plain")
    if tech_panels.size()!=12 or tech_painted==null or tech_plain==null:
        problems.append("Expected shared finish on twelve tech bench panels")
    elif not is_equal_approx(tech_painted.roughness,0.62) or not is_zero_approx(tech_painted.metallic):
        problems.append("Tech bench painted finish must remain dielectric")
    for slot in range(holders.size()):
        var body: Node3D = holders[slot].get_parent() as Node3D
        var profile: String = str(body.get_meta("fixture_profile",""))
        for tier in range(2):
            var board: Node3D = body.get_node_or_null("ShelfBoardUpper" if tier==0 else "ShelfBoardLower") as Node3D
            var cell: Vector3 = shop.call("_fixture_cell_layout",profile,tier*3)
            if board==null or absf(board.position.y+0.045-cell.y)>0.001:
                problems.append("Modular board must follow the corresponding support datum")
            var strip: Node3D = body.get_node_or_null("SlotPriceStrip%d" % tier) as Node3D
            if strip==null or absf(strip.position.y-(cell.y-(0.155 if tier==0 else 0.045)))>0.001:
                problems.append("Retail strip does not follow module datum")
    var seen: Array[int] = []
    var visual_ids: Array[int] = []
    for visual in holders[0].get_children():
        var offset: int = int(visual.get_meta("fixture_slot",-1))
        var sku: int = int(visual.get_meta("stock_sku",-1))
        visual_ids.append(visual.get_instance_id())
        if offset<0 or offset>=6 or offset in seen:
            problems.append("Retail price test encountered invalid slot")
            continue
        seen.append(offset)
        var tag: Label3D = labels[0][offset]
        if not tag.visible or int(tag.get_meta("stock_sku",-1))!=sku or tag.text!="#%02d  $%d" % [sku+1,prices[sku]]:
            problems.append("Retail price must identify actual SKU and current price")
    if seen.size()!=6 or ids.size()!=54:
        problems.append("Retail cell capacity or price position count mismatch")
    for contrast in [false,true,false]:
        shop.set("high_contrast",contrast)
        shop.call("_sync_retail_slot_finish")
        for rail in rails:
            if rail.material_override!=(plain if contrast else paper):
                problems.append("Retail paper comfort switch failed")
        for panel in tech_panels:
            if panel.material_override!=(tech_plain if contrast else tech_painted):
                problems.append("Tech panel comfort switch failed")
    shop.set("high_contrast",old_contrast)
    shop.call("_sync_retail_slot_finish")
    if before!=shop.call("_build_save_payload"):
        problems.append("Retail material switches mutated saved business state")
    prices[9]+=3
    shop.call("_refresh_shelf_price_tag",0)
    var after_ids: Array[int] = []
    for visual in holders[0].get_children():
        after_ids.append(visual.get_instance_id())
        var offset: int = int(visual.get_meta("fixture_slot",-1))
        var sku: int = int(visual.get_meta("stock_sku",-1))
        if (labels[0][offset] as Label3D).text!="#%02d  $%d" % [sku+1,prices[sku]]:
            problems.append("Repriced SKU did not update the shelf label")
    if visual_ids!=after_ids:
        problems.append("Repricing rebuilt stock models")
    stock[9]=0
    shop.call("_refresh_shelf",9)
    var active: int = 0
    var repeated: Array[int] = []
    for row in labels:
        for label in row:
            repeated.append(label.get_instance_id())
            if label.visible:
                active+=1
                if int(label.get_meta("stock_sku",-1))==9:
                    problems.append("Removed merchandise retained a price label")
    if active!=4 or ids!=repeated:
        problems.append("Retail labels failed to follow stock changes or reuse nodes")
    shop.call("_new_game")
    print("RETAIL PLANOGRAM QA: 54 positions, 18 strips, mixed SKU prices, contrast, repricing, removal and stock preservation")

func _check_adjustable_fixture(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var shelves: Array = shop.get("shelves")
    var stock: Array = shop.get("stock")
    var holders: Array = shop.get("product_visuals")
    var supports: Array = shop.get("retail_support_meshes")
    var finish: StandardMaterial3D = shop.get("retail_support_material")
    var plain: StandardMaterial3D = shop.get("retail_support_plain")
    var old_contrast: bool = bool(shop.get("high_contrast"))
    if supports.size()!=8 or finish==null or plain==null:
        problems.append("Adjustable fixtures must share eight riser meshes and finish")
        return
    var body: Node3D = shelves[2]
    var board: Node3D = body.get_node("ShelfBoardUpper")
    var rail: Node3D = body.get_node("SlotPriceStrip0")
    var risers: Node3D = body.get_node("RaisedShelfSupports")
    var guide: Label3D = body.get_node("EmptyLayoutGuide")
    var saved_before: Dictionary = shop.call("_build_save_payload")
    if risers.visible or not guide.visible:
        problems.append("Fresh empty open display has wrong default layout")
    if not bool(shop.call("_toggle_empty_fixture",2)):
        problems.append("Could not raise an empty open display")
        return
    var raised: Dictionary = shop.call("_build_save_payload")
    if raised.get("retail_raised_slots")!=[2] or not risers.visible or not is_equal_approx(board.position.y,0.12) or not is_equal_approx(rail.position.y,0.01):
        problems.append("Raised shelf board, strip, saved preset or supports out of sync")
    saved_before.erase("retail_raised_slots")
    saved_before.erase("notice_history")
    var after: Dictionary = raised.duplicate(true)
    after.erase("retail_raised_slots")
    after.erase("notice_history")
    if after!=saved_before:
        problems.append("Free height change modified business state")
    if bool(shop.call("_toggle_empty_fixture",0)):
        problems.append("Non-adjustable tech bench accepted layout change")
    stock[20]=1
    shop.call("_refresh_shelf",20)
    if guide.visible or bool(shop.call("_toggle_empty_fixture",2)):
        problems.append("Occupied display must not change its height")
    for visual in holders[2].get_children():
        var offset: int = int(visual.get_meta("fixture_slot",-1))
        var cell: Vector3 = shop.call("_fixture_cell_layout","open_display",offset,true)
        var bounds: AABB = shop.call("_preview_mesh_bounds",visual,visual.transform)
        if absf(bounds.position.y-cell.y)>0.002 or bounds.size.y>cell.z+0.002:
            problems.append("Raised layout lost merchandise contact or clearance")
    for contrast in [false,true,false]:
        shop.set("high_contrast",contrast)
        shop.call("_sync_retail_slot_finish")
        for support in supports:
            if support.material_override!=(plain if contrast else finish):
                problems.append("Adjustable support comfort finish failed")
    shop.set("high_contrast",old_contrast)
    shop.call("_sync_retail_slot_finish")
    var snapshot: Dictionary = shop.call("_build_save_payload")
    shop.call("_new_game")
    if risers.visible or not is_equal_approx(board.position.y,-0.03):
        problems.append("New game did not restore standard layout")
    if not bool(shop.call("_apply_save_payload",snapshot)):
        problems.append("Raised layout save could not be applied")
    else:
        shop.call("_recreate_shelf_views")
        if not risers.visible or not is_equal_approx(board.position.y,0.12) or (shop.get("stock") as Array)[20]!=1:
            problems.append("Saved raised display or its stock not restored")
    snapshot.erase("retail_raised_slots")
    if not bool(shop.call("_apply_save_payload",snapshot)):
        problems.append("Legacy save missing optional layout rejected")
    else:
        shop.call("_recreate_shelf_views")
        if risers.visible or not is_equal_approx(board.position.y,-0.03):
            problems.append("Legacy save did not restore default shelf")
    shop.call("_new_game")
    print("ADJUSTABLE FIXTURE QA: free empty-only height change, geometry, shared risers, comfort, save and legacy default")

func _check_size_aware_and_product_finish(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var occupied: Array[int] = []
    var tall := AABB(Vector3.ZERO,Vector3(0.3,0.90,0.3))
    var short_item := AABB(Vector3.ZERO,Vector3(0.3,0.40,0.3))
    var preference: Array = [0,1,2,3,4,5]
    if int(shop.call("_select_raised_fixture_cell",tall,preference,occupied))!=3:
        problems.append("Raised layout should prefer a cell that preserves tall model scale")
    if int(shop.call("_select_raised_fixture_cell",short_item,preference,occupied))!=0:
        problems.append("Equal fit should preserve standard cell preference")
    occupied.assign([3,4,5])
    if int(shop.call("_select_raised_fixture_cell",tall,preference,occupied))!=0:
        problems.append("Size-aware allocation must skip occupied cells")
    var root := Node3D.new()
    shop.add_child(root)
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var before: Dictionary = shop.call("_build_save_payload")
    shop.set("high_contrast",false)
    var keys: Array = ["expanded/computerKeyboard","expanded/computerKeyboard","kitchenCoffeeMachine","pottedPlant","pottedPlant","kitchenBlender","kitchenBlender"]
    var expected_counts: Dictionary = {"expanded/computerKeyboard":2,"kitchenCoffeeMachine":1,"pottedPlant":2,"kitchenBlender":1}
    var expected_roughness: Dictionary = {"expanded/computerKeyboard":0.52,"kitchenCoffeeMachine":0.24,"pottedPlant":0.32,"kitchenBlender":0.60}
    var shared: Dictionary = {}
    var finish_nodes: Array[MeshInstance3D] = []
    for file in keys:
        var model: Node3D = shop.call("_model",root,file,Vector3.ZERO,1.0)
        var surface_count: int = 0
        for node in model.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D = node as MeshInstance3D
            var finishes: Dictionary = mesh.get_meta("product_surface_finishes",{})
            if not finishes.is_empty():
                finish_nodes.append(mesh)
            for i in range(mesh.mesh.get_surface_count()):
                if not finishes.has(i):
                    if mesh.get_surface_override_material(i)!=null:
                        problems.append("Unaudited product surface must remain unchanged")
                    continue
                surface_count+=1
                var original: StandardMaterial3D = mesh.mesh.surface_get_material(i) as StandardMaterial3D
                var refined: StandardMaterial3D = finishes[i] as StandardMaterial3D
                if original==null or refined==null:
                    problems.append("Product finish must preserve original material")
                    continue
                if original==refined or not is_equal_approx(original.roughness,1.0) or original.albedo_color!=refined.albedo_color:
                    problems.append("Product finish modified original GLB material or color")
                if not is_equal_approx(refined.roughness,float(expected_roughness[file])) or not is_zero_approx(refined.metallic):
                    problems.append("Incorrect plastic or ceramic finish")
                if file=="pottedPlant" and original.resource_name.to_lower() not in ["wood","wooddark"]:
                    problems.append("Ceramic pot finish leaked onto plant foliage")
                if file=="kitchenBlender" and (str(mesh.name).to_lower()!="blendertop" or original.resource_name.to_lower()!="metalmedium"):
                    problems.append("Blender finish leaked outside lid")
                if file in ["pottedPlant","kitchenBlender"] and refined.shading_mode!=BaseMaterial3D.SHADING_MODE_PER_PIXEL:
                    problems.append("New material must respond to lighting")
                if mesh.get_surface_override_material(i)!=refined:
                    problems.append("Product finish not applied to audited slot")
                var key: String = file+":"+original.resource_name
                if shared.has(key) and shared[key]!=refined:
                    problems.append("Repeated product model should reuse surface finish")
                shared[key]=refined
        if surface_count!=int(expected_counts[file]):
            problems.append("Unexpected audited surface coverage for "+file)
    for contrast in [true,false]:
        shop.set("high_contrast",contrast)
        shop.call("_sync_product_surface_finishes")
        for mesh in finish_nodes:
            var finishes: Dictionary = mesh.get_meta("product_surface_finishes")
            for i in finishes:
                var expected: Material = null if contrast else finishes[i]
                if mesh.get_surface_override_material(int(i))!=expected:
                    problems.append("Product finish accessibility fallback failed")
    shop.set("high_contrast",old_contrast)
    shop.call("_sync_product_surface_finishes")
    root.free()
    if before!=shop.call("_build_save_payload"):
        problems.append("Cosmetic product finishes changed business save")
    shop.call("_new_game")
    print("SIZE-AWARE PLACEMENT AND MAT-06 QA: slot scale, occupancy, audited GLB surfaces, material reuse, original colors and comfort")

func _route_length(start: Vector3, points: Array[Vector3]) -> float:
    var length: float = 0.0
    var previous: Vector3 = start
    for point in points:
        length+=previous.distance_to(point)
        previous=point
    return length

func _check_route_and_lamp_finish(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_soft: bool = bool(shop.get("soft_lighting"))
    var before: Dictionary = shop.call("_build_save_payload")
    var points: Array[Vector3] = [Vector3.ZERO,Vector3(0,0,1),Vector3(0,0,2),Vector3(0,0,2),Vector3(1,0,2),Vector3(2,0,2),Vector3(1,0,2)]
    var compact: Array[Vector3] = shop.call("_compact_shop_route",Vector3.ZERO,points)
    if compact!=[Vector3(0,0,2),Vector3(2,0,2),Vector3(1,0,2)]:
        problems.append("Route compaction must retain corners and reversals")
    if not is_equal_approx(_route_length(Vector3.ZERO,points),_route_length(Vector3.ZERO,compact)):
        problems.append("Route compaction changed walking distance")
    # Test all 81 existing display-to-display route combinations.
    var visitor := Node3D.new()
    (shop.get("world") as Node3D).add_child(visitor)
    shop.set("customer",visitor)
    var targets: Dictionary = {}
    for sku in range(27):
        targets[int(shop.call("_product_shelf",sku))]=sku
    var cases: int = 0
    for source in range(9):
        var start: Vector3 = shop.call("_customer_shelf_arrival",source)
        for dest in range(9):
            visitor.position=start
            shop.set("customer_target",targets[dest])
            shop.call("_route_customer_to_shelf",source)
            var actual: Array[Vector3] = shop.get("customer_route")
            var end: Vector3 = shop.call("_customer_shelf_arrival",dest)
            var expected: Array[Vector3] = []
            if source!=dest:
                if source==5:
                    expected.append(Vector3(-4.9,0,2.0))
                    expected.append(Vector3(0,0,2.0))
                else:
                    expected.append(Vector3(0,0,start.z))
                if dest==5:
                    expected.append(Vector3(0,0,2.0))
                    expected.append(Vector3(-4.9,0,2.0))
                else:
                    expected.append(Vector3(0,0,end.z))
                expected.append(end)
            if actual.size()>expected.size() or not is_equal_approx(_route_length(start,actual),_route_length(start,expected)):
                problems.append("Display route length changed %d to %d" % [source,dest])
            if source==dest:
                if not actual.is_empty():
                    problems.append("Same-shelf request should not leave display")
            elif actual.is_empty() or not actual.back().is_equal_approx(end):
                problems.append("Display route lost destination")
            var previous: Vector3 = start
            for point in actual:
                if point.distance_squared_to(previous)<=0.00000001:
                    problems.append("Redundant route waypoint survived")
                previous=point
            cases+=1
    shop.call("_dismiss_customer")
    var lamps: Array = shop.get("shop_lamps")
    var shades: Array = shop.get("shop_lamp_shades")
    var refined: StandardMaterial3D = shop.get("shop_lamp_shade_finish")
    var plain: StandardMaterial3D = shop.get("shop_lamp_shade_plain")
    if lamps.size()!=3 or shades.size()!=3 or refined==null or plain==null:
        problems.append("Three existing lamps must reuse one shade finish")
    else:
        for contrast in [false,true,false]:
            shop.set("high_contrast",contrast)
            shop.call("_sync_shop_lamp_shades")
            for shade in shades:
                if shade.material_override!=(plain if contrast else refined):
                    problems.append("Lamp shade comfort fallback failed")
        if not is_equal_approx(refined.roughness,0.62) or not is_zero_approx(refined.metallic):
            problems.append("Lamp shade dielectric finish mismatch")
        for soft in [false,true]:
            shop.set("soft_lighting",soft)
            shop.call("_apply_day_atmosphere")
            for lamp in lamps:
                if lamp.shadow_enabled or not is_equal_approx(lamp.omni_range,10.4) or not is_equal_approx(lamp.omni_attenuation,1.10) or not is_equal_approx(lamp.light_energy,float(lamp.get_meta("normal_energy"))*(0.78 if soft else 1.0)):
                    problems.append("Lamp range, attenuation, shadow budget or soft mode changed")
    shop.set("high_contrast",old_contrast)
    shop.set("soft_lighting",old_soft)
    shop.call("_sync_shop_lamp_shades")
    shop.call("_apply_day_atmosphere")
    if cases!=81 or before!=shop.call("_build_save_payload"):
        problems.append("Route and lamp checks must preserve saved business state")
    shop.call("_new_game")
    print("ROUTE AND LAMP QA: 81 display paths, preserved corners, lengths, destination, static shared shade finish and soft lighting")

# Theme lighting must preserve the fixed light budget and comfort preferences.
func _check_interior_lamp_palettes(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var old_contrast: bool=bool(shop.get("high_contrast"))
    var old_soft: bool=bool(shop.get("soft_lighting"))
    var lamps: Array=shop.get("shop_lamps")
    var shades: Array=shop.get("shop_lamp_shades")
    var finish: StandardMaterial3D=shop.get("shop_lamp_shade_finish")
    var plain: StandardMaterial3D=shop.get("shop_lamp_shade_plain")
    if lamps.size()!=3 or shades.size()!=3 or finish==null or plain==null:
        problems.append("Interior lamp palette resources incomplete")
        return
    var tints: Array[Color]=[Color("fff0d8"),Color("fff4e5"),Color("ffe8cb"),Color("f5f4ed")]
    var shade_tints: Array[Color]=[Color("f1dfba"),Color("e5e5cd"),Color("e8cba3"),Color("dce5e3")]
    var ids: Array[int]=[]
    var poses: Array[Transform3D]=[]
    for lamp in lamps:
        ids.append(lamp.get_instance_id())
        poses.append(lamp.global_transform)
    var saved: Dictionary=shop.call("_build_save_payload")
    for style in [1,2,3,0]:
        if not bool(shop.call("_preview_decoration_finish","accessory")):
            problems.append("Interior lamp theme preview rejected")
        for contrast in [false,true]:
            shop.set("high_contrast",contrast)
            for soft in [false,true]:
                shop.set("soft_lighting",soft)
                shop.call("_sync_shop_lamp_shades")
                shop.call("_apply_day_atmosphere")
                var expected: Color=tints[0] if contrast else (tints[0].lerp(tints[style],0.5) if soft else tints[style])
                for i in range(lamps.size()):
                    var lamp: OmniLight3D=lamps[i]
                    if not lamp.light_color.is_equal_approx(expected) or lamp.get_instance_id()!=ids[i] or lamp.global_transform!=poses[i]:
                        problems.append("Interior lamp tint or reuse mismatch")
                    if lamp.shadow_enabled or not is_equal_approx(lamp.omni_range,10.4) or not is_equal_approx(lamp.omni_attenuation,1.10) or not is_equal_approx(lamp.light_energy,float(lamp.get_meta("normal_energy"))*(0.78 if soft else 1.0)):
                        problems.append("Interior lamp theme changed light budget")
                for shade in shades:
                    if shade.material_override!=(plain if contrast else finish):
                        problems.append("Interior lamp comfort shade mismatch")
                if finish.albedo_color!=shade_tints[style] or plain.albedo_color!=shade_tints[0]:
                    problems.append("Interior lamp shade tint mismatch")
        if saved!=shop.call("_build_save_payload"):
            problems.append("Interior lamp preview changed saved data")
    shop.set("high_contrast",false)
    shop.set("soft_lighting",false)
    shop.call("_preview_decoration_finish","accessory")
    shop.set("qa_force_save_failure",true)
    var accepted: bool=shop.call("_apply_decoration_preview")
    shop.set("qa_force_save_failure",false)
    if accepted or not bool(shop.get("decoration_preview_active")):
        problems.append("Interior lamp draft lost after failed save")
    for lamp in lamps:
        if not lamp.light_color.is_equal_approx(tints[1]):
            problems.append("Failed save did not preserve lamp draft")
    shop.call("_cancel_decoration_preview")
    for lamp in lamps:
        if not lamp.light_color.is_equal_approx(tints[0]):
            problems.append("Cancelled lamp preview did not restore tint")
    shop.set("high_contrast",old_contrast)
    shop.set("soft_lighting",old_soft)
    shop.call("_sync_shop_lamp_shades")
    shop.call("_apply_day_atmosphere")
    shop.call("_new_game")
    print("INTERIOR LAMP QA: four themes, comfort priority, static budget, shade reuse, failed save and cancellation")

# Exercise real light nodes, not just a duplicated profile calculation.
func _check_material_highlight_profiles(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var old_soft: bool=bool(shop.get("soft_lighting"))
    var old_contrast: bool=bool(shop.get("high_contrast"))
    var old_event: String=str(shop.get("day_event_id"))
    var sunlight: DirectionalLight3D=shop.get("sunlight_light")
    var lamps: Array=shop.get("shop_lamps")
    if sunlight==null or lamps.size()!=3:
        problems.append("Material highlight light fixtures missing")
        return
    var ids: Array[int]=[]
    for lamp in lamps:
        ids.append(lamp.get_instance_id())
    for rainy in [false,true]:
        shop.set("day_event_id","rain" if rainy else old_event)
        var before: Dictionary=shop.call("_build_save_payload")
        var rng_before: int=(shop.get("rng") as RandomNumberGenerator).state
        for soft in [false,true]:
            shop.set("soft_lighting",soft)
            for contrast in [false,true]:
                shop.set("high_contrast",contrast)
                shop.call("_apply_day_atmosphere")
                var wet: bool=bool(shop.get("playing")) and str(shop.get("day_event_id"))=="rain"
                var expected_sun: float=0.25 if contrast else ((0.38 if wet else 0.55) if soft else (0.55 if wet else 0.78))
                var expected_lamp: float=0.20 if contrast else (0.35 if soft else 0.60)
                if not is_equal_approx(sunlight.light_specular,expected_sun):
                    problems.append("Material highlight sunlight profile mismatch")
                if not is_equal_approx(sunlight.light_energy,(0.72 if soft else 0.95)*(0.88 if wet else 1.0)):
                    problems.append("Material highlight changed sunlight energy")
                for i in range(lamps.size()):
                    var lamp: OmniLight3D=lamps[i]
                    if lamp.get_instance_id()!=ids[i] or lamp.shadow_enabled:
                        problems.append("Material highlight changed existing fixture")
                    if not is_equal_approx(lamp.light_specular,expected_lamp):
                        problems.append("Material highlight retail lamp profile mismatch")
                    if not is_equal_approx(lamp.light_energy,float(lamp.get_meta("normal_energy"))*(0.78 if soft else 1.0)):
                        problems.append("Material highlight changed retail lamp energy")
        if before!=shop.call("_build_save_payload") or rng_before!=(shop.get("rng") as RandomNumberGenerator).state:
            problems.append("Material highlight altered saved economy or RNG")
    shop.set("day_event_id",old_event)
    shop.set("soft_lighting",old_soft)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_day_atmosphere")
    shop.call("_new_game")
    print("MATERIAL HIGHLIGHT QA: weather and comfort profiles, unchanged light energy, fixture reuse and saved economy")

func _check_interior_finishes(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var materials: Dictionary=shop.get("interior_finish_materials")
    var surfaces: Dictionary=shop.get("interior_surfaces")
    var wall: StaticBody3D=shop.get("interior_wall_board")
    var floor_board: StaticBody3D=shop.get("interior_floor_board")
    if materials.size()!=5 or surfaces.size()!=5 or wall==null or floor_board==null:
        problems.append("Interior controls or shared materials missing")
        return
    var expected_counts: Dictionary={"wall":7,"inset":3,"floor_base":1,"floor_dark":23,"floor_light":8}
    var transforms: Dictionary={}
    for kind in expected_counts:
        if (surfaces.get(kind,[]) as Array).size()!=int(expected_counts[kind]):
            problems.append("Interior architecture surface count mismatch: "+str(kind))
        for node in surfaces.get(kind,[]):
            var mesh: MeshInstance3D=node as MeshInstance3D
            transforms[mesh.get_instance_id()]=mesh.global_transform
    var floor_batches: Array=shop.get("interior_floor_batches")
    var batch_counts: Dictionary={"floor_dark":0,"floor_light":0}
    var batch_transforms: Dictionary={"floor_dark":[],"floor_light":[]}
    if floor_batches.size()!=8:
        problems.append("DEV 133 expected eight spatial floor batches")
    for node in floor_batches:
        var batch: MultiMeshInstance3D=node as MultiMeshInstance3D
        var kind: String=str(batch.get_meta("floor_finish_kind",""))
        if not batch_counts.has(kind) or batch.multimesh==null or not batch.visible:
            problems.append("DEV 133 invalid floor batch")
            continue
        if batch.material_override!=materials[kind] or batch.multimesh.mesh==null:
            problems.append("DEV 133 floor material or geometry mismatch")
        batch_counts[kind]+=batch.multimesh.instance_count
        var submitted: Array= batch.get_meta("floor_submitted_transforms",[])
        if submitted.size()!=batch.multimesh.instance_count:
            problems.append("DEV 134 floor submitted transform count mismatch")
            continue
        for i in range(submitted.size()):
            var pose: Transform3D=submitted[i]
            # Real renderer readback is independently required by the Windows
            # visual audit; native headless tests check the submitted CPU plan.
            if DisplayServer.get_name()!="headless" and not pose.is_equal_approx(batch.multimesh.get_instance_transform(i)):
                problems.append("DEV 134 rendered floor transform differs from submitted pose")
            (batch_transforms[kind] as Array).append(batch.global_transform*pose)
    for kind in batch_counts:
        if int(batch_counts[kind])!=int(expected_counts[kind]):
            problems.append("DEV 133 floor instance count mismatch")
        var unmatched: Array=(batch_transforms[kind] as Array).duplicate()
        for source in surfaces[kind]:
            var visual: MeshInstance3D=source as MeshInstance3D
            if visual.visible:
                problems.append("DEV 133 duplicated floor rendering")
            var match_index: int=-1
            for i in range(unmatched.size()):
                if visual.global_transform.is_equal_approx(unmatched[i]):
                    match_index=i
                    break
            if match_index<0:
                problems.append("DEV 133 floor instance moved")
            else:
                unmatched.remove_at(match_index)
        if not unmatched.is_empty():
            problems.append("DEV 133 unmatched floor transforms")
    var floor_saved: Dictionary=shop.call("_build_save_payload")
    for enabled in [false,true]:
        shop.call("_set_floor_plank_batching",enabled)
        for batch in floor_batches:
            if (batch as MultiMeshInstance3D).visible!=enabled:
                problems.append("DEV 133 batch visibility toggle failed")
        for kind in batch_counts:
            for source in surfaces[kind]:
                if (source as MeshInstance3D).visible==enabled:
                    problems.append("DEV 133 reference visibility toggle failed")
        if floor_saved!=shop.call("_build_save_payload"):
            problems.append("DEV 133 visibility changed saved commerce state")
    print("DEV 134 FLOOR QA: 31 submitted transforms, eight batches, shared finishes, exclusive visibility and unchanged save")
    var board_cache: Dictionary=shop.get("retail_board_mesh_cache")
    var boards: Array=shop.get("shelf_wood_meshes")
    var unique_board_ids: Dictionary={}
    for node in boards:
        var board: MeshInstance3D=node as MeshInstance3D
        var box: BoxMesh=board.mesh as BoxMesh
        if box==null or board_cache.get(box.size)!=box:
            problems.append("DEV 134 retail board geometry cache mismatch")
            continue
        unique_board_ids[box.get_instance_id()]=true
    if boards.size()!=27 or unique_board_ids.size()!=2 or board_cache.size()!=2:
        problems.append("DEV 134 expected 27 board nodes sharing two geometry resources")
    print("DEV 134 RETAIL BOARD QA: nodes=",boards.size()," unique_meshes=",unique_board_ids.size())
    var world: Node3D=shop.get("world")
    var backroom_floor: Node=world.find_child("StockroomFloor",true,false)
    var reserve_material: Material=null
    if backroom_floor!=null:
        var reserve_mesh: MeshInstance3D=backroom_floor.get_child(backroom_floor.get_child_count()-1) as MeshInstance3D
        reserve_material=reserve_mesh.material_override
    var reserve_color: Color=Color.WHITE
    if reserve_material is StandardMaterial3D:
        reserve_color=(reserve_material as StandardMaterial3D).albedo_color
    var stock: Array=shop.get("stock")
    stock[0]=2
    shop.call("_refresh_shelf",0)
    var player: CharacterBody3D=shop.get("player")
    var original_position: Vector3=player.position
    var original_rotation: Vector3=player.rotation
    var head: Node3D=shop.get("head")
    var original_head: Vector3=head.rotation
    for board in [wall,floor_board]:
        player.position=Vector3(6.65,0.12,board.position.z)
        player.rotation=Vector3(0,-PI/2.0,0)
        head.rotation=Vector3.ZERO
        await physics_frame
        await physics_frame
        if shop.call("_query_view_collider")!=board:
            problems.append("Interior control is not reachable by view ray")
        else:
            shop.call("_interact_shelf")
    if not bool(shop.call("_apply_decoration_preview")) or int(shop.get("interior_wall_index"))!=1 or int(shop.get("interior_floor_index"))!=1:
        problems.append("Interior controls did not independently preview and apply")
    player.position=original_position
    player.rotation=original_rotation
    head.rotation=original_head
    var before: Dictionary=shop.call("_build_save_payload")
    var wall_colors: Array[Color]=[Color("efe8dc"),Color("c5d0bd"),Color("ddc2bc"),Color("c3d0d5")]
    var floor_colors: Array[Color]=[Color("ad805e"),Color("a58b6a"),Color("ab9f89"),Color("805e4b")]
    var floor_base: Array[Color]=[Color("a57754"),Color("987c59"),Color("9a907c"),Color("6f5040")]
    var floor_light: Array[Color]=[Color("bd8a63"),Color("b59876"),Color("baad95"),Color("916e55")]
    for preset in [1,2,3,0]:
        if int(shop.get("interior_wall_index"))!=preset or int(shop.get("interior_floor_index"))!=preset:
            problems.append("Interior preset cycle mismatch")
        if (materials["wall"] as StandardMaterial3D).albedo_color!=wall_colors[preset] or (materials["floor_dark"] as StandardMaterial3D).albedo_color!=floor_colors[preset]:
            problems.append("Interior preset color mismatch")
        if (materials["floor_base"] as StandardMaterial3D).albedo_color!=floor_base[preset] or (materials["floor_light"] as StandardMaterial3D).albedo_color!=floor_light[preset]:
            problems.append("DEV146 floor base/light integration mismatch")
        for kind in surfaces:
            for node in surfaces[kind]:
                var mesh: MeshInstance3D=node as MeshInstance3D
                if mesh.global_transform!=transforms.get(mesh.get_instance_id()) or mesh.material_override!=materials[kind]:
                    problems.append("Interior changed geometry or lost shared material")
        shop.call("_cycle_interior_finish",true)
        shop.call("_cycle_interior_finish",false)
    var saved: Dictionary=shop.call("_build_save_payload")
    before.erase("notice_history")
    var compared: Dictionary=saved.duplicate(true)
    compared.erase("notice_history")
    if before!=compared:
        problems.append("Interior cycle changed saved commerce state")
    if reserve_material is StandardMaterial3D and (reserve_material as StandardMaterial3D).albedo_color!=reserve_color:
        problems.append("Interior color leaked into backroom")
    shop.set("qa_force_save_failure",true)
    if bool(shop.call("_cycle_interior_finish",true)) or int(shop.get("interior_wall_index"))!=1:
        problems.append("Failed interior save did not roll back")
    shop.set("qa_force_save_failure",false)
    shop.set("carrying",0)
    if bool(shop.call("_cycle_interior_finish",false)):
        problems.append("Interior action interrupted carried item")
    shop.set("carrying",-1)
    shop.call("_new_game")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Interior save rejected")
    else:
        shop.call("_recreate_shelf_views")
        if int(shop.get("interior_wall_index"))!=1 or int(shop.get("interior_floor_index"))!=1 or (materials["wall"] as StandardMaterial3D).albedo_color!=wall_colors[1]:
            problems.append("Interior preset not restored from save")
    saved.erase("interior_wall_index")
    saved["interior_floor_index"]=99
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Legacy or invalid interior preset rejected save")
    else:
        shop.call("_recreate_shelf_views")
        if int(shop.get("interior_wall_index"))!=0 or int(shop.get("interior_floor_index"))!=0:
            problems.append("Legacy or invalid interior preset did not default")
    shop.call("_new_game")
    print("TR-18 INTERIOR QA: independent wall/floor controls, 42 architecture meshes, shared finishes, rollback and legacy save")

func _check_decoration_preview(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var materials: Dictionary=shop.get("interior_finish_materials")
    var wood: StandardMaterial3D=shop.get("shelf_wood_plain")
    var original: Dictionary=shop.call("_build_save_payload")
    if not bool(shop.call("_preview_decoration_finish","wall")) or not bool(shop.call("_preview_decoration_finish","floor")) or not bool(shop.call("_cycle_retail_finish")):
        problems.append("Decoration preview did not start or cycle all three finishes")
    if not bool(shop.get("decoration_preview_active")) or (materials["wall"] as StandardMaterial3D).albedo_color!=Color("c5d0bd") or (materials["floor_dark"] as StandardMaterial3D).albedo_color!=Color("a58b6a") or wood.albedo_color!=Color("927052"):
        problems.append("Decoration draft did not update world materials")
    if original!=shop.call("_build_save_payload") or not bool(shop.call("_save_game")) or original!=shop.call("_build_save_payload"):
        problems.append("Unconfirmed decoration leaked into save payload")
    if not bool(shop.call("_cancel_decoration_preview")) or bool(shop.get("decoration_preview_active")) or wood.albedo_color!=Color("bea16e") or (materials["wall"] as StandardMaterial3D).albedo_color!=Color("efe8dc") or original!=shop.call("_build_save_payload"):
        problems.append("Cancelling decoration did not restore saved finishes")
    shop.call("_preview_decoration_finish","wall")
    shop.call("_preview_decoration_finish","floor")
    shop.call("_preview_decoration_finish","wood")
    shop.set("qa_force_save_failure",true)
    if bool(shop.call("_apply_decoration_preview")) or not bool(shop.get("decoration_preview_active")) or int(shop.get("interior_wall_index"))!=0 or int(shop.get("interior_floor_index"))!=0 or int(shop.get("retail_finish_index"))!=0:
        problems.append("Failed decoration commit did not preserve draft and saved state")
    shop.set("qa_force_save_failure",false)
    if not bool(shop.call("_apply_decoration_preview")) or bool(shop.get("decoration_preview_active")):
        problems.append("Decoration commit retry failed")
    var committed: Dictionary=shop.call("_build_save_payload")
    if int(committed.get("interior_wall_index",-1))!=1 or int(committed.get("interior_floor_index",-1))!=1 or int(committed.get("retail_finish_index",-1))!=1:
        problems.append("Confirmed decoration not saved")
    var normalized: Dictionary=committed.duplicate(true)
    for key in ["interior_wall_index","interior_floor_index","retail_finish_index","notice_history"]:
        normalized.erase(key)
        original.erase(key)
    if original!=normalized:
        problems.append("Decoration transaction changed business state")
    shop.call("_preview_decoration_finish","wall")
    if not bool(shop.call("_apply_save_payload",committed)):
        problems.append("Decoration save rejected on reload")
    else:
        shop.call("_recreate_shelf_views")
        if bool(shop.get("decoration_preview_active")) or (materials["wall"] as StandardMaterial3D).albedo_color!=Color("c5d0bd") or wood.albedo_color!=Color("927052"):
            problems.append("Reload retained unconfirmed decoration")
    shop.call("_new_game")
    print("TR-18 DECORATION PREVIEW QA: three independent drafts, autosave isolation, cancel, failed apply, retry and reload")

# Coordinated styles use the same draft and transaction as independent controls.
# Measure actual minimum sizes and pairwise vertical bounds, not a
# fixed nominal height that is too small for the accessibility font.
func _check_decoration_preview_geometry(panel: Panel, rows: Array[Label], tag: String, problems: Array[String]) -> void:
    if absf(panel.position.x+panel.size.x-1264.0)>0.5 or panel.position.x<450.0 or panel.position.y!=16.0 or panel.position.y+panel.size.y>330.0:
        problems.append("Decoration HUD outside top-right safe area: "+tag)
    var previous_bottom: float=0.0
    for label in rows:
        var minimum: Vector2=label.get_combined_minimum_size()
        if not label.visible or label.size.x+0.5<minimum.x or label.size.y+0.5<minimum.y or label.position.x<0.0 or label.position.x+label.size.x>panel.size.x+0.5 or label.position.y<previous_bottom+3.5 or label.position.y+label.size.y>panel.size.y-4.0:
            problems.append("Decoration HUD measured text overflow/overlap: %s %s min=%s size=%s at=%s panel=%s" % [tag,label.text.split("\n")[0],minimum,label.size,label.position,panel.size])
        previous_bottom=label.position.y+label.size.y

func _check_decor_board_polish(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var backing: MeshInstance3D=shop.get("interior_decor_backplate")
    if backing==null or backing.mesh==null or backing.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or bool(shop.call("_stock_visual_has_collision",backing.get_parent())):
        problems.append("DEV146 decoration wall backing missing or interactive")
        return
    var backing_id: int=backing.get_instance_id()
    var material: StandardMaterial3D=backing.material_override
    var old_large: bool=shop.get("large_text")
    var old_contrast: bool=shop.get("high_contrast")
    var old_payload: Dictionary=shop.call("_build_save_payload")
    var wall_colors: Array[Color]=[Color("efe8dc"),Color("c5d0bd"),Color("ddc2bc"),Color("c3d0d5")]
    var inset_colors: Array[Color]=[Color("82917b"),Color("788f79"),Color("a67f79"),Color("778e9a")]
    var wall_indices: Array[int]=[1,2,3,0]
    for wall in wall_indices:
        shop.call("_preview_decoration_finish","wall")
        for large in [false,true]:
            for contrast in [false,true]:
                shop.set("large_text",large)
                shop.set("high_contrast",contrast)
                shop.call("_apply_accessibility")
                if backing.get_instance_id()!=backing_id or backing.material_override!=material or material.albedo_color!=wall_colors[wall].lerp(inset_colors[wall],0.36):
                    problems.append("DEV146 decoration backing palette or identity mismatch")
                for key in ["interior_wall_sign","interior_floor_sign","interior_apply_sign","interior_cancel_sign","interior_accessory_sign","interior_style_sign"]:
                    var label: Label3D=shop.get(key)
                    if label==null:
                        problems.append("DEV146 missing board label "+key)
                        continue
                    var font: Font=label.font if label.font!=null else ThemeDB.fallback_font
                    var lines: PackedStringArray=label.text.split("\n")
                    var width: float=0.0
                    for line in lines:
                        width=maxf(width,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x+2.0*label.outline_size)
                    var height: float=float(lines.size())*(font.get_height(label.font_size)+absf(label.line_spacing))+2.0*label.outline_size
                    if label.font_size!=(34 if large else 30) or label.pixel_size<=0.0 or width*label.pixel_size>0.901 or height*label.pixel_size>0.501 or (contrast and label.modulate!=Color.WHITE):
                        problems.append("DEV146 board lettering exceeds world-space budget "+key)
                if old_payload!=shop.call("_build_save_payload"):
                    problems.append("DEV146 board polish changed saved state")
    shop.call("_cancel_decoration_preview")
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    if material.albedo_color!=wall_colors[0].lerp(inset_colors[0],0.36):
        problems.append("DEV146 decoration backing failed to restore")
    shop.call("_new_game")
    print("DEV146 DECOR BOARD POLISH QA: 16 wall/comfort combinations, 96 measured labels, static noncollision backing and saved state")

func _check_decoration_style_sets(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var board: StaticBody3D=shop.get("interior_style_board")
    var sign: Label3D=shop.get("interior_style_sign")
    var apply_sign: Label3D=shop.get("interior_apply_sign")
    var materials: Dictionary=shop.get("interior_finish_materials")
    var wood: StandardMaterial3D=shop.get("shelf_wood_plain")
    var mat: StandardMaterial3D=shop.get("accessory_mat_material")
    if board==null or sign==null or apply_sign==null or wood==null or mat==null:
        problems.append("Coordinated style fixtures missing")
        return
    var preview_panel: Panel=shop.get("decoration_preview_panel")
    var preview_title: Label=shop.get("decoration_preview_title")
    var preview_style: Label=shop.get("decoration_preview_style_text")
    var preview_details: Label=shop.get("decoration_preview_details")
    var preview_footer: Label=shop.get("decoration_preview_footer")
    if preview_panel==null or preview_title==null or preview_style==null or preview_details==null or preview_footer==null:
        problems.append("Decoration preview status HUD missing")
        return
    if preview_panel.visible or preview_panel.mouse_filter!=Control.MOUSE_FILTER_IGNORE:
        problems.append("Decoration preview HUD must start hidden and not intercept input")
    for label in [preview_title,preview_style,preview_details,preview_footer]:
        if label.mouse_filter!=Control.MOUSE_FILTER_IGNORE:
            problems.append("Decoration preview label intercepts input")
    var original_mat: Color=mat.albedo_color
    var names: Array[String]=["ORIGINAL","BOTANICAL","HERITAGE","COASTAL"]
    var palettes: Array=[[0,0,0,0],[1,1,0,1],[2,3,1,2],[3,2,2,3]]
    var walls: Array[Color]=[Color("efe8dc"),Color("c5d0bd"),Color("ddc2bc"),Color("c3d0d5")]
    var floors: Array[Color]=[Color("ad805e"),Color("a58b6a"),Color("ab9f89"),Color("805e4b")]
    var woods: Array[Color]=[Color("bea16e"),Color("927052"),Color("d5bc90")]
    var mats: Array[Color]=[original_mat,Color("788f79"),Color("a77c65"),Color("718b99")]
    var saved: Dictionary=shop.call("_build_save_payload")
    if str(shop.call("_finish_control_action",board))!="STYLE SET" or not sign.text.contains("ORIGINAL"):
        problems.append("Coordinated style interaction not registered")
    for preset in [1,2,3,0]:
        if not bool(shop.call("_preview_decoration_style")):
            problems.append("Style preview rejected")
        var p: Array=palettes[preset]
        var actual: Array=[shop.get("decoration_draft_wall"),shop.get("decoration_draft_floor"),shop.get("decoration_draft_wood"),shop.get("decoration_draft_accessory")]
        var count: int=0
        for index in p:
            if index!=0:
                count+=1
        if actual!=p or int(shop.call("_decoration_style_index"))!=preset or not sign.text.contains(names[preset]):
            problems.append("Style palette or label mismatch: "+names[preset])
        if int(shop.call("_decoration_change_count"))!=count or not apply_sign.text.contains("%d / 4 CHANGED" % count):
            problems.append("Style draft change count mismatch")
        if (materials["wall"] as StandardMaterial3D).albedo_color!=walls[p[0]] or (materials["floor_dark"] as StandardMaterial3D).albedo_color!=floors[p[1]] or wood.albedo_color!=woods[p[2]] or mat.albedo_color!=mats[p[3]]:
            problems.append("Style preview did not synchronize four materials")
        if saved!=shop.call("_build_save_payload"):
            problems.append("Style preview leaked into committed save")
        if not preview_panel.visible or not preview_title.text.contains("%d/4 CHANGED" % count) or not preview_style.text.contains(names[preset]) or not preview_style.text.contains("NOT SAVED" if count>0 else "NO CHANGES"):
            problems.append("Decoration HUD did not reflect active draft "+names[preset])
    # Returning to the saved palette must not write even if the writer is unavailable.
    shop.set("qa_force_save_failure",true)
    var no_op: bool=shop.call("_apply_decoration_preview")
    shop.set("qa_force_save_failure",false)
    if not no_op or bool(shop.get("decoration_preview_active")) or saved!=shop.call("_build_save_payload") or preview_panel.visible:
        problems.append("Unchanged style did not close without a save or left HUD visible")
    shop.call("_preview_decoration_style")
    shop.call("_preview_decoration_finish","wood")
    if not preview_style.text.contains("CUSTOM") or not preview_details.text.contains("WALL: SOFT SAGE") or not preview_details.text.contains("FLOOR: NATURAL OAK") or not preview_details.text.contains("WOOD: WARM WALNUT") or not preview_details.text.contains("ACCENTS: BOTANICAL"):
        problems.append("Custom draft HUD fields do not match actual finishes")
    var old_compact: bool=shop.get("compact_hud")
    var old_large: bool=shop.get("large_text")
    var old_contrast: bool=shop.get("high_contrast")
    var old_font: int=int(shop.get("font_mode"))
    # All font/size/contrast combinations, both compact and detailed layout.
    for font_choice in [0,1]:
        shop.set("font_mode",font_choice)
        for enlarged in [false,true]:
            shop.set("large_text",enlarged)
            for contrast in [false,true]:
                shop.set("high_contrast",contrast)
                shop.set("compact_hud",false)
                shop.call("_apply_accessibility")
                shop.call("_refresh_ui")
                var tag: String="font=%d large=%s contrast=%s" % [font_choice,enlarged,contrast]
                if not preview_panel.visible or not preview_details.visible or (contrast and preview_title.get_theme_color("font_color")!=Color.WHITE):
                    problems.append("Detailed decoration HUD visibility/contrast mismatch: "+tag)
                var full_height: float=preview_panel.size.y
                var full_rows: Array[Label]=[preview_title,preview_style,preview_details,preview_footer]
                _check_decoration_preview_geometry(preview_panel,full_rows,tag+" full",problems)
                shop.set("compact_hud",true)
                shop.call("_refresh_ui")
                if not preview_panel.visible or preview_details.visible or preview_panel.size.y>=full_height:
                    problems.append("Compact decoration HUD did not reduce visible area: "+tag)
                var compact_rows: Array[Label]=[preview_title,preview_style,preview_footer]
                _check_decoration_preview_geometry(preview_panel,compact_rows,tag+" compact",problems)
                print("DEV146 DECOR HUD LAYOUT: ",tag," full_height=",full_height," compact_height=",preview_panel.size.y)
    shop.set("font_mode",old_font)
    shop.set("compact_hud",false)
    shop.call("_apply_accessibility")
    shop.call("_refresh_ui")
    shop.call("_toggle_desk")
    if preview_panel.visible or not bool(shop.get("decoration_preview_active")):
        problems.append("Desk should hide only the preview HUD, not discard draft")
    shop.call("_toggle_desk")
    if not preview_panel.visible or not preview_style.text.contains("CUSTOM"):
        problems.append("Closing desk did not restore draft HUD")
    shop.call("_hide_world_guides")
    if preview_panel.visible:
        problems.append("Blocked world should hide preview HUD")
    shop.call("_refresh_ui")
    if not preview_panel.visible:
        problems.append("World refresh did not restore preview HUD")
    shop.set("compact_hud",old_compact)
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_refresh_ui")
    if int(shop.call("_decoration_style_index"))!=-1 or not sign.text.contains("CUSTOM") or int(shop.call("_decoration_change_count"))!=4:
        problems.append("Individual override did not produce custom style")
    if not bool(shop.call("_cancel_decoration_preview")) or saved!=shop.call("_build_save_payload") or not sign.text.contains("ORIGINAL") or mat.albedo_color!=original_mat or preview_panel.visible:
        problems.append("Custom style cancellation or preview HUD close failed")
    shop.call("_preview_decoration_style")
    shop.call("_preview_decoration_style")
    shop.set("qa_force_save_failure",true)
    var failed_apply: bool=shop.call("_apply_decoration_preview")
    shop.set("qa_force_save_failure",false)
    var after_failure: Dictionary=shop.call("_build_save_payload")
    var before_failure: Dictionary=saved.duplicate(true)
    after_failure.erase("notice_history")
    before_failure.erase("notice_history")
    if failed_apply or after_failure!=before_failure or not bool(shop.get("decoration_preview_active")) or int(shop.call("_decoration_style_index"))!=2 or not preview_panel.visible or not preview_style.text.contains("NOT SAVED"):
        problems.append("Failed coordinated style save lost draft, HUD or committed data")
    if not bool(shop.call("_apply_decoration_preview")):
        problems.append("Coordinated style retry failed")
    var committed: Dictionary=shop.call("_build_save_payload")
    if bool(shop.get("decoration_preview_active")) or preview_panel.visible or [committed.get("interior_wall_index"),committed.get("interior_floor_index"),committed.get("retail_finish_index"),committed.get("interior_accessory_index")]!=palettes[2]:
        problems.append("Coordinated style not committed atomically")
    var normalized: Dictionary=committed.duplicate(true)
    for key in ["interior_wall_index","interior_floor_index","retail_finish_index","interior_accessory_index","notice_history"]:
        normalized.erase(key)
        saved.erase(key)
    if normalized!=saved:
        problems.append("Style transaction changed other saved data")
    shop.call("_preview_decoration_style")
    if not bool(shop.call("_apply_save_payload",committed)):
        problems.append("Coordinated style save rejected on reload")
    else:
        shop.call("_recreate_shelf_views")
        if bool(shop.get("decoration_preview_active")) or preview_panel.visible or int(shop.call("_decoration_style_index"))!=2 or not sign.text.contains("HERITAGE"):
            problems.append("Reload did not restore committed coordinated style and hide draft HUD")
    shop.call("_new_game")
    print("TR-18 STYLE SET QA: four palettes, custom edits, live materials, no-op, cancel, failure retry and reload")
    print("DEV146 DECOR HUD QA: draft fields, noninteractive, compact, high contrast, large text, desk and world visibility, no-op, cancel, failed save, retry and reload")

func _check_item_cleaning(shop: Node, problems: Array[String]) -> void:
    for grade in range(3):
        shop.call("_new_game")
        shop.set("tutorial_active",false)
        shop.set("customer_timer",1000000.0)
        shop.set("cash",1000)
        if bool(shop.call("_clean_held_condition")):
            problems.append("Cleaning accepted empty hands")
        shop.call("_buy_product",0)
        if int(shop.get("carrying"))!=0:
            problems.append("Cleaning QA purchase unavailable")
            return
        # Seed each grade explicitly so all three paths are tested.
        shop.set("held_condition",grade)
        shop.call("_refresh_receiving_status")
        var board: StaticBody3D=shop.get("backroom_cleaning")
        var sign: Label3D=shop.get("backroom_cleaning_sign")
        if board==null or sign==null or not bool(shop.call("_backroom_from_collider",board)) or str(shop.call("_reserve_action_label",board))!="INSPECT FIRST":
            problems.append("Cleaning control missing or uninspected prompt incorrect")
        if bool(shop.call("_clean_held_condition")) or int(shop.get("held_condition"))!=grade:
            problems.append("Cleaning bypassed inspection")
        if not bool(shop.call("_inspect_held_condition")):
            problems.append("Cleaning QA inspection failed")
        var appearance: int=int(shop.get("held_textile_variant"))
        var before: Dictionary=shop.call("_build_save_payload")
        var held: Node3D=shop.get("held_item")
        var visual: Node3D=held.get_child(0)
        var model_id: int=visual.get_instance_id()
        shop.set("qa_force_save_failure",true)
        if bool(shop.call("_clean_held_condition")) or int(shop.get("held_condition"))!=grade+3 or bool(visual.get_meta("condition_cleaned",false)):
            problems.append("Failed cleaning save did not roll back")
        shop.set("qa_force_save_failure",false)
        shop.call("_use_backroom_fixture",board)
        var expected: int=6+maxi(1,grade)
        if int(shop.get("held_condition"))!=expected or not sign.text.contains("CLEANED") or str(shop.call("_reserve_action_label",board))!="ALREADY CLEANED":
            problems.append("Cleaning grade or status incorrect")
        if visual.get_instance_id()!=model_id or not bool(visual.get_meta("condition_cleaned",false)) or int(shop.get("held_textile_variant"))!=appearance:
            problems.append("Cleaning replaced model or changed appearance")
        if bool(shop.call("_clean_held_condition")) or int(shop.get("held_condition"))!=expected:
            problems.append("Repeated cleaning changed grade")
        var after: Dictionary=shop.call("_build_save_payload")
        for key in ["held_condition","notice_history"]:
            before.erase(key)
            after.erase(key)
        if before!=after:
            problems.append("Cleaning changed business state")
        if not bool(shop.call("_store_carried_backroom",0)):
            problems.append("Cleaned item could not enter reserve")
            return
        var saved: Dictionary=shop.call("_build_save_payload")
        if not bool(shop.call("_apply_save_payload",saved)):
            problems.append("Cleaned condition save rejected")
            return
        shop.call("_recreate_shelf_views")
        if (shop.get("condition_reserve") as Dictionary).get("0",[])!=[expected] or not bool(shop.call("_refill_from_backroom",0)):
            problems.append("Cleaned reserve state not restored or refill failed")
            return
        var holder: Node3D=(shop.get("product_visuals") as Array)[0]
        if (shop.get("condition_shelf") as Dictionary).get("0",[])!=[expected] or holder.get_child_count()!=1 or not bool(holder.get_child(0).get_meta("condition_cleaned",false)) or int(holder.get_child(0).get_meta("condition_record",-1))!=expected:
            problems.append("Cleaned condition lost on shelf")
        saved=shop.call("_build_save_payload")
        if not bool(shop.call("_apply_save_payload",saved)) or (shop.get("condition_shelf") as Dictionary).get("0",[])!=[expected]:
            problems.append("Cleaned shelf save failed")
        saved["condition_shelf"]={"0":[9]}
        if not bool(shop.call("_apply_save_payload",saved)) or not (shop.get("condition_shelf") as Dictionary).is_empty():
            problems.append("Invalid cleaned record accepted")
    shop.call("_new_game")
    print("CLEANING QA: three grades, inspection prerequisite, repeat guard, save rollback, model identity, reserve refill and migration")

func _check_item_repair(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    if bool(shop.call("_repair_held_condition")):
        problems.append("Repair accepted empty hands")
    shop.call("_buy_product",0)
    if int(shop.get("carrying"))!=0:
        problems.append("Repair QA purchase unavailable")
        return
    var control: StaticBody3D=shop.get("backroom_repair")
    var sign: Label3D=shop.get("backroom_repair_sign")
    if control==null or sign==null or not bool(shop.call("_backroom_from_collider",control)):
        problems.append("Repair control not registered")
        return
    shop.set("held_condition",0)
    shop.call("_refresh_receiving_status")
    if str(shop.call("_reserve_action_label",control))!="INSPECT FIRST" or bool(shop.call("_repair_held_condition")):
        problems.append("Repair bypassed inspection")
    if not bool(shop.call("_inspect_held_condition")) or str(shop.call("_reserve_action_label",control))!="CLEAN FIRST" or bool(shop.call("_repair_held_condition")):
        problems.append("Repair bypassed cleaning")
    if not bool(shop.call("_clean_held_condition")):
        problems.append("Repair QA cleaning failed")
        return
    shop.set("held_condition",8)
    if bool(shop.call("_repair_held_condition")) or str(shop.call("_reserve_action_label",control))!="NO REPAIR NEEDED":
        problems.append("Repair accepted excellent item")
    shop.set("held_condition",7)
    shop.set("cash",2)
    shop.call("_refresh_held_condition_metadata")
    shop.call("_refresh_receiving_status")
    if bool(shop.call("_repair_held_condition")) or int(shop.get("cash"))!=2 or str(shop.call("_reserve_action_label",control))!="NEED $3":
        problems.append("Repair allowed insufficient cash")
    shop.set("cash",100)
    shop.call("_refresh_receiving_status")
    var old_day_cost: int=int(shop.get("day_cost"))
    var old_appearance: int=int(shop.get("held_textile_variant"))
    var held: Node3D=shop.get("held_item")
    var visual: Node3D=held.get_child(0)
    var visual_id: int=visual.get_instance_id()
    var before: Dictionary=shop.call("_build_save_payload")
    shop.set("qa_force_save_failure",true)
    if bool(shop.call("_repair_held_condition")) or int(shop.get("held_condition"))!=7 or int(shop.get("cash"))!=100 or int(shop.get("day_cost"))!=old_day_cost or bool(visual.get_meta("condition_repaired",false)):
        problems.append("Repair save failure did not roll back")
    shop.set("qa_force_save_failure",false)
    shop.call("_use_backroom_fixture",control)
    if int(shop.get("held_condition"))!=11 or int(shop.get("cash"))!=97 or int(shop.get("day_cost"))!=old_day_cost+3 or not sign.text.contains("ALREADY RESTORED"):
        problems.append("Repair transaction or feedback incorrect")
    if visual.get_instance_id()!=visual_id or not bool(visual.get_meta("condition_repaired",false)) or int(shop.get("held_textile_variant"))!=old_appearance:
        problems.append("Repair lost model or appearance identity")
    if bool(shop.call("_repair_held_condition")) or int(shop.get("cash"))!=97 or bool(shop.call("_clean_held_condition")):
        problems.append("Repair repeated or allowed recleaning")
    var after: Dictionary=shop.call("_build_save_payload")
    for key in ["held_condition","cash","day_cost","notice_history"]:
        before.erase(key)
        after.erase(key)
    if before!=after:
        problems.append("Repair changed unrelated business state")
    var saved: Dictionary=shop.call("_build_save_payload")
    if not bool(shop.call("_apply_save_payload",saved)) or int(shop.get("held_condition"))!=11:
        problems.append("Repaired held condition not restored")
        return
    shop.call("_recreate_shelf_views")
    if not bool(shop.call("_store_carried_backroom",0)):
        problems.append("Repaired item could not enter reserve")
        return
    saved=shop.call("_build_save_payload")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Repaired reserve save rejected")
        return
    shop.call("_recreate_shelf_views")
    if (shop.get("condition_reserve") as Dictionary).get("0",[])!=[11] or not bool(shop.call("_refill_from_backroom",0)):
        problems.append("Repaired reserve state or transfer failed")
        return
    var holder: Node3D=(shop.get("product_visuals") as Array)[0]
    if (shop.get("condition_shelf") as Dictionary).get("0",[])!=[11] or holder.get_child_count()!=1 or not bool(holder.get_child(0).get_meta("condition_repaired",false)):
        problems.append("Repaired shelf state or visual metadata lost")
    saved=shop.call("_build_save_payload")
    if not bool(shop.call("_apply_save_payload",saved)) or (shop.get("condition_shelf") as Dictionary).get("0",[])!=[11]:
        problems.append("Repaired shelf save failed")
    for invalid in [9,10,12]:
        saved["condition_shelf"]={"0":[invalid]}
        if not bool(shop.call("_apply_save_payload",saved)) or not (shop.get("condition_shelf") as Dictionary).is_empty():
            problems.append("Invalid repair record accepted")
    shop.call("_new_game")
    print("REPAIR QA: prerequisites, grade cap, funds, atomic rollback, repeat guard, appearance, transfer and save compatibility")

# Exercise one paid unit through real care, reserve, reload, display and
# customer checkout, then verify that a later same-SKU arrival stays unsold.
# Verify that failed storage, collection and refill never publish a new
# inventory state, destroy an existing model or advance appearance RNG.
# Purchases and direct shelf placement must not advance the opening
# tutorial or publish stock/model changes when the durable save fails.
# Force an unpublished save failure on a locked real basket, then retry.
# Test ordinary and consignment sales, including presentation and memory.
# Exercise additional economic paths under the same durable-save contract.
# Four controlled business days using real transaction methods and an
# isolated on-disk save. This is an accounting regression, not a forecast
# of natural shopper demand or a claim about final game balance.
# Sample actual generated requests and budgets, without setting the shopper's
# target or wallet. Controlled arrivals and direct checkout isolate demand
# economics from navigation timing; this is not a natural-time playtest.
# Reserve advice and ledger snapshots are observations, not transactions.
# Product outcomes must match settled transactions, survive a day boundary
# and round trip, and never invent item-level history for old saves.
# Acquisition age follows the actual unit across reserve, hand and display.
# Unknown legacy dates must remain unknown, not appear newly acquired.
# Exercise real navigation, partial history coverage and unknown dates.
# Controlled demand fixtures check action eligibility and priority without
# spending money or silently interpreting historic requests as forecasts.
func _check_merchandising_priority(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    if not bool(shop.call("_buy_to_backroom",0)):
        problems.append("Merchandising priority QA: reserve fixture unavailable")
        shop.call("_new_game")
        return
    shop.set("day_product_demand",{"0":{"missing":1},"1":{"missing":3}})
    var history: Array=shop.get("daily_history")
    history.append({"day":1,"product_demand":{"1":{"missing":4}}})
    if str(shop.call("_product_restock_action",0))!="refill" or str(shop.call("_product_restock_action",1))!="buy" or int(shop.call("_restock_priority_sku"))!=0:
        problems.append("Merchandising priority QA: paid reserve must outrank new purchase")
    var snap: Dictionary=shop.call("_product_analytics_snapshot",0)
    if not str(shop.call("_product_recommendation",snap)).contains("paid reserve"):
        problems.append("Merchandising priority QA: reserve recommendation absent")
    var cash_before: int=int(shop.get("cash"))
    shop.set("cash",0)
    if int(shop.call("_restock_priority_sku"))!=0 or str(shop.call("_product_restock_action",1))!="cash":
        problems.append("Merchandising priority QA: unaffordable purchase recommended")
    shop.set("cash",cash_before)
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    (shop.get("ledger_stock_button") as Button).pressed.emit()
    (shop.get("ledger_product_button") as Button).pressed.emit()
    var priority: Button=shop.get("ledger_product_priority") as Button
    var panel: Control=shop.get("ledger_product_panel") as Control
    var summary: Label=shop.get("ledger_text") as Label
    shop.set("ledger_product_index",1)
    shop.call("_refresh_ledger_products")
    var before: Dictionary=shop.call("_build_save_payload")
    var rng_before: int=(shop.get("rng") as RandomNumberGenerator).state
    priority.pressed.emit()
    if not priority.is_visible_in_tree() or int(shop.get("ledger_product_index"))!=0 or not summary.text.contains("paid reserve"):
        problems.append("Merchandising priority QA: button did not select actionable product")
    if before!=shop.call("_build_save_payload") or rng_before!=(shop.get("rng") as RandomNumberGenerator).state:
        problems.append("Merchandising priority QA: viewing priority changed economy or RNG")
    var bounds: Rect2=Rect2(Vector2.ZERO,(shop.get("ledger_ui") as Control).size)
    if not bounds.encloses(priority.get_rect()) or panel.get_rect().intersects(priority.get_rect()) or (shop.get("ledger_product_prev") as Button).get_rect().intersects(priority.get_rect()) or (shop.get("ledger_product_next") as Button).get_rect().intersects(priority.get_rect()):
        problems.append("Merchandising priority QA: button overlap")
    shop.call("_close_ledger")
    if not bool(shop.call("_refill_from_backroom",0)) or int(shop.call("_restock_priority_sku"))!=1:
        problems.append("Merchandising priority QA: stocked item stayed priority")
    shop.call("_record_product_demand",0,"expensive")
    snap=shop.call("_product_analytics_snapshot",0)
    if not str(shop.call("_product_recommendation",snap)).contains("Review price"):
        problems.append("Merchandising priority QA: observed budget issue not reflected")
    shop.set("cash",0)
    if int(shop.call("_restock_priority_sku"))!=-1:
        problems.append("Merchandising priority QA: no actionable priority expected")
    shop.set("cash",cash_before)
    shop.call("_buy_product",1)
    if int(shop.get("carrying"))!=1 or str(shop.call("_product_restock_action",1))!="place" or int(shop.call("_restock_priority_sku"))!=1:
        problems.append("Merchandising priority QA: held item must be placed before purchase")
    shop.call("_stock_from_desk",1)
    if int(shop.call("_restock_priority_sku"))!=-1:
        problems.append("Merchandising priority QA: both displays filled")
    shop.call("_new_game")
    print("MERCHANDISING PRIORITY QA: owned reserve, affordability, navigation, immutable state, price review and held item")

func _check_product_analytics_ui(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("cash",1000)
    var old_large: bool=bool(shop.get("large_text"))
    var old_font: int=int(shop.get("font_mode"))
    var old_contrast: bool=bool(shop.get("high_contrast"))
    shop.call("_buy_product",0)
    shop.call("_stock_from_desk",0)
    shop.set("day",4)
    var history: Array=shop.get("daily_history")
    history.append({"day":1})
    history.append({"day":2,"product_demand":{"0":{"sold":2,"missing":1}}})
    history.append({"day":3,"product_demand":{"0":{"expensive":2}}})
    shop.call("_record_product_demand",0,"missing")
    var snap: Dictionary=shop.call("_product_analytics_snapshot",0)
    if int(snap.get("coverage",-1))!=2 or int(snap.get("window",-1))!=3 or snap.get("history",{})!={"sold":2,"missing":1,"expensive":2} or snap.get("today",{})!={"missing":1} or int(snap.get("oldest",-1))!=3:
        problems.append("Product analytics QA: history coverage or age incorrect")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    (shop.get("ledger_stock_button") as Button).pressed.emit()
    var tab: Button=shop.get("ledger_product_button") as Button
    var panel: Control=shop.get("ledger_product_panel") as Control
    var prev: Button=shop.get("ledger_product_prev") as Button
    var next: Button=shop.get("ledger_product_next") as Button
    var summary: Label=shop.get("ledger_text") as Label
    var before: Dictionary=shop.call("_build_save_payload")
    var rng_before: int=(shop.get("rng") as RandomNumberGenerator).state
    tab.pressed.emit()
    if not panel.is_visible_in_tree() or (shop.get("ledger_stock_chart") as Control).visible or not summary.text.contains("2 of 3 recent days") or not summary.text.contains("3 days"):
        problems.append("Product analytics QA: page visibility or actual records")
    prev.pressed.emit()
    if int(shop.get("ledger_product_index"))!=26:
        problems.append("Product analytics QA: previous page wrap")
    next.pressed.emit()
    if int(shop.get("ledger_product_index"))!=0:
        problems.append("Product analytics QA: next page wrap")
    for font_choice in [0,1]:
        shop.set("font_mode",font_choice)
        for enlarged in [false,true]:
            shop.set("large_text",enlarged)
            shop.set("high_contrast",enlarged)
            shop.call("_apply_accessibility")
            var bounds: Rect2=Rect2(Vector2.ZERO,(shop.get("ledger_ui") as Control).size)
            for button in [tab,prev,next]:
                if not bounds.encloses(button.get_rect()) or panel.get_rect().intersects(button.get_rect()):
                    problems.append("Product analytics QA: navigation bounds")
            if (shop.get("ledger_heading") as Label).get_rect().intersects(tab.get_rect()) or tab.get_rect().intersects((shop.get("ledger_events_button") as Button).get_rect()):
                problems.append("Product analytics QA: header overlap")
            for index in range(27):
                shop.set("ledger_product_index",index)
                shop.call("_refresh_ledger_products")
                for child in panel.get_children():
                    var lab: Label=child as Label
                    var font: Font=lab.get_theme_font("font")
                    var fs: int=lab.get_theme_font_size("font_size")
                    if not Rect2(Vector2.ZERO,panel.size).encloses(lab.get_rect()) or font.get_string_size(lab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>lab.size.x or font.get_height(fs)>lab.size.y:
                        problems.append("Product analytics QA: text bounds "+lab.text)
    (shop.get("ledger_events_button") as Button).pressed.emit()
    if panel.visible or prev.visible or next.visible or not (shop.get("ledger_events_panel") as Control).visible:
        problems.append("Product analytics QA: event navigation")
    tab.pressed.emit()
    (shop.get("ledger_market_button") as Button).pressed.emit()
    if panel.visible or tab.visible or prev.visible or next.visible:
        problems.append("Product analytics QA: market navigation")
    if before!=shop.call("_build_save_payload") or rng_before!=(shop.get("rng") as RandomNumberGenerator).state:
        problems.append("Product analytics QA: navigation changed saved economy or RNG")
    shop.set("large_text",old_large)
    shop.set("font_mode",old_font)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("PRODUCT ANALYTICS UI QA: actual navigation, 27 pages, partial records, stock age, comfort bounds, immutable state")

func _check_inventory_age_history(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    var sku: int=0
    shop.call("_buy_product",sku)
    if int(shop.get("carrying"))!=sku or int(shop.get("held_acquired_day"))!=1:
        problems.append("Inventory age QA: initial purchase date absent")
        shop.call("_new_game")
        return
    if not bool(shop.call("_store_carried_backroom",sku)):
        problems.append("Inventory age QA: reserve storage failed")
        shop.call("_new_game")
        return
    for day_index in range(1,4):
        shop.call("_finish_day")
        shop.call("_close_report")
        if int(shop.get("day"))!=day_index+1:
            problems.append("Inventory age QA: day advance failed")
    var oldest: Dictionary=shop.call("_oldest_stock_snapshot")
    if int(oldest["sku"])!=sku or int(oldest["days"])!=3 or str(oldest["location"])!="reserve" or not str(shop.call("_stock_age_tip")).contains("3 days"):
        problems.append("Inventory age QA: overnight holding age incorrect")
    var before: Dictionary=shop.call("_inventory_transfer_snapshot",sku)
    shop.set("qa_force_save_failure",true)
    var accepted: bool=bool(shop.call("_take_reserve_item",sku))
    shop.set("qa_force_save_failure",false)
    if accepted or before!=shop.call("_inventory_transfer_snapshot",sku):
        problems.append("Inventory age QA: failed collection changed acquisition data")
    if not bool(shop.call("_take_reserve_item",sku)) or int(shop.get("held_acquired_day"))!=1:
        problems.append("Inventory age QA: collection lost original acquisition day")
        shop.call("_new_game")
        return
    shop.call("_stock_from_desk",sku)
    shop.call("_buy_product",sku)
    shop.call("_stock_from_desk",sku)
    var dates: Dictionary=shop.get("acquired_shelf")
    if dates.get(str(sku),[])!=[1,4]:
        problems.append("Inventory age QA: distinct arrival days not aligned")
    shop.set("customer_target",sku)
    shop.set("customer_budget",999)
    shop.set("customer_agreed_price",-1)
    before=shop.call("_inventory_transfer_snapshot",sku)
    shop.set("qa_force_save_failure",true)
    accepted=bool(shop.call("_complete_sale"))
    shop.set("qa_force_save_failure",false)
    if accepted or before!=shop.call("_inventory_transfer_snapshot",sku):
        problems.append("Inventory age QA: failed sale removed acquisition day")
    if not bool(shop.call("_complete_sale")) or (shop.get("acquired_shelf") as Dictionary).get(str(sku),[])!=[1]:
        problems.append("Inventory age QA: sale removed incorrect unit date")
    var saved: Dictionary=shop.call("_build_save_payload")
    var decoded: Variant=JSON.parse_string(JSON.stringify(saved))
    if not decoded is Dictionary or not bool(shop.call("_apply_save_payload",decoded)) or (shop.get("acquired_shelf") as Dictionary).get(str(sku),[])!=[1]:
        problems.append("Inventory age QA: JSON round trip lost date")
    var legacy: Dictionary=saved.duplicate(true)
    legacy.erase("acquired_shelf")
    legacy.erase("acquired_reserve")
    legacy.erase("held_acquired_day")
    if not bool(shop.call("_apply_save_payload",legacy)):
        problems.append("Inventory age QA: legacy load failed")
    oldest=shop.call("_oldest_stock_snapshot")
    if int(oldest["known"])!=0 or int(oldest["unknown"])!=1 or not str(shop.call("_stock_age_tip")).is_empty():
        problems.append("Inventory age QA: legacy inventory invented holding date")
    var malformed: Dictionary={str(sku):[5],"99":[1]}
    if not (shop.call("_restore_acquired_ledger",malformed,shop.get("stock")) as Dictionary).is_empty():
        problems.append("Inventory age QA: future or invalid SKU date accepted")
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("cash",0)
    var consigned: int=int(shop.get_script().get_script_constant_map()["CONSIGNMENT_PRODUCT_INDEX"])
    var original: Dictionary=shop.call("_inventory_transfer_snapshot",consigned)
    shop.set("qa_force_save_failure",true)
    shop.call("_request_consignment")
    shop.set("qa_force_save_failure",false)
    if original!=shop.call("_inventory_transfer_snapshot",consigned) or int((shop.get("consignment_stock") as Array)[consigned])!=0:
        problems.append("Inventory age QA: failed consignment published stock or date")
    shop.call("_request_consignment")
    if (shop.get("acquired_shelf") as Dictionary).get(str(consigned),[])!=[1] or int((shop.get("consignment_stock") as Array)[consigned])!=1:
        problems.append("Inventory age QA: consignment retry missing date")
    shop.call("_new_game")
    print("INVENTORY AGE QA: overnight ownership, unit ordering, rollback, sale, JSON, unknown legacy, consignment")

func _check_product_demand_history(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    shop.call("_spawn_customer")
    shop.set("customer_target",0)
    shop.set("customer_budget",999)
    shop.set("customer_agreed_price",-1)
    shop.call("_route_customer_to_checkout")
    shop.call("_complete_sale")
    shop.call("_complete_sale")
    var observed: Dictionary=shop.get("day_product_demand")
    if observed.get("0",{})!={"missing":1}:
        problems.append("Product demand QA: missing outcome or duplicate guard")
    shop.call("_dismiss_customer")
    shop.call("_buy_product",1)
    shop.call("_stock_from_desk",1)
    shop.call("_spawn_customer")
    shop.set("customer_target",1)
    shop.set("customer_budget",1)
    shop.set("customer_agreed_price",-1)
    shop.call("_route_customer_to_checkout")
    shop.call("_complete_sale")
    shop.call("_complete_sale")
    if (shop.get("day_product_demand") as Dictionary).get("1",{})!={"expensive":1}:
        problems.append("Product demand QA: price refusal or duplicate guard")
    shop.call("_dismiss_customer")
    shop.call("_buy_product",0)
    shop.call("_stock_from_desk",0)
    shop.call("_spawn_customer")
    shop.set("customer_target",0)
    shop.set("customer_budget",999)
    shop.set("customer_agreed_price",-1)
    shop.call("_route_customer_to_checkout")
    var before: Dictionary=shop.call("_build_save_payload")
    shop.set("qa_force_save_failure",true)
    var accepted: bool=bool(shop.call("_complete_sale"))
    shop.set("qa_force_save_failure",false)
    if accepted or before["day_product_demand"]!=shop.get("day_product_demand"):
        problems.append("Product demand QA: failed payment counted as sale")
    if not bool(shop.call("_complete_sale")):
        problems.append("Product demand QA: payment retry failed")
    shop.call("_complete_sale")
    observed=(shop.get("day_product_demand") as Dictionary).duplicate(true)
    if observed.get("0",{})!={"missing":1,"sold":1} or observed.get("1",{})!={"expensive":1}:
        problems.append("Product demand QA: committed outcome mismatch")
    var saved: Dictionary=shop.call("_build_save_payload")
    var decoded: Variant=JSON.parse_string(JSON.stringify(saved))
    shop.call("_dismiss_customer")
    if not decoded is Dictionary or not bool(shop.call("_apply_save_payload",decoded)) or shop.get("day_product_demand")!=observed:
        problems.append("Product demand QA: round trip lost recorded outcomes")
    shop.call("_recreate_shelf_views")
    shop.call("_finish_day")
    var history: Array=shop.get("daily_history")
    if history.is_empty() or history.back().get("product_demand",{})!=observed:
        problems.append("Product demand QA: closed-day history lost outcome")
    shop.call("_close_report")
    if not (shop.get("day_product_demand") as Dictionary).is_empty():
        problems.append("Product demand QA: daily counter did not reset")
    var tip: String=str(shop.call("_product_issue_tip",observed,"missing"))
    if not tip.contains("Retro Radio") or not tip.contains("1 missing") or not str(shop.call("_product_issue_tip",observed,"expensive")).contains("Old Book Set"):
        problems.append("Product demand QA: specific advice mismatch")
    var tie: Dictionary={"1":{"missing":2},"0":{"missing":2}}
    if not str(shop.call("_product_issue_tip",tie,"missing")).contains("Retro Radio"):
        problems.append("Product demand QA: unstable issue tie-break")
    var dirty: Dictionary={"0":{"sold":-1,"missing":2,"expensive":1.5},"1":{"sold":"7"},"99":{"sold":9}}
    if shop.call("_decode_product_demand",dirty)!={"0":{"missing":2}}:
        problems.append("Product demand QA: malformed optional values not rejected")
    saved=shop.call("_build_save_payload")
    saved.erase("day_product_demand")
    for record in saved["daily_history"]:
        record.erase("product_demand")
    if not bool(shop.call("_apply_save_payload",saved)) or not (shop.get("day_product_demand") as Dictionary).is_empty() or not str(shop.call("_product_issue_tip",{},"missing")).is_empty():
        problems.append("Product demand QA: legacy save fabricated item history")
    shop.call("_new_game")
    print("PRODUCT DEMAND QA: refusal attribution, sale rollback/retry, duplicate guards, JSON round trip, day boundary, legacy and malformed data")

func _check_retail_demand_advice(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    var sku: int=0
    if not bool(shop.call("_buy_to_backroom",sku)):
        problems.append("Retail demand advice QA: reserve purchase unavailable")
        shop.call("_new_game")
        return
    shop.call("_spawn_customer")
    var shopper: Node3D=shop.get("customer") as Node3D
    if not is_instance_valid(shopper):
        problems.append("Retail demand advice QA: no shopper")
        shop.call("_new_game")
        return
    shop.set("customer_target",sku)
    shop.set("customer_phase","needs_help")
    shop.set("customer_budget",999)
    shop.set("customer_agreed_price",-1)
    var supplier: Array=shop.get("supplier_remaining")
    supplier[sku]=0
    var old_cash: int=int(shop.get("cash"))
    shop.set("cash",0)
    var before: Dictionary=shop.call("_build_save_payload")
    var rng_before: int=(shop.get("rng") as RandomNumberGenerator).state
    var snap: Dictionary=shop.call("_customer_insight_snapshot")
    if int(snap.get("reserve",-1))!=1 or int(snap.get("stock",-1))!=0 or not str(snap.get("assistance","")).contains("Refill from backroom"):
        problems.append("Retail demand advice QA: paid reserve ignored when supplier and cash unavailable")
    if before!=shop.call("_build_save_payload") or rng_before!=(shop.get("rng") as RandomNumberGenerator).state:
        problems.append("Retail demand advice QA: reading advice changed economy or RNG")
    shop.set("customer_budget",1)
    snap=shop.call("_customer_insight_snapshot")
    if not str(snap.get("assistance","")).contains("review price"):
        problems.append("Retail demand advice QA: reserve advice ignored customer budget")
    shop.set("customer_budget",999)
    shop.set("cash",old_cash)
    if not bool(shop.call("_refill_from_backroom",sku)):
        problems.append("Retail demand advice QA: refill unavailable")
        shop.call("_new_game")
        return
    snap=shop.call("_customer_insight_snapshot")
    if int(snap.get("reserve",-1))!=0 or int(snap.get("stock",-1))!=1 or not str(snap.get("condition","")).contains("within budget"):
        problems.append("Retail demand advice QA: refill not reflected in snapshot")
    shop.set("customer_budget",1)
    snap=shop.call("_customer_insight_snapshot")
    if not str(snap.get("assistance","")).contains("Review price"):
        problems.append("Retail demand advice QA: over-budget advice missing")
    shop.set("customer_budget",999)
    shop.set("customer_phase","pay")
    shopper.set_meta("checkout_selection_started",true)
    # No basket exists, so a locked selection cannot silently use another unit.
    snap=shop.call("_customer_insight_snapshot")
    var chart: Control=shop.get("ledger_customer_chart") as Control
    chart.call("set_snapshot",snap,false)
    if snap.has("price") or snap.has("quote") or not str(snap.get("condition","")).contains("no longer available") or not str(chart.call("readable_summary")).contains("Shelf price —"):
        problems.append("Retail demand advice QA: missing checkout selection shown as valid price")
    shop.set("day_visitors",5)
    shop.set("day_no_stock",2)
    shop.set("day_over_budget",1)
    before=shop.call("_build_save_payload")
    var day_snapshot: Dictionary=shop.call("_day_overview_snapshot")
    shop.call("_refresh_ledger_day")
    var day_labels: Array=shop.get("ledger_day_labels")
    if int(day_snapshot.get("missing",-1))!=2 or int(day_snapshot.get("over_budget",-1))!=1 or not (day_labels[5] as Label).text.contains("Missing: 2") or not (day_labels[5] as Label).text.contains("Over budget: 1"):
        problems.append("Retail demand advice QA: day counters not reflected")
    if before!=shop.call("_build_save_payload"):
        problems.append("Retail demand advice QA: viewing day counters changed save")
    shop.call("_new_game")
    print("RETAIL DEMAND ADVICE QA: reserve-first, budget, refill, missing selection and live day counters")

func _check_customer_demand_economy(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var demand_rng: RandomNumberGenerator=shop.get("rng") as RandomNumberGenerator
    var previous_rng: int=demand_rng.state
    demand_rng.seed=113
    var products: Array=shop.get_script().get_script_constant_map()["PRODUCTS"]
    var categories: Array=shop.get_script().get_script_constant_map()["PRODUCT_CATEGORIES"]
    var assortment: Array[int]=[0,1,2]
    var policies: Array[String]=["base","ceiling","cost_plus_one","base","base"]
    var opening_cash: int=int(shop.get("cash"))
    var cumulative_revenue: int=0
    var cumulative_outlays: int=0
    var cumulative_bonus: int=0
    var cumulative_sales: int=0
    var visits: int=0
    var previous_appearance: int=-1
    var requested: Dictionary={}
    var budgets: Dictionary={}
    for day_index in range(policies.size()):
        var day_number: int=day_index+1
        var policy: String=policies[day_index]
        if int(shop.get("day"))!=day_number:
            problems.append("Demand economy QA: wrong business day")
            break
        var day_open_cash: int=int(shop.get("cash"))
        for sku in assortment:
            var desired: int=int(products[sku]["base"])
            if policy=="ceiling":
                desired=999
            elif policy=="cost_plus_one":
                desired=int(shop.call("_supplier_cost",sku))+1
            var current: int=int((shop.get("prices") as Array)[sku])
            if current!=desired:
                shop.call("_change_price",sku,desired-current)
        var counts: Dictionary={"ready":0,"out_of_stock":0,"over_budget":0}
        for visit in range(4):
            # Deliberately leave the first shop empty; later arrivals see the
            # paid assortment plus any stock carried over from prior days.
            if day_index!=0 or visit!=0:
                for sku in assortment:
                    if int((shop.get("stock") as Array)[sku])==0 and str(shop.call("_catalogue_buy_block",sku)).is_empty():
                        shop.call("_buy_product",sku)
                        if int(shop.get("carrying"))==sku:
                            shop.call("_stock_from_desk",sku)
                        else:
                            problems.append("Demand economy QA: permitted procurement failed")
            shop.call("_spawn_customer")
            var shopper: Node3D=shop.get("customer") as Node3D
            if not is_instance_valid(shopper):
                problems.append("Demand economy QA: visitor not generated")
                break
            visits+=1
            var target: int=int(shop.get("customer_target"))
            var budget: int=int(shop.get("customer_budget"))
            var avatar: int=int(shop.get("last_customer_appearance"))
            if target<0 or target>=products.size() or budget<1 or avatar<0 or avatar>=6:
                problems.append("Demand economy QA: invalid generated request")
                shop.call("_dismiss_customer")
                break
            if avatar==previous_appearance or int(shop.get("total_sales"))<int(products[target]["unlock"]):
                problems.append("Demand economy QA: repeated appearance or locked product request")
            previous_appearance=avatar
            requested[str(target)]=int(requested.get(str(target),0))+1
            budgets[str(budget)]=true
            var available: int=int((shop.get("stock") as Array)[target])
            var asking: int=int(shop.call("_next_unit_price",target))
            var expected: String="out_of_stock" if available==0 else ("over_budget" if asking>budget else "ready")
            var alternatives: Array=shop.call("_customer_alternatives")
            for alternative in alternatives:
                if int(alternative)==target or int(categories[int(alternative)])!=int(categories[target]) or int((shop.get("stock") as Array)[int(alternative)])<=0 or int(shop.call("_next_unit_price",int(alternative)))>budget:
                    problems.append("Demand economy QA: unaffordable or unrelated substitute")
            shop.call("_route_customer_to_checkout")
            var assessment: Dictionary=shop.call("_checkout_assessment")
            if str(assessment.get("status",""))!=expected or (available>0 and int(assessment.get("price",0))!=asking):
                problems.append("Demand economy QA: generated demand and checkout disagree")
            if day_index==0 and visit==0 and expected!="out_of_stock":
                problems.append("Demand economy QA: empty shop accepted demand")
            if policy=="ceiling" and expected=="ready":
                problems.append("Demand economy QA: ceiling price accepted unexpectedly")
            if policy=="cost_plus_one" and target in assortment and available>0 and expected!="ready":
                problems.append("Demand economy QA: affordable stocked item rejected")
            counts[expected]=int(counts[expected])+1
            var wallet: int=int(shop.get("cash"))
            var sales_before: int=int(shop.get("total_sales"))
            var revenue_before: int=int(shop.get("total_revenue"))
            if not bool(shop.call("_complete_sale")):
                problems.append("Demand economy QA: checkout unexpectedly failed to save")
            var sold: int=1 if expected=="ready" else 0
            if int(shop.get("cash"))!=wallet+asking*sold or int(shop.get("total_sales"))!=sales_before+sold or int(shop.get("total_revenue"))!=revenue_before+asking*sold or int((shop.get("stock") as Array)[target])!=available-sold:
                problems.append("Demand economy QA: refusal or sale accounting mismatch")
            shop.call("_dismiss_customer")
        var revenue: int=int(shop.get("day_revenue"))
        var outlays: int=int(shop.get("day_cost"))
        var sales: int=int(shop.get("day_sales"))
        var bonus: int=8+mini(day_number,10)*2 if sales>=int(shop.call("_daily_sales_target")) else 0
        if sales!=int(counts["ready"]) or int(shop.get("day_no_stock"))!=int(counts["out_of_stock"]) or int(shop.get("day_over_budget"))!=int(counts["over_budget"]) or int(shop.get("cash"))!=day_open_cash+revenue-outlays:
            problems.append("Demand economy QA: daily outcome counters or cash mismatch")
        shop.call("_finish_day")
        var history: Array=shop.get("daily_history")
        var record: Dictionary=history.back() if not history.is_empty() else {}
        if history.size()!=day_number or int(record.get("bonus",-1))!=bonus or int(record.get("sales",-1))!=sales or int(record.get("cash_change",0))!=revenue-outlays+bonus:
            problems.append("Demand economy QA: daily ledger mismatch")
        cumulative_revenue+=revenue
        cumulative_outlays+=outlays
        cumulative_bonus+=bonus
        cumulative_sales+=sales
        print("DEMAND ECONOMY DAY %d: %s visits=%d sold=%d missing=%d expensive=%d revenue=%d outlays=%d bonus=%d cash=%d" % [day_number,policy,int(shop.get("day_visitors")),sales,int(counts["out_of_stock"]),int(counts["over_budget"]),revenue,outlays,bonus,int(shop.get("cash"))])
        shop.call("_close_report")
        if int(shop.get("cash"))!=opening_cash+cumulative_revenue-cumulative_outlays+cumulative_bonus or int(shop.get("total_sales"))!=cumulative_sales or int(shop.get("total_revenue"))!=cumulative_revenue or int(shop.get("total_goal_rewards"))!=cumulative_bonus:
            problems.append("Demand economy QA: cumulative reconciliation failed")
    if visits!=20 or int(shop.get("total_visitors"))!=visits or int(shop.get("day"))!=6 or requested.is_empty() or budgets.size()<2:
        problems.append("Demand economy QA: sample incomplete or budget variation absent")
    print("DEMAND ECONOMY QA: visits=%d distinct_requests=%d distinct_budgets=%d sales=%d revenue=%d outlays=%d rewards=%d final_cash=%d" % [visits,requested.size(),budgets.size(),cumulative_sales,cumulative_revenue,cumulative_outlays,cumulative_bonus,int(shop.get("cash"))])
    demand_rng.state=previous_rng
    shop.call("_new_game")

func _check_multiday_business(shop: Node, problems: Array[String]) -> void:
    var previous_path: String=str(shop.get("qa_isolated_save_path"))
    var previous_fault: String=str(shop.get("qa_save_fault_stage"))
    var previous_upgrade: bool=bool(shop.get("qa_enable_backroom_upgrades"))
    var previous_rules: bool=bool(shop.get("qa_use_player_backroom_rules"))
    var path: String="user://lcg_p05_qa_multiday_112.json"
    for suffix in ["",".bak",".draft",".pending"]:
        var file: String=path+suffix
        if FileAccess.file_exists(file):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
    shop.set("qa_isolated_save_path",path)
    shop.set("qa_save_fault_stage","")
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var sku: int=0
    var planned: Array[int]=[2,3,2,4]
    var cumulative_revenue: int=0
    var cumulative_outlays: int=0
    var cumulative_rewards: int=0
    var cumulative_sales: int=0
    var start_cash: int=int(shop.get("cash"))
    var reserve_appearance: int=-1
    for business_day in range(1,5):
        if int(shop.get("day"))!=business_day:
            problems.append("Multiday QA: skipped or repeated day")
            break
        var opening_cash: int=int(shop.get("cash"))
        if int(shop.get("day_sales"))!=0 or int(shop.get("day_cost"))!=0 or int(shop.get("day_revenue"))!=0:
            problems.append("Multiday QA: daily counters not reset")
        var supply: Array=shop.get("supplier_remaining")
        for index in range(supply.size()):
            if int(supply[index])!=int(shop.call("_daily_supplier_quota",index)):
                problems.append("Multiday QA: opening supplier quota mismatch")
                break
        if business_day==1:
            shop.call("_buy_product",sku)
            if int(shop.get("carrying"))==sku:
                shop.set("held_condition",0)
                shop.call("_refresh_held_condition_metadata")
                if not bool(shop.call("_inspect_held_condition")) or not bool(shop.call("_clean_held_condition")) or not bool(shop.call("_repair_held_condition")):
                    problems.append("Multiday QA: first day restoration failed")
                reserve_appearance=int(shop.get("held_textile_variant"))
                if not bool(shop.call("_store_carried_backroom",sku)):
                    problems.append("Multiday QA: restored reserve storage failed")
            else:
                problems.append("Multiday QA: reserve purchase failed")
        if business_day==2:
            if (shop.get("condition_reserve") as Dictionary).get(str(sku),[])!=[11] or not bool(shop.call("_refill_from_backroom",sku)):
                problems.append("Multiday QA: overnight restored stock unavailable")
            elif (shop.get("condition_shelf") as Dictionary).get(str(sku),[])!=[11] or int(shop.call("_textile_variant_for_unit",sku,0))!=reserve_appearance:
                problems.append("Multiday QA: overnight restored identity changed")
        for sale_index in range(planned[business_day-1]):
            var target: int=sku
            if business_day==2 and sale_index==0:
                pass # Sell the actual restored reserve item.
            elif business_day==2 and sale_index==1:
                if not bool(shop.call("_resident_offer_available")):
                    problems.append("Multiday QA: no second-day resident offer")
                    break
                target=int(shop.get("resident_offer_index"))
                shop.call("_accept_resident_offer")
                if int(shop.get("carrying"))!=target:
                    problems.append("Multiday QA: resident purchase failed")
                    break
                shop.call("_stock_from_desk",target)
                if (shop.get("desk_ui") as Control).visible:
                    shop.call("_toggle_desk")
            else:
                shop.call("_buy_product",target)
                if int(shop.get("carrying"))!=target:
                    problems.append("Multiday QA: ordinary purchase failed")
                    break
                shop.call("_stock_from_desk",target)
            shop.set("customer_target",target)
            shop.set("customer_budget",999)
            shop.set("customer_agreed_price",-1)
            var prior_sales: int=int(shop.get("total_sales"))
            if not bool(shop.call("_complete_sale")) or int(shop.get("total_sales"))!=prior_sales+1:
                problems.append("Multiday QA: settlement failed")
                break
        if business_day==4:
            var quote: Dictionary=shop.call("_backroom_upgrade_quote")
            if bool(quote.get("available",false)):
                shop.set("qa_enable_backroom_upgrades",true)
                shop.set("qa_use_player_backroom_rules",false)
                var upgrade_cash: int=int(shop.get("cash"))
                var upgrade_cost: int=int(shop.get("day_cost"))
                var wholesale: int=int(shop.get("total_wholesale"))
                if not bool(shop.call("_qa_purchase_backroom_upgrade",int(quote["target"]),int(quote["fee"]))):
                    problems.append("Multiday QA: earned expansion failed")
                elif int(shop.get("cash"))!=upgrade_cash-int(quote["fee"]) or int(shop.get("day_cost"))!=upgrade_cost+int(quote["fee"]) or int(shop.get("total_wholesale"))!=wholesale or int(shop.call("_active_backroom_capacity"))!=int(quote["capacity"]):
                    problems.append("Multiday QA: expansion accounting mismatch")
                shop.set("qa_enable_backroom_upgrades",previous_upgrade)
                shop.set("qa_use_player_backroom_rules",previous_rules)
            else:
                problems.append("Multiday QA: earned expansion unavailable")
        var revenue: int=int(shop.get("day_revenue"))
        var outlays: int=int(shop.get("day_cost"))
        var sales: int=int(shop.get("day_sales"))
        var bonus: int=8+mini(business_day,10)*2 if sales>=int(shop.call("_daily_sales_target")) else 0
        if sales!=planned[business_day-1] or int(shop.get("cash"))!=opening_cash+revenue-outlays:
            problems.append("Multiday QA: pre-close cash or planned sales mismatch")
        if business_day==2:
            shop.set("qa_save_fault_stage","promote")
        elif business_day==3:
            shop.set("qa_save_fault_stage","before_publish")
        shop.call("_finish_day")
        var closing_cash: int=int(shop.get("cash"))
        var history: Array=shop.get("daily_history")
        var record: Dictionary=history.back() if not history.is_empty() else {}
        if history.size()!=business_day or int(record.get("day",-1))!=business_day or int(record.get("bonus",-1))!=bonus or int(record.get("cash_change",0))!=revenue-outlays+bonus or closing_cash!=opening_cash+revenue-outlays+bonus:
            problems.append("Multiday QA: closed-day ledger or reward mismatch")
        shop.call("_finish_day")
        if history.size()!=business_day or int(shop.get("cash"))!=closing_cash:
            problems.append("Multiday QA: duplicate closing changed rewards")
        cumulative_revenue+=revenue
        cumulative_outlays+=outlays
        cumulative_rewards+=bonus
        cumulative_sales+=sales
        if business_day==2:
            var pending: Dictionary=shop.call("_select_valid_save_data",path)
            if int(pending.get("day",-1))!=business_day or int(pending.get("cash",-1))!=closing_cash or not bool(shop.get("recovered_save")):
                problems.append("Multiday QA: published pending close not recovered")
            shop.set("qa_save_fault_stage","")
            if not bool(shop.call("_apply_save_payload",pending)):
                problems.append("Multiday QA: pending close failed reload")
                break
            shop.call("_recreate_shelf_views")
            shop.call("_enter_game")
        elif business_day==3:
            var committed: Dictionary=shop.call("_select_valid_save_data",path)
            if not bool(shop.get("report_save_pending")) or (committed.get("daily_history",[]) as Array).size()!=business_day-1:
                problems.append("Multiday QA: unpublished close exposed new record")
            shop.call("_close_report")
            if int(shop.get("day"))!=business_day or int(shop.get("cash"))!=closing_cash:
                problems.append("Multiday QA: failed retry advanced day")
            shop.set("qa_save_fault_stage","")
            shop.call("_close_report")
        else:
            shop.call("_close_report")
        if int(shop.get("day"))!=business_day+1 or int(shop.get("cash"))!=closing_cash or int(shop.get("total_sales"))!=cumulative_sales or int(shop.get("total_revenue"))!=cumulative_revenue or int(shop.get("total_goal_rewards"))!=cumulative_rewards or closing_cash!=start_cash+cumulative_revenue-cumulative_outlays+cumulative_rewards:
            problems.append("Multiday QA: cumulative cash, sales or next-day mismatch")
        var disk: Dictionary=shop.call("_select_valid_save_data",path)
        if int(disk.get("day",-1))!=business_day+1 or int(disk.get("cash",-1))!=closing_cash:
            problems.append("Multiday QA: new day not durable")
        shop.set("customer_timer",1000000.0)
    if cumulative_sales!=11 or cumulative_rewards!=38 or int(shop.get("day"))!=5:
        problems.append("Multiday QA: four-day scenario not completed")
    shop.set("qa_save_fault_stage",previous_fault)
    shop.set("qa_isolated_save_path",previous_path)
    shop.set("qa_enable_backroom_upgrades",previous_upgrade)
    shop.set("qa_use_player_backroom_rules",previous_rules)
    for suffix in ["",".bak",".draft",".pending"]:
        var file: String=path+suffix
        if FileAccess.file_exists(file):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
    shop.call("_new_game")
    print("MULTIDAY BUSINESS QA: 4 days, 11 planned sales, reserve restoration, local trade, expansion, daily reward, pending recovery and unpublished close retry")

func _check_advanced_business_durability(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    shop.set("total_sales",3)
    var sku: int=0
    var supply: Array=shop.get("supplier_remaining")
    supply[sku]=3
    var cost: int=int(shop.call("_bulk_price",sku))
    var before: Dictionary=shop.call("_procurement_snapshot",sku)
    var saved: Dictionary=shop.call("_build_save_payload")
    shop.set("qa_force_save_failure",true)
    shop.call("_buy_bulk",sku)
    shop.set("qa_force_save_failure",false)
    var after: Dictionary=shop.call("_build_save_payload")
    saved.erase("notice_history")
    after.erase("notice_history")
    if before!=shop.call("_procurement_snapshot",sku) or saved!=after:
        problems.append("Advanced business QA: failed bulk changed inventory or finances")
    shop.call("_buy_bulk",sku)
    if int((shop.get("stock") as Array)[sku])!=3 or int(shop.get("cash"))!=int(before["cash"])-cost or int(shop.get("day_cost"))!=int(before["day_cost"])+cost or int(shop.get("total_wholesale"))!=int(before["total_wholesale"])+cost or int((shop.get("supplier_remaining") as Array)[sku])!=0:
        problems.append("Advanced business QA: bulk retry did not deliver exactly three")
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    shop.set("day",2)
    shop.set("resident_offer_index",sku)
    shop.set("resident_offer_cost",4)
    shop.set("resident_offer_decided",false)
    shop.call("_open_resident_offer")
    before=shop.call("_procurement_snapshot",sku)
    saved=shop.call("_build_save_payload")
    shop.set("qa_force_save_failure",true)
    shop.call("_accept_resident_offer")
    shop.set("qa_force_save_failure",false)
    after=shop.call("_build_save_payload")
    saved.erase("notice_history")
    after.erase("notice_history")
    if before!=shop.call("_procurement_snapshot",sku) or saved!=after or bool(shop.get("resident_offer_decided")):
        problems.append("Advanced business QA: failed resident purchase consumed offer or funds")
    shop.call("_accept_resident_offer")
    if int(shop.get("carrying"))!=sku or not bool(shop.get("resident_offer_decided")) or int(shop.get("cash"))!=int(saved["cash"])-4 or int(shop.get("resident_purchases_total"))!=int(saved["resident_purchases_total"])+1 or int(shop.get("resident_purchase_spending"))!=int(saved["resident_purchase_spending"])+4 or int((shop.get("supplier_remaining") as Array)[sku])!=int(before["supplier_remaining"]):
        problems.append("Advanced business QA: resident purchase retry accounting")
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("day",2)
    shop.set("resident_offer_index",sku)
    shop.set("resident_offer_cost",4)
    shop.set("resident_offer_decided",false)
    shop.call("_open_resident_offer")
    shop.set("qa_force_save_failure",true)
    shop.call("_decline_resident_offer")
    shop.set("qa_force_save_failure",false)
    if bool(shop.get("resident_offer_decided")):
        problems.append("Advanced business QA: failed decline consumed offer")
    shop.call("_decline_resident_offer")
    if not bool(shop.get("resident_offer_decided")):
        problems.append("Advanced business QA: decline retry did not consume offer")
    shop.call("_new_game")
    shop.set("tutorial_active",true)
    shop.set("tutorial_step",3)
    var old_price: int=int((shop.get("prices") as Array)[sku])
    saved=shop.call("_build_save_payload")
    shop.set("qa_force_save_failure",true)
    shop.call("_change_price",sku,1)
    shop.set("qa_force_save_failure",false)
    after=shop.call("_build_save_payload")
    saved.erase("notice_history")
    after.erase("notice_history")
    if saved!=after:
        problems.append("Advanced business QA: failed price change advanced tutorial or price")
    shop.call("_change_price",sku,1)
    if int((shop.get("prices") as Array)[sku])!=old_price+1 or int(shop.get("tutorial_step"))!=4:
        problems.append("Advanced business QA: price retry failed")
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("cash",1000)
    saved=shop.call("_build_save_payload")
    var decor: Array=(shop.get("display_elements") as Array).duplicate()
    shop.set("qa_force_save_failure",true)
    shop.call("_buy_display_upgrade")
    shop.set("qa_force_save_failure",false)
    after=shop.call("_build_save_payload")
    saved.erase("notice_history")
    after.erase("notice_history")
    if saved!=after or decor!=shop.get("display_elements"):
        problems.append("Advanced business QA: failed display upgrade changed decor or funds")
    shop.call("_buy_display_upgrade")
    var upgrade_prices: Array=shop.get_script().get_script_constant_map()["DISPLAY_LEVEL_PRICES"]
    var fee: int=int(upgrade_prices[int(saved["display_level"])])
    if int(shop.get("display_level"))!=int(saved["display_level"])+1 or int(shop.get("cash"))!=int(saved["cash"])-fee or int(shop.get("day_cost"))!=int(saved["day_cost"])+fee:
        problems.append("Advanced business QA: display upgrade retry accounting")
    shop.call("_new_game")
    print("ADVANCED BUSINESS DURABILITY QA: bulk, resident acceptance and decline, price tutorial and display upgrade failure/retry")

func _check_checkout_durability(shop: Node, problems: Array[String]) -> void:
    for consigned in [false,true]:
        shop.call("_new_game")
        shop.set("tutorial_active",false)
        shop.set("customer_timer",1000000.0)
        shop.set("cash",1000)
        var sku: int=1 if consigned else 0
        var products: Array=shop.get_script().get_script_constant_map()["PRODUCTS"]
        if consigned:
            var inventory: Array=shop.get("stock")
            var supplier: Array=shop.get("consignment_stock")
            inventory[sku]=1
            supplier[sku]=1
            shop.call("_refresh_shelf",sku)
        else:
            shop.call("_buy_product",sku)
            if int(shop.get("carrying"))!=sku:
                problems.append("Checkout durability: purchase unavailable")
                continue
            shop.call("_stock_from_desk",sku)
        shop.call("_spawn_customer")
        var shopper: Node3D=shop.get("customer") as Node3D
        if not is_instance_valid(shopper):
            problems.append("Checkout durability: no shopper")
            continue
        shop.set("customer_target",sku)
        shop.set("customer_agreed_price",-1)
        shop.set("customer_budget",999)
        shop.set("customer_helped_this_visit",true)
        shop.call("_route_customer_to_checkout")
        var basket: Node3D=shopper.get_node_or_null("CheckoutBasket") as Node3D
        if basket==null:
            problems.append("Checkout durability: no locked basket")
            continue
        var before: Dictionary=shop.call("_checkout_transaction_snapshot",sku)
        var saved: Dictionary=shop.call("_build_save_payload")
        var price: int=int(shop.call("_customer_checkout_price"))
        var settlement: int=int(products[sku]["cost"]) if consigned else 0
        var manager: Node=shop.get("ui_vfx") as Node
        var credit_count: int=int(manager.get("trigger_count"))
        var sound_count: int=int(shop.get("qa_sale_sound_count"))
        var basket_id: int=basket.get_instance_id()
        shop.set("qa_force_save_failure",true)
        var accepted: bool=bool(shop.call("_complete_sale"))
        shop.set("qa_force_save_failure",false)
        var after: Dictionary=shop.call("_build_save_payload")
        saved.erase("notice_history")
        after.erase("notice_history")
        var kept: Node3D=shopper.get_node_or_null("CheckoutBasket") as Node3D
        if accepted or before!=shop.call("_checkout_transaction_snapshot",sku) or saved!=after or kept==null or (kept!=null and kept.get_instance_id()!=basket_id) or bool(shopper.get_meta("checkout_resolved",false)) or shopper.has_node("PurchasedParcel") or int(manager.get("trigger_count"))!=credit_count or int(shop.get("qa_sale_sound_count"))!=sound_count:
            problems.append("Checkout durability: failed payment mutated ledger, basket or success effects")
        if not bool(shop.call("_complete_sale")):
            problems.append("Checkout durability: payment retry failed")
            continue
        var paid: Dictionary=shop.call("_build_save_payload")
        if int(paid["cash"])!=int(saved["cash"])+price-settlement or int(paid["total_revenue"])!=int(saved["total_revenue"])+price or int(paid["day_revenue"])!=int(saved["day_revenue"])+price or int(paid["day_cost"])!=int(saved["day_cost"])+settlement or int(paid["total_wholesale"])!=int(saved["total_wholesale"])+settlement or int(paid["day_consignment_paid"])!=int(saved["day_consignment_paid"])+settlement or int(paid["total_consignment_paid"])!=int(saved["total_consignment_paid"])+settlement or int(paid["total_sales"])!=int(saved["total_sales"])+1 or int(paid["stock"][sku])!=0 or int(paid["consignment_stock"][sku])!=0:
            problems.append("Checkout durability: successful settlement incorrect")
        if not shopper.has_node("PurchasedParcel") or shopper.has_node("CheckoutBasket") or not bool(shopper.get_meta("checkout_resolved",false)) or int(manager.get("trigger_count"))!=credit_count+1 or int(paid["total_helped_sales"])!=int(saved["total_helped_sales"])+1:
            problems.append("Checkout durability: successful feedback or memory incorrect")
        shop.call("_complete_sale")
        if paid!=shop.call("_build_save_payload"):
            problems.append("Checkout durability: duplicate payment mutated save")
    # Exercise the actual timed payment path with persistent failure: one
    # retry, then a safe exit without blocking the store or inventing revenue.
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    shop.call("_buy_product",0)
    shop.call("_stock_from_desk",0)
    shop.call("_spawn_customer")
    var visitor: Node3D=shop.get("customer") as Node3D
    if is_instance_valid(visitor):
        shop.set("customer_target",0)
        shop.set("customer_agreed_price",-1)
        shop.set("customer_budget",999)
        shop.call("_route_customer_to_checkout")
        shop.set("customer_phase","pay")
        shop.set("customer_wait",0.0)
        var cash_before: int=int(shop.get("cash"))
        var sales_before: int=int(shop.get("total_sales"))
        shop.set("qa_force_save_failure",true)
        shop.call("_update_customer",0.01)
        if str(shop.get("customer_phase"))!="pay" or not bool(visitor.get_meta("checkout_save_retried",false)) or not visitor.has_node("CheckoutBasket"):
            problems.append("Checkout durability: first failed payment did not preserve basket for retry")
        shop.set("customer_wait",0.0)
        shop.call("_update_customer",0.01)
        shop.set("qa_force_save_failure",false)
        if str(shop.get("customer_phase"))!="paid_reaction" or str(visitor.get_meta("visit_outcome",""))!="save_failed" or visitor.has_node("CheckoutBasket") or visitor.has_node("PurchasedParcel") or int(shop.get("cash"))!=cash_before or int(shop.get("total_sales"))!=sales_before or int((shop.get("stock") as Array)[0])!=1:
            problems.append("Checkout durability: persistent failure did not cancel safely")
    else:
        problems.append("Checkout durability: timed fixture unavailable")
    shop.set("qa_force_save_failure",false)
    shop.call("_new_game")
    print("CHECKOUT DURABILITY QA: ordinary and consignment rollback, locked basket, exact retry, memory and credit, duplicate guard, bounded retry and safe cancellation")

func _check_procurement_durability(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    shop.set("tutorial_active",true)
    shop.set("tutorial_step",1)
    var sku: int=0
    var held: Node3D=shop.get("held_item") as Node3D
    var before: Dictionary=shop.call("_procurement_snapshot",sku)
    var saved: Dictionary=shop.call("_build_save_payload")
    var cost: int=int(shop.call("_supplier_cost",sku))
    shop.set("qa_force_save_failure",true)
    shop.call("_buy_product",sku)
    shop.set("qa_force_save_failure",false)
    var after: Dictionary=shop.call("_build_save_payload")
    saved.erase("notice_history")
    after.erase("notice_history")
    if before!=shop.call("_procurement_snapshot",sku) or saved!=after or held.get_child_count()!=0:
        problems.append("Procurement durability: failed hand purchase changed data or model")
    shop.call("_buy_product",sku)
    if int(shop.get("carrying"))!=sku or int(shop.get("cash"))!=int(before["cash"])-cost or int(shop.get("day_cost"))!=int(before["day_cost"])+cost or int(shop.get("total_wholesale"))!=int(before["total_wholesale"])+cost or int((shop.get("supplier_remaining") as Array)[sku])!=int(before["supplier_remaining"])-1 or int(shop.get("tutorial_step"))!=2 or held.get_child_count()!=1:
        problems.append("Procurement durability: hand purchase retry failed")
        shop.call("_new_game")
        return
    var model_id: int=held.get_child(0).get_instance_id()
    var condition: int=int(shop.get("held_condition"))
    before=shop.call("_inventory_transfer_snapshot",sku)
    saved=shop.call("_build_save_payload")
    shop.set("qa_force_save_failure",true)
    shop.call("_stock_from_desk",sku)
    shop.set("qa_force_save_failure",false)
    after=shop.call("_build_save_payload")
    saved.erase("notice_history")
    after.erase("notice_history")
    if before!=shop.call("_inventory_transfer_snapshot",sku) or saved!=after or held.get_child_count()!=1 or (held.get_child_count()==1 and held.get_child(0).get_instance_id()!=model_id):
        problems.append("Procurement durability: failed shelf placement changed stock, tutorial or model")
    shop.call("_stock_from_desk",sku)
    if int(shop.get("carrying"))!=-1 or int(shop.get("tutorial_step"))!=3 or int((shop.get("stock") as Array)[sku])!=1 or (shop.get("condition_shelf") as Dictionary).get(str(sku),[])!=[condition] or held.get_child_count()!=0:
        problems.append("Procurement durability: shelf placement retry failed")
        shop.call("_new_game")
        return
    shop.set("tutorial_active",false)
    before=shop.call("_procurement_snapshot",sku)
    saved=shop.call("_build_save_payload")
    cost=int(shop.call("_supplier_cost",sku))
    shop.set("qa_force_save_failure",true)
    var accepted: bool=bool(shop.call("_buy_to_backroom",sku))
    shop.set("qa_force_save_failure",false)
    after=shop.call("_build_save_payload")
    saved.erase("notice_history")
    after.erase("notice_history")
    if accepted or before!=shop.call("_procurement_snapshot",sku) or saved!=after:
        problems.append("Procurement durability: failed reserve purchase changed supplier or economy")
    if not bool(shop.call("_buy_to_backroom",sku)) or int(shop.get("cash"))!=int(before["cash"])-cost or int(shop.get("day_cost"))!=int(before["day_cost"])+cost or int(shop.get("total_wholesale"))!=int(before["total_wholesale"])+cost or int((shop.get("supplier_remaining") as Array)[sku])!=int(before["supplier_remaining"])-1 or int((shop.get("backroom_stock") as Array)[sku])!=1 or int((shop.get("stock") as Array)[sku])!=1:
        problems.append("Procurement durability: reserve purchase retry failed")
    shop.call("_new_game")
    print("PROCUREMENT DURABILITY QA: hand purchase, direct display, tutorial progression, reserve purchase, supplier, appearance RNG and financial rollback")

func _check_inventory_transfer_rollback(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    var sku: int=0
    shop.call("_buy_product",sku)
    if int(shop.get("carrying"))!=sku:
        problems.append("Inventory transfer QA: purchase unavailable")
        shop.call("_new_game")
        return
    shop.set("held_condition",0)
    shop.call("_refresh_held_condition_metadata")
    if not bool(shop.call("_inspect_held_condition")) or not bool(shop.call("_clean_held_condition")) or not bool(shop.call("_repair_held_condition")):
        problems.append("Inventory transfer QA: restoration unavailable")
        shop.call("_new_game")
        return
    var held: Node3D=shop.get("held_item") as Node3D
    var model_id: int=held.get_child(0).get_instance_id() if held.get_child_count()>0 else -1
    var actions: Array[String]=["_store_carried_backroom","_take_reserve_item","_store_carried_backroom","_refill_from_backroom"]
    for action in actions:
        var before: Dictionary=shop.call("_inventory_transfer_snapshot",sku)
        var old_cash: int=int(shop.get("cash"))
        var old_cost: int=int(shop.get("day_cost"))
        var old_model_id: int=held.get_child(0).get_instance_id() if held.get_child_count()>0 else -1
        var saved: Dictionary=shop.call("_build_save_payload")
        shop.set("qa_force_save_failure",true)
        var accepted: bool=bool(shop.call(action,sku))
        shop.set("qa_force_save_failure",false)
        var after: Dictionary=shop.call("_build_save_payload")
        saved.erase("notice_history")
        after.erase("notice_history")
        var current_model_id: int=held.get_child(0).get_instance_id() if held.get_child_count()>0 else -1
        if accepted or before!=shop.call("_inventory_transfer_snapshot",sku) or saved!=after or current_model_id!=old_model_id:
            problems.append("Inventory transfer QA: failed save mutated state or held model: " + action)
        if not bool(shop.call(action,sku)):
            problems.append("Inventory transfer QA: retry failed: " + action)
            shop.call("_new_game")
            return
        if int(shop.get("cash"))!=old_cash or int(shop.get("day_cost"))!=old_cost:
            problems.append("Inventory transfer QA: free transfer modified economy: " + action)
    var final_state: Dictionary=shop.call("_build_save_payload")
    if model_id<0 or int(final_state["carrying"])!=-1 or int(final_state["backroom_stock"][sku])!=0 or int(final_state["stock"][sku])!=1 or (final_state["condition_shelf"] as Dictionary).get(str(sku),[])!=[11]:
        problems.append("Inventory transfer QA: restored item not retained after retries")
    shop.call("_new_game")
    print("INVENTORY TRANSFER QA: four forced failures and retries, exact ledgers, appearance RNG, held model, economy and restored condition checked")

func _check_restoration_lifecycle(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    var initial: Dictionary=shop.call("_build_save_payload")
    var sku: int=0
    shop.call("_buy_product",sku)
    if int(shop.get("carrying"))!=sku:
        problems.append("Restoration lifecycle: purchase unavailable")
        shop.call("_new_game")
        return
    var paid: Dictionary=shop.call("_build_save_payload")
    var cost: int=int(initial["cash"])-int(paid["cash"])
    if cost<=0 or int(paid["day_cost"])-int(initial["day_cost"])!=cost or int(paid["total_wholesale"])-int(initial["total_wholesale"])!=cost:
        problems.append("Restoration lifecycle: procurement accounting mismatch")
    # Select a reproducible Well-Loved test grade; retain the actual purchased appearance.
    shop.set("held_condition",0)
    shop.call("_refresh_held_condition_metadata")
    shop.call("_refresh_receiving_status")
    var appearance: int=int(shop.get("held_textile_variant"))
    if not bool(shop.call("_inspect_held_condition")) or not bool(shop.call("_clean_held_condition")):
        problems.append("Restoration lifecycle: free care failed")
        shop.call("_new_game")
        return
    var cleaned: Dictionary=shop.call("_build_save_payload")
    var quote: Dictionary=shop.call("_restoration_quote",sku,7)
    if int(cleaned["cash"])!=int(paid["cash"]) or int(cleaned["day_cost"])!=int(paid["day_cost"]) or int(cleaned["held_condition"])!=7 or quote.is_empty():
        problems.append("Restoration lifecycle: free care or quote mismatch")
        shop.call("_new_game")
        return
    shop.set("qa_force_save_failure",true)
    var failed: bool=bool(shop.call("_repair_held_condition"))
    shop.set("qa_force_save_failure",false)
    if failed or int(shop.get("cash"))!=int(cleaned["cash"]) or int(shop.get("day_cost"))!=int(cleaned["day_cost"]) or int(shop.get("held_condition"))!=7:
        problems.append("Restoration lifecycle: failed repair changed paid unit")
    if not bool(shop.call("_repair_held_condition")):
        problems.append("Restoration lifecycle: repair retry failed")
        shop.call("_new_game")
        return
    var restored: Dictionary=shop.call("_build_save_payload")
    var fee: int=int(quote["cost"])
    if int(restored["held_condition"])!=11 or int(restored["cash"])!=int(paid["cash"])-fee or int(restored["day_cost"])!=int(paid["day_cost"])+fee or int(shop.get("held_textile_variant"))!=appearance:
        problems.append("Restoration lifecycle: restored identity or fee mismatch")
    if not bool(shop.call("_store_carried_backroom",sku)):
        problems.append("Restoration lifecycle: reserve transfer failed")
        shop.call("_new_game")
        return
    var reserve: Dictionary=shop.call("_build_save_payload")
    if (reserve["condition_reserve"] as Dictionary).get(str(sku),[])!=[11] or not bool(shop.call("_apply_save_payload",reserve)):
        problems.append("Restoration lifecycle: reserve reload failed")
        shop.call("_new_game")
        return
    shop.call("_recreate_shelf_views")
    if not bool(shop.call("_refill_from_backroom",sku)):
        problems.append("Restoration lifecycle: display transfer failed")
        shop.call("_new_game")
        return
    var displayed: Dictionary=shop.call("_build_save_payload")
    if (displayed["condition_shelf"] as Dictionary).get(str(sku),[])!=[11] or int(displayed["backroom_stock"][sku])!=0 or int(displayed["cash"])!=int(restored["cash"]) or int(displayed["day_cost"])!=int(restored["day_cost"]) or int(shop.call("_textile_variant_for_unit",sku,0))!=appearance:
        problems.append("Restoration lifecycle: stock, identity or free transfer mismatch")
    shop.call("_spawn_customer")
    var shopper: Node3D=shop.get("customer") as Node3D
    if not is_instance_valid(shopper):
        problems.append("Restoration lifecycle: customer unavailable")
        shop.call("_new_game")
        return
    shop.set("customer_target",sku)
    shop.set("customer_agreed_price",-1)
    shop.set("customer_budget",999)
    shop.call("_route_customer_to_checkout")
    var basket: Node3D=shopper.get_node_or_null("CheckoutBasket") as Node3D
    var expected_price: int=int(quote["after"])
    if basket==null or int(basket.get_meta("preview_condition",-1))!=11 or int(basket.get_meta("preview_appearance",-1))!=appearance or int(basket.get_meta("preview_asking_price",-1))!=expected_price:
        problems.append("Restoration lifecycle: basket lost restored identity or price")
        shop.call("_new_game")
        return
    shop.call("_buy_product",sku)
    if int(shop.get("carrying"))!=sku:
        problems.append("Restoration lifecycle: second purchase unavailable")
        shop.call("_new_game")
        return
    var second_condition: int=int(shop.get("held_condition"))
    shop.call("_stock_from_desk",sku)
    var before_sale: Dictionary=shop.call("_build_save_payload")
    if int(before_sale["stock"][sku])!=2 or int(shop.call("_basket_sale_ordinal",sku,basket))!=0 or int(shop.call("_customer_checkout_price"))!=expected_price:
        problems.append("Restoration lifecycle: restock changed locked choice")
    shop.call("_complete_sale")
    var settled: Dictionary=shop.call("_build_save_payload")
    var parcel: Node3D=shopper.get_node_or_null("PurchasedParcel") as Node3D
    if int(settled["cash"])!=int(before_sale["cash"])+expected_price or int(settled["day_revenue"])!=int(before_sale["day_revenue"])+expected_price or int(settled["total_revenue"])!=int(before_sale["total_revenue"])+expected_price or int(settled["total_sales"])!=int(before_sale["total_sales"])+1 or int(settled["day_cost"])!=int(before_sale["day_cost"]) or int(settled["stock"][sku])!=1 or (settled["condition_shelf"] as Dictionary).get(str(sku),[])!=[second_condition]:
        problems.append("Restoration lifecycle: settlement or remaining unit mismatch")
    if parcel==null or int(parcel.get_meta("sold_condition",-1))!=11 or int(parcel.get_meta("sold_appearance",-1))!=appearance or int(parcel.get_meta("sold_price",-1))!=expected_price:
        problems.append("Restoration lifecycle: paid parcel identity mismatch")
    shop.call("_complete_sale")
    if settled!=shop.call("_build_save_payload"):
        problems.append("Restoration lifecycle: duplicate checkout changed save")
    if not bool(shop.call("_apply_save_payload",settled)) or int(shop.get("cash"))!=int(settled["cash"]) or (shop.get("condition_shelf") as Dictionary).get(str(sku),[])!=[second_condition]:
        problems.append("Restoration lifecycle: settled save failed reload")
    shop.call("_new_game")
    print("RESTORATION LIFECYCLE QA: paid procurement, care rollback and retry, reserve reload, display, locked basket, same-SKU restock, settlement, duplicate guard and reload checked")

func _check_restoration_valuation_and_materials(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    shop.call("_buy_product",0)
    if int(shop.get("carrying"))!=0:
        problems.append("Valuation QA purchase unavailable")
        return
    var saved: Dictionary=shop.call("_build_save_payload")
    for record in [0,1,2,9,10,12]:
        if int(shop.call("_condition_estimate",0,record))!=-1:
            problems.append("Valuation quoted unknown or invalid grade")
    for pair in [[3,16],[4,18],[5,23],[7,18],[8,23],[11,23]]:
        if int(shop.call("_condition_estimate",0,pair[0]))!=int(pair[1]):
            problems.append("Condition estimate incorrect")
    if int(shop.call("_condition_estimate",-1,11))!=-1 or int(shop.call("_condition_estimate",27,11))!=-1:
        problems.append("Valuation accepted invalid SKU")
    if saved!=shop.call("_build_save_payload"):
        problems.append("Valuation mutated business state")
    shop.set("held_condition",7)
    shop.call("_refresh_receiving_status")
    var sign: Label3D=shop.get("backroom_receiving_sign")
    if not sign.text.contains("EST. $18"):
        problems.append("Receiving valuation quote missing")
    var prices: Array=(shop.get("prices") as Array).duplicate()
    if not bool(shop.call("_repair_held_condition")) or not sign.text.contains("EST. $23") or shop.get("prices")!=prices:
        problems.append("Repair valuation did not update or changed actual price")
    var holder:=Node3D.new()
    shop.add_child(holder)
    var prior_contrast: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    var suitcase: Node3D=shop.call("_make_luggage_variant",holder,Vector3.ZERO,1.0,1) as Node3D
    var luggage_id: int=suitcase.get_instance_id()
    var marks: Array=suitcase.find_children("WearMark*","Node3D",true,false)
    if marks.size()!=3:
        problems.append("Restoration QA wear accents missing")
    shop.call("_apply_item_condition_visual",suitcase,11)
    for mark in marks:
        if mark.visible:
            problems.append("Restored luggage still shows raised wear accents")
    if suitcase.get_instance_id()!=luggage_id or int(suitcase.get_meta("luggage_style",-1))!=1:
        problems.append("Restoration changed luggage model or appearance")
    shop.call("_apply_item_condition_visual",suitcase,7)
    for i in range(marks.size()):
        if marks[i].visible!=(i==0):
            problems.append("Reused cleaned luggage failed to restore remaining wear")
    shop.call("_apply_item_condition_visual",suitcase,3)
    for mark in marks:
        if not mark.visible:
            problems.append("Reused well-loved luggage failed to restore original accents")
    var model: Node3D=shop.call("_model",holder,"expanded/sideTable",Vector3.ZERO,1.0) as Node3D
    shop.call("_apply_furniture_variant",model,4)
    var bounds_before: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
    shop.call("_apply_item_condition_visual",model,11)
    var checked: int=0
    for node in model.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        for surface in mesh.get_meta("furniture_wood_surfaces",[]):
            checked+=1
            var bounds: AABB=(mesh.get_meta("furniture_wood_bounds",{}) as Dictionary).get(surface,AABB())
            var normal: ShaderMaterial=shop.call("_furniture_finish",4,bounds) as ShaderMaterial
            var restored: ShaderMaterial=mesh.get_surface_override_material(int(surface)) as ShaderMaterial
            if normal==null or restored==null or normal==restored:
                problems.append("Restoration wood finish missing distinct cached material")
                continue
            if not is_equal_approx(float(restored.get_shader_parameter("paint_wear")),float(normal.get_shader_parameter("paint_wear"))*0.25):
                problems.append("Restoration paint wear not reduced")
            if float(restored.get_shader_parameter("finish_roughness"))>=float(normal.get_shader_parameter("finish_roughness")):
                problems.append("Restoration roughness not reduced")
            if restored!=shop.call("_furniture_finish",4,bounds,true):
                problems.append("Restoration finish not shared")
    if checked==0 or bounds_before!=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY):
        problems.append("Restoration changed wood geometry or had no wood surface")
    shop.set("high_contrast",true)
    shop.call("_sync_furniture_variant_finishes")
    for node in model.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        for surface in mesh.get_meta("furniture_wood_surfaces",[]):
            if not mesh.get_surface_override_material(int(surface)) is StandardMaterial3D:
                problems.append("Restoration high contrast fallback missing")
    shop.set("high_contrast",false)
    shop.call("_sync_furniture_variant_finishes")
    shop.call("_apply_item_condition_visual",model,7)
    for node in model.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        for surface in mesh.get_meta("furniture_wood_surfaces",[]):
            var bounds: AABB=(mesh.get_meta("furniture_wood_bounds",{}) as Dictionary).get(surface,AABB())
            if mesh.get_surface_override_material(int(surface))!=shop.call("_furniture_finish",4,bounds):
                problems.append("Reused furniture failed to restore original finish")
    shop.remove_child(holder)
    holder.queue_free()
    shop.set("high_contrast",prior_contrast)
    shop.call("_sync_furniture_variant_finishes")
    shop.call("_new_game")
    print("RESTORATION QA: advisory valuation, actual price isolation, reversible wear, cached wood finish and contrast")

# Restoration quotes are marginal, not total profit or a promised sale.
# Condition visuals change neither SKU identity nor stored economic values.
func _check_condition_visual_grades(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var old_contrast: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    var holder:=Node3D.new()
    shop.add_child(holder)
    var snapshot: Dictionary=shop.call("_build_save_payload")
    var records: Array[int]=[0,1,2,3,4,5,6,7,8,11]
    var counts: Array[int]=[3,2,0,3,2,0,1,1,0,0]
    for style in range(10):
        var luggage: Node3D=shop.call("_make_luggage_variant",holder,Vector3.ZERO,1.0,style)
        var marks: Array=luggage.find_children("WearMark*","Node3D",true,false)
        # Style zero is the unchanged imported source asset, not a procedural case.
        # Verify its lack of authored wear geometry and its condition metadata.
        if style==0:
            if not marks.is_empty():
                problems.append("Original imported luggage unexpectedly gained procedural wear")
            for record in records:
                shop.call("_apply_item_condition_visual",luggage,record)
                if int(luggage.get_meta("condition_record",-1))!=record or int(luggage.get_meta("luggage_style",-1))!=0:
                    problems.append("Imported luggage condition metadata or identity mismatch")
            continue
        if marks.size()!=3:
            problems.append("Procedural luggage grade accents missing: %d" % style)
            continue
        var ids: Array[int]=[]
        var poses: Array[Transform3D]=[]
        for mark in marks:
            ids.append(mark.get_instance_id())
            poses.append(mark.transform)
        for i in range(records.size()):
            shop.call("_apply_item_condition_visual",luggage,records[i])
            var count: int=0
            for j in range(marks.size()):
                count+=int(marks[j].visible)
                if marks[j].get_instance_id()!=ids[j] or marks[j].transform!=poses[j]:
                    problems.append("Condition change rebuilt or moved wear geometry")
            if count!=counts[i] or int(luggage.get_meta("luggage_style",-1))!=style:
                problems.append("Luggage wear grade mismatch")
        shop.call("_apply_item_condition_visual",luggage,3)
        for mark in marks:
            if not mark.visible:
                problems.append("Luggage grade did not reverse")
    for style in range(1,6):
        var radio: Node3D=shop.call("_make_radio_variant",holder,Vector3.ZERO,1.0,style)
        var meshes: Array=radio.find_children("*","MeshInstance3D",true,false)
        var checked: int=0
        for mesh in meshes:
            if not mesh.has_meta("radio_finish_key"):
                continue
            var pair: Array=(shop.get("radio_finish_cache") as Dictionary)[mesh.get_meta("radio_finish_key")]
            var normal: ShaderMaterial=pair[0]
            shop.call("_apply_item_condition_visual",radio,11)
            if int(mesh.get_meta("radio_finish_kind",-1)) in [0,1,2]:
                checked+=1
                var restored: ShaderMaterial=mesh.material_override as ShaderMaterial
                if restored==null or restored==normal or float(restored.get_shader_parameter("finish_roughness"))>=float(normal.get_shader_parameter("finish_roughness")):
                    problems.append("Restored radio housing did not use distinct finish")
                elif not is_equal_approx(float(normal.get_shader_parameter("patina_strength")),1.0) or not is_equal_approx(float(restored.get_shader_parameter("patina_strength")),0.18) or restored.get_shader_parameter("tint")!=normal.get_shader_parameter("tint") or restored.get_shader_parameter("finish_kind")!=normal.get_shader_parameter("finish_kind"):
                    problems.append("MAT-R01 radio patina not isolated from authored finish")
            elif mesh.material_override!=normal:
                problems.append("Restoration altered speaker grille finish")
            shop.set("high_contrast",true)
            shop.call("_sync_radio_finishes")
            if mesh.material_override!=pair[1]:
                problems.append("Radio comfort fallback lost")
            shop.set("high_contrast",false)
            shop.call("_sync_radio_finishes")
            shop.call("_apply_item_condition_visual",radio,7)
            if mesh.material_override!=normal:
                problems.append("Radio finish did not reverse")
        if checked==0 or int(radio.get_meta("radio_style",-1))!=style:
            problems.append("Radio condition coverage or style missing")
    if snapshot!=shop.call("_build_save_payload"):
        problems.append("Condition presentation altered saved data")
    holder.free()
    shop.set("high_contrast",old_contrast)
    shop.call("_sync_radio_finishes")
    shop.call("_new_game")
    print("CONDITION VISUAL QA: ten luggage styles, ten records, five procedural radios, comfort and reversal")

func _check_restoration_quotes(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    var prices: Array=shop.get("prices")
    var consignment: Array=shop.get("consignment_stock")
    var cases: int=0
    for sku in range(prices.size()):
        for record in [0,1,2,3,4,5,6,8,9,10,11,12]:
            if not (shop.call("_restoration_quote",sku,record) as Dictionary).is_empty():
                problems.append("Restoration quote offered ineligible condition")
        var original_price: int=int(prices[sku])
        var original_consignment: int=int(consignment[sku])
        for price in [1,18,994,995,996,997,998,999]:
            prices[sku]=price
            for reserved in [0,1]:
                consignment[sku]=reserved
                var snapshot: Dictionary=shop.call("_build_save_payload")
                var quote: Dictionary=shop.call("_restoration_quote",sku,7)
                var expected_after: int=price if reserved>0 else mini(999,price+5)
                if quote!={"before":price,"after":expected_after,"cost":3,"net":expected_after-price-3}:
                    problems.append("Restoration quote ignored price cap or consignment")
                if snapshot!=shop.call("_build_save_payload"):
                    problems.append("Restoration quote mutated save data")
                cases+=1
        prices[sku]=original_price
        consignment[sku]=original_consignment
    if cases!=432 or not (shop.call("_restoration_quote",-1,7) as Dictionary).is_empty() or not (shop.call("_restoration_quote",prices.size(),7) as Dictionary).is_empty():
        problems.append("Restoration quote catalogue or invalid SKU coverage")
    shop.call("_buy_product",0)
    if int(shop.get("carrying"))!=0:
        problems.append("Restoration quote held item unavailable")
        return
    shop.set("held_condition",7)
    prices[0]=18
    var hint: String=str(shop.call("_restoration_quote_hint"))
    if not hint.contains("$18") or not hint.contains("$23") or not hint.contains("+$2 if sold"):
        problems.append("Restoration quote omitted conditional gain")
    shop.call("_refresh_context_action_hint",-1,false,true,"E / A · REPAIR $3",false,"")
    if (shop.get("context_action_text") as Label).text!=hint or not (shop.get("context_action_key") as Label).text.contains("REPAIR $3"):
        problems.append("Restoration quote not connected to contextual HUD")
    prices[0]=999
    if not str(shop.call("_restoration_quote_hint")).contains("-$3 if sold"):
        problems.append("Restoration quote hid negative marginal return")
    shop.call("_new_game")
    print("RESTORATION QUOTE QA: 432 catalogue/price/consignment cases, invalid records, conditional gain/loss and HUD")

func _check_condition_pricing(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    var prices: Array=shop.get("prices")
    prices[0]=18
    for pair in [[0,18],[1,18],[2,18],[3,16],[4,18],[5,23],[7,18],[8,23],[11,23]]:
        if int(shop.call("_condition_asking_price",0,pair[0]))!=int(pair[1]):
            problems.append("Unit asking price incorrect")
    prices[0]=1
    if int(shop.call("_condition_asking_price",0,3))!=1:
        problems.append("Condition price below legal game minimum")
    prices[0]=999
    if int(shop.call("_condition_asking_price",0,11))!=999:
        problems.append("Condition price above game maximum")
    prices[0]=18
    var consignment: Array=shop.get("consignment_stock")
    consignment[0]=1
    if int(shop.call("_condition_asking_price",0,3))!=18 or int(shop.call("_condition_asking_price",0,11))!=18:
        problems.append("Condition price changed consignment rule")
    consignment[0]=0
    shop.call("_buy_product",0)
    if int(shop.get("carrying"))!=0:
        problems.append("Unit pricing QA purchase unavailable")
        return
    shop.set("held_condition",3)
    shop.call("_stock_from_desk",0)
    shop.call("_buy_product",0)
    if int(shop.get("carrying"))!=0:
        problems.append("Second unit pricing QA purchase unavailable")
        return
    shop.set("held_condition",11)
    shop.call("_stock_from_desk",0)
    if int(shop.call("_unit_asking_price",0,0))!=16 or int(shop.call("_unit_asking_price",0,1))!=23:
        problems.append("Same SKU cannot preserve two unit prices")
    var slot: int=int(shop.call("_product_shelf",0))
    var labels: Array=(shop.get("retail_slot_labels") as Array)[slot]
    var found: Array[String]=[]
    for label in labels:
        if label.visible and int(label.get_meta("stock_sku",-1))==0:
            found.append(label.text)
    if not "#01  $16" in found or not "#01  $23" in found:
        problems.append("Unit price labels do not match condition records")
    if int(shop.call("min_price_at_shelf",slot))!=16 or int(shop.call("_max_price_at_shelf",slot))!=23:
        problems.append("Shelf price range incorrect")
    shop.set("customer_target",0)
    shop.set("customer_agreed_price",-1)
    shop.set("customer_budget",22)
    if bool(shop.call("_requested_item_available")) or int(shop.call("_customer_checkout_price"))!=23:
        problems.append("Shopper budget ignored actual unit price")
    var before_cash: int=int(shop.get("cash"))
    shop.call("_complete_sale")
    if int(shop.get("cash"))!=before_cash or int((shop.get("stock") as Array)[0])!=2:
        problems.append("Over-budget unit was sold")
    var basket:=Node3D.new()
    basket.set_meta("preview_product",0)
    basket.set_meta("preview_ordinal",1)
    basket.set_meta("preview_appearance",int(shop.call("_textile_variant_for_unit",0,1)))
    basket.set_meta("preview_condition",11)
    if int(shop.call("_basket_sale_ordinal",0,basket))!=1:
        problems.append("Basket did not resolve selected condition")
    basket.set_meta("preview_condition",8)
    if int(shop.call("_basket_sale_ordinal",0,basket))!=-1:
        problems.append("Basket substituted a different condition")
    basket.free()
    shop.set("customer_budget",23)
    shop.set("customer_agreed_price",-1)
    if not bool(shop.call("_requested_item_available")):
        problems.append("Affordable restored unit unavailable")
    shop.call("_complete_sale")
    if int(shop.get("cash"))!=before_cash+23 or (shop.get("condition_shelf") as Dictionary).get("0",[])!=[3] or int(prices[0])!=18:
        problems.append("Restored unit checkout did not settle exact price and condition")
    shop.set("customer_budget",15)
    shop.set("customer_agreed_price",15)
    if int(shop.call("_customer_checkout_price"))!=15:
        problems.append("Condition price ignored negotiated discount")
    shop.call("_complete_sale")
    if int(shop.get("cash"))!=before_cash+38 or int((shop.get("stock") as Array)[0])!=0:
        problems.append("Negotiated condition price did not settle correctly")
    shop.call("_new_game")
    print("CONDITION PRICING QA: bounds, consignment, two unit labels, shopper budget, basket matching and settlement")

# Replacement shells only: original imported style, screens, keys and glass stay intact.
func _check_shell_restoration_profiles(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var old_contrast: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    var holder:=Node3D.new()
    shop.add_child(holder)
    var snapshot: Dictionary=shop.call("_build_save_payload")
    var cases: int=0
    var patina_cases: int=0
    for sku in [3,7,9,12,18,21,5,6,8,14,17]:
        var tech: bool=sku in [3,7,9,12,18,21]
        var key: String="tech_variant_finishes" if tech else "kitchen_variant_finishes"
        var sync: String="_sync_tech_variant_finishes" if tech else "_sync_kitchen_variant_finishes"
        var profile: String=("tech_wood" if sku in [3,7] else "tech_chassis") if tech else "kitchen_enamel"
        var amount: float=0.08 if profile=="tech_wood" else (0.06 if profile=="tech_chassis" else 0.045)
        var model: Node3D=shop.call("_make_merchandise_appearance",holder,sku,Vector3.ZERO,1.0,0)
        var bounds: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
        var model_id: int=model.get_instance_id()
        for style in range(1,6):
            shop.call("_apply_tech_variant" if tech else "_apply_kitchen_variant",model,sku,style)
            var entries: Array=[]
            var untouched: Array=[]
            for node in model.find_children("*","MeshInstance3D",true,false):
                var mesh: MeshInstance3D=node as MeshInstance3D
                if mesh.mesh==null:
                    continue
                var finishes: Dictionary=mesh.get_meta(key,{})
                for surface in range(mesh.mesh.get_surface_count()):
                    if finishes.has(surface):
                        var base: StandardMaterial3D=(finishes[surface] if tech else finishes[surface][0]) as StandardMaterial3D
                        entries.append([mesh,surface,base,base.roughness,base.albedo_color,base.metallic,base.albedo_texture])
                    else:
                        untouched.append([mesh,surface,mesh.get_surface_override_material(surface)])
            if entries.is_empty():
                problems.append("Shell restoration variant has no authored surfaces")
            shop.call("_apply_item_condition_visual",model,11)
            for entry in entries:
                var mesh: MeshInstance3D=entry[0]
                var surface: int=int(entry[1])
                var base: StandardMaterial3D=entry[2]
                var restored: StandardMaterial3D=mesh.get_surface_override_material(surface) as StandardMaterial3D
                var expected: float=minf(float(entry[3]),maxf(0.24,float(entry[3])-amount))
                if restored==null or restored==base or not is_equal_approx(restored.roughness,expected) or restored.albedo_color!=entry[4] or not is_equal_approx(restored.metallic,float(entry[5])) or not is_equal_approx(base.roughness,float(entry[3])):
                    problems.append("Shell restoration profile or original material changed")
                elif restored!=shop.call("_restored_surface",base,profile,true):
                    problems.append("Restored shell cache not reused")
                if base.albedo_texture!=entry[6]:
                    problems.append("MAT-R01 shell source texture changed")
                if restored!=null and base.albedo_texture!=null and base.albedo_texture==shop.get("shell_patina_texture"):
                    patina_cases+=1
                    if restored.albedo_texture!=shop.get("shell_restored_texture") or restored.albedo_texture==base.albedo_texture or not restored.uv1_triplanar or not restored.uv1_scale.is_equal_approx(base.uv1_scale):
                        problems.append("MAT-R01 shared shell patina/restore texture mismatch")
                elif restored!=null and restored.albedo_texture!=entry[6]:
                    problems.append("MAT-R01 existing shell texture replaced")
            for entry in untouched:
                if entry[0].get_surface_override_material(int(entry[1]))!=entry[2]:
                    problems.append("Restoration changed non-shell surface")
            shop.set("high_contrast",true)
            shop.call(sync)
            for entry in entries:
                if entry[0].get_surface_override_material(int(entry[1]))!=null:
                    problems.append("Restored shell contrast fallback missing")
            shop.set("high_contrast",false)
            shop.call(sync)
            for entry in entries:
                if entry[0].get_surface_override_material(int(entry[1]))!=shop.call("_restored_surface",entry[2],profile,true):
                    problems.append("Restored shell not recovered after contrast")
            shop.call("_apply_item_condition_visual",model,7)
            for entry in entries:
                if entry[0].get_surface_override_material(int(entry[1]))!=entry[2]:
                    problems.append("Shell restoration did not reverse")
            if model.get_instance_id()!=model_id or bounds!=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY) or int(model.get_meta("textile_display_variant",-1))!=style:
                problems.append("Shell restoration changed model identity or geometry")
            cases+=1
        shop.call("_apply_tech_variant" if tech else "_apply_kitchen_variant",model,sku,0)
        shop.call("_apply_item_condition_visual",model,11)
        for node in model.find_children("*","MeshInstance3D",true,false):
            if node.has_meta(key):
                problems.append("Original imported style retained shell replacement")
        model.free()
    if patina_cases==0 or shop.get("shell_patina_texture")==shop.get("shell_restored_texture"):
        problems.append("MAT-R01 no eligible shell patina cases")
    if cases!=55 or snapshot!=shop.call("_build_save_payload"):
        problems.append("Shell restoration coverage or saved data mismatch")
    holder.free()
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("SHELL RESTORATION QA: 55 variants, three profiles, untouched surfaces, cache, comfort and reversal; shared patina surfaces=",patina_cases)

func _check_advanced_restoration_materials(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    var previous: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    var checked: Dictionary={}
    for sku in [16,4,19,20,22]:
        var model: Node3D=shop.call("_make_merchandise_appearance",holder,sku,Vector3.ZERO,1.0,1) as Node3D
        if model==null:
            problems.append("Advanced restoration model missing")
            continue
        var original_bounds: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
        var entries: Array[Dictionary]=[]
        for node in model.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D=node as MeshInstance3D
            if mesh.has_meta("luggage_finish_key"):
                var kind: int=int(mesh.get_meta("luggage_finish_kind",-1))
                if kind in [0,3]:
                    entries.append({"mesh":mesh,"surface":-1,"base":mesh.material_override,"profile":"leather" if kind==0 else "metal_luggage","param":"finish_roughness","delta":0.10,"floor":0.16})
            if mesh.has_meta("ceramic_surfaces"):
                for surface in mesh.get_meta("ceramic_surfaces",[]):
                    entries.append({"mesh":mesh,"surface":int(surface),"base":mesh.get_surface_override_material(int(surface)),"profile":"ceramic","param":"glaze_roughness","delta":0.06,"floor":0.16})
            if mesh.has_meta("toy_finish_key") and int(mesh.get_meta("toy_finish_kind",-1)) in [0,1,2,3]:
                entries.append({"mesh":mesh,"surface":-1,"base":mesh.material_override,"profile":"toy","param":"fabric_roughness","delta":0.035,"floor":0.82})
            var lamp_surfaces: Dictionary=mesh.get_meta("floor_lamp_surfaces",{})
            for surface in lamp_surfaces:
                if lamp_surfaces[surface]=="metal":
                    entries.append({"mesh":mesh,"surface":int(surface),"base":mesh.get_surface_override_material(int(surface)),"profile":"metal","param":"roughness","delta":0.10,"floor":0.20})
            var textiles: Dictionary=mesh.get_meta("display_textile_finishes",{})
            for surface in textiles:
                if textiles[surface] is ShaderMaterial:
                    entries.append({"mesh":mesh,"surface":int(surface),"base":mesh.get_surface_override_material(int(surface)),"profile":"textile","param":"crease_strength","delta":0.0,"floor":0.0})
        shop.call("_apply_item_condition_visual",model,11)
        for entry in entries:
            var mesh: MeshInstance3D=entry["mesh"]
            var surface: int=entry["surface"]
            var base: Material=entry["base"]
            var restored: Material=mesh.material_override if surface<0 else mesh.get_surface_override_material(surface)
            var profile: String=entry["profile"]
            if base==null or restored==null or base==restored:
                problems.append("Advanced restoration did not isolate material: "+profile)
                continue
            var before: float=0.0
            var after: float=0.0
            if base is ShaderMaterial and restored is ShaderMaterial:
                before=float(base.get_shader_parameter(entry["param"]))
                after=float(restored.get_shader_parameter(entry["param"]))
                if profile=="ceramic":
                    if base.get_shader_parameter("patina_strength")!=1.0 or restored.get_shader_parameter("patina_strength")!=0.18:
                        problems.append("MAT-R01 glaze patina source or restoration mismatch")
                    for param in ["glaze_color","accent_color","pattern_id","crackle_strength","speckle_strength"]:
                        if base.get_shader_parameter(param)!=restored.get_shader_parameter(param):
                            problems.append("Restoration erased authored ceramic pattern")
                if profile in ["textile","toy"]:
                    if base.get_shader_parameter("patina_strength")!=1.0 or restored.get_shader_parameter("patina_strength")!=0.18:
                        problems.append("MAT-R01 fabric patina source or restoration mismatch")
                if profile=="toy":
                    for param in ["fabric_color","fabric_kind","detail_strength"]:
                        if base.get_shader_parameter(param)!=restored.get_shader_parameter(param):
                            problems.append("MAT-R01 toy authored material changed")
                if profile=="textile":
                    for param in ["detail_strength","seam_strength","variant_color","variant_pattern"]:
                        if base.get_shader_parameter(param)!=restored.get_shader_parameter(param):
                            problems.append("Restoration erased authored fabric detail")
                if profile in ["leather","metal_luggage"]:
                    if base.get_shader_parameter("base_tint")!=restored.get_shader_parameter("base_tint"):
                        problems.append("Restoration changed luggage tint")
                    if not is_equal_approx(float(base.get_shader_parameter("patina_strength")),1.0) or not is_equal_approx(float(restored.get_shader_parameter("patina_strength")),0.18) or base.get_shader_parameter("detail_strength")!=restored.get_shader_parameter("detail_strength") or base.get_shader_parameter("finish_kind")!=restored.get_shader_parameter("finish_kind"):
                        problems.append("MAT-R01 luggage patina changed authored grain or shared source")
            elif base is StandardMaterial3D and restored is StandardMaterial3D:
                before=base.roughness
                after=restored.roughness
                if base.albedo_color!=restored.albedo_color or base.metallic!=restored.metallic:
                    problems.append("Restoration changed authored metal properties")
            else:
                problems.append("Advanced restoration material type changed")
                continue
            var expected: float=before*0.72 if profile=="textile" else maxf(float(entry["floor"]),before-float(entry["delta"]))
            if not is_equal_approx(after,expected):
                problems.append("Advanced restoration parameter mismatch: "+profile)
            if restored!=shop.call("_restored_surface",base,profile,true):
                problems.append("Advanced restoration cache not reused: "+profile)
            checked[profile]=int(checked.get(profile,0))+1
        if original_bounds!=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY) or int(model.get_meta("textile_display_variant",-1))!=1:
            problems.append("Advanced restoration changed model geometry or appearance ID")
        shop.set("high_contrast",true)
        shop.call("_sync_luggage_finishes")
        shop.call("_sync_ceramic_variant_finishes")
        shop.call("_sync_toy_finishes")
        shop.call("_sync_merchandise_lamp_finishes")
        shop.call("_sync_display_textiles")
        for entry in entries:
            var mesh: MeshInstance3D=entry["mesh"]
            var surface: int=entry["surface"]
            var plain: Material=mesh.material_override if surface<0 else mesh.get_surface_override_material(surface)
            if plain is ShaderMaterial:
                problems.append("Advanced restoration contrast fallback missing")
        shop.set("high_contrast",false)
        shop.call("_sync_luggage_finishes")
        shop.call("_sync_ceramic_variant_finishes")
        shop.call("_sync_toy_finishes")
        shop.call("_sync_merchandise_lamp_finishes")
        shop.call("_sync_display_textiles")
        for entry in entries:
            var mesh: MeshInstance3D=entry["mesh"]
            var surface: int=entry["surface"]
            var restored: Material=mesh.material_override if surface<0 else mesh.get_surface_override_material(surface)
            if restored!=shop.call("_restored_surface",entry["base"],entry["profile"],true):
                problems.append("Restoration lost after comfort toggle")
        shop.call("_apply_item_condition_visual",model,7)
        for entry in entries:
            var mesh: MeshInstance3D=entry["mesh"]
            var surface: int=entry["surface"]
            var normal: Material=mesh.material_override if surface<0 else mesh.get_surface_override_material(surface)
            if normal!=entry["base"]:
                problems.append("Advanced restoration leaked into reused ordinary model")
    for profile in ["leather","metal_luggage","ceramic","toy","metal","textile"]:
        if not checked.has(profile):
            problems.append("Advanced restoration QA missing surface: "+profile)
    holder.queue_free()
    shop.set("high_contrast",previous)
    shop.call("_sync_luggage_finishes")
    shop.call("_sync_ceramic_variant_finishes")
    shop.call("_sync_toy_finishes")
    shop.call("_sync_merchandise_lamp_finishes")
    shop.call("_sync_display_textiles")
    print("ADVANCED RESTORATION QA: leather, brass, glaze, fabric, metal, cache and reversible comfort modes")

func _check_mat_wood_lamp_patina(shop: Node, problems: Array[String]) -> void:
    var old_contrast: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    var snapshot: Dictionary=shop.call("_build_save_payload")
    var bounds:=AABB(Vector3(-0.2,0,-0.2),Vector3(0.4,0.6,0.4))
    for style in range(1,6):
        var base: ShaderMaterial=shop.call("_furniture_finish",style,bounds,false) as ShaderMaterial
        var restored: ShaderMaterial=shop.call("_furniture_finish",style,bounds,true) as ShaderMaterial
        if base==null or restored==null or base==restored:
            problems.append("MAT-R01 wood patina missing")
            continue
        if base.get_shader_parameter("patina_strength")!=1.0 or restored.get_shader_parameter("patina_strength")!=0.18:
            problems.append("MAT-R01 wood patina parameter mismatch")
        for param in ["wood_color","grain_strength","grain_frequency","exposed_wood"]:
            if base.get_shader_parameter(param)!=restored.get_shader_parameter(param):
                problems.append("MAT-R01 wood authored grain changed")
    var holder:=Node3D.new()
    shop.add_child(holder)
    var checked: int=0
    for sku in [2,11,20]:
        for style in range(1,10 if sku==20 else 6):
            var item: Node3D=shop.call("_make_merchandise_appearance",holder,sku,Vector3.ZERO,1.0,style)
            var entries: Array=[]
            for node in item.find_children("*","MeshInstance3D",true,false):
                var mesh: MeshInstance3D=node as MeshInstance3D
                if mesh.has_meta("merchandise_lamp_tint"):
                    entries.append([mesh,-1,mesh.material_override])
                var surfaces: Dictionary=mesh.get_meta("floor_lamp_surfaces",{})
                for surface in surfaces:
                    if surfaces[surface]=="lamp":
                        entries.append([mesh,int(surface),mesh.get_surface_override_material(int(surface))])
            if entries.is_empty():
                problems.append("MAT-R01 lamp shade coverage missing")
            shop.call("_apply_item_condition_visual",item,11)
            for entry in entries:
                var mesh: MeshInstance3D=entry[0]
                var surface: int=entry[1]
                var base: ShaderMaterial=entry[2] as ShaderMaterial
                var finish: ShaderMaterial=(mesh.material_override if surface<0 else mesh.get_surface_override_material(surface)) as ShaderMaterial
                if base==null or finish==null or base==finish:
                    problems.append("MAT-R01 lamp shade material missing")
                    continue
                if base.get_shader_parameter("patina_strength")!=1.0 or finish.get_shader_parameter("patina_strength")!=0.18 or finish.get_shader_parameter("cloth_color")!=base.get_shader_parameter("cloth_color") or finish.get_shader_parameter("cloth_pattern")!=base.get_shader_parameter("cloth_pattern"):
                    problems.append("MAT-R01 lamp shade authored color or patina mismatch")
                checked+=1
            shop.set("high_contrast",true)
            shop.call("_sync_merchandise_lamp_finishes")
            for entry in entries:
                var mesh: MeshInstance3D=entry[0]
                var surface: int=entry[1]
                if not (mesh.material_override if surface<0 else mesh.get_surface_override_material(surface)) is StandardMaterial3D:
                    problems.append("MAT-R01 lamp shade comfort fallback")
            shop.set("high_contrast",false)
            shop.call("_sync_merchandise_lamp_finishes")
            shop.call("_apply_item_condition_visual",item,0)
            for entry in entries:
                var mesh: MeshInstance3D=entry[0]
                var surface: int=entry[1]
                if (mesh.material_override if surface<0 else mesh.get_surface_override_material(surface))!=entry[2]:
                    problems.append("MAT-R01 lamp shade reversal failed")
            item.free()
    holder.free()
    shop.set("high_contrast",old_contrast)
    shop.call("_sync_merchandise_lamp_finishes")
    if checked<19 or snapshot!=shop.call("_build_save_payload"):
        problems.append("MAT-R01 lamp shade coverage or saved state")
    print("MAT-R01 WOOD/LAMP PATINA QA: five wood styles, lamp shade surfaces=",checked)

func _assert_care_progress(shop: Node, expected: Array, problems: Array[String]) -> void:
    var labels: Array=shop.get("restoration_progress_signs")
    if labels.size()!=3 or shop.call("_restoration_progress_states")!=expected:
        problems.append("Restoration progress stage state mismatch")
        return
    var names: Array[String]=["CHECK","CLEAN","REPAIR"]
    for i in range(3):
        var label: Label3D=labels[i]
        if not is_instance_valid(label) or label.text!="%d %s: %s" % [i+1,names[i],expected[i]]:
            problems.append("Restoration progress label not synchronized")

# A read-only progress row must follow each real transaction, including rollback.
func _check_restoration_progress_row(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    var old_motion: bool=bool(shop.get("reduced_motion"))
    var old_contrast: bool=bool(shop.get("high_contrast"))
    shop.set("reduced_motion",true)
    shop.set("high_contrast",false)
    var labels: Array=shop.get("restoration_progress_signs")
    if labels.size()!=3:
        problems.append("Restoration progress row missing")
        shop.set("reduced_motion",old_motion)
        shop.set("high_contrast",old_contrast)
        return
    var ids: Array[int]=[]
    var poses: Array[Vector3]=[]
    for label in labels:
        ids.append(label.get_instance_id())
        poses.append(label.position)
    _assert_care_progress(shop,["WAIT","WAIT","WAIT"],problems)
    shop.call("_buy_product",0)
    if int(shop.get("carrying"))!=0:
        problems.append("Restoration progress fixture unavailable")
        shop.set("reduced_motion",old_motion)
        shop.set("high_contrast",old_contrast)
        shop.call("_new_game")
        return
    var records: Array[int]=[0,1,2,3,4,5,7,8,11]
    var states: Array=[["NEXT","WAIT","WAIT"],["NEXT","WAIT","WAIT"],["NEXT","WAIT","WAIT"],["DONE","NEXT","WAIT"],["DONE","NEXT","WAIT"],["DONE","NEXT","WAIT"],["DONE","DONE","OPTIONAL"],["DONE","DONE","SKIP"],["DONE","DONE","DONE"]]
    for i in range(records.size()):
        shop.set("held_condition",records[i])
        var before: Dictionary=shop.call("_build_save_payload")
        shop.call("_refresh_receiving_status")
        _assert_care_progress(shop,states[i],problems)
        if before!=shop.call("_build_save_payload"):
            problems.append("Restoration progress refresh changed saved state")
    shop.set("held_condition",0)
    shop.call("_refresh_receiving_status")
    var actions: Array[String]=["_inspect_held_condition","_clean_held_condition","_repair_held_condition"]
    var transitions: Array=[["NEXT","WAIT","WAIT"],["DONE","NEXT","WAIT"],["DONE","DONE","OPTIONAL"],["DONE","DONE","DONE"]]
    for i in range(3):
        shop.set("qa_force_save_failure",true)
        if bool(shop.call(actions[i])):
            problems.append("Failed care save advanced progress")
        shop.set("qa_force_save_failure",false)
        _assert_care_progress(shop,transitions[i],problems)
        if not bool(shop.call(actions[i])):
            problems.append("Care progress retry failed")
        _assert_care_progress(shop,transitions[i+1],problems)
    shop.set("high_contrast",true)
    shop.call("_apply_accessibility")
    _assert_care_progress(shop,["DONE","DONE","DONE"],problems)
    for i in range(3):
        if labels[i].get_instance_id()!=ids[i] or labels[i].position!=poses[i]:
            problems.append("Care progress labels moved or were rebuilt")
    if not bool(shop.call("_store_carried_backroom",0)):
        problems.append("Care progress storage failed")
    _assert_care_progress(shop,["WAIT","WAIT","WAIT"],problems)
    shop.set("reduced_motion",old_motion)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("CARE PROGRESS QA: all valid grades, three save rollbacks and retries, static labels, contrast and storage reset")

func _check_restoration_workbench(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    var previous_motion: bool=bool(shop.get("reduced_motion"))
    var previous_contrast: bool=bool(shop.get("high_contrast"))
    shop.set("reduced_motion",true)
    shop.set("high_contrast",false)
    var sign: Label3D=shop.get("restoration_feedback_sign")
    if sign==null:
        problems.append("Restoration status sign missing")
        shop.set("reduced_motion",previous_motion)
        shop.set("high_contrast",previous_contrast)
        return
    var home: Vector3=sign.position
    if not sign.text.contains("BRING AN ITEM") or not sign.get_parent().find_children("*","CollisionShape3D",true,false).is_empty():
        problems.append("Restoration decoration creates collision or wrong initial status")
    shop.call("_buy_product",0)
    shop.set("held_condition",0)
    shop.call("_refresh_receiving_status")
    if not sign.text.contains("INSPECT"):
        problems.append("Restoration sign missing inspect state")
    shop.set("qa_force_save_failure",true)
    if bool(shop.call("_inspect_held_condition")) or not sign.text.contains("INSPECT") or float(shop.get("restoration_feedback_remaining"))!=0.0:
        problems.append("Failed inspection produced success feedback")
    shop.set("qa_force_save_failure",false)
    if not bool(shop.call("_inspect_held_condition")) or not sign.text.contains("CLEAN NEXT"):
        problems.append("Inspection feedback missing")
    if not bool(shop.call("_clean_held_condition")) or not sign.text.contains("REPAIR OPTIONAL"):
        problems.append("Cleaning feedback missing")
    var cash_before: int=int(shop.get("cash"))
    if not bool(shop.call("_repair_held_condition")) or not sign.text.contains("RESTORED") or int(shop.get("cash"))!=cash_before-3:
        problems.append("Repair feedback or existing charge incorrect")
    if sign.position!=home or float(shop.get("restoration_feedback_remaining"))!=0.0:
        problems.append("Reduced motion did not preserve static feedback")
    var saved: Dictionary=shop.call("_build_save_payload")
    shop.set("reduced_motion",false)
    shop.call("_play_restoration_feedback")
    if float(shop.get("restoration_feedback_remaining"))<=0.0 or sign.position==home:
        problems.append("Restoration feedback accent missing")
    shop.call("_advance_restoration_feedback",1.0)
    if sign.position!=home or float(shop.get("restoration_feedback_remaining"))!=0.0:
        problems.append("Restoration feedback failed to reset")
    if saved!=shop.call("_build_save_payload"):
        problems.append("Cosmetic restoration feedback modified save data")
    shop.call("_play_restoration_feedback")
    shop.set("high_contrast",true)
    shop.call("_advance_restoration_feedback",0.01)
    if sign.position!=home or not sign.text.contains("RESTORED"):
        problems.append("Contrast mode lost readable static status")
    shop.set("high_contrast",false)
    shop.call("_store_carried_backroom",0)
    if not sign.text.contains("BRING AN ITEM") or float(shop.get("restoration_feedback_remaining"))!=0.0:
        problems.append("Storage did not reset restoration feedback")
    var holder:=Node3D.new()
    shop.add_child(holder)
    var model: Node3D=shop.call("_make_merchandise_appearance",holder,1,Vector3.ZERO,1.0,1) as Node3D
    var entries: Array[Dictionary]=[]
    if model!=null:
        for node in model.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D=node as MeshInstance3D
            if mesh.has_meta("book_finish_key"):
                entries.append({"mesh":mesh,"base":mesh.material_override,"role":int(mesh.get_meta("book_finish_role",-1))})
        var bounds: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
        shop.call("_apply_item_condition_visual",model,11)
        var covers: int=0
        var pages: int=0
        for entry in entries:
            var mesh: MeshInstance3D=entry["mesh"]
            var base: ShaderMaterial=entry["base"] as ShaderMaterial
            var restored: ShaderMaterial=mesh.material_override as ShaderMaterial
            if int(entry["role"])==0:
                pages+=1
                if base!=restored:
                    problems.append("Book restoration modified page material")
            elif int(entry["role"]) in [1,2,3]:
                covers+=1
                if base==null or restored==null or base==restored:
                    problems.append("Book restored cover material missing")
                    continue
                if not is_equal_approx(float(restored.get_shader_parameter("finish_roughness")),maxf(0.50,float(base.get_shader_parameter("finish_roughness"))-0.08)):
                    problems.append("Book cover restoration roughness incorrect")
                if base.get_shader_parameter("patina_strength")!=1.0 or restored.get_shader_parameter("patina_strength")!=0.18:
                    problems.append("MAT-R01 book cover patina source or restoration mismatch")
                for param in ["tint","ornament","motif_id","book_role","half_extent"]:
                    if base.get_shader_parameter(param)!=restored.get_shader_parameter(param):
                        problems.append("Book restoration altered authored artwork")
        if covers==0 or pages==0 or bounds!=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY):
            problems.append("Book restoration missing surface roles or changed geometry")
        shop.call("_apply_item_condition_visual",model,7)
        for entry in entries:
            var mesh: MeshInstance3D=entry["mesh"]
            if mesh.material_override!=entry["base"]:
                problems.append("Book restored finish leaked into ordinary product")
    else:
        problems.append("Book restoration fixture unavailable")
    shop.remove_child(holder)
    holder.queue_free()
    shop.set("reduced_motion",previous_motion)
    shop.set("high_contrast",previous_contrast)
    shop.call("_sync_book_finishes")
    shop.call("_new_game")
    print("RESTORATION WORKBENCH QA: stage status, save failure, motion comfort, inventory reset and book cover preservation")

func _check_item_inspection(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("cash",1000)
    shop.call("_buy_product",0)
    var raw: int=int(shop.get("held_condition"))
    var appearance: int=int(shop.get("held_textile_variant"))
    if int(shop.get("carrying"))!=0 or raw<0 or raw>2:
        problems.append("Purchase missing per-unit condition")
        return
    var before: Dictionary=shop.call("_build_save_payload")
    var inspection: StaticBody3D=shop.get("backroom_inspection")
    if inspection==null or not bool(shop.call("_backroom_from_collider",inspection)) or str(shop.call("_reserve_action_label",inspection))!="INSPECT ITEM":
        problems.append("Inspection control is not connected to world interaction")
    shop.set("qa_force_save_failure",true)
    if bool(shop.call("_inspect_held_condition")) or int(shop.get("held_condition"))!=raw:
        problems.append("Failed inspection save changed condition")
    shop.set("qa_force_save_failure",false)
    shop.call("_use_backroom_fixture",inspection)
    if int(shop.get("held_condition"))!=raw+3 or bool(shop.call("_inspect_held_condition")):
        problems.append("Inspection did not reveal grade or was repeatable")
    var after: Dictionary=shop.call("_build_save_payload")
    for key in ["held_condition","notice_history"]:
        before.erase(key)
        after.erase(key)
    if before!=after:
        problems.append("Inspection changed commerce or appearance")
    if not bool(shop.call("_store_carried_backroom",0)):
        problems.append("Inspected item could not be stored")
        return
    if (shop.get("condition_reserve") as Dictionary).get("0",[])!=[raw+3]:
        problems.append("Inspection lost in reserve")
    var saved: Dictionary=shop.call("_build_save_payload")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Condition save rejected")
        return
    shop.call("_recreate_shelf_views")
    if not bool(shop.call("_take_reserve_item",0)) or int(shop.get("held_condition"))!=raw+3 or int(shop.get("held_textile_variant"))!=appearance:
        problems.append("Inspection or appearance changed during reserve collection")
        return
    shop.call("_stock_from_desk",0)
    if (shop.get("condition_shelf") as Dictionary).get("0",[])!=[raw+3]:
        problems.append("Inspected item lost grade on shelf")
    var holder: Node3D=(shop.get("product_visuals") as Array)[0]
    if holder.get_child_count()!=1 or int(holder.get_child(0).get_meta("condition_record",-1))!=raw+3:
        problems.append("Shelf model missing its own condition record")
    shop.call("_buy_product",0)
    var second: int=int(shop.get("held_condition"))
    shop.call("_stock_from_desk",0)
    if (shop.get("condition_shelf") as Dictionary).get("0",[])!=[raw+3,second]:
        problems.append("Same SKU did not keep separate condition records")
    shop.set("customer_target",0)
    shop.set("customer_agreed_price",-1)
    shop.set("customer_budget",999)
    shop.call("_complete_sale")
    if (shop.get("condition_shelf") as Dictionary).get("0",[])!=[raw+3]:
        problems.append("Sale did not remove matching condition ordinal")
    var legacy: Dictionary=shop.call("_build_save_payload")
    legacy.erase("condition_shelf")
    legacy.erase("condition_reserve")
    legacy.erase("held_condition")
    if not bool(shop.call("_apply_save_payload",legacy)) or not (shop.get("condition_shelf") as Dictionary).is_empty():
        problems.append("Legacy condition fallback failed")
    legacy["condition_shelf"]={"0":[99]}
    if not bool(shop.call("_apply_save_payload",legacy)) or not (shop.get("condition_shelf") as Dictionary).is_empty():
        problems.append("Invalid condition metadata accepted")
    shop.call("_new_game")
    print("CONDITION QA: purchase, inspection, rollback, FIFO transfer, save, distinct ordinals, sale and legacy fallback")

func _check_accessory_presets(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var mat: StandardMaterial3D=shop.get("accessory_mat_material")
    var frames: Array=shop.get("accessory_poster_frames")
    var papers: Array=shop.get("accessory_poster_papers")
    var labels: Array=shop.get("accessory_poster_labels")
    var stripes: Array=shop.get("accessory_stripes")
    var board: StaticBody3D=shop.get("interior_accessory_board")
    if mat==null or frames.size()!=2 or papers.size()!=2 or labels.size()!=2 or stripes.size()!=4 or board==null:
        problems.append("Accessory preset fixtures missing")
        return
    var original_color: Color=mat.albedo_color
    var original: Dictionary=shop.call("_build_save_payload")
    var colors: Array[Color]=[original_color,Color("788f79"),Color("a77c65"),Color("718b99")]
    var texts: Array[String]=["OLD THINGS\nNEW DAYS","GROW SLOWLY","FOUND & LOVED","A LITTLE\nFRESH START"]
    var player: CharacterBody3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var previous_position: Vector3=player.position
    var previous_rotation: Vector3=player.rotation
    var previous_head: Vector3=head.rotation
    player.position=Vector3(6.65,0.12,board.position.z)
    player.rotation=Vector3(0,-PI/2.0,0)
    head.rotation=Vector3.ZERO
    await physics_frame
    await physics_frame
    if shop.call("_query_view_collider")!=board:
        problems.append("Accessory selector not reachable by view ray")
    else:
        shop.call("_interact_shelf")
    player.position=previous_position
    player.rotation=previous_rotation
    head.rotation=previous_head
    # Physics frames may advance the live shop clock; retain the explicit committed-index check.
    var after_ray: Dictionary=shop.call("_build_save_payload")
    if int(after_ray.get("interior_accessory_index",-1))!=int(original.get("interior_accessory_index",-1)):
        problems.append("Accessory ray preview committed a draft")
    original=after_ray
    for preset in [1,2,3,0]:
        if int(shop.get("decoration_draft_accessory"))!=preset or mat.albedo_color!=colors[preset] or (labels[0] as Label3D).text!=texts[preset]:
            problems.append("Accessory material or poster text mismatch")
        for stripe in stripes:
            if stripe.visible!=(preset!=0) or bool(shop.call("_stock_visual_has_collision",stripe)):
                problems.append("Accessory mat border state or collision mismatch")
        if int(shop.get("interior_accessory_index"))!=0:
            problems.append("Unconfirmed accessory changed committed index")
        shop.call("_preview_decoration_finish","accessory")
    if original!=shop.call("_build_save_payload"):
        problems.append("Accessory draft leaked into saved business state")
    shop.call("_cancel_decoration_preview")
    if mat.albedo_color!=original_color or bool(shop.get("decoration_preview_active")):
        problems.append("Accessory cancellation did not restore original")
    shop.call("_preview_decoration_finish","accessory")
    shop.set("qa_force_save_failure",true)
    if bool(shop.call("_apply_decoration_preview")) or int(shop.get("interior_accessory_index"))!=0 or int(shop.get("decoration_draft_accessory"))!=1:
        problems.append("Accessory save failure lost draft or changed committed state")
    shop.set("qa_force_save_failure",false)
    if not bool(shop.call("_apply_decoration_preview")):
        problems.append("Accessory apply retry failed")
    var saved: Dictionary=shop.call("_build_save_payload")
    if int(saved.get("interior_accessory_index",-1))!=1:
        problems.append("Accessory committed preset not stored")
    shop.call("_new_game")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Accessory save rejected")
    else:
        shop.call("_recreate_shelf_views")
        if mat.albedo_color!=colors[1] or int(shop.get("interior_accessory_index"))!=1:
            problems.append("Accessory save not restored")
    saved.erase("interior_accessory_index")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Legacy accessory save rejected")
    else:
        shop.call("_recreate_shelf_views")
        if mat.albedo_color!=original_color:
            problems.append("Legacy accessory did not restore default")
    saved["interior_accessory_index"]=99
    if not bool(shop.call("_apply_save_payload",saved)) or int(shop.get("interior_accessory_index"))!=0:
        problems.append("Invalid accessory preset not sanitized")
    shop.call("_new_game")
    print("TR-18 ACCESSORY QA: four presets, ray interaction, preview, cancel, retry, migration and visual-only geometry")

# Decorative geometry is style-driven, reusable and never a stock fixture.
# Retail-only visual refinements must not create a new navigation obstacle.
func _check_retail_environment_balance(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var world: Node3D=shop.get("world")
    var ceiling: Node3D=world.get_node_or_null("Ceiling") as Node3D
    var trim: Node3D=world.get_node_or_null("RetailCrownTrim") as Node3D
    if ceiling==null or trim==null or trim.get_child_count()!=3:
        problems.append("Retail environment finish or crown trim missing")
        return
    var ceiling_mesh: MeshInstance3D=ceiling.get_child(0) as MeshInstance3D
    var ceiling_finish: StandardMaterial3D=ceiling_mesh.material_override as StandardMaterial3D
    if ceiling_finish==null or ceiling_finish.albedo_color!=Color("e3ddce") or not is_equal_approx(ceiling_finish.roughness,0.94) or not is_equal_approx(ceiling_finish.metallic_specular,0.12):
        problems.append("Retail ceiling matte finish mismatch")
    if bool(shop.call("_stock_visual_has_collision",trim)):
        problems.append("Retail crown trim introduced collision")
    var shared: Material=null
    for piece in trim.get_children():
        var mesh: MeshInstance3D=piece.get_child(0) as MeshInstance3D
        if mesh==null or piece.position.y<3.0:
            problems.append("Retail crown trim outside upper wall envelope")
            continue
        if shared==null:
            shared=mesh.material_override
        elif shared!=mesh.material_override:
            problems.append("Retail crown trim did not reuse material")
    var frames: Node3D=world.get_node_or_null("RetailInsetFrames") as Node3D
    if frames==null or frames.get_child_count()!=12:
        problems.append("Retail inset frame geometry missing")
    else:
        var frame_meshes: Dictionary={}
        for node in frames.get_children():
            var piece: MeshInstance3D=node as MeshInstance3D
            if piece==null or piece.mesh==null or piece.material_override!=shared:
                problems.append("Retail inset frame material or geometry mismatch")
                continue
            frame_meshes[piece.mesh.get_instance_id()]=true
        if frame_meshes.size()!=2 or bool(shop.call("_stock_visual_has_collision",frames)) or not frames.find_children("*","Light3D",true,false).is_empty():
            problems.append("Retail inset frames exceeded geometry reuse or collision budget")
    var inset_batches: Array=shop.get("retail_inset_batches")
    var included: Dictionary={}
    var panel_kinds: Dictionary={}
    var batch_root: Node3D=world.get_node_or_null("RetailInsetRenderBatches") as Node3D
    if inset_batches.size()!=6 or batch_root==null or bool(shop.call("_stock_visual_has_collision",batch_root)):
        problems.append("DEV 136 invalid inset batch count or collision")
    for node in inset_batches:
        var batch: MultiMeshInstance3D=node
        var sources: Array=batch.get_meta("inset_sources",[])
        var submitted: Array=batch.get_meta("inset_transforms",[])
        var panel: int=int(batch.get_meta("inset_panel",-1))
        if batch.multimesh==null or batch.multimesh.instance_count!=2 or sources.size()!=2 or submitted.size()!=2 or panel<0 or panel>=3 or batch.get_parent()!=batch_root:
            problems.append("DEV 136 invalid inset instance contract")
            continue
        var key: String="%d:%s" % [panel,str(sources[0].get_meta("inset_kind",""))]
        if panel_kinds.has(key):
            problems.append("DEV 136 duplicate panel and profile")
        panel_kinds[key]=true
        for i in range(2):
            var piece: MeshInstance3D=sources[i]
            var pose: Transform3D=submitted[i]
            if piece.get_parent()!=frames or included.has(piece.get_instance_id()) or int(piece.get_meta("inset_panel",-1))!=panel or piece.mesh!=batch.multimesh.mesh or piece.material_override!=batch.material_override:
                problems.append("DEV 136 crossed panel or incompatible source")
            included[piece.get_instance_id()]=true
            if not piece.global_transform.is_equal_approx(batch.global_transform*pose):
                problems.append("DEV 136 source transform mismatch")
            if DisplayServer.get_name()!="headless" and not pose.is_equal_approx(batch.multimesh.get_instance_transform(i)):
                problems.append("DEV 136 renderer transform mismatch")
    if included.size()!=12 or panel_kinds.size()!=6:
        problems.append("DEV 136 incomplete inset coverage")
    var inset_before: Dictionary=shop.call("_build_save_payload")
    for enabled in [false,true]:
        shop.call("_set_retail_inset_batching",enabled)
        for node in inset_batches:
            if (node as MultiMeshInstance3D).visible!=enabled:
                problems.append("DEV 136 batch visibility mismatch")
        if frames!=null:
            for piece in frames.get_children():
                if (piece as MeshInstance3D).visible==enabled:
                    problems.append("DEV 136 reference visibility mismatch")
        if inset_before!=shop.call("_build_save_payload"):
            problems.append("DEV 136 visibility changed saved state")
    print("DEV 136 INSET QA: instances=",included.size()," batches=",inset_batches.size()," panels=",panel_kinds.size())
    var lamps: Array=shop.get("shop_lamps")
    var budget: float=0.0
    var retail_count: int=0
    var old_soft: bool=bool(shop.get("soft_lighting"))
    var saved: Dictionary=shop.call("_build_save_payload")
    for lamp in lamps:
        if bool(lamp.get_meta("interior_style_lamp",false)):
            budget+=float(lamp.get_meta("normal_energy"))
            retail_count+=1
    if retail_count!=3 or not is_equal_approx(budget,2.98):
        problems.append("Retail lamp balance budget mismatch")
    for soft in [false,true]:
        shop.set("soft_lighting",soft)
        shop.call("_apply_day_atmosphere")
        for lamp in lamps:
            if bool(lamp.get_meta("interior_style_lamp",false)):
                if not is_equal_approx(lamp.light_energy,float(lamp.get_meta("normal_energy"))*(0.78 if soft else 1.0)):
                    problems.append("Retail balance lost comfort multiplier")
    if saved!=shop.call("_build_save_payload"):
        problems.append("Retail environmental balance changed saved business data")
    shop.set("soft_lighting",old_soft)
    shop.call("_apply_day_atmosphere")
    shop.call("_new_game")
    print("RETAIL ENVIRONMENT BALANCE QA: matte ceiling, shared collision-free trim, existing light budget and comfort")

# DEV148: verify the real read-only UI, isolated model lifetime and guards.
func _check_renovation_catalog(shop: Node, problems: Array[String]) -> void:
    var catalog = preload("res://scripts/renovation_catalog.gd")
    var entries: Array[Dictionary] = catalog.entries()
    if entries.size() != 8 or not catalog.entries("invalid").is_empty() or not catalog.lookup("invalid").is_empty():
        problems.append("DEV148 catalog cardinality/filter failure")
        return
    var ids: Array[String] = []
    for entry in entries:
        if str(entry["id"]) in ids or bool(entry["purchasable"]) or entry["license"] != "CC0 1.0" or not ResourceLoader.exists(str(entry["asset"])) or str(entry["sha256"]).length() != 64:
            problems.append("DEV148 invalid independent catalog entry")
        ids.append(str(entry["id"]))
    entries[0]["title"] = "Mutated test copy"
    if catalog.lookup("DeskLamp")["title"] == "Mutated test copy":
        problems.append("DEV148 immutable-by-copy catalog failure")
    shop.call("_new_game")
    shop.call("_open_pause")
    if bool(shop.call("_open_renovation_catalog")):
        problems.append("DEV148 tutorial guard failed")
        shop.call("_close_renovation_catalog")
    shop.call("_resume_pause")
    shop.set("tutorial_active", false)
    shop.set("customer_timer", 1000000.0)
    shop.call("_open_pause")
    var snapshot: Dictionary = shop.call("_build_save_payload")
    var day_before: float = shop.get("day_clock")
    var timer_before: float = shop.get("customer_timer")
    var world: Node3D = shop.get("world")
    var panel: Panel = shop.get("renovation_catalog_ui")
    if not bool(shop.call("_open_renovation_catalog")) or not panel.visible or not bool(shop.call("_world_ui_blocks_gameplay")) or shop.call("_active_controller_menu") != panel:
        problems.append("DEV148 catalog modal entry failed")
        shop.call("_close_renovation_catalog")
        shop.call("_resume_pause")
        return
    var previous_id: int = 0
    var cached_ids: Dictionary = {}
    var page_label: Label = shop.get("renovation_page_label")
    var prev_button: Button = shop.get("renovation_prev_button")
    var next_button: Button = shop.get("renovation_next_button")
    if page_label.text != "1 / 2" or not prev_button.disabled or next_button.disabled or (shop.get("renovation_visible_entries") as Array).size() != 4:
        problems.append("DEV148 initial pagination state incorrect")
    if bool(shop.call("_change_renovation_catalog_page", -1)) or bool(shop.call("_change_renovation_catalog_page", 2)):
        problems.append("DEV148 invalid page navigation accepted")
    var first_view: SubViewport = shop.get("renovation_preview_viewport")
    var first_view_id: int = first_view.get_instance_id() if first_view != null else 0
    next_button.grab_focus()
    var next_press := InputEventJoypadButton.new()
    next_press.button_index = JOY_BUTTON_A
    next_press.pressed = true
    if not bool(shop.call("_handle_joypad_button", next_press)) or page_label.text != "2 / 2" or prev_button.disabled or not next_button.disabled:
        problems.append("DEV148 controller page navigation failed")
    if first_view_id != 0 and is_instance_id_valid(first_view_id):
        problems.append("DEV148 first-page viewport retained")
    if shop.get_viewport().gui_get_focus_owner() != (shop.get("renovation_item_buttons") as Array)[0]:
        problems.append("DEV148 page focus not restored")
    var extra_ids: Array[String] = ["ReadingFloorLamp","ReadingChair","KeepsakeBearDecor","BotanicalTablePlant"]
    for index in range(extra_ids.size()):
        var old_view: SubViewport = shop.get("renovation_preview_viewport")
        var old_view_id: int = old_view.get_instance_id() if old_view != null else 0
        if not bool(shop.call("_select_renovation_index", index)) or str(shop.get("renovation_selected_id")) != extra_ids[index]:
            problems.append("DEV148 expanded item preview unavailable")
        var new_view: SubViewport = shop.get("renovation_preview_viewport")
        var new_pivot: Node3D = shop.get("renovation_preview_pivot")
        if new_view == null or new_pivot == null or new_pivot.get_child_count() != 1 or not new_view.own_world_3d or new_view.find_world_3d() == world.get_world_3d():
            problems.append("DEV148 expanded item preview not isolated")
        if index > 0 and old_view_id != 0 and is_instance_id_valid(old_view_id):
            problems.append("DEV148 expanded item previous viewport retained")
    if bool(shop.call("_change_renovation_catalog_page", 1)):
        problems.append("DEV148 next accepted beyond last page")
    if not bool(shop.call("_change_renovation_catalog_page", -1)) or page_label.text != "1 / 2" or str(shop.get("renovation_selected_id")) != "DeskLamp":
        problems.append("DEV148 return to first page failed")
    for category in ["lighting","tabletop","furniture","greenery"]:
        if not bool(shop.call("_filter_renovation_catalog", category)) or (shop.get("renovation_visible_entries") as Array).size() != 2 or page_label.text != "1 / 1" or not prev_button.disabled or not next_button.disabled:
            problems.append("DEV148 category filter failed")
        var viewport: SubViewport = shop.get("renovation_preview_viewport")
        var pivot: Node3D = shop.get("renovation_preview_pivot")
        if viewport == null or pivot == null or pivot.get_child_count() != 1:
            problems.append("DEV148 preview model missing")
            continue
        if viewport.find_children("*", "Camera3D", true, false).size() != 1 or not viewport.own_world_3d or viewport.find_world_3d() == world.get_world_3d():
            problems.append("DEV148 preview world or camera not isolated")
        if previous_id != 0 and is_instance_id_valid(previous_id):
            problems.append("DEV148 previous viewport not released")
        previous_id = viewport.get_instance_id()
        if not bool(shop.call("_select_renovation_index", 0)) or (shop.get("renovation_preview_viewport") as SubViewport).get_instance_id() != previous_id:
            problems.append("DEV148 repeated selection recreated preview")
        var prior: Basis = pivot.transform.basis
        shop.call("_rotate_renovation_preview")
        if pivot.transform.basis.is_equal_approx(prior) or int(shop.get("renovation_turns")) != 1:
            problems.append("DEV148 preview rotation did not apply")
        var angle: Label = shop.get("renovation_angle_label")
        if angle.text != "View: 90°":
            problems.append("DEV148 rotation angle label incorrect")
        shop.call("_reset_renovation_preview")
        if not pivot.transform.basis.is_equal_approx(prior) or angle.text != "View: 0°":
            problems.append("DEV148 reset view failed")
        var filters: Array = shop.get("renovation_category_buttons")
        var selected_count: int = 0
        for filter in filters:
            if filter.button_pressed and filter.text.begins_with("✓ "):
                selected_count += 1
        if selected_count != 1 or not (shop.get("renovation_item_buttons") as Array)[0].text.begins_with("✓ "):
            problems.append("DEV148 selected category/item text marker missing")
        var entry: Dictionary = catalog.entries(category)[0]
        if not (entry["palette"] as Array).is_empty():
            var cache: Dictionary = shop.get("renovation_preview_mesh_cache")
            var cached: ArrayMesh = cache.get(entry["id"]) as ArrayMesh
            var preview_meshes := pivot.find_children("*", "MeshInstance3D", true, false)
            if cached == null or preview_meshes.size() != 1 or (preview_meshes[0] as MeshInstance3D).mesh != cached:
                problems.append("DEV148 retained preview mesh missing")
            else:
                cached_ids[entry["id"]] = cached.get_instance_id()
                var original: Node3D = (load(str(entry["asset"])) as PackedScene).instantiate() as Node3D
                var original_meshes := original.find_children("*", "MeshInstance3D", true, false)
                if original is MeshInstance3D:
                    original_meshes.push_front(original)
                if original_meshes.size() != 1:
                    problems.append("DEV148 original source mesh missing")
                else:
                    var source: Mesh = (original_meshes[0] as MeshInstance3D).mesh
                    if source == cached:
                        problems.append("DEV148 preview mesh aliases source")
                    for surface in range(2):
                        var local: StandardMaterial3D = cached.surface_get_material(surface) as StandardMaterial3D
                        if local == null or local == source.surface_get_material(surface) or not local.albedo_color.is_equal_approx(Color(str(entry["palette"][surface]))):
                            problems.append("DEV148 cached palette is not isolated")
                        if (preview_meshes[0] as MeshInstance3D).get_surface_override_material(surface) != null:
                            problems.append("DEV148 short-lived surface override reintroduced")
                original.free()
    if (shop.get("renovation_preview_mesh_cache") as Dictionary).size() != 3 or cached_ids.size() != 3:
        problems.append("DEV148 bounded preview mesh cache failure")
    # Controller navigation uses the actual shared handler, not synthetic
    # direct callback success as a substitute for input routing.
    var rotate: Button = shop.get("renovation_rotate_button")
    rotate.grab_focus()
    var a_press := InputEventJoypadButton.new()
    a_press.button_index = JOY_BUTTON_A
    a_press.pressed = true
    if not bool(shop.call("_handle_joypad_button", a_press)) or int(shop.get("renovation_turns")) != 1:
        problems.append("DEV148 mapped controller rotate failed")
    var down := InputEventJoypadButton.new()
    down.button_index = JOY_BUTTON_DPAD_DOWN
    down.pressed = true
    if not bool(shop.call("_handle_joypad_button", down)) or shop.get_viewport().gui_get_focus_owner() != shop.get("renovation_reset_button"):
        problems.append("DEV148 mapped controller focus failed")
    if not bool(shop.call("_handle_joypad_button", a_press)) or int(shop.get("renovation_turns")) != 0:
        problems.append("DEV148 mapped controller reset failed")
    if bool(shop.call("_select_renovation_index", -1)) or bool(shop.call("_filter_renovation_catalog", "invalid")):
        problems.append("DEV148 invalid UI selection accepted")
    var old_large: bool = shop.get("large_text")
    var old_contrast: bool = shop.get("high_contrast")
    for mode in [false, true]:
        shop.set("large_text", mode)
        shop.set("high_contrast", mode)
        shop.call("_apply_accessibility")
        for child in panel.get_children():
            if child is Button and child.visible:
                var control: Button = child as Button
                if not Rect2(Vector2.ZERO, panel.size).encloses(Rect2(control.position,control.size)):
                    problems.append("DEV148 accessible button outside panel")
    shop.set("large_text", old_large)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_process", 0.25)
    shop.call("_physics_process", 0.25)
    shop.call("_resume_pause")
    if not bool(shop.get("paused")) or not panel.visible or day_before != float(shop.get("day_clock")) or timer_before != float(shop.get("customer_timer")) or snapshot != shop.call("_build_save_payload"):
        problems.append("DEV148 catalog mutated world or business state")
    var back := InputEventJoypadButton.new()
    back.button_index = JOY_BUTTON_B
    back.pressed = true
    if not bool(shop.call("_handle_joypad_button", back)) or panel.visible or shop.get("renovation_preview_viewport") != null or (previous_id != 0 and is_instance_id_valid(previous_id)):
        problems.append("DEV148 back/preview cleanup failed")
    if shop.get_viewport().gui_get_focus_owner() != shop.get("renovation_entry_button"):
        problems.append("DEV148 pause entry focus not restored")
    if not bool(shop.call("_open_renovation_catalog")):
        problems.append("DEV148 reopen failed")
    else:
        var cache_after: Dictionary = shop.get("renovation_preview_mesh_cache")
        for id in cached_ids:
            var cached: ArrayMesh = cache_after.get(id) as ArrayMesh
            if cached == null or cached.get_instance_id() != cached_ids[id]:
                problems.append("DEV148 cache regenerated after reopening")
        var escape := InputEventKey.new()
        escape.keycode = KEY_ESCAPE
        escape.pressed = true
        shop.call("_unhandled_input", escape)
        if panel.visible or shop.get("renovation_preview_viewport") != null or shop.get_viewport().gui_get_focus_owner() != shop.get("renovation_entry_button"):
            problems.append("DEV148 keyboard Escape or return focus failed")
    if snapshot != shop.call("_build_save_payload") or (shop.get("stock") as Array).size() != 27:
        problems.append("DEV148 catalog altered save or SKU count")
    shop.call("_resume_pause")
    shop.call("_new_game")
    print("DEV148 RENOVATION CATALOG QA: eight licensed entries, four-item pages, selection marks, bounded isolated meshes, rotation/reset, mapped input, viewport cleanup and immutable save")

# DEV148 owned list is a view of existing valid saved records only.
# Test fixture has two identical catalog types and an exact long instance ID.
func _check_owned_renovation_inventory(shop: Node, problems: Array[String]) -> void:
    var ownership = preload("res://scripts/renovation_ownership.gd")
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("customer_timer", 1000000.0)
    var legacy: Dictionary = shop.call("_build_save_payload")
    shop.call("_open_pause")
    if not bool(shop.call("_open_renovation_catalog")):
        problems.append("DEV148 owned inventory initial modal unavailable")
        shop.call("_resume_pause")
        return
    var toggle: Button = shop.get("renovation_owned_button")
    var a_press := InputEventJoypadButton.new()
    a_press.button_index = JOY_BUTTON_A
    a_press.pressed = true
    toggle.grab_focus()
    var old_view: SubViewport = shop.get("renovation_preview_viewport")
    var old_view_id: int = old_view.get_instance_id() if old_view != null else 0
    if not bool(shop.call("_handle_joypad_button", a_press)) or not bool(shop.get("renovation_owned_mode")):
        problems.append("DEV148 controller owned toggle failed")
    var caption: Label = shop.get("renovation_preview_caption")
    var page: Label = shop.get("renovation_page_label")
    var prev: Button = shop.get("renovation_prev_button")
    var next: Button = shop.get("renovation_next_button")
    var rotate: Button = shop.get("renovation_rotate_button")
    var reset: Button = shop.get("renovation_reset_button")
    if not (shop.get("renovation_visible_entries") as Array).is_empty() or shop.get("renovation_preview_viewport") != null or not caption.text.contains("No owned decorations") or page.text != "1 / 1" or not prev.disabled or not next.disabled or not rotate.disabled or not reset.disabled:
        problems.append("DEV148 empty owned view created item or retained controls")
    if old_view_id != 0 and is_instance_id_valid(old_view_id):
        problems.append("DEV148 empty owned view retained catalog preview")
    if shop.get_viewport().gui_get_focus_owner() != toggle:
        problems.append("DEV148 empty mode lost focus")
    shop.call("_close_renovation_catalog")
    shop.call("_resume_pause")
    if legacy != shop.call("_build_save_payload"):
        problems.append("DEV148 empty view changed legacy save")
    var fixture: Dictionary = legacy.duplicate(true)
    fixture[ownership.LIVE_KEY] = {"schema": 1, "next_id": 9007199254740991, "records": [
        {"instance_id": 3, "catalog_id": "DeskBooks", "acquired_day": 1, "cost": 10, "state": "inventory"},
        {"instance_id": 2, "catalog_id": "DeskLamp", "acquired_day": 1, "cost": 20, "state": "inventory"},
        {"instance_id": 1, "catalog_id": "DeskLamp", "acquired_day": 1, "cost": 15, "state": "inventory"},
        {"instance_id": 4, "catalog_id": "ReadingChair", "acquired_day": 1, "cost": 30, "state": "inventory"},
        {"instance_id": 9007199254740990, "catalog_id": "ReadingChair", "acquired_day": 1, "cost": 30, "state": "inventory"}
    ]}
    if not bool(shop.call("_apply_save_payload", fixture)):
        problems.append("DEV148 owned inventory fixture load failed")
        shop.call("_new_game")
        return
    shop.set("customer_timer", 1000000.0)
    shop.call("_open_pause")
    var snapshot: Dictionary = shop.call("_build_save_payload")
    if not bool(shop.call("_open_renovation_catalog")) or not bool(shop.call("_toggle_renovation_owned_mode")):
        problems.append("DEV148 populated owned view unavailable")
        shop.call("_close_renovation_catalog")
        shop.call("_resume_pause")
        shop.call("_new_game")
        return
    var panel: Panel = shop.get("renovation_catalog_ui")
    var visible: Array = shop.get("renovation_visible_entries")
    if visible.size() != 4 or page.text != "1 / 2" or str(shop.get("renovation_selected_id")) != "owned:1" or not caption.text.contains("Instance #1"):
        problems.append("DEV148 owned list order, identity or page incorrect")
    old_view = shop.get("renovation_preview_viewport")
    old_view_id = old_view.get_instance_id() if old_view != null else 0
    if not bool(shop.call("_select_renovation_index", 1)) or str(shop.get("renovation_selected_id")) != "owned:2" or not caption.text.contains("Instance #2"):
        problems.append("DEV148 identical type collapsed distinct instances")
    if old_view_id != 0 and is_instance_id_valid(old_view_id):
        problems.append("DEV148 instance selection retained old viewport")
    old_view = shop.get("renovation_preview_viewport")
    old_view_id = old_view.get_instance_id() if old_view != null else 0
    if not bool(shop.call("_select_renovation_index", 1)) or not is_instance_id_valid(old_view_id):
        problems.append("DEV148 repeated owned selection recreated viewport")
    next.grab_focus()
    if not bool(shop.call("_handle_joypad_button", a_press)) or page.text != "2 / 2" or not next.disabled or prev.disabled or str(shop.get("renovation_selected_id")) != "owned:9007199254740990" or not caption.text.contains("#9007199254740990"):
        problems.append("DEV148 owned controller paging or full long identity failed")
    if not (shop.get("renovation_item_buttons") as Array)[0].text.contains("#9007199254740990"):
        problems.append("DEV148 long instance ID truncated in list")
    var old_large: bool = shop.get("large_text")
    var old_contrast: bool = shop.get("high_contrast")
    shop.set("large_text", true)
    shop.set("high_contrast", true)
    shop.call("_apply_accessibility")
    for child in panel.get_children():
        if child is Button and child.visible:
            var control: Button = child as Button
            if not Rect2(Vector2.ZERO, panel.size).encloses(Rect2(control.position, control.size)):
                problems.append("DEV148 owned comfort control outside panel")
    shop.set("large_text", old_large)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    if not bool(shop.call("_filter_renovation_catalog", "lighting")) or (shop.get("renovation_visible_entries") as Array).size() != 2 or page.text != "1 / 1":
        problems.append("DEV148 owned category filter failed")
    if not bool(shop.call("_filter_renovation_catalog", "greenery")) or not (shop.get("renovation_visible_entries") as Array).is_empty() or shop.get("renovation_preview_viewport") != null or not rotate.disabled or not caption.text.contains("No owned items"):
        problems.append("DEV148 empty filtered ownership state failed")
    if not bool(shop.call("_toggle_renovation_owned_mode")) or bool(shop.get("renovation_owned_mode")) or (shop.get("renovation_filtered_entries") as Array).size() != 8 or str(shop.get("renovation_selected_id")) != "DeskLamp":
        problems.append("DEV148 return to catalog failed")
    if not bool(shop.call("_toggle_renovation_owned_mode")):
        problems.append("DEV148 second owned open failed")
    shop.call("_process", 0.25)
    shop.call("_physics_process", 0.25)
    if snapshot != shop.call("_build_save_payload") or not bool(shop.get("paused")) or not bool(shop.call("_world_ui_blocks_gameplay")):
        problems.append("DEV148 read-only owned view changed save or unpaused world")
    var escape := InputEventKey.new()
    escape.keycode = KEY_ESCAPE
    escape.pressed = true
    shop.call("_unhandled_input", escape)
    if panel.visible or shop.get("renovation_preview_viewport") != null or bool(shop.get("renovation_owned_mode")) or shop.get_viewport().gui_get_focus_owner() != shop.get("renovation_entry_button"):
        problems.append("DEV148 owned Escape cleanup or focus failed")
    if snapshot != shop.call("_build_save_payload") or (shop.get("stock") as Array).size() != 27 or (shop.get("renovation_preview_mesh_cache") as Dictionary).size() != 3:
        problems.append("DEV148 owned inventory altered commerce or cache bound")
    shop.call("_resume_pause")
    shop.call("_new_game")
    if (shop.call("_build_save_payload") as Dictionary).has(ownership.LIVE_KEY):
        problems.append("DEV148 owned test fixture survived reset")
    print("DEV148 OWNED INVENTORY QA: empty view, distinct identity, long ID, sorted paging, filter, mapped controller, Escape, comfort bounds, preview cleanup and immutable save")

func _check_licensed_furnishing_accents(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("customer_timer", 1000000.0)
    var world: Node3D = shop.get("world")
    var group: Node3D = world.get_node_or_null("LicensedFurnishingAccents") as Node3D
    if group == null or group.get_child_count() != 4:
        problems.append("DEV147 licensed furnishing composition missing or duplicated")
        return
    var ids: Array[int] = []
    var expected: Dictionary = {"DeskLamp":"lighting", "DeskBooks":"tabletop", "EntryPlantStand":"furniture", "EntryPlant":"greenery"}
    var entry_bounds: AABB = group.get_meta("entry_original_envelope")
    var desk_bounds: AABB = group.get_meta("desk_original_envelope")
    var actual: Dictionary = {}
    for child in group.get_children():
        var anchor: Node3D = child as Node3D
        if anchor == null or not expected.has(String(anchor.name)):
            problems.append("DEV147 unknown furnishing instance")
            continue
        ids.append(anchor.get_instance_id())
        if anchor.get_meta("decor_category") != expected[String(anchor.name)] or not ResourceLoader.exists(str(anchor.get_meta("decor_source"))):
            problems.append("DEV147 furnishing category or source missing")
        if bool(shop.call("_stock_visual_has_collision", anchor)) or not anchor.find_children("*", "Light3D", true, false).is_empty():
            problems.append("DEV147 furnishing introduced collision or light")
        var bounds: AABB = shop.call("_preview_mesh_bounds", anchor, anchor.transform)
        var envelope: AABB = anchor.get_meta("decor_envelope")
        if bounds.size.length_squared() <= 0.000001 or not envelope.grow(0.002).encloses(bounds):
            problems.append("DEV147 furnishing exceeded fit envelope: " + str(anchor.name))
        actual[String(anchor.name)] = bounds
        if String(anchor.name).begins_with("Entry") and not entry_bounds.grow(0.003).encloses(bounds):
            problems.append("DEV147 entrance furnishing exceeded previous plant envelope")
        if String(anchor.name).begins_with("Desk") and (bounds.position.x < desk_bounds.position.x or bounds.end.x > desk_bounds.end.x or bounds.position.z < desk_bounds.position.z or bounds.end.z > desk_bounds.end.z or absf(bounds.position.y - desk_bounds.end.y - 0.003) > 0.002):
            problems.append("DEV147 desk accent not supported by original furniture")
    if actual.size() != 4:
        return
    # Instance-local palette must not modify shared saleable source material.
    var polish_palettes: Dictionary = {
        "DeskLamp": [Color("b88b50"), Color("52473b")],
        "EntryPlantStand": [Color("76563f"), Color("a18059")],
        "EntryPlant": [Color("9e6650"), Color("50775d")]
    }
    var polish_ids: Dictionary = {}
    for decor_name in polish_palettes:
        var polished: Node3D = group.get_node(decor_name) as Node3D
        var meshes := polished.find_children("*", "MeshInstance3D", true, false)
        if not bool(polished.get_meta("decor_polish", false)) or meshes.size() != 1:
            problems.append("DEV147 furnishing polish missing: " + str(decor_name))
            continue
        var visual: MeshInstance3D = meshes[0] as MeshInstance3D
        if visual.mesh == null or visual.mesh.get_surface_count() != 2:
            problems.append("DEV147 furnishing polish surface contract failed")
            continue
        var material_ids: Array[int] = []
        for surface in range(2):
            var local: StandardMaterial3D = visual.get_surface_override_material(surface) as StandardMaterial3D
            var source: StandardMaterial3D = visual.mesh.surface_get_material(surface) as StandardMaterial3D
            if local == null or source == null or local == source:
                problems.append("DEV147 furnishing material not isolated")
                continue
            var wanted: Color = polish_palettes[decor_name][surface]
            if not local.albedo_color.is_equal_approx(wanted) or source.albedo_color.is_equal_approx(wanted) or local.emission_enabled or not is_equal_approx(local.roughness, 0.94):
                problems.append("DEV147 furnishing palette or shared source altered")
            material_ids.append(local.get_instance_id())
        polish_ids[decor_name] = material_ids
    var lamp_bounds: AABB = actual["DeskLamp"]
    var book_bounds: AABB = actual["DeskBooks"]
    var stand_bounds: AABB = actual["EntryPlantStand"]
    var plant_bounds: AABB = actual["EntryPlant"]
    if lamp_bounds.intersects(book_bounds) or absf(plant_bounds.position.y - stand_bounds.end.y - 0.003) > 0.002:
        problems.append("DEV147 furnishing support or separation failure")
    var before: Dictionary = shop.call("_build_save_payload")
    for style in [1, 2, 3, 0]:
        if not bool(shop.call("_preview_decoration_style")) or int(shop.call("_decoration_style_index")) != style:
            problems.append("DEV147 furnishing theme preview failed")
    if not bool(shop.call("_preview_decoration_style")) or not bool(shop.call("_cancel_decoration_preview")):
        problems.append("DEV147 furnishing theme cancellation failed")
    var after_ids: Array[int] = []
    for child in group.get_children():
        after_ids.append(child.get_instance_id())
    if ids != after_ids or before != shop.call("_build_save_payload") or (shop.get("stock") as Array).size() != 27:
        problems.append("DEV147 furnishing preview changed identity or commerce")
    for decor_name in polish_ids:
        var polished: Node3D = group.get_node(decor_name) as Node3D
        var meshes := polished.find_children("*", "MeshInstance3D", true, false)
        var visual: MeshInstance3D = meshes[0] as MeshInstance3D
        var after_material_ids: Array[int] = []
        for surface in range(2):
            var local: Material = visual.get_surface_override_material(surface)
            if local != null:
                after_material_ids.append(local.get_instance_id())
        if after_material_ids != polish_ids[decor_name]:
            problems.append("DEV147 furnishing polish material replaced during theme preview")
    print("DEV147 LICENSED FURNISHING QA: four reused CC0 instances, supported bounds, isolated local palette, no collision/light, stable identity, save isolation")

func _check_counter_botanical_accent(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    # Assert the real tutorial guard, then use the existing normal-play QA fixture.
    if not bool(shop.get("tutorial_active")) or bool(shop.call("_preview_decoration_style")) or bool(shop.get("decoration_preview_active")):
        problems.append("DEV147 counter theme tutorial guard failed")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var world: Node3D=shop.get("world")
    var anchor: Node3D=world.get_node_or_null("CounterBotanicalAccent") as Node3D
    if anchor==null or not ResourceLoader.exists("res://assets/models/plantSmall3.glb"):
        problems.append("DEV147 missing uploaded counter plant")
        return
    var meshes:=anchor.find_children("*","MeshInstance3D",true,false)
    if meshes.is_empty() or bool(shop.call("_stock_visual_has_collision",anchor)) or not anchor.find_children("*","Light3D",true,false).is_empty():
        problems.append("DEV147 counter plant geometry or interaction isolation failed")
    if not anchor.position.is_equal_approx(Vector3(5.31,1.445,5.60)) or not anchor.scale.is_equal_approx(Vector3.ONE*1.7):
        problems.append("DEV147 counter plant placement changed")
    for node in meshes:
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.mesh==null:
            problems.append("DEV147 empty imported mesh")
            continue
        var bounds: AABB=mesh.global_transform*mesh.get_aabb()
        if bounds.position.x<2.335-0.01 or bounds.end.x>5.665+0.01 or bounds.position.z<4.62-0.01 or bounds.end.z>5.98+0.01 or bounds.position.y<1.435 or bounds.end.y>2.02:
            problems.append("DEV147 plant extends beyond counter safe bounds: "+str(bounds))
    var before: Dictionary=shop.call("_build_save_payload")
    var id: int=anchor.get_instance_id()
    var mats: Array=shop.get("counter_botanical_materials")
    var original: Array=shop.get("counter_botanical_originals")
    if mats.size()!=2 or original.size()!=2:
        problems.append("DEV147 imported counter plant material contract failed")
        return
    var mat_ids: Array[int]=[mats[0].get_instance_id(),mats[1].get_instance_id()]
    var pots: Array[Color]=[original[0],Color("a68b68"),Color("9b6b57"),Color("b6a995")]
    var leaves: Array[Color]=[original[1],Color("668f67"),Color("637c5b"),Color("749997")]
    for style in [1,2,3,0]:
        if not bool(shop.call("_preview_decoration_style")):
            problems.append("DEV147 counter theme preview rejected "+str(style))
        if int(shop.call("_decoration_style_index"))!=style or mats[0].albedo_color!=pots[style] or mats[1].albedo_color!=leaves[style]:
            problems.append("DEV147 counter theme palette mismatch "+str(style))
        if mat_ids!=[mats[0].get_instance_id(),mats[1].get_instance_id()] or before!=shop.call("_build_save_payload"):
            problems.append("DEV147 counter material replaced or preview changed save")
    if not bool(shop.call("_preview_decoration_style")):
        problems.append("DEV147 counter cancellation fixture rejected")
    if not bool(shop.call("_cancel_decoration_preview")):
        problems.append("DEV147 counter theme cancel rejected")
    if not is_instance_valid(anchor) or anchor.get_instance_id()!=id or before!=shop.call("_build_save_payload") or (shop.get("stock") as Array).size()!=27 or mats[0].albedo_color!=original[0] or mats[1].albedo_color!=original[1]:
        problems.append("DEV147 plant changed commerce state, was recreated or failed palette restore")
    print("DEV147 COUNTER THEME QA: four accessory palettes, stable material IDs, save isolation, cancellation restore")
    print("DEV147 COUNTER ASSET QA: original GLB, actual mesh bounds, noncollision, no lights, retained node, 27 SKU and save isolation")

func _check_environmental_details(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var groups: Array=shop.get("accessory_motif_groups")
    var material: StandardMaterial3D=shop.get("accessory_motif_material")
    var accents: Array=shop.get("accessory_accent_materials")
    var originals: Array=shop.get("accessory_accent_originals")
    if groups.size()!=6 or material==null or accents.size()!=6 or originals.size()!=6:
        problems.append("Environmental detail resources incomplete")
        return
    var rule_mesh: ArrayMesh=shop.get("accessory_poster_rule_mesh")
    var rule_material: StandardMaterial3D=shop.get("accessory_poster_rule_material")
    var world: Node3D=shop.get("world")
    var rules: Array[MeshInstance3D]=[]
    var rule_ids: Array[int]=[]
    for i in [1,2]:
        var rule: MeshInstance3D=world.get_node_or_null("ShopPersonality/ShopPoster%d/PaperRule" % i) as MeshInstance3D
        if rule==null:
            problems.append("DEV146 missing poster paper rule")
            return
        rules.append(rule)
        rule_ids.append(rule.get_instance_id())
        if rule.mesh!=rule_mesh or rule.material_override!=rule_material or not is_equal_approx(rule.position.z,0.061) or bool(shop.call("_stock_visual_has_collision",rule)) or rule.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
            problems.append("DEV146 poster rule resource, placement or collision mismatch")
    if rule_mesh==null or rule_material==null or rule_mesh.get_surface_count()!=1 or rule_mesh.surface_get_array_len(0)!=72:
        problems.append("DEV147 poster rule and four corner flourishes must reuse one 24-triangle mesh")
        return
    # All added strokes remain within the existing paper-rule bounds.
    var rule_bounds: AABB=rule_mesh.get_aabb()
    if not is_equal_approx(rule_bounds.size.x,1.16) or not is_equal_approx(rule_bounds.size.y,0.552):
        problems.append("DEV147 poster corner flourishes exceed the established rule bounds")
    var papers: Array[Color]=[Color("f1e4c9"),Color("e4e7d3"),Color("ecd8be"),Color("dce6e3")]
    var inks: Array[Color]=[Color("405746"),Color("405746"),Color("694d3c"),Color("385565")]
    var ids: Array[int]=[]
    for group in groups:
        ids.append(group.get_instance_id())
        if group.get_child_count()!=6 or bool(shop.call("_stock_visual_has_collision",group)):
            problems.append("Poster ornament geometry or collision mismatch")
        for detail in group.get_children():
            var mesh: MeshInstance3D=detail.get_child(0) as MeshInstance3D
            if mesh==null or mesh.material_override!=material:
                problems.append("Poster ornament did not share material")
    var saved: Dictionary=shop.call("_build_save_payload")
    var accent_colors: Array[Color]=[Color("788f79"),Color("a77c65"),Color("718b99")]
    var frame_colors: Array[Color]=[Color("87694c"),Color("654b3d"),Color("a58e70")]
    for style in [1,2,3,0]:
        if not bool(shop.call("_preview_decoration_finish","accessory")):
            problems.append("Environmental accessory preview rejected")
        var visible_count: int=0
        for i in range(groups.size()):
            var group: Node3D=groups[i]
            if group.visible:
                visible_count+=1
            if group.visible!=(int(group.get_meta("accessory_style"))==style) or group.get_instance_id()!=ids[i]:
                problems.append("Poster ornament selection or reuse failed")
        if visible_count!=(0 if style==0 else 2):
            problems.append("Incorrect number of active ornament groups")
        if rule_material.albedo_color!=papers[style].lerp(inks[style],0.65):
            problems.append("DEV146 poster paper rule did not follow theme")
        for i in range(rules.size()):
            if rules[i].get_instance_id()!=rule_ids[i] or rules[i].mesh!=rule_mesh or rules[i].material_override!=rule_material:
                problems.append("DEV146 poster paper rule replaced during theme preview")
        for i in range(accents.size()):
            var expected: Color=originals[i] if style==0 else (accent_colors[style-1] if i%2==0 else frame_colors[style-1])
            if accents[i].albedo_color!=expected:
                problems.append("Architectural accent palette did not synchronize")
        if saved!=shop.call("_build_save_payload"):
            problems.append("Environmental detail preview changed saved data")
    shop.call("_preview_decoration_finish","accessory")
    shop.set("qa_force_save_failure",true)
    var accepted: bool=shop.call("_apply_decoration_preview")
    shop.set("qa_force_save_failure",false)
    if accepted or not bool(shop.get("decoration_preview_active")):
        problems.append("Environmental draft lost on save failure")
    shop.call("_cancel_decoration_preview")
    if rule_material.albedo_color!=papers[0].lerp(inks[0],0.65):
        problems.append("DEV146 cancelled paper rule did not restore")
    for group in groups:
        if group.visible:
            problems.append("Cancelled environmental preview retained ornament")
    for i in range(accents.size()):
        if accents[i].albedo_color!=originals[i]:
            problems.append("Cancelled environmental preview retained accent")
    shop.call("_new_game")
    print("ENVIRONMENT DETAIL QA: procedural ornaments, shared material, accent synchronization, preview isolation and cancel")

func _check_retail_finish_presets(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var boards: Array = shop.get("shelf_wood_meshes")
    var finish: ShaderMaterial = shop.get("shelf_wood_material")
    var plain: StandardMaterial3D = shop.get("shelf_wood_plain")
    var selector: StaticBody3D = shop.get("retail_finish_board")
    var sign: Label3D = shop.get("retail_finish_sign")
    if boards.size()!=27 or selector==null or sign==null or finish==null or plain==null:
        problems.append("Retail finish selector or shared board resources missing")
        return
    var stock: Array = shop.get("stock")
    stock[0]=2
    shop.call("_refresh_shelf",0)
    var ids: Array[int] = []
    var transforms: Array[Transform3D] = []
    for board in boards:
        ids.append(board.get_instance_id())
        transforms.append(board.global_transform)
    var holder: Node3D = (shop.get("product_visuals") as Array)[0]
    var products: Array[int] = []
    for visual in holder.get_children():
        products.append(visual.get_instance_id())
    var player: CharacterBody3D = shop.get("player")
    player.position=Vector3(-6.65,0.12,7.65)
    player.rotation=Vector3(0,PI/2.0,0)
    (shop.get("head") as Node3D).rotation=Vector3.ZERO
    await physics_frame
    await physics_frame
    var before: Dictionary = shop.call("_build_save_payload")
    if shop.call("_query_view_collider")!=selector:
        problems.append("Retail finish selector must be reachable with the real view ray")
    else:
        shop.call("_interact_shelf")
    if int(shop.get("retail_finish_index"))!=1 or not sign.text.contains("WARM WALNUT"):
        problems.append("Wall selector did not change the finish")
    var colors: Array[Color] = [Color("bea16e"),Color("927052"),Color("d5bc90")]
    for preset in [1,2,0]:
        if int(shop.get("retail_finish_index"))!=preset:
            problems.append("Retail finish cycling sequence mismatch")
        for contrast in [false,true,false]:
            shop.set("high_contrast",contrast)
            shop.call("_sync_shelf_wood_material")
            for i in range(boards.size()):
                var mesh: MeshInstance3D = boards[i]
                if mesh.get_instance_id()!=ids[i] or mesh.global_transform!=transforms[i] or mesh.material_override!=(plain if contrast else finish):
                    problems.append("Cosmetic finish rebuilt or moved shelf geometry")
            if finish.get_shader_parameter("wood_color")!=colors[preset] or plain.albedo_color!=colors[preset]:
                problems.append("Retail finish color or high contrast fallback mismatch")
        if not bool(shop.call("_cycle_retail_finish")):
            problems.append("Retail finish cannot cycle")
    var remaining: Array[int] = []
    for visual in holder.get_children():
        remaining.append(visual.get_instance_id())
    var after: Dictionary = shop.call("_build_save_payload")
    var saved: Dictionary = after.duplicate(true)
    before.erase("retail_finish_index")
    before.erase("notice_history")
    after.erase("retail_finish_index")
    after.erase("notice_history")
    if before!=after or remaining!=products:
        problems.append("Retail finish changed inventory, finances or stock model identity")
    shop.set("carrying",0)
    if bool(shop.call("_cycle_retail_finish")):
        problems.append("Finish selector should not interrupt a held item")
    shop.set("carrying",-1)
    shop.call("_new_game")
    if int(shop.get("retail_finish_index"))!=0:
        problems.append("New game should reset finish")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Retail finish save could not load")
    else:
        shop.call("_recreate_shelf_views")
        if int(shop.get("retail_finish_index"))!=1 or plain.albedo_color!=colors[1] or (shop.get("stock") as Array)[0]!=2:
            problems.append("Saved finish or stock did not restore")
    saved.erase("retail_finish_index")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Legacy save without retail finish should load")
    else:
        shop.call("_recreate_shelf_views")
        if int(shop.get("retail_finish_index"))!=0 or plain.albedo_color!=colors[0]:
            problems.append("Legacy finish did not default to honey oak")
    # Test the two independent controls using their actual wall positions.
    var target: StaticBody3D = shop.get("retail_target_board")
    var local_board: StaticBody3D = shop.get("retail_local_board")
    var local_materials: Array = shop.get("retail_local_materials")
    var local_plain: Array = shop.get("retail_local_plain")
    if target==null or local_board==null or local_materials.size()!=3 or local_plain.size()!=3:
        problems.append("Independent shelf controls or shared material palette missing")
    else:
        player.position=Vector3(-6.65,0.12,6.30)
        player.rotation=Vector3(0,PI/2.0,0)
        (shop.get("head") as Node3D).rotation=Vector3.ZERO
        await physics_frame
        await physics_frame
        if shop.call("_query_view_collider")!=target:
            problems.append("Target shelf selector is not reachable")
        else:
            shop.call("_interact_shelf")
        if int(shop.get("retail_finish_target"))!=1:
            problems.append("Target shelf control did not select shelf 02")
        player.position=Vector3(-6.65,0.12,5.15)
        await physics_frame
        await physics_frame
        var local_before: Dictionary = shop.call("_build_save_payload")
        if shop.call("_query_view_collider")!=local_board:
            problems.append("Independent finish control is not reachable")
        else:
            shop.call("_interact_shelf")
        var choices: Array = shop.get("retail_local_finishes")
        if choices[1]!=0 or choices[0]!=-1:
            problems.append("Independent control must affect only shelf 02")
        if not bool(shop.call("_cycle_local_retail_finish")) or choices[1]!=1:
            problems.append("Independent finish did not advance to walnut")
        if not bool(shop.call("_cycle_retail_finish")):
            problems.append("Global finish could not cycle with overrides")
        for contrast in [false,true,false]:
            shop.set("high_contrast",contrast)
            shop.call("_sync_shelf_wood_material")
            var local_count: int = 0
            for i in range(boards.size()):
                var mesh: MeshInstance3D = boards[i]
                var own: bool = int(mesh.get_meta("retail_finish_slot",-1))==1
                if own:
                    local_count+=1
                var expected: Material = (local_plain[1] if contrast else local_materials[1]) if own else (plain if contrast else finish)
                if mesh.material_override!=expected or mesh.get_instance_id()!=ids[i] or mesh.global_transform!=transforms[i]:
                    problems.append("Local finish affected an unrelated board or moved geometry")
            if local_count!=3:
                problems.append("Selected fixture must contain exactly three wooden surfaces")
        var local_saved: Dictionary = shop.call("_build_save_payload")
        var local_after: Dictionary = local_saved.duplicate(true)
        for key in ["retail_finish_index","retail_local_finishes","notice_history"]:
            local_before.erase(key)
            local_after.erase(key)
        if local_before!=local_after:
            problems.append("Independent finish changed business state")
        if not bool(shop.call("_cycle_local_retail_finish")) or choices[1]!=2 or not bool(shop.call("_cycle_local_retail_finish")) or choices[1]!=-1:
            problems.append("Independent finish must cycle back to Follow Shop")
        if not bool(shop.call("_apply_save_payload",local_saved)):
            problems.append("Independent finish save rejected")
        else:
            shop.call("_recreate_shelf_views")
            if (shop.get("retail_local_finishes") as Array)[1]!=1:
                problems.append("Independent finish was not restored")
        local_saved.erase("retail_local_finishes")
        if not bool(shop.call("_apply_save_payload",local_saved)):
            problems.append("Legacy save without independent finishes rejected")
        else:
            shop.call("_recreate_shelf_views")
            if (shop.get("retail_local_finishes") as Array)!=[-1,-1,-1,-1,-1,-1,-1,-1,-1]:
                problems.append("Legacy independent finishes must follow shop")
    shop.set("high_contrast",old_contrast)
    shop.call("_sync_shelf_wood_material")
    shop.call("_new_game")
    print("RETAIL FINISH QA: world ray, three finishes, shared material, unchanged stock and geometry, contrast and legacy saves")

# Immediate decoration controls must have the same rollback guarantees
# as the multi-part preview transaction, including materials and signs.
# Verify every selectable fixture, including the final home/kitchen bay.
func _check_fixture_finish_migration(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var shelves: Array=shop.get("shelves")
    if shelves.size()!=9 or (shop.get("retail_local_finishes") as Array).size()!=9:
        problems.append("Fixture finish count must match nine physical shelves")
        return
    var saved: Dictionary=shop.call("_build_save_payload")
    var legacy: Dictionary=saved.duplicate(true)
    legacy["retail_local_finishes"]=[0,1,2,-1,0,-1,2,1]
    if not bool(shop.call("_apply_save_payload",legacy)):
        problems.append("Eight-entry finish migration rejected")
    else:
        shop.call("_recreate_shelf_views")
        if (shop.get("retail_local_finishes") as Array)!=[0,1,2,-1,0,-1,2,1,-1]:
            problems.append("Finish migration lost overrides or failed final default")
    shop.set("retail_finish_target",8)
    shop.call("_sync_local_finish_signs")
    if not str(shop.call("_selected_fixture_finish_hint")).contains("09 KITCHEN / RUGS"):
        problems.append("Final fixture category hint missing")
    var before: Dictionary=shop.call("_build_save_payload")
    if not bool(shop.call("_cycle_local_retail_finish")) or (shop.get("retail_local_finishes") as Array)[8]!=0:
        problems.append("Ninth fixture finish could not be selected")
    var final_save: Dictionary=shop.call("_build_save_payload")
    var normalized: Dictionary=final_save.duplicate(true)
    for key in ["retail_local_finishes","notice_history"]:
        before.erase(key)
        normalized.erase(key)
    if before!=normalized:
        problems.append("Ninth fixture finish changed unrelated save fields")
    if not bool(shop.call("_apply_save_payload",final_save)):
        problems.append("Nine-entry fixture save rejected")
    else:
        shop.call("_recreate_shelf_views")
        if (shop.get("retail_local_finishes") as Array)[8]!=0:
            problems.append("Ninth fixture override not restored")
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("retail_finish_target",8)
    shop.call("_preview_decoration_style")
    shop.call("_preview_decoration_style")
    if not str(shop.call("_selected_fixture_finish_hint")).contains("WARM WALNUT (shop)"):
        problems.append("Following fixture hint did not reflect global draft")
    shop.call("_cancel_decoration_preview")
    if not str(shop.call("_selected_fixture_finish_hint")).contains("HONEY OAK (shop)"):
        problems.append("Fixture hint did not restore committed finish")
    shop.call("_new_game")
    print("FIXTURE FINISH QA: nine shelves, legacy migration, final shelf override, draft-aware hint and save isolation")

func _check_decoration_immediate_rollback(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("retail_finish_target",2)
    shop.call("_sync_local_finish_signs")
    var previous_contrast: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    shop.call("_sync_shelf_wood_material")
    var stock: Array=shop.get("stock")
    stock[20]=2
    stock[2]=1
    shop.call("_refresh_shelf",20)
    var holder: Node3D=(shop.get("product_visuals") as Array)[2]
    var ids: Array[int]=[]
    for visual in holder.get_children():
        ids.append(visual.get_instance_id())
    var risers: Array=shop.get("merchandising_risers")
    var platform: MeshInstance3D=risers[2][0]
    var group: Node3D=(shop.get("shelves") as Array)[2].get_node("RetailDividers")
    var signs: Array=[shop.get("retail_finish_sign"),shop.get("retail_local_sign"),shop.get("retail_divider_sign")]
    for contrast in [false,true]:
        shop.set("high_contrast",contrast)
        shop.call("_sync_shelf_wood_material")
        var before_material: Material=platform.material_override
        var before_signs: Array[String]=[]
        for sign in signs:
            before_signs.append(sign.text)
        for action in ["_cycle_retail_finish","_cycle_local_retail_finish","_toggle_retail_dividers"]:
            var before: Dictionary=shop.call("_build_save_payload")
            var expected_visible: bool=group.visible
            shop.set("qa_force_save_failure",true)
            var accepted: bool=shop.call(action)
            shop.set("qa_force_save_failure",false)
            var after: Dictionary=shop.call("_build_save_payload")
            before.erase("notice_history")
            after.erase("notice_history")
            if accepted or before!=after or group.visible!=expected_visible or platform.material_override!=before_material:
                problems.append("Immediate decor failed rollback: "+action)
            for i in range(signs.size()):
                if signs[i].text!=before_signs[i]:
                    problems.append("Decoration rollback left stale sign: "+action)
            if str(shop.get("last_status_message"))!="Decoration not saved. Previous appearance restored.":
                problems.append("Decoration rollback missing error notice")
    # A subsequent successful retry changes only its intended field.
    if not bool(shop.call("_cycle_retail_finish")) or int(shop.get("retail_finish_index"))!=1:
        problems.append("Global finish could not retry")
    if not bool(shop.call("_cycle_local_retail_finish")) or (shop.get("retail_local_finishes") as Array)[2]!=0:
        problems.append("Local finish could not retry")
    if not bool(shop.call("_toggle_retail_dividers")) or not group.visible:
        problems.append("Divider install could not retry")
    var installed: Dictionary=shop.call("_build_save_payload")
    shop.set("qa_force_save_failure",true)
    if bool(shop.call("_toggle_retail_dividers")) or not group.visible:
        problems.append("Failed divider removal was not restored")
    shop.set("qa_force_save_failure",false)
    # Rollback while a global draft is open must not commit or discard it.
    shop.call("_start_decoration_preview")
    shop.set("decoration_draft_wood",2)
    shop.call("_sync_retail_finish")
    shop.set("qa_force_save_failure",true)
    if bool(shop.call("_cycle_local_retail_finish")) or not bool(shop.get("decoration_preview_active")) or int(shop.get("decoration_draft_wood"))!=2 or (shop.get("retail_local_finishes") as Array)[2]!=0:
        problems.append("Local rollback disturbed global decoration draft")
    shop.set("qa_force_save_failure",false)
    shop.call("_cancel_decoration_preview")
    var final_state: Dictionary=shop.call("_build_save_payload")
    installed.erase("notice_history")
    final_state.erase("notice_history")
    var after_ids: Array[int]=[]
    for visual in holder.get_children():
        after_ids.append(visual.get_instance_id())
    if installed!=final_state or ids!=after_ids:
        problems.append("Immediate decoration rollback or retry altered business state or model identity")
    shop.set("high_contrast",previous_contrast)
    shop.call("_sync_shelf_wood_material")
    shop.call("_new_game")
    print("DECORATION IMMEDIATE QA: global/local finishes, divider install/removal, failure retry, draft isolation and model reuse")

# Interleave independently saved fixture actions with an uncommitted theme.
func _check_decoration_integration(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var player: CharacterBody3D=shop.get("player")
    var original_position: Vector3=player.position
    player.position=Vector3(0,0,5.2)
    shop.set("retail_finish_target",2)
    shop.call("_sync_local_finish_signs")
    var stock: Array=shop.get("stock")
    stock[20]=2
    shop.call("_refresh_shelf",20)
    var initial: Dictionary=shop.call("_build_save_payload")
    var bays: Dictionary=shop.get("furniture_showroom")
    var chair: StaticBody3D=bays[24]["body"]
    var table: StaticBody3D=bays[15]["body"]
    var table_home: Vector3=table.position
    var group: Node3D=(shop.get("shelves") as Array)[2].get_node("RetailDividers")
    shop.call("_preview_decoration_style")
    shop.call("_preview_decoration_style")
    if int(shop.call("_decoration_style_index"))!=2:
        problems.append("Integrated theme setup failed")
    for action in ["SHELF FINISH","DIVIDERS","LAYOUT"]:
        if not str(shop.call("_decoration_control_hint",action)).to_lower().contains("saves now"):
            problems.append("Independent decoration transaction hint missing")
    if not str(shop.call("_decoration_control_hint","CANCEL DECOR")).contains("theme only"):
        problems.append("Cancellation scope hint missing")
    if not bool(shop.call("_cycle_local_retail_finish")) or not bool(shop.call("_toggle_retail_dividers")) or not bool(shop.call("_cycle_showroom_layout")):
        problems.append("Independent fixture transaction rejected during theme draft")
    var independently_saved: Dictionary=shop.call("_build_save_payload")
    if [independently_saved.get("interior_wall_index"),independently_saved.get("interior_floor_index"),independently_saved.get("retail_finish_index"),independently_saved.get("interior_accessory_index")]!=[0,0,0,0] or not bool(shop.get("decoration_preview_active")) or int(shop.call("_decoration_style_index"))!=2:
        problems.append("Fixture save leaked or discarded unconfirmed theme")
    if int(independently_saved.get("showroom_layout_index",-1))!=1 or (independently_saved.get("retail_local_finishes",[]) as Array)[2]!=0 or 2 not in independently_saved.get("retail_divided_slots",[]):
        problems.append("Independent fixture changes were not committed")
    if not bool(shop.call("_cancel_decoration_preview")) or bool(shop.get("decoration_preview_active")) or not group.visible or chair.position!=table_home or independently_saved!=shop.call("_build_save_payload"):
        problems.append("Theme cancel reverted independent fixture changes")
    shop.call("_preview_decoration_style")
    shop.call("_preview_decoration_style")
    shop.set("qa_force_save_failure",true)
    var accepted: bool=shop.call("_apply_decoration_preview")
    shop.set("qa_force_save_failure",false)
    var after_failure: Dictionary=shop.call("_build_save_payload")
    var expected_failure: Dictionary=independently_saved.duplicate(true)
    for payload in [after_failure,expected_failure]:
        payload.erase("notice_history")
    if accepted or after_failure!=expected_failure or not bool(shop.get("decoration_preview_active")) or int(shop.call("_decoration_style_index"))!=2:
        problems.append("Theme failure disturbed saved fixture state")
    if not bool(shop.call("_apply_decoration_preview")):
        problems.append("Integrated theme retry failed")
    var combined: Dictionary=shop.call("_build_save_payload")
    var normalized: Dictionary=combined.duplicate(true)
    for key in ["interior_wall_index","interior_floor_index","retail_finish_index","interior_accessory_index","retail_local_finishes","retail_divided_slots","showroom_layout_index","notice_history"]:
        normalized.erase(key)
        initial.erase(key)
    if normalized!=initial:
        problems.append("Integrated decoration changed unrelated business data")
    shop.call("_preview_decoration_style")
    if not bool(shop.call("_apply_save_payload",combined)):
        problems.append("Combined decoration save rejected")
    else:
        shop.call("_recreate_shelf_views")
        if bool(shop.get("decoration_preview_active")) or int(shop.call("_decoration_style_index"))!=2 or chair.position!=table_home or not group.visible or (shop.get("retail_local_finishes") as Array)[2]!=0 or (shop.get("stock") as Array)[20]!=2:
            problems.append("Combined decoration reload lost committed state")
    player.position=original_position
    shop.call("_new_game")
    print("TR-18 INTEGRATION QA: interleaved theme/fixture saves, cancel scope, rollback, retry and combined reload")

func _check_modular_dividers(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var shelves: Array = shop.get("shelves")
    var meshes: Array = shop.get("retail_divider_meshes")
    var finish: StandardMaterial3D = shop.get("retail_divider_material")
    var plain: StandardMaterial3D = shop.get("retail_divider_plain")
    var selector: StaticBody3D = shop.get("retail_divider_board")
    if meshes.size()!=36 or selector==null or finish==null or plain==null:
        problems.append("Modular dividers missing shared geometry or finish")
        return
    shop.set("retail_finish_target",2)
    shop.call("_sync_local_finish_signs")
    var body: Node3D = shelves[2]
    var group: Node3D = body.get_node("RetailDividers")
    var before: Dictionary = shop.call("_build_save_payload")
    if group.visible or not bool(shop.call("_toggle_retail_dividers")):
        problems.append("Default divider state or install failed")
    if not group.visible or str(shop.call("_finish_control_action",selector))!="DIVIDERS":
        problems.append("Divider board action or installed visibility failed")
    var after: Dictionary = shop.call("_build_save_payload")
    for key in ["retail_divided_slots","notice_history"]:
        before.erase(key)
        after.erase(key)
    if before!=after:
        problems.append("Divider installation changed business state")
    if not bool(shop.call("_toggle_empty_fixture",2)):
        problems.append("Could not raise empty divided shelf")
    var stock: Array = shop.get("stock")
    stock[20]=6
    shop.call("_refresh_shelf",20)
    var holder: Node3D = (shop.get("product_visuals") as Array)[2]
    if holder.get_child_count()!=6:
        problems.append("Dividers changed the six-item shelf capacity")
    var visual_ids: Array[int] = []
    for visual in holder.get_children():
        visual_ids.append(visual.get_instance_id())
        var bounds: AABB = shop.call("_preview_mesh_bounds",visual,visual.transform)
        for mesh in meshes:
            if not group.is_ancestor_of(mesh):
                continue
            var inverse: Transform3D = body.global_transform.affine_inverse()
            var divider_bounds: AABB = (inverse*mesh.global_transform)*mesh.get_aabb()
            if bounds.intersects(divider_bounds):
                problems.append("Divider overlaps a fitted product")
    for slot in range(shelves.size()):
        var parts: Node3D = shelves[slot].get_node("RetailDividers")
        if parts.visible!=(slot==2) or not parts.find_children("*","CollisionShape3D",true,false).is_empty():
            problems.append("Divider visibility or collision invariant failed")
        for tier in range(2):
            var rail: Node3D = parts.get_node("DividerTier%d" % tier)
            var profile: String = str(shelves[slot].get_meta("fixture_profile"))
            var cell: Vector3 = shop.call("_fixture_cell_layout",profile,tier*3,slot==2)
            if not is_equal_approx(rail.position.y,cell.y):
                problems.append("Divider tier did not follow shelf height")
    for contrast in [false,true,false]:
        shop.set("high_contrast",contrast)
        shop.call("_sync_retail_slot_finish")
        for mesh in meshes:
            var slot: int=int(mesh.get_meta("divider_finish_slot",-1))
            var family: int=3 if slot in [0,3] else 0
            var materials: Array=shop.get("retail_divider_comfort_finishes") if contrast else shop.get("retail_divider_finishes")
            if slot<0 or slot>=shelves.size() or materials.size()!=4 or mesh.material_override!=materials[family]:
                problems.append("Divider comfort finish failed")
    if not is_equal_approx(finish.metallic,0.35) or not is_equal_approx(finish.roughness,0.62):
        problems.append("Divider aged metal material mismatch")
    var saved: Dictionary = shop.call("_build_save_payload")
    if not bool(shop.call("_toggle_retail_dividers")) or group.visible:
        problems.append("Divider removal failed")
    var after_ids: Array[int] = []
    for visual in holder.get_children():
        after_ids.append(visual.get_instance_id())
    if after_ids!=visual_ids:
        problems.append("Divider removal rebuilt products")
    shop.call("_new_game")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Divider save rejected")
    else:
        shop.call("_recreate_shelf_views")
        if not group.visible or not is_equal_approx((group.get_node("DividerTier0") as Node3D).position.y,0.165) or (shop.get("stock") as Array)[20]!=6:
            problems.append("Divider layout, raised tier or stock not restored")
    saved.erase("retail_divided_slots")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Legacy save without dividers rejected")
    else:
        shop.call("_recreate_shelf_views")
        if group.visible:
            problems.append("Legacy save must default to no dividers")
    shop.set("high_contrast",old_contrast)
    shop.call("_sync_retail_slot_finish")
    shop.call("_new_game")
    print("MODULAR DIVIDER QA: 36 separators, stock clearance, raised tiers, shared finish, reversible save and legacy default")

# TR-16: all recorded appearances, not merely the first six ordinal samples.
# Test both shelf configurations without changing stock, prices, cash or saves.
func _check_coordinated_divider_finishes(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    var old_contrast: bool=bool(shop.get("high_contrast"))
    var meshes: Array=shop.get("retail_divider_meshes")
    var regular: Array=shop.get("retail_divider_finishes")
    var comfort: Array=shop.get("retail_divider_comfort_finishes")
    var colors: Array[Color]=[Color("89765d"),Color("705344"),Color("a5a39a"),Color("647572")]
    if regular.size()!=4 or comfort.size()!=4 or meshes.size()!=36:
        problems.append("Coordinated divider material cache incomplete")
        return
    for i in range(4):
        if regular[i].albedo_color!=colors[i] or comfort[i].albedo_color!=colors[i] or not is_equal_approx(regular[i].metallic,0.35) or not is_equal_approx(comfort[i].metallic,0.0):
            problems.append("Coordinated divider hardware palette mismatch")
    var ids: Array[int]=[]
    var poses: Array[Transform3D]=[]
    for mesh in meshes:
        ids.append(mesh.get_instance_id())
        poses.append(mesh.global_transform)
    shop.set("retail_finish_target",2)
    if not bool(shop.call("_toggle_retail_dividers")):
        problems.append("Coordinated divider setup failed")
    if not bool(shop.call("_cycle_local_retail_finish")):
        problems.append("Local oak override setup failed")
    var saved: Dictionary=shop.call("_build_save_payload")
    shop.call("_preview_decoration_style")
    shop.call("_preview_decoration_style")
    for contrast in [false,true]:
        shop.set("high_contrast",contrast)
        shop.call("_sync_retail_slot_finish")
        var cache: Array=comfort if contrast else regular
        for i in range(meshes.size()):
            var mesh: MeshInstance3D=meshes[i]
            var slot: int=int(mesh.get_meta("divider_finish_slot",-1))
            var family: int=3 if slot in [0,3] else (0 if slot==2 else 1)
            if mesh.material_override!=cache[family] or mesh.get_instance_id()!=ids[i] or mesh.global_transform!=poses[i]:
                problems.append("Divider draft/local/tech finish or geometry mismatch")
        if saved!=shop.call("_build_save_payload"):
            problems.append("Divider finish preview mutated saved data")
    shop.set("qa_force_save_failure",true)
    var failed: bool=shop.call("_apply_decoration_preview")
    shop.set("qa_force_save_failure",false)
    if failed or not bool(shop.get("decoration_preview_active")):
        problems.append("Divider finish draft lost after save failure")
    shop.call("_cancel_decoration_preview")
    for mesh in meshes:
        var slot: int=int(mesh.get_meta("divider_finish_slot",-1))
        if mesh.material_override!=comfort[3 if slot in [0,3] else 0]:
            problems.append("Cancel did not restore divider hardware")
    shop.set("high_contrast",old_contrast)
    shop.call("_sync_retail_slot_finish")
    shop.call("_new_game")
    print("DIVIDER FINISH QA: shared palettes, local overrides, tech separation, accessibility, failed apply and cancel")

func _check_merchandising_risers(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    # Space budgets are measured after the normal fit, not by reducing scale.
    for example in [[0.20,0.56,0.045],[0.52,0.56,0.03],[0.54,0.56,0.0]]:
        if not is_equal_approx(float(shop.call("_merchandising_rise",example[0],example[1])),float(example[2])):
            problems.append("Adaptive riser height did not respect available clearance")
    for example in [[0.20,0.045,0.055],[0.80,0.03,0.018],[0.84,0.045,0.0],[0.20,0.0,0.0]]:
        if not is_equal_approx(float(shop.call("_merchandising_forward_offset",example[0],example[1])),float(example[2])):
            problems.append("Merchandising forward emphasis exceeded depth budget")
    var previous: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    var risers: Array=shop.get("merchandising_risers")
    var stock: Array=shop.get("stock")
    var holders: Array=shop.get("product_visuals")
    var mesh: Mesh=shop.get("merchandising_riser_mesh")
    var wood: ShaderMaterial=shop.get("shelf_wood_material")
    var wood_plain: StandardMaterial3D=shop.get("shelf_wood_plain")
    var tech: Material=shop.get("retail_tech_painted")
    var tech_plain: Material=shop.get("retail_tech_plain")
    var local_wood: Array=shop.get("retail_local_materials")
    var local_plain: Array=shop.get("retail_local_plain")
    var ids: Array[int]=[]
    for row in risers:
        for platform in row:
            ids.append(platform.get_instance_id())
            if platform.visible or platform.mesh!=mesh or platform.get_parent().name=="StockVisuals" or bool(shop.call("_stock_visual_has_collision",platform)):
                problems.append("Riser must be shared, hidden when empty and visual only")
    if ids.size()!=54:
        problems.append("Riser pool must cover 54 existing cells")
    stock[0]=2
    stock[18]=2
    var before: Dictionary=shop.call("_build_save_payload")
    shop.call("_refresh_shelf",18)
    var holder: Node3D=holders[0]
    var visible_count: int=0
    var model_ids: Array[int]=[]
    var model_scales: Array[Vector3]=[]
    var model_positions: Array[Vector3]=[]
    for visual in holder.get_children():
        model_ids.append(visual.get_instance_id())
        model_scales.append(visual.scale)
        model_positions.append(visual.position)
        var sku: int=int(visual.get_meta("stock_sku",-1))
        var offset: int=int(visual.get_meta("fixture_slot",-1))
        var rise: float=float(visual.get_meta("fixture_riser_height",0.0))
        var platform: MeshInstance3D=risers[0][offset]
        var cell: Vector3=shop.call("_fixture_cell_layout","tech_bench",offset,false)
        var fitted: AABB=shop.call("_preview_mesh_bounds",visual,visual.transform)
        var forward: float=float(visual.get_meta("fixture_forward_offset",-1.0))
        var expected_forward: float=shop.call("_merchandising_forward_offset",fitted.size.z,rise)
        if not is_equal_approx(forward,expected_forward) or absf(fitted.get_center().z-(0.48+forward))>0.002 or fitted.position.z<0.058 or fitted.end.z>0.902:
            problems.append("Merchandising emphasis failed product depth clearance")
        if sku==18:
            if not is_equal_approx(rise,0.045) or not platform.visible:
                problems.append("Mixed compact keyboard did not receive riser")
            else:
                visible_count+=1
                var platform_bounds: AABB=platform.transform*platform.get_aabb()
                if absf(platform_bounds.end.y-fitted.position.y)>0.002 or absf(platform_bounds.position.y-cell.y)>0.002 or fitted.end.y>cell.y+cell.z+0.002 or platform_bounds.size.x>0.55+0.002 or platform_bounds.position.z<0.048 or platform_bounds.end.z>0.912:
                    problems.append("Riser and product failed contact or clearance")
        elif platform.visible or not is_zero_approx(rise):
            problems.append("Unselected product received riser")
    if visible_count!=2 or holder.get_child_count()!=4 or before!=shop.call("_build_save_payload"):
        problems.append("Riser count or saved business state changed")
    for contrast in [true,false]:
        shop.set("high_contrast",contrast)
        shop.call("_sync_retail_slot_finish")
        for shelf_slot in range(risers.size()):
            var expected_material: Material=(tech_plain if contrast else tech) if shelf_slot in [0,3] else (wood_plain if contrast else wood)
            for platform in risers[shelf_slot]:
                if platform.material_override!=expected_material:
                    problems.append("Riser fixture/accessibility material mismatch")
    # Local wood overrides affect only the matching wooden fixture. Painted
    # technology platforms remain independent of the wood theme.
    var presets: Array=shop.get("retail_local_finishes")
    presets[1]=2
    presets[0]=1
    shop.set("retail_finish_index",1)
    shop.call("_sync_retail_finish")
    if not (wood.get_shader_parameter("wood_color") as Color).is_equal_approx(Color("927052")):
        problems.append("Global riser wood did not follow committed finish")
    for shelf_slot in range(risers.size()):
        var expected_material: Material=tech if shelf_slot in [0,3] else (local_wood[2] if shelf_slot==1 else wood)
        for platform in risers[shelf_slot]:
            if platform.material_override!=expected_material:
                problems.append("Riser local finish leaked across fixtures")
    var saved_finish: Dictionary=shop.call("_build_save_payload")
    shop.call("_start_decoration_preview")
    shop.set("decoration_draft_wood",2)
    shop.call("_sync_retail_finish")
    if not (wood.get_shader_parameter("wood_color") as Color).is_equal_approx(Color("d5bc90")) or saved_finish!=shop.call("_build_save_payload"):
        problems.append("Riser draft finish not previewed or changed persistent state")
    shop.set("high_contrast",true)
    shop.call("_sync_retail_slot_finish")
    for shelf_slot in range(risers.size()):
        var expected_material: Material=tech_plain if shelf_slot in [0,3] else (local_plain[2] if shelf_slot==1 else wood_plain)
        for platform in risers[shelf_slot]:
            if platform.material_override!=expected_material:
                problems.append("Riser local finish fallback mismatch")
    shop.set("high_contrast",false)
    shop.set("decoration_preview_active",false)
    shop.call("_sync_retail_finish")
    if not (wood.get_shader_parameter("wood_color") as Color).is_equal_approx(Color("927052")):
        problems.append("Riser draft cancellation did not restore committed finish")
    var after_ids: Array[int]=[]
    for row in risers:
        for platform in row:
            after_ids.append(platform.get_instance_id())
    if after_ids!=ids or saved_finish!=shop.call("_build_save_payload"):
        problems.append("Material updates rebuilt platform pool or changed business state")
    presets.fill(-1)
    shop.set("retail_finish_index",0)
    shop.call("_sync_retail_finish")
    shop.call("_refresh_shelf",0)
    var repeated: Array[int]=[]
    var ordinal: int=0
    for visual in holder.get_children():
        repeated.append(visual.get_instance_id())
        if ordinal>=model_scales.size() or not visual.scale.is_equal_approx(model_scales[ordinal]) or not visual.position.is_equal_approx(model_positions[ordinal]):
            problems.append("Merchandising emphasis changed on repeat refresh")
        ordinal+=1
    if repeated!=model_ids:
        problems.append("Riser refresh rebuilt merchandise")
    stock[0]=0
    shop.call("_refresh_shelf",0)
    for platform in risers[0]:
        if platform.visible:
            problems.append("Riser remained after mixed display became single SKU")
    for visual in holder.get_children():
        if not is_zero_approx(float(visual.get_meta("fixture_riser_height",0.0))) or not is_zero_approx(float(visual.get_meta("fixture_forward_offset",0.0))):
            problems.append("Single SKU product retained mixed-group emphasis")
    shop.set("high_contrast",previous)
    shop.call("_sync_retail_slot_finish")
    shop.call("_new_game")
    print("TR-16 RISER QA: 54 shared visual cells, contact, clearance, commerce, contrast, removal and model reuse")

func _check_mixed_fixture_groups(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var stock: Array=shop.get("stock")
    var holders: Array=shop.get("product_visuals")
    var labels: Array=shop.get("retail_slot_labels")
    var prices: Array=shop.get("prices")
    # A 2+2 arrangement used to split the second group across tiers.
    stock[0]=2
    stock[9]=2
    shop.call("_refresh_shelf",0)
    var holder: Node3D=holders[0]
    var snapshot: Dictionary=shop.call("_build_save_payload")
    var rng: RandomNumberGenerator=shop.get("textile_variant_rng")
    var state: int=rng.state
    var ids: Array[int]=[]
    var cells: Array[int]=[]
    var expected: Array[int]=[0,1,3,4]
    for visual in holder.get_children():
        var sku: int=int(visual.get_meta("stock_sku",-1))
        var cell: int=int(visual.get_meta("fixture_slot",-1))
        ids.append(visual.get_instance_id())
        cells.append(cell)
        if cell<0 or cell>=6:
            problems.append("Mixed fixture assigned invalid cell")
            continue
        var label: Label3D=labels[0][cell]
        if not label.visible or int(label.get_meta("stock_sku",-1))!=sku or label.text!="#%02d  $%d" % [sku+1,prices[sku]]:
            problems.append("Mixed fixture price label not attached to actual stock")
    if cells!=expected or holder.get_child_count()!=4:
        problems.append("Mixed SKU 2+2 grouping failed")
    shop.call("_refresh_shelf",9)
    var repeated: Array[int]=[]
    var repeated_cells: Array[int]=[]
    for visual in holder.get_children():
        repeated.append(visual.get_instance_id())
        repeated_cells.append(int(visual.get_meta("fixture_slot",-1)))
    if repeated!=ids or repeated_cells!=cells or snapshot!=shop.call("_build_save_payload") or rng.state!=state:
        problems.append("Mixed SKU refresh rebuilt stock, changed layout or mutated commerce")
    # Fill the two remaining positions without duplicate cells or hidden stock.
    stock[18]=2
    shop.call("_refresh_shelf",18)
    var used: Array[int]=[]
    for visual in holder.get_children():
        var cell: int=int(visual.get_meta("fixture_slot",-1))
        if cell<0 or cell>=6 or cell in used:
            problems.append("Mixed SKU full capacity produced duplicate or invalid cell")
        used.append(cell)
    if used.size()!=6:
        problems.append("Mixed SKU grouping reduced capacity")
    stock[9]=0
    shop.call("_refresh_shelf",9)
    for label in labels[0]:
        if label.visible and int(label.get_meta("stock_sku",-1))==9:
            problems.append("Mixed SKU removed group retained price label")
    # Verify lower-tier priority remains available to large merchandise.
    var empty: Array[int]=[]
    var lower: Array=shop.call("_mixed_fixture_group_cells",8,17,2,empty)
    if lower!=[3,4]:
        problems.append("Mixed fixture large merchandise lost lower tier priority")
    # Reserve the complete tier for the three-unit group BEFORE fitting
    # a smaller SKU. Keep the original model/ordinal iteration order.
    stock[0]=1
    stock[9]=2
    stock[18]=3
    shop.call("_refresh_shelf",0)
    var planned_cells: Array[int]=[]
    var planned_ids: Array[int]=[]
    for visual in holder.get_children():
        var cell: int=int(visual.get_meta("fixture_slot",-1))
        planned_cells.append(cell)
        planned_ids.append(visual.get_instance_id())
        if cell>=0 and cell<6:
            var label: Label3D=labels[0][cell]
            if not label.visible or int(label.get_meta("stock_sku",-1))!=int(visual.get_meta("stock_sku",-1)):
                problems.append("Whole-shelf plan detached label from SKU")
    if planned_cells!=[5,3,4,0,1,2]:
        problems.append("Whole-shelf 1+2+3 plan split a group: "+str(planned_cells))
    var planned_snapshot: Dictionary=shop.call("_build_save_payload")
    var planned_rng: int=rng.state
    shop.call("_refresh_shelf",18)
    var again_cells: Array[int]=[]
    var again_ids: Array[int]=[]
    for visual in holder.get_children():
        again_cells.append(int(visual.get_meta("fixture_slot",-1)))
        again_ids.append(visual.get_instance_id())
    if again_cells!=planned_cells or again_ids!=planned_ids or planned_snapshot!=shop.call("_build_save_payload") or planned_rng!=rng.state:
        problems.append("Whole-shelf plan was not deterministic and read-only")
    # Four identical items must span tiers; protect the smaller whole group.
    stock[0]=4
    stock[9]=2
    stock[18]=0
    shop.call("_refresh_shelf",0)
    var four_two_cells: Array[int]=[]
    for visual in holder.get_children():
        four_two_cells.append(int(visual.get_meta("fixture_slot",-1)))
    if four_two_cells!=[2,3,4,5,0,1]:
        problems.append("Whole-shelf 4+2 plan lost available capacity or split the pair")
    shop.call("_new_game")
    print("TR-16 MIXED SKU QA: contiguous grouping, full capacity, price labels, stable refresh, removal, lower tier priority and whole-shelf planning")

func _check_full_appearance_fixture_audit(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var before: Dictionary=shop.call("_build_save_payload")
    var holder:=Node3D.new()
    shop.add_child(holder)
    var profiles: Array[String]=["tech_bench","collectibles_case","open_display","tech_bench","bookcase","open_display","open_display","textile_counter","open_display"]
    var raised_slots: Array[int]=shop.get("retail_raised_slots")
    var original_raised: Array[int]=raised_slots.duplicate()
    var checked: int=0
    var placements: int=0
    for sku in range(27):
        var slot: int=int(shop.call("_product_shelf",sku))
        var count: int=int(shop.call("_appearance_variant_count",sku))
        for style in range(count):
            var visual: Node3D=shop.call("_make_merchandise_appearance",holder,sku,Vector3.ZERO,1.0,style,style%6) as Node3D
            visual.set_meta("stock_sku",sku)
            var local: AABB=shop.call("_fixture_stock_bounds",visual)
            if local.size.x<=0.000001 or local.size.y<=0.000001 or local.size.z<=0.000001:
                problems.append("Appearance has empty bounds: %d/%d" % [sku,style])
            if bool(shop.call("_stock_visual_has_collision",visual)):
                problems.append("Appearance has unexpected collision: %d/%d" % [sku,style])
            for raised in [false,true]:
                raised_slots.clear()
                if raised and profiles[slot]=="open_display":
                    raised_slots.append(slot)
                for offset in range(6):
                    shop.call("_fit_fixture_stock",visual,slot,offset)
                    var cell: Vector3=shop.call("_fixture_cell_layout",profiles[slot],offset,raised)
                    var actual: AABB=shop.call("_preview_mesh_bounds",visual,visual.transform)
                    if actual.size.x>0.532 or actual.size.y>cell.z+0.002 or actual.position.z<0.058 or actual.end.z>0.902 or absf(actual.position.y-cell.y)>0.002 or absf(actual.get_center().x-cell.x)>0.002:
                        problems.append("Appearance fixture clearance: SKU %d style %d cell %d raised %s" % [sku,style,offset,str(raised)])
                    placements+=1
            if int(visual.get_meta("textile_display_variant",-1))!=style or local!=shop.call("_fixture_stock_bounds",visual):
                problems.append("Fixture fitting changed appearance or cached bounds: %d/%d" % [sku,style])
            holder.remove_child(visual)
            visual.free()
            checked+=1
    raised_slots.assign(original_raised)
    shop.remove_child(holder)
    holder.free()
    if checked!=182 or placements!=2184 or before!=shop.call("_build_save_payload"):
        problems.append("Appearance fixture audit coverage or business-state mutation")
    print("TR-16 APPEARANCE AUDIT: %d profiles, %d placements, support, clearance and unchanged business state" % [checked,placements])

func _check_fixture_geometry(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var holders: Array = shop.get("product_visuals")
    var stock: Array = shop.get("stock")
    var world: Node3D = shop.get("world") as Node3D
    var receiving: Node3D = world.get_node_or_null("ReceivingRack") as Node3D
    if receiving == null or not bool(receiving.get_meta("non_sellable_fixture",false)):
        problems.append("Imported receiving fixture missing")
    elif not receiving.find_children("bag*","MeshInstance3D",true,false).is_empty():
        problems.append("Receiving fixture retained nonexistent bag merchandise")
    var checked: int = 0
    for sku in range(27):
        var shelf: int = int(shop.call("_product_shelf",sku))
        var holder: Node3D = holders[shelf]
        stock[sku] = 6
        var before: Dictionary = shop.call("_build_save_payload")
        shop.call("_refresh_shelf",sku)
        var positions: Array[int] = []
        var ids: Array[int] = []
        for node in holder.get_children():
            var visual: Node3D = node as Node3D
            var offset: int = int(visual.get_meta("fixture_slot",-1))
            var support: float = float(visual.get_meta("fixture_support_y",-99.0))
            if offset < 0 or offset > 5 or offset in positions:
                problems.append("Fixture slot invalid or duplicate at SKU %d" % sku)
                continue
            positions.append(offset)
            ids.append(visual.get_instance_id())
            var bounds: AABB = shop.call("_preview_mesh_bounds",visual,visual.transform)
            var center_x: float = -0.57+float(offset%3)*0.57
            var low: bool = shelf in [2,5,6,8]
            var expected_y: float = (-0.845 if low else -0.645) if offset >= 3 else 0.015
            var height: float = (0.78 if low else 0.56) if offset >= 3 else (0.56 if shelf in [1,4] else 0.86)
            if bounds.size.length_squared() <= 0.000001 or absf(support-expected_y)>0.001 or absf(bounds.position.y-support)>0.002 or bounds.size.y>height+0.002 or bounds.position.x<center_x-0.267 or bounds.end.x>center_x+0.267 or bounds.position.z<0.058 or bounds.end.z>0.902:
                problems.append("Fixture contact/clearance mismatch: SKU %d slot %d" % [sku,offset])
            if low and sku in [15,17,20,23,24,26] and positions.size() <= 3 and offset < 3:
                problems.append("Large goods did not use lower plinth first: SKU %d" % sku)
            checked += 1
        if positions.size()!=6 or holder.get_child_count()!=6:
            problems.append("Fixture capacity changed at SKU %d" % sku)
        shop.call("_refresh_shelf",sku)
        var repeated: Array[int] = []
        for node in holder.get_children():
            repeated.append(node.get_instance_id())
        if repeated!=ids or before!=shop.call("_build_save_payload"):
            problems.append("Fixture refresh rebuilt merchandise or changed business state: SKU %d" % sku)
        stock[sku] = 0
        shop.call("_refresh_shelf",sku)
        if holder.get_child_count()!=0:
            problems.append("Sold/removed merchandise remained on fixture")
    if checked!=162:
        problems.append("Fixture geometry did not cover all 162 placements")
    shop.call("_new_game")
    print("FIXTURE GEOMETRY QA: 27 SKUs, 162 placements, surface contact, clearance, low plinth priority and mesh reuse checked")

func _check_clothing_sample_rack(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var frame: MeshInstance3D = shop.get("clothing_rack_frame") as MeshInstance3D
    var samples: Array = shop.get("clothing_rack_samples")
    var sign: Label3D = shop.get("clothing_rack_label") as Label3D
    if frame == null or sign == null or samples.size() != 3:
        problems.append("Clothing rack must split the actual imported mesh into frame and three garment samples")
        return
    var ids: Array[int] = []
    var meshes: Array[Mesh] = []
    for sample in samples:
        ids.append(sample.get_instance_id())
        meshes.append(sample.mesh)
        if sample.mesh == frame.mesh or sample.mesh.get_surface_count() != 2:
            problems.append("Clothing sample must separate hanger and textile surfaces")
    var holder: Node3D = (shop.get("product_visuals") as Array)[7]
    var stock: Array = shop.get("stock")
    var prices: Array = shop.get("prices")
    for quantity in [0,1,2,3,4,5,6,3,1,0]:
        stock[25] = quantity
        var before: Dictionary = shop.call("_build_save_payload")
        shop.call("_refresh_shelf",25)
        var visible_count: int = 0
        for i in range(samples.size()):
            var sample: MeshInstance3D = samples[i]
            visible_count += int(sample.visible)
            if sample.get_instance_id() != ids[i] or sample.mesh != meshes[i]:
                problems.append("Clothing rack rebuilt its sample resources")
        var folded_count: int = 0
        for node in holder.get_children():
            if int(node.get_meta("stock_sku",-1)) == 25:
                folded_count += 1
        if visible_count != mini(quantity,3) or folded_count != quantity or not frame.visible:
            problems.append("Clothing rack visibility/actual stock mismatch at %d" % quantity)
        if quantity == 0:
            if not sign.text.contains("OUT OF STOCK"):
                problems.append("Empty textile rack must identify missing stock")
        elif not sign.text.contains("HANGING SAMPLES %d/3" % mini(quantity,3)) or not sign.text.contains("%d FOLDED BUNDLES" % quantity) or not sign.text.contains("$%d" % prices[25]):
            problems.append("Clothing rack sign must distinguish samples from purchasable bundles")
        if before != shop.call("_build_save_payload"):
            problems.append("Clothing sample update mutated saved inventory or economy")
    var rack_finish: BaseMaterial3D = shop.get("clothing_rack_frame_finish")
    var source_finish: Material = frame.mesh.surface_get_material(0)
    var original_contrast: bool = bool(shop.get("high_contrast"))
    var source_mesh: Mesh = frame.mesh
    var before_finish: Dictionary = shop.call("_build_save_payload")
    if source_finish is BaseMaterial3D:
        if rack_finish==null or rack_finish==source_finish or not is_equal_approx(rack_finish.roughness,0.68):
            problems.append("Rack finish must refine a copy of the original material")
        else:
            var original_roughness: float = (source_finish as BaseMaterial3D).roughness
            for contrast in [false,true,false]:
                shop.set("high_contrast",contrast)
                shop.call("_sync_clothing_rack_finish")
                if frame.material_override!=(null if contrast else rack_finish) or frame.mesh!=source_mesh or not is_equal_approx((source_finish as BaseMaterial3D).roughness,original_roughness):
                    problems.append("Rack finish or original resource preservation failed")
    shop.set("high_contrast",original_contrast)
    shop.call("_sync_clothing_rack_finish")
    if before_finish!=shop.call("_build_save_payload"):
        problems.append("Rack material changed saved data")
    # The old six-place shared capacity and SKU assignment remain intact.
    stock[7] = 2
    stock[25] = 4
    shop.call("_refresh_shelf",25)
    if int(shop.call("_shelf_inventory_count",7)) != 6 or holder.get_child_count() != 6:
        problems.append("Samples must not consume or expand shelf capacity")
    var old_price: int = int(prices[25])
    shop.call("_change_price",25,1)
    if int(prices[25]) != old_price+1 or not sign.text.contains("$%d" % prices[25]):
        problems.append("Clothing sample sign did not follow actual repricing")
    var saved: Dictionary = shop.call("_build_save_payload")
    shop.call("_new_game")
    if not bool(shop.call("_apply_save_payload",saved)):
        problems.append("Clothing stock could not be restored")
    else:
        shop.call("_recreate_shelf_views")
        if int((shop.get("stock") as Array)[25]) != 4 or not sign.text.contains("4 FOLDED BUNDLES") or not samples[2].visible or int(shop.call("_shelf_inventory_count",7)) != 6:
            problems.append("Clothing sample display did not follow restored inventory")
    shop.call("_new_game")
    if not sign.text.contains("OUT OF STOCK"):
        problems.append("New game retained clothing sample stock")
    for sample in samples:
        if sample.visible:
            problems.append("New game retained a garment sample")
    print("CLOTHING RACK QA: split imported mesh, 10 stock states, shared capacity, repricing, save restoration and reuse checked")

func _check_garment_sculpt(shop: Node, problems: Array[String]) -> void:
    var garments: Array=[]
    garments.append_array(shop.get("clothing_rack_samples"))
    garments.append(shop.get("mannequin_surface"))
    if garments.size()!=4:
        problems.append("Expected three hanging garments and one mannequin outfit")
        return
    for garment in garments:
        if garment==null:
            problems.append("Missing garment instance")
            continue
        var source: ArrayMesh=garment.get_meta("garment_source_mesh",null) as ArrayMesh
        var sculpt: ArrayMesh=garment.mesh as ArrayMesh
        if source==null or sculpt==null or source==sculpt or sculpt.get_surface_count()!=2:
            problems.append("Garment must retain source and separate sculpted mesh")
            continue
        var hard: Array=source.surface_get_arrays(0)
        var hard_after: Array=sculpt.surface_get_arrays(0)
        var hard_vertices: PackedVector3Array=hard[Mesh.ARRAY_VERTEX]
        var hard_indices: PackedInt32Array=hard[Mesh.ARRAY_INDEX]
        if hard_vertices!=hard_after[Mesh.ARRAY_VERTEX] or hard_indices!=hard_after[Mesh.ARRAY_INDEX] or hard[Mesh.ARRAY_TEX_UV]!=hard_after[Mesh.ARRAY_TEX_UV]:
            problems.append("Garment sculpt altered hard mannequin or hanger geometry or UVs")
        # ArrayMesh round-trips normals through packed octahedral encoding.
        # Keep topology/positions exact; allow only sub-degree normal quantization.
        var normals_before: PackedVector3Array=hard[Mesh.ARRAY_NORMAL]
        var normals_after: PackedVector3Array=hard_after[Mesh.ARRAY_NORMAL]
        if normals_before.size()!=normals_after.size():
            problems.append("Garment sculpt altered hard-surface normal count")
        else:
            var max_normal_delta: float=0.0
            for index in hard_indices:
                max_normal_delta=maxf(max_normal_delta,normals_before[index].distance_to(normals_after[index]))
            if max_normal_delta>0.002:
                problems.append("Garment hard normal direction changed by %s" % max_normal_delta)
        var original: Array=source.surface_get_arrays(1)
        var refined: Array=sculpt.surface_get_arrays(1)
        var original_vertices: PackedVector3Array=original[Mesh.ARRAY_VERTEX]
        var refined_vertices: PackedVector3Array=refined[Mesh.ARRAY_VERTEX]
        var indices: PackedInt32Array=original[Mesh.ARRAY_INDEX]
        if indices!=refined[Mesh.ARRAY_INDEX] or original[Mesh.ARRAY_TEX_UV]!=refined[Mesh.ARRAY_TEX_UV] or original_vertices.size()!=refined_vertices.size():
            problems.append("Garment sculpt changed topology or source atlas")
            continue
        var pinned: Dictionary={}
        for index in hard_indices:
            pinned[shop.call("_garment_vertex_key",hard_vertices[index])]=true
        var changed: bool=false
        for index in indices:
            var distance: float=original_vertices[index].distance_to(refined_vertices[index])
            if distance>0.00001:
                changed=true
            if distance>0.01501 or (pinned.has(shop.call("_garment_vertex_key",original_vertices[index])) and distance>0.00001):
                problems.append("Garment displacement exceeded envelope or detached pinned seam")
                break
        if not changed:
            problems.append("Garment must have actual changed cloth vertices")
    print("GARMENT GEOMETRY QA: three rack samples and mannequin outfit; source topology, atlas, pinned seams and bounded sculpt")

func _check_display_textiles(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var old_contrast: bool=bool(shop.get("high_contrast"))
    var old_soft: bool=bool(shop.get("soft_lighting"))
    var before: Dictionary=shop.call("_build_save_payload")
    var mannequin: Node3D=shop.get("mannequin_display")
    var surface: MeshInstance3D=shop.get("mannequin_surface")
    var samples: Array=shop.get("clothing_rack_samples")
    var shadows: Array=shop.get("textile_contact_shadows")
    if mannequin==null or surface==null or surface.mesh.get_surface_count()!=2 or shadows.size()!=2 or samples.size()!=3:
        problems.append("Textile fixture resources missing")
        return
    var mannequin_triangles: int=0
    for i in range(surface.mesh.get_surface_count()):
        var indices: PackedInt32Array=surface.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
        mannequin_triangles+=indices.size()/3
    if mannequin_triangles!=374 or mannequin.position!=Vector3(-5.2,0.02,5.85):
        problems.append("Mannequin topology or original placement changed")
    var mannequin_finishes: Dictionary=surface.get_meta("display_textile_finishes",{})
    if not mannequin_finishes.has(0) or not mannequin_finishes.has(1):
        problems.append("Mannequin must have independent resin and outfit finishes")
    elif not mannequin_finishes[0] is StandardMaterial3D or not mannequin_finishes[1] is ShaderMaterial:
        problems.append("Mannequin finish types incorrect")
    var root:=Node3D.new()
    shop.add_child(root)
    var nodes: Array[MeshInstance3D]=[surface]
    for sample in samples:
        nodes.append(sample)
        if sample.mesh.get_surface_count()!=2 or not (sample.get_meta("display_textile_finishes",{}) as Dictionary).has(1):
            problems.append("Hanging sample textile surface missing")
    for filename in ["expanded/pillow","expanded/rugRound"]:
        var anchor: Node3D=shop.call("_model",root,filename,Vector3.ZERO,1.0)
        var count: int=0
        for node in anchor.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D=node as MeshInstance3D
            var finishes: Dictionary=mesh.get_meta("display_textile_finishes",{})
            for i in finishes:
                count+=1
                var finish: ShaderMaterial=finishes[i]
                if int(finish.get_shader_parameter("textile_profile"))!=(1 if filename=="expanded/pillow" else 2):
                    problems.append("Cushion or rug textile profile incorrect")
            if not finishes.is_empty():
                nodes.append(mesh)
        if count!=(1 if filename=="expanded/pillow" else 2):
            problems.append("Cushion or rug surface coverage incorrect")
    for contrast in [false,true,false]:
        shop.set("high_contrast",contrast)
        shop.call("_sync_display_textiles")
        for mesh in nodes:
            var finishes: Dictionary=mesh.get_meta("display_textile_finishes",{})
            for i in finishes:
                if mesh.get_surface_override_material(int(i))!=(null if contrast else finishes[i]):
                    problems.append("Display textile accessibility fallback failed")
                if finishes[i] is ShaderMaterial:
                    var fabric: ShaderMaterial=finishes[i]
                    var bounds: AABB=shop.call("_textile_surface_bounds",mesh.mesh,int(i))
                    var profile: int=int(fabric.get_shader_parameter("textile_profile"))
                    if not (fabric.get_shader_parameter("surface_origin") as Vector3).is_equal_approx(bounds.position) or not (fabric.get_shader_parameter("surface_extent") as Vector3).is_equal_approx(bounds.size):
                        problems.append("Textile seam bounds must match actual surface vertices")
                    if not is_equal_approx(float(fabric.get_shader_parameter("seam_strength")),0.11 if profile==0 else (0.12 if profile==1 else 0.08)) or not is_equal_approx(float(fabric.get_shader_parameter("crease_strength")),0.07 if profile==0 else (0.045 if profile==1 else 0.04)):
                        problems.append("Textile seam or crease profile incorrect")
        for soft in [false,true]:
            shop.set("soft_lighting",soft)
            shop.call("_sync_textile_contact_shadows")
            for contact in shadows:
                if contact.visible==contrast or contact.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not is_equal_approx(float(contact.material_override.get_shader_parameter("strength")),0.12 if soft else 0.18):
                    problems.append("Textile fixture contact comfort failed")
    shop.set("high_contrast",old_contrast)
    shop.set("soft_lighting",old_soft)
    shop.call("_sync_display_textiles")
    shop.call("_sync_textile_contact_shadows")
    root.free()
    if before!=shop.call("_build_save_payload"):
        problems.append("Textile finish changed saved commerce data")
    shop.call("_new_game")
    print("DISPLAY TEXTILE QA: mannequin topology, three garment surfaces, cushion, rug, comfort and contact masks")

# Visual-only masks must follow existing cells without altering inventory.
func _check_merchandise_contacts(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var old_contrast: bool=bool(shop.get("high_contrast"))
    var old_soft: bool=bool(shop.get("soft_lighting"))
    shop.set("high_contrast",false)
    var pools: Dictionary=shop.get("merchandise_contact_pools")
    var holders: Array=shop.get("product_visuals")
    var stock: Array=shop.get("stock")
    var mesh: PlaneMesh=shop.get("merchandise_contact_mesh")
    var material: ShaderMaterial=shop.get("merchandise_contact_material")
    if pools.size()!=holders.size() or mesh==null or material==null:
        problems.append("Merchandise contact QA: missing shelf pools or shared resources")
        shop.set("high_contrast",old_contrast)
        shop.call("_new_game")
        return
    for slot in range(holders.size()):
        var masks: Array=pools.get(slot,[])
        var holder: Node3D=holders[slot]
        if masks.size()!=6:
            problems.append("Merchandise contact QA: wrong pool capacity")
            continue
        var ids: Array[int]=[]
        for mask in masks:
            ids.append(mask.get_instance_id())
            if mask.get_parent()!=holder.get_parent() or mask.mesh!=mesh or mask.material_override!=material or mask.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
                problems.append("Merchandise contact QA: invalid visual-only shared mask")
        var sku: int=-1
        for index in range(stock.size()):
            if int(shop.call("_product_shelf",index))==slot and index not in [22,25,26]:
                sku=index
                break
        if sku<0:
            continue
        for qty in [1,3,0]:
            stock[sku]=qty
            shop.call("_refresh_shelf",sku)
            if holder.get_child_count()!=qty:
                problems.append("Merchandise contact QA: stock holder count changed")
            var before: Dictionary=shop.call("_build_save_payload")
            for contrast in [false,true,false]:
                shop.set("high_contrast",contrast)
                shop.call("_sync_merchandise_contacts")
                var visible_count: int=0
                for cell in range(masks.size()):
                    var mask: MeshInstance3D=masks[cell]
                    visible_count+=int(mask.visible)
                    if mask.get_instance_id()!=ids[cell]:
                        problems.append("Merchandise contact QA: pool recreated")
                if visible_count!=(0 if contrast else qty):
                    problems.append("Merchandise contact QA: visibility or occupancy mismatch")
                for visual in holder.get_children():
                    var cell: int=int(visual.get_meta("fixture_slot",-1))
                    if cell<0 or cell>=masks.size():
                        problems.append("Merchandise contact QA: missing cell")
                        continue
                    var mask: MeshInstance3D=masks[cell]
                    var bounds: AABB=visual.transform*shop.call("_fixture_stock_bounds",visual)
                    var center: Vector3=bounds.get_center()
                    var width: float=clampf(bounds.size.x+0.02,0.10,0.55)
                    var depth: float=clampf(bounds.size.z+0.02,0.10,0.86)
                    var z: float=clampf(center.z,0.05+depth*0.5,0.91-depth*0.5)
                    if not mask.position.is_equal_approx(Vector3(center.x,float(visual.get_meta("fixture_support_y"))+0.002,z)) or not mask.scale.is_equal_approx(Vector3(width,1,depth)):
                        problems.append("Merchandise contact QA: fitted support or footprint mismatch")
            if before!=shop.call("_build_save_payload"):
                problems.append("Merchandise contact QA: visual sync altered save")
    stock[22]=1
    shop.call("_refresh_shelf",22)
    var textile_slot: int=int(shop.call("_product_shelf",22))
    for mask in pools[textile_slot]:
        if mask.visible:
            problems.append("Merchandise contact QA: duplicated textile mask")
    for soft in [false,true]:
        shop.set("soft_lighting",soft)
        shop.call("_sync_merchandise_contacts")
        if not is_equal_approx(float(material.get_shader_parameter("strength")),0.10 if soft else 0.16):
            problems.append("Merchandise contact QA: soft lighting strength")
    shop.set("high_contrast",old_contrast)
    shop.set("soft_lighting",old_soft)
    shop.call("_new_game")
    shop.call("_sync_merchandise_contacts")
    print("MERCHANDISE CONTACT QA: reusable shelf pools, fitted footprints, occupancy, textile separation, comfort and immutable save")

func _check_textile_shelf_shadows(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var old_contrast: bool=bool(shop.get("high_contrast"))
    var pools: Dictionary=shop.get("textile_shelf_shadows")
    var holders: Array=shop.get("product_visuals")
    var stock: Array=shop.get("stock")
    var shared_mesh: PlaneMesh=shop.get("textile_contact_mesh")
    var shared_material: ShaderMaterial=shop.get("textile_contact_material")
    if pools.size()!=3 or shared_mesh==null or shared_material==null:
        problems.append("Expected three textile shelf shadow pools")
        return
    for sku in [22,25,26]:
        var slot: int=int(shop.call("_product_shelf",sku))
        var masks: Array=pools[slot]
        var holder: Node3D=holders[slot]
        if masks.size()!=6:
            problems.append("Textile shadow pool must match existing cell count")
            continue
        var ids: Array[int]=[]
        for mask in masks:
            ids.append(mask.get_instance_id())
            if mask.get_parent()!=holder.get_parent() or mask.mesh!=shared_mesh or mask.material_override!=shared_material or mask.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
                problems.append("Textile masks must be visual siblings sharing resources")
        for other in range(stock.size()):
            if int(shop.call("_product_shelf",other))==slot:
                stock[other]=0
        for quantity in [0,1,3,6,2,0]:
            stock[sku]=quantity
            shop.call("_refresh_shelf",sku)
            if holder.get_child_count()!=quantity:
                problems.append("Textile masks changed existing stock cell count")
            var snapshot: Dictionary=shop.call("_build_save_payload")
            for contrast in [false,true,false]:
                shop.set("high_contrast",contrast)
                shop.call("_sync_textile_contact_shadows")
                var count: int=0
                for cell in range(masks.size()):
                    var mask: MeshInstance3D=masks[cell]
                    count+=int(mask.visible)
                    if mask.get_instance_id()!=ids[cell]:
                        problems.append("Textile mask was recreated")
                if count!=(0 if contrast else quantity):
                    problems.append("Textile shadow occupancy or contrast mismatch")
                for visual in holder.get_children():
                    var cell: int=int(visual.get_meta("fixture_slot",-1))
                    if cell<0 or cell>=masks.size():
                        problems.append("Missing textile cell mapping")
                        continue
                    var mask: MeshInstance3D=masks[cell]
                    var bounds: AABB=visual.transform*shop.call("_fixture_stock_bounds",visual)
                    var center: Vector3=bounds.get_center()
                    if absf(mask.position.x-center.x)>0.001 or absf(mask.position.z-center.z)>0.001 or not is_equal_approx(mask.position.y,float(visual.get_meta("fixture_support_y"))+0.002):
                        problems.append("Textile mask lost support surface alignment")
                    # Vector3 components can round upward at the exact decimal cap.
                    var expected_scale:=Vector3(clampf(bounds.size.x+0.03,0.10,0.55),1.0,clampf(bounds.size.z+0.03,0.10,0.87))
                    if mask.scale.x>0.55001 or mask.scale.z>0.87001 or not mask.scale.is_equal_approx(expected_scale):
                        problems.append("Textile mask differs from clamped cell footprint: %s expected %s" % [mask.scale,expected_scale])
            if snapshot!=shop.call("_build_save_payload"):
                problems.append("Textile shadow synchronization altered commerce save")
    shop.set("high_contrast",old_contrast)
    shop.call("_new_game")
    shop.call("_sync_textile_contact_shadows")
    print("TEXTILE SHELF SHADOW QA: three pools, 18 masks, six stock states per SKU, comfort and support alignment")

func _check_layered_textile_display(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var old_contrast: bool=bool(shop.get("high_contrast"))
    var stock: Array=shop.get("stock")
    var holders: Array=shop.get("product_visuals")
    var cushion_slot: int=int(shop.call("_product_shelf",22))
    var rug_slot: int=int(shop.call("_product_shelf",26))
    var cradles: Array=shop.get("rug_display_supports")
    if cradles.size()!=6:
        problems.append("Rug cradle pool must have six reusable fixture cells")
        return
    var ids: Array[int]=[]
    for cradle in cradles:
        ids.append(cradle.get_instance_id())
        if cradle.get_parent()!=holders[rug_slot].get_parent() or cradle.get_child_count()!=3:
            problems.append("Rug cradle must be separate from merchandise with three rails")
    for sku in [22,26]:
        var slot: int=int(shop.call("_product_shelf",sku))
        var holder: Node3D=holders[slot]
        for other in range(stock.size()):
            if int(shop.call("_product_shelf",other))==slot:
                stock[other]=0
        for quantity in [0,1,2,6,3,0]:
            stock[sku]=quantity
            shop.call("_refresh_shelf",sku)
            var snapshot: Dictionary=shop.call("_build_save_payload")
            if holder.get_child_count()!=quantity:
                problems.append("Layered textile fixture changed actual merchandise count")
            var occupied_rolls: Array[int]=[]
            for visual in holder.get_children():
                var bounds: AABB=visual.transform*shop.call("_fixture_stock_bounds",visual)
                var center: Vector3=bounds.get_center()
                if sku==22:
                    var style: int=int(visual.get_meta("cushion_display_style",0))
                    var expected_z: float=0.36 if style%2==0 else 0.60
                    if not is_equal_approx(center.z,expected_z) or bounds.size.z>0.60001 or bounds.position.z<0.05999 or bounds.end.z>0.90001:
                        problems.append("Cushion depth layer outside original cell envelope")
                elif bool(visual.get_meta("rolled_rug_display",false)):
                    var cell: int=int(visual.get_meta("fixture_slot",-1))
                    occupied_rolls.append(cell)
                    var cradle: Node3D=cradles[cell]
                    if not cradle.position.is_equal_approx(Vector3(center.x,float(visual.get_meta("fixture_support_y")),center.z)) or not cradle.scale.is_equal_approx(visual.scale):
                        problems.append("Rug cradle must follow fitted merchandise support and scale")
            if sku==26:
                for contrast in [false,true,false]:
                    shop.set("high_contrast",contrast)
                    shop.call("_sync_retail_slot_finish")
                    var expected: Material=shop.get("retail_support_plain" if contrast else "retail_support_material")
                    for cell in range(cradles.size()):
                        var cradle: Node3D=cradles[cell]
                        if cradle.get_instance_id()!=ids[cell] or cradle.visible!=(cell in occupied_rolls):
                            problems.append("Rug cradle occupancy or resource reuse mismatch")
                        for rail in cradle.get_children():
                            if rail.material_override!=expected:
                                problems.append("Rug cradle comfort finish mismatch")
                if occupied_rolls.size()!=floori(float(quantity)/2.0):
                    problems.append("Rug cradle count must match actual rolled units")
            if snapshot!=shop.call("_build_save_payload"):
                problems.append("Textile layering changed commerce save")
    shop.set("high_contrast",old_contrast)
    shop.call("_new_game")
    shop.call("_apply_accessibility")
    print("LAYERED TEXTILE QA: cushion depth layers, six stock states, rug cradle occupancy, materials and unchanged inventory")

func _check_textile_transfer_persistence(shop: Node, problems: Array[String]) -> void:
    for sku in range(27):
        shop.call("_new_game")
        shop.set("tutorial_active",false)
        shop.set("total_sales",20)
        shop.set("cash",1000)
        shop.set("customer_timer",1000000.0)
        var quota: Array=shop.get("supplier_remaining")
        quota[sku]=6
        # Real supplier rotation still applies; choose the next available day
        # rather than bypassing purchase rules or misdiagnosing missing stock.
        if not bool(shop.call("_supplier_available",sku)):
            shop.set("day",int(shop.get("day"))+1)
        if not bool(shop.call("_supplier_available",sku)):
            problems.append("Appearance test supplier unavailable for SKU %d" % sku)
            continue
        shop.call("_buy_product",sku)
        var variant: int=int(shop.get("held_textile_variant"))
        if int(shop.get("carrying"))!=sku or variant<0 or variant>=int(shop.call("_appearance_variant_count",sku)):
            problems.append("Purchase failed to assign held appearance for SKU %d: %s" % [sku,str(shop.call("_catalogue_buy_block",sku))])
            continue
        var held: Node3D=shop.get("held_item")
        if held.get_child_count()!=1 or int(held.get_child(0).get_meta("textile_display_variant",-1))!=variant:
            problems.append("Held model does not match purchased colorway")
        var cash_after: int=int(shop.get("cash"))
        var cost_after: int=int(shop.get("day_cost"))
        var rng: RandomNumberGenerator=shop.get("textile_variant_rng")
        var state_after: int=rng.state
        var saved: Dictionary=shop.call("_build_save_payload")
        if not bool(shop.call("_apply_save_payload",saved)):
            problems.append("Held textile save rejected")
            continue
        shop.call("_recreate_shelf_views")
        if int(shop.get("held_textile_variant"))!=variant:
            problems.append("Held textile changed on reload")
        if not bool(shop.call("_store_carried_backroom",sku)):
            problems.append("Textile storage failed")
            continue
        var ledger: Dictionary=shop.get("textile_reserve_variants")
        if ledger.get(str(sku),[])!=[variant] or int(shop.get("held_textile_variant"))!=-1:
            problems.append("Reserve transfer did not preserve purchased appearance")
        if sku in [3,7,9,12,18,21]:
            var tech_found: bool=false
            var labels: Array=shop.get("backroom_slot_labels")
            var cells: Array=shop.get("backroom_slots")
            for i in range(cells.size()):
                if cells[i].visible and int(cells[i].get_meta("reserve_sku",-1))==sku:
                    tech_found=int(cells[i].get_meta("tech_reserve_style",-1))==variant and (labels[i] as Label3D).text.contains("T%d" % variant)
            if not tech_found:
                problems.append("Tech reserve label lost appearance")
            if sku in [7,9,18]:
                var lots: Dictionary=shop.get("backroom_cabinet_lots")
                var sample: Node3D=lots[sku]["model"] as Node3D
                if not sample.visible or int(sample.get_meta("tech_style",-1))!=variant:
                    problems.append("Tech cabinet sample lost FIFO appearance")
        if sku in [5,6,8,14,17]:
            var kitchen_found: bool=false
            var labels: Array=shop.get("backroom_slot_labels")
            var cells: Array=shop.get("backroom_slots")
            for i in range(cells.size()):
                if cells[i].visible and int(cells[i].get_meta("reserve_sku",-1))==sku:
                    kitchen_found=int(cells[i].get_meta("kitchen_reserve_style",-1))==variant and (labels[i] as Label3D).text.contains("K%d" % variant)
            if not kitchen_found:
                problems.append("Packed kitchen label lost appearance")
            if sku==17:
                var bays: Dictionary=shop.get("backroom_bulk_bays")
                var sample: Node3D=bays[17]["model"] as Node3D
                if not sample.visible or int(sample.get_meta("kitchen_style",-1))!=variant:
                    problems.append("Fridge pallet differs from stored appearance")
        if sku==0:
            var lots: Dictionary=shop.get("backroom_cabinet_lots")
            var lot: Dictionary=lots.get(0,{})
            var radio: Node3D=lot.get("model") as Node3D
            if radio==null or not radio.visible or int(radio.get_meta("textile_display_variant",0))!=variant:
                problems.append("Radio cabinet sample differs from stored FIFO appearance")
        if sku in [2,11]:
            var matched_label: bool=false
            var labels: Array=shop.get("backroom_slot_labels")
            var cells: Array=shop.get("backroom_slots")
            for i in range(cells.size()):
                if cells[i].visible and int(cells[i].get_meta("reserve_sku",-1))==sku:
                    matched_label=int(cells[i].get_meta("lamp_reserve_style",-1))==variant and (labels[i] as Label3D).text.contains("L%d" % variant)
            if not matched_label:
                problems.append("Packed lamp label does not preserve purchased style")
        if sku in [1,10]:
            var book_found: bool=false
            for cell in shop.get("backroom_slots"):
                if cell.visible and int(cell.get_meta("reserve_sku",-1))==sku:
                    var book: Node3D=cell.get_node_or_null("ReserveBin/BinSample_01") as Node3D
                    book_found=book!=null and book.visible and int(book.get_meta("book_style",-1))==variant and int(book.get_meta("book_sku",-1))==sku
            if not book_found:
                problems.append("Book reserve model differs from stored appearance")
        if sku in [4,13]:
            var glaze_found: bool=false
            var labels: Array=shop.get("backroom_slot_labels")
            var cells: Array=shop.get("backroom_slots")
            for i in range(cells.size()):
                if cells[i].visible and int(cells[i].get_meta("reserve_sku",-1))==sku:
                    glaze_found=int(cells[i].get_meta("ceramic_reserve_style",-1))==variant and (labels[i] as Label3D).text.contains("G%d" % variant)
            if not glaze_found:
                problems.append("Ceramic reserve label differs from purchased glaze")
        if sku==19:
            var toy_found: bool=false
            for cell in shop.get("backroom_slots"):
                if cell.visible and int(cell.get_meta("reserve_sku",-1))==sku:
                    var toy: Node3D=cell.get_node_or_null("ReserveBin/BinSample_19") as Node3D
                    toy_found=toy!=null and toy.visible and int(toy.get_meta("toy_style",-1))==variant
            if not toy_found:
                problems.append("Toy reserve sample differs from purchased appearance")
        if sku==20:
            var bays: Dictionary=shop.get("backroom_bulk_bays")
            var lamp: Node3D=bays[20]["model"] as Node3D
            if not lamp.visible or int(lamp.get_meta("lamp_style",-1))!=variant:
                problems.append("Floor lamp reserve appearance mismatch")
        if sku==16:
            var luggage_found: bool=false
            for cell in shop.get("backroom_slots"):
                if cell.visible and int(cell.get_meta("reserve_sku",-1))==sku:
                    var luggage: Node3D=cell.get_node_or_null("ReserveTextile_16") as Node3D
                    luggage_found=luggage!=null and luggage.visible and int(luggage.get_meta("luggage_style",-1))==variant
            if not luggage_found:
                problems.append("Visible reserve luggage differs from stored style")
        if sku in [15,23,24]:
            var bays: Dictionary=shop.get("backroom_bulk_bays")
            var bay: Dictionary=bays.get(sku,{})
            var furniture: Node3D=bay.get("model") as Node3D
            if furniture==null or not furniture.visible or int(furniture.get_meta("furniture_style",-1))!=variant:
                problems.append("Furniture reserve sample does not match stored appearance")
        if sku==25:
            var found: bool=false
            for cell in shop.get("backroom_slots"):
                if cell.visible and int(cell.get_meta("reserve_sku",-1))==sku:
                    var folded: Node3D=cell.get_node_or_null("ReserveTextile_25")
                    found=folded!=null and folded.visible and int(folded.get_meta("textile_display_variant",0))==variant
            if not found:
                problems.append("Visible reserve clothing does not match stored colorway")
        saved=shop.call("_build_save_payload")
        if not bool(shop.call("_apply_save_payload",saved)):
            problems.append("Reserve textile save rejected")
            continue
        shop.call("_recreate_shelf_views")
        if not bool(shop.call("_take_reserve_item",sku)) or int(shop.get("held_textile_variant"))!=variant:
            problems.append("Reserve pickup changed recorded colorway")
            continue
        shop.call("_stock_from_desk",sku)
        var shelf: Dictionary=shop.get("textile_stock_variants")
        if shelf.get(str(sku),[])!=[variant] or int(shop.get("held_textile_variant"))!=-1:
            problems.append("Shelf transfer did not preserve purchased appearance")
        if sku in [3,7,9,12,18,21]:
            var slot: int=int(shop.call("_product_shelf",sku))
            var visuals: Array=shop.get("product_visuals")
            var holder: Node3D=visuals[slot] as Node3D
            var matched: bool=false
            for child in holder.get_children():
                if int(child.get_meta("stock_sku",-1))==sku and int(child.get_meta("tech_style",-1))==variant:
                    matched=true
            if not matched:
                problems.append("Tech shelf finish lost appearance")
        if sku in [5,6,8,14,17]:
            var slot: int=int(shop.call("_product_shelf",sku))
            var visuals: Array=shop.get("product_visuals")
            var holder: Node3D=visuals[slot] as Node3D
            var matched: bool=false
            for child in holder.get_children():
                if int(child.get_meta("stock_sku",-1))==sku and int(child.get_meta("kitchen_style",-1))==variant:
                    matched=true
            if not matched:
                problems.append("Kitchen shelf finish differs from purchased appearance")
            if sku==17:
                var showroom: Dictionary=shop.get("furniture_showroom")
                var sample: Node3D=showroom[17]["visual"] as Node3D
                if not sample.visible or int(sample.get_meta("kitchen_style",-1))!=variant:
                    problems.append("Fridge showroom differs from shelf appearance")
        if sku==0:
            var slot: int=int(shop.call("_product_shelf",sku))
            var visuals: Array=shop.get("product_visuals")
            var holder: Node3D=visuals[slot] as Node3D
            var matched: bool=false
            for child in holder.get_children():
                if int(child.get_meta("stock_sku",-1))==sku and int(child.get_meta("radio_style",-1))==variant:
                    matched=true
            if not matched:
                problems.append("Radio shelf geometry does not match purchased appearance")
        if sku in [2,11]:
            var slot: int=int(shop.call("_product_shelf",sku))
            var visuals: Array=shop.get("product_visuals")
            var holder: Node3D=visuals[slot] as Node3D
            var matched: bool=false
            for child in holder.get_children():
                if int(child.get_meta("stock_sku",-1))==sku and int(child.get_meta("lamp_style",-1))==variant:
                    matched=true
            if not matched:
                problems.append("Lamp shelf geometry does not match purchased appearance")
        if sku==16:
            var slot: int=int(shop.call("_product_shelf",sku))
            var visuals: Array=shop.get("product_visuals")
            var holder: Node3D=visuals[slot] as Node3D
            var matched: bool=false
            for child in holder.get_children():
                if int(child.get_meta("stock_sku",-1))==sku and int(child.get_meta("luggage_style",-1))==variant:
                    matched=true
            if not matched:
                problems.append("Luggage shelf model differs from purchased style")
        if sku in [15,23,24]:
            var slot: int=int(shop.call("_product_shelf",sku))
            var visuals: Array=shop.get("product_visuals")
            var holder: Node3D=visuals[slot] as Node3D
            var matched: bool=false
            for child in holder.get_children():
                if int(child.get_meta("stock_sku",-1))==sku and int(child.get_meta("furniture_style",-1))==variant:
                    matched=true
            if not matched:
                problems.append("Furniture shelf appearance differs from paid stock")
            var showroom: Dictionary=shop.get("furniture_showroom")
            var sample: Node3D=showroom[sku]["visual"] as Node3D
            if not sample.visible or int(sample.get_meta("furniture_style",-1))!=variant:
                problems.append("Furniture showroom sample differs from first shelf appearance")
        if sku in [1,10]:
            var slot: int=int(shop.call("_product_shelf",sku))
            var visuals: Array=shop.get("product_visuals")
            var holder: Node3D=visuals[slot] as Node3D
            var matched: bool=false
            for child in holder.get_children():
                if int(child.get_meta("stock_sku",-1))==sku and int(child.get_meta("book_style",-1))==variant:
                    matched=true
            if not matched:
                problems.append("Book shelf model differs from paid stock")
        if sku in [4,13]:
            var slot: int=int(shop.call("_product_shelf",sku))
            var visuals: Array=shop.get("product_visuals")
            var holder: Node3D=visuals[slot] as Node3D
            var matched: bool=false
            for child in holder.get_children():
                if int(child.get_meta("stock_sku",-1))==sku and int(child.get_meta("ceramic_style",-1))==variant:
                    matched=true
            if not matched:
                problems.append("Ceramic shelf glaze differs from purchased appearance")
        if sku==19:
            var slot: int=int(shop.call("_product_shelf",sku))
            var visuals: Array=shop.get("product_visuals")
            var holder: Node3D=visuals[slot] as Node3D
            var matched: bool=false
            for child in holder.get_children():
                if int(child.get_meta("stock_sku",-1))==sku and int(child.get_meta("toy_style",-1))==variant:
                    matched=true
            if not matched:
                problems.append("Toy shelf appearance differs from paid stock")
        if sku==20:
            var slot: int=int(shop.call("_product_shelf",sku))
            var visuals: Array=shop.get("product_visuals")
            var holder: Node3D=visuals[slot] as Node3D
            var matched: bool=false
            for child in holder.get_children():
                if int(child.get_meta("stock_sku",-1))==sku and int(child.get_meta("lamp_style",-1))==variant:
                    matched=true
            var showroom: Dictionary=shop.get("furniture_showroom")
            var sample: Node3D=showroom[20]["visual"] as Node3D
            if not matched or not sample.visible or int(sample.get_meta("lamp_style",-1))!=variant:
                problems.append("Floor lamp shelf or showroom appearance mismatch")
        if int(shop.get("cash"))!=cash_after or int(shop.get("day_cost"))!=cost_after or rng.state!=state_after:
            problems.append("Textile transfer charged twice or rerolled appearance")
        if int((shop.get("backroom_stock") as Array)[sku])!=0 or int((shop.get("stock") as Array)[sku])!=1:
            problems.append("Textile transfer changed total inventory")
    shop.call("_new_game")
    print("TEXTILE TRANSFER QA: purchase, held save, reserve model, reserve save, pickup and shelf appearance")

# Confirm that all six radio styles are real, non-colliding merchandise
# geometry. The imported legacy radio remains variant zero.
func _check_tech_assortment(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    var previous: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    var total: int=0
    for sku in range(27):
        var count: int=int(shop.call("_appearance_variant_count",sku))
        total+=count
        if count<6:
            problems.append("Full catalogue appearance coverage missing")
    if total!=182:
        problems.append("Full catalogue appearance count differs from 182")
    for sku in [3,7,9,12,18,21]:
        var bounds:=AABB()
        var palette: Array[Color]=[]
        var model: Node3D=shop.call("_make_merchandise_appearance",holder,sku,Vector3.ZERO,1.0,0) as Node3D
        bounds=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
        for style in range(1,6):
            shop.call("_apply_tech_variant",model,sku,style)
            var after: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
            if bounds!=after or int(model.get_meta("tech_style",-1))!=style:
                problems.append("Tech model bounds or style changed")
            var found: int=0
            for node in model.find_children("*","MeshInstance3D",true,false):
                var mesh: MeshInstance3D=node as MeshInstance3D
                var finishes: Dictionary=mesh.get_meta("tech_variant_finishes",{})
                for surface in range(mesh.mesh.get_surface_count()):
                    var source: Material=mesh.mesh.surface_get_material(surface)
                    if source==null:
                        continue
                    var shell: bool=source.resource_name.to_lower()==("wood" if sku in [3,7] else "metaldark")
                    if shell:
                        found+=1
                        var finish: StandardMaterial3D=mesh.get_surface_override_material(surface) as StandardMaterial3D
                        if not finishes.has(surface) or finish==null or finish==source:
                            problems.append("Tech shell finish missing")
                        else:
                            if finish.albedo_color in palette:
                                problems.append("Tech shell palette repeated")
                            palette.append(finish.albedo_color)
                    elif finishes.has(surface):
                        problems.append("Tech finish leaked onto display or trim")
            if found!=1:
                problems.append("Unexpected tech shell surface count")
            shop.set("high_contrast",true)
            shop.call("_sync_tech_variant_finishes")
            for node in model.find_children("*","MeshInstance3D",true,false):
                var mesh: MeshInstance3D=node as MeshInstance3D
                for surface in mesh.get_meta("tech_variant_finishes",{}):
                    if mesh.get_surface_override_material(int(surface))!=null:
                        problems.append("Tech contrast fallback missing")
            shop.set("high_contrast",false)
            shop.call("_sync_tech_variant_finishes")
        shop.call("_apply_tech_variant",model,sku,0)
        for node in model.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D=node as MeshInstance3D
            if mesh.has_meta("tech_variant_finishes"):
                problems.append("Original tech style retained variant metadata")
            var originals: Dictionary=mesh.get_meta("product_surface_finishes",{})
            for surface in range(mesh.mesh.get_surface_count()):
                var source: Material=mesh.mesh.surface_get_material(surface)
                if source!=null and source.resource_name.to_lower()==("wood" if sku in [3,7] else "metaldark"):
                    if mesh.get_surface_override_material(surface)!=originals.get(surface,null):
                        problems.append("Original tech shell material not restored")
        shop.call("_new_game")
        var stock: Array=shop.get("stock")
        var reserve: Array=shop.get("backroom_stock")
        stock[sku]=2
        var key: String=str(sku)
        shop.call("_restore_textile_variants",{})
        if int(shop.call("_textile_variant_for_unit",sku,1))!=0:
            problems.append("Legacy tech shelf must preserve original style")
        shop.call("_restore_textile_variants",{key:[0,5]})
        if (shop.get("textile_stock_variants") as Dictionary).get(key,[])!=[0,5]:
            problems.append("Tech save appearance IDs rejected")
        shop.call("_restore_textile_variants",{key:[0,6]})
        if not (shop.get("textile_stock_variants") as Dictionary).is_empty():
            problems.append("Invalid tech appearance ID accepted")
        reserve[sku]=1
        shop.call("_restore_textile_transfer_variants",{},-1)
        reserve[sku]=0
        if int(shop.call("_take_textile_reserve_variant",sku))!=0:
            problems.append("Legacy tech reserve must preserve original style")
    shop.remove_child(holder)
    holder.queue_free()
    shop.set("high_contrast",previous)
    shop.call("_new_game")
    shop.call("_apply_accessibility")
    print("TECH QA: six SKUs, 182 catalogue profiles, original geometry and materials, legacy stock, contrast")

func _check_kitchen_assortment(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    var previous: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    for sku in [5,6,8,14,17]:
        if int(shop.call("_appearance_variant_count",sku))!=6:
            problems.append("Kitchen appearance count must be six")
        var bounds:=AABB()
        var palette: Array[Color]=[]
        for style in range(6):
            var model: Node3D=shop.call("_make_merchandise_appearance",holder,sku,Vector3.ZERO,1.0,style) as Node3D
            var after: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
            if style==0:
                bounds=after
            if bounds!=after or int(model.get_meta("kitchen_style",-1))!=style:
                problems.append("Kitchen variant changed bounds or lost style")
            var found: int=0
            var style_colors: Array[Color]=[]
            for node in model.find_children("*","MeshInstance3D",true,false):
                var mesh: MeshInstance3D=node as MeshInstance3D
                var finishes: Dictionary=mesh.get_meta("kitchen_variant_finishes",{})
                for surface in range(mesh.mesh.get_surface_count()):
                    var source: Material=mesh.mesh.surface_get_material(surface)
                    if source==null:
                        continue
                    var is_shell: bool=source.resource_name.to_lower()==("metallight" if sku==17 else "metalmedium")
                    if style>0 and is_shell:
                        found+=1
                        var finish: StandardMaterial3D=mesh.get_surface_override_material(surface) as StandardMaterial3D
                        if not finishes.has(surface) or finish==null or finish==source:
                            problems.append("Kitchen shell finish missing")
                        elif str(mesh.name).to_lower()!="blendertop":
                            if not finish.albedo_color in style_colors:
                                style_colors.append(finish.albedo_color)
                    elif finishes.has(surface):
                        problems.append("Kitchen finish leaked onto glass or trim")
            if style>0 and found!=(2 if sku in [8,14,17] else 1):
                problems.append("Unexpected kitchen finish surface count")
            if style>0:
                if style_colors.size()!=1 or style_colors[0] in palette:
                    problems.append("Kitchen body palette mismatch")
                else:
                    palette.append(style_colors[0])
        shop.set("high_contrast",true)
        shop.call("_sync_kitchen_variant_finishes")
        for node in holder.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D=node as MeshInstance3D
            for surface in mesh.get_meta("kitchen_variant_finishes",{}):
                if mesh.get_surface_override_material(int(surface))!=null:
                    problems.append("Kitchen contrast fallback missing")
        shop.set("high_contrast",false)
        shop.call("_sync_kitchen_variant_finishes")
        for child in holder.get_children():
            holder.remove_child(child)
            child.queue_free()
        shop.call("_new_game")
        var stock: Array=shop.get("stock")
        stock[sku]=2
        var key: String=str(sku)
        shop.call("_restore_textile_variants",{})
        if int(shop.call("_textile_variant_for_unit",sku,1))!=0:
            problems.append("Legacy kitchen stock must retain imported appearance")
        shop.call("_restore_textile_variants",{key:[0,5]})
        if (shop.get("textile_stock_variants") as Dictionary).get(key,[])!=[0,5]:
            problems.append("Kitchen save appearance IDs rejected")
        shop.call("_restore_textile_variants",{key:[0,6]})
        if not (shop.get("textile_stock_variants") as Dictionary).is_empty():
            problems.append("Invalid kitchen appearance ID accepted")
        var reserve: Array=shop.get("backroom_stock")
        reserve[sku]=1
        shop.call("_restore_textile_transfer_variants",{},-1)
        reserve[sku]=0
        if int(shop.call("_take_textile_reserve_variant",sku))!=0:
            problems.append("Legacy kitchen reserve must preserve original style")
        if sku==17:
            stock[sku]=1
            reserve[sku]=1
            shop.call("_restore_textile_variants",{key:[5]})
            shop.call("_restore_textile_transfer_variants",{key:[4]},-1)
            shop.call("_refresh_furniture_showroom",-1)
            shop.call("_refresh_bulk_lots")
            var showroom: Dictionary=shop.get("furniture_showroom")
            var bays: Dictionary=shop.get("backroom_bulk_bays")
            var show: Node3D=showroom[17]["visual"] as Node3D
            var pallet: Node3D=bays[17]["model"] as Node3D
            if int(show.get_meta("kitchen_style",-1))!=5 or int(pallet.get_meta("kitchen_style",-1))!=4:
                problems.append("Fridge display does not track FIFO")
            shop.call("_restore_textile_variants",{key:[0]})
            shop.call("_restore_textile_transfer_variants",{key:[0]},-1)
            shop.call("_refresh_furniture_showroom",-1)
            shop.call("_refresh_bulk_lots")
            for sample in [show,pallet]:
                if int(sample.get_meta("kitchen_style",-1))!=0:
                    problems.append("Fridge original style not restored")
                for node in sample.find_children("*","MeshInstance3D",true,false):
                    if node.has_meta("kitchen_variant_finishes"):
                        problems.append("Fridge original style retained variant finish")
    shop.remove_child(holder)
    holder.queue_free()
    shop.set("high_contrast",previous)
    shop.call("_new_game")
    shop.call("_apply_accessibility")
    print("KITCHEN QA: five SKUs, six profiles, unchanged geometry, selective finishes, legacy stock and contrast")

func _check_radio_assortment(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    var silhouettes: Array[Vector3]=[]
    var prior_contrast: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    for style in range(6):
        var model: Node3D=shop.call("_make_radio_variant",holder,Vector3.ZERO,1.0,style) as Node3D
        if model==null:
            problems.append("Radio profile missing")
            continue
        var bounds: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
        if bounds.size.x<=0.0 or bounds.size.y<=0.0 or bounds.size.z<=0.0:
            problems.append("Radio profile has empty geometry")
        if int(model.get_meta("radio_style",-1))!=style:
            problems.append("Radio profile metadata mismatch")
        if bool(shop.call("_stock_visual_has_collision",model)):
            problems.append("Radio merchandise contains unexpected collision")
        var size: Vector3=bounds.size.snapped(Vector3(0.001,0.001,0.001))
        if size in silhouettes:
            problems.append("Radio profiles repeat the same model dimensions")
        silhouettes.append(size)
        if style>0:
            var housing: Node3D=model.find_child("RadioHousing",true,false) as Node3D
            var speaker: Node3D=model.find_child("SpeakerGrille",true,false) as Node3D
            var knob: MeshInstance3D=model.find_child("TuningKnob",true,false) as MeshInstance3D
            if housing==null or speaker==null or knob==null:
                problems.append("Radio finish role geometry missing")
                continue
            var housing_mesh: MeshInstance3D=housing.get_child(0) as MeshInstance3D
            var speaker_mesh: MeshInstance3D=speaker.get_child(0) as MeshInstance3D
            var kind: int=0 if style==1 else (2 if style==4 else 1)
            for pair in [[housing_mesh,kind],[speaker_mesh,3],[knob,2]]:
                var mesh: MeshInstance3D=pair[0] as MeshInstance3D
                var finish: ShaderMaterial=mesh.material_override as ShaderMaterial
                if finish==null or int(finish.get_shader_parameter("finish_kind"))!=int(pair[1]):
                    problems.append("Radio finish role mismatch")
            var repeated: Node3D=shop.call("_make_radio_variant",holder,Vector3.ZERO,1.0,style) as Node3D
            var knob_mesh: CylinderMesh=knob.mesh as CylinderMesh
            var volume: MeshInstance3D=model.find_child("VolumeKnob",true,false) as MeshInstance3D
            var repeated_knob: MeshInstance3D=repeated.find_child("TuningKnob",true,false) as MeshInstance3D
            if knob_mesh==null or not is_equal_approx(knob_mesh.top_radius,knob_mesh.bottom_radius*0.84) or not is_equal_approx(knob_mesh.height,0.012) or knob_mesh.radial_segments!=16:
                problems.append("Radio tuning knob taper or geometry budget mismatch")
            if repeated_knob==null or repeated_knob.mesh!=knob.mesh:
                problems.append("Repeated radio tuning knob mesh not reused")
            if volume==null or not volume.mesh is CylinderMesh:
                problems.append("Radio volume knob geometry missing")
            else:
                var volume_mesh: CylinderMesh=volume.mesh as CylinderMesh
                if not is_equal_approx(volume_mesh.top_radius,volume_mesh.bottom_radius*0.84) or not is_equal_approx(volume_mesh.height,0.012):
                    problems.append("Radio volume knob taper mismatch")
            var repeated_housing: Node3D=repeated.find_child("RadioHousing",true,false) as Node3D
            var repeated_mesh: MeshInstance3D=repeated_housing.get_child(0) as MeshInstance3D
            if repeated_mesh.material_override!=housing_mesh.material_override:
                problems.append("Radio material cache not reused")
            if repeated_mesh.mesh!=housing_mesh.mesh:
                problems.append("Radio cabinet geometry cache not reused")
            var cabinet: ArrayMesh=housing_mesh.mesh as ArrayMesh
            var widths: Array[float]=[0.34,0.24,0.30,0.22,0.35]
            var heights: Array[float]=[0.16,0.21,0.18,0.24,0.145]
            var depths: Array[float]=[0.12,0.115,0.10,0.13,0.115]
            var expected_size:=Vector3(widths[style-1],heights[style-1],depths[style-1])
            if cabinet==null or not cabinet.get_aabb().size.is_equal_approx(expected_size):
                problems.append("Radio cabinet changed authored geometry envelope")
            elif cabinet.get_surface_count()!=1 or cabinet.surface_get_array_len(0)!=96:
                problems.append("Radio cabinet triangle budget mismatch")
            var repeated_speaker: Node3D=repeated.find_child("SpeakerGrille",true,false) as Node3D
            if repeated_speaker==null or (repeated_speaker.get_child(0) as MeshInstance3D).mesh!=speaker_mesh.mesh:
                problems.append("Radio speaker mesh not reused")
            holder.remove_child(repeated)
            repeated.queue_free()
    shop.set("high_contrast",true)
    shop.call("_sync_radio_finishes")
    for node in holder.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.has_meta("radio_finish_key") and not mesh.material_override is StandardMaterial3D:
            problems.append("Radio contrast fallback missing")
    shop.set("high_contrast",prior_contrast)
    shop.call("_sync_radio_finishes")
    shop.remove_child(holder)
    holder.queue_free()
    print("RADIO ASSORTMENT QA: six real silhouettes, metadata and visual-only geometry")

# Verify shared static primitives on actual authored products, not a mock.
# Count cache entries (including nested finish keys) independently of node
# lifetime. Repeated construction of an already warmed profile must not grow it.
func _frustum_cache_cardinality(shop: Node) -> Vector2i:
    var meshes: Dictionary=shop.get("merchandise_frustum_mesh_cache")
    var finishes: Dictionary=shop.get("merchandise_frustum_material_cache")
    var material_count: int=0
    for group in finishes.values():
        if group is Dictionary:
            material_count+=group.size()
    return Vector2i(meshes.size(),material_count)

func _check_shared_merchandise_frustums(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    var tested: int=0
    var unique_meshes: Dictionary={}
    var unique_materials: Dictionary={}
    for category in ["table","floor","luggage"]:
        for style in ([1,2,3,4,5] if category=="table" else ([6,7,8,9] if category=="floor" else [2,9])):
            var pair: Array[Node3D]=[]
            var warmed: Vector2i=Vector2i.ZERO
            for copy in range(2):
                var model: Node3D
                if category=="table":
                    model=shop.call("_make_lamp_variant",holder,2,Vector3.ZERO,1.0,style) as Node3D
                elif category=="floor":
                    model=shop.call("_build_modular_floor_lamp",holder,style) as Node3D
                else:
                    model=shop.call("_make_luggage_variant",holder,Vector3.ZERO,1.0,style) as Node3D
                pair.append(model)
                var counts: Vector2i=_frustum_cache_cardinality(shop)
                if copy==0:
                    warmed=counts
                elif counts!=warmed:
                    problems.append("Warm frustum profile increased cache cardinality")
            var cylinders_a: Array[MeshInstance3D]=[]
            var cylinders_b: Array[MeshInstance3D]=[]
            for node in pair[0].find_children("*","MeshInstance3D",true,false):
                if node.mesh is CylinderMesh:
                    cylinders_a.append(node as MeshInstance3D)
            for node in pair[1].find_children("*","MeshInstance3D",true,false):
                if node.mesh is CylinderMesh:
                    cylinders_b.append(node as MeshInstance3D)
            if cylinders_a.is_empty() or cylinders_a.size()!=cylinders_b.size():
                problems.append("Shared frustum audit found mismatched component count")
            else:
                for i in range(cylinders_a.size()):
                    var a: MeshInstance3D=cylinders_a[i]
                    var b: MeshInstance3D=cylinders_b[i]
                    tested+=1
                    if a==b or a.mesh!=b.mesh or a.material_override!=b.material_override:
                        problems.append("Repeated merchandise frustum did not reuse resources")
                    if a.material_override==null:
                        problems.append("Shared merchandise frustum missing finish")
                    else:
                        unique_materials[a.material_override.get_instance_id()]=true
                    unique_meshes[a.mesh.get_instance_id()]=true
                    if not a.transform.is_equal_approx(b.transform):
                        problems.append("Shared frustum changed instance transform")
                var first: MeshInstance3D=cylinders_a[0]
                var second: MeshInstance3D=cylinders_b[0]
                var old: Transform3D=second.transform
                first.position+=Vector3(0.001,0,0)
                if second.transform!=old:
                    problems.append("Shared frustum coupled instance transforms")
            for model in pair:
                holder.remove_child(model)
                model.queue_free()
    if tested==0:
        problems.append("Shared frustum audit tested no components")
    print("MERCHANDISE FRUSTUM QA: paired_components=",tested," unique_meshes=",unique_meshes.size()," unique_finishes=",unique_materials.size()," cache_cardinality=",_frustum_cache_cardinality(shop))
    shop.remove_child(holder)
    holder.queue_free()

func _check_lamp_assortment(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    for sku in [2,11]:
        var silhouettes: Array[Vector3]=[]
        for style in range(6):
            var model: Node3D=shop.call("_make_lamp_variant",holder,sku,Vector3.ZERO,1.0,style) as Node3D
            if model==null:
                problems.append("Lamp profile missing")
                continue
            var bounds: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
            if bounds.size.x<=0.0 or bounds.size.y<=0.0 or bounds.size.z<=0.0:
                problems.append("Lamp profile has empty geometry")
            if int(model.get_meta("lamp_style",-1))!=style:
                problems.append("Lamp style metadata mismatch")
            if bool(shop.call("_stock_visual_has_collision",model)):
                problems.append("Lamp merchandise contains unexpected collision")
            if not model.find_children("*","Light3D",true,false).is_empty():
                problems.append("Merchandise lamp unexpectedly emits light")
            if style>0:
                var size: Vector3=bounds.size.snapped(Vector3(0.001,0.001,0.001))
                if size in silhouettes:
                    problems.append("Lamp styles repeat the same dimensions")
                silhouettes.append(size)
                if model.find_children("LampShade","Node3D",true,false).is_empty():
                    problems.append("Lamp shade geometry missing")
    shop.remove_child(holder)
    holder.queue_free()
    print("LAMP ASSORTMENT QA: round and square profiles, shade geometry, no lights or collisions")

func _check_luggage_assortment(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    var silhouettes: Array[Vector3]=[]
    var prior_contrast: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    for style in range(10):
        var model: Node3D=shop.call("_make_luggage_variant",holder,Vector3.ZERO,1.0,style) as Node3D
        if model==null:
            problems.append("Luggage profile missing")
            continue
        var bounds: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
        if bounds.size.x<=0.0 or bounds.size.y<=0.0 or bounds.size.z<=0.0:
            problems.append("Luggage profile has empty geometry")
        if int(model.get_meta("luggage_style",-1))!=style:
            problems.append("Luggage profile metadata mismatch")
        if bool(shop.call("_stock_visual_has_collision",model)):
            problems.append("Luggage merchandise contains unexpected collision")
        if style>0:
            var size: Vector3=bounds.size.snapped(Vector3(0.001,0.001,0.001))
            if size in silhouettes:
                problems.append("Luggage profiles repeat dimensions")
            silhouettes.append(size)
            var wheels: int=model.find_children("LuggageWheel*","MeshInstance3D",true,false).size()
            var expected: int=0 if style==1 else (2 if style in [2,9] else 4)
            if wheels!=expected:
                problems.append("Luggage profile has incorrect wheel count")
            if model.find_children("WearMark*","Node3D",true,false).size()!=3:
                problems.append("Luggage wear accents missing")
            if model.find_children("CarryGrip","Node3D",true,false).is_empty():
                problems.append("Luggage grip geometry missing")
            var shell: Node3D=model.find_child("LuggageShell",true,false) as Node3D
            var shell_mesh: MeshInstance3D=shell.get_child(0) as MeshInstance3D if shell!=null else null
            if shell_mesh==null or not shell_mesh.material_override is ShaderMaterial:
                problems.append("Luggage shell finish missing")
            else:
                var finish: ShaderMaterial=shell_mesh.material_override as ShaderMaterial
                var kinds: Array[int]=[0,1,2,3,4,1,2,2,1]
                if int(finish.get_shader_parameter("finish_kind"))!=kinds[style-1]:
                    problems.append("Luggage material profile incorrect")
                var repeated: Node3D=shop.call("_make_luggage_variant",holder,Vector3.ZERO,1.0,style) as Node3D
                var repeated_shell: Node3D=repeated.find_child("LuggageShell",true,false) as Node3D
                var repeated_mesh: MeshInstance3D=repeated_shell.get_child(0) as MeshInstance3D
                if repeated_mesh.material_override!=finish:
                    problems.append("Luggage finish cache not reused")
                holder.remove_child(repeated)
                repeated.queue_free()
            var special: Dictionary={6:"BusinessFrontPanel",7:"CabinBadge",8:"ChildMuzzle",9:"DuffelRoundedTop"}
            if special.has(style) and model.find_child(str(special[style]),true,false)==null:
                problems.append("Extended luggage profile missing distinguishing geometry")
            var stitches: MeshInstance3D=model.find_child("LuggageStitches",true,false) as MeshInstance3D
            if style in [1,2]:
                if stitches==null or int(stitches.get_meta("stitch_count",0))!=24 or stitches.mesh.get_surface_count()!=1 or stitches.mesh.surface_get_array_len(0)!=144:
                    problems.append("Luggage stitch batch invalid")
            elif stitches!=null:
                problems.append("Hard case contains soft-case stitching")
    shop.set("high_contrast",true)
    shop.call("_sync_luggage_finishes")
    for node in holder.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.has_meta("luggage_finish_key") and not mesh.material_override is StandardMaterial3D:
            problems.append("Luggage contrast fallback missing")
        if mesh.has_meta("stitch_count") and mesh.visible:
            problems.append("Luggage stitch detail not suppressed in contrast mode")
    shop.set("high_contrast",prior_contrast)
    shop.call("_sync_luggage_finishes")
    shop.remove_child(holder)
    holder.queue_free()
    print("LUGGAGE ASSORTMENT QA: five new shapes, wheels, grip, wear and reserve persistence")

func _check_extended_luggage_save(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var stock: Array=shop.get("stock")
    var reserve: Array=shop.get("backroom_stock")
    stock[16]=2
    reserve[16]=2
    shop.set("carrying",16)
    shop.call("_restore_textile_variants",{"16":[6,9]})
    shop.call("_restore_textile_transfer_variants",{"16":[7,8]},9)
    if (shop.get("textile_stock_variants") as Dictionary).get("16",[])!=[6,9] or (shop.get("textile_reserve_variants") as Dictionary).get("16",[])!=[7,8] or int(shop.get("held_textile_variant"))!=9:
        problems.append("Extended luggage save IDs rejected")
    var selected: int=int(shop.call("_choose_textile_variant",16,[0,1,2,3,4],[5,6,7,8]))
    if selected!=9:
        problems.append("Extended luggage assortment selection excludes high ID")
    shop.call("_restore_textile_variants",{"16":[6,10]})
    if not (shop.get("textile_stock_variants") as Dictionary).is_empty():
        problems.append("Out-of-range luggage save accepted")
    shop.call("_restore_textile_transfer_variants",{"16":[7,10]},10)
    if not (shop.get("textile_reserve_variants") as Dictionary).is_empty() or int(shop.get("held_textile_variant"))!=-1:
        problems.append("Invalid high luggage transfer ID accepted")
    shop.call("_restore_textile_variants",{"16":[0,5]})
    if (shop.get("textile_stock_variants") as Dictionary).get("16",[])!=[0,5]:
        problems.append("Legacy luggage IDs changed")
    shop.call("_new_game")

# Compare the actual imported mesh against the reusable refined version.
func _check_furniture_geometry_refinement(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    for filename in ["expanded/sideTable","expanded/chairRounded"]:
        var model: Node3D=shop.call("_model",holder,filename,Vector3.ZERO,1.0) as Node3D
        var repeated: Node3D=shop.call("_model",holder,filename,Vector3.ZERO,1.0) as Node3D
        var before: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
        var original: MeshInstance3D=null
        for node in model.find_children("*","MeshInstance3D",true,false):
            if node.mesh is ArrayMesh:
                original=node as MeshInstance3D
                break
        if original==null:
            problems.append("Furniture geometry source missing: "+filename)
            continue
        var source: ArrayMesh=original.mesh as ArrayMesh
        shop.call("_apply_furniture_variant",model,1)
        shop.call("_apply_furniture_variant",repeated,4)
        var refined: ArrayMesh=original.mesh as ArrayMesh
        var same_mesh: bool=false
        for node in repeated.find_children("*","MeshInstance3D",true,false):
            if node.mesh==refined:
                same_mesh=true
        if refined==null or refined==source or not same_mesh:
            problems.append("Furniture refinement missing or geometry not reused: "+filename)
            continue
        if refined.get_aabb()!=source.get_aabb() or before!=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY):
            problems.append("Furniture refinement changed original fit: "+filename)
        if refined.get_surface_count()!=source.get_surface_count():
            problems.append("Furniture refinement changed surface count: "+filename)
            continue
        var moved: bool=false
        for surface in range(source.get_surface_count()):
            var old_arrays: Array=source.surface_get_arrays(surface)
            var new_arrays: Array=refined.surface_get_arrays(surface)
            var old_vertices: PackedVector3Array=old_arrays[Mesh.ARRAY_VERTEX]
            var new_vertices: PackedVector3Array=new_arrays[Mesh.ARRAY_VERTEX]
            if old_vertices.size()!=new_vertices.size() or old_arrays[Mesh.ARRAY_INDEX]!=new_arrays[Mesh.ARRAY_INDEX] or refined.surface_get_material(surface)!=source.surface_get_material(surface):
                problems.append("Furniture refinement changed topology or source material")
                continue
            for i in range(old_vertices.size()):
                if absf(old_vertices[i].y-new_vertices[i].y)>0.0001:
                    moved=true
                if not is_equal_approx(old_vertices[i].x,new_vertices[i].x) or not is_equal_approx(old_vertices[i].z,new_vertices[i].z):
                    problems.append("Furniture refinement changed horizontal envelope")
                    break
        if not moved:
            problems.append("Furniture refinement did not change authored geometry")
        shop.call("_apply_furniture_variant",model,5)
        if original.mesh!=refined:
            problems.append("Furniture finish change rebuilt shared geometry")
        shop.call("_apply_furniture_variant",model,0)
        if original.mesh!=source:
            problems.append("Original furniture source geometry not restored")
        if bool(shop.call("_stock_visual_has_collision",model)):
            problems.append("Furniture refinement introduced collision")
    shop.remove_child(holder)
    holder.queue_free()
    print("FURNITURE GEOMETRY QA: source topology, shared refinement, original restoration and fit")

func _check_furniture_assortment(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    # Read explicit authored model paths without depending on the catalogue UI.
    var models: Array[String]=["expanded/sideTable","expanded/coatRackStanding","expanded/chairRounded"]
    var prior_contrast: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    for filename in models:
        var model: Node3D=shop.call("_model",holder,filename,Vector3.ZERO,1.0) as Node3D
        var before: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
        for style in range(6):
            shop.call("_apply_furniture_variant",model,style)
            var after: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
            if before!=after:
                problems.append("Furniture finish changed model geometry")
            var wood_count: int=0
            for node in model.find_children("*","MeshInstance3D",true,false):
                var mesh: MeshInstance3D=node as MeshInstance3D
                for surface in range(mesh.mesh.get_surface_count()):
                    var original: Material=mesh.mesh.surface_get_material(surface)
                    var applied: Material=mesh.get_surface_override_material(surface)
                    if original!=null and original.resource_name.to_lower() in ["wood","wooddark"]:
                        wood_count+=1
                        if style==0 and applied!=null:
                            problems.append("Original furniture finish not restored")
                        if style>0:
                            if not applied is ShaderMaterial:
                                problems.append("Wood surface missing variant shader")
                            else:
                                var finish: ShaderMaterial=applied as ShaderMaterial
                                var wear: float=float(finish.get_shader_parameter("paint_wear"))
                                if (style>=4 and wear<=0.0) or (style<4 and not is_zero_approx(wear)):
                                    problems.append("Furniture paint wear applied to wrong profile")
                                if float(finish.get_shader_parameter("grain_frequency"))<=0.0:
                                    problems.append("Furniture grain frequency invalid")
                                var bounds: AABB=shop.call("_textile_surface_bounds",mesh.mesh,surface)
                                var center: Vector3=finish.get_shader_parameter("surface_center")
                                var extent: Vector3=finish.get_shader_parameter("half_extent")
                                if not center.is_equal_approx(bounds.get_center()) or not extent.is_equal_approx(bounds.size*0.5):
                                    problems.append("Furniture aging not aligned to original wood bounds")
                                var cached: Material=shop.call("_furniture_finish",style,bounds) as Material
                                if cached!=finish:
                                    problems.append("Furniture finish cache not reused")
                    elif applied!=null:
                        problems.append("Non-wood furniture surface changed")
            if wood_count==0:
                problems.append("No authored wood surface found")
        shop.set("high_contrast",true)
        shop.call("_sync_furniture_variant_finishes")
        for node in model.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D=node as MeshInstance3D
            for surface in mesh.get_meta("furniture_wood_surfaces",[]):
                if not mesh.get_surface_override_material(int(surface)) is StandardMaterial3D:
                    problems.append("Furniture contrast fallback missing")
        shop.set("high_contrast",false)
        shop.call("_sync_furniture_variant_finishes")
    shop.remove_child(holder)
    holder.queue_free()
    shop.set("high_contrast",prior_contrast)
    shop.call("_sync_furniture_variant_finishes")
    print("FURNITURE ASSORTMENT QA: wood-only grain, paint wear, surface bounds, cache and contrast fallback")

func _check_book_assortment(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    var previous: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    var titles: Array[String]=[]
    for sku in [1,10]:
        for style in range(6):
            var model: Node3D=shop.call("_make_book_variant",holder,sku,Vector3.ZERO,1.0,style) as Node3D
            if model==null:
                problems.append("Book model missing")
                continue
            var bounds: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
            if bounds.size.x<=0.0 or bounds.size.y<=0.0 or bounds.size.z<=0.0:
                problems.append("Book geometry empty")
            if int(model.get_meta("book_style",-1))!=style or int(model.get_meta("book_sku",-1))!=sku:
                problems.append("Book variant metadata mismatch")
            if bool(shop.call("_stock_visual_has_collision",model)):
                problems.append("Book merchandise has unexpected collision")
            if style>0:
                var units: Array[Node]=model.find_children("BookUnit_*","Node3D",true,false)
                if units.size()!=(3 if sku==1 else 4):
                    problems.append("Book collection volume count mismatch")
                for book in units:
                    if book.find_children("BookSpine","Node3D",true,false).is_empty() or book.find_children("CoverTitlePanel","Node3D",true,false).is_empty():
                        problems.append("Book collection missing cover or spine geometry")
                    var stacked: bool=style in [2,4]
                    if not is_equal_approx((book as Node3D).rotation.z,PI*0.5 if stacked else 0.0):
                        problems.append("Book collection orientation mismatch")
                    var title: Label3D=book.get_node_or_null("OriginalCoverTitle") as Label3D
                    if title==null or title.text.is_empty() or title.text!=str(book.get_meta("book_title","")) or title.text in titles:
                        problems.append("Book title missing, inconsistent or duplicated")
                    else:
                        titles.append(title.text)
                    for pair in [["PageBlock",0],["BookCover",1],["BookSpine",2],["ComicArtPanel" if sku==10 else "BookEmblem",3]]:
                        var part: Node3D=book.find_child(str(pair[0]),true,false) as Node3D
                        var mesh: MeshInstance3D=part.get_child(0) as MeshInstance3D if part!=null else null
                        var finish: ShaderMaterial=mesh.material_override as ShaderMaterial if mesh!=null else null
                        if finish==null or int(finish.get_shader_parameter("book_role"))!=int(pair[1]) or int(finish.get_shader_parameter("motif_id"))!=style:
                            problems.append("Book material role or motif mismatch")
                        else:
                            var cache: Dictionary=shop.get("book_finish_cache")
                            var key: String=str(mesh.get_meta("book_finish_key",""))
                            if not cache.has(key) or cache[key][0]!=finish:
                                problems.append("Book finish cache inconsistent")
                var repeated: Node3D=shop.call("_make_book_variant",holder,sku,Vector3.ZERO,1.0,style) as Node3D
                var first: Node3D=model.find_child("PageBlock",true,false) as Node3D
                var second: Node3D=repeated.find_child("PageBlock",true,false) as Node3D
                if first==null or second==null or (first.get_child(0) as MeshInstance3D).material_override!=(second.get_child(0) as MeshInstance3D).material_override:
                    problems.append("Book repeated model did not reuse page finish")
                if first==null or second==null or (first.get_child(0) as MeshInstance3D).mesh!=(second.get_child(0) as MeshInstance3D).mesh:
                    problems.append("Book repeated model did not reuse page mesh")
                holder.remove_child(repeated)
                repeated.queue_free()
    if titles.size()!=35:
        problems.append("Expected 35 distinct project book title configurations")
    shop.set("high_contrast",true)
    shop.call("_sync_book_finishes")
    for node in holder.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.has_meta("book_finish_key") and not mesh.material_override is StandardMaterial3D:
            problems.append("Book plain contrast fallback missing")
    shop.set("high_contrast",previous)
    shop.call("_sync_book_finishes")
    shop.remove_child(holder)
    holder.queue_free()
    print("BOOK ASSORTMENT QA: titles, motifs, page and binding materials, cache and contrast")

func _check_ceramic_assortment(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    var previous: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    for sku in [4,13]:
        var filename: String="pottedPlant" if sku==4 else "expanded/plantSmall2"
        var model: Node3D=shop.call("_model",holder,filename,Vector3.ZERO,1.0) as Node3D
        var before: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
        for style in range(6):
            shop.call("_apply_ceramic_variant",model,sku,style)
            var after: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
            if before!=after or int(model.get_meta("ceramic_style",-1))!=style:
                problems.append("Ceramic glaze changed bounds or has incorrect style")
            var pot_count: int=0
            for node in model.find_children("*","MeshInstance3D",true,false):
                var mesh: MeshInstance3D=node as MeshInstance3D
                for surface in range(mesh.mesh.get_surface_count()):
                    var original: Material=mesh.mesh.surface_get_material(surface)
                    var applied: Material=mesh.get_surface_override_material(surface)
                    if original!=null and original.resource_name.to_lower() in ["wood","wooddark"]:
                        pot_count+=1
                        if style>0:
                            if not applied is ShaderMaterial:
                                problems.append("Ceramic pot shader missing")
                            else:
                                var finish: ShaderMaterial=applied as ShaderMaterial
                                if int(finish.get_shader_parameter("pattern_id"))!=style:
                                    problems.append("Ceramic pattern parameter mismatch")
                                var expected_crackle: Array[float]=[0.06,0.18,0.035,0.0,0.10]
                                var expected_flecks: Array[float]=[0.025,0.015,0.0,0.12,0.045]
                                var expected_pooling: Array[float]=[0.065,0.085,0.025,0.055,0.070]
                                if not is_equal_approx(float(finish.get_shader_parameter("crackle_strength")),expected_crackle[style-1]) or not is_equal_approx(float(finish.get_shader_parameter("speckle_strength")),expected_flecks[style-1]) or not is_equal_approx(float(finish.get_shader_parameter("glaze_variation")),expected_pooling[style-1]):
                                    problems.append("Ceramic aging profile mismatch")
                                var glaze_bounds: AABB=mesh.get_meta("ceramic_bounds",AABB())
                                var center: Vector3=finish.get_shader_parameter("pot_center")
                                if not center.is_equal_approx(glaze_bounds.get_center()) or not is_equal_approx(float(finish.get_shader_parameter("pot_height")),maxf(glaze_bounds.size.y,0.001)):
                                    problems.append("Ceramic texture coordinates do not match pot bounds")
                                var cached: Material=shop.call("_ceramic_finish",sku,style,glaze_bounds) as Material
                                if cached!=finish:
                                    problems.append("Ceramic finish cache not reused")
                    elif applied!=null:
                        problems.append("Ceramic finish leaked onto foliage")
            if pot_count!=(2 if sku==4 else 1):
                problems.append("Unexpected ceramic surface count")
        shop.set("high_contrast",true)
        shop.call("_sync_ceramic_variant_finishes")
        for node in model.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D=node as MeshInstance3D
            for surface in mesh.get_meta("ceramic_surfaces",[]):
                if not mesh.get_surface_override_material(int(surface)) is StandardMaterial3D:
                    problems.append("Ceramic plain contrast material missing")
        shop.set("high_contrast",false)
        shop.call("_sync_ceramic_variant_finishes")
    shop.remove_child(holder)
    holder.queue_free()
    shop.set("high_contrast",previous)
    shop.call("_sync_ceramic_variant_finishes")
    print("CERAMIC ASSORTMENT QA: pot-only crackle, pooling, flecks, patterns, bounds and contrast")

func _check_extended_ceramic_geometry(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    var previous: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    for sku in [4,13]:
        if int(shop.call("_appearance_variant_count",sku))!=10:
            problems.append("Ceramic appearance count must be ten")
        var filename: String="pottedPlant" if sku==4 else "expanded/plantSmall2"
        var model: Node3D=shop.call("_model",holder,filename,Vector3.ZERO,1.0) as Node3D
        shop.call("_apply_ceramic_variant",model,sku,0)
        var repeated: Node3D=shop.call("_model",holder,filename,Vector3.ZERO,1.0) as Node3D
        var seen: Array[Mesh]=[]
        for style in range(6,10):
            shop.call("_apply_ceramic_variant",model,sku,style)
            shop.call("_apply_ceramic_variant",repeated,sku,style)
            if int(model.get_meta("ceramic_style",-1))!=style:
                problems.append("Extended ceramic ID lost")
            var changed: bool=false
            for node in model.find_children("*","MeshInstance3D",true,false):
                var mesh: MeshInstance3D=node as MeshInstance3D
                if not mesh.has_meta("ceramic_source_mesh"):
                    continue
                var source: ArrayMesh=mesh.get_meta("ceramic_source_mesh") as ArrayMesh
                var bounds: AABB=mesh.get_meta("ceramic_bounds")
                var surfaces: Array=mesh.get_meta("ceramic_surfaces")
                if source==mesh.mesh or mesh.mesh in seen:
                    problems.append("Ceramic silhouettes must use distinct geometry")
                seen.append(mesh.mesh)
                var shared: bool=false
                for other in repeated.find_children("*","MeshInstance3D",true,false):
                    if other.mesh==mesh.mesh:
                        shared=true
                var profiles: Dictionary=shop.get("ceramic_surface_profile_cache")
                if not shared or not profiles.has(source):
                    problems.append("Ceramic source profile or cross-instance geometry reuse missing")
                elif profiles[source]["bounds"]!=bounds or profiles[source]["surfaces"]!=surfaces:
                    problems.append("Ceramic cached source profile mismatch")
                if source.get_surface_count()!=mesh.mesh.get_surface_count():
                    problems.append("Ceramic surface count changed")
                    continue
                for surface in range(source.get_surface_count()):
                    var old_arrays: Array=source.surface_get_arrays(surface)
                    var new_arrays: Array=mesh.mesh.surface_get_arrays(surface)
                    var old_vertices: PackedVector3Array=old_arrays[Mesh.ARRAY_VERTEX]
                    var new_vertices: PackedVector3Array=new_arrays[Mesh.ARRAY_VERTEX]
                    if old_vertices.size()!=new_vertices.size() or old_arrays[Mesh.ARRAY_INDEX]!=new_arrays[Mesh.ARRAY_INDEX]:
                        problems.append("Ceramic sculpt changed topology")
                        continue
                    if source.surface_get_material(surface)!=mesh.mesh.surface_get_material(surface) or source.surface_get_name(surface)!=mesh.mesh.surface_get_name(surface):
                        problems.append("Ceramic sculpt changed source surface identity")
                    if not surface in surfaces:
                        if old_vertices!=new_vertices:
                            problems.append("Ceramic sculpt changed foliage")
                        continue
                    var indices: PackedInt32Array=old_arrays[Mesh.ARRAY_INDEX] if old_arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
                    for j in range(old_vertices.size()):
                        if not indices.is_empty() and not j in indices:
                            continue
                        var a: Vector3=old_vertices[j]
                        var b: Vector3=new_vertices[j]
                        if not a.is_equal_approx(b):
                            changed=true
                        if not is_equal_approx(a.y,b.y) or (a.y>=bounds.position.y+bounds.size.y*0.85 and a!=b):
                            problems.append("Ceramic sculpt changed rim or height")
                        var center: Vector3=bounds.get_center()
                        if absf(b.x-center.x)>absf(a.x-center.x)+0.000001 or absf(b.z-center.z)>absf(a.z-center.z)+0.000001:
                            problems.append("Ceramic refinement exceeded original radial envelope")
                    var finish: ShaderMaterial=mesh.get_surface_override_material(surface) as ShaderMaterial
                    if finish==null or int(finish.get_shader_parameter("pattern_id"))!=1+posmod(style-1,5):
                        problems.append("Extended ceramic finish missing")
                var cached: Mesh=mesh.mesh
                shop.call("_apply_ceramic_variant",model,sku,style)
                if mesh.mesh!=cached:
                    problems.append("Ceramic geometry cache not reused")
            if not changed:
                problems.append("Extended ceramic style did not move any used vertices")
        shop.set("high_contrast",true)
        shop.call("_sync_ceramic_variant_finishes")
        for node in model.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D=node as MeshInstance3D
            for surface in mesh.get_meta("ceramic_surfaces",[]):
                if not mesh.get_surface_override_material(int(surface)) is StandardMaterial3D:
                    problems.append("Extended ceramic contrast fallback missing")
        shop.set("high_contrast",false)
        shop.call("_apply_ceramic_variant",model,sku,0)
        for node in model.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D=node as MeshInstance3D
            if mesh.has_meta("ceramic_source_mesh") and mesh.mesh!=mesh.get_meta("ceramic_source_mesh"):
                problems.append("Legacy ceramic geometry not restored")
        shop.call("_new_game")
        var stock: Array=shop.get("stock")
        var reserve: Array=shop.get("backroom_stock")
        stock[sku]=2
        reserve[sku]=2
        shop.set("carrying",sku)
        var key: String=str(sku)
        shop.call("_restore_textile_variants",{key:[6,9]})
        shop.call("_restore_textile_transfer_variants",{key:[7,8]},9)
        if (shop.get("textile_stock_variants") as Dictionary).get(key,[])!=[6,9] or (shop.get("textile_reserve_variants") as Dictionary).get(key,[])!=[7,8] or int(shop.get("held_textile_variant"))!=9:
            problems.append("Extended ceramic IDs rejected")
        if int(shop.call("_choose_textile_variant",sku,[0,1,2,3,4],[5,6,7,8]))!=9:
            problems.append("Ceramic selection excludes high ID")
        shop.call("_restore_textile_variants",{key:[0,10]})
        if not (shop.get("textile_stock_variants") as Dictionary).is_empty():
            problems.append("Invalid ceramic save ID accepted")
    shop.remove_child(holder)
    holder.queue_free()
    shop.set("high_contrast",previous)
    shop.call("_new_game")
    shop.call("_sync_ceramic_variant_finishes")
    print("EXTENDED CERAMIC QA: cached silhouettes, original foliage/rim, glaze, contrast, high IDs")

func _check_toy_assortment(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    var previous: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    var sizes: Array[Vector3]=[]
    var shared: Mesh=null
    if int(shop.call("_appearance_variant_count",19))!=10:
        problems.append("Toy appearance count must include ten profiles")
    for style in range(10):
        var model: Node3D=shop.call("_make_toy_variant",holder,Vector3.ZERO,1.0,style) as Node3D
        if model==null:
            problems.append("Toy model missing")
            continue
        var bounds: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
        if bounds.size.x<=0.0 or bounds.size.y<=0.0 or bounds.size.z<=0.0 or int(model.get_meta("toy_style",-1))!=style:
            problems.append("Toy geometry or style invalid")
        if bool(shop.call("_stock_visual_has_collision",model)):
            problems.append("Toy merchandise has unexpected collision")
        if style>0:
            var size: Vector3=bounds.size.snapped(Vector3(0.001,0.001,0.001))
            if size in sizes:
                problems.append("Toy profiles repeat proportions")
            sizes.append(size)
            for label in ["Torso","Head","Ear_L","Ear_R","Arm_L","Arm_R","Foot_L","Foot_R","BellyPatch"]:
                if model.find_children(label,"MeshInstance3D",true,false).is_empty():
                    problems.append("Toy body component missing: "+label)
            for node in model.find_children("*","MeshInstance3D",true,false):
                var part: MeshInstance3D=node as MeshInstance3D
                if shared==null:
                    shared=part.mesh
                elif part.mesh!=shared:
                    problems.append("Procedural toy failed to share geometry resource")
                var label: String=str(part.name)
                var kind: int=0
                if label.begins_with("Eye_"):
                    kind=4
                elif label=="Nose":
                    kind=-1
                elif label=="RepairPatch":
                    kind=3
                elif label.begins_with("Bow"):
                    kind=2
                elif label=="BellyPatch" or label=="Muzzle" or label.begins_with("InnerEar_") or label.begins_with("PawPatch_"):
                    kind=1
                if int(part.get_meta("toy_finish_kind",-2))!=kind:
                    problems.append("Toy finish role mismatch")
                if kind<0:
                    if not part.material_override is StandardMaterial3D:
                        problems.append("Toy nose material missing")
                else:
                    var finish: ShaderMaterial=part.material_override as ShaderMaterial
                    if finish==null or int(finish.get_shader_parameter("fabric_kind"))!=kind:
                        problems.append("Toy fabric finish mismatch")
                var cache: Dictionary=shop.get("toy_material_cache")
                var key: String=str(part.get_meta("toy_finish_key",""))
                if not cache.has(key) or cache[key][0]!=part.material_override:
                    problems.append("Toy material cache inconsistent")
            if style in [5,7] and model.find_children("RepairPatch","MeshInstance3D",true,false).is_empty():
                problems.append("Vintage toy repair patch missing")
    var broad: Node3D=holder.get_child(6) as Node3D
    var long_limb: Node3D=holder.get_child(7) as Node3D
    var seated: Node3D=holder.get_child(8) as Node3D
    var wide_ear: Node3D=holder.get_child(9) as Node3D
    if broad.find_children("Torso","MeshInstance3D",true,false)[0].scale.x<=holder.get_child(1).find_children("Torso","MeshInstance3D",true,false)[0].scale.x:
        problems.append("Broad bear lacks wider torso")
    if long_limb.find_children("Arm_L","MeshInstance3D",true,false)[0].scale.y<=holder.get_child(2).find_children("Arm_L","MeshInstance3D",true,false)[0].scale.y:
        problems.append("Long-limbed bear lacks elongated arms")
    if seated.find_children("Foot_L","MeshInstance3D",true,false)[0].scale.z<=holder.get_child(3).find_children("Foot_L","MeshInstance3D",true,false)[0].scale.z:
        problems.append("Seated bear lacks extended feet")
    if wide_ear.find_children("BowKnot","MeshInstance3D",true,false).is_empty():
        problems.append("New bow bear missing accessory")
    shop.set("high_contrast",true)
    shop.call("_sync_toy_finishes")
    for node in holder.find_children("*","MeshInstance3D",true,false):
        var part: MeshInstance3D=node as MeshInstance3D
        if part.has_meta("toy_finish_key") and not part.material_override is StandardMaterial3D:
            problems.append("Toy plain contrast fallback missing")
    shop.set("high_contrast",previous)
    shop.call("_sync_toy_finishes")
    shop.remove_child(holder)
    holder.queue_free()
    shop.call("_new_game")
    var stock: Array=shop.get("stock")
    var reserve: Array=shop.get("backroom_stock")
    stock[19]=2
    reserve[19]=2
    shop.set("carrying",19)
    shop.call("_restore_textile_variants",{"19":[6,9]})
    shop.call("_restore_textile_transfer_variants",{"19":[7,8]},9)
    if (shop.get("textile_stock_variants") as Dictionary).get("19",[])!=[6,9] or (shop.get("textile_reserve_variants") as Dictionary).get("19",[])!=[7,8] or int(shop.get("held_textile_variant"))!=9:
        problems.append("High toy appearance IDs rejected")
    if int(shop.call("_choose_textile_variant",19,[0,1,2,3,4],[5,6,7,8]))!=9:
        problems.append("Toy selection excludes high ID")
    shop.call("_restore_textile_variants",{"19":[0,10]})
    if not (shop.get("textile_stock_variants") as Dictionary).is_empty():
        problems.append("Invalid toy save ID accepted")
    shop.call("_restore_textile_variants",{"19":[0,5]})
    if (shop.get("textile_stock_variants") as Dictionary).get("19",[])!=[0,5]:
        problems.append("Legacy toy save IDs rejected")
    shop.call("_new_game")
    print("TOY ASSORTMENT QA: ten profiles, shared mesh, geometry and finishes, legacy and high save IDs, contrast")

func _check_floor_lamp_assortment(shop: Node, problems: Array[String]) -> void:
    var holder:=Node3D.new()
    shop.add_child(holder)
    var previous: bool=bool(shop.get("high_contrast"))
    shop.set("high_contrast",false)
    var model: Node3D=shop.call("_model",holder,"expanded/lampRoundFloor",Vector3.ZERO,1.0) as Node3D
    var before: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
    for style in range(6):
        shop.call("_apply_floor_lamp_variant",model,style)
        var after: AABB=shop.call("_preview_mesh_bounds",model,Transform3D.IDENTITY)
        if before!=after or int(model.get_meta("lamp_style",-1))!=style:
            problems.append("Floor lamp geometry or metadata changed incorrectly")
        var shade_count: int=0
        var metal_count: int=0
        for node in model.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D=node as MeshInstance3D
            var surfaces: Dictionary=mesh.get_meta("floor_lamp_surfaces",{})
            for surface in surfaces:
                var applied: Material=mesh.get_surface_override_material(int(surface))
                if surfaces[surface]=="lamp":
                    shade_count+=1
                    if style>0 and not applied is ShaderMaterial:
                        problems.append("Floor lamp cloth shader missing")
                else:
                    metal_count+=1
                    if style>0 and not applied is StandardMaterial3D:
                        problems.append("Floor lamp metal finish missing")
                if style==0 and applied!=null:
                    problems.append("Floor lamp original finish not restored")
        if shade_count!=1 or metal_count!=1:
            problems.append("Unexpected floor lamp surface roles")
    var expected: Dictionary={6:"FloorRoundBase",7:"FloorCeramicBody",8:"FloorTripodFoot",9:"FloorArcSegment"}
    for style in range(6,10):
        shop.call("_apply_floor_lamp_variant",model,style)
        var modular: Node3D=model.get_node_or_null("FloorLampModular") as Node3D
        if modular==null:
            problems.append("Extended floor lamp model missing")
            continue
        if int(model.get_meta("lamp_style",-1))!=style or int(model.get_meta("textile_display_variant",-1))!=style:
            problems.append("Extended floor lamp appearance ID changed")
        if modular.find_child(str(expected[style]),true,false)==null or modular.find_child("LampShade",true,false)==null:
            problems.append("Extended floor lamp distinctive geometry missing")
        var fitted: AABB=shop.call("_preview_mesh_bounds",modular,modular.transform)
        if not before.grow(0.001).encloses(fitted) or not is_equal_approx(fitted.position.y,before.position.y):
            problems.append("Extended floor lamp exceeds original collision envelope")
        if not modular.find_children("*","Light3D",true,false).is_empty() or bool(shop.call("_stock_visual_has_collision",modular)):
            problems.append("Extended floor lamp introduced light or physics")
        for child in model.get_children():
            if child is Node3D and child!=modular and (child as Node3D).visible:
                problems.append("Original floor lamp visible behind modular model")
        shop.set("high_contrast",true)
        shop.call("_sync_merchandise_lamp_finishes")
        for node in modular.find_children("*","MeshInstance3D",true,false):
            var mesh: MeshInstance3D=node as MeshInstance3D
            if mesh.has_meta("merchandise_lamp_tint") and not mesh.material_override is StandardMaterial3D:
                problems.append("Modular shade contrast fallback missing")
        shop.set("high_contrast",false)
        shop.call("_sync_merchandise_lamp_finishes")
    shop.call("_apply_floor_lamp_variant",model,5)
    if model.get_node_or_null("FloorLampModular")!=null:
        problems.append("Modular lamp not removed on legacy style restoration")
    for child in model.get_children():
        if child is Node3D and not (child as Node3D).visible:
            problems.append("Original lamp not restored")
    var table: Node3D=shop.call("_make_lamp_variant",holder,2,Vector3.ZERO,1.0,2) as Node3D
    var table_shade: Node3D=table.find_child("LampShade",true,false) as Node3D
    if not table_shade is MeshInstance3D or not (table_shade as MeshInstance3D).material_override is ShaderMaterial:
        problems.append("Table lamp cloth finish missing")
    shop.set("high_contrast",true)
    shop.call("_sync_merchandise_lamp_finishes")
    for node in holder.find_children("*","MeshInstance3D",true,false):
        var mesh: MeshInstance3D=node as MeshInstance3D
        if mesh.has_meta("floor_lamp_surfaces"):
            for surface in mesh.get_meta("floor_lamp_surfaces"):
                if not mesh.get_surface_override_material(int(surface)) is StandardMaterial3D:
                    problems.append("Floor lamp plain contrast fallback missing")
        elif mesh.has_meta("merchandise_lamp_tint") and not mesh.material_override is StandardMaterial3D:
            problems.append("Table lamp plain contrast fallback missing")
    shop.remove_child(holder)
    holder.queue_free()
    shop.set("high_contrast",previous)
    shop.call("_sync_merchandise_lamp_finishes")
    shop.call("_new_game")
    var stock: Array=shop.get("stock")
    var reserve: Array=shop.get("backroom_stock")
    stock[20]=2
    reserve[20]=2
    shop.set("carrying",20)
    shop.call("_restore_textile_variants",{"20":[6,9]})
    shop.call("_restore_textile_transfer_variants",{"20":[7,8]},9)
    if (shop.get("textile_stock_variants") as Dictionary).get("20",[])!=[6,9] or (shop.get("textile_reserve_variants") as Dictionary).get("20",[])!=[7,8] or int(shop.get("held_textile_variant"))!=9:
        problems.append("Modular floor lamp save IDs rejected")
    if int(shop.call("_choose_textile_variant",20,[0,1,2,3,4],[5,6,7,8]))!=9:
        problems.append("Modular floor lamp selection excludes high ID")
    shop.call("_refresh_furniture_showroom",-1)
    shop.call("_refresh_bulk_lots")
    var showroom: Dictionary=shop.get("furniture_showroom")
    var bays: Dictionary=shop.get("backroom_bulk_bays")
    var sample: Node3D=showroom[20]["visual"] as Node3D
    var pallet: Node3D=bays[20]["model"] as Node3D
    if not sample.visible or int(sample.get_meta("lamp_style",-1))!=6 or sample.get_node_or_null("FloorLampModular")==null:
        problems.append("Modular showroom sample mismatch")
    if not pallet.visible or int(pallet.get_meta("lamp_style",-1))!=7 or pallet.get_node_or_null("FloorLampModular")==null:
        problems.append("Modular reserve pallet mismatch")
    shop.call("_restore_textile_variants",{"20":[6,10]})
    if not (shop.get("textile_stock_variants") as Dictionary).is_empty():
        problems.append("Invalid floor lamp save ID accepted")
    shop.call("_new_game")
    print("FLOOR LAMP QA: six legacy finishes, four modular silhouettes, envelope and contrast")

func _check_saved_textile_arrivals(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var rng: RandomNumberGenerator=shop.get("textile_variant_rng")
    rng.seed=24680
    var stock: Array=shop.get("stock")
    var holders: Array=shop.get("product_visuals")
    for sku in [22,25,26]:
        var slot: int=int(shop.call("_product_shelf",sku))
        var holder: Node3D=holders[slot]
        for other in range(stock.size()):
            if int(shop.call("_product_shelf",other))==slot:
                stock[other]=0
        # Real shelf placement, then actual supplier bundle and reserve refill.
        shop.set("carrying",sku)
        shop.call("_stock_from_desk",sku)
        var key: String=str(sku)
        var ledger: Dictionary=shop.get("textile_stock_variants")
        var first: Array=ledger.get(key,[]).duplicate()
        if stock[sku]!=1 or first.size()!=1:
            problems.append("Paid placement failed to record one textile appearance")
            continue
        shop.set("total_sales",12)
        shop.set("cash",1000)
        var supply: Array=shop.get("supplier_remaining")
        supply[sku]=3
        shop.call("_buy_bulk",sku)
        var sequence: Array=ledger.get(key,[]).duplicate()
        if stock[sku]!=4 or sequence.size()!=4 or sequence[0]!=first[0]:
            problems.append("Bulk arrival must preserve existing textile and add three variants")
            continue
        var reserve: Array=shop.get("backroom_stock")
        reserve[sku]=1
        if not bool(shop.call("_refill_from_backroom",sku)):
            problems.append("Textile reserve refill failed")
            continue
        sequence=ledger.get(key,[]).duplicate()
        if sequence.size()!=5 or stock[sku]!=5 or reserve[sku]!=0:
            problems.append("Textile refill must add one appearance and consume reserve")
            continue
        var unique: Dictionary={}
        var ids: Array[int]=[]
        for unit in range(sequence.size()):
            unique[sequence[unit]]=true
            var visual: Node3D=holder.get_child(unit)
            ids.append(visual.get_instance_id())
            if int(visual.get_meta("textile_display_variant",-1))!=int(sequence[unit]):
                problems.append("Shelf appearance differs from recorded arrival")
        if unique.size()!=5:
            problems.append("Textile arrival repeated an occupied colorway")
        var before: Dictionary=shop.call("_build_save_payload")
        var state_before: int=rng.state
        shop.call("_refresh_shelf",sku)
        if before!=shop.call("_build_save_payload") or rng.state!=state_before:
            problems.append("Refresh must not reroll appearance or alter save")
        for unit in range(sequence.size()):
            if holder.get_child(unit).get_instance_id()!=ids[unit]:
                problems.append("Refresh recreated recorded textile")
        # Simulate inventory decrement at the existing sale boundary.
        stock[sku]-=1
        shop.call("_record_textile_sale",sku)
        shop.call("_refresh_shelf",sku)
        sequence.resize(4)
        if ledger.get(key,[])!=sequence or holder.get_child_count()!=4:
            problems.append("Sale must trim only the removed visual record")
        var saved: Dictionary=shop.call("_build_save_payload")
        if not bool(shop.call("_apply_save_payload",saved)):
            problems.append("Saved textile sequence could not load")
        else:
            shop.call("_recreate_shelf_views")
            ledger=shop.get("textile_stock_variants")
            if ledger.get(key,[])!=sequence:
                problems.append("Reload changed the recorded textile sequence")
            for unit in range(holder.get_child_count()):
                if int(holder.get_child(unit).get_meta("textile_display_variant",-1))!=int(sequence[unit]):
                    problems.append("Reloaded shelf variant differs from recorded appearance")
        # Legacy/malformed optional data must not reject valid commerce.
        var legacy: Dictionary=saved.duplicate(true)
        legacy.erase("textile_stock_variants")
        if not bool(shop.call("_apply_save_payload",legacy)):
            problems.append("Legacy save without textile metadata rejected")
        else:
            shop.call("_recreate_shelf_views")
            for unit in range(holder.get_child_count()):
                if int(holder.get_child(unit).get_meta("textile_display_variant",-1))!=unit:
                    problems.append("Legacy textile fallback must retain ordinal appearance")
        var invalid: Dictionary=saved.duplicate(true)
        invalid["textile_stock_variants"]={key:[1,1,2,9]}
        if not bool(shop.call("_apply_save_payload",invalid)) or not (shop.get("textile_stock_variants") as Dictionary).is_empty():
            problems.append("Malformed textile metadata must not invalidate commerce")
        shop.call("_recreate_shelf_views")
        stock=shop.get("stock")
    shop.call("_new_game")
    print("SAVED TEXTILE ARRIVAL QA: paid placement, bulk purchase, reserve refill, unique appearances, sale boundary, reload and legacy fallback")

func _check_textile_assortment(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var old_contrast: bool=bool(shop.get("high_contrast"))
    var stock: Array=shop.get("stock")
    var holders: Array=shop.get("product_visuals")
    var samples: Array=shop.get("clothing_rack_samples")
    var mannequin: MeshInstance3D=shop.get("mannequin_surface")
    for i in range(samples.size()):
        if int(samples[i].get_meta("textile_display_variant",0))!=i+1:
            problems.append("Hanging garment assortment missing")
    if mannequin==null or int(mannequin.get_meta("textile_display_variant",0))!=4:
        problems.append("Mannequin outfit needs separate colorway")
    for sku in [22,25,26]:
        var slot: int=int(shop.call("_product_shelf",sku))
        for other in range(stock.size()):
            if int(shop.call("_product_shelf",other))==slot:
                stock[other]=0
        stock[sku]=6
        shop.set("high_contrast",false)
        shop.call("_refresh_shelf",sku)
        shop.call("_sync_display_textiles")
        shop.call("_sync_vintage_cloth_materials")
        var holder: Node3D=holders[slot]
        var ids: Array[int]=[]
        var colors: Array[Color]=[]
        var before: Dictionary=shop.call("_build_save_payload")
        for unit in range(holder.get_child_count()):
            var visual: Node3D=holder.get_child(unit)
            ids.append(visual.get_instance_id())
            if int(visual.get_meta("textile_display_variant",0))!=unit:
                problems.append("Textile assortment ordinal mismatch")
            if sku==22:
                var cushion: Node3D=visual.get_child(0) as Node3D
                if int(visual.get_meta("cushion_display_style",-1))!=unit or cushion==null:
                    problems.append("Cushion display style missing")
                elif unit>0 and is_zero_approx(cushion.rotation.z):
                    problems.append("Alternate cushion should have a distinct display tilt")
            if sku==26:
                var rolled: bool=bool(visual.get_meta("rolled_rug_display",false))
                if rolled!=(unit%2==1):
                    problems.append("Rug shelf must alternate flat and rolled geometry")
                elif rolled:
                    var roll: MeshInstance3D=visual.get_child(0) as MeshInstance3D
                    if roll==null or roll.mesh!=shop.get("rolled_rug_mesh") or not roll.mesh is CylinderMesh:
                        problems.append("Rolled rug must reuse the actual shared cylinder geometry")
                    else:
                        var finish: ShaderMaterial=roll.get_surface_override_material(0) as ShaderMaterial
                        if finish==null or int(finish.get_shader_parameter("textile_profile"))!=3:
                            problems.append("Rolled rug must use the layered end textile profile")
            if sku in [22,26]:
                var local_bounds: AABB=shop.call("_fixture_stock_bounds",visual)
                var fitted: AABB=visual.transform*local_bounds
                if not is_equal_approx(fitted.position.y,float(visual.get_meta("fixture_support_y"))) or fitted.size.x>0.53001 or fitted.size.z>0.84001:
                    problems.append("Textile geometry must remain fitted to its original support cell")
            var meshes: Array[Node]=visual.find_children("*","MeshInstance3D",true,false)
            if meshes.is_empty():
                problems.append("Textile variant has no mesh")
                continue
            var mesh: MeshInstance3D=meshes[0]
            var material: ShaderMaterial=(mesh.material_override if sku==25 else mesh.get_surface_override_material(0)) as ShaderMaterial
            if material==null:
                problems.append("Textile variant material missing")
                continue
            if unit>0:
                var tint: Color=material.get_shader_parameter("cloth_color" if sku==25 else "variant_color")
                if tint in colors:
                    problems.append("Textile assortment repeated a curated colorway")
                colors.append(tint)
        if holder.get_child_count()!=6 or colors.size()!=5:
            problems.append("Textile assortment must retain six merchandise units and five alternate colors")
        for contrast in [true,false]:
            shop.set("high_contrast",contrast)
            shop.call("_sync_display_textiles")
            shop.call("_sync_vintage_cloth_materials")
            shop.call("_refresh_shelf",sku)
            for unit in range(holder.get_child_count()):
                var visual: Node3D=holder.get_child(unit)
                if visual.get_instance_id()!=ids[unit] or int(visual.get_meta("textile_display_variant",0))!=unit:
                    problems.append("Textile assortment changed during refresh")
        if before!=shop.call("_build_save_payload"):
            problems.append("Textile assortment changed commerce save")
        stock[sku]=0
        shop.call("_refresh_shelf",sku)
        stock[sku]=6
        shop.call("_refresh_shelf",sku)
        for unit in range(holder.get_child_count()):
            if int(holder.get_child(unit).get_meta("textile_display_variant",0))!=unit:
                problems.append("Textile assortment failed deterministic reconstruction")
    shop.set("high_contrast",old_contrast)
    shop.call("_new_game")
    shop.call("_sync_display_textiles")
    shop.call("_sync_vintage_cloth_materials")
    print("TEXTILE ASSORTMENT QA: six colorways, three stock categories, mannequin and hanging samples, refresh and deterministic reconstruction")

func _check_vintage_cloth_shader(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var stock: Array = shop.get("stock")
    stock[25] = 1
    var shelf_item: Node3D = shop.call("_refresh_shelf", 25) as Node3D
    shop.call("_set_carried_model", 25)
    var held: Node3D = shop.get("held_item") as Node3D
    var carried: Node3D = held.get_child(0) as Node3D if held.get_child_count() > 0 else null
    var materials: Array = shop.get("vintage_cloth_materials")
    var plain: Array = shop.get("vintage_cloth_plain")
    var folded: ArrayMesh = shop.get("vintage_folded_mesh") as ArrayMesh
    if folded==null or folded.get_surface_count()!=1:
        problems.append("Missing cached folded textile mesh")
    else:
        var bounds: AABB = folded.get_aabb()
        if not bounds.size.is_equal_approx(Vector3(0.54,0.12,0.40)):
            problems.append("Rounded cloth must preserve original size envelope")
        var arrays: Array = folded.surface_get_arrays(0)
        var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var fold_found: bool = false
        var rounded_found: bool = false
        for i in range(verts.size()):
            var p: Vector3 = verts[i]
            if absf(p.x)<0.15 and absf(p.z)<0.06 and p.y>0.04 and p.y<0.055:
                fold_found=true
            if absf(normals[i].x)>0.15 and absf(normals[i].y)>0.15:
                rounded_found=true
        if not fold_found or not rounded_found:
            problems.append("Folded cloth lacks sculpted crease or rounded edges")
    for material in materials:
        if not is_equal_approx(float(material.get_shader_parameter("weave_strength")),0.025):
            problems.append("Textile weave profile mismatch")
        if not is_equal_approx(float(material.get_shader_parameter("stitch_strength")),0.07):
            problems.append("Textile stitched hem profile mismatch")
    if shelf_item == null or carried == null or materials.size() != 3 or plain.size() != 3 or shelf_item.get_child_count() != 3 or carried.get_child_count() != 3:
        problems.append("Vintage cloth must use the real shelf and carried models with three cached color pairs")
    else:
        var meshes: Array[MeshInstance3D] = []
        var transforms: Array[Transform3D] = []
        for anchor in [shelf_item, carried]:
            for garment in anchor.get_children():
                var mesh: MeshInstance3D = garment.get_child(0) as MeshInstance3D
                if mesh.mesh!=folded:
                    problems.append("Shelf and carried cloth must share rounded geometry")
                meshes.append(mesh)
                transforms.append(mesh.transform)
        for contrast in [false, true, false]:
            for reduced in [false, true]:
                shop.set("high_contrast", contrast)
                shop.set("reduced_motion", reduced)
                shop.call("_apply_accessibility")
                for i in range(meshes.size()):
                    var mesh: MeshInstance3D = meshes[i]
                    var color_index: int = i % 3
                    var expected: Material = plain[color_index] if contrast else materials[color_index]
                    if not is_instance_valid(mesh) or mesh.material_override != expected or mesh.transform != transforms[i] or int(mesh.get_meta("vintage_cloth_index", -1)) != color_index:
                        problems.append("Vintage cloth must preserve geometry and reuse color materials across comfort modes")
        # Real folded models in all six colorways: care state, no geometry or
        # save change, shared finish, reversal and accessibility restoration.
        shop.set("high_contrast",false)
        var care_snapshot: Dictionary=shop.call("_build_save_payload")
        var holder:=Node3D.new()
        shop.add_child(holder)
        for style in range(6):
            var item: Node3D=shop.call("_make_merchandise_appearance",holder,25,Vector3.ZERO,1.0,style)
            var bounds: AABB=shop.call("_preview_mesh_bounds",item,Transform3D.IDENTITY)
            var parts: Array[Node]=item.find_children("*","MeshInstance3D",true,false)
            var original: Array[Material]=[]
            for part in parts:
                original.append((part as MeshInstance3D).material_override)
            var cleaned: Array[Material]=[]
            for record in [7,11,7,0]:
                shop.call("_apply_item_condition_visual",item,record)
                for j in range(parts.size()):
                    var part: MeshInstance3D=parts[j] as MeshInstance3D
                    var actual: ShaderMaterial=part.material_override as ShaderMaterial
                    var base: ShaderMaterial=original[j] as ShaderMaterial
                    var target: float=0.48 if record==7 else (0.15 if record==11 else 1.0)
                    if actual==null or base==null:
                        problems.append("MAT-R01 folded state binding missing shader")
                        continue
                    var actual_wear: Variant=actual.get_shader_parameter("care_wear")
                    var base_wear: Variant=base.get_shader_parameter("care_wear")
                    if typeof(actual_wear)!=TYPE_FLOAT or typeof(base_wear)!=TYPE_FLOAT or not is_equal_approx(float(actual_wear),target) or not is_equal_approx(float(base_wear),1.0):
                        problems.append("MAT-R01 folded state binding")
                        continue
                    for param in ["cloth_color","weave_strength","stitch_strength","variant_pattern"]:
                        if actual.get_shader_parameter(param)!=base.get_shader_parameter(param):
                            problems.append("MAT-R01 folded authored material changed")
                    if record==0 and actual!=base:
                        problems.append("MAT-R01 folded original not restored")
                    if record==7 and cleaned.size()<parts.size():
                        cleaned.append(actual)
                    elif record==7 and actual!=cleaned[j]:
                        problems.append("MAT-R01 folded care cache not reused")
                shop.set("high_contrast",true)
                shop.call("_sync_vintage_cloth_materials")
                for part in parts:
                    if not (part as MeshInstance3D).material_override is StandardMaterial3D:
                        problems.append("MAT-R01 folded contrast fallback")
                shop.set("high_contrast",false)
                shop.call("_sync_vintage_cloth_materials")
            if bounds!=shop.call("_preview_mesh_bounds",item,Transform3D.IDENTITY):
                problems.append("MAT-R01 folded care changed geometry")
            item.free()
        holder.free()
        if care_snapshot!=shop.call("_build_save_payload") or (shop.get("folded_care_cache") as Dictionary).size()>36:
            problems.append("MAT-R01 folded care changed save or exceeded bounded cache")
        print("MAT-R01 FOLDED CARE QA: six colorways, 3 states, reversal, contrast and cache")
        var cash_before: int = int(shop.get("cash"))
        stock[25] = 0
        shop.call("_refresh_shelf", 25)
        shop.call("_set_carried_model", -1)
        shop.call("_sync_vintage_cloth_materials")
        if shelf_item.is_inside_tree() or carried.is_inside_tree() or int(shop.get("cash")) != cash_before:
            problems.append("Removed cloth visuals must leave the tree without changing cash")
    shop.set("high_contrast", old_contrast)
    shop.set("reduced_motion", old_motion)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_weather_sidewalk_shader(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    var mesh: MeshInstance3D = shop.get("weather_sidewalk_mesh") as MeshInstance3D
    var shader: ShaderMaterial = shop.get("weather_sidewalk_shader") as ShaderMaterial
    var plain: StandardMaterial3D = shop.get("weather_sidewalk_material") as StandardMaterial3D
    var puddles: Array = shop.get("weather_puddles")
    if mesh == null or shader == null or shader.shader == null or plain == null or puddles.size() != 3:
        problems.append("Environment shader must reuse existing sidewalk and three puddles")
        return
    var parent: StaticBody3D = mesh.get_parent() as StaticBody3D
    var collider: CollisionShape3D = parent.get_child(0) as CollisionShape3D if parent != null else null
    if collider == null or collider.shape == null:
        problems.append("Original sidewalk collision must remain")
        return
    var original_shape: Shape3D = collider.shape
    var original_transform: Transform3D = mesh.global_transform
    var original_id: int = mesh.get_instance_id()
    var old_event: String = str(shop.get("day_event_id"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_soft: bool = bool(shop.get("soft_lighting"))
    var old_cash: int = int(shop.get("cash"))
    var old_day: int = int(shop.get("day"))
    for weather in ["", "rain", ""]:
        shop.set("day_event_id", weather)
        var rainy: bool = weather == "rain"
        var tint: Color = Color("a2aaa9") if rainy else Color("c6beb0")
        for contrast in [false, true, false]:
            shop.set("high_contrast", contrast)
            shop.set("reduced_motion", contrast)
            shop.set("soft_lighting", contrast)
            shop.call("_apply_accessibility")
            var expected: Material = plain if contrast else shader
            if mesh.material_override != expected or mesh.global_transform != original_transform or mesh.get_instance_id() != original_id or collider.shape != original_shape:
                problems.append("Weather material must preserve sidewalk geometry and collider")
            if bool(shader.get_shader_parameter("rainy")) != rainy or not (shader.get_shader_parameter("surface_tint") as Color).is_equal_approx(tint) or not plain.albedo_color.is_equal_approx(tint):
                problems.append("Shader and fallback must stay in sync with existing weather")
            for puddle in puddles:
                if bool(puddle.visible) != rainy:
                    problems.append("Original rain puddle visibility must remain")
    if int(shop.get("cash")) != old_cash or int(shop.get("day")) != old_day:
        problems.append("Weather material must not change economy or day")
    shop.set("day_event_id", old_event)
    shop.set("high_contrast", old_contrast)
    shop.set("reduced_motion", old_motion)
    shop.set("soft_lighting", old_soft)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_vfx_theme_library(shop: Node, problems: Array[String]) -> void:
    var profile = preload("res://scripts/ui_vfx_theme.gd")
    var manager: Node = shop.get("ui_vfx") as Node
    var slots: Dictionary = {
        "upgrade_accent": "sweep", "goal_accent": "burst", "gold_accent": "gold",
        "keepsake_accent": "halo", "paper_accent": "paper", "album_fade": "album_fade",
        "dust_accent": "dust", "shop_opening": "shop_opening", "confetti_accent": "confetti",
        "recommendation_accent": "border", "press_accent": "press", "notice_slide": "notice_slide",
        "report_reveal": "report_reveal", "ledger_bookmark": "ledger_bookmark"
    }
    var identities: Array[int] = []
    var families: Dictionary = {}
    var motion = preload("res://scripts/ui_motion_profile.gd")
    for slot in slots:
        var accent: Control = manager.get(slot) as Control
        var kind: String = str(slots[slot])
        var family: String = profile.family(kind)
        if accent == null or str(accent.get("kind")) != kind or family.is_empty():
            problems.append("Every configured accent must have a registered theme: " + kind)
            continue
        families[family] = true
        if identities.has(accent.get_instance_id()) or accent.mouse_filter != Control.MOUSE_FILTER_IGNORE or accent.focus_mode != Control.FOCUS_NONE:
            problems.append("Theme library must reuse distinct input-transparent slots")
        identities.append(accent.get_instance_id())
        var expected: Color = Color("d5c1a1") if kind == "dust" else (Color("ddc9a4") if kind == "paper" else Color("e7c993"))
        if not profile.accent_color(kind, false).is_equal_approx(expected) or profile.accent_color(kind, true) != Color.WHITE or motion.accent_seconds(kind) <= 0.0:
            problems.append("Existing accent palette, static fallback and timing must remain available")
    if families.size() != 6 or profile.FAMILIES.size() != slots.size() or not profile.family("unknown").is_empty():
        problems.append("Theme registry must cover the six existing families without unknown aliases")
    var community: Array[Color] = [Color("e7c993"), Color("a9c6a5"), Color("e2b7a7"), Color("e8dfca")]
    for i in range(8):
        if not profile.community_color(i, false).is_equal_approx(community[i % 4]) or profile.community_color(i, true) != Color.WHITE:
            problems.append("Community palette must preserve the existing cycle and comfort color")
    if not profile.AMBIENT.is_equal_approx(Color(0.91, 0.81, 0.64, 0.34)) or not profile.MILESTONE_GLOW.is_equal_approx(Color(0.91, 0.70, 0.34, 0.42)):
        problems.append("Ambient and milestone palette must preserve authored tint and alpha")

func _check_vfx_registry_lifecycle(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var manager: Node = shop.get("ui_vfx") as Node
    var profile = preload("res://scripts/ui_vfx_theme.gd")
    var slots: Dictionary = manager.get("accent_slots")
    if slots.size() != profile.FAMILIES.size():
        problems.append("Live VFX registry must contain every configured theme exactly once")
    var initial_ids: Dictionary = {}
    for kind in slots.keys():
        var accent: Control = manager.call("accent_for", kind) as Control
        if accent == null:
            problems.append("Registry cannot contain a missing live slot")
            continue
        initial_ids[kind] = accent.get_instance_id()
        var surface: Control = accent.get_parent() as Control
        var children_before: int = surface.get_child_count()
        manager.call("configure_accent", surface, kind, Vector2.ZERO, Vector2(40, 40))
        manager.call("configure_accent", surface, "unknown_theme", Vector2.ZERO, Vector2(40, 40))
        if surface.get_child_count() != children_before or manager.call("accent_for", kind) != accent:
            problems.append("Duplicate and unknown VFX setup must not allocate controls")
    if manager.call("accent_for", "unknown_theme") != null:
        problems.append("Unknown VFX must not resolve to a live slot")
    shop.call("_toggle_desk")
    var before: int = int(manager.call("semantic_feedback_generation"))
    var sweep: Control = manager.call("accent_for", "sweep") as Control
    if sweep != null:
        var sweep_count: int = int(sweep.get("trigger_count"))
        manager.call("play_accent", "unknown_theme")
        manager.call("play_accent", "press")
        manager.call("play_accent", "border")
        if int(manager.call("semantic_feedback_generation")) != before:
            problems.append("Unknown or geometry-dependent dispatch must not create semantic feedback")
        manager.call("play_accent", "sweep")
        if not sweep.visible or int(sweep.get("trigger_count")) != sweep_count + 1 or int(manager.call("semantic_feedback_generation")) != before + 1:
            problems.append("Achievement dispatch must resolve the existing slot and increment once")
        shop.set("reduced_motion", true)
        shop.call("_apply_accessibility")
        if not bool(sweep.get("static_mode")) or int(sweep.get("trigger_count")) != sweep_count + 1:
            problems.append("Changing comfort must not replay an active themed effect")
    else:
        problems.append("Achievement slot missing")
    manager.call("cancel_accents")
    manager.call("cancel_accents")
    for kind in slots:
        var accent: Control = manager.call("accent_for", kind) as Control
        if accent == null or accent.visible or bool(accent.get("active")) or accent.get("effect_tween") != null or accent.get_instance_id() != int(initial_ids.get(kind, -1)):
            problems.append("Repeated cleanup must retain idle original slot: " + str(kind))
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_stock_opening_audio_sync(shop: Node, problems: Array[String]) -> void:
    var old_master: float = float(shop.get("master_volume"))
    var old_ui: float = float(shop.get("ui_volume"))
    var old_sfx: float = float(shop.get("sfx_volume"))
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("master_volume", 1.0)
    shop.set("ui_volume", 1.0)
    shop.set("sfx_volume", 1.0)
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var manager: Node = shop.get("ui_vfx") as Node
    var opening: Control = manager.get("shop_opening") as Control
    var dust: Control = manager.get("dust_accent") as Control
    var history: Array = shop.get("qa_cue_history")
    var before: int = history.size()
    var openings: int = int(opening.get("trigger_count"))
    shop.call("_activate_ui_button", Callable(shop, "_new_game"))
    if history.size() != before + 1 or history.back() != "transition" or int(opening.get("trigger_count")) != openings + 1:
        problems.append("Successful opening must request one transition cue and one opening accent")
    before = history.size()
    openings = int(opening.get("trigger_count"))
    shop.set("qa_force_save_failure", true)
    shop.call("_activate_ui_button", Callable(shop, "_new_game"))
    if history.size() != before + 1 or history.back() != "error" or int(opening.get("trigger_count")) != openings or opening.visible:
        problems.append("Failed opening must request only error audio, not success accent")
    shop.set("qa_force_save_failure", false)
    for mode in ["both", "ui_only", "world_only", "muted"]:
        shop.call("_new_game")
        shop.set("tutorial_active", false)
        shop.set("cash", 9999)
        shop.call("_toggle_desk")
        shop.set("master_volume", 0.0 if mode == "muted" else 1.0)
        shop.set("ui_volume", 0.0 if mode == "world_only" else 1.0)
        shop.set("sfx_volume", 0.0 if mode == "ui_only" else 1.0)
        var rows: Array = shop.get("desk_rows")
        var buy: Button = rows[0]["buy"] as Button
        var place: Button = rows[0]["stock"] as Button
        buy.pressed.emit()
        var old_stock: int = int((shop.get("stock") as Array)[0])
        var sounds: int = int(shop.get("qa_stock_sound_count"))
        var dust_count: int = int(dust.get("trigger_count"))
        before = history.size()
        place.pressed.emit()
        var physical: bool = mode in ["both", "world_only"]
        var ui_fallback: bool = mode == "ui_only"
        if int(shop.get("qa_stock_sound_count")) != sounds + (1 if physical else 0) or history.size() != before + (1 if ui_fallback else 0):
            problems.append("Stock must select exactly the appropriate audio route: " + mode)
        elif ui_fallback and history.back() != "confirm":
            problems.append("UI-only stock requires confirmation rather than generic click")
        if int((shop.get("stock") as Array)[0]) != old_stock + 1 or int(dust.get("trigger_count")) != dust_count + 1 or bool(shop.get("ui_stock_sound_claimed")):
            problems.append("Stock visual and stock state must remain independent of audio volume: " + mode)
    shop.set("master_volume", 1.0)
    shop.set("ui_volume", 1.0)
    shop.set("sfx_volume", 1.0)
    before = history.size()
    var blocked_sounds: int = int(shop.get("qa_stock_sound_count"))
    var blocked_dust: int = int(dust.get("trigger_count"))
    shop.call("_activate_ui_button", Callable(shop, "_stock_from_desk").bind(0))
    if history.size() != before + 1 or history.back() != "notification" or int(shop.get("qa_stock_sound_count")) != blocked_sounds or int(dust.get("trigger_count")) != blocked_dust:
        problems.append("Blocked stocking must not emit successful stock audio or dust")
    shop.set("master_volume", old_master)
    shop.set("ui_volume", old_ui)
    shop.set("sfx_volume", old_sfx)
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_apply_audio")
    shop.call("_new_game")

func _check_checkout_achievement_audio_sync(shop: Node, problems: Array[String]) -> void:
    var old_master: float = float(shop.get("master_volume"))
    var old_ui: float = float(shop.get("ui_volume"))
    var old_sfx: float = float(shop.get("sfx_volume"))
    shop.set("master_volume", 1.0)
    shop.set("ui_volume", 1.0)
    shop.set("sfx_volume", 1.0)
    var manager: Node = shop.get("ui_vfx") as Node
    var history: Array = shop.get("qa_cue_history")
    var halo: Control = manager.get("keepsake_accent") as Control
    var gold: Control = manager.get("gold_accent") as Control
    var sweep: Control = manager.get("upgrade_accent") as Control
    for mode in ["both", "ui_only", "world_only", "muted"]:
        shop.call("_new_game")
        shop.set("tutorial_active", false)
        shop.set("master_volume", 0.0 if mode == "muted" else 1.0)
        shop.set("ui_volume", 0.0 if mode == "world_only" else 1.0)
        shop.set("sfx_volume", 0.0 if mode == "ui_only" else 1.0)
        var stock: Array = shop.get("stock")
        stock[0] = 1
        shop.set("customer_target", 0)
        shop.set("customer_agreed_price", -1)
        shop.set("customer_budget", 999)
        var before: int = history.size()
        var sounds: int = int(shop.get("qa_sale_sound_count"))
        var credits: int = int(manager.get("trigger_count"))
        var gold_before: int = int(gold.get("trigger_count"))
        var cash_before: int = int(shop.get("cash"))
        shop.call("_complete_sale", false)
        if history.size() != before or int(shop.get("qa_sale_sound_count")) != sounds or int(manager.get("trigger_count")) != credits or int(shop.get("cash")) != cash_before:
            problems.append("Declined checkout must not route success audio or credit")
        shop.call("_complete_sale")
        var ui_enabled: bool = mode in ["both", "ui_only"]
        var world_enabled: bool = mode == "world_only"
        if history.size() != before + (1 if ui_enabled else 0) or int(shop.get("qa_sale_sound_count")) != sounds + (1 if world_enabled else 0):
            problems.append("First sale must choose one success audio route: " + mode)
        elif ui_enabled and history.back() != "achievement":
            problems.append("First paid sale must use achievement cue")
        if int(manager.get("trigger_count")) != credits + 1 or int(gold.get("trigger_count")) != gold_before + 1 or stock[0] != 0:
            problems.append("First-sale visual and stock state must be independent of audio preferences")
        # Isolate a normal repeat sale, away from the daily goal.
        shop.set("total_sales", 6)
        shop.set("day_sales", int(shop.call("_daily_sales_target")) + 1)
        stock[0] = 1
        before = history.size()
        sounds = int(shop.get("qa_sale_sound_count"))
        shop.call("_complete_sale")
        var physical: bool = mode in ["both", "world_only"]
        if history.size() != before + (1 if mode == "ui_only" else 0) or int(shop.get("qa_sale_sound_count")) != sounds + (1 if physical else 0):
            problems.append("Ordinary checkout must choose physical or UI fallback independently: " + mode)
        elif mode == "ui_only" and history.back() != "confirm":
            problems.append("UI-only ordinary sale must use confirmation cue")
    shop.set("master_volume", 1.0)
    shop.set("ui_volume", 1.0)
    shop.set("sfx_volume", 1.0)
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("total_sales", 8)
    shop.set("day_sales", int(shop.call("_daily_sales_target")) - 1)
    var discovered: Array = shop.get("discovered_keepsakes")
    for i in range(8):
        discovered.append(i)
    var milestone_stock: Array = shop.get("stock")
    milestone_stock[8] = 1
    shop.set("customer_target", 8)
    shop.set("customer_budget", 999)
    shop.set("customer_agreed_price", -1)
    var before_milestone: int = history.size()
    var physical_before: int = int(shop.get("qa_sale_sound_count"))
    var stars: int = int(halo.get("star_count"))
    var burst: Control = manager.get("goal_accent") as Control
    var bursts: int = int(burst.get("trigger_count"))
    shop.call("_complete_sale")
    if history.size() != before_milestone + 1 or history.back() != "achievement" or int(shop.get("qa_sale_sound_count")) != physical_before or int(halo.get("star_count")) != stars + 1 or int(burst.get("trigger_count")) != bursts + 1:
        problems.append("Simultaneous collection milestone and daily goal must retain both visuals and one achievement cue")
    shop.call("_toggle_desk")
    shop.set("cash", 0)
    var upgrade_count: int = int(sweep.get("trigger_count"))
    var upgrade_before: int = history.size()
    shop.call("_activate_ui_button", Callable(shop, "_buy_display_upgrade"))
    if history.size() != upgrade_before + 1 or history.back() != "error" or int(sweep.get("trigger_count")) != upgrade_count:
        problems.append("Unaffordable upgrade must not announce success")
    shop.set("cash", 9999)
    upgrade_before = history.size()
    shop.call("_activate_ui_button", Callable(shop, "_buy_display_upgrade"))
    if history.size() != upgrade_before + 1 or history.back() != "achievement" or int(sweep.get("trigger_count")) != upgrade_count + 1:
        problems.append("Successful upgrade must emit one achievement and one sweep")
    shop.set("display_level", 3)
    upgrade_before = history.size()
    shop.call("_activate_ui_button", Callable(shop, "_buy_display_upgrade"))
    if history.size() != upgrade_before + 1 or history.back() != "notification" or int(sweep.get("trigger_count")) != upgrade_count + 1:
        problems.append("Maximum-level upgrade must not emit new achievement feedback")
    shop.set("master_volume", old_master)
    shop.set("ui_volume", old_ui)
    shop.set("sfx_volume", old_sfx)
    shop.call("_apply_audio")
    shop.call("_new_game")

func _check_keepsake_community_audio_sync(shop: Node, problems: Array[String]) -> void:
    var old_master: float = float(shop.get("master_volume"))
    var old_ui: float = float(shop.get("ui_volume"))
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("master_volume", 1.0)
    shop.set("ui_volume", 1.0)
    shop.set("high_contrast", false)
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var manager: Node = shop.get("ui_vfx") as Node
    var history: Array = shop.get("qa_cue_history")
    var paper: Control = manager.get("paper_accent") as Control
    var fade: Control = manager.get("album_fade") as Control
    var confetti: Control = manager.get("confetti_accent") as Control
    var discovered: Array = shop.get("discovered_keepsakes")
    discovered.clear()
    discovered.append(0)
    discovered.append(1)
    shop.set("last_keepsake_index", 0)
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    var before: int = history.size()
    var fade_count: int = int(fade.get("trigger_count"))
    var tab: Button = shop.get("keepsake_album_tab") as Button
    var next: Button = shop.get("keepsake_album_next") as Button
    var prev: Button = shop.get("keepsake_album_prev") as Button
    tab.pressed.emit()
    if history.size() != before + 1 or history.back() != "transition" or int(fade.get("trigger_count")) != fade_count + 1:
        problems.append("Discovered album opening needs one transition and one fade")
    before = history.size()
    var paper_count: int = int(paper.get("trigger_count"))
    next.pressed.emit()
    if history.size() != before + 1 or history.back() != "transition" or int(paper.get("trigger_count")) != paper_count + 1:
        problems.append("Intentional discovered page turn needs one transition and one paper effect")
    before = history.size()
    next.pressed.emit()
    if history.size() != before + 1 or history.back() != "click" or int(paper.get("trigger_count")) != paper_count + 1:
        problems.append("Locked page navigation must not emit story transition or paper")
    before = history.size()
    shop.call("_refresh_keepsake_album")
    if history.size() != before or int(paper.get("trigger_count")) != paper_count + 1:
        problems.append("Album refresh must not emit audio or paper")
    shop.set("ui_volume", 0.0)
    shop.set("reduced_motion", true)
    shop.call("_apply_accessibility")
    prev.pressed.emit()
    if history.size() != before or int(paper.get("trigger_count")) != paper_count + 2 or not bool(paper.get("static_mode")):
        problems.append("Muted comfort mode must retain static story feedback")
    shop.call("_close_ledger")
    shop.set("ui_volume", 1.0)
    shop.set("reduced_motion", false)
    shop.call("_apply_accessibility")
    shop.set("day", 4)
    shop.set("total_sales", 8)
    shop.set("display_level", 1)
    var finale: Control = shop.get("community_finale_ui") as Control
    var scenes: Array = shop.get_script().get_script_constant_map()["COMMUNITY_FINALE_SCENES"]
    var finish: Button = shop.get("community_finale_next") as Button
    var confetti_count: int = int(confetti.get("trigger_count"))
    var cash_before: int = int(shop.get("cash"))
    before = history.size()
    shop.call("_open_community_finale")
    if history.size() != before + 1 or history.back() != "transition" or not finale.visible:
        problems.append("Eligible community opening must request transition")
    for i in range(scenes.size() - 1):
        before = history.size()
        finish.pressed.emit()
        if history.size() != before + 1 or history.back() != "transition" or int(confetti.get("trigger_count")) != confetti_count:
            problems.append("Intermediate chapter must not celebrate completion")
    shop.set("qa_force_save_failure", true)
    before = history.size()
    finish.pressed.emit()
    if history.size() != before + 1 or history.back() != "error" or bool(shop.get("community_finale_seen")) or not finale.visible or finish.text != "RETRY SAVE" or int(confetti.get("trigger_count")) != confetti_count:
        problems.append("Failed finale save must retain retry and not celebrate")
    shop.set("qa_force_save_failure", false)
    before = history.size()
    finish.pressed.emit()
    if history.size() != before + 1 or history.back() != "achievement" or not bool(shop.get("community_finale_seen")) or finale.visible or int(confetti.get("trigger_count")) != confetti_count + 1:
        problems.append("First durable community completion must emit one achievement and confetti")
    shop.call("_open_community_finale")
    for i in range(scenes.size() - 1):
        finish.pressed.emit()
    before = history.size()
    finish.pressed.emit()
    if history.size() != before + 1 or history.back() != "confirm" or int(confetti.get("trigger_count")) != confetti_count + 1 or int(shop.get("cash")) != cash_before:
        problems.append("Replayed community completion must confirm without celebration or new cash")
    shop.set("master_volume", old_master)
    shop.set("ui_volume", old_ui)
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_apply_audio")
    shop.call("_new_game")

# This verifies dispatch in the same engine frame, not acoustic onset,
# display scanout, hardware latency, or the real cost of writing a save.
func _check_feedback_trace_pair(trace: Array[Dictionary], sound: String, visual: String, context: String, problems: Array[String]) -> void:
    var audio_events: Array[Dictionary] = []
    var visual_events: Array[Dictionary] = []
    for event in trace:
        if event["kind"] == "audio:" + sound:
            audio_events.append(event)
        elif event["kind"] == "visual:" + visual:
            visual_events.append(event)
    if audio_events.size() != 1 or visual_events.size() != 1:
        problems.append("Audio/visual dispatch must occur exactly once: " + context)
        return
    var audio_event: Dictionary = audio_events[0]
    var visual_event: Dictionary = visual_events[0]
    var delta_us: int = absi(int(audio_event["us"]) - int(visual_event["us"]))
    if audio_event["frame"] != visual_event["frame"]:
        problems.append("Audio/visual dispatch must share an engine process frame: " + context)
    print("AV TRACE: %s | frame=%s | CPU dispatch separation=%d us (not device latency)" % [context, audio_event["frame"], delta_us])

func _check_audio_visual_dispatch_timing(shop: Node, problems: Array[String]) -> void:
    var old_master: float = float(shop.get("master_volume"))
    var old_ui: float = float(shop.get("ui_volume"))
    var old_sfx: float = float(shop.get("sfx_volume"))
    shop.set("master_volume", 1.0)
    shop.set("ui_volume", 1.0)
    shop.set("sfx_volume", 1.0)
    var manager: Node = shop.get("ui_vfx") as Node
    var trace: Array[Dictionary] = []
    var audio_hook: Callable = func(kind: String):
        trace.append({"kind": "audio:" + kind, "frame": Engine.get_process_frames(), "us": Time.get_ticks_usec()})
    shop.connect("qa_feedback_audio_started", audio_hook)
    var watched: Dictionary = {
        "opening": manager.get("shop_opening"),
        "stock": manager.get("dust_accent"),
        "credit": shop.get("hud_credit"),
        "gold": manager.get("gold_accent"),
        "upgrade": manager.get("upgrade_accent"),
        "album": manager.get("album_fade"),
        "paper": manager.get("paper_accent"),
        "confetti": manager.get("confetti_accent")
    }
    var hooks: Dictionary = {}
    for key in watched:
        var target: Control = watched[key] as Control
        var hook: Callable = func():
            if target.is_visible_in_tree():
                trace.append({"kind": "visual:" + str(key), "frame": Engine.get_process_frames(), "us": Time.get_ticks_usec()})
        target.visibility_changed.connect(hook)
        hooks[key] = hook
    shop.set("qa_feedback_trace_enabled", true)
    shop.call("_activate_ui_button", Callable(shop, "_new_game"))
    _check_feedback_trace_pair(trace, "transition", "opening", "new game", problems)
    shop.set("tutorial_active", false)
    shop.set("cash", 9999)
    shop.call("_toggle_desk")
    var rows: Array = shop.get("desk_rows")
    (rows[0]["buy"] as Button).pressed.emit()
    trace.clear()
    (rows[0]["stock"] as Button).pressed.emit()
    _check_feedback_trace_pair(trace, "physical_stock", "stock", "stocking", problems)
    trace.clear()
    shop.call("_activate_ui_button", Callable(shop, "_buy_display_upgrade"))
    _check_feedback_trace_pair(trace, "achievement", "upgrade", "display upgrade", problems)
    shop.call("_toggle_desk")
    shop.set("customer_target", 0)
    shop.set("customer_agreed_price", -1)
    shop.set("customer_budget", 999)
    trace.clear()
    shop.call("_complete_sale")
    _check_feedback_trace_pair(trace, "achievement", "credit", "first sale credit", problems)
    _check_feedback_trace_pair(trace, "achievement", "gold", "first sale particles", problems)
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    var discovered: Array = shop.get("discovered_keepsakes")
    discovered.clear()
    discovered.append(0)
    discovered.append(1)
    shop.set("last_keepsake_index", 0)
    trace.clear()
    (shop.get("keepsake_album_tab") as Button).pressed.emit()
    _check_feedback_trace_pair(trace, "transition", "album", "album opening", problems)
    trace.clear()
    (shop.get("keepsake_album_next") as Button).pressed.emit()
    _check_feedback_trace_pair(trace, "transition", "paper", "discovered page turn", problems)
    shop.call("_close_ledger")
    shop.set("day", 4)
    shop.set("total_sales", 8)
    shop.set("display_level", 1)
    shop.call("_open_community_finale")
    var scenes: Array = shop.get_script().get_script_constant_map()["COMMUNITY_FINALE_SCENES"]
    for i in range(scenes.size() - 1):
        shop.call("_advance_community_finale")
    trace.clear()
    shop.call("_activate_ui_button", Callable(shop, "_advance_community_finale"))
    _check_feedback_trace_pair(trace, "achievement", "confetti", "community completion", problems)
    shop.set("qa_feedback_trace_enabled", false)
    shop.disconnect("qa_feedback_audio_started", audio_hook)
    for key in watched:
        var target: Control = watched[key] as Control
        target.visibility_changed.disconnect(hooks[key])
    shop.set("master_volume", old_master)
    shop.set("ui_volume", old_ui)
    shop.set("sfx_volume", old_sfx)
    shop.call("_apply_audio")
    shop.call("_new_game")

func _check_effect_pool_stress(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.call("_apply_accessibility")
    var manager: Node = shop.get("ui_vfx") as Node
    var slots: Dictionary = manager.get("accent_slots")
    var ids: Dictionary = {}
    for kind in slots:
        var slot: Control = slots[kind] as Control
        ids[kind] = slot.get_instance_id()
    var credit: Label = shop.get("hud_credit") as Label
    var credit_id: int = credit.get_instance_id()
    var motes: MultiMeshInstance3D = shop.get("ambient_motes") as MultiMeshInstance3D
    var batch: MultiMesh = motes.multimesh
    var desk: Control = shop.get("desk_ui") as Control
    var hud_bottom: Control = shop.get("hud_bottom_panel") as Control
    var dust: Control = manager.get("dust_accent") as Control
    var notice: Control = manager.get("notice_slide") as Control
    var sweep: Control = manager.get("upgrade_accent") as Control
    manager.call("reset_session_feedback")
    var combined_children: int = desk.get_child_count() + hud_bottom.get_child_count()
    var stock_count: int = int(dust.get("trigger_count"))
    var notice_count: int = int(notice.get("trigger_count"))
    var sweep_count: int = int(sweep.get("trigger_count"))
    var credit_count: int = int(manager.get("trigger_count"))
    var cash: int = int(shop.get("cash"))
    # Godot 4.4.1 kill() stops execution immediately but leaves is_valid()
    # true until SceneTree.process_tweens() clears the dead Tween.
    # Keep test-only references so both lifecycle stages can be verified.
    var retired: Array[Tween] = []
    for i in range(64):
        # Reparent the same two slots across the real HUD and desk, without
        # changing stock, cash, or requiring a separate fake UI tree.
        var surface: Control = hud_bottom
        manager.call("play_stock_dust", surface, Vector2(1, 5))
        manager.call("play_notice_slide", surface, Vector2(649, 9))
        var old_dust: Tween = dust.get("effect_tween") as Tween
        var old_notice: Tween = notice.get("effect_tween") as Tween
        manager.call("play_stock_dust", surface, Vector2(1, 5))
        manager.call("play_notice_slide", surface, Vector2(649, 9))
        if old_dust == null or old_notice == null or old_dust.is_running() or old_notice.is_running() or dust.get("effect_tween") == old_dust or notice.get("effect_tween") == old_notice:
            problems.append("Rapid retrigger must stop and replace prior dust and notice tweens")
        if old_dust != null:
            retired.append(old_dust)
        if old_notice != null:
            retired.append(old_notice)
        manager.call("play_cash_credit", i)
        var old_intro: Tween = manager.get("intro") as Tween
        manager.call("play_cash_credit", i + 1)
        if old_intro == null or old_intro.is_running() or manager.get("intro") == old_intro or int(manager.get("last_credit")) != i + 1:
            problems.append("Rapid credit replacement must stop old intro and reuse label")
        if old_intro != null:
            retired.append(old_intro)
        shop.call("_toggle_desk")
        manager.call("play_stock_dust", desk, Vector2(8, 642))
        manager.call("play_notice_slide", desk, Vector2(918, 646))
        manager.call("play_accent", "sweep")
        var old_sweep: Tween = sweep.get("effect_tween") as Tween
        manager.call("play_accent", "sweep")
        if old_sweep == null or old_sweep.is_running() or sweep.get("effect_tween") == old_sweep:
            problems.append("Rapid sweep replacement must stop and replace prior tween")
        if old_sweep != null:
            retired.append(old_sweep)
        manager.call("set_comfort", true)
        if not bool(sweep.get("static_mode")) or not bool(dust.get("static_mode")):
            problems.append("Pooled active effects must support static replacement")
        manager.call("reset_session_feedback")
        manager.call("reset_session_feedback")
        manager.call("set_comfort", false)
        shop.call("_toggle_desk")
        # Opening/closing the desk may legitimately generate a fresh notice;
        # clear it before checking pool invariants.
        manager.call("reset_session_feedback")
        for kind in slots:
            var slot: Control = manager.call("accent_for", kind) as Control
            if slot == null or slot.get_instance_id() != int(ids[kind]) or slot.visible or bool(slot.get("active")) or slot.get("effect_tween") != null:
                problems.append("Session recycling left a changed or active slot: " + str(kind))
        if manager.is_processing() or credit.visible or manager.get("intro") != null or bool(manager.get("milestone_active")) or manager.get("milestone_tween") != null:
            problems.append("Session recycling must return cash and milestone channels to idle")
        if desk.get_child_count() + hud_bottom.get_child_count() != combined_children or credit.get_instance_id() != credit_id or motes.multimesh != batch:
            problems.append("Repeated feedback must reuse existing controls and ambient batch")
    if int(dust.get("trigger_count")) < stock_count + 192 or int(notice.get("trigger_count")) < notice_count + 192 or int(sweep.get("trigger_count")) != sweep_count + 128 or int(manager.get("trigger_count")) != credit_count + 128:
        problems.append("Pool stress must execute all intended retriggers")
    manager.call("play_cash_credit", 10)
    var completed_intro: Tween = manager.get("intro") as Tween
    if completed_intro == null:
        problems.append("Expected live credit entrance")
    else:
        completed_intro.custom_step(1.0)
        if manager.get("intro") != null or not credit.visible or not bool(manager.get("active")):
            problems.append("Completed entrance must release tween without hiding readable credit")
    manager.call("_process", 20.0)
    if manager.is_processing() or credit.visible:
        problems.append("Credit expiry must stop idle processing")
    if int(shop.get("cash")) != cash:
        problems.append("Presentation stress must not alter shop cash")
    # Advance past an actual idle processing pass. The process_frame signal
    # occurs before node processing, so two signals bracket a Tween pass.
    # No active feedback should survive to animate on those frames.
    await process_frame
    await process_frame
    var invalidated: int = 0
    var registered_tweens: Array[Tween] = get_processed_tweens()
    for tween in retired:
        if not tween.is_valid() and not registered_tweens.has(tween):
            invalidated += 1
    if retired.size() != 256 or invalidated != 256:
        problems.append("SceneTree must invalidate and remove all 256 retired replacement tweens after processing: retired=%d cleared=%d" % [retired.size(), invalidated])
    if manager.is_processing() or credit.visible or manager.get("intro") != null:
        problems.append("Retired tweens must not reactivate credit after engine processing")
    for kind in slots:
        var slot: Control = manager.call("accent_for", kind) as Control
        if slot == null or bool(slot.get("active")) or slot.visible or slot.get("effect_tween") != null:
            problems.append("Retired tweens must not reactivate slot: " + str(kind))
    print("VFX POOL QA: 64 HUD/desk cycles, 14 registered controls, original ambient batch retained; retired tweens cleared=%d/%d" % [invalidated, retired.size()])
    retired.clear()
    registered_tweens.clear()
    shop.set("reduced_motion", old_motion)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")

func _check_particle_geometry_buffers(shop: Node, problems: Array[String]) -> void:
    var manager: Node = shop.get("ui_vfx") as Node
    var slots: Dictionary = manager.get("accent_slots")
    var counts: Dictionary = {"halo": 6, "paper": 4, "confetti": 8}
    var polygons_checked: int = 0
    for kind in slots:
        var accent: Control = slots[kind] as Control
        var buffers: Array = accent.get("polygon_buffers")
        var expected_count: int = int(counts.get(kind, 0))
        if buffers.size() != expected_count:
            problems.append("Polygon buffers must be allocated only for fixed polygon particle kinds")
            continue
        if expected_count == 0:
            continue
        for t in [0.0, 0.25, 0.5, 0.75, 1.0]:
            var previous_vertices: PackedVector2Array = PackedVector2Array()
            for i in range(expected_count):
                var center := Vector2(10.0 + float(i) * 4.0, 20.0 + float(t) * 8.0)
                var expected := PackedVector2Array()
                var actual: PackedVector2Array
                if kind == "halo":
                    var radius: float = lerpf(2.4, 1.1, float(t))
                    expected = PackedVector2Array([center + Vector2(0, -radius), center + Vector2(radius, 0), center + Vector2(0, radius), center + Vector2(-radius, 0)])
                    actual = accent.call("_write_diamond", i, center, radius)
                else:
                    var half := Vector2(3, 4) if kind == "paper" else Vector2(1.5, 2.5)
                    var angle: float = (float(i % 2) * 2.0 - 1.0) * ((0.2 + float(t) * 0.25) if kind == "paper" else (0.15 + float(t) * 0.45))
                    for offset in [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]:
                        expected.append(center + offset.rotated(angle))
                    actual = accent.call("_write_rotated_quad", i, center, half, angle)
                if actual.size() != 4 or actual != expected:
                    problems.append("Pooled geometry must match original four-point formulas: " + str(kind))
                var live: Array = accent.get("polygon_buffers")
                if live.size() != expected_count or live[i] != actual or (i > 0 and live[i - 1] != previous_vertices):
                    problems.append("Particle buffers must stay bounded and independent: " + str(kind))
                previous_vertices = actual.duplicate()
                polygons_checked += 1
        accent.call("cancel")
        if (accent.get("polygon_buffers") as Array).size() != expected_count:
            problems.append("Recycling must retain polygon buffer capacity")
    if polygons_checked != 90:
        problems.append("All 18 polygon slots must be checked at five progress samples")
    print("VFX GEOMETRY QA: %d polygon samples; fixed slots=18" % polygons_checked)

func _check_shared_hud_ray_query(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_guides: bool = bool(shop.get("picture_guides"))
    var hud: Label = shop.get("hud_hint") as Label
    var context: Control = shop.get("context_action_panel") as Control
    for guides in [false, true]:
        shop.set("picture_guides", guides)
        shop.call("_refresh_ui", false)
        var original_hint: String = hud.text
        var original_context: bool = context.visible
        var before: int = int(shop.get("qa_view_ray_queries"))
        for i in range(120):
            shop.call("_refresh_ui", false)
        if int(shop.get("qa_view_ray_queries")) - before != 120 or hud.text != original_hint or context.visible != original_context:
            problems.append("World HUD must use exactly one fresh ray per refresh, retaining stable hints: guides=%s" % guides)
    var before_direct: int = int(shop.get("qa_view_ray_queries"))
    var hit: int = int(shop.call("_looked_shelf"))
    var at_counter: bool = bool(shop.call("_looking_at_counter"))
    if int(shop.get("qa_view_ray_queries")) - before_direct != 2:
        problems.append("Direct shelf/counter actions must obtain independent fresh ray queries")
    var collider: Object = shop.call("_query_view_collider")
    if hit != int(shop.call("_shelf_from_view_collider", collider)) or at_counter != bool(shop.call("_counter_from_view_collider", collider)):
        problems.append("Shared presentation sample must agree with direct queries for unchanged view")
    var probe := StaticBody3D.new()
    probe.set_meta("kind", "desk")
    if not bool(shop.call("_counter_from_view_collider", probe)) or int(shop.call("_shelf_from_view_collider", probe)) != -1:
        problems.append("Counter classification must not be treated as a product")
    probe.remove_meta("kind")
    probe.set_meta("item_index", 0)
    if bool(shop.call("_counter_from_view_collider", probe)) or int(shop.call("_shelf_from_view_collider", probe)) != int(shop.call("_world_shelf_product", 0)):
        problems.append("Shelf classification must preserve the exact shared-shelf product selection")
    probe.free()
    shop.call("_toggle_desk")
    var desk_before: int = int(shop.get("qa_view_ray_queries"))
    for i in range(120):
        shop.call("_refresh_ui", false)
    if int(shop.get("qa_view_ray_queries")) != desk_before:
        problems.append("Idle desk must not query hidden world rays")
    shop.call("_toggle_desk")
    var resume_before: int = int(shop.get("qa_view_ray_queries"))
    shop.call("_refresh_ui", false)
    if int(shop.get("qa_view_ray_queries")) != resume_before + 1:
        problems.append("World view must obtain a new sample immediately after desk close")
    shop.set("picture_guides", old_guides)
    shop.call("_new_game")
    print("HUD RAY QA: 240 world refreshes, one query each; 120 idle desk refreshes, zero queries; direct actions fresh")

# Integrated transaction -> comfort switch -> failed close -> retry -> resume.
# Use the real save codec, not disk I/O or a fabricated player save.
func _check_integrated_vfx_save_resume(shop: Node, problems: Array[String]) -> void:
    var preferences: Dictionary = {}
    for key in ["master_volume", "ui_volume", "sfx_volume", "music_volume", "reduced_motion", "high_contrast", "large_text"]:
        preferences[key] = shop.get(key)
    shop.set("master_volume", 1.0)
    shop.set("ui_volume", 1.0)
    shop.set("sfx_volume", 1.0)
    shop.set("reduced_motion", false)
    shop.set("high_contrast", false)
    shop.set("large_text", false)
    shop.call("_apply_accessibility")
    shop.call("_apply_audio")
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var manager: Node = shop.get("ui_vfx") as Node
    var credit: Label = shop.get("hud_credit") as Label
    var gold: Control = manager.get("gold_accent") as Control
    var reveal: Control = manager.get("report_reveal") as Control
    var opening: Control = manager.get("shop_opening") as Control
    var report: Control = shop.get("report_ui") as Control
    var proceed: Button = shop.get("report_continue") as Button
    var history: Array = shop.get("qa_cue_history")
    var sales_before: int = int(shop.get("total_sales"))
    shop.call("_toggle_desk")
    var rows: Array = shop.get("desk_rows")
    (rows[0]["buy"] as Button).pressed.emit()
    (rows[0]["stock"] as Button).pressed.emit()
    shop.call("_toggle_desk")
    var stock: Array = shop.get("stock")
    if stock[0] != 1 or int(shop.get("carrying")) != -1:
        problems.append("Integrated VFX fixture must buy and stock a real product")
    shop.set("customer_target", 0)
    shop.set("customer_budget", 999)
    shop.set("customer_agreed_price", -1)
    var gold_before: int = int(gold.get("trigger_count"))
    var credit_before: int = int(manager.get("trigger_count"))
    var audio_before: int = history.size()
    var expected_cash: int = int(shop.get("cash")) + int((shop.get("prices") as Array)[0])
    shop.call("_complete_sale")
    if int(shop.get("cash")) != expected_cash or int(shop.get("total_sales")) != sales_before + 1 or stock[0] != 0 or history.size() != audio_before + 1 or history.back() != "achievement" or not credit.visible or not gold.visible or int(gold.get("trigger_count")) != gold_before + 1 or int(manager.get("trigger_count")) != credit_before + 1:
        problems.append("Integrated paid checkout must commit one transaction and matching feedback")
    var generation: int = int(manager.call("semantic_feedback_generation"))
    var credit_text: String = credit.text
    var before_comfort: int = history.size()
    shop.set("master_volume", 0.0)
    shop.set("high_contrast", true)
    shop.set("reduced_motion", true)
    shop.set("large_text", true)
    shop.call("_apply_audio")
    shop.call("_apply_accessibility")
    if history.size() != before_comfort or int(manager.call("semantic_feedback_generation")) != generation or not credit.visible or credit.text != credit_text or manager.get("intro") != null or not bool(gold.get("static_mode")):
        problems.append("Live comfort/mute change must preserve readable feedback without replay or motion")
    # The completed day and its record stay available even if storage fails.
    var day_before: int = int(shop.get("day"))
    var reveal_before: int = int(reveal.get("trigger_count"))
    var opening_before: int = int(opening.get("trigger_count"))
    shop.set("qa_force_save_failure", true)
    shop.call("_finish_day")
    var closed_cash: int = int(shop.get("cash"))
    var closed_history: int = (shop.get("daily_history") as Array).size()
    if not report.visible or not bool(shop.get("report_save_pending")) or proceed.text != "RETRY SAVE" or credit.visible or gold.visible or reveal.visible or int(reveal.get("trigger_count")) != reveal_before or history.size() != before_comfort:
        problems.append("Muted failed closure must keep readable retry without success feedback")
    proceed.pressed.emit()
    if not report.visible or int(shop.get("day")) != day_before or int(shop.get("cash")) != closed_cash or (shop.get("daily_history") as Array).size() != closed_history or int(opening.get("trigger_count")) != opening_before:
        problems.append("Repeated failed report save must not advance day, duplicate ledger or reward")
    # Successful retry resumes the next day with the current visual and audio preferences.
    shop.set("qa_force_save_failure", false)
    shop.set("master_volume", 1.0)
    shop.set("sfx_volume", 0.0)
    shop.call("_apply_audio")
    audio_before = history.size()
    proceed.pressed.emit()
    if report.visible or int(shop.get("day")) != day_before + 1 or int(shop.get("cash")) != closed_cash or (shop.get("daily_history") as Array).size() != closed_history or int(opening.get("trigger_count")) != opening_before + 1 or not bool(opening.get("static_mode")) or history.size() != audio_before + 1 or history.back() != "transition":
        problems.append("Successful report retry must advance exactly once and retain static opening with one cue")
    # Use JSON encoding/decoding as on disk, but no access to real player files.
    var saved: Dictionary = shop.call("_build_save_payload")
    var decoded: Variant = JSON.parse_string(JSON.stringify(saved))
    shop.call("_show_title")
    var after_title_generation: int = int(manager.call("semantic_feedback_generation"))
    var loaded: bool = false
    if decoded is Dictionary:
        loaded = bool(shop.call("_apply_save_payload", decoded))
    if not loaded:
        problems.append("Integrated current save payload failed to decode/apply")
    else:
        shop.call("_recreate_shelf_views")
        shop.call("_enter_game")
        var restored: Dictionary = shop.call("_build_save_payload")
        for key in ["version", "cash", "total_sales", "day", "stock", "prices", "discovered_keepsakes", "total_goal_rewards"]:
            if restored[key] != saved[key]:
                problems.append("Resume changed persistent transaction data: " + key)
        if (restored["daily_history"] as Array).size() != closed_history or int(restored["daily_history"][0]["day"]) != day_before:
            problems.append("Resume duplicated or lost closed day")
        if int(manager.get("trigger_count")) != credit_before + 1 or int(gold.get("trigger_count")) != gold_before + 1 or int(manager.call("semantic_feedback_generation")) != after_title_generation or credit.visible or gold.visible:
            problems.append("Loading committed progress must not replay old sale or semantic effects")
        if not bool(shop.get("reduced_motion")) or not bool(shop.get("high_contrast")) or not bool(shop.get("large_text")) or not bool(manager.get("static_only")):
            problems.append("Resume must retain current accessibility settings")
    # Do not retain any injected failure or QA-only preference changes.
    shop.set("qa_force_save_failure", false)
    for key in preferences:
        shop.set(key, preferences[key])
    shop.call("_apply_accessibility")
    shop.call("_apply_audio")
    shop.call("_new_game")
    print("FINAL VFX INTEGRATION QA: checkout, live comfort/mute, failed report retry, static opening and JSON save resume checked")

func _check_ledger_cash_flow(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var ledger: Control = shop.get("ledger_ui") as Control
    var chart: Control = shop.get("ledger_trend_chart") as Control
    var tab: Button = shop.get("ledger_trend_button") as Button
    var summary: Label = shop.get("ledger_text") as Label
    var history: Array = shop.get("daily_history")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    tab.pressed.emit()
    if not chart.is_visible_in_tree() or summary.visible or not summary.text.contains("No completed days yet"):
        problems.append("Cash flow empty state must be readable without invented data")
    for day in range(1, 11):
        history.append({"day":day, "revenue":day * 10, "cash_change":(day - 7) * 10})
    history[9].erase("cash_change")
    var prior: Dictionary = shop.call("_build_save_payload")
    shop.call("_refresh_ledger")
    var records: Array = chart.get("records")
    if records.size() != 7 or int(records[0]["day"]) != 4 or int(records[6]["day"]) != 10 or records[6]["cash_change"] != null:
        problems.append("Cash flow must use latest seven actual records and preserve missing values")
    var left: Rect2 = chart.call("bar_rect", 0)
    var zero: Rect2 = chart.call("bar_rect", 3)
    var right: Rect2 = chart.call("bar_rect", 5)
    if left.size.x <= 0.0 or right.size.x <= 0.0 or not is_equal_approx(left.end.x, zero.position.x) or not is_equal_approx(right.position.x, zero.position.x) or not is_zero_approx(zero.size.x):
        problems.append("Signed chart must share zero baseline, with negative and positive directions")
    if not summary.text.contains("Cash change not recorded") or not summary.text.contains("not accounting profit"):
        problems.append("Cash flow spoken summary must retain data meaning and missing field")
    var updates: int = int(chart.get("data_updates"))
    shop.call("_refresh_ledger")
    if int(chart.get("data_updates")) != updates or chart.is_processing() or chart.mouse_filter != Control.MOUSE_FILTER_IGNORE or chart.focus_mode != Control.FOCUS_NONE:
        problems.append("Unchanged history must not rebuild or capture input")
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.set("high_contrast", enlarged)
        shop.call("_apply_accessibility")
        if not Rect2(Vector2.ZERO, ledger.size).encloses(chart.get_rect()) or chart.get_rect().intersects(tab.get_rect()) or bool(chart.get("contrast")) != enlarged:
            problems.append("Cash flow chart must stay inside ledger and honor contrast")
        for child in chart.get_children():
            if child is Control and child.visible and not Rect2(Vector2.ZERO, chart.size).encloses(child.get_rect()):
                problems.append("Cash flow label exceeds graph bounds: " + str(child.name))
    tab.pressed.emit()
    if chart.visible or not summary.visible or not (shop.get("keepsake_album_tab") as Button).visible or not (shop.get("notice_history_tab") as Button).visible:
        problems.append("Returning to ledger must restore existing navigation")
    tab.pressed.emit()
    shop.call("_close_ledger")
    shop.call("_open_ledger")
    if chart.visible or bool(shop.get("ledger_trend_mode")):
        problems.append("Reopening ledger must default to original summary")
    var after: Dictionary = shop.call("_build_save_payload")
    for key in ["cash", "stock", "prices", "daily_history", "version", "total_sales"]:
        if prior[key] != after[key]:
            problems.append("Cash flow visualization must not change saved business data: " + key)
    shop.set("large_text", old_large)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("CASH FLOW QA: empty, seven-day bound, signed bars, missing values, contrast, navigation, immutable business data")

func _check_display_stock_visualization(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var stock: Array = shop.get("stock")
    # Two different SKUs on the same shared shelf, with one reserved slot.
    stock[1] = 2
    stock[10] = 3
    shop.set("carrying", 19)
    stock[2] = 6
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var before: Dictionary = shop.call("_build_save_payload")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    var cash_tab: Button = shop.get("ledger_trend_button") as Button
    var stock_tab: Button = shop.get("ledger_stock_button") as Button
    var chart: Control = shop.get("ledger_stock_chart") as Control
    var cash_chart: Control = shop.get("ledger_trend_chart") as Control
    cash_tab.pressed.emit()
    stock_tab.pressed.emit()
    var rows: Array = chart.get("records")
    if rows.size() != 9 or rows[1] != {"stock":5,"reserved":1,"free":0} or rows[2] != {"stock":6,"reserved":0,"free":0} or rows[0] != {"stock":0,"reserved":0,"free":6}:
        problems.append("Stock graph must aggregate shared SKUs and reserve carried space")
    if not chart.is_visible_in_tree() or cash_chart.visible or chart.is_processing() or chart.mouse_filter != Control.MOUSE_FILTER_IGNORE:
        problems.append("Stock graph must isolate read-only display from cash flow")
    var updates: int = int(chart.get("data_updates"))
    shop.call("_refresh_ledger")
    if int(chart.get("data_updates")) != updates:
        problems.append("Unchanged stock must not redraw")
    for enlarged in [false,true]:
        shop.set("large_text", enlarged)
        shop.set("high_contrast", enlarged)
        shop.call("_apply_accessibility")
        for child in chart.get_children():
            if child is Control and child.visible and not Rect2(Vector2.ZERO,chart.size).encloses(child.get_rect()):
                problems.append("Stock graph label outside bounds")
        if bool(chart.get("contrast")) != enlarged or chart.get_rect().intersects(stock_tab.get_rect()):
            problems.append("Stock graph contrast/layout mismatch")
    stock_tab.pressed.emit()
    if chart.visible or not cash_chart.is_visible_in_tree():
        problems.append("Stock navigation must restore cash graph")
    cash_tab.pressed.emit()
    if stock_tab.visible or chart.visible or not (shop.get("ledger_text") as Label).visible:
        problems.append("Ledger navigation must restore summary")
    var after: Dictionary = shop.call("_build_save_payload")
    for key in ["cash","stock","carrying","prices","supplier_remaining","version"]:
        if before[key] != after[key]:
            problems.append("Stock visualization changed business data: " + key)
    shop.set("large_text", old_large)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("DISPLAY STOCK QA: nine shared shelves, capacity, reservation, immutable data and accessibility checked")

func _check_market_visualization(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_font: int = int(shop.get("font_mode"))
    shop.set("day", 2)
    var stock: Array = shop.get("stock")
    stock[1] = 2
    stock[2] = 1
    stock[0] = 4
    var history: Array = shop.get("daily_history")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    var cash_tab: Button = shop.get("ledger_trend_button") as Button
    var market_tab: Button = shop.get("ledger_market_button") as Button
    var stock_tab: Button = shop.get("ledger_stock_button") as Button
    var chart: Control = shop.get("ledger_market_chart") as Control
    var cash_chart: Control = shop.get("ledger_trend_chart") as Control
    var stock_chart: Control = shop.get("ledger_stock_chart") as Control
    var summary: Label = shop.get("ledger_text") as Label
    cash_tab.pressed.emit()
    market_tab.pressed.emit()
    if not chart.is_visible_in_tree() or not summary.text.contains("No completed days yet") or int(chart.get("featured_units")) != 3 or chart.get("featured_today") != "Home & Books" or chart.get("featured_next") != "Kitchen Finds":
        problems.append("Market view must use actual rotation and stock, not imagined demand")
    for d in range(1, 10):
        history.append({"day":d,"trend":"Vintage Tech","sales":4,"hot_sales":2})
    history[3]["sales"] = 0
    history[3]["hot_sales"] = 0
    history[4].erase("hot_sales")
    history[5]["hot_sales"] = 9
    history[6]["hot_sales"] = 0
    var before: Dictionary = shop.call("_build_save_payload")
    var rng_before: int = (shop.get("rng") as RandomNumberGenerator).state
    shop.call("_refresh_ledger")
    var rows: Array = chart.get("records")
    if rows.size() != 7 or rows[0]["day"] != 3 or rows[6]["day"] != 9:
        problems.append("Market history must be limited to latest seven records")
    elif not is_equal_approx(float(chart.call("share_for",0)),0.5) or float(chart.call("share_for",1)) != -1.0 or float(chart.call("share_for",2)) != -1.0 or float(chart.call("share_for",3)) != -1.0 or float(chart.call("share_for",4)) != 0.0:
        problems.append("Market sales shares must distinguish zero, missing and invalid denominators")
    var updates: int = int(chart.get("data_updates"))
    shop.call("_refresh_ledger")
    if int(chart.get("data_updates")) != updates or chart.is_processing() or chart.mouse_filter != Control.MOUSE_FILTER_IGNORE or chart.focus_mode != Control.FOCUS_NONE:
        problems.append("Market visualization must be read-only and not redraw unchanged data")
    var footer: Array = chart.get("footer_labels")
    for font_choice in [0,1]:
        shop.set("font_mode", font_choice)
        for enlarged in [false,true]:
            shop.set("large_text", enlarged)
            shop.set("high_contrast", enlarged)
            # Reproduce stale retained Control height before applying settings.
            for lab in footer:
                (lab as Label).size.y = 64.0
            shop.call("_apply_accessibility")
            for child in chart.get_children():
                if child is Control and child.visible and not Rect2(Vector2.ZERO, chart.size).encloses(child.get_rect()):
                    problems.append("Market label outside chart bounds: %s rect=%s minimum=%s chart=%s large=%s font=%s" % [str((child as Label).text) if child is Label else str(child.name),child.get_rect(),child.get_combined_minimum_size(),chart.size,enlarged,font_choice])
            if not bool(chart.call("footer_fits")):
                problems.append("Market footer must fit without text clipping or overlap: font=%s large=%s" % [font_choice,enlarged])
            if bool(chart.get("contrast")) != enlarged or chart.get_rect().intersects(market_tab.get_rect()):
                problems.append("Market contrast/layout mismatch")
            print("MARKET FOOTER QA: font=%s large=%s first=%s second=%s" % [font_choice,enlarged,(footer[0] as Label).get_rect(),(footer[1] as Label).get_rect()])
    stock_tab.pressed.emit()
    if chart.visible or not stock_chart.is_visible_in_tree():
        problems.append("Market to stock navigation must isolate charts")
    market_tab.pressed.emit()
    market_tab.pressed.emit()
    if chart.visible or stock_chart.visible or not cash_chart.is_visible_in_tree():
        problems.append("Market return must restore cash flow")
    cash_tab.pressed.emit()
    if chart.visible or market_tab.visible or not summary.visible:
        problems.append("Market return to ledger must restore summary")
    var after: Dictionary = shop.call("_build_save_payload")
    for key in ["cash","stock","prices","daily_history","version","total_sales","day"]:
        if before[key] != after[key]:
            problems.append("Market visualization changed business data: " + key)
    if (shop.get("rng") as RandomNumberGenerator).state != rng_before:
        problems.append("Viewing market must not consume economy RNG")
    shop.set("font_mode", old_font)
    shop.set("large_text", old_large)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("MARKET QA: actual rotation, stock, closed-day sales, missing/zero/invalid shares, navigation and immutable economy checked")

func _check_customer_insight(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_font: int = int(shop.get("font_mode"))
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    var cash_tab: Button = shop.get("ledger_trend_button") as Button
    var customer_tab: Button = shop.get("ledger_customer_button") as Button
    var market_tab: Button = shop.get("ledger_market_button") as Button
    var stock_tab: Button = shop.get("ledger_stock_button") as Button
    var chart: Control = shop.get("ledger_customer_chart") as Control
    var summary: Label = shop.get("ledger_text") as Label
    cash_tab.pressed.emit()
    customer_tab.pressed.emit()
    if not chart.is_visible_in_tree() or not summary.text.contains("No shopper inside") or int(chart.get("active_group")) != -1:
        problems.append("Customer insight idle must not show the previous shopper")
    shop.call("_close_ledger")
    shop.call("_toggle_desk")
    shop.call("_spawn_customer")
    shop.set("customer_target", 0)
    shop.set("customer_budget", 20)
    shop.set("customer_phase", "needs_help")
    var stock: Array = shop.get("stock")
    var prices: Array = shop.get("prices")
    stock[0] = 0
    prices[0] = 30
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    cash_tab.pressed.emit()
    customer_tab.pressed.emit()
    var before: Dictionary = shop.call("_build_save_payload")
    var rng_before: int = (shop.get("rng") as RandomNumberGenerator).state
    var visit: Dictionary = chart.get("snapshot")
    if not visit.get("active", false) or visit.get("item") != "Retro Radio" or visit.get("budget") != 20 or visit.get("price") != 30 or visit.get("stock") != 0 or visit.get("condition") != "Requested item is out of stock." or int(chart.get("active_group")) != 2:
        problems.append("Customer insight must reflect actual active request and stock")
    var updates: int = int(chart.get("data_updates"))
    shop.call("_refresh_ledger")
    if int(chart.get("data_updates")) != updates or chart.is_processing() or chart.mouse_filter != Control.MOUSE_FILTER_IGNORE:
        problems.append("Customer snapshot must not redraw unchanged data or capture input")
    var expected_groups: Dictionary = {"enter":0,"face_shelf":1,"browse":1,"needs_help":2,"negotiating":2,"pickup":3,"checkout":3,"face_checkout":3,"place_basket":3,"pay":3,"paid_reaction":3,"decline":4,"exit":4}
    for phase in expected_groups:
        shop.set("customer_phase", phase)
        shop.call("_refresh_ledger")
        if int(chart.get("active_group")) != int(expected_groups[phase]):
            problems.append("Customer phase mapping wrong: " + str(phase))
        if phase in ["paid_reaction","decline","exit"] and (chart.get("snapshot") as Dictionary).has("budget"):
            problems.append("Ending visit must not infer a purchase or active affordability")
    shop.set("customer_phase", "needs_help")
    shop.call("_refresh_ledger")
    var after: Dictionary = shop.call("_build_save_payload")
    for key in ["cash","stock","prices","daily_history","version","total_sales","day"]:
        if before[key] != after[key]:
            problems.append("Viewing shopper changed saved economy: " + key)
    if (shop.get("rng") as RandomNumberGenerator).state != rng_before:
        problems.append("Customer insight must not consume simulation RNG")
    stock[0] = 1
    shop.set("customer_phase", "pay")
    shop.set("customer_agreed_price", 18)
    shop.call("_refresh_ledger")
    visit = chart.get("snapshot")
    if visit.get("quote") != 18 or not str(visit.get("condition","")).contains("within budget"):
        problems.append("Checkout insight must use actual agreed-price rule")
    for font_choice in [0,1]:
        shop.set("font_mode", font_choice)
        for enlarged in [false,true]:
            shop.set("large_text", enlarged)
            shop.set("high_contrast", enlarged)
            shop.call("_apply_accessibility")
            if not bool(chart.call("content_fits")) or bool(chart.get("contrast")) != enlarged:
                problems.append("Customer insight text bounds or contrast mismatch")
            var buttons: Array[Button] = [market_tab,stock_tab,customer_tab,cash_tab]
            for i in range(buttons.size()):
                if not Rect2(Vector2.ZERO,(shop.get("ledger_ui") as Control).size).encloses(buttons[i].get_rect()) or chart.get_rect().intersects(buttons[i].get_rect()):
                    problems.append("Analytics navigation bounds mismatch")
                if i > 0 and buttons[i-1].get_rect().intersects(buttons[i].get_rect()):
                    problems.append("Analytics navigation overlap")
    market_tab.pressed.emit()
    if chart.visible or not (shop.get("ledger_market_chart") as Control).visible:
        problems.append("Customer-to-market navigation mismatch")
    customer_tab.pressed.emit()
    shop.call("_dismiss_customer")
    shop.call("_refresh_ledger")
    if (chart.get("snapshot") as Dictionary).get("active",false) or not summary.text.contains("No shopper inside"):
        problems.append("Dismissed shopper must clear snapshot")
    cash_tab.pressed.emit()
    if chart.visible or customer_tab.visible or not summary.visible:
        problems.append("Returning to ledger must restore original navigation")
    shop.set("font_mode", old_font)
    shop.set("large_text", old_large)
    shop.set("high_contrast", old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("CUSTOMER INSIGHT QA: idle, 13 active phases, request, agreed price, RNG, navigation and two fonts checked")

func _check_customer_memory_view(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_font: int = int(shop.get("font_mode"))
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var visits: Array = shop.get("customer_visit_counts")
    var purchases: Array = shop.get("customer_purchase_counts")
    var last: Array = shop.get("customer_last_purchase")
    var preference: Array = shop.get("customer_favourite_categories")
    var helped: Array = shop.get("customer_last_purchase_helped")
    var initial: Array = shop.call("_customer_memory_snapshot")
    if initial.size() != 6:
        problems.append("Memory must include all six shoppers")
    else:
        for row in initial:
            if row["visits"] != 0 or row["purchases"] != 0 or row["has_purchase"] or row["preference"] != "Not recorded":
                problems.append("New game shopper memory must not invent history")
    # Exercise the longest saved count range and long names/categories.
    visits[0] = 1000000
    purchases[0] = 999999
    last[0] = 25
    preference[0] = 4
    helped[0] = true
    visits[1] = 3
    preference[1] = 3
    last[2] = 0
    purchases[2] = 1
    var snap: Array = shop.call("_customer_memory_snapshot")
    if snap.size() != 6 or snap[0]["name"] != "Sam" or snap[0]["visits"] != 1000000 or snap[0]["purchases"] != 999999 or snap[0]["last_item"] != "Folded Clothes Bundle" or snap[0]["preference"] != "Toys & Collectibles" or not snap[0]["helped"]:
        problems.append("Memory must read actual persisted shopper data")
    if snap[1]["has_purchase"] or snap[1]["last_item"] != "Not recorded" or snap[2]["visits"] != 0 or not snap[2]["has_purchase"]:
        problems.append("Memory must keep visits and purchases independent, including legacy saves")
    snap[0]["visits"] = 0
    if visits[0] != 1000000:
        problems.append("Memory snapshots must not alias game state")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    var ledger: Control = shop.get("ledger_ui") as Control
    var trend: Button = shop.get("ledger_trend_button") as Button
    var shopper: Button = shop.get("ledger_customer_button") as Button
    var memory: Button = shop.get("ledger_memory_button") as Button
    var panel: Control = shop.get("ledger_memory_panel") as Control
    var insight: Control = shop.get("ledger_customer_chart") as Control
    var summary: Label = shop.get("ledger_text") as Label
    trend.pressed.emit()
    shopper.pressed.emit()
    var before: Dictionary = shop.call("_build_save_payload")
    var rng_before: int = (shop.get("rng") as RandomNumberGenerator).state
    memory.pressed.emit()
    if not panel.is_visible_in_tree() or insight.visible or memory.text != "INSIGHT" or not summary.text.contains("Folded Clothes Bundle") or not summary.text.contains("Helped last buy") or not summary.text.contains("Alex"):
        problems.append("Memory page or read-aloud summary is incomplete")
    for font_choice in [0,1]:
        shop.set("font_mode", font_choice)
        for enlarged in [false,true]:
            shop.set("large_text", enlarged)
            shop.set("high_contrast", enlarged)
            shop.call("_apply_accessibility")
            var heading: Label = shop.get("ledger_heading") as Label
            if not Rect2(Vector2.ZERO,ledger.size).encloses(memory.get_rect()) or heading.get_rect().intersects(memory.get_rect()):
                problems.append("Memory button overlaps header or exceeds ledger")
            for child in panel.get_children():
                if child is Label:
                    var lab: Label = child as Label
                    var font: Font = lab.get_theme_font("font")
                    var font_size: int = lab.get_theme_font_size("font_size")
                    if not Rect2(Vector2.ZERO,panel.size).encloses(lab.get_rect()) or font.get_string_size(lab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > lab.size.x or font.get_height(font_size) > lab.size.y:
                        problems.append("Memory label exceeds readable bounds: " + lab.text)
    memory.pressed.emit()
    if panel.visible or not insight.visible:
        problems.append("Memory must return to current shopper insight")
    memory.pressed.emit()
    (shop.get("ledger_market_button") as Button).pressed.emit()
    if panel.visible or memory.visible or not (shop.get("ledger_market_chart") as Control).visible:
        problems.append("Memory-to-market navigation did not reset the subpage")
    var after: Dictionary = shop.call("_build_save_payload")
    for key in ["cash","stock","prices","daily_history","version","total_sales","day","customer_visit_counts","customer_purchase_counts","customer_last_purchase","customer_favourite_categories","customer_last_purchase_helped"]:
        if before[key] != after[key]:
            problems.append("Viewing memory changed saved state: " + key)
    if (shop.get("rng") as RandomNumberGenerator).state != rng_before:
        problems.append("Memory viewing must not consume simulation RNG")
    shop.set("font_mode",old_font)
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("CUSTOMER MEMORY QA: six shoppers, empty and legacy records, bounds, navigation and immutable data checked")

func _check_day_overview(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    var old_font: int = int(shop.get("font_mode"))
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_relaxed: bool = bool(shop.get("relaxed_mode"))
    shop.set("relaxed_mode", false)
    shop.set("day_clock", 70.0)
    shop.set("day_sales", 1)
    shop.set("day_visitors", 3)
    var snap: Dictionary = shop.call("_day_overview_snapshot")
    var target: int = shop.call("_daily_sales_target")
    if snap["remaining"] != 70 or not is_equal_approx(float(snap["clock_fraction"]),0.5) or snap["target"] != target or snap["visitors"] != 3:
        problems.append("Day overview must use the actual simulation clock, goal and visitor count")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    var trend: Button = shop.get("ledger_trend_button") as Button
    var tab: Button = shop.get("ledger_day_button") as Button
    var panel: Control = shop.get("ledger_day_panel") as Control
    var ledger: Control = shop.get("ledger_ui") as Control
    var summary: Label = shop.get("ledger_text") as Label
    var bars: Array = shop.get("ledger_day_bars")
    trend.pressed.emit()
    var before: Dictionary = shop.call("_build_save_payload")
    var rng_before: int = (shop.get("rng") as RandomNumberGenerator).state
    tab.pressed.emit()
    if not panel.is_visible_in_tree() or (shop.get("ledger_trend_chart") as Control).visible or not summary.text.contains("70 seconds") or not summary.text.contains("Trading paused") or not is_equal_approx(float(bars[0].value),0.5):
        problems.append("Day overview must show paused trading and actual progress")
    for font_choice in [0,1]:
        shop.set("font_mode",font_choice)
        for enlarged in [false,true]:
            shop.set("large_text",enlarged)
            shop.set("high_contrast",enlarged)
            shop.call("_apply_accessibility")
            var heading: Label = shop.get("ledger_heading") as Label
            if not Rect2(Vector2.ZERO,ledger.size).encloses(tab.get_rect()) or heading.get_rect().intersects(tab.get_rect()):
                problems.append("Day button overlaps heading or exceeds ledger")
            for child in panel.get_children():
                var control: Control = child as Control
                if not Rect2(Vector2.ZERO,panel.size).encloses(control.get_rect()):
                    problems.append("Day overview control exceeds panel")
                if child is Label:
                    var lab: Label = child as Label
                    var font: Font = lab.get_theme_font("font")
                    var fs: int = lab.get_theme_font_size("font_size")
                    if font.get_string_size(lab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > lab.size.x or font.get_height(fs) > lab.size.y:
                        problems.append("Day overview text exceeds bounds: " + lab.text)
    tab.pressed.emit()
    if panel.visible or not (shop.get("ledger_trend_chart") as Control).visible:
        problems.append("Day overview must return to cash flow")
    tab.pressed.emit()
    (shop.get("ledger_customer_button") as Button).pressed.emit()
    if panel.visible or tab.visible:
        problems.append("Switching to shopper must clear day subpage")
    var after: Dictionary = shop.call("_build_save_payload")
    if before != after or (shop.get("rng") as RandomNumberGenerator).state != rng_before:
        problems.append("Day overview viewing must not change save payload or simulation RNG")
    shop.set("day_clock", 140.0)
    shop.set("day_sales", target + 1)
    shop.set("relaxed_mode", true)
    snap = shop.call("_day_overview_snapshot")
    if snap["remaining"] != 0 or snap["goal_fraction"] != 1.0 or not snap["relaxed"]:
        problems.append("Day overview must clamp progress and distinguish relaxed play")
    (shop.get("ledger_customer_button") as Button).pressed.emit()
    tab.pressed.emit()
    if bars[0].visible or not summary.text.contains("close manually") or not summary.text.contains("reward at close"):
        problems.append("Relaxed day should hide the timer and retain accurate goal status")
    shop.set("font_mode",old_font)
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.set("relaxed_mode",old_relaxed)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("DAY OVERVIEW QA: real clock, relaxed mode, goal progress, layout, navigation and read-only state checked")

func _check_world_overview(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var old_font: int = int(shop.get("font_mode"))
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("day",4)
    shop.set("day_event_id","none")
    var base_quota: int = shop.call("_daily_supplier_quota",9)
    var regular_quota: int = shop.call("_daily_supplier_quota",0)
    var cases: Dictionary = {"none":[1.0,0,false],"rain":[1.45,0,true],"neighbour_tip":[0.75,0,false],"delivery_delay":[1.0,-1,false],"donation_day":[1.0,1,false]}
    var rng_before: int = (shop.get("rng") as RandomNumberGenerator).state
    for event in cases:
        shop.set("day_event_id",event)
        var snap: Dictionary = shop.call("_world_overview_snapshot")
        var expected: Array = cases[event]
        if snap["event"] != event or snap["rain"] != expected[2] or not is_equal_approx(float(snap["arrival_factor"]),float(expected[0])) or snap["quota_delta"] != expected[1]:
            problems.append("World snapshot mismatch for " + str(event))
        if int(shop.call("_daily_supplier_quota",9)) != maxi(0,base_quota+int(expected[1])) or int(shop.call("_daily_supplier_quota",0)) != regular_quota:
            problems.append("World quota changed original supplier rule")
    if (shop.get("rng") as RandomNumberGenerator).state != rng_before:
        problems.append("World snapshots must not consume simulation RNG")
    shop.set("total_sales",20)
    var supply: Array = shop.get("supplier_remaining")
    for i in range(supply.size()):
        supply[i] = 0
    supply[9] = 3
    supply[12] = 5
    # Day four: index 9 passes rotation, index 12 does not.
    shop.set("day_event_id","rain")
    shop.set("day_visitors",7)
    var snap: Dictionary = shop.call("_world_overview_snapshot")
    if snap["offers"] != 1 or snap["units"] != 3 or snap["visitors"] != 7:
        problems.append("World overview must count only unlocked rotation-eligible supply")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    var ledger: Control = shop.get("ledger_ui") as Control
    var tab: Button = shop.get("ledger_world_button") as Button
    var market: Button = shop.get("ledger_market_button") as Button
    var panel: Control = shop.get("ledger_world_panel") as Control
    var summary: Label = shop.get("ledger_text") as Label
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    market.pressed.emit()
    var before: Dictionary = shop.call("_build_save_payload")
    rng_before = (shop.get("rng") as RandomNumberGenerator).state
    tab.pressed.emit()
    if not panel.is_visible_in_tree() or (shop.get("ledger_market_chart") as Control).visible or not summary.text.contains("+45%") or not summary.text.contains("Actual visitors today: 7"):
        problems.append("World panel must distinguish interval factor from observed visitors")
    for font_choice in [0,1]:
        shop.set("font_mode",font_choice)
        for enlarged in [false,true]:
            shop.set("large_text",enlarged)
            shop.set("high_contrast",enlarged)
            shop.call("_apply_accessibility")
            var heading: Label = shop.get("ledger_heading") as Label
            if not Rect2(Vector2.ZERO,ledger.size).encloses(tab.get_rect()) or heading.get_rect().intersects(tab.get_rect()):
                problems.append("World navigation overlaps heading")
            for child in panel.get_children():
                var lab: Label = child as Label
                var font: Font = lab.get_theme_font("font")
                var fs: int = lab.get_theme_font_size("font_size")
                if not Rect2(Vector2.ZERO,panel.size).encloses(lab.get_rect()) or font.get_string_size(lab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > lab.size.x or font.get_height(fs) > lab.size.y:
                    problems.append("World overview label outside readable bounds: " + lab.text)
    tab.pressed.emit()
    if panel.visible or not (shop.get("ledger_market_chart") as Control).visible:
        problems.append("World overview must return to market")
    tab.pressed.emit()
    (shop.get("ledger_customer_button") as Button).pressed.emit()
    if panel.visible or tab.visible:
        problems.append("World subpage must reset when switching tabs")
    if before != shop.call("_build_save_payload") or (shop.get("rng") as RandomNumberGenerator).state != rng_before:
        problems.append("World view changed simulation data")
    shop.set("font_mode",old_font)
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("WORLD OVERVIEW QA: five daily events, supply rotation, actual visits, layout and immutable state checked")

func _check_event_overview(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var old_font: int = int(shop.get("font_mode"))
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var events: Control = shop.get("secondhand_events") as Control
    var initial: Dictionary = events.call("overview_snapshot")
    if initial["available"] or initial["incident"] != "None today" or initial["boxes"] != 0:
        problems.append("Event overview must not invent an incident on opening day")
    for i in range(7):
        var event_day: int = 3*(i+1)
        events.call("reset_state")
        events.call("new_day",event_day,20)
        var scheduled: Dictionary = events.call("overview_snapshot")
        if not scheduled["available"] or scheduled["status"] != "Awaiting decision" or scheduled["incident"] != scheduled["next"]:
            problems.append("Event overview must show scheduled unresolved incident on day " + str(event_day))
    events.call("reset_state")
    shop.set("day",3)
    events.call("new_day",3,20)
    events.set("goodwill",4)
    var pending: Dictionary = events.call("overview_snapshot")
    if pending["boxes"] != 2 or pending["box_limit"] != 8 or pending["goodwill"] != 4 or pending["goodwill_limit"] != 12 or not is_equal_approx(float(pending["arrival_factor"]),0.95):
        problems.append("Event overview must reflect actual storage and goodwill rules")
    events.set("handled",true)
    events.set("outcome_summary","Boxes kept safely.\nThey still occupy backroom space.")
    var handled: Dictionary = events.call("overview_snapshot")
    if handled["status"] != "Handled" or handled["next"] != "CLEAR STORED BOXES" or not handled["available"]:
        problems.append("Handled incident must not conceal remaining backroom cleanup")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    var ledger: Control = shop.get("ledger_ui") as Control
    var stock_tab: Button = shop.get("ledger_stock_button") as Button
    var tab: Button = shop.get("ledger_events_button") as Button
    var panel: Control = shop.get("ledger_events_panel") as Control
    var summary: Label = shop.get("ledger_text") as Label
    (shop.get("ledger_trend_button") as Button).pressed.emit()
    stock_tab.pressed.emit()
    var before: Dictionary = shop.call("_build_save_payload")
    var rng_before: int = (shop.get("rng") as RandomNumberGenerator).state
    tab.pressed.emit()
    if not panel.is_visible_in_tree() or (shop.get("ledger_stock_chart") as Control).visible or not summary.text.contains("CLEAR STORED BOXES") or not summary.text.contains("-5%") or not summary.text.contains("Boxes kept safely"):
        problems.append("Shop events page must display handled result, cleanup and goodwill")
    for font_choice in [0,1]:
        shop.set("font_mode",font_choice)
        for enlarged in [false,true]:
            shop.set("large_text",enlarged)
            shop.set("high_contrast",enlarged)
            shop.call("_apply_accessibility")
            var heading: Label = shop.get("ledger_heading") as Label
            if not Rect2(Vector2.ZERO,ledger.size).encloses(tab.get_rect()) or heading.get_rect().intersects(tab.get_rect()):
                problems.append("Shop events navigation overlaps heading")
            for child in panel.get_children():
                var lab: Label = child as Label
                if not Rect2(Vector2.ZERO,panel.size).encloses(lab.get_rect()):
                    problems.append("Shop events label outside panel")
                var font: Font = lab.get_theme_font("font")
                var fs: int = lab.get_theme_font_size("font_size")
                if lab.autowrap_mode == TextServer.AUTOWRAP_OFF and font.get_string_size(lab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > lab.size.x:
                    problems.append("Shop events text clips: " + lab.text)
                if lab.get_line_height()*lab.get_line_count() > lab.size.y:
                    problems.append("Shop events text height exceeds label")
    tab.pressed.emit()
    if panel.visible or not (shop.get("ledger_stock_chart") as Control).visible:
        problems.append("Shop events must return to stock view")
    tab.pressed.emit()
    (shop.get("ledger_market_button") as Button).pressed.emit()
    if panel.visible or tab.visible:
        problems.append("Shop events must reset when switching tabs")
    if before != shop.call("_build_save_payload") or (shop.get("rng") as RandomNumberGenerator).state != rng_before:
        problems.append("Shop events overview changed simulation or save data")
    events.set("backroom_boxes",0)
    handled = events.call("overview_snapshot")
    if handled["available"] or handled["status"] != "Handled":
        problems.append("Completed incident without boxes must have no available action")
    shop.set("font_mode",old_font)
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("SHOP EVENTS QA: seven incidents, pending/handled, storage, goodwill, layout and immutable state checked")

# Integration stress: every parent and subpage shares one ledger viewport.
func _assert_ledger_page(shop: Node, expected: String, problems: Array[String]) -> void:
    var pages: Array[String] = ["ledger_trend_chart","ledger_day_panel","ledger_stock_chart","ledger_events_panel","ledger_market_chart","ledger_world_panel","ledger_customer_chart","ledger_memory_panel"]
    var active_count: int = 0
    for key in pages:
        var page: Control = shop.get(key) as Control
        if page.is_visible_in_tree():
            active_count += 1
            if key != expected:
                problems.append("Ledger stress unexpected visible page: " + key + " expected " + expected)
    if active_count != (0 if expected.is_empty() else 1):
        problems.append("Ledger stress visible page count: " + str(active_count) + " expected " + expected)
    var ledger: Control = shop.get("ledger_ui") as Control
    var heading: Label = shop.get("ledger_heading") as Label
    var active_subnav: int = 0
    for key in ["ledger_day_button","ledger_events_button","ledger_world_button","ledger_memory_button"]:
        var tab: Button = shop.get(key) as Button
        if tab.is_visible_in_tree():
            active_subnav += 1
            if heading.get_rect().intersects(tab.get_rect()) or not Rect2(Vector2.ZERO,ledger.size).encloses(tab.get_rect()):
                problems.append("Ledger stress navigation geometry: " + key)
    if active_subnav != (0 if expected.is_empty() else 1):
        problems.append("Ledger stress invalid subnavigation count")
    if not bool(shop.call("_world_ui_blocks_gameplay")):
        problems.append("Ledger stress: trading must remain blocked while reading")

func _check_ledger_integration_stress(shop: Node, problems: Array[String]) -> void:
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    var old_font: int = int(shop.get("font_mode"))
    var old_large: bool = bool(shop.get("large_text"))
    var old_contrast: bool = bool(shop.get("high_contrast"))
    var old_motion: bool = bool(shop.get("reduced_motion"))
    var old_relaxed: bool = bool(shop.get("relaxed_mode"))
    shop.set("relaxed_mode",false)
    shop.set("day",3)
    shop.set("day_clock",56.0)
    shop.set("day_event_id","rain")
    shop.set("day_visitors",2)
    var events: Control = shop.get("secondhand_events") as Control
    events.call("new_day",3,0)
    events.set("goodwill",4)
    shop.call("_apply_day_atmosphere")
    shop.call("_spawn_customer")
    shop.call("_toggle_desk")
    shop.call("_open_ledger")
    var before: Dictionary = shop.call("_build_save_payload")
    var rng_before: int = (shop.get("rng") as RandomNumberGenerator).state
    var phase_before: String = str(shop.get("customer_phase"))
    var transitions: int = 0
    for font_choice in [0,1]:
        shop.set("font_mode",font_choice)
        for comfort in [false,true]:
            shop.set("large_text",comfort)
            shop.set("high_contrast",comfort)
            shop.set("reduced_motion",comfort)
            shop.call("_apply_accessibility")
            for cycle in range(3):
                _assert_ledger_page(shop,"",problems)
                for step in [["ledger_trend_button","ledger_trend_chart"],["ledger_day_button","ledger_day_panel"],["ledger_stock_button","ledger_stock_chart"],["ledger_events_button","ledger_events_panel"],["ledger_market_button","ledger_market_chart"],["ledger_world_button","ledger_world_panel"],["ledger_customer_button","ledger_customer_chart"],["ledger_memory_button","ledger_memory_panel"],["ledger_trend_button",""]]:
                    var tab: Button = shop.get(step[0]) as Button
                    if not tab.is_visible_in_tree() or tab.disabled:
                        problems.append("Ledger stress unavailable navigation: " + str(step[0]))
                    else:
                        tab.pressed.emit()
                    transitions += 1
                    _assert_ledger_page(shop,str(step[1]),problems)
                    # Exercise actual processing while a modal is open.
                    shop.call("_process",0.25)
                    shop.call("_physics_process",0.25)
                # Reopen from desk; no old analytics state may leak back.
                shop.call("_close_ledger")
                shop.call("_open_ledger")
                _assert_ledger_page(shop,"",problems)
    if transitions != 108:
        problems.append("Ledger stress failed to execute every planned transition")
    if before != shop.call("_build_save_payload") or rng_before != (shop.get("rng") as RandomNumberGenerator).state or phase_before != str(shop.get("customer_phase")):
        problems.append("Ledger stress changed saved economy, event, clock or NPC state")
    shop.set("font_mode",old_font)
    shop.set("large_text",old_large)
    shop.set("high_contrast",old_contrast)
    shop.set("reduced_motion",old_motion)
    shop.set("relaxed_mode",old_relaxed)
    shop.call("_apply_accessibility")
    shop.call("_new_game")
    print("LEDGER INTEGRATION STRESS: 108 transitions, two fonts, normal/comfort, actual process and physics ticks, immutable save and NPC state checked")

func _run() -> void:
    var scene: PackedScene = load("res://main.tscn") as PackedScene
    if scene == null:
        push_error("QA UI INPUT FAILED: main.tscn not loadable")
        quit(1)
        return
    var shop: Node = scene.instantiate()
    shop.set("qa_mode", true) # Protect local player settings and saves before _ready().
    root.add_child(shop)
    await process_frame
    var problems: Array[String] = []
    var layer: CanvasLayer = shop.get("ui_layer") as CanvasLayer
    var hud: Control = shop.get("hud_ui") as Control
    if layer == null or layer.get_child_count() == 0:
        problems.append("UI canvas missing")
    else:
        var ui_root: Control = layer.get_child(0) as Control
        if ui_root == null or ui_root.mouse_filter != Control.MOUSE_FILTER_IGNORE:
            problems.append("Fullscreen UI root captures mouse input")
    if hud == null or hud.mouse_filter != Control.MOUSE_FILTER_IGNORE:
        problems.append("Fullscreen HUD captures mouse input")
    elif hud.get_child_count() < 3:
        problems.append("HUD panels missing")
    else:
        for child in hud.get_children():
            if child is Panel and (child as Panel).mouse_filter != Control.MOUSE_FILTER_IGNORE:
                problems.append("Noninteractive HUD Panel captures mouse input")
    var title: Panel = shop.get("title_ui") as Panel
    if title == null:
        problems.append("Title menu missing")
    else:
        var found_button: bool = false
        for child in title.get_children():
            if child is Button and (child as Button).mouse_filter != Control.MOUSE_FILTER_IGNORE:
                found_button = true
        if not found_button:
            problems.append("Title menu lacks mouse-enabled buttons")
    _check_button_roles(shop, problems)
    _check_type_and_focus_tokens(shop, problems)
    _check_visual_feedback(shop, problems)
    # A successful UI activation emits one click, not a second click from
    # its transaction callback. A cancelled press emits none. The same
    # pressed signal is used by keyboard, mouse and mapped controllers.
    # Test the same pitch and cooldown helpers used by actual playback.
    var economy_rng: RandomNumberGenerator = shop.get("rng") as RandomNumberGenerator
    var audio_rng: RandomNumberGenerator = shop.get("ui_audio_rng") as RandomNumberGenerator
    var economy_state: int = economy_rng.state
    var audio_state: int = audio_rng.state
    var distinct_pitches: Dictionary = {}
    for sample in range(256):
        var pitch: float = float(shop.call("_next_ui_click_pitch"))
        if pitch < 0.96999 or pitch > 1.03001:
            problems.append("Ordinary UI click pitch outside permitted 3 percent range")
            break
        distinct_pitches[pitch] = true
    if distinct_pitches.size() < 2:
        problems.append("UI click pitch variation is not varying")
    if economy_rng.state != economy_state:
        problems.append("UI audio randomness changed the gameplay random sequence")
    audio_rng.state = audio_state
    var saved_kind: String = str(shop.get("ui_last_cue"))
    var saved_time: int = int(shop.get("ui_last_cue_ms"))
    shop.set("ui_last_cue", "error")
    shop.set("ui_last_cue_ms", 1000)
    if bool(shop.call("_ui_cue_allowed", "error", 1084, false)):
        problems.append("Repeated UI cue escaped the 85ms cooldown")
    if not bool(shop.call("_ui_cue_allowed", "error", 1085, false)):
        problems.append("UI cue must be accepted at cooldown boundary")
    if bool(shop.call("_ui_cue_allowed", "click", 1100, true)):
        problems.append("Generic click must not interrupt playing error cue")
    if not bool(shop.call("_ui_cue_allowed", "click", 1100, false)):
        problems.append("Click must recover after semantic cue ends")
    if bool(shop.call("_ui_cue_allowed", "unknown_cue", 1100, false)):
        problems.append("Unknown UI cue must be rejected")
    shop.set("ui_last_cue", "click")
    if not bool(shop.call("_ui_cue_allowed", "error", 1001, true)):
        problems.append("Error feedback must preempt a lower priority cue")
    shop.set("ui_last_cue", saved_kind)
    shop.set("ui_last_cue_ms", saved_time)
    var original_master: float = float(shop.get("master_volume"))
    var original_sfx: float = float(shop.get("sfx_volume"))
    var original_ui: float = float(shop.get("ui_volume"))
    var original_hover: bool = bool(shop.get("hover_sounds"))
    shop.set("master_volume", 1.0)
    shop.set("sfx_volume", 1.0)
    shop.set("ui_volume", 1.0)
    # Exercise hover with the real menu visible, not behind the intro splash.
    shop.call("_skip_splash")
    var probe: Button = shop.call("_button", title, "QA CLICK", Vector2.ZERO, Vector2(100, 40), func(): shop.call("_play_click"))
    if not probe.is_visible_in_tree():
        problems.append("Hover QA setup: title menu must be visible after skipping splash")
    # Optional mouse-only hover feedback is quiet, separately rate-limited,
    # and suppressed by mute, hidden/disabled buttons, or primary audio.
    var hover_button: Button = shop.get("hover_sound_button") as Button
    if hover_button == null:
        problems.append("Hover sound accessibility toggle missing")
    if bool(shop.call("_hover_preference", {})) or not bool(shop.call("_hover_preference", {"hover_sounds": true})) or bool(shop.call("_hover_preference", {"hover_sounds": false})):
        problems.append("Hover preference migration or explicit boolean state failed")
    var previous_hover_ms: int = int(shop.get("ui_last_hover_ms"))
    var previous_cue_ms: int = int(shop.get("ui_last_cue_ms"))
    shop.set("ui_last_hover_ms", 1000)
    shop.set("ui_last_cue_ms", 1000)
    shop.set("hover_sounds", false)
    if bool(shop.call("_hover_allowed", probe, 1300, false)):
        problems.append("Hover sounds must be off unless enabled")
    shop.set("hover_sounds", true)
    if not bool(shop.call("_hover_allowed", probe, 1250, false)):
        problems.append("Enabled hover must be accepted at cooldown boundary")
    if bool(shop.call("_hover_allowed", probe, 1249, false)) or bool(shop.call("_hover_allowed", probe, 1300, true)):
        problems.append("Hover cooldown or primary sound protection failed")
    probe.disabled = true
    if bool(shop.call("_hover_allowed", probe, 1300, false)):
        problems.append("Disabled button emitted hover feedback")
    probe.disabled = false
    probe.hide()
    if bool(shop.call("_hover_allowed", probe, 1300, false)):
        problems.append("Hidden button emitted hover feedback")
    probe.show()
    if not bool(shop.call("_hover_allowed", probe, 1300, false)):
        problems.append("Hover must recover when the button becomes visible again")
    title.hide()
    if bool(shop.call("_hover_allowed", probe, 1300, false)):
        problems.append("Hidden ancestor must suppress hover")
    title.show()
    shop.set("ui_volume", 0.0)
    if bool(shop.call("_hover_allowed", probe, 1300, false)):
        problems.append("UI mute did not suppress hover")
    shop.set("ui_volume", 1.0)
    shop.set("master_volume", 0.0)
    if bool(shop.call("_hover_allowed", probe, 1300, false)):
        problems.append("Master mute did not suppress hover")
    shop.set("master_volume", 1.0)
    shop.set("ui_last_hover_ms", previous_hover_ms)
    shop.set("ui_last_cue_ms", previous_cue_ms)
    shop.set("hover_sounds", false)
    if hover_button != null:
        shop.call("_refresh_hover_sound_button")
        hover_button.pressed.emit()
        if not bool(shop.get("hover_sounds")) or not hover_button.text.ends_with("ON"):
            problems.append("Hover toggle did not enable or refresh state")
        hover_button.pressed.emit()
        if bool(shop.get("hover_sounds")) or not hover_button.text.ends_with("OFF"):
            problems.append("Hover toggle did not disable or refresh state")
    var initial_clicks: int = int(shop.get("qa_click_count"))
    probe.button_down.emit()
    probe.button_up.emit()
    if int(shop.get("qa_click_count")) != initial_clicks:
        problems.append("Cancelled UI press must not emit click feedback")
    probe.pressed.emit()
    if int(shop.get("qa_click_count")) != initial_clicks + 1 or bool(shop.get("ui_action_active")):
        problems.append("UI activation must emit exactly one click and restore action state")
    shop.call("_play_click")
    if int(shop.get("qa_click_count")) != initial_clicks + 2:
        problems.append("Direct world action must retain click feedback")
    shop.set("ui_volume", 0.0)
    probe.pressed.emit()
    if int(shop.get("qa_click_count")) != initial_clicks + 2:
        problems.append("Muted sound effects must suppress button audio")
    shop.set("ui_volume", 1.0)
    var cues: Dictionary = shop.get("ui_cues")
    for kind in ["confirm", "cancel", "transition", "notification", "error", "achievement", "panel_open", "panel_close"]:
        if not cues.has(kind) or not cues[kind] is AudioStream:
            problems.append("Missing UI cue or fallback: " + kind)
        elif (cues[kind] as AudioStream).get_length() <= 0.0:
            problems.append("Empty UI cue: " + kind)
    var imported: Dictionary = shop.get("ui_media_loaded")
    # Fallback CI and full-media acceptance are separate gates. A missing
    # external pack is allowed in ordinary QA, but never in strict media QA.
    if OS.get_environment("LCG_REQUIRE_UI_MEDIA") == "1":
        var required: Array[String] = ["confirm", "cancel", "transition", "notification", "error", "achievement", "panel_open", "panel_close", "click_alt", "sale"]
        for role in required:
            if not imported.has(role):
                problems.append("Required licensed UI media did not load: " + role)
        if imported.size() != required.size():
            problems.append("Strict media QA expected all ten imported roles")
        if not bool(shop.call("_verify_bundled_ui_media")):
            problems.append("Strict media QA requires ten bundled streams and three byte-exact license records")
    for kind in imported:
        if kind == "click_alt":
            if (shop.get("ui_click_streams") as Array).size() < 2:
                problems.append("Imported click variant unavailable")
        elif kind == "sale":
            if not (shop.get("audio_sale") as AudioStreamPlayer).stream is AudioStreamOggVorbis:
                problems.append("Imported sale audio unavailable")
        elif not cues[kind] is AudioStreamOggVorbis:
            problems.append("Imported UI cue must supersede fallback: " + kind)
    var history: Array = shop.get("qa_cue_history")
    var before_cues: int = history.size()
    shop.call("_activate_ui_button", func():
        shop.call("_request_ui_cue", "confirm")
        shop.call("_request_ui_cue", "error")
        shop.call("_request_ui_cue", "click")
    )
    if history.size() != before_cues + 1 or history.back() != "error":
        problems.append("Highest-priority UI outcome must replace generic click")
    shop.set("qa_force_save_failure", true)
    shop.call("_activate_ui_button", Callable(shop, "_save_button"))
    if history.back() != "error":
        problems.append("Failed save must request error feedback")
    shop.set("qa_force_save_failure", false)
    shop.call("_activate_ui_button", Callable(shop, "_save_button"))
    if history.back() != "confirm":
        problems.append("Successful save must request confirmation feedback")
    before_cues = history.size()
    shop.set("ui_volume", 0.0)
    shop.call("_request_ui_cue", "achievement")
    if history.size() != before_cues:
        problems.append("Muted sound effects must suppress semantic cues")
    shop.set("ui_volume", 1.0)
    shop.set("sfx_volume", 0.0)
    before_cues = history.size()
    shop.call("_request_ui_cue", "confirm")
    if history.size() != before_cues + 1 or bool(shop.call("_sfx_enabled")):
        problems.append("UI volume must be independent from environmental sounds")
    shop.set("master_volume", 0.0)
    before_cues = history.size()
    shop.call("_request_ui_cue", "error")
    if history.size() != before_cues:
        problems.append("Master mute must silence UI cues")
    shop.set("master_volume", original_master)
    shop.set("sfx_volume", original_sfx)
    shop.set("ui_volume", original_ui)
    shop.set("hover_sounds", original_hover)
    shop.call("_refresh_hover_sound_button")
    shop.call("_apply_audio")
    probe.free()
    # Regression for an actual UI/gameplay integration fault:
    # F1 Help used to stop walking while the store day kept advancing.
    var help: Control = shop.get("help_ui") as Control
    if help == null:
        problems.append("Help UI unavailable for modal clock regression")
    else:
        help.visible = true
        if not bool(shop.call("_world_ui_blocks_gameplay")):
            problems.append("Help modal must freeze business time")
        help.visible = false
    var health: Control = shop.get("healthy_play") as Control
    if health != null:
        var health_panel: Panel = health.get("panel") as Panel
        if health_panel != null:
            health_panel.visible = true
            if not bool(shop.call("_world_ui_blocks_gameplay")):
                problems.append("Healthy play modal must freeze business time")
            health_panel.visible = false
    var privacy: Control = shop.get("privacy_safety") as Control
    if privacy != null:
        var privacy_panel: Panel = privacy.get("panel") as Panel
        if privacy_panel != null:
            privacy_panel.visible = true
            if not bool(shop.call("_world_ui_blocks_gameplay")):
                problems.append("Privacy modal must freeze business time")
            privacy_panel.visible = false
    var report: Control = shop.get("report_ui") as Control
    if report != null:
        report.visible = true
        if not bool(shop.call("_world_ui_blocks_gameplay")):
            problems.append("Daily report must freeze business time")
        report.visible = false

    # World prompts cannot remain active behind a menu, even when a caller
    # requests the desk directly rather than using the normal input path.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("picture_guides", true)
    shop.call("_buy_product", 0)
    shop.call("_refresh_ui")
    var world_marker: Label3D = shop.get("stock_wayfinder")
    var world_hint: Panel = shop.get("context_action_panel")
    var overview: Panel = shop.get("pictogram_panel")
    var desk: Panel = shop.get("desk_ui")
    if not world_marker.visible or not overview.visible:
        problems.append("Carrying a find must show world guidance")
    shop.call("_toggle_desk")
    if not desk.visible or world_marker.visible or world_hint.visible or overview.visible:
        problems.append("Shop desk must hide world guidance")
    if hud.is_visible_in_tree():
        problems.append("Shop desk must hide duplicate world HUD and crosshair")
    var local_notice: Label = shop.get("desk_notice_label") as Label
    var full_notice: String = "QA transaction notice\nKeep the complete explanation."
    shop.call("_message", full_notice)
    if local_notice == null or not local_notice.is_visible_in_tree() or not local_notice.text.contains("QA transaction notice"):
        problems.append("Desk must present transaction feedback inside the active panel")
    elif not local_notice.tooltip_text.contains(full_notice) or not (shop.get("notice_history") as Array).has(full_notice):
        problems.append("Desk notice must preserve its complete message and history")
    if not (shop.get("desk_stats") as Label).text.contains("DAY 1"):
        problems.append("Desk must retain the day number when world HUD is hidden")
    var previous_desk_text: bool = bool(shop.get("large_text"))
    var previous_desk_contrast: bool = bool(shop.get("high_contrast"))
    for enlarged in [false, true]:
        shop.set("large_text", enlarged)
        shop.set("high_contrast", enlarged)
        shop.call("_apply_accessibility")
        shop.call("_refresh_ui")
        if local_notice != null:
            var notice_rect: Rect2 = local_notice.get_rect()
            if not Rect2(Vector2.ZERO, desk.size).encloses(notice_rect):
                problems.append("Desk notice extends outside the panel: large=%s notice=%s panel=%s minimum=%s" % [enlarged, notice_rect, desk.size, local_notice.get_combined_minimum_size()])
            for control in desk.get_children():
                if control is Button and control.visible and notice_rect.intersects(control.get_rect()):
                    problems.append("Desk notice overlaps an interactive control: large=%s notice=%s button=%s rect=%s" % [enlarged, notice_rect, control.text, control.get_rect()])
            if notice_rect.size.y + 0.01 < local_notice.get_combined_minimum_size().y:
                problems.append("Desk notice clips the font's actual line height")
            if notice_rect.size.y < 39.99:
                problems.append("Desk notice must retain the reserved 40px row")
    shop.set("large_text", previous_desk_text)
    shop.set("high_contrast", previous_desk_contrast)
    shop.call("_apply_accessibility")
    shop.call("_refresh_ui")
    shop.call("_toggle_desk")
    if not world_marker.visible or not overview.visible:
        problems.append("Returning to world must restore carried item guidance")
    if not hud.is_visible_in_tree() or (local_notice != null and local_notice.is_visible_in_tree()):
        problems.append("Returning to world must restore HUD and hide desk notice")
    if (shop.get("hud_message") as Label).text != full_notice:
        problems.append("Switching between desk and world must preserve the current notice")
    for independent in [health, privacy]:
        if independent == null:
            continue
        var modal: Panel = independent.get("panel")
        if modal == null:
            continue
        modal.visible = true
        shop.call("_toggle_desk")
        if desk.visible:
            problems.append("Independent modal allowed underlying shop desk to open")
        # Exercise the same early-return branch as a real paused frame.
        shop.call("_process", 0.0)
        if world_marker.visible or world_hint.visible or overview.visible:
            problems.append("Independent modal retained stale world guidance")
        modal.visible = false
        shop.call("_refresh_ui")
        if not world_marker.visible or not overview.visible:
            problems.append("World guidance did not resume after modal closure")
    shop.call("_new_game")

    # Owner requirement: no fewer than sixteen intentional colors, actual
    # pictured cards and one world-space onboarding marker.
    var palette: Array = []
    # GDScript constants are not Node properties. Read constants from the script.
    var constants: Dictionary = shop.get_script().get_script_constant_map()
    if not constants.has("COZY_PALETTE"):
        problems.append("16-color visual system missing")
    else:
        palette = constants["COZY_PALETTE"]
        if palette.size() < 16:
            problems.append("At least sixteen explicit palette colors required")
        else:
            var unique_colors: Dictionary = {}
            for tone in palette:
                unique_colors[(tone as Color).to_html(false)] = true
            if unique_colors.size() < 16:
                problems.append("Sixteen palette entries must be visually distinct colors")
    var desk_rows: Array = shop.get("desk_rows")
    if desk_rows.size() != 9:
        problems.append("Nine illustrated cards expected without catalog migration")
    else:
        for index in range(desk_rows.size()):
            var entry: Dictionary = desk_rows[index]
            if not entry.has("card") or not entry.has("picture"):
                problems.append("Card " + str(index) + " missing background/image")
            if not entry.has("buy") or not entry.has("stock") or not entry.has("plus") or not entry.has("minus") or not entry.has("bulk"):
                problems.append("Card " + str(index) + " lost an interactive action")
    var arrow: Label3D = shop.get("tutorial_world_arrow") as Label3D
    if arrow == null or arrow.text.find("TAB") < 0:
        problems.append("World-space counter tutorial arrow missing")
    # Less like a spreadsheet: normal view hides advanced per-card controls,
    # carried item reveals STOCK, and first price lesson reveals +/- automatically.
    shop.call("_new_game")
    shop.call("_refresh_ui")
    var card_rows: Array = shop.get("desk_rows")
    var first: Dictionary = card_rows[0]
    if (first["minus"] as Button).visible or (first["plus"] as Button).visible or (first["bulk"] as Button).visible:
        problems.append("Default supplier cards should hide advanced pricing clutter")
    if (first["stock"] as Button).visible:
        problems.append("Stock should appear only for a carried item")
    _check_catalogue_targets(card_rows, "focus normal", problems)
    var normal_buy_rect: Rect2 = (first["buy"] as Button).get_rect()
    if normal_buy_rect.size.x < 134.99:
        problems.append("Primary BUY target should use the generous normal-mode slot")
    shop.call("_toggle_desk_advanced")
    _check_catalogue_targets(card_rows, "focus advanced", problems)
    if not (first["minus"] as Button).visible or not (first["bulk"] as Button).visible:
        problems.append("MORE must reveal the full unchanged economy actions")
    shop.call("_toggle_desk_advanced")
    # Default focus view contains only three pictured goods. Players can
    # explicitly request all nine items without losing any buy/price controls.
    var feature: Panel = shop.get("desk_feature_panel") as Panel
    var all_items: Button = shop.get("desk_show_all_button") as Button
    if feature == null or all_items == null or not feature.visible:
        problems.append("Three-card focus view and feature art must be available by default")
    if (card_rows[3]["card"] as Panel).visible:
        problems.append("Default catalogue should not overwhelm with nine cards")
    shop.call("_toggle_desk_show_all")
    if feature != null and feature.visible:
        problems.append("ALL 9 must hide the focus showcase")
    if not (card_rows[8]["card"] as Panel).visible:
        problems.append("ALL 9 must reveal all remaining products")
    _check_catalogue_targets(card_rows, "all nine normal", problems)
    shop.call("_toggle_desk_advanced")
    _check_catalogue_targets(card_rows, "all nine advanced", problems)
    shop.call("_toggle_desk_advanced")
    shop.call("_toggle_desk_show_all")
    if not (card_rows[0]["card"] as Panel).visible or (card_rows[5]["card"] as Panel).visible:
        problems.append("FOCUS must restore three illustrated cards")
    shop.set("carrying", 0)
    shop.call("_refresh_ui")
    if not (first["stock"] as Button).visible:
        problems.append("Carrying the first product must reveal its STOCK action")
    if not (first["buy"] as Button).get_rect().is_equal_approx(normal_buy_rect):
        problems.append("BUY target must stay in place when STOCK appears")
    if (first["stock"] as Button).size.x < 134.99:
        problems.append("Primary STOCK target should use the generous normal-mode slot")
    _check_catalogue_targets(card_rows, "focus carrying", problems)
    shop.set("carrying", -1)
    shop.set("tutorial_step", 3)
    shop.call("_refresh_ui")
    if not (first["plus"] as Button).visible:
        problems.append("Price tutorial must automatically show adjustment controls")
    _check_catalogue_targets(card_rows, "price tutorial", problems)
    var previous_large: bool = bool(shop.get("large_text"))
    var previous_contrast: bool = bool(shop.get("high_contrast"))
    shop.set("large_text", true)
    shop.set("high_contrast", true)
    shop.set("carrying", 0)
    shop.call("_toggle_desk_show_all")
    shop.call("_apply_accessibility")
    shop.call("_refresh_ui")
    _check_catalogue_targets(card_rows, "large text high contrast all nine", problems)
    shop.set("carrying", -1)
    shop.call("_toggle_desk_show_all")
    shop.set("large_text", previous_large)
    shop.set("high_contrast", previous_contrast)
    shop.call("_apply_accessibility")
    shop.call("_refresh_ui")
    # Page controls and the carried-product shortcut use the real desk.
    shop.call("_new_game")
    shop.set("tutorial_active", false)
    shop.set("control_practice_stage", 0)
    shop.set("desk_page", 0)
    shop.call("_toggle_desk")
    var prev_page: Button = shop.get("desk_prev_button") as Button
    var next_page: Button = shop.get("desk_next_button") as Button
    var page_up := InputEventKey.new()
    page_up.keycode = KEY_PAGEUP
    page_up.pressed = true
    var page_down := InputEventKey.new()
    page_down.keycode = KEY_PAGEDOWN
    page_down.pressed = true
    if not prev_page.disabled or next_page.disabled:
        problems.append("First catalogue page must disable PREV only")
    next_page.grab_focus()
    next_page.pressed.emit()
    if int(shop.get("desk_page")) != 1 or prev_page.disabled or next_page.disabled:
        problems.append("Middle catalogue page must offer both directions")
    if not bool(shop.call("_handle_desk_page_shortcut", page_down)) or int(shop.get("desk_page")) != 2:
        problems.append("Page Down did not reach final catalogue page")
    if not next_page.disabled or prev_page.disabled or root.gui_get_focus_owner() != prev_page:
        problems.append("Final catalogue page must disable NEXT and retain valid navigation focus")
    shop.call("_handle_desk_page_shortcut", page_down)
    if int(shop.get("desk_page")) != 2:
        problems.append("Catalogue shortcut wrapped unexpectedly")
    page_up.echo = true
    if bool(shop.call("_handle_desk_page_shortcut", page_up)):
        problems.append("Held page shortcut must not auto-repeat")
    page_up.echo = false
    var blocker: Panel = shop.get("help_ui") as Panel
    blocker.show()
    if bool(shop.call("_handle_desk_page_shortcut", page_up)) or int(shop.get("desk_page")) != 2:
        problems.append("Catalogue shortcut leaked through help modal")
    blocker.hide()
    shop.call("_handle_desk_page_shortcut", page_up)
    if int(shop.get("desk_page")) != 1:
        problems.append("Page Up failed to return to previous page")
    shop.call("_toggle_desk")
    if bool(shop.call("_handle_desk_page_shortcut", page_up)):
        problems.append("Catalogue shortcut must not act in world mode")
    shop.set("desk_page", 0)
    shop.set("desk_show_all", false)
    shop.set("carrying", 12)
    shop.call("_toggle_desk")
    var carried_stock: Button = card_rows[3]["stock"] as Button
    if int(shop.get("desk_page")) != 1 or not bool(shop.get("desk_show_all")) or not carried_stock.is_visible_in_tree() or root.gui_get_focus_owner() != carried_stock:
        problems.append("Reopening desk must reveal and focus the carried product's STOCK action")
    shop.set("carrying", -1)
    shop.call("_new_game")
    # Read-aloud must work from ALL panels, not only normal gameplay.
    # A prior regression swallowed F2 via the modal/shortcut early returns.
    var accessible_button: Button = Button.new()
    accessible_button.text = "LESS MOTION"
    accessible_button.tooltip_text = "Turns off cosmetic motion"
    var spoken_label: String = str(shop.call("_accessible_button_description", accessible_button))
    if not spoken_label.contains("LESS MOTION") or not spoken_label.contains("Turns off cosmetic motion"):
        problems.append("F2 explanation must include visible label and purpose")
    accessible_button.free()
    var volume_controls: Array = shop.get("volume_sliders")
    if volume_controls.size() != 5:
        problems.append("Five accessible volume sliders expected")
    else:
        var ui_slider: Range = volume_controls[4] as Range
        if str(ui_slider.get_meta("read_aloud_label", "")) != "UI SOUNDS":
            problems.append("UI volume slider must expose a readable label")
        var voice_slider: Range = volume_controls[3] as Range
        var original_slider_value: float = voice_slider.value
        voice_slider.value = 0.35
        var spoken_volume: String = str(shop.call("_accessible_range_description", voice_slider))
        if not spoken_volume.contains("VOICES") or not spoken_volume.contains("35 percent"):
            problems.append("F2 must describe a focused slider name and value")
        voice_slider.value = original_slider_value
    var f2: InputEventKey = InputEventKey.new()
    f2.keycode = KEY_F2
    f2.pressed = true
    var mapped_panel: Panel = shop.get("keyboard_ui") as Panel
    if mapped_panel == null:
        problems.append("Keyboard shortcut panel not present for F2 regression")
    else:
        mapped_panel.visible = true
        if not bool(shop.call("_handle_read_aloud_hotkey", f2)):
            problems.append("F2 read-aloud ignored in keyboard shortcut panel")
        mapped_panel.visible = false
    var bargain: Panel = shop.get("customer_bargain_ui") as Panel
    if bargain != null:
        bargain.visible = true
        if not bool(shop.call("_handle_read_aloud_hotkey", f2)):
            problems.append("F2 read-aloud ignored in customer bargaining modal")
        bargain.visible = false
    var other_key: InputEventKey = InputEventKey.new()
    other_key.keycode = KEY_R
    other_key.pressed = true
    if bool(shop.call("_handle_read_aloud_hotkey", other_key)):
        problems.append("Read-aloud handler must not swallow ordinary shortcuts")
    # Fresh shops should show their actual merchandise, not nine tiny floating
    # EMPTY price placards. Existing stocked shelves retain price information.
    shop.call("_new_game")
    var price_tags: Array = shop.get("price_tags")
    if price_tags.size() != 9:
        problems.append("Nine shelf price-tag nodes must still exist")
    else:
        for marker in price_tags:
            if (marker as Label3D).visible or not (marker as Label3D).text.is_empty():
                problems.append("Empty shop has a distracting floating stock placard")
        shop.call("_buy_product", 0)
        shop.call("_stock_from_desk", 0)
        if not (price_tags[0] as Label3D).visible or (price_tags[0] as Label3D).text.is_empty():
            problems.append("Stocked shelf must visibly show its price")
    _check_idle_desk_work(shop, problems)
    _check_catalogue_resource_reuse(shop, problems)
    _check_shared_hud_ray_query(shop, problems)
    _check_reading_modal_isolation(shop, problems)
    _check_ledger_render_budget(shop, problems)
    _check_paid_sale_vfx(shop, problems)
    _check_light_accent_events(shop, problems)
    _check_daily_goal_light(shop, problems)
    _check_featured_sparkle(shop, problems)
    _check_recommendation_border(shop, problems)
    _check_stock_dust(shop, problems)
    _check_collection_stars(shop, problems)
    _check_album_paper(shop, problems)
    _check_community_confetti(shop, problems)
    _check_window_ambient_motes(shop, problems)
    _check_button_press_motion(shop, problems)
    _check_readable_world_hud(shop, problems)
    _check_notice_slide(shop, problems)
    _check_album_fade(shop, problems)
    _check_motion_profiles(shop, problems)
    _check_stock_object_motion(shop, problems)
    _check_microinteraction_priority(shop, problems)
    _check_report_transition(shop, problems)
    _check_shelf_price_rails(shop, problems)
    _check_ledger_bookmark_transition(shop, problems)
    _check_shop_opening_transition(shop, problems)
    _check_shelf_wood_shader(shop, problems)
    _check_storefront_glass_shader(shop, problems)
    _check_storefront_metal_shader(shop, problems)
    _check_vintage_cloth_shader(shop, problems)
    _check_clothing_sample_rack(shop, problems)
    _check_display_textiles(shop, problems)
    _check_garment_sculpt(shop, problems)
    _check_textile_shelf_shadows(shop, problems)
    _check_merchandise_contacts(shop, problems)
    _check_textile_assortment(shop, problems)
    _check_layered_textile_display(shop, problems)
    _check_saved_textile_arrivals(shop, problems)
    _check_textile_transfer_persistence(shop, problems)
    _check_kitchen_assortment(shop, problems)
    _check_tech_assortment(shop, problems)
    _check_radio_assortment(shop, problems)
    _check_lamp_assortment(shop, problems)
    _check_shared_merchandise_frustums(shop, problems)
    _check_luggage_assortment(shop, problems)
    _check_extended_luggage_save(shop, problems)
    _check_furniture_assortment(shop, problems)
    _check_furniture_geometry_refinement(shop, problems)
    _check_book_assortment(shop, problems)
    _check_ceramic_assortment(shop, problems)
    _check_extended_ceramic_geometry(shop, problems)
    _check_toy_assortment(shop, problems)
    _check_floor_lamp_assortment(shop, problems)
    _check_fixture_geometry(shop, problems)
    _check_full_appearance_fixture_audit(shop, problems)
    _check_mixed_fixture_groups(shop, problems)
    _check_merchandising_risers(shop, problems)
    _check_retail_slot_prices(shop, problems)
    _check_adjustable_fixture(shop, problems)
    _check_size_aware_and_product_finish(shop, problems)
    _check_route_and_lamp_finish(shop, problems)
    await _check_retail_finish_presets(shop, problems)
    _check_fixture_finish_migration(shop, problems)
    await _check_interior_finishes(shop, problems)
    _check_decoration_preview(shop, problems)
    _check_decoration_style_sets(shop, problems)
    _check_decor_board_polish(shop, problems)
    await _check_accessory_presets(shop, problems)
    _check_environmental_details(shop, problems)
    _check_counter_botanical_accent(shop, problems)
    _check_licensed_furnishing_accents(shop, problems)
    _check_renovation_catalog(shop, problems)
    _check_owned_renovation_inventory(shop, problems)
    _check_retail_environment_balance(shop, problems)
    _check_interior_lamp_palettes(shop, problems)
    _check_material_highlight_profiles(shop, problems)
    _check_item_inspection(shop, problems)
    _check_item_cleaning(shop, problems)
    _check_item_repair(shop, problems)
    _check_restoration_quotes(shop, problems)
    _check_condition_visual_grades(shop, problems)
    _check_restoration_valuation_and_materials(shop, problems)
    _check_condition_pricing(shop, problems)
    _check_advanced_restoration_materials(shop, problems)
    _check_mat_wood_lamp_patina(shop, problems)
    _check_shell_restoration_profiles(shop, problems)
    _check_restoration_workbench(shop, problems)
    _check_restoration_progress_row(shop, problems)
    _check_restoration_lifecycle(shop, problems)
    _check_inventory_transfer_rollback(shop, problems)
    _check_procurement_durability(shop, problems)
    _check_checkout_durability(shop, problems)
    _check_advanced_business_durability(shop, problems)
    _check_multiday_business(shop, problems)
    _check_customer_demand_economy(shop, problems)
    _check_retail_demand_advice(shop, problems)
    _check_product_demand_history(shop, problems)
    _check_inventory_age_history(shop, problems)
    _check_product_analytics_ui(shop, problems)
    _check_merchandising_priority(shop, problems)
    _check_decoration_immediate_rollback(shop, problems)
    _check_decoration_integration(shop, problems)
    _check_modular_dividers(shop, problems)
    _check_coordinated_divider_finishes(shop, problems)
    _check_collectibles_case(shop, problems)
    await _check_furniture_showroom(shop, problems)
    _check_backroom_stock(shop, problems)
    await _check_backroom_room(shop, problems)
    await _check_live_backroom_expansion(shop, problems)
    await _check_backroom_storage_types(shop, problems)
    _check_packing_preparation(shop, problems)
    await _check_backroom_workstations(shop, problems)
    await _check_dispatch_trolley(shop, problems)
    _check_bulk_pickup_and_paper(shop, problems)
    _check_backroom_bins(shop, problems)
    _check_bulk_pallets(shop, problems)
    _check_backroom_surface_finishes(shop, problems)
    _check_weather_sidewalk_shader(shop, problems)
    _check_vfx_theme_library(shop, problems)
    _check_vfx_registry_lifecycle(shop, problems)
    _check_stock_opening_audio_sync(shop, problems)
    _check_checkout_achievement_audio_sync(shop, problems)
    _check_keepsake_community_audio_sync(shop, problems)
    _check_audio_visual_dispatch_timing(shop, problems)
    await _check_effect_pool_stress(shop, problems)
    _check_particle_geometry_buffers(shop, problems)
    _check_integrated_vfx_save_resume(shop, problems)
    _check_ledger_cash_flow(shop, problems)
    _check_display_stock_visualization(shop, problems)
    _check_market_visualization(shop, problems)
    _check_customer_insight(shop, problems)
    _check_customer_memory_view(shop, problems)
    _check_day_overview(shop, problems)
    _check_world_overview(shop, problems)
    _check_event_overview(shop, problems)
    _check_ledger_integration_stress(shop, problems)
    # Main menu must not overwhelm new players with every secondary action.
    shop.call("_set_title_extras", false)
    var front_actions: Array = shop.get("title_primary_buttons")
    var optional_actions: Array = shop.get("title_extra_buttons")
    var more_button: Button = shop.get("title_more_button") as Button
    if front_actions.size() < 3 or optional_actions.size() < 3 or more_button == null:
        problems.append("Minimal main-menu page and optional subpage are missing")
    else:
        for control in optional_actions:
            if (control as Control).visible:
                problems.append("Secondary title action shown on first page")
        shop.call("_set_title_extras", true)
        if not (optional_actions[0] as Control).visible or (front_actions[1] as Control).visible:
            problems.append("MORE page must replace primary title choices")
        shop.call("_set_title_extras", false)
    # Pacing: next-day category is an actual deterministic demand rotation,
    # rather than a random event falsely promised to the player.
    var tomorrow: String = str(shop.call("_tomorrow_preview", 2))
    if not tomorrow.contains("DAY 2") or not tomorrow.contains("Home & Books"):
        problems.append("Daily report must preview the real next featured category")
    var visits: Array = shop.get("customer_visit_counts")
    if visits.size() != 6:
        problems.append("Six shopper visit counters must persist across days")
    if not problems.is_empty():
        for problem in problems:
            push_error("QA UI INPUT FAILED: " + problem)
        quit(1)
    else:
        print("QA UI INPUT PASSED: HUD click-through, interactive controls, F1/health/privacy/report modal game-clock guard")
        quit(0)
