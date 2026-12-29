extends RefCounted
## A device-independent configuration for Godot's standard mapped joypads.
## OS-level and unmapped controller drivers are outside this registry.

const ACTIONS = [
    ["use","USE / SELECT",JOY_BUTTON_A],["back","BACK",JOY_BUTTON_B],
    ["desk","SHOP DESK",JOY_BUTTON_X],["read","READ FOCUS",JOY_BUTTON_Y],
    ["pause","PAUSE",JOY_BUTTON_START],["up","MOVE / MENU UP",JOY_BUTTON_DPAD_UP],
    ["down","MOVE / MENU DOWN",JOY_BUTTON_DPAD_DOWN],["left","MOVE / MENU LEFT",JOY_BUTTON_DPAD_LEFT],
    ["right","MOVE / MENU RIGHT",JOY_BUTTON_DPAD_RIGHT],["toggle_read","TOGGLE SPEECH",JOY_BUTTON_BACK],
    ["page_prev","PREVIOUS PAGE",JOY_BUTTON_LEFT_SHOULDER],["page_next","NEXT PAGE",JOY_BUTTON_RIGHT_SHOULDER],
    ["read_catalogue","READ CATALOGUE",-1],["end_day","END DAY",-1],["help","HELP",-1],
    ["notice","REPLAY NOTICE",-1],["stop_read","STOP SPEECH",-1],["memory","LAST KEEPSAKE",-1],
    ["look_left","LOOK LEFT",-1],["look_right","LOOK RIGHT",-1],["look_up","LOOK UP",-1],["look_down","LOOK DOWN",-1]
]
const BUTTONS = [
    [JOY_BUTTON_A,"A"],[JOY_BUTTON_B,"B"],[JOY_BUTTON_X,"X"],[JOY_BUTTON_Y,"Y"],
    [JOY_BUTTON_BACK,"VIEW"],[JOY_BUTTON_START,"START"],[JOY_BUTTON_LEFT_STICK,"L3"],[JOY_BUTTON_RIGHT_STICK,"R3"],
    [JOY_BUTTON_LEFT_SHOULDER,"LB"],[JOY_BUTTON_RIGHT_SHOULDER,"RB"],
    [JOY_BUTTON_DPAD_UP,"DPAD UP"],[JOY_BUTTON_DPAD_DOWN,"DPAD DOWN"],[JOY_BUTTON_DPAD_LEFT,"DPAD LEFT"],[JOY_BUTTON_DPAD_RIGHT,"DPAD RIGHT"]
]
const REQUIRED = ["use","back","desk","read","pause","up","down","left","right","toggle_read"]
const DEADZONES = [0.15,0.25,0.35]
const LOOK_SPEEDS = [0.65,1.0,1.35]

static func defaults() -> Dictionary:
    var bindings: Dictionary = {}
    for entry in ACTIONS:
        bindings[str(entry[0])] = int(entry[2])
    return {"bindings":bindings,"swap_sticks":false,"move_invert_x":false,"move_invert_y":false,"look_invert_x":false,"look_invert_y":false,"deadzone":1,"look_speed":1}

static func supported_button(code: int) -> bool:
    for entry in BUTTONS:
        if int(entry[0]) == code:
            return true
    return false

static func button_label(code: int) -> String:
    for entry in BUTTONS:
        if int(entry[0]) == code:
            return str(entry[1])
    return "UNBOUND"

static func action_label(action: String) -> String:
    for entry in ACTIONS:
        if str(entry[0]) == action:
            return str(entry[1])
    return action

static func owner(bindings: Dictionary, code: int) -> String:
    if code < 0:
        return ""
    for action in bindings:
        if int(bindings[action]) == code:
            return str(action)
    return ""

static func valid_bindings(bindings: Dictionary) -> bool:
    if bindings.size() != ACTIONS.size():
        return false
    var used: Dictionary = {}
    for entry in ACTIONS:
        var action: String = str(entry[0])
        if not bindings.has(action) or not (bindings[action] is int or bindings[action] is float):
            return false
        var code: int = int(bindings[action])
        if float(code) != float(bindings[action]):
            return false
        if code == -1 and action not in REQUIRED:
            continue
        if not supported_button(code) or used.has(code):
            return false
        used[code] = true
    return true

## Explicit selection: swap occupied buttons, or transfer from an optional
## action. A previously unbound action may not orphan a required action.
static func rebind(bindings: Dictionary, action: String, code: int) -> Dictionary:
    if not valid_bindings(bindings) or not bindings.has(action):
        return {}
    if code == -1 and action in REQUIRED:
        return {}
    if code != -1 and not supported_button(code):
        return {}
    var next: Dictionary = bindings.duplicate()
    var other: String = owner(bindings,code)
    if not other.is_empty() and other != action:
        next[other] = int(bindings[action])
    next[action] = code
    return next if valid_bindings(next) else {}

static func restore(raw: Variant) -> Dictionary:
    var result: Dictionary = defaults()
    if not raw is Dictionary:
        return result
    var stored: Variant = raw.get("bindings", {})
    if stored is Dictionary and valid_bindings(stored):
        for action in stored:
            result["bindings"][action] = int(stored[action])
    for key in ["swap_sticks","move_invert_x","move_invert_y","look_invert_x","look_invert_y"]:
        result[key] = raw.get(key, false) == true
    for key in ["deadzone","look_speed"]:
        var value: Variant = raw.get(key,1)
        if value is int or value is float:
            var index: int = int(value)
            if index >= 0 and index < 3:
                result[key] = index
    return result

static func radial(raw: Vector2, threshold: float) -> Vector2:
    var magnitude: float = raw.length()
    if magnitude <= threshold:
        return Vector2.ZERO
    return raw.normalized() * clampf((magnitude-threshold)/(1.0-threshold),0.0,1.0)

static func transform(left: Vector2, right: Vector2, profile: Dictionary) -> Dictionary:
    var swapped: bool = bool(profile.get("swap_sticks",false))
    var threshold: float = float(DEADZONES[clampi(int(profile.get("deadzone",1)),0,2)])
    var move: Vector2 = radial(right if swapped else left,threshold)
    var look: Vector2 = radial(left if swapped else right,threshold)
    if bool(profile.get("move_invert_x",false)):
        move.x = -move.x
    if bool(profile.get("move_invert_y",false)):
        move.y = -move.y
    if bool(profile.get("look_invert_x",false)):
        look.x = -look.x
    if bool(profile.get("look_invert_y",false)):
        look.y = -look.y
    return {"move":move,"look":look * float(LOOK_SPEEDS[clampi(int(profile.get("look_speed",1)),0,2)])}
