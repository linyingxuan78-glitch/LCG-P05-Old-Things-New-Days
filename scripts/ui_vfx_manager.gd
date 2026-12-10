extends Node

const MotionProfile = preload("res://scripts/ui_motion_profile.gd")
const ThemeProfile = preload("res://scripts/ui_vfx_theme.gd")
## Presentation-only dispatcher. Owns one reusable cash-credit slot.
## No economy, save, input or audio dependencies; no work while idle.
var credit_label: Label
var credit_home: Vector2
var intro: Tween
var remaining: float = 0.0
var active: bool = false
var static_only: bool = false
var trigger_count: int = 0
var last_credit: int = 0
# Independent milestone channel: reuse the existing card, never touch text
# alpha, hitboxes, renderer settings, transaction state or audio.
var milestone_panel: Panel
var milestone_base: StyleBoxFlat
var milestone_tween: Tween
var milestone_active: bool = false
var milestone_count: int = 0
var upgrade_accent: Control
var keepsake_accent: Control
var goal_accent: Control
var recommendation_accent: Control
var gold_accent: Control
var dust_accent: Control
var paper_accent: Control
var confetti_accent: Control
var press_accent: Control
var press_button: Button
var notice_slide: Control
var album_fade: Control
var report_reveal: Control
var ledger_bookmark: Control
var shop_opening: Control
var recommendation_day: int = -1
var recommendation_pages: Dictionary = {}
var recommendation_item: int = -1
var recommendation_page: int = -1
# Live slot registry; named handles remain for layout.
var accent_slots: Dictionary = {}

func accent_for(kind: String) -> Control:
    var slot = accent_slots.get(kind)
    return slot as Control if is_instance_valid(slot) else null

func configure_accent(parent: Control, kind: String, at: Vector2, dimensions: Vector2) -> void:
    if ThemeProfile.family(kind).is_empty() or not is_instance_valid(parent) or accent_for(kind) != null:
        return
    var accent: Control = preload("res://scripts/ui_light_accent.gd").new() as Control
    accent.position = at
    accent.size = dimensions
    parent.add_child(accent)
    accent.call("configure", kind)
    accent_slots[kind] = accent
    if kind == "sweep":
        upgrade_accent = accent
    elif kind == "halo":
        keepsake_accent = accent
    elif kind == "burst":
        goal_accent = accent
    elif kind == "border":
        recommendation_accent = accent
    elif kind == "gold":
        gold_accent = accent
    elif kind == "dust":
        dust_accent = accent
    elif kind == "paper":
        paper_accent = accent
    elif kind == "confetti":
        confetti_accent = accent
    elif kind == "press":
        press_accent = accent
        press_accent.z_index = 5
    elif kind == "notice_slide":
        notice_slide = accent
    elif kind == "album_fade":
        album_fade = accent
    elif kind == "report_reveal":
        report_reveal = accent
    elif kind == "ledger_bookmark":
        ledger_bookmark = accent
    elif kind == "shop_opening":
        shop_opening = accent

func play_accent(kind: String, featured_discovery: bool = false, collection_milestone: bool = false) -> void:
    if kind not in ThemeProfile.DIRECT_KINDS:
        return
    var accent: Control = accent_for(kind)
    if is_instance_valid(accent):
        accent.call("play", static_only, featured_discovery and kind == "halo", collection_milestone and kind == "halo")

# Reuse one slot across world and desk feedback; no node per stock action.
func play_stock_dust(surface: Control, at: Vector2) -> void:
    if not is_instance_valid(dust_accent) or not is_instance_valid(surface) or not surface.is_visible_in_tree():
        return
    cancel_stock_dust()
    if dust_accent.get_parent() != surface:
        dust_accent.reparent(surface, false)
    dust_accent.position = at
    dust_accent.size = Vector2(10, 40)
    dust_accent.call("play", static_only)

# Fixed root-owned slot; never reparent to a potentially freed button.
# Only the visual overlay changes; the native Control remains untouched.
# Compare generation counters, not merely active effects: a previous
# animation must never suppress a new unrelated navigation action.
func semantic_feedback_generation() -> int:
    var generation: int = trigger_count + milestone_count
    for kind in accent_slots:
        var accent: Control = accent_for(str(kind))
        if ThemeProfile.is_semantic(str(kind)) and is_instance_valid(accent):
            generation += int(accent.get("trigger_count"))
    return generation

func finish_button_feedback(button: Button, menu: Control, previous_generation: int, outcome: String) -> void:
    # A meaningful notice, achievement or stock effect already provides
    # feedback. Avoid adding a second generic accent for that same action.
    # Never imply success after a blocked action. Native button styling
    # and the readable explanation remain available even with audio muted.
    if semantic_feedback_generation() != previous_generation or outcome in ["error", "notification"]:
        cancel_press()
        return
    play_press(button, menu)

func play_press(button: Button, menu: Control) -> void:
    cancel_press()
    if not is_instance_valid(press_accent) or not is_instance_valid(button) or not is_instance_valid(menu):
        return
    if button.disabled or not button.is_visible_in_tree() or not menu.is_ancestor_of(button) or button.size.x < 40.0 or button.size.y < 30.0:
        return
    press_button = button
    press_accent.global_position = button.global_position
    press_accent.size = button.size
    press_accent.call("play", static_only)

func sync_press(menu: Control) -> void:
    if not is_instance_valid(press_accent) or not bool(press_accent.get("active")):
        press_button = null
        return
    if not is_instance_valid(press_button) or not is_instance_valid(menu):
        cancel_press()
        return
    if press_button.disabled or not press_button.is_visible_in_tree() or not menu.is_ancestor_of(press_button) or not press_button.get_global_rect().is_equal_approx(press_accent.get_global_rect()):
        cancel_press()

func cancel_press() -> void:
    if is_instance_valid(press_accent) and bool(press_accent.get("active")):
        press_accent.call("cancel")
    press_button = null

# Fixed-size decorative marker, separate from notice text and the dust slot.
func play_notice_slide(surface: Control, at: Vector2) -> void:
    cancel_notice_slide()
    if not is_instance_valid(notice_slide) or not is_instance_valid(surface) or not surface.is_visible_in_tree():
        return
    if notice_slide.get_parent() != surface:
        notice_slide.reparent(surface, false)
    notice_slide.position = at
    notice_slide.size = Vector2(10, 32)
    notice_slide.call("play", static_only)

func sync_notice_slide(surface: Control) -> void:
    if not is_instance_valid(notice_slide) or not bool(notice_slide.get("active")):
        return
    if not is_instance_valid(surface) or notice_slide.get_parent() != surface or not surface.is_visible_in_tree():
        cancel_notice_slide()

func cancel_notice_slide() -> void:
    if is_instance_valid(notice_slide) and bool(notice_slide.get("active")):
        notice_slide.call("cancel")

func cancel_confetti() -> void:
    if is_instance_valid(confetti_accent) and bool(confetti_accent.get("active")):
        confetti_accent.call("cancel")

func layout_shop_opening(at: Vector2) -> void:
    if is_instance_valid(shop_opening):
        shop_opening.position = at

func cancel_shop_opening() -> void:
    if is_instance_valid(shop_opening) and bool(shop_opening.get("active")):
        shop_opening.call("cancel")

func cancel_ledger_bookmark() -> void:
    if is_instance_valid(ledger_bookmark) and bool(ledger_bookmark.get("active")):
        ledger_bookmark.call("cancel")

func cancel_report_reveal() -> void:
    if is_instance_valid(report_reveal) and bool(report_reveal.get("active")):
        report_reveal.call("cancel")

func cancel_album_fade() -> void:
    if is_instance_valid(album_fade) and bool(album_fade.get("active")):
        album_fade.call("cancel")

func cancel_paper() -> void:
    if is_instance_valid(paper_accent) and bool(paper_accent.get("active")):
        paper_accent.call("cancel")

func cancel_stock_dust() -> void:
    if is_instance_valid(dust_accent) and bool(dust_accent.get("active")):
        dust_accent.call("cancel")

func layout_goal_accent(at: Vector2, dimensions: Vector2) -> void:
    if is_instance_valid(goal_accent):
        goal_accent.position = at
        goal_accent.size = dimensions
        goal_accent.queue_redraw()

# One reusable border. Once per catalogue page per day, only after the
# owner has selected an eligible visible card. No input or economy logic.
func sync_recommendation(card: Control, item: int, page: int, day: int) -> void:
    if not is_instance_valid(recommendation_accent):
        return
    if day != recommendation_day:
        recommendation_day = day
        recommendation_pages.clear()
        cancel_recommendation()
    if card == null or not card.is_visible_in_tree():
        cancel_recommendation()
        return
    if item != recommendation_item or page != recommendation_page or recommendation_accent.get_parent() != card:
        cancel_recommendation()
    if recommendation_pages.has(page):
        return
    if recommendation_accent.get_parent() != card:
        recommendation_accent.reparent(card, false)
    recommendation_accent.position = Vector2.ZERO
    recommendation_accent.size = card.size
    recommendation_item = item
    recommendation_page = page
    recommendation_pages[page] = true
    recommendation_accent.call("play", static_only)

func cancel_recommendation() -> void:
    if is_instance_valid(recommendation_accent) and bool(recommendation_accent.get("active")):
        recommendation_accent.call("cancel")
    recommendation_item = -1
    recommendation_page = -1

func cancel_accents() -> void:
    cancel_press()
    cancel_notice_slide()
    cancel_recommendation()
    recommendation_day = -1
    recommendation_pages.clear()
    for kind in accent_slots:
        if kind in ["press", "notice_slide", "border"]:
            continue # Already cancelled above, including associated state.
        var accent: Control = accent_for(str(kind))
        if is_instance_valid(accent):
            accent.call("cancel")

# Session boundary: recycle every existing presentation channel, including
# the independent cash and milestone resources. Never reset trigger counters.
func reset_session_feedback() -> void:
    cancel()
    cancel_milestone()
    cancel_accents()

func configure_milestone(panel: Panel) -> void:
    milestone_panel = panel
    milestone_base = (panel.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
    panel.visibility_changed.connect(_milestone_visibility_changed)

func _milestone_visibility_changed() -> void:
    if not milestone_panel.is_visible_in_tree():
        cancel_milestone()

func _stop_milestone_tween() -> void:
    if milestone_tween != null and milestone_tween.is_valid():
        milestone_tween.kill()
    milestone_tween = null

func _milestone_style() -> StyleBoxFlat:
    var style: StyleBoxFlat = milestone_base.duplicate() as StyleBoxFlat
    # The accessibility pass owns the background; never restore an old one.
    style.bg_color = (milestone_panel.get_theme_stylebox("panel") as StyleBoxFlat).bg_color
    return style

func refresh_milestone_contrast(high_contrast: bool) -> void:
    if not milestone_active or not is_instance_valid(milestone_panel):
        return
    _stop_milestone_tween()
    var style: StyleBoxFlat = _milestone_style()
    style.set_border_width_all(2)
    style.border_color = ThemeProfile.accent_color("gold", high_contrast)
    style.shadow_size = 0
    milestone_panel.add_theme_stylebox_override("panel", style)

func play_milestone(high_contrast: bool = false) -> void:
    if not is_instance_valid(milestone_panel) or not milestone_panel.is_visible_in_tree():
        return
    cancel_milestone()
    milestone_active = true
    milestone_count += 1
    var style: StyleBoxFlat = _milestone_style()
    style.set_border_width_all(2)
    style.border_color = ThemeProfile.accent_color("gold", high_contrast)
    if not static_only and not high_contrast:
        # Local colored shadow, not global HDR bloom. One decay, no loop.
        style.shadow_size = 10
        style.shadow_offset = Vector2.ZERO
        style.shadow_color = ThemeProfile.MILESTONE_GLOW
    milestone_panel.add_theme_stylebox_override("panel", style)
    if style.shadow_size > 0:
        milestone_tween = create_tween()
        var clear_glow: Color = ThemeProfile.MILESTONE_GLOW
        clear_glow.a = 0.0
        MotionProfile.append_milestone(milestone_tween, style, clear_glow)
        milestone_tween.tween_callback(_finish_milestone_glow)

func _finish_milestone_glow() -> void:
    milestone_tween = null
    if milestone_active and is_instance_valid(milestone_panel):
        var style: StyleBoxFlat = milestone_panel.get_theme_stylebox("panel") as StyleBoxFlat
        style.shadow_size = 0

func cancel_milestone() -> void:
    _stop_milestone_tween()
    if milestone_active and is_instance_valid(milestone_panel) and milestone_base != null:
        milestone_panel.add_theme_stylebox_override("panel", _milestone_style())
    milestone_active = false

func configure(label: Label) -> void:
    credit_label = label
    credit_home = label.position
    if not label.visibility_changed.is_connected(_credit_visibility_changed):
        label.visibility_changed.connect(_credit_visibility_changed)
    cancel()

func _credit_visibility_changed() -> void:
    if active and is_instance_valid(credit_label) and not credit_label.is_visible_in_tree():
        cancel()

func _finish_credit_intro() -> void:
    intro = null

# The owner measures text and allocates the two HUD rows. A font change
# that moves the home position cancels the old tween, never replays a sale.
func layout_credit(home: Vector2, dimensions: Vector2) -> void:
    if not is_instance_valid(credit_label):
        return
    if not credit_home.is_equal_approx(home):
        credit_home = home
        _stop_motion()
    credit_label.size = dimensions

func set_comfort(use_static: bool) -> void:
    static_only = use_static
    for kind in accent_slots:
        var accent: Control = accent_for(str(kind))
        if is_instance_valid(accent):
            accent.call("set_comfort", use_static)
    if static_only and active:
        _stop_motion()

func _stop_motion() -> void:
    if intro != null and intro.is_valid():
        intro.kill()
    intro = null
    if is_instance_valid(credit_label):
        credit_label.position = credit_home

func cancel() -> void:
    _stop_motion()
    active = false
    remaining = 0.0
    if is_instance_valid(credit_label):
        credit_label.visible = false
    set_process(false)

func play_cash_credit(amount: int, extended: bool = false) -> void:
    if not is_instance_valid(credit_label):
        return
    var surface: Control = credit_label.get_parent() as Control
    if surface == null or not surface.is_visible_in_tree():
        return
    cancel()
    last_credit = amount
    trigger_count += 1
    credit_label.text = "NET RECEIVED  +$%d" % amount if amount >= 0 else "NET RECEIVED  -$%d" % absi(amount)
    credit_label.visible = true
    active = true
    remaining = 12.0 if extended else 4.0
    if not static_only:
        credit_label.position = credit_home + Vector2(6, 0)
        intro = create_tween()
        MotionProfile.append_intro(intro, credit_label, credit_home)
        intro.tween_callback(_finish_credit_intro)
    set_process(true)

func _process(delta: float) -> void:
    if not active or not is_instance_valid(credit_label) or not credit_label.is_visible_in_tree():
        cancel()
        return
    remaining -= maxf(0.0, delta)
    if remaining <= 0.0:
        cancel()
