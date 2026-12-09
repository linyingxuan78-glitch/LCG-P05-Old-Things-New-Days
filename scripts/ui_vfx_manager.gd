extends Node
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

func configure(label: Label) -> void:
    credit_label = label
    credit_home = label.position
    cancel()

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
        intro.tween_property(credit_label, "position", credit_home, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    set_process(true)

func _process(delta: float) -> void:
    if not active or not is_instance_valid(credit_label) or not credit_label.is_visible_in_tree():
        cancel()
        return
    remaining -= maxf(0.0, delta)
    if remaining <= 0.0:
        cancel()
