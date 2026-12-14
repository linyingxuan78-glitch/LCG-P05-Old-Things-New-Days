extends Control
## A read-only snapshot of the existing shopper FSM. Groups are not a route.
const STATES = {
    "idle": ["Waiting for a visitor", -1],
    "enter": ["Entering the shop", 0],
    "face_shelf": ["Turning toward a shelf", 1],
    "browse": ["Browsing goods", 1],
    "needs_help": ["Asking for assistance", 2],
    "negotiating": ["Discussing the price", 2],
    "pickup": ["Picking up goods", 3],
    "checkout": ["Walking to the counter", 3],
    "face_checkout": ["Facing the counter", 3],
    "place_basket": ["Placing the basket", 3],
    "pay": ["At checkout", 3],
    "paid_reaction": ["Checkout feedback", 3],
    "decline": ["Declining the offer", 4],
    "exit": ["Leaving the shop", 4]
}
const GROUPS = ["Arrival", "Browsing", "Help", "Checkout", "Leaving"]
var snapshot: Dictionary = {}
var contrast: bool = false
var active_group: int = -1
var data_updates: int = 0
var lines: Array[Label] = []
var groups: Array[Label] = []

func _label(value: String, font_size: int) -> Label:
    var lab := Label.new()
    lab.text = value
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
    for i in range(7):
        lines.append(_label("", 22 if i == 0 else 18))
    for title in GROUPS:
        var lab: Label = _label(title, 15)
        lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        groups.append(lab)
    layout_content()
    set_snapshot({"active":false}, false)

func layout_content() -> void:
    for i in range(lines.size()):
        lines[i].position = Vector2(0, float(i) * 48.0)
        lines[i].set_size(Vector2(706, 48))
    for i in range(groups.size()):
        groups[i].position = Vector2(4.0 + float(i) * 140.0, 350.0)
        groups[i].set_size(Vector2(136, 48))

func set_contrast(value: bool) -> void:
    if contrast != value:
        contrast = value
        queue_redraw()

func set_snapshot(value: Dictionary, use_contrast: bool) -> void:
    if snapshot == value and contrast == use_contrast:
        return
    snapshot = value.duplicate(true)
    contrast = use_contrast
    var active: bool = bool(snapshot.get("active", false))
    var phase: String = str(snapshot.get("phase", "idle")) if active else "idle"
    var state: Array = STATES.get(phase, ["State unavailable", -1])
    active_group = int(state[1])
    lines[0].text = "SHOPPER: " + str(snapshot.get("name", "Unknown")) if active else "No shopper inside."
    lines[1].text = "NOW: " + str(state[0])
    lines[2].text = ""
    lines[3].text = ""
    lines[4].text = ""
    lines[5].text = ""
    lines[6].text = "Snapshot: shop paused while reading."
    if active:
        lines[2].text = "Item: " + str(snapshot.get("item", "Not available"))
        if snapshot.has("budget"):
            var price_text: String = "$%d" % int(snapshot["price"]) if snapshot.has("price") else "—"
            lines[3].text = "Budget $%d   |   Shelf price %s   |   Stock %d" % [snapshot["budget"],price_text,snapshot["stock"]]
        lines[4].text = str(snapshot.get("condition", ""))
        lines[5].text = str(snapshot.get("assistance", ""))
        if snapshot.has("quote"):
            lines[6].text = "Checkout quote: $%d. Sale not guaranteed." % snapshot["quote"]
    for i in range(groups.size()):
        groups[i].text = ("> " if i == active_group else "") + GROUPS[i]
    layout_content()
    data_updates += 1
    queue_redraw()

func readable_summary() -> String:
    var result: String = ""
    for lab in lines:
        if not lab.text.is_empty():
            result += lab.text + ". "
    return result

func content_fits() -> bool:
    for child in get_children():
        if child is Label:
            var lab: Label = child
            if not Rect2(Vector2.ZERO, size).encloses(lab.get_rect()):
                return false
            var font: Font = lab.get_theme_font("font")
            if font.get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lab.get_theme_font_size("font_size")).x > lab.size.x:
                return false
    return true

func _draw() -> void:
    if active_group < 0:
        return
    var ink: Color = Color.WHITE if contrast else Color("a7c6a2")
    for i in range(GROUPS.size()):
        var rect := Rect2(4.0 + float(i) * 140.0,350.0,136.0,48.0)
        draw_rect(rect, ink if i == active_group else Color("cbb99f") if not contrast else Color.WHITE, false, 3.0 if i == active_group else 1.0)
