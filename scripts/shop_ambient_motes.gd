extends MultiMeshInstance3D
## Small, purely decorative indoor window motes. No physics, RNG, or gameplay state.
const MOTE_COUNT: int = 12
const UPDATE_INTERVAL: float = 1.0 / 15.0
var phase: float = 0.0
var accumulated: float = 0.0
var step_count: int = 0
var homes: Array[Vector3] = []
# CPU copy of the exact transforms submitted to the renderer. Headless
# RenderingServer uses dummy values for GPU readback; actual GL QA compares both.
var submitted_transforms: Array[Transform3D] = []

func _ready() -> void:
    var mote_mesh := SphereMesh.new()
    mote_mesh.radius = 0.014
    mote_mesh.height = 0.028
    mote_mesh.radial_segments = 6
    mote_mesh.rings = 3
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = preload("res://scripts/ui_vfx_theme.gd").AMBIENT
    mote_mesh.material = material
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = mote_mesh
    batch.instance_count = MOTE_COUNT
    multimesh = batch
    submitted_transforms.resize(MOTE_COUNT)
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for i in range(MOTE_COUNT):
        var slot: int = i % 6
        var side: float = -1.0 if i < 6 else 1.0
        homes.append(Vector3(side * 4.4 + (float(slot % 3) - 1.0) * 0.36, 1.75 + float(slot / 3) * 0.36 + float(slot % 3) * 0.06, 7.05 + float(slot % 3) * 0.31))
    _update_motes()
    visible = false
    set_process(false)

func sync_enabled(allowed: bool) -> void:
    if visible == allowed and is_processing() == allowed:
        return
    visible = allowed
    accumulated = 0.0
    set_process(allowed)

func reset_motion() -> void:
    sync_enabled(false)
    phase = 0.0
    accumulated = 0.0
    _update_motes()

func _process(delta: float) -> void:
    if not visible or not is_processing():
        return
    accumulated += maxf(0.0, delta)
    if accumulated < UPDATE_INTERVAL:
        return
    phase = fposmod(phase + minf(accumulated, 0.25) * 0.42, TAU)
    accumulated = 0.0
    _update_motes()
    step_count += 1

func _update_motes() -> void:
    for i in range(homes.size()):
        var offset: float = float(i) * 1.37
        var drift := Vector3(sin(phase + offset) * 0.09, cos(phase + offset) * 0.05, sin(phase + offset + 1.0) * 0.035)
        var scale_value: float = 0.8 + float(i % 3) * 0.18
        var transform_to_submit := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale_value), homes[i] + drift)
        submitted_transforms[i] = transform_to_submit
        multimesh.set_instance_transform(i, transform_to_submit)

func get_submitted_transform(index: int) -> Transform3D:
    return submitted_transforms[index]
