extends Control
## Display capacity only: uses the shop's existing shared-shelf rules.
const NAMES = ["Back left", "Back centre", "Back right", "Left back", "Left centre", "Left front", "Right back", "Right centre", "Right front"]
const TOP: float = 42.0
const ROW: float = 34.0
var records: Array[Dictionary] = []
var capacity: int = 6
var contrast: bool = false
var data_updates: int = 0
var cells: Array[Array] = []
var totals: Label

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
    _label("Display", Vector2(0,0), Vector2(190,40))
    _label("Stock", Vector2(192,0), Vector2(88,40))
    _label("Reserved", Vector2(282,0), Vector2(106,40))
    _label("Free", Vector2(390,0), Vector2(65,40))
    _label("SHELF SPACE", Vector2(470,0), Vector2(230,40))
    for i in range(NAMES.size()):
        var y: float = TOP + float(i) * ROW
        cells.append([_label(NAMES[i], Vector2(0,y), Vector2(190,ROW)),
            _label("", Vector2(192,y), Vector2(88,ROW)),
            _label("", Vector2(282,y), Vector2(106,ROW)),
            _label("", Vector2(390,y), Vector2(65,ROW))])
    totals = _label("", Vector2(0,350), Vector2(706,55), 16)
    totals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func set_snapshot(snapshot: Array[Dictionary], limit: int, use_contrast: bool) -> void:
    if snapshot == records and capacity == limit and contrast == use_contrast:
        return
    records = snapshot.duplicate(true)
    capacity = limit
    contrast = use_contrast
    var occupied: int = 0
    var reserved: int = 0
    var free: int = 0
    for i in range(cells.size()):
        var present: bool = i < records.size()
        for lab in cells[i]:
            (lab as Label).visible = present
        if not present:
            continue
        var item: Dictionary = records[i]
        (cells[i][1] as Label).text = "%d/%d" % [item["stock"], capacity]
        (cells[i][2] as Label).text = str(item["reserved"])
        (cells[i][3] as Label).text = str(item["free"])
        occupied += int(item["stock"])
        reserved += int(item["reserved"])
        free += int(item["free"])
    totals.text = "On shelves: %d/%d   Reserved: %d   Free: %d\nReserved = space held for the item you carry." % [occupied, records.size() * capacity, reserved, free]
    data_updates += 1
    queue_redraw()

func set_contrast(use_contrast: bool) -> void:
    if contrast != use_contrast:
        contrast = use_contrast
        queue_redraw()

func readable_summary() -> String:
    var result: String = "Display stock. " + totals.text
    for i in range(records.size()):
        var item: Dictionary = records[i]
        result += "\n%s: %d on shelf, %d reserved, %d free." % [NAMES[i], item["stock"], item["reserved"], item["free"]]
    return result

func _draw() -> void:
    if capacity <= 0:
        return
    var segment_width: float = 216.0 / float(capacity)
    for i in range(records.size()):
        var item: Dictionary = records[i]
        for j in range(capacity):
            var rect := Rect2(470.0 + float(j) * segment_width, TOP + float(i) * ROW + 9.0, segment_width - 4.0, 16.0)
            var ink: Color = Color.WHITE if contrast else Color("cbb99f")
            draw_rect(rect, ink, false, 1.0)
            if j < int(item["stock"]):
                draw_rect(rect.grow(-3.0), Color.WHITE if contrast else Color("a7c6a2"))
            elif j < int(item["stock"]) + int(item["reserved"]):
                draw_line(rect.position + Vector2(3,rect.size.y - 3), rect.end - Vector2(3,rect.size.y - 3), ink, 2.0)
