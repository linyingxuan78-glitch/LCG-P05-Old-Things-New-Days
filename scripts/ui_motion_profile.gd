extends RefCounted
## Central timing policy for bounded UI motion; no state or frame processing.
## Preserve the existing animation timings and Godot native easing curves.
const OPENING_REVEAL_SECONDS: float = 0.28
const OPENING_HOLD_SECONDS: float = 0.32
const LEDGER_REVEAL_SECONDS: float = 0.26
const LEDGER_HOLD_SECONDS: float = 0.18
const REPORT_REVEAL_SECONDS: float = 0.32
const REPORT_HOLD_SECONDS: float = 0.28
const PRESS_SECONDS: float = 0.24
const NOTICE_ENTER_SECONDS: float = 0.22
const NOTICE_HOLD_SECONDS: float = 0.50
const ALBUM_ENTER_SECONDS: float = 0.22
const ALBUM_HOLD_SECONDS: float = 0.20
const ALBUM_EXIT_SECONDS: float = 0.40
const ALBUM_PEAK_PROGRESS: float = 0.35
const ACCENT_ENTER_SECONDS: float = 0.85
const ACCENT_HOLD_SECONDS: float = 0.55
const INTRO_SECONDS: float = 0.18
const STOCK_SETTLE_SECONDS: float = 0.18
const MILESTONE_SECONDS: float = 0.90

static func accent_seconds(kind: String) -> float:
    match kind:
        "shop_opening":
            return OPENING_REVEAL_SECONDS + OPENING_HOLD_SECONDS
        "ledger_bookmark":
            return LEDGER_REVEAL_SECONDS + LEDGER_HOLD_SECONDS
        "report_reveal":
            return REPORT_REVEAL_SECONDS + REPORT_HOLD_SECONDS
        "press":
            return PRESS_SECONDS
        "notice_slide":
            return NOTICE_ENTER_SECONDS + NOTICE_HOLD_SECONDS
        "album_fade":
            return ALBUM_ENTER_SECONDS + ALBUM_HOLD_SECONDS + ALBUM_EXIT_SECONDS
        _:
            return ACCENT_ENTER_SECONDS + ACCENT_HOLD_SECONDS

static func append_accent(tween: Tween, target: Object, kind: String, use_static: bool) -> void:
    if use_static:
        tween.tween_interval(accent_seconds(kind))
        return
    match kind:
        "shop_opening":
            tween.tween_property(target, "progress", 1.0, OPENING_REVEAL_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
            tween.tween_interval(OPENING_HOLD_SECONDS)
        "ledger_bookmark":
            tween.tween_property(target, "progress", 1.0, LEDGER_REVEAL_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
            tween.tween_interval(LEDGER_HOLD_SECONDS)
        "report_reveal":
            tween.tween_property(target, "progress", 1.0, REPORT_REVEAL_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
            tween.tween_interval(REPORT_HOLD_SECONDS)
        "press":
            tween.tween_property(target, "progress", 1.0, PRESS_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        "notice_slide":
            tween.tween_property(target, "progress", 1.0, NOTICE_ENTER_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
            tween.tween_interval(NOTICE_HOLD_SECONDS)
        "album_fade":
            tween.tween_property(target, "progress", ALBUM_PEAK_PROGRESS, ALBUM_ENTER_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
            tween.tween_interval(ALBUM_HOLD_SECONDS)
            tween.tween_property(target, "progress", 1.0, ALBUM_EXIT_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
        _:
            tween.tween_property(target, "progress", 1.0, ACCENT_ENTER_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
            tween.tween_interval(ACCENT_HOLD_SECONDS)

static func append_intro(tween: Tween, target: Object, destination: Vector2) -> void:
    tween.tween_property(target, "position", destination, INTRO_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

static func append_milestone(tween: Tween, target: Object, destination: Color) -> void:
    tween.tween_property(target, "shadow_color", destination, MILESTONE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

static func append_instruction(tween: Tween, target: Object, destination: Vector2, seconds: float) -> void:
    tween.tween_property(target, "position", destination, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

static func append_stock_settle(tween: Tween, target: Node3D, destination: Vector3) -> void:
    tween.tween_property(target, "position", destination, STOCK_SETTLE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
