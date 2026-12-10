extends Control
## Existing category rotation and observed closed-day sales, not demand forecasts.
const LIMIT: int = 7
const TOP: float = 106.0
const ROW: float = 32.0
var records: Array[Dictionary] = []
var featured_today: String = ""
var featured_next: String = ""
var featured_units: int = -1
var contrast: bool = false
var data_updates: int = 0
var today_label: Label
var next_label: Label
var empty_label: Label
var cells: Array[Array] = []

func _label(value: String, at: Vector2, dimensions: Vector2, font_size: int = 17) -> Label:
    var lab := Label.new()
    lab.text = value
    lab.position = at
    lab.size = dimensions
    lab.clip_text = true
    lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
    lab.focus_mode = Control.FOCUS_NONE
    lab.add_theme_font_size_override("font_size", font_size)
    lab.add_theme_color_override("font_color", Color("eee8d8"))
    lab.set_meta("ui_original_font_size", font_size)
    lab.set_meta("ui_original_color", Color("eee8d8"))
    add_child(lab)
    return lab

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    focus_mode = Control.FOCUS_NONE
    clip_contents = true
    set_process(false)
    today_label = _label("", Vector2(0,0), Vector2(706,34), 20)
    next_label = _label("", Vector2(0,34), Vector2(706,34), 18)
    _label("Day", Vector2(0,70), Vector2(75,32))
    _label("Featured category", Vector2(80,70), Vector2(250,32))
    _label("Hot / all sold", Vector2(333,70), Vector2(156,32))
    _label("Share of sales", Vector2(492,70), Vector2(208,32))
    for i in range(LIMIT):
        var y: float = TOP + float(i) * ROW
        cells.append([_label("", Vector2(0,y), Vector2(75,ROW)),
            _label("", Vector2(80,y), Vector2(250,ROW)),
            _label("", Vector2(333,y), Vector2(156,ROW))])
        for lab in cells[i]:
            (lab as Label).hide()
    empty_label = _label("No completed days yet.", Vector2(0,140), Vector2(706,44), 19)
    # Keep each sentence in a separate generously sized single-line control.
    # Godot may grow a wrapped Label beyond its nominal rect to fit the font.
    # Seven rows end at y=330; footer ends at y=401 in the 405px chart.
    _label("Closed days only. Featured sales are not total market demand.", Vector2(0,336), Vector2(706,32), 16)
    _label("No sales or missing data: no share shown.", Vector2(0,369), Vector2(706,32), 16)

func _count(value: Variant) -> int:
    if (value is int or value is float) and is_finite(float(value)) and float(value) >= 0.0 and float(value) <= 2147483647.0 and floorf(float(value)) == float(value):
        return int(value)
    return -1

func set_snapshot(today: String, tomorrow: String, units: int, history: Array, use_contrast: bool) -> void:
    var next: Array[Dictionary] = []
    for i in range(maxi(0, history.size() - LIMIT), history.size()):
        if not history[i] is Dictionary:
            continue
        var entry: Dictionary = history[i]
        var total: int = _count(entry.get("sales"))
        var hot: int = _count(entry.get("hot_sales"))
        if total < 0 or hot > total:
            hot = -1
        var category: String = str(entry.get("trend", "Not recorded"))
        next.append({"day":_count(entry.get("day")), "category":category, "sales":total, "hot_sales":hot})
    if next == records and featured_today == today and featured_next == tomorrow and featured_units == units and contrast == use_contrast:
        return
    records = next
    featured_today = today
    featured_next = tomorrow
    featured_units = units
    contrast = use_contrast
    today_label.text = "TODAY: %s   |   On shelves: %d" % [today, units]
    next_label.text = "NEXT DAY: %s (scheduled rotation)" % tomorrow
    for i in range(LIMIT):
        var present: bool = i < records.size()
        for lab in cells[i]:
            (lab as Label).visible = present
        if not present:
            continue
        var item: Dictionary = records[i]
        (cells[i][0] as Label).text = "D %d" % item["day"] if int(item["day"]) >= 0 else "—"
        (cells[i][1] as Label).text = str(item["category"])
        (cells[i][2] as Label).text = "%s / %s" % [_count_text(int(item["hot_sales"])), _count_text(int(item["sales"]))]
    empty_label.visible = records.is_empty()
    data_updates += 1
    queue_redraw()

func _count_text(value: int) -> String:
    return str(value) if value >= 0 else "—"

func set_contrast(use_contrast: bool) -> void:
    if contrast != use_contrast:
        contrast = use_contrast
        queue_redraw()

func share_for(index: int) -> float:
    if index < 0 or index >= records.size():
        return -1.0
    var item: Dictionary = records[index]
    var total: int = int(item["sales"])
    var hot: int = int(item["hot_sales"])
    return float(hot) / float(total) if total > 0 and hot >= 0 and hot <= total else -1.0

func readable_summary() -> String:
    var result: String = today_label.text + ". " + next_label.text + ". Closed days only. Featured sales are not total market demand."
    if records.is_empty():
        return result + " No completed days yet."
    for item in records:
        result += "\nDay %s. %s. Featured sales %s. All sales %s." % [_count_text(int(item["day"])), item["category"], _count_text(int(item["hot_sales"])), _count_text(int(item["sales"]))]
    return result

func _draw() -> void:
    var ink: Color = Color.WHITE if contrast else Color("cbb99f")
    for i in range(records.size()):
        var share: float = share_for(i)
        if share < 0.0:
            continue
        var rect := Rect2(492.0, TOP + float(i) * ROW + 9.0, 204.0, 17.0)
        draw_rect(rect, ink, false, 1.0)
        if share > 0.0:
            var filled := Rect2(rect.position + Vector2(2,2), Vector2((rect.size.x - 4.0) * share, rect.size.y - 4.0))
            draw_rect(filled, Color.WHITE if contrast else Color("a7c6a2"))
