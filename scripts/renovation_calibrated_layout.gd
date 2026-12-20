extends Node3D
## DEV149 calibrated layout candidate, exclusively explicit developer QA.
## Explicit QA preview and durable owned layout; no public acquisition,
## player placement activation or scene collider.
const Geometry = preload("res://scripts/renovation_geometry.gd")
const Preview = preload("res://scripts/renovation_placement_preview.gd")
const Catalog = preload("res://scripts/renovation_catalog.gd")
const Placement = preload("res://scripts/renovation_placement.gd")
# Proposed visual heights in existing scene units; uniform scale, not a
# finalized product specification. Derived factor uses actual imported AABB.
const TARGET_HEIGHT = {"DeskLamp":0.32,"DeskBooks":0.12,"EntryPlantStand":0.65,"EntryPlant":0.23,"ReadingFloorLamp":1.40,"ReadingChair":0.88,"KeepsakeBearDecor":0.22,"BotanicalTablePlant":0.22}
const EDGE_MARGIN: float = 0.015
const CONTACT_TOLERANCE: float = 0.003
const OBJECT_GAP: float = 0.01
const MAX_LAYOUT: int = 16
const MAX_FACE_VERTICES: int = 150000

var _layout: Node3D = null
var _explicit: bool = false
var _owned_payload: Dictionary = {}

func _allowed(shop: Node, explicit_qa: bool) -> bool:
    return explicit_qa and is_instance_valid(shop) and is_inside_tree() and get_parent()==shop and bool(shop.get("qa_mode")) and (not bool(shop.get("playing")) or bool(shop.get("paused")))

func clear_layout() -> void:
    if is_instance_valid(_layout):
        _layout.free()
    _layout=null
    _owned_payload.clear()

func _process(_delta: float) -> void:
    if (is_instance_valid(_layout) or not _owned_payload.is_empty()) and not _allowed(get_parent(),_explicit):
        clear_layout()

static func calibration(snapshot: Dictionary) -> Dictionary:
    if not bool(snapshot.get("ok",false)):
        return Geometry.fail("invalid_calibration_survey")
    var models: Dictionary = snapshot["models"]
    if models.size()!=8 or TARGET_HEIGHT.size()!=8:
        return Geometry.fail("calibration_count")
    var result: Dictionary = {}
    for entry in Catalog.entries():
        var id: String = entry["id"]
        if not models.has(id) or not TARGET_HEIGHT.has(id):
            return Geometry.fail("missing_calibration")
        var original: AABB = models[id]["bounds"]
        if not Geometry.valid_bounds(original):
            return Geometry.fail("invalid_calibration_bounds")
        var factor: float = float(TARGET_HEIGHT[id])/original.size.y
        if not is_finite(factor) or factor<=0.0 or factor>20.0:
            return Geometry.fail("invalid_calibration_scale")
        result[id]={"factor":factor,"size":original.size*factor,"surface":entry["surface"]}
    return {"ok":true,"items":result}

# Diagnostic search only; show_layout always reruns all validations.
func find_floor(shop: Node,id: String,prefer: Vector2,explicit_qa: bool) -> Dictionary:
    if not _allowed(shop,explicit_qa) or not prefer.is_finite():
        return Geometry.fail("qa_disabled_or_unsafe")
    var survey: Dictionary=Geometry.survey(shop)
    var cal: Dictionary=calibration(survey)
    if not bool(cal.get("ok",false)) or not cal["items"].has(id):
        return Geometry.fail("missing_calibration")
    var factor: float=cal["items"][id]["factor"]
    var world: Node3D=shop.get("world")
    var best: Vector2=Vector2.ZERO
    var distance: float=INF
    var count: int=0
    for x in range(-7,8):
        for z in range(-7,8):
            var point:=Vector2(x,z)
            var a: Dictionary=Geometry.floor_candidate(survey,id,point,0,factor)
            var b: Dictionary=Geometry.floor_candidate(survey,id,point,1,factor)
            if not bool(a.get("ok",false)) or not bool(b.get("ok",false)):
                continue
            if not bool(Preview._physics_probe(world,a).get("ok",false)) or not bool(Preview._physics_probe(world,b).get("ok",false)):
                continue
            count+=1
            var d: float=point.distance_squared_to(prefer)
            if d<distance:
                best=point
                distance=d
    if count==0:
        return Geometry.fail("no_calibrated_floor_sample")
    return {"ok":true,"centre":best,"clear_count":count}

# Collect the actual imported triangle faces of the candidate support,
# transformed into shop coordinates. Reject excessive/missing geometry.
static func _collect_top(node: Node,pose: Transform3D,top_y: float,triangles: PackedVector3Array,budget: Array[int]) -> bool:
    if node is MeshInstance3D:
        var mesh: Mesh=(node as MeshInstance3D).mesh
        if mesh==null:
            return false
        var faces: PackedVector3Array=mesh.get_faces()
        budget[0]+=faces.size()
        if budget[0]>MAX_FACE_VERTICES or faces.size()%3!=0:
            return false
        for i in range(0,faces.size(),3):
            var a: Vector3=pose*faces[i]
            var b: Vector3=pose*faces[i+1]
            var c: Vector3=pose*faces[i+2]
            if not a.is_finite() or not b.is_finite() or not c.is_finite():
                return false
            if absf(a.y-top_y)<=CONTACT_TOLERANCE and absf(b.y-top_y)<=CONTACT_TOLERANCE and absf(c.y-top_y)<=CONTACT_TOLERANCE:
                triangles.append(a)
                triangles.append(b)
                triangles.append(c)
    for child in node.get_children():
        var transform: Transform3D=pose
        if child is Node3D:
            transform=pose*(child as Node3D).transform
        if not _collect_top(child,transform,top_y,triangles,budget):
            return false
    return true

# The bounding box is only a preliminary gate. Verify nine contact points
# (corners, edge midpoints, centre) on actual horizontal mesh triangles.
# This is a bounded sampling gate, not continuous structural stability.
static func _supported(parent: Dictionary,rect: Rect2) -> bool:
    var box: AABB=parent["bounds"]
    var usable: Rect2=Geometry.xz(box).grow(-EDGE_MARGIN)
    if usable.size.x<=0.0 or usable.size.y<=0.0 or not usable.encloses(rect):
        return false
    var triangles := PackedVector3Array()
    var budget: Array[int]=[0]
    var anchor: Node3D=parent["node"]
    if not _collect_top(anchor,anchor.transform,box.end.y,triangles,budget) or triangles.is_empty():
        return false
    for u in [0.0,0.5,1.0]:
        for v in [0.0,0.5,1.0]:
            var point: Vector2=rect.position+rect.size*Vector2(u,v)
            var origin:=Vector3(point.x,box.end.y+0.025,point.y)
            var found: bool=false
            for i in range(0,triangles.size(),3):
                var hit: Variant=Geometry3D.ray_intersects_triangle(origin,Vector3.DOWN,triangles[i],triangles[i+1],triangles[i+2])
                if hit is Vector3 and absf((hit as Vector3).y-box.end.y)<=CONTACT_TOLERANCE:
                    found=true
                    break
            if not found:
                return false
    return true

static func _abort(stage: Node3D, reason: String) -> Dictionary:
    stage.free()
    return Geometry.fail(reason)

# Each record: unique transient key, catalogue id, world XZ centre,
# integer quarter turn, and support key (empty for floor). Support must
# precede dependent object. No caller scale, snapshot or support height.
# A rejected request clears the entire old layout; no partial scene commit.
func show_layout(shop: Node,requests: Array,explicit_qa: bool) -> Dictionary:
    clear_layout()
    _explicit=explicit_qa
    if not _allowed(shop,explicit_qa):
        return Geometry.fail("qa_disabled_or_unsafe")
    if requests.is_empty() or requests.size()>MAX_LAYOUT:
        return Geometry.fail("layout_count")
    var survey: Dictionary=Geometry.survey(shop)
    var cal: Dictionary=calibration(survey)
    if not bool(cal.get("ok",false)):
        return cal
    var world: Node3D=shop.get("world")
    var stage:=Node3D.new()
    stage.name="TransientCalibratedLayout"
    var records: Dictionary={}
    for value in requests:
        if not value is Dictionary:
            return _abort(stage,"invalid_layout_record")
        var request: Dictionary=value
        if request.size()!=5 or not request.get("key") is String or not request.get("id") is String or not request.get("centre") is Vector2 or not request.get("turn") is int or not request.get("support") is String:
            return _abort(stage,"invalid_layout_record")
        var key: String=request["key"]
        var id: String=request["id"]
        var centre: Vector2=request["centre"]
        var turn: int=request["turn"]
        var support: String=request["support"]
        if key.is_empty() or key.length()>64 or records.has(key) or not cal["items"].has(id) or not centre.is_finite() or turn<0 or turn>3:
            return _abort(stage,"invalid_layout_pose")
        var item: Dictionary=cal["items"][id]
        var factor: float=item["factor"]
        var candidate: Dictionary={}
        if item["surface"]=="Floor":
            if not support.is_empty():
                return _abort(stage,"floor_support_forbidden")
            candidate=Geometry.floor_candidate(survey,id,centre,turn,factor)
            if not bool(candidate.get("ok",false)):
                return _abort(stage,str(candidate.get("reason","floor_rejected")))
        elif item["surface"]=="Tabletop":
            if support.is_empty() or not records.has(support) or records[support]["id"]!="EntryPlantStand" or not str(records[support]["support"]).is_empty():
                return _abort(stage,"missing_table_support")
            var size: Vector3=item["size"]
            var foot:=Vector2(size.x,size.z)
            if turn%2==1:
                foot=Vector2(foot.y,foot.x)
            var rect:=Rect2(centre-foot*0.5,foot)
            var parent: Dictionary=records[support]
            if not _supported(parent,rect):
                return _abort(stage,"unsupported_table_footprint")
            var parent_box: AABB=parent["bounds"]
            candidate={"ok":true,"rect":rect,"bottom_y":parent_box.end.y,"height":size.y}
        else:
            return _abort(stage,"unsupported_surface")
        var rect: Rect2=candidate["rect"]
        var bottom: float=candidate["bottom_y"]
        var height: float=candidate["height"]
        var expected:=AABB(Vector3(rect.position.x,bottom,rect.position.y),Vector3(rect.size.x,height,rect.size.y))
        if expected.end.y>float(survey["floor_y"])+2.4:
            return _abort(stage,"height_limit")
        for other in records:
            if other==support:
                continue
            var other_box: AABB=records[other]["bounds"]
            if expected.grow(OBJECT_GAP).intersects(other_box):
                return _abort(stage,"layout_overlap")
        var physical: Dictionary=Preview._physics_probe(world,candidate)
        if not bool(physical.get("ok",false)):
            return _abort(stage,str(physical.get("reason","physics_rejected")))
        var entry: Dictionary=Catalog.lookup(id)
        var packed: PackedScene=load(str(entry["asset"])) as PackedScene
        if packed==null:
            return _abort(stage,"missing_layout_model")
        var model: Node3D=packed.instantiate() as Node3D
        if model==null:
            return _abort(stage,"invalid_layout_model")
        var anchor:=Node3D.new()
        stage.add_child(anchor)
        anchor.add_child(model)
        if bool(shop.call("_stock_visual_has_collision",anchor)) or not anchor.find_children("*","Light3D",true,false).is_empty():
            return _abort(stage,"unsafe_layout_model")
        if not bool(shop.call("_apply_decor_staged_palette",anchor,id)):
            return _abort(stage,"decor_palette_rejected")
        var original: AABB=survey["models"][id]["bounds"]
        var pivot:=Vector3(original.get_center().x,original.position.y,original.get_center().z)
        var basis:=Basis(Vector3.UP,float(turn)*PI*0.5).scaled(Vector3.ONE*factor)
        anchor.transform=Transform3D(basis,Vector3(centre.x,bottom,centre.y)-basis*pivot)
        var actual: AABB=shop.call("_preview_mesh_bounds",anchor,anchor.transform)
        if not Geometry.valid_bounds(actual) or not actual.position.is_equal_approx(expected.position) or not actual.size.is_equal_approx(expected.size):
            return _abort(stage,"layout_bounds_mismatch")
        records[key]={"id":id,"support":support,"bounds":actual,"node":anchor}
    add_child(stage)
    stage.global_transform=world.global_transform
    _layout=stage
    var output: Dictionary={}
    for key in records:
        output[key]={"id":records[key]["id"],"support":records[key]["support"],"bounds":records[key]["bounds"]}
    return {"ok":true,"records":output,"count":records.size()}

# Transactional wrapper around the original destructive preview. A separate
# staging controller performs all current geometry checks while the committed
# layout remains untouched. Neither staged group has physics bodies.
# An owned QA snapshot represents one scene session, even if its placement
# list is empty. Prevent two controllers from restoring the same durable
# owned instance IDs into duplicate render nodes. Preview-only trials do
# not own payloads and are not blocked. Clear/revoke releases this guard.
func _owned_session_conflict(shop: Node) -> bool:
    for sibling in shop.get_children():
        if sibling!=self and sibling.get_script()==get_script():
            var other: Variant=sibling.get("_owned_payload")
            if other is Dictionary and not other.is_empty():
                return true
    return false

func _stage_owned(shop: Node,payload: Dictionary,explicit_qa: bool,publish: bool) -> Dictionary:
    if not _allowed(shop,explicit_qa):
        return Geometry.fail("qa_disabled_or_unsafe")
    if _owned_session_conflict(shop):
        return Geometry.fail("owned_session_active")
    var requests: Dictionary=Placement.calibrated_requests(payload)
    if not bool(requests.get("ok",false)):
        return requests
    var trial: Node3D=get_script().new()
    shop.add_child(trial)
    var result: Dictionary={"ok":true,"records":{},"count":0}
    if not requests["requests"].is_empty():
        result=trial.call("show_layout",shop,requests["requests"],true)
    if not bool(result.get("ok",false)):
        trial.free()
        return result
    if publish and not bool(shop.call("_write_save_safely",Placement.QA_PATH,payload)):
        trial.free()
        return Geometry.fail("not_published")
    # Only the verified .pending publication point commits. Failed promotion
    # is already recoverable; do not roll back a successfully published pose.
    clear_layout()
    var staged: Node3D=trial.get("_layout") as Node3D
    if is_instance_valid(staged):
        staged.reparent(self,true)
        trial.set("_layout",null)
        _layout=staged
    trial.free()
    _explicit=explicit_qa
    _owned_payload=payload.duplicate(true)
    return result

func begin_owned_layout(shop: Node,fixture: Dictionary,explicit_qa: bool) -> Dictionary:
    if not _allowed(shop,explicit_qa):
        return Geometry.fail("qa_disabled_or_unsafe")
    # Never overwrite a previous session or silently migrate synthetic grid
    # poses. A caller must restore the existing fixture or clean it explicitly.
    for suffix in ["",".pending",".bak",".draft"]:
        if FileAccess.file_exists(Placement.QA_PATH+suffix):
            return Geometry.fail("fixture_exists")
    if fixture.has(Placement.KEY):
        return Geometry.fail("fixture_already_has_placement")
    var candidate: Dictionary=fixture.duplicate(true)
    candidate[Placement.KEY]=Placement.calibrated_empty_state()
    return _stage_owned(shop,candidate,explicit_qa,true)

func owned_snapshot() -> Dictionary:
    return _owned_payload.duplicate(true)

func change_owned_pose(shop: Node,instance_id: int,centre: Vector2,turn: int,support: int,retract: bool,explicit_qa: bool) -> Dictionary:
    if not _allowed(shop,explicit_qa) or _owned_payload.is_empty():
        return Geometry.fail("qa_disabled_or_no_session")
    # Reject stale controllers, including a committed pending from another
    # session. Compare normalized JSON (disk numeric fields may be floats).
    var prior_recovered: bool=bool(shop.get("recovered_save"))
    var disk: Dictionary=shop.call("_select_valid_save_data",Placement.QA_PATH)
    shop.set("recovered_save",prior_recovered)
    if disk.is_empty() or disk!=JSON.parse_string(JSON.stringify(_owned_payload)):
        return Geometry.fail("stale_owned_layout")
    var candidate: Dictionary=Placement.stage_calibrated(_owned_payload,instance_id,centre,turn,support,retract,true)
    if not bool(candidate.get("ok",false)):
        return candidate
    return _stage_owned(shop,candidate["payload"],explicit_qa,true)

# Bounded atomic multi-object edit. Intermediate payloads are never
# published or rendered. The existing geometry/ownership and save gates
# validate the final arrangement once (e.g. retract dependent, move
# support, re-place dependent). Single-pose support guards stay intact.
func change_owned_batch(shop: Node,operations: Array,explicit_qa: bool) -> Dictionary:
    if not _allowed(shop,explicit_qa) or _owned_payload.is_empty():
        return Geometry.fail("qa_disabled_or_no_session")
    if operations.is_empty() or operations.size()>MAX_LAYOUT:
        return Geometry.fail("invalid_batch_count")
    var prior_recovered: bool=bool(shop.get("recovered_save"))
    var disk: Dictionary=shop.call("_select_valid_save_data",Placement.QA_PATH)
    shop.set("recovered_save",prior_recovered)
    if disk.is_empty() or disk!=JSON.parse_string(JSON.stringify(_owned_payload)):
        return Geometry.fail("stale_owned_layout")
    var candidate: Dictionary=_owned_payload.duplicate(true)
    for value in operations:
        if not value is Dictionary or value.size()!=5 or not value.get("instance_id") is int or not value.get("centre") is Vector2 or not value.get("turn") is int or not value.get("support") is int or not value.get("retract") is bool:
            return Geometry.fail("invalid_batch_record")
        if not (value["centre"] as Vector2).is_finite():
            return Geometry.fail("invalid_batch_centre")
        var staged: Dictionary=Placement.stage_calibrated(candidate,value["instance_id"],value["centre"],value["turn"],value["support"],value["retract"],true)
        if not bool(staged.get("ok",false)):
            return staged
        candidate=staged["payload"]
    return _stage_owned(shop,candidate,explicit_qa,true)

func restore_owned_layout(shop: Node,explicit_qa: bool) -> Dictionary:
    if not _allowed(shop,explicit_qa):
        return Geometry.fail("qa_disabled_or_unsafe")
    var prior_recovered: bool=bool(shop.get("recovered_save"))
    var payload: Dictionary=shop.call("_select_valid_save_data",Placement.QA_PATH)
    shop.set("recovered_save",prior_recovered)
    if payload.is_empty():
        return Geometry.fail("no_valid_fixture")
    return _stage_owned(shop,payload,explicit_qa,false)
