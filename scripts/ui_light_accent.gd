extends Control
## Original bounded UI light accents; no external art or idle frame processing.
const MotionProfile = preload("res://scripts/ui_motion_profile.gd")
const ThemeProfile = preload("res://scripts/ui_vfx_theme.gd")
var kind: String = "sweep"
var effect_tween: Tween
var trigger_count: int = 0
var active: bool = false
var static_mode: bool = false
var sparkle_active: bool = false
var sparkle_count: int = 0
var star_active: bool = false
var star_count: int = 0
# Only polygon-based effects need buffers. Allocate fixed four-point
# arrays once at configuration, not an empty array and append per particle.
# Godot may still copy packed arrays internally when rendering.
var polygon_buffers: Array[PackedVector2Array] = []
var progress: float = 0.0:
    set(value):
        progress = value
        queue_redraw()

func configure(effect_kind: String) -> void:
    kind = effect_kind
    _configure_polygon_buffers()
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    focus_mode = Control.FOCUS_NONE
    clip_contents = true
    visibility_changed.connect(_on_visibility)
    hide()

func _configure_polygon_buffers() -> void:
    var count: int = 0
    match kind:
        "halo":
            count = COLLECTION_STAR_COUNT
        "paper":
            count = ALBUM_PAPER_COUNT
        "confetti":
            count = COMMUNITY_CONFETTI_COUNT
    polygon_buffers.clear()
    polygon_buffers.resize(count)
    for i in range(count):
        var vertices := PackedVector2Array()
        vertices.resize(4)
        polygon_buffers[i] = vertices

func _write_diamond(index: int, center: Vector2, radius: float) -> PackedVector2Array:
    var vertices: PackedVector2Array = polygon_buffers[index]
    vertices[0] = center + Vector2(0, -radius)
    vertices[1] = center + Vector2(radius, 0)
    vertices[2] = center + Vector2(0, radius)
    vertices[3] = center + Vector2(-radius, 0)
    polygon_buffers[index] = vertices
    return vertices

func _write_rotated_quad(index: int, center: Vector2, half_size: Vector2, angle: float) -> PackedVector2Array:
    var vertices: PackedVector2Array = polygon_buffers[index]
    vertices[0] = center + Vector2(-half_size.x, -half_size.y).rotated(angle)
    vertices[1] = center + Vector2(half_size.x, -half_size.y).rotated(angle)
    vertices[2] = center + Vector2(half_size.x, half_size.y).rotated(angle)
    vertices[3] = center + Vector2(-half_size.x, half_size.y).rotated(angle)
    polygon_buffers[index] = vertices
    return vertices

func _on_visibility() -> void:
    if active and not is_visible_in_tree():
        cancel()

func _stop_tween() -> void:
    if effect_tween != null and effect_tween.is_valid():
        effect_tween.kill()
    effect_tween = null

func cancel() -> void:
    _stop_tween()
    active = false
    sparkle_active = false
    star_active = false
    hide()

func _finish() -> void:
    effect_tween = null
    active = false
    sparkle_active = false
    star_active = false
    hide()

func play(use_static: bool, featured_discovery: bool = false, collection_milestone: bool = false) -> void:
    var surface: Control = get_parent() as Control
    if surface == null or not surface.is_visible_in_tree():
        return
    cancel()
    trigger_count += 1
    active = true
    static_mode = use_static
    sparkle_active = kind == "halo" and featured_discovery
    if sparkle_active:
        sparkle_count += 1
    star_active = kind == "halo" and collection_milestone
    if star_active:
        star_count += 1
    progress = 0.0
    show()
    effect_tween = create_tween()
    MotionProfile.append_accent(effect_tween, self, kind, static_mode)
    effect_tween.tween_callback(_finish)

func set_comfort(use_static: bool) -> void:
    if not active or not use_static or static_mode:
        return
    _stop_tween()
    static_mode = true
    progress = 0.0
    effect_tween = create_tween()
    MotionProfile.append_accent(effect_tween, self, kind, true)
    effect_tween.tween_callback(_finish)

func _draw() -> void:
    if not active:
        return
    var gold: Color = ThemeProfile.accent_color(kind, static_mode)
    if kind == "sweep":
        draw_rect(Rect2(Vector2.ZERO, size), Color(gold.r, gold.g, gold.b, 0.65 if static_mode else 0.32))
        if not static_mode:
            var center: float = lerpf(-100.0, size.x + 100.0, progress)
            for i in range(13):
                var x: float = center - 48.0 + float(i) * 8.0
                var left: float = clampf(x, 0.0, size.x)
                var right: float = clampf(x + 8.0, 0.0, size.x)
                if right > left:
                    var strength: float = (1.0 - absf(float(i) - 6.0) / 7.0) * 0.68
                    draw_rect(Rect2(left, 0.0, right - left, size.y), Color(gold.r, gold.g, gold.b, strength))
    elif kind == "burst":
        # A single outward light bloom confined to the reserved HUD strip.
        # No fullscreen flash, text fade, moving hitbox or continuous loop.
        var center: float = size.x * 0.5
        var reach: float = center if static_mode else lerpf(center * 0.12, center, progress)
        var opacity: float = 1.0 if static_mode else lerpf(0.72, 0.46, progress)
        draw_rect(Rect2(center - reach, 0.0, reach * 2.0, size.y), Color(gold.r, gold.g, gold.b, opacity))
    elif kind == "gold":
        _draw_golden_particles(gold)
    elif kind == "dust":
        _draw_stock_dust()
    elif kind == "paper":
        _draw_album_paper()
    elif kind == "confetti":
        _draw_community_confetti()
    elif kind == "press":
        _draw_press_corners(gold)
    elif kind == "notice_slide":
        _draw_notice_slide(gold)
    elif kind == "album_fade":
        _draw_album_fade(gold)
    elif kind == "report_reveal":
        _draw_report_reveal(gold)
    elif kind == "ledger_bookmark":
        _draw_ledger_bookmark(gold)
    elif kind == "shop_opening":
        _draw_shop_opening(gold)
    elif kind == "border":
        # Draw within the card itself, beneath its sibling labels/buttons.
        # Only the edge receives light; the actual focus style stays intact.
        var inner := Rect2(Vector2(2, 2), size - Vector2(4, 4))
        draw_rect(inner, Color(gold.r, gold.g, gold.b, 1.0 if static_mode else 0.55), false, 2.0)
        if not static_mode:
            var left: float = inner.position.x
            var right: float = inner.end.x
            var x: float = lerpf(left, right, progress)
            var start: float = maxf(left, x - 32.0)
            var finish: float = minf(right, x + 32.0)
            var highlight: Color = ThemeProfile.BORDER_HIGHLIGHT
            highlight.a = lerpf(0.85, 0.35, progress)
            draw_line(Vector2(start, inner.position.y), Vector2(finish, inner.position.y), highlight, 2.0, true)
            draw_line(Vector2(left + right - finish, inner.end.y), Vector2(left + right - start, inner.end.y), highlight, 2.0, true)
    else:
        # Picture-frame halo restricted to the existing image margin.
        draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), gold, false, 2.0)
        if not static_mode:
            var strength: float = (1.0 - progress) * 0.35
            draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(gold.r, gold.g, gold.b, strength), false, 2.0)
            draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(gold.r, gold.g, gold.b, strength * 0.5), false, 1.0)
        if sparkle_active:
            _draw_featured_sparkles(gold)
        if star_active:
            _draw_collection_stars(gold)

func _draw_featured_sparkles(gold: Color) -> void:
    # Four fixed, tiny stars sit on the frame edge, not on the story text.
    # A single gentle expansion and decay; no flashing or added nodes.
    # In comfort mode the same stars are a steady, readable shape.
    var radius: float = 3.0 if static_mode else lerpf(2.0, 4.0, progress)
    var tint := Color(gold.r, gold.g, gold.b, 1.0 if static_mode else lerpf(0.82, 0.48, progress))
    var points: Array[Vector2] = [Vector2(5, 5), Vector2(size.x - 5, 5), Vector2(5, size.y - 5), size - Vector2(5, 5)]
    for center in points:
        draw_line(center - Vector2(radius, 0), center + Vector2(radius, 0), tint, 1.5, true)
        draw_line(center - Vector2(0, radius), center + Vector2(0, radius), tint, 1.5, true)

# Bounded deterministic particles in a dedicated 12px side margin.
# A fixed sample count avoids emitter allocation and gameplay RNG use.
const GOLD_PARTICLE_COUNT: int = 6

func _draw_golden_particles(gold: Color) -> void:
    var t: float = 0.0 if static_mode else progress
    var radius: float = 1.5 if static_mode else lerpf(1.8, 0.7, t)
    var alpha: float = 1.0 if static_mode else lerpf(0.75, 0.05, t)
    var tint := Color(gold.r, gold.g, gold.b, alpha)
    for i in range(GOLD_PARTICLE_COUNT):
        var lane: float = 4.0 + float(i % 2) * 4.0
        var y: float = 17.0 + float(i) * 14.0 - t * (6.0 + float(i % 3) * 2.0)
        draw_circle(Vector2(lane, y), radius, tint)

const DUST_PARTICLE_COUNT: int = 5

func _draw_stock_dust() -> void:
    # Dust motes rise within a reserved ten-pixel notice margin, never over
    # text or the 3D view. No RNG, continuous emitter, or external texture.
    var tint: Color = ThemeProfile.accent_color("dust", static_mode)
    var t: float = 0.0 if static_mode else progress
    var radius: float = 1.0 if static_mode else lerpf(1.4, 0.6, t)
    tint.a = 1.0 if static_mode else lerpf(0.65, 0.0, t)
    for i in range(DUST_PARTICLE_COUNT):
        var x: float = 4.0 + float(i % 2) * 2.0
        var y: float = 12.0 + float(i) * 6.0 - t * (3.0 + float(i % 3))
        draw_circle(Vector2(x, y), radius, tint)

const COLLECTION_STAR_COUNT: int = 6

func _draw_collection_stars(gold: Color) -> void:
    # Six small diamonds drift along the top/bottom frame margins.
    # Keep all vertices outside the image rectangle and away from corner stars.
    var t: float = 0.0 if static_mode else progress
    var radius: float = 2.0 if static_mode else lerpf(2.4, 1.1, t)
    var opacity: float = 1.0 if static_mode else lerpf(0.85, 0.08, t)
    var tint := Color(gold.r, gold.g, gold.b, opacity)
    for i in range(COLLECTION_STAR_COUNT):
        var x: float = size.x * (0.25 + float(i % 3) * 0.25)
        x += (-1.0 if i < 3 else 1.0) * t * 8.0
        var y: float = 3.0 if i < 3 else size.y - 3.0
        var center := Vector2(x, y)
        draw_colored_polygon(_write_diamond(i, center, radius), tint)

const ALBUM_PAPER_COUNT: int = 4

func _draw_album_paper() -> void:
    # Four small parchment fragments drift in the empty space below the
    # illustration. Do not animate the illustration, story, or navigation.
    var t: float = 0.0 if static_mode else progress
    var tint: Color = ThemeProfile.accent_color("paper", static_mode)
    tint.a = 1.0 if static_mode else lerpf(0.72, 0.12, t)
    for i in range(ALBUM_PAPER_COUNT):
        var center := Vector2(36.0 + float(i) * 44.0 + (float(i % 2) * 2.0 - 1.0) * t * 8.0, 19.0 + float(i % 2) * 8.0 + t * 12.0)
        var angle: float = 0.0 if static_mode else (float(i % 2) * 2.0 - 1.0) * (0.2 + t * 0.25)
        draw_colored_polygon(_write_rotated_quad(i, center, Vector2(3, 4), angle), tint)

const COMMUNITY_CONFETTI_COUNT: int = 8

func _draw_community_confetti() -> void:
    # A quiet, deterministic celebration in the desk's left-side margin.
    # No full-screen overlay, gameplay RNG, emission loop or per-piece node.
    var t: float = 0.0 if static_mode else progress
    for i in range(COMMUNITY_CONFETTI_COUNT):
        var center := Vector2(4.0 + float(i % 2) * 6.0, 15.0 + float(i) * 25.0 + t * (17.0 + float(i % 3) * 3.0))
        var angle: float = 0.0 if static_mode else (float(i % 2) * 2.0 - 1.0) * (0.15 + t * 0.45)
        var tint: Color = ThemeProfile.community_color(i, static_mode)
        tint.a = 1.0 if static_mode else lerpf(0.85, 0.08, t)
        draw_colored_polygon(_write_rotated_quad(i, center, Vector2(1.5, 2.5), angle), tint)

func _draw_press_corners(gold: Color) -> void:
    # Only four short inset corner marks animate; never scale the button,
    # touch its text/focus style, or expand beyond the native hit target.
    var t: float = 0.0 if static_mode else progress
    var inset: float = 6.0 + t * 2.0
    var length: float = lerpf(5.0, 8.0, t)
    var tint := Color(gold.r, gold.g, gold.b, 1.0 if static_mode else lerpf(0.85, 0.08, t))
    for side in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
        var center := Vector2(inset if side.x > 0 else size.x - inset, inset if side.y > 0 else size.y - inset)
        draw_line(center, center + Vector2(side.x * length, 0), tint, 1.5, true)
        draw_line(center, center + Vector2(0, side.y * length), tint, 1.5, true)

func _draw_notice_slide(gold: Color) -> void:
    # A small marker slides downward eight pixels into its resting location.
    # The label, clickable tooltip, notice lifetime and reading order do not move.
    var y: float = 12.0 if static_mode else lerpf(4.0, 12.0, progress)
    draw_rect(Rect2(Vector2(3, y), Vector2(4, 8)), Color(gold.r, gold.g, gold.b, 0.9 if not static_mode else 1.0))

func album_fade_alpha() -> float:
    if static_mode:
        return 1.0
    var peak: float = MotionProfile.ALBUM_PEAK_PROGRESS
    if progress <= peak:
        return lerpf(0.0, 0.82, clampf(progress / peak, 0.0, 1.0))
    return lerpf(0.82, 0.0, clampf((progress - peak) / (1.0 - peak), 0.0, 1.0))

func _draw_album_fade(gold: Color) -> void:
    var tint := Color(gold.r, gold.g, gold.b, album_fade_alpha())
    draw_line(Vector2(8, 4), Vector2(size.x - 8, 4), tint, 1.5, true)
    draw_circle(Vector2(size.x * 0.5, 4), 2.5, tint)

func _draw_report_reveal(gold: Color) -> void:
    # Local divider reveal; never mask text or move interactive controls.
    var reach: float = size.x if static_mode else lerpf(0.0, size.x, clampf(progress, 0.0, 1.0))
    draw_rect(Rect2(Vector2(0, 2), Vector2(reach, 3)), Color(gold.r, gold.g, gold.b, 1.0 if static_mode else 0.76))

func _draw_ledger_bookmark(gold: Color) -> void:
    # Two narrow paper-like strokes in the left margin; no content moves.
    var reach: float = size.y if static_mode else size.y * clampf(progress, 0.0, 1.0)
    draw_rect(Rect2(Vector2(1, 0), Vector2(3, reach)), Color(gold.r, gold.g, gold.b, 1.0 if static_mode else 0.78))
    draw_rect(Rect2(Vector2(6, 0), Vector2(1, reach * 0.68)), Color(gold.r, gold.g, gold.b, 0.65))

func _draw_shop_opening(gold: Color) -> void:
    # Two stylised door edges part within an isolated HUD margin.
    # They never cover the shop view or change the day/status label.
    var t: float = 1.0 if static_mode else clampf(progress, 0.0, 1.0)
    var offset: float = lerpf(0.0, 3.0, t)
    var tint := Color(gold.r, gold.g, gold.b, 1.0 if static_mode else 0.82)
    draw_line(Vector2(5.0 - offset, 3), Vector2(5.0 - offset, 21), tint, 1.5, true)
    draw_line(Vector2(5.0 + offset, 3), Vector2(5.0 + offset, 21), tint, 1.5, true)
    draw_line(Vector2(2, 24), Vector2(8, 24), tint, 1.0, true)
