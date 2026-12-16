extends RefCounted
## DEV149 read-only geometry survey. All dimensions in shop/world units.
## No placement or save entrypoint. Imported bounds are unscaled source
## measurements, not the normalized catalog preview or approved placement sizes.
const Catalog = preload("res://scripts/renovation_catalog.gd")
const ROUTE_HALF_WIDTH: float = 0.65 # conservative QA margin, not measured agent radius
const WALL_MARGIN: float = 0.15
const MAX_PROTECTED: int = 512

static func fail(reason: String) -> Dictionary:
    return {"ok": false, "reason": reason}

static func valid_bounds(bounds: AABB) -> bool:
    return bounds.position.is_finite() and bounds.size.is_finite() and bounds.size.x > 0.0001 and bounds.size.y > 0.0001 and bounds.size.z > 0.0001

static func xz(bounds: AABB) -> Rect2:
    return Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))

static func measured_bounds(shop: Node, node: Node3D, relative_to: Node3D) -> AABB:
    return shop.call("_preview_mesh_bounds", node, relative_to.global_transform.affine_inverse() * node.global_transform)

static func _add_region(regions: Array[Dictionary], id: String, kind: String, rect: Rect2) -> void:
    regions.append({"id": id, "kind": kind, "rect": rect})

static func _route_region(regions: Array[Dictionary], id: String, a: Vector3, b: Vector3) -> void:
    var start: Vector2 = Vector2(minf(a.x,b.x), minf(a.z,b.z))
    var finish: Vector2 = Vector2(maxf(a.x,b.x), maxf(a.z,b.z))
    # Conservative rectangular envelope, including diagonal end segments.
    _add_region(regions, id, "route", Rect2(start, finish-start).grow(ROUTE_HALF_WIDTH))

# These two source-reviewed containers group physically separate objects.
# Preserve each direct object envelope, not the empty span between objects.
# Other fixtures retain their conservative whole-group bounds.
static func _record_fixture(shop: Node, node: Node3D, world: Node3D, floor_y: float, room: Rect2, key: String, fixed: Dictionary, regions: Array[Dictionary]) -> void:
    var box: AABB = measured_bounds(shop,node,world)
    if not valid_bounds(box) or box.end.y <= floor_y+0.12 or box.position.y >= floor_y+2.4:
        return
    var rect: Rect2 = xz(box)
    if not room.intersects(rect):
        return
    fixed[key] = box
    _add_region(regions,key,"fixture",rect)

static func survey(shop: Node) -> Dictionary:
    if not is_instance_valid(shop) or not bool(shop.get("qa_mode")):
        return fail("qa_disabled")
    var world: Node3D = shop.get("world") as Node3D
    if not is_instance_valid(world) or not world.is_inside_tree():
        return fail("missing_world")
    var models: Dictionary = {}
    for entry in Catalog.entries():
        var packed: PackedScene = load(str(entry["asset"])) as PackedScene
        if packed == null:
            return fail("missing_model:" + str(entry["id"]))
        var instance: Node3D = packed.instantiate() as Node3D
        if instance == null:
            return fail("invalid_model:" + str(entry["id"]))
        var bounds: AABB = shop.call("_preview_mesh_bounds", instance, instance.transform)
        var unsafe: bool = bool(shop.call("_stock_visual_has_collision", instance)) or not instance.find_children("*","Light3D",true,false).is_empty()
        instance.free()
        if not valid_bounds(bounds) or unsafe:
            return fail("invalid_model_bounds:" + str(entry["id"]))
        models[entry["id"]] = {"asset":entry["asset"],"surface":entry["surface"],"bounds":bounds}
    var architecture: Dictionary = {}
    for id in ["Floor","LeftWall","RightWall","BackWallLeft","BackWallRight","BackroomLintel","FrontWallLeft","FrontWallRight","CashRegisterCounter","CounterTop","EntranceMat","FurnitureShowroom","LicensedFurnishingAccents","ReceivingRack","CounterBotanicalAccent"]:
        var node: Node3D = world.get_node_or_null(id) as Node3D
        if node == null:
            return fail("missing_fixture:" + id)
        var box: AABB = measured_bounds(shop,node,world)
        if not valid_bounds(box):
            return fail("invalid_fixture:" + id)
        architecture[id] = box
    var floor: AABB = architecture["Floor"]
    var left: AABB = architecture["LeftWall"]
    var right: AABB = architecture["RightWall"]
    var rear: AABB = architecture["BackWallLeft"]
    var front: AABB = architecture["FrontWallLeft"]
    var room: Rect2 = Rect2(Vector2(left.end.x,rear.end.z), Vector2(right.position.x-left.end.x,front.position.z-rear.end.z)).grow(-WALL_MARGIN)
    if room.size.x <= 0.0 or room.size.y <= 0.0 or not xz(floor).encloses(room):
        return fail("invalid_room")
    var regions: Array[Dictionary] = []
    var fixed: Dictionary = {}
    # Conservative object AABBs are not a physics or navigation certificate.
    # Keep independent wall posters/window frames and desk/entry accents
    # separate: their container-wide AABBs span unrelated empty floor.
    for child in world.get_children():
        if not child is Node3D or child == shop.get("customer") or child == shop.get("player") or child.is_queued_for_deletion():
            continue
        var node: Node3D = child as Node3D
        var key: String = str(node.name)
        if key in ["ShopPersonality","LicensedFurnishingAccents"]:
            if node is MeshInstance3D or node.get_child_count() == 0:
                return fail("unexpected_fixture_group:" + key)
            for member in node.get_children():
                if not member is Node3D or member.is_queued_for_deletion():
                    return fail("unexpected_fixture_member:" + key)
                var object: Node3D = member as Node3D
                _record_fixture(shop,object,world,floor.end.y,room,key+"/"+str(object.name),fixed,regions)
        else:
            _record_fixture(shop,node,world,floor.end.y,room,key,fixed,regions)
    var shelves: Array = shop.get("shelves")
    if shelves.size() != 9:
        return fail("missing_shelves")
    var arrivals: Array[Vector3] = []
    var shelf_bounds: Dictionary = {}
    var entry: Vector3 = world.to_local(shop.get("customer_entry"))
    var checkout: Vector3 = world.to_local(shop.get("customer_checkout"))
    # Source route points are world-local because customer is a direct
    # child of ShopEnvironment. ShopEnvironment currently has identity pose.
    if not world.global_transform.is_equal_approx(Transform3D.IDENTITY):
        return fail("unsupported_world_transform")
    _route_region(regions,"entry_to_centre",entry,Vector3(0,0,5.2))
    _route_region(regions,"entry_door",entry,Vector3(0,0,front.position.z))
    _route_region(regions,"checkout_approach",Vector3(0,0,checkout.z),checkout)
    var back_right: AABB = architecture["BackWallRight"]
    var doorway_x: float = (rear.end.x + back_right.position.x)*0.5
    _route_region(regions,"staff_door",Vector3(doorway_x,0,rear.end.z),Vector3(doorway_x,0,rear.end.z+2.0))
    for i in range(shelves.size()):
        var shelf: Node3D = shelves[i] as Node3D
        if shelf == null:
            return fail("invalid_shelf")
        var bounds: AABB = measured_bounds(shop,shelf,world)
        if not valid_bounds(bounds):
            return fail("invalid_shelf_bounds")
        shelf_bounds[str(i)] = bounds
        var arrival: Vector3 = world.to_local(shop.call("_customer_shelf_arrival",i))
        arrivals.append(arrival)
        var centre: Vector3 = Vector3(0,0,arrival.z)
        if i == 5:
            centre = Vector3(0,0,2.0)
            var detour: Vector3 = Vector3(-4.9,0,2.0)
            _route_region(regions,"shelf_5_detour",centre,detour)
            _route_region(regions,"shelf_5_arrival",detour,arrival)
        else:
            _route_region(regions,"shelf_%d_arrival" % i,centre,arrival)
        _route_region(regions,"shelf_%d_spine" % i,centre,Vector3(0,0,5.2))
        _route_region(regions,"shelf_%d_checkout" % i,centre,Vector3(0,0,checkout.z))
        _route_region(regions,"shelf_%d_exit" % i,centre,entry)
    if regions.size() > MAX_PROTECTED:
        return fail("too_many_regions")
    return {"ok":true,"models":models,"architecture":architecture,"fixed":fixed,"shelves":shelf_bounds,"arrivals":arrivals,"entry":entry,"checkout":checkout,"room":room,"floor_y":floor.end.y,"regions":regions,"route_half_width":ROUTE_HALF_WIDTH}

# Explicit scale supplied by QA only. No catalog normalization or
# automatic placement sizing. Bottom-centred pose, quarter turn about Y.
static func floor_candidate(snapshot: Dictionary, id: String, centre: Vector2, turn: int, factor: float) -> Dictionary:
    if not bool(snapshot.get("ok",false)) or not centre.is_finite() or not is_finite(factor) or factor <= 0.0 or factor > 20.0 or turn < 0 or turn > 3:
        return fail("invalid_candidate")
    var models: Dictionary = snapshot["models"]
    if not models.has(id) or models[id]["surface"] != "Floor":
        return fail("unsupported_surface")
    var bounds: AABB = models[id]["bounds"]
    var size: Vector2 = Vector2(bounds.size.x,bounds.size.z)*factor
    if turn%2 == 1:
        size = Vector2(size.y,size.x)
    var rect: Rect2 = Rect2(centre-size*0.5,size)
    var room: Rect2 = snapshot["room"]
    if not room.encloses(rect):
        return fail("outside_room")
    if bounds.size.y*factor > 2.4:
        return fail("height_limit")
    for region in snapshot["regions"]:
        var obstacle: Rect2 = region["rect"]
        if obstacle.intersects(rect):
            return {"ok":false,"reason":"protected_space","region":region["id"],"kind":region["kind"],"rect":rect}
    return {"ok":true,"rect":rect,"bottom_y":snapshot["floor_y"],"height":bounds.size.y*factor}
