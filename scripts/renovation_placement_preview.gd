extends Node3D
## DEV149: developer-only live-scene preview. No input binding, purchase,
## ownership mutation, saved placement, new collision body or player API.
const Geometry = preload("res://scripts/renovation_geometry.gd")
const Catalog = preload("res://scripts/renovation_catalog.gd")
const FLOOR_EPSILON: float = 0.015
const HIT_LIMIT: int = 32

var _visual: Node3D = null
var _enabled: bool = false

func _allowed(shop: Node, explicit_qa: bool) -> bool:
    return explicit_qa and is_instance_valid(shop) and is_inside_tree() and get_parent() == shop and bool(shop.get("qa_mode")) and (not bool(shop.get("playing")) or bool(shop.get("paused")))

func clear_preview() -> void:
    if is_instance_valid(_visual):
        _visual.free()
    _visual = null

func _process(_delta: float) -> void:
    if is_instance_valid(_visual) and not _allowed(get_parent(),_enabled):
        clear_preview()

func _survey(shop: Node, explicit_qa: bool) -> Dictionary:
    if not _allowed(shop,explicit_qa):
        return Geometry.fail("qa_disabled_or_unsafe")
    return Geometry.survey(shop)

# Actual Godot physics query in the existing World3D, not a duplicate
# fixture grid. Conservative rotated mesh AABB box; floor contact only
# is excluded by a small bottom clearance. No other collider is excluded.
# Areas are interaction volumes, not physical solid bodies.
static func _physics_probe(world: Node3D, candidate: Dictionary) -> Dictionary:
    if not bool(candidate.get("ok",false)):
        return candidate
    if not is_instance_valid(world) or not world.is_inside_tree() or not world.global_transform.is_equal_approx(Transform3D.IDENTITY):
        return Geometry.fail("invalid_physics_world")
    var physics_world: World3D = world.get_world_3d()
    if physics_world == null:
        return Geometry.fail("missing_physics_world")
    var space: PhysicsDirectSpaceState3D = physics_world.direct_space_state
    if space == null:
        return Geometry.fail("missing_physics_space")
    var rect: Rect2 = candidate["rect"]
    var height: float = float(candidate["height"])
    var bottom: float = float(candidate["bottom_y"])
    if height <= FLOOR_EPSILON or rect.size.x <= 0.0001 or rect.size.y <= 0.0001:
        return Geometry.fail("degenerate_physics_box")
    var shape := BoxShape3D.new()
    shape.size = Vector3(rect.size.x,height-FLOOR_EPSILON,rect.size.y)
    var centre: Vector2 = rect.get_center()
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.transform = Transform3D(Basis.IDENTITY,Vector3(centre.x,bottom+(height+FLOOR_EPSILON)*0.5,centre.y))
    query.collision_mask = 0xFFFFFFFF
    query.collide_with_bodies = true
    query.collide_with_areas = false
    query.margin = 0.0
    var hits: Array[Dictionary] = space.intersect_shape(query,HIT_LIMIT)
    if not hits.is_empty():
        var ids: Array[int] = []
        for hit in hits:
            ids.append(int(hit.get("collider_id",0)))
        return {"ok":false,"reason":"physics_overlap","hit_ids":ids,"hit_count":hits.size()}
    return {"ok":true,"hit_count":0}

# Bounded QA diagnostic search, no authorized slots. Both orientations
# must satisfy the current measured geometry AND the real physics query.
func find_clear(shop: Node, id: String, factor: float, prefer: Vector2, explicit_qa: bool) -> Dictionary:
    if not prefer.is_finite():
        return Geometry.fail("invalid_preference")
    var survey: Dictionary = _survey(shop,explicit_qa)
    if not bool(survey.get("ok",false)):
        return survey
    var world: Node3D = shop.get("world") as Node3D
    var count: int = 0
    var best: Vector2 = Vector2.ZERO
    var best_distance: float = INF
    for x in range(-7,8):
        for z in range(-7,8):
            var point := Vector2(x,z)
            var normal: Dictionary = Geometry.floor_candidate(survey,id,point,0,factor)
            var rotated: Dictionary = Geometry.floor_candidate(survey,id,point,1,factor)
            if not bool(normal.get("ok",false)) or not bool(rotated.get("ok",false)):
                continue
            if not bool(_physics_probe(world,normal).get("ok",false)) or not bool(_physics_probe(world,rotated).get("ok",false)):
                continue
            count += 1
            var distance: float = point.distance_squared_to(prefer)
            if distance < best_distance:
                best = point
                best_distance = distance
    if count == 0:
        return Geometry.fail("no_physics_clear_sample")
    return {"ok":true,"centre":best,"clear_count":count,"samples":225}

# Every attempt clears the old transient visual first, including failed
# moves or permission revocation. No stale valid-looking model remains.
# Re-measure and re-probe current world; never accept caller-supplied
# geometry snapshots or cached authorization.
func show_pose(shop: Node, id: String, centre: Vector2, turn: int, factor: float, explicit_qa: bool) -> Dictionary:
    clear_preview()
    _enabled = explicit_qa
    var survey: Dictionary = _survey(shop,explicit_qa)
    if not bool(survey.get("ok",false)):
        return survey
    var world: Node3D = shop.get("world") as Node3D
    var candidate: Dictionary = Geometry.floor_candidate(survey,id,centre,turn,factor)
    if not bool(candidate.get("ok",false)):
        return candidate
    var physics: Dictionary = _physics_probe(world,candidate)
    if not bool(physics.get("ok",false)):
        return physics
    var entry: Dictionary = Catalog.lookup(id)
    var scene: PackedScene = load(str(entry["asset"])) as PackedScene
    if scene == null:
        return Geometry.fail("missing_preview_model")
    var model: Node3D = scene.instantiate() as Node3D
    if model == null:
        return Geometry.fail("invalid_preview_model")
    var anchor := Node3D.new()
    anchor.name = "TransientModel"
    anchor.add_child(model)
    if bool(shop.call("_stock_visual_has_collision",anchor)) or not anchor.find_children("*","Light3D",true,false).is_empty():
        anchor.free()
        return Geometry.fail("unsafe_preview_model")
    if not bool(shop.call("_apply_decor_instance_palette",anchor,id)):
        anchor.free()
        return Geometry.fail("decor_palette_rejected")
    var original: AABB = survey["models"][id]["bounds"]
    var pivot := Vector3(original.get_center().x,original.position.y,original.get_center().z)
    var basis := Basis(Vector3.UP,float(turn)*PI*0.5).scaled(Vector3.ONE*factor)
    var pose := Transform3D(basis,Vector3(centre.x,float(candidate["bottom_y"]),centre.y)-basis*pivot)
    var rect: Rect2 = candidate["rect"]
    var expected := AABB(Vector3(rect.position.x,float(candidate["bottom_y"]),rect.position.y),Vector3(rect.size.x,float(candidate["height"]),rect.size.y))
    var actual: AABB = shop.call("_preview_mesh_bounds",anchor,pose)
    if not Geometry.valid_bounds(actual) or not actual.position.is_equal_approx(expected.position) or not actual.size.is_equal_approx(expected.size):
        anchor.free()
        return Geometry.fail("preview_bounds_mismatch")
    add_child(anchor)
    anchor.global_transform = world.global_transform*pose
    _visual = anchor
    return {"ok":true,"bounds":actual,"rect":rect,"hit_count":0,"visual_id":anchor.get_instance_id()}
