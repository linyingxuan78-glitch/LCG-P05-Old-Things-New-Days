extends Control
## Read-only closed-day cash-flow view. No new save fields or processing.
## Native labels preserve exact values, including missing legacy fields.
const MAX_DAYS: int = 7
const ROW_TOP: float = 50.0
const ROW_HEIGHT: float = 42.0
const ZERO_X: float = 535.0
const HALF_WIDTH: float = 159.0
var records: Array[Dictionary] = []
var maximum_abs: float = 0.0
var contrast: bool = false
var includes_decoration: bool = false
var amount_header: Label
var cash_header: Label
var footer: Label
var day_labels: Array[Label] = []
var revenue_labels: Array[Label] = []
var cash_labels: Array[Label] = []
var empty_label: Label
var data_updates: int = 0

func _make_label(value: String, at: Vector2, dimensions: Vector2, font_size: int = 17) -> Label:
    var label := Label.new()
    label.text = value
    label.position = at
    label.size = dimensions
    label.clip_text = true
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.focus_mode = Control.FOCUS_NONE
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", Color("eee8d8"))
    label.set_meta("ui_original_font_size", font_size)
    label.set_meta("ui_original_color", Color("eee8d8"))
    add_child(label)
    return label

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    focus_mode = Control.FOCUS_NONE
    clip_contents = true
    set_process(false)
    _make_label("Day", Vector2(0, 0), Vector2(80, 40))
    amount_header = _make_label("Revenue", Vector2(86, 0), Vector2(126, 40))
    cash_header = _make_label("Cash change", Vector2(222, 0), Vector2(140, 40))
    _make_label("OUTFLOW     |     INFLOW", Vector2(375, 0), Vector2(325, 40))
    for i in range(MAX_DAYS):
        var y: float = ROW_TOP + float(i) * ROW_HEIGHT
        day_labels.append(_make_label("", Vector2(0, y), Vector2(80, ROW_HEIGHT)))
        revenue_labels.append(_make_label("", Vector2(86, y), Vector2(126, ROW_HEIGHT)))
        cash_labels.append(_make_label("", Vector2(222, y), Vector2(140, ROW_HEIGHT)))
        day_labels[i].hide()
        revenue_labels[i].hide()
        cash_labels[i].hide()
    empty_label = _make_label("No completed days yet.", Vector2(0, 86), Vector2(700, 48), 19)
    footer = _make_label("Closed days only. Cash movement, not accounting profit.", Vector2(0, 354), Vector2(706, 46), 16)
    footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _number(value: Variant) -> Variant:
    if (value is int or value is float) and is_finite(float(value)):
        return int(value)
    return null

func set_history(history: Array, use_contrast: bool, include_decor: bool = false) -> void:
    var next: Array[Dictionary] = []
    for i in range(maxi(0, history.size() - MAX_DAYS), history.size()):
        if not history[i] is Dictionary:
            continue
        var entry: Dictionary = history[i]
        if include_decor:
            next.append({"day":_number(entry.get("day")), "revenue":_number(entry.get("revenue")), "cash_change":_number(entry.get("total_cash_change")), "operating_cash_change":_number(entry.get("cash_change")), "decoration_outflow":_number(entry.get("decoration_outflow"))})
        else:
            next.append({"day":_number(entry.get("day")), "revenue":_number(entry.get("revenue")), "cash_change":_number(entry.get("cash_change"))})
    if next == records and contrast == use_contrast and includes_decoration == include_decor:
        return
    records = next
    contrast = use_contrast
    includes_decoration = include_decor
    amount_header.text = "Decor cost" if includes_decoration else "Revenue"
    cash_header.text = "Total cash" if includes_decoration else "Cash change"
    footer.text = "Total = operating cash minus decor. Closed days, not profit." if includes_decoration else "Closed days only. Cash movement, not accounting profit."
    maximum_abs = 0.0
    for entry in records:
        if entry["cash_change"] != null:
            maximum_abs = maxf(maximum_abs, absf(float(entry["cash_change"])))
    for i in range(MAX_DAYS):
        var available: bool = i < records.size()
        day_labels[i].visible = available
        revenue_labels[i].visible = available
        cash_labels[i].visible = available
        if available:
            var entry: Dictionary = records[i]
            day_labels[i].text = "D %d" % entry["day"] if entry["day"] != null else "—"
            var amount: Variant = entry.get("decoration_outflow") if includes_decoration else entry["revenue"]
            revenue_labels[i].text = "$%d" % amount if amount != null else "—"
            cash_labels[i].text = "$%+d" % int(entry["cash_change"]) if entry["cash_change"] != null else "—"
    empty_label.visible = records.is_empty()
    data_updates += 1
    queue_redraw()

func set_contrast(use_contrast: bool) -> void:
    if contrast != use_contrast:
        contrast = use_contrast
        queue_redraw()

func bar_rect(index: int) -> Rect2:
    if index < 0 or index >= records.size() or records[index]["cash_change"] == null:
        return Rect2()
    var amount: float = float(records[index]["cash_change"])
    var length: float = HALF_WIDTH * absf(amount) / maximum_abs if maximum_abs > 0.0 else 0.0
    return Rect2(Vector2(ZERO_X - length if amount < 0.0 else ZERO_X, ROW_TOP + float(index) * ROW_HEIGHT + 15.0), Vector2(length, 12.0))

func readable_summary() -> String:
    var result: String = "Cash flow trend. Total cash equals operating movement minus decoration outflow. Closed days only, not accounting profit." if includes_decoration else "Cash flow trend. Closed days only. Cash movement, not accounting profit."
    if records.is_empty():
        return result + " No completed days yet."
    for i in range(records.size()):
        var entry: Dictionary = records[i]
        var day_text: String = str(entry["day"]) if entry["day"] != null else "unknown"
        var revenue_text: String = str(entry["revenue"]) + " dollars" if entry["revenue"] != null else "not recorded"
        var cash_text: String = "%+d dollars" % int(entry["cash_change"]) if entry["cash_change"] != null else "not recorded"
        if includes_decoration:
            var operating_text: String = "%+d dollars" % int(entry["operating_cash_change"]) if entry["operating_cash_change"] != null else "not recorded"
            var decoration_text: String = str(entry["decoration_outflow"]) + " dollars" if entry["decoration_outflow"] != null else "not recorded"
            result += "\nDay %s. Revenue %s. Operating cash %s. Decoration outflow %s. Total cash %s." % [day_text, revenue_text, operating_text, decoration_text, cash_text]
        else:
            result += "\nDay %s. Revenue %s. Cash change %s." % [day_text, revenue_text, cash_text]
    return result

func _draw() -> void:
    if records.is_empty():
        return
    var axis: Color = Color.WHITE if contrast else Color("cbb99f")
    draw_line(Vector2(ZERO_X, ROW_TOP), Vector2(ZERO_X, ROW_TOP + float(records.size()) * ROW_HEIGHT), axis, 1.0)
    for i in range(records.size()):
        if records[i]["cash_change"] == null:
            continue
        var amount: float = float(records[i]["cash_change"])
        if is_zero_approx(amount):
            draw_circle(Vector2(ZERO_X, ROW_TOP + float(i) * ROW_HEIGHT + 21.0), 3.0, axis)
        else:
            var tint: Color = Color.WHITE if contrast else (Color("d8b18f") if amount < 0.0 else Color("a7c6a2"))
            draw_rect(bar_rect(i), tint)
