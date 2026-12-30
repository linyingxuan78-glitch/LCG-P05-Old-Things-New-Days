extends Control
## Low-frequency, picture-first resale incidents. Original scenarios inspired by
## documented second-hand retail processes, NOT verbatim retellings of real people.
## This adds no online features, tracking, advertising or paid dependencies.
##
## Parent shop remains authoritative for cash, stock, day expenses and save data.
## All event decisions persist atomically in the existing crash-safe save payload.

const MAX_BACKROOM: int = 8
const MAX_GOODWILL: int = 12
const CASES: Array[Dictionary] = [
    {"id":"textile_surplus", "title":"EXTRA CLOTHES", "prompt":"The textile recycler cannot collect today.\nA free rack may help, but not everything gets taken.", "sku":25, "picture":"rack",
        "options":[{"name":"FREE RACK", "icon":"rack", "hint":"Let neighbours take clothes for free. It may not clear the whole pile."},
                   {"name":"KEEP BOX", "icon":"box", "hint":"Keep the spare clothes for another day; they take storage room."}]},
    {"id":"appliance_check", "title":"CHECK A USED ITEM", "prompt":"A second-hand appliance needs a proper check.\nDo not put an untested item straight onto the shelf.", "sku":5, "picture":"check",
        "options":[{"name":"CHECK  $2", "icon":"check", "hint":"Pay for an inspection; only a passing item may go on sale."},
                   {"name":"SET ASIDE", "icon":"box", "hint":"Do not sell an untested appliance. Store it separately."}]},
    {"id":"private_keepsake", "title":"PRIVATE KEEPSAKE", "prompt":"A donated box includes a personal keepsake.\nIt is not a normal item for sale.", "sku":1, "picture":"return",
        "options":[{"name":"RETURN", "icon":"return", "hint":"Use the store's return-to-owner procedure without exposing private details."},
                   {"name":"SAFE KEEP", "icon":"box", "hint":"Keep the item secure while checking who it belongs to."}]},
    {"id":"missing_price", "title":"MISSING PRICE", "prompt":"An item has lost its price label.\nCheck the price before selling it.", "sku":24, "picture":"check",
        "options":[{"name":"CHECK TAG", "icon":"check", "hint":"Verify and restore the store's price information."},
                   {"name":"HOLD ITEM", "icon":"box", "hint":"Take the item off sale until the price can be checked."}]},
    {"id":"mixed_donation", "title":"SORT A DONATION", "prompt":"A delivery mixes usable clothing with items\nthat need sorting. There may be one good bundle.", "sku":25, "picture":"sort",
        "options":[{"name":"SORT  $2", "icon":"sort", "hint":"Spend $2 to check and organise; add the usable bundle only if shelf room remains."},
                   {"name":"DECLINE", "icon":"return", "hint":"Politely refuse this unprocessed batch; no surprise fine."}]},
    {"id":"blocked_aisle", "title":"CLEAR THE WALKWAY", "prompt":"Boxes are blocking a display and access path.\nMake room before more shoppers arrive.", "sku":16, "picture":"broom",
        "options":[{"name":"CLEAR  $1", "icon":"broom", "hint":"Pay a small handling cost to clear the walking route."},
                   {"name":"LATER", "icon":"box", "hint":"Leave the display blocked for now; some shoppers may be discouraged."}]},
    {"id":"furniture_repair", "title":"FIX OR REUSE", "prompt":"A used chair needs repair before it can sell.\nA repaired item still needs room on the shelf.", "sku":24, "picture":"repair",
        "options":[{"name":"REPAIR  $4", "icon":"repair", "hint":"Pay for safe repair. Display only if enough shelf space exists."},
                   {"name":"REUSE PARTS", "icon":"sort", "hint":"Put the damaged item aside for reuse; don't falsely label it as repaired."}]}
]
const ICON_PATH: String = "res://assets/ui_story_icons/%s.svg"

var shop: Node3D
var active_id: String = ""
var handled: bool = false
var backroom_boxes: int = 0
var goodwill: int = 0
var outcome_summary: String = ""
var panel_choice_consumed: bool = false
var result_save_pending: bool = false
var panel: Panel
var item_picture: TextureRect
var action_icon: TextureRect
var heading: Label
var explanation: Label
var outcome: Label
var outcome_picture: TextureRect
var outcome_number: Label
var stat_labels: Array[Label] = []
var first: Button
var second: Button
var done_button: Button
var speech_button: Button
var zoom_button: Button
var detail_scroll: ScrollContainer
var detail_body: Label
var detail_heading: Label
var stat_icons: Array[TextureRect] = []
var compact_rects: Dictionary = {}
var speech_used: bool = false
var return_to_desk: bool = true
var entry_button: Button

func configure(owner: Node3D) -> void:
    shop = owner
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_ui()

func _icon(name: String) -> Texture2D:
    return load(ICON_PATH % name) as Texture2D

func _build_ui() -> void:
    panel = shop.call("_panel", self, Vector2.ZERO, Vector2(750, 526), Color(0.055, 0.125, 0.115, 0.99)) as Panel
    shop.call("_center_panel", panel)
    heading = shop.call("_text", panel, Vector2(25, 20), Vector2(565, 48), 30, Color("f7ebcf")) as Label
    speech_button = shop.call("_button", panel, "READ", Vector2(602, 20), Vector2(120, 54), Callable(self, "_speak_event")) as Button
    speech_button.icon = _icon("speaker")
    speech_button.add_theme_constant_override("icon_max_width", 28)
    speech_button.tooltip_text = "Listen to this event and both choices (English system voice)"
    item_picture = TextureRect.new()
    item_picture.position = Vector2(44, 86)
    item_picture.size = Vector2(176, 176)
    item_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    item_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    item_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(item_picture)
    action_icon = TextureRect.new()
    action_icon.position = Vector2(225, 83)
    action_icon.size = Vector2(67, 67)
    action_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    action_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    action_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(action_icon)
    explanation = shop.call("_text", panel, Vector2(296, 92), Vector2(417, 107), 19, Color("f5f3df")) as Label
    explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    # Visible quantities and three distinct pictograms reduce reliance on prose.
    for i in range(3):
        var icon_node := TextureRect.new()
        icon_node.position = Vector2(242 + i * 157, 213)
        icon_node.size = Vector2(35, 35)
        icon_node.texture = _icon(["cash","box","care"][i])
        icon_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        icon_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
        panel.add_child(icon_node)
        stat_icons.append(icon_node)
    # Three numeric boxes are anchored to their own pictograms.
    for i in range(3):
        var number_label: Label = shop.call("_text", panel, Vector2(281 + i * 157, 212), Vector2(108, 46), 23, Color("f3e8c5")) as Label
        number_label.autowrap_mode = TextServer.AUTOWRAP_OFF
        stat_labels.append(number_label)
    first = shop.call("_button", panel, "OPTION 1", Vector2(34, 294), Vector2(327, 111), Callable(self, "_choose").bind(0)) as Button
    second = shop.call("_button", panel, "OPTION 2", Vector2(388, 294), Vector2(327, 111), Callable(self, "_choose").bind(1)) as Button
    for control in [first, second]:
        control.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
        control.add_theme_constant_override("icon_max_width", 78)
        control.add_theme_constant_override("h_separation", 12)
        control.add_theme_font_size_override("font_size", 22)
        control.set_meta("ui_original_font_size", 22)
    # Consequences are shown as a LARGE ACTION PICTURE + LARGE NUMBER first.
    # Explanatory text is optional supporting context for readers.
    outcome_picture = TextureRect.new()
    outcome_picture.position = Vector2(293, 287)
    outcome_picture.size = Vector2(60, 60)
    outcome_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    outcome_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    outcome_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(outcome_picture)
    outcome_picture.visible = false
    outcome_number = shop.call("_text", panel, Vector2(365, 290), Vector2(130, 60), 39, Color("f5e0ac")) as Label
    outcome_number.autowrap_mode = TextServer.AUTOWRAP_OFF
    outcome_number.visible = false
    outcome = shop.call("_text", panel, Vector2(50, 358), Vector2(655, 78), 19, Color("f5e0ac")) as Label
    outcome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    outcome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    outcome.visible = false
    done_button = shop.call("_button", panel, "BACK", Vector2(286, 448), Vector2(178, 52), Callable(self, "_close")) as Button
    done_button.icon = _icon("return")
    done_button.add_theme_constant_override("icon_max_width", 38)
    zoom_button = shop.call("_button",panel,"200%: OFF",Vector2(34,448),Vector2(190,52),Callable(self,"_toggle_zoom"),"navigation") as Button
    zoom_button.tooltip_text = "Toggle 200 percent text for the shop desk and decisions."
    for control in [heading,speech_button,item_picture,action_icon,explanation,first,second,outcome_picture,outcome_number,outcome,done_button,zoom_button] + stat_icons + stat_labels:
        compact_rects[control] = control.get_rect()
        if control is Label or control is Button:
            control.set_meta("trade_offer_scalable",true)
    detail_scroll = ScrollContainer.new()
    detail_scroll.name = "TradeOfferText"
    detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    detail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
    detail_scroll.focus_mode = Control.FOCUS_ALL
    detail_scroll.draw_focus_border = true
    detail_scroll.clip_contents = true
    detail_scroll.set_meta("trade_offer_scroll",true)
    panel.add_child(detail_scroll)
    detail_scroll.focus_entered.connect(_announce_detail_focus)
    detail_scroll.get_v_scroll_bar().focus_mode = Control.FOCUS_NONE
    detail_scroll.get_h_scroll_bar().focus_mode = Control.FOCUS_NONE
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var inset := MarginContainer.new()
    inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for side in ["left","right","top","bottom"]:
        inset.add_theme_constant_override("margin_" + side,12)
    detail_scroll.add_child(inset)
    inset.add_child(column)
    # Keep the enlarged heading in the scroll column; wrapping cannot push
    # the fixed READ/zoom row into the title, even with a taller font.
    detail_heading = shop.call("_text",column,Vector2.ZERO,Vector2.ZERO,30,Color("f7ebcf")) as Label
    detail_heading.name = "IncidentTitle"
    detail_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail_heading.set_meta("trade_offer_scalable",true)
    detail_heading.clip_text = false
    detail_body = shop.call("_text",column,Vector2.ZERO,Vector2.ZERO,19,Color("f5f3df")) as Label
    detail_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail_body.add_theme_constant_override("line_spacing",8)
    detail_body.set_meta("trade_offer_scalable",true)
    detail_body.clip_text = false
    var end_padding := Control.new()
    end_padding.custom_minimum_size = Vector2(0,20)
    end_padding.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(end_padding)
    # Reuse the existing trade-reader keyboard/controller scroll and focus
    # routing, while _menu_context_text still delegates to the incident.
    panel.set_meta("trade_offer_body",detail_body)
    panel.set_meta("trade_offer_heading",heading)
    detail_scroll.visible = false
    panel.visible = false

func _announce_detail_focus() -> void:
    if is_open() and detail_scroll.is_visible_in_tree() and bool(shop.get("spoken_ui")):
        shop.call("_speak_short",accessible_context_text() + " Left or right scrolls the text. Tab changes focus.")

func _set_event_rect(control: Control, rect: Rect2) -> void:
    control.custom_minimum_size = Vector2.ZERO
    control.position = rect.position
    control.size = rect.size

func _detail_event_text() -> String:
    var resources := "Cash: $%d   |   Stored boxes: %d/%d   |   Neighbour goodwill: %d/%d" % [int(shop.get("cash")),backroom_boxes,MAX_BACKROOM,goodwill,MAX_GOODWILL]
    if panel_choice_consumed:
        var warning := "SAVE FAILED — CHECK STORAGE\nYour choice is already applied. Retry saving without repeating it.\n\n" if result_save_pending else "STORE RESULT\n\n"
        return warning + outcome_summary + "\n" + outcome_number.tooltip_text + "\n\n" + resources
    var case_id: String = str(_current_case().get("id",""))
    return explanation.text + "\n\n" + resources + "\n\n" + _choice_readout(first,case_id,0) + "\n\n" + _choice_readout(second,case_id,1)

func _layout_event(reset_scroll: bool = false) -> void:
    if detail_scroll == null:
        return
    var expanded: bool = bool(shop.get("desk_zoom_200"))
    var extent := Vector2(1160,690) if expanded else Vector2(750,526)
    panel.custom_minimum_size = extent
    panel.size = extent
    shop.call("_center_panel",panel)
    zoom_button.text = "200%: ON" if expanded else "200%: OFF"
    # Focus and action controls remain separate from scrollable explanation.
    shop.call("_apply_accessibility_node",panel)
    detail_scroll.visible = expanded
    heading.visible = not expanded
    explanation.visible = not expanded
    action_icon.visible = not expanded or not panel_choice_consumed
    for group in [stat_icons,stat_labels]:
        for control in group:
            control.visible = not expanded
    outcome.visible = panel_choice_consumed and not expanded
    outcome_picture.visible = panel_choice_consumed
    outcome_number.visible = panel_choice_consumed
    if not expanded:
        for control in compact_rects:
            _set_event_rect(control,compact_rects[control])
        return
    # Do not resize to compact rectangles at doubled font size first: that
    # can temporarily wrap the heading and inflate its minimum height.
    _set_event_rect(speech_button,Rect2(24,12,550,72))
    _set_event_rect(zoom_button,Rect2(586,12,550,72))
    _set_event_rect(item_picture,Rect2(24,112,176,176))
    _set_event_rect(action_icon,Rect2(78,300,67,67))
    _set_event_rect(outcome_picture,Rect2(24,320,70,70))
    _set_event_rect(outcome_number,Rect2(100,320,104,82))
    _set_event_rect(detail_scroll,Rect2(220,96,916,498 if panel_choice_consumed else 394))
    _set_event_rect(first,Rect2(24,502,550,88))
    _set_event_rect(second,Rect2(586,502,550,88))
    _set_event_rect(done_button,Rect2(24,606,1112,64))
    detail_heading.text = heading.text
    # Prioritize save failure above all other text.
    detail_heading.visible = not panel_choice_consumed
    var complete_text: String = _detail_event_text()
    if detail_body.text != complete_text or reset_scroll:
        detail_body.text = complete_text
        detail_scroll.scroll_vertical = 0
        detail_scroll.set_deferred("scroll_vertical",0)

func _toggle_zoom() -> void:
    if not is_open():
        return
    shop.set("desk_zoom_200",not bool(shop.get("desk_zoom_200")))
    shop.call("_layout_desk_zoom")
    shop.call("_apply_accessibility_node",shop.get("desk_ui"))
    shop.call("_refresh_trade_offer_layouts")
    _layout_event(true)
    shop.call("_focus_menu_controls",panel,zoom_button.text)
    shop.call("_save_audio_settings")

func reset_state() -> void:
    active_id = ""
    handled = false
    backroom_boxes = 0
    goodwill = 0
    outcome_summary = ""
    panel_choice_consumed = false
    result_save_pending = false
    speech_used = false
    if panel != null:
        panel.visible = false
    refresh_entry()

func new_day(day_number: int, sales: int) -> void:
    # Events are optional, at most one every third business day, never on day 1/2.
    active_id = ""
    handled = false
    outcome_summary = ""
    if day_number >= 3 and day_number % 3 == 0:
        var sequence_index: int = (int(day_number / 3) - 1) % CASES.size()
        active_id = str(CASES[sequence_index]["id"])
        if active_id == "textile_surplus":
            backroom_boxes = mini(MAX_BACKROOM, backroom_boxes + 2)
    refresh_entry()

func export_state() -> Dictionary:
    return {"active_id":active_id,"handled":handled,"boxes":backroom_boxes,
        "goodwill":goodwill,"outcome":outcome_summary}

func import_state(data: Variant, day_number: int, sales: int) -> void:
    if not (data is Dictionary) or (data as Dictionary).is_empty():
        # Backwards-compatible: older saves have no incident state.
        new_day(day_number, sales)
        return
    var state: Dictionary = data as Dictionary
    var candidate: String = str(state.get("active_id", ""))
    active_id = candidate if _find_case(candidate) >= 0 else ""
    handled = bool(state.get("handled", false))
    backroom_boxes = clampi(int(state.get("boxes", 0)), 0, MAX_BACKROOM)
    goodwill = clampi(int(state.get("goodwill", 0)), 0, MAX_GOODWILL)
    outcome_summary = str(state.get("outcome", "")).substr(0, 180)
    refresh_entry()

func _find_case(id: String) -> int:
    for i in range(CASES.size()):
        if str(CASES[i]["id"]) == id:
            return i
    return -1

func _current_case() -> Dictionary:
    var index: int = _find_case(active_id)
    if index >= 0 and not handled:
        return CASES[index]
    if backroom_boxes > 0:
        return {"id":"backroom_cleanup", "title":"CLEAR STORED BOXES", "sku":25,
            "picture":"box", "prompt":"Old boxes need space.\nYou can try a free rack or arrange reuse.",
            "options":[{"name":"FREE RACK", "icon":"rack", "hint":"Some clothes may be taken; no guaranteed result."},
                       {"name":"REUSE  $1", "icon":"sort", "hint":"Pay $1 to clear one old box through local reuse."}]}
    return {}

func refresh_entry() -> void:
    var available: bool = not _current_case().is_empty()
    if shop != null:
        shop.call("_refresh_sorting_display", backroom_boxes, available)
    if entry_button == null:
        return
    entry_button.disabled = not available
    entry_button.text = "SORT" if available else "SORT -"
    entry_button.tooltip_text = "Picture-first optional second-hand decision" if available else "No boxes or decisions waiting today"

func is_open() -> bool:
    return panel != null and panel.visible

func open(from_world: bool = false) -> void:
    if shop == null or not bool(shop.get("playing")) or bool(shop.get("paused")) or is_open() or _current_case().is_empty():
        return
    var desk: Panel = shop.get("desk_ui") as Panel
    if desk == null:
        return
    if from_world:
        if not bool(shop.call("_can_use_sorting_display")):
            return
    elif not desk.visible:
        return
    return_to_desk = not from_world
    result_save_pending = false
    desk.visible = false
    panel.visible = true
    panel_choice_consumed = false
    speech_used = false
    shop.call("_refresh_tutorial_ui")
    _refresh_panel()
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    shop.call("_focus_menu_controls", panel, "BACK")

func _refresh_panel() -> void:
    var entry: Dictionary = _current_case()
    if entry.is_empty():
        _close()
        return
    heading.text = str(entry["title"])
    explanation.text = str(entry["prompt"])
    # No subscription or online API. If an English OS voice is absent, icon
    # controls still work and the speaker is visibly unavailable.
    speech_button.disabled = DisplayServer.tts_get_voices_for_language("en").is_empty()
    item_picture.texture = load("res://assets/product_previews_v0162/product_%02d.png" % int(entry["sku"])) as Texture2D
    action_icon.texture = _icon(str(entry["picture"]))
    _refresh_stats()
    first.visible = true
    second.visible = true
    outcome.visible = false
    outcome_picture.visible = false
    outcome_number.visible = false
    var buttons: Array[Button] = [first, second]
    for i in range(2):
        var data: Dictionary = (entry["options"] as Array)[i]
        buttons[i].text = str(data["name"])
        buttons[i].icon = _icon(str(data["icon"]))
        var reason: String = _choice_unavailable_reason(str(entry["id"]),i)
        buttons[i].tooltip_text = str(data["hint"]) + (" Unavailable: " + reason if not reason.is_empty() else "")
        buttons[i].disabled = not reason.is_empty()
    done_button.text = "BACK"
    done_button.tooltip_text = "Return without making a decision."
    speech_button.tooltip_text = "English system voice unavailable. Read the visible event and choices." if speech_button.disabled else "Read this event, both choices and current resources."
    _layout_event(true)

func _refresh_stats() -> void:
    if stat_labels.size() != 3:
        return
    stat_labels[0].text = "$%d" % int(shop.get("cash"))
    stat_labels[1].text = "%d/%d" % [backroom_boxes, MAX_BACKROOM]
    stat_labels[2].text = "%d/%d" % [goodwill, MAX_GOODWILL]

func _has_shelf_space(index: int) -> bool:
    return int(shop.call("_delivery_space", index)) >= 1

func _choice_unavailable_reason(case_id: String, option: int) -> String:
    if option == 1 and case_id == "backroom_cleanup" and int(shop.get("cash")) < 1:
        return "Requires 1 dollar in cash."
    if option != 0:
        return ""
    var cost: int = 0
    var sku: int = -1
    match case_id:
        "appliance_check":
            cost = 2
            sku = 5
        "mixed_donation":
            cost = 2
            sku = 25
        "blocked_aisle":
            cost = 1
        "furniture_repair":
            cost = 4
            sku = 24
    if cost > 0 and int(shop.get("cash")) < cost:
        return "Requires %d dollars in cash." % cost if cost != 1 else "Requires 1 dollar in cash."
    if sku >= 0 and not _has_shelf_space(sku):
        return "No room on the display shelf."
    return ""

func _can_choose(case_id: String, option: int) -> bool:
    return _choice_unavailable_reason(case_id,option).is_empty()

func _charge(amount: int) -> void:
    shop.set("cash", int(shop.get("cash")) - amount)
    shop.set("day_cost", int(shop.get("day_cost")) + amount)

func _display_one(index: int) -> void:
    var inventory: Array = shop.get("stock")
    inventory[index] = int(inventory[index]) + 1
    shop.call("_refresh_shelf", int(shop.call("_product_shelf", index)))

func _try_free_rack() -> int:
    # Not a guaranteed outcome: some clothes may remain despite free pricing.
    var count: int = mini(backroom_boxes, posmod(int(shop.get("day")) + int(shop.get("total_sales")), 3))
    backroom_boxes -= count
    if count > 0:
        goodwill = mini(MAX_GOODWILL, goodwill + 1)
    return count

func _choose(option: int) -> void:
    # The result screen is a hard one-shot guard, even if backroom cleanup
    # becomes available immediately after resolving today\u0027s main incident.
    if panel_choice_consumed or not is_open() or option < 0 or option > 1:
        return
    var entry: Dictionary = _current_case()
    if entry.is_empty() or not _can_choose(str(entry["id"]), option):
        return
    var kind: String = str(entry["id"])
    var result: String = ""
    var old_cash: int = int(shop.get("cash"))
    var old_boxes: int = backroom_boxes
    var old_goodwill: int = goodwill
    match kind:
        "textile_surplus","backroom_cleanup":
            if option == 0:
                var taken: int = _try_free_rack()
                result = "%d box(es) taken. %d remain.\nFree does not always mean collected." % [taken, backroom_boxes]
            elif kind == "backroom_cleanup":
                _charge(1)
                backroom_boxes = maxi(0, backroom_boxes - 1)
                result = "1 box sent to reuse.\nCosts $1, no automatic sale."
            else:
                result = "Boxes kept safely.\nThey still occupy backroom space."
        "appliance_check":
            if option == 0:
                _charge(2)
                if int(shop.get("day")) % 2 == 0:
                    _display_one(5)
                    goodwill = mini(MAX_GOODWILL, goodwill + 1)
                    result = "Check passed. 1 tested appliance displayed."
                else:
                    backroom_boxes = mini(MAX_BACKROOM, backroom_boxes + 1)
                    result = "Check found a fault. Not for sale."
            else:
                backroom_boxes = mini(MAX_BACKROOM, backroom_boxes + 1)
                result = "Untested item stored. Nothing unsafe sold."
        "private_keepsake":
            if option == 0:
                goodwill = mini(MAX_GOODWILL, goodwill + 2)
                result = "Keepsake returned through a private process."
            else:
                backroom_boxes = mini(MAX_BACKROOM, backroom_boxes + 1)
                result = "Private item safely stored, not for sale."
        "missing_price":
            if option == 0:
                goodwill = mini(MAX_GOODWILL, goodwill + 1)
                result = "Price label checked before sale."
            else:
                backroom_boxes = mini(MAX_BACKROOM, backroom_boxes + 1)
                result = "Unpriced item moved off the shop floor."
        "mixed_donation":
            if option == 0:
                _charge(2)
                _display_one(25)
                goodwill = mini(MAX_GOODWILL, goodwill + 1)
                result = "1 usable clothes bundle sorted and displayed."
            else:
                result = "Unsorted batch politely declined."
        "blocked_aisle":
            if option == 0:
                _charge(1)
                goodwill = mini(MAX_GOODWILL, goodwill + 1)
                result = "Walkway cleared for everyone."
            else:
                goodwill = maxi(0, goodwill - 1)
                result = "Display remains awkward to reach."
        "furniture_repair":
            if option == 0:
                _charge(4)
                _display_one(24)
                goodwill = mini(MAX_GOODWILL, goodwill + 1)
                result = "1 repaired chair is ready for sale."
            else:
                backroom_boxes = maxi(0, backroom_boxes - 1)
                result = "Damaged item set aside for parts; not sold."
        _:
            return
    if kind != "backroom_cleanup":
        handled = true
    outcome_summary = result
    panel_choice_consumed = true
    _refresh_stats()
    first.visible = false
    second.visible = false
    explanation.text = "STORE RESULT"
    action_icon.texture = _icon("care" if goodwill > 0 else "check")
    outcome.text = result
    outcome.visible = true
    # Present the metric that actually changed. A free Set Aside action
    # can add a box without spending cash.
    var change: int = 0
    var result_icon: String = str((entry["options"] as Array)[option]["icon"])
    var box_delta: int = backroom_boxes - old_boxes
    var cash_spent: int = old_cash - int(shop.get("cash"))
    var goodwill_delta: int = goodwill - old_goodwill
    # Keep one primary pictogram, but describe every changed resource in
    # the tooltip, enlarged result and spoken context, including combined fees.
    var changes: Array[String] = []
    if box_delta != 0:
        changes.append("Stored boxes %s by %d." % ["increased" if box_delta > 0 else "decreased",absi(box_delta)])
    if cash_spent != 0:
        changes.append("Cash %s by %d %s." % ["decreased" if cash_spent > 0 else "increased",absi(cash_spent),"dollar" if absi(cash_spent) == 1 else "dollars"])
    if goodwill_delta != 0:
        changes.append("Neighbour goodwill %s by %d." % ["increased" if goodwill_delta > 0 else "decreased",absi(goodwill_delta)])
    var boxes_primary: bool = kind in ["textile_surplus","backroom_cleanup"] or (cash_spent == 0 and box_delta != 0)
    if boxes_primary:
        change = absi(box_delta)
        result_icon = "box"
    elif cash_spent != 0:
        change = absi(cash_spent)
        result_icon = "cash"
    elif goodwill_delta != 0:
        change = absi(goodwill_delta)
        result_icon = "care"
    if changes.is_empty():
        changes.append("Stored boxes unchanged." if boxes_primary else "No change to cash, stored boxes or neighbour goodwill.")
    var detail: String = " ".join(changes)
    outcome_picture.texture = _icon(result_icon)
    outcome_number.text = str(change)
    outcome_number.tooltip_text = detail
    outcome_picture.visible = true
    outcome_number.visible = true
    done_button.text = "CONTINUE"
    speech_button.tooltip_text = "Listen to the decision result"
    # A choice is applied once in memory. Never silently dismiss a result
    # whose save failed, and never reapply the choice during a save retry.
    result_save_pending = true
    _retry_result_save()
    shop.call("_refresh_ui")
    shop.call("_focus_menu_controls", panel, done_button.text)
    if bool(shop.get("spoken_ui")) and not result_save_pending:
        shop.call("_speak_short", accessible_context_text())

func _retry_result_save() -> bool:
    if not result_save_pending:
        return true
    if not bool(shop.call("_save_game")):
        explanation.text = "SAVE FAILED — CHECK STORAGE"
        done_button.text = "RETRY SAVE"
        done_button.tooltip_text = "Your choice is already applied. Retry saving without repeating it."
        _layout_event(true)
        shop.call("_focus_menu_controls", panel, "RETRY SAVE")
        if bool(shop.get("spoken_ui")):
            shop.call("_speak_short", accessible_context_text())
        return false
    result_save_pending = false
    explanation.text = "STORE RESULT"
    done_button.text = "CONTINUE"
    done_button.tooltip_text = "Return without repeating this choice."
    _layout_event(true)
    return true

func _close() -> void:
    if panel == null or not panel.visible:
        return
    if result_save_pending and not _retry_result_save():
        return
    panel.visible = false
    panel_choice_consumed = false
    if speech_used and not bool(shop.get("qa_mode")):
        DisplayServer.tts_stop()
    speech_used = false
    if shop != null and bool(shop.get("playing")) and not bool(shop.get("paused")):
        (shop.get("desk_ui") as Panel).visible = return_to_desk
        shop.call("_refresh_ui")
        shop.call("_refresh_tutorial_ui")
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if return_to_desk else Input.MOUSE_MODE_CAPTURED
        if return_to_desk:
            shop.call("_focus_menu_controls", shop.get("desk_ui"), "SORT")

func _choice_readout(button: Button, case_id: String, option: int) -> String:
    var detail: String = button.text + ". " + button.tooltip_text
    if button.disabled:
        var reason: String = _choice_unavailable_reason(case_id,option)
        if not detail.contains("Unavailable"):
            detail += ". Unavailable."
        if not reason.is_empty() and not detail.contains(reason):
            detail += " " + reason
    else:
        detail += " Available." if detail.ends_with(".") else ". Available."
    return detail

func accessible_context_text() -> String:
    var cash_amount: int = int(shop.get("cash"))
    var stats: String = "Cash: %d %s. Stored boxes: %d of %d. Neighbour goodwill: %d of %d." % [cash_amount,"dollar" if cash_amount==1 else "dollars",backroom_boxes,MAX_BACKROOM,goodwill,MAX_GOODWILL]
    if panel_choice_consumed:
        var result: String = "Save failed. Check storage. Your choice is already applied. Retry saving without repeating it. " if result_save_pending else "Decision result. "
        var metric: String = outcome_number.tooltip_text if outcome_number != null and outcome_number.visible else ""
        return result + outcome_summary + (" " if outcome_summary.ends_with(".") else ". ") + metric + " " + stats + (" Retry save to continue." if result_save_pending else " Continue returns without repeating the choice.")
    var entry: Dictionary = _current_case()
    var case_id: String = str(entry.get("id",""))
    return "Optional second-hand decision. " + heading.text + ". " + explanation.text + ". " + stats + " First choice: " + _choice_readout(first,case_id,0) + " Second choice: " + _choice_readout(second,case_id,1) + " Back returns without a decision."

func _speak_event() -> void:
    # Same local system voice and independent narration volume, speed and pitch
    # as F2. No separate direct speech path or recorded clips.
    if not is_open() or int(shop.call("_effective_narration_volume"))<=0:
        return
    shop.call("_speak_short",accessible_context_text())
    speech_used = true

# Presentation-only view. Do not open an incident, make a choice, or save here.
func overview_snapshot() -> Dictionary:
    var index: int = _find_case(active_id)
    var current: Dictionary = _current_case()
    return {"incident":str(CASES[index]["title"]) if index >= 0 else "None today",
        "status":("Handled" if handled else "Awaiting decision") if index >= 0 else "No scheduled incident",
        "available":not current.is_empty(),
        "next":str(current.get("title","None")),
        "boxes":backroom_boxes,"box_limit":MAX_BACKROOM,
        "goodwill":goodwill,"goodwill_limit":MAX_GOODWILL,
        "arrival_factor":visitor_interval_factor(),
        "outcome":outcome_summary,"save_pending":result_save_pending}

func visitor_interval_factor() -> float:
    # A small, capped positive effect—not a magical guaranteed sale.
    return 0.95 if goodwill >= 4 else 1.0
