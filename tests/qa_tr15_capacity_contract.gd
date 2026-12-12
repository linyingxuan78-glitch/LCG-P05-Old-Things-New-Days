extends SceneTree
# Independent pure-data QA. No shop scene, renderer or save writes.
const Capacity = preload("res://scripts/backroom_capacity.gd")
const Rack = preload("res://scripts/backroom_rack.gd")
const Annex = preload("res://scripts/backroom_annex.gd")
var checks: int = 0
var failures: Array[String] = []

func _expect(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures.append(label)

func _stock(first: int, second: int = 0) -> Array:
    var values: Array = []
    values.resize(27)
    values.fill(0)
    values[0] = first
    values[1] = second
    return values

func _initialize() -> void:
    for level in range(3):
        var cap: int = 24 + level * 12
        _expect(Capacity.capacity_for_level(level) == cap, "capacity")
        _expect(Capacity.rack_count_for_level(level) == level + 2, "rack count")
        _expect(Capacity.physical_capacity_matches(level, cap), "physical cells match")
        _expect(not Capacity.physical_capacity_matches(level, cap - 1), "physical cells short")
        _expect(not Capacity.physical_capacity_matches(level, cap + 1), "physical cells extra")
        for used in range(cap + 1):
            _expect(Capacity.free_cells(level, used) == cap - used, "free cells")
            _expect(Capacity.can_accept(level, used) == (used < cap), "single stock limit")
            _expect(not Capacity.can_accept(level, used, cap - used + 1), "overflow purchase")
        var full: Dictionary = {"backroom_upgrade_level":level,"backroom_stock":_stock(cap - 1, 1)}
        var parsed: Dictionary = Capacity.decode_reserve(full, 27)
        _expect(bool(parsed.get("ok",false)) and int(parsed.get("used",-1)) == cap, "exact-capacity save")
        var before: Dictionary = full.duplicate(true)
        if bool(parsed.get("ok",false)):
            parsed["stock"][0] = 0
        _expect(full == before, "decoded data must not alias or mutate payload")
        var overflow: Dictionary = {"backroom_upgrade_level":level,"backroom_stock":_stock(cap,1)}
        _expect(not bool(Capacity.decode_reserve(overflow,27).get("ok",false)), "reject summed overflow")
    for invalid in [-1,3,0.25,"1",null,true,INF,NAN,[],{}]:
        _expect(Capacity.capacity_for_level(invalid) == -1, "invalid tier")
        _expect(not bool(Capacity.decode_reserve({"backroom_upgrade_level":invalid,"backroom_stock":_stock(0)},27).get("ok",false)), "invalid persisted tier")
    for invalid in [-1,49,1.5,"1",null,true,INF,NAN]:
        var stock: Array = _stock(0)
        stock[0] = invalid
        _expect(not bool(Capacity.decode_reserve({"backroom_stock":stock},27).get("ok",false)), "invalid stock")
    var legacy: Dictionary = Capacity.decode_reserve({},27)
    _expect(bool(legacy.get("ok",false)) and legacy.get("capacity") == 24 and legacy.get("used") == 0, "legacy empty reserve")
    _expect(bool(Capacity.decode_reserve({"backroom_stock":_stock(24)},27).get("ok",false)), "legacy full reserve")
    _expect(not bool(Capacity.decode_reserve({"backroom_stock":_stock(25)},27).get("ok",false)), "legacy cannot exceed 24")
    _expect(not bool(Capacity.decode_reserve({"backroom_upgrade_level":1},27).get("ok",false)), "expanded reserve missing")
    _expect(not bool(Capacity.decode_reserve({"backroom_stock":[1]},27).get("ok",false)), "wrong SKU count")
    _expect(not bool(Capacity.decode_reserve({"backroom_stock":{}},27).get("ok",false)), "wrong reserve type")
    _expect(not bool(Capacity.decode_reserve({},0).get("ok",false)), "invalid SKU count")
    _expect(Capacity.capacity_for_level(1.0) == 36, "JSON whole-number level")
    _expect(not Capacity.can_accept(1,35,2), "reject batch exceeding free cells")
    _expect(Capacity.can_accept(1,34,2), "accept exact batch")
    _expect(not Capacity.can_accept(1,34,0), "reject zero batch")
    _expect(not Capacity.can_accept(1,-1), "reject invalid used count")
    _check_modular_racks()
    _check_annex_layout()
    _check_upgrade_preparation()
    _check_upgrade_quotes()
    if failures.is_empty():
        print("TR15 CAPACITY CONTRACT PASS: ",checks," checks")
        quit(0)
    else:
        for failure in failures:
            printerr("TR15 CAPACITY CONTRACT FAIL: ",failure)
        quit(1)


# Lightweight factories verify the rack's contract without renderer assets.
# The real shop will supply its existing cached material and mesh factories.
func _rack_box(parent: Node3D, at: Vector3, size: Vector3, _tint: Color, label: String) -> Node3D:
    var node := Node3D.new()
    node.name = label
    node.position = at
    node.set_meta("fixture_size",size)
    parent.add_child(node)
    return node

func _rack_surface(parent: Node3D, at: Vector3, size: Vector3, tint: Color, label: String, finish: String) -> Node3D:
    var node: Node3D = _rack_box(parent,at,size,tint,label)
    node.set_meta("fixture_finish",finish)
    return node

func _rack_tape(parent: Node3D, at: Vector3, size: Vector3, label: String) -> void:
    _rack_box(parent,at,size,Color.WHITE,label)

func _check_modular_racks() -> void:
    var room := Node3D.new()
    var all_names: Dictionary = {}
    var box_factory := Callable(self,"_rack_box")
    var surface_factory := Callable(self,"_rack_surface")
    var tape_factory := Callable(self,"_rack_tape")
    for index in range(4):
        var at := Vector3(float(index)*3.10,0,-13.85)
        var result: Dictionary = Rack.build(room,index,at,Color("61756c"),Color("c1af91"),surface_factory,box_factory,tape_factory)
        _expect(not result.is_empty(),"rack build")
        if result.is_empty():
            continue
        var rack: StaticBody3D = result["rack"]
        var cells: Array = result["cells"]
        var labels: Array = result["labels"]
        _expect(rack.position == at and rack.get_meta("kind") == "reserve_rack","rack transform and interaction kind")
        _expect(cells.size() == 12 and labels.size() == 12,"twelve indexed cells and labels")
        var collision: CollisionShape3D = rack.get_child(0) as CollisionShape3D
        _expect(collision != null and collision.shape is BoxShape3D,"rack box collision")
        if collision != null and collision.shape is BoxShape3D:
            _expect((collision.shape as BoxShape3D).size == Vector3(2.30,2.35,0.85) and is_equal_approx(collision.position.y,1.175),"original collision envelope")
        var shelves: int = 0
        var uprights: int = 0
        for child in rack.get_children():
            if child.get_meta("fixture_finish","") == "wood":
                shelves += 1
            if child.get_meta("fixture_finish","") == "paint":
                uprights += 1
        _expect(shelves == 4 and uprights == 4,"four shelves and four uprights")
        for i in range(cells.size()):
            var cell: Node3D = cells[i]
            var label: Label3D = labels[i]
            var slot_name: String = "ReserveSlot%02d" % (index*12+i+1)
            var expected := Vector3(-0.74+float(i%3)*0.74,0.15+floorf(float(i)/3.0)*0.55,0)
            _expect(str(cell.name) == slot_name and not all_names.has(slot_name),"global unique cell index")
            all_names[slot_name] = true
            _expect(cell.position.is_equal_approx(expected) and not cell.visible,"original cell position and empty visibility")
            _expect(label.get_parent() == cell and label.name == "ReserveSkuLabel","cell label reference")
            _expect(cell.has_node("ReservePackage/Tape") and cell.has_node("ReservePackage/TapeTop"),"packing tape interface")
        _expect(Rack.build(room,index,at,Color.WHITE,Color.WHITE,surface_factory,box_factory,tape_factory).is_empty(),"duplicate rack rejected")
    _expect(all_names.size() == 48 and room.get_child_count() == 4,"full modular provision")
    _expect(Rack.build(room,4,Vector3.ZERO,Color.WHITE,Color.WHITE,surface_factory,box_factory,tape_factory).is_empty(),"unsupported fifth rack rejected")
    _expect(not Rack.cell_position(-1).is_finite() and not Rack.cell_position(12).is_finite(),"invalid local cell index")
    room.free()


func _annex_shell(parent: Node3D, at: Vector3, size: Vector3, tint: Color, label: String, solid: bool) -> Node3D:
    var node: Node3D = _rack_box(parent,at,size,tint,label)
    node.set_meta("solid",solid)
    return node

func _clearance_box(a: Vector3, b: Vector3) -> AABB:
    var low := Vector3(minf(a.x,b.x)-Annex.PLAYER_RADIUS,0.01,minf(a.z,b.z)-Annex.PLAYER_RADIUS)
    var high := Vector3(maxf(a.x,b.x)+Annex.PLAYER_RADIUS,Annex.PLAYER_HEIGHT,maxf(a.z,b.z)+Annex.PLAYER_RADIUS)
    return AABB(low,high-low)

# Coincident wall and doorway edges can overlap by a few float32 ULPs.
# Permit only numerical boundary contact, not an actual obstruction.
func _intrudes_into_opening(body: AABB, opening: AABB) -> bool:
    var overlap: AABB = body.intersection(opening)
    const EPSILON: float = 0.0001
    return overlap.size.x > EPSILON and overlap.size.y > EPSILON and overlap.size.z > EPSILON

func _check_annex_layout() -> void:
    var sample := AABB(Vector3.ZERO,Vector3.ONE)
    _expect(not _intrudes_into_opening(AABB(Vector3(0.999999,0,0),Vector3.ONE),sample),"boundary rounding is not an obstruction")
    _expect(_intrudes_into_opening(AABB(Vector3(0.99,0,0),Vector3.ONE),sample),"real doorway intrusion still rejected")
    var shell_factory := Callable(self,"_annex_shell")
    var surface_factory := Callable(self,"_rack_surface")
    var stock_factory := Callable(self,"_rack_box")
    var tape_factory := Callable(self,"_rack_tape")
    for level in [1,2]:
        var room := Node3D.new()
        var result: Dictionary = Annex.build(room,level,shell_factory,surface_factory,stock_factory,tape_factory)
        _expect(not result.is_empty(),"annex built for expansion level")
        if result.is_empty():
            room.free()
            continue
        var annex: Node3D = result["annex"]
        var cells: Array = result["cells"]
        var labels: Array = result["labels"]
        _expect(cells.size() == level*12 and labels.size() == level*12,"annex additional cells")
        _expect(Capacity.physical_capacity_matches(level,24+cells.size()),"base plus annex capacity")
        for i in range(cells.size()):
            _expect(str(cells[i].name) == "ReserveSlot%02d" % (25+i),"annex global slot numbering")
        var floor_node: Node3D = annex.get_node("AnnexFloor")
        var floor_size: Vector3 = floor_node.get_meta("fixture_size")
        _expect(is_equal_approx(floor_node.position.y+floor_size.y*0.5,0.0),"annex floor flush with base")
        var light: OmniLight3D = result["light"]
        _expect(light.get_parent() == annex and not light.shadow_enabled and is_equal_approx(light.light_energy,0.85),"steady annex lighting")
        var plaque: Label3D = annex.get_node_or_null("AnnexCapacityText") as Label3D
        _expect(plaque!=null and plaque.text=="STOCKROOM %02d  |  %d SLOTS" % [level+1,24+level*12],"annex capacity sign matches physical tier")
        for index in range(2,level+2):
            var marker: Label3D = annex.get_node_or_null("AnnexRackMarker%d" % (index+1)) as Label3D
            _expect(marker!=null and marker.text=="RACK %02d  |  12 SLOTS" % (index+1),"annex rack marker")
        _expect(not annex.has_node("AnnexRackMarker%d" % (level+3)),"no phantom rack marker")
        for fixture_name in ["AnnexCapacityPlate","AnnexCeilingFixture","AnnexCeilingDiffuser","AnnexEastWoodTrim","AnnexSouthWoodTrim","AnnexEastCrownTrim","AnnexSouthCrownTrim"]:
            var fixture: Node3D = annex.get_node_or_null(fixture_name) as Node3D
            _expect(fixture!=null and not fixture.get_meta("solid",false),"decorative fixture is non-solid: "+fixture_name)
            if fixture!=null:
                var dimensions: Vector3 = fixture.get_meta("fixture_size")
                _expect(fixture.position.y-dimensions.y*0.5>Annex.PLAYER_HEIGHT,"decorative fixture above player: "+fixture_name)
        var doorway: AABB = Annex.passage_bounds()
        _expect(doorway.size.z > 2.0*Annex.PLAYER_RADIUS and doorway.size.y > Annex.PLAYER_HEIGHT,"doorway capsule clearance")
        var obstacles: Array[AABB] = []
        for child in annex.get_children():
            if child.get_meta("solid",false):
                var dimensions: Vector3 = child.get_meta("fixture_size")
                var body: AABB = AABB(child.position-dimensions*0.5,dimensions)
                if child.name != "AnnexFloor":
                    obstacles.append(body)
                    _expect(not _intrudes_into_opening(body,doorway),"wall does not obstruct doorway: "+str(child.name))
            elif child is StaticBody3D:
                var collision: CollisionShape3D = child.get_child(0) as CollisionShape3D
                var dimensions: Vector3 = (collision.shape as BoxShape3D).size
                obstacles.append(AABB(child.position+collision.position-dimensions*0.5,dimensions))
        # Current cabinet blocks the proposed doorway. Its relocation is a
        # required later integration step, not an automatic live-world edit.
        var old_cabinet := AABB(Vector3(4.73-0.33,0,-12.02-0.72),Vector3(0.66,1.94,1.44))
        var cabinet_at: Vector3 = result["cabinet_position"]
        var new_cabinet := AABB(cabinet_at-Vector3(0.33,0,0.72),Vector3(0.66,1.94,1.44))
        var points: Array[Vector3] = Annex.approach_points(level)
        _expect(points.size() == level+3,"annex approach waypoints")
        _expect(_clearance_box(points[0],points[1]).intersects(old_cabinet),"old cabinet obstructs entrance")
        obstacles.append(new_cabinet)
        for i in range(points.size()-1):
            var sweep: AABB = _clearance_box(points[i],points[i+1])
            for obstacle in obstacles:
                _expect(not sweep.intersects(obstacle),"proposed walkway clearance")
        _expect(Annex.build(room,level,shell_factory,surface_factory,stock_factory,tape_factory).is_empty(),"duplicate annex rejected")
        room.free()
    var empty_room := Node3D.new()
    for invalid in [0,-1,3,1.5,"1"]:
        _expect(Annex.build(empty_room,invalid,shell_factory,surface_factory,stock_factory,tape_factory).is_empty(),"invalid or base expansion rejected")
    _expect(empty_room.get_child_count() == 0,"invalid expansion leaves room untouched")
    empty_room.free()

func _check_upgrade_preparation() -> void:
    var current: Dictionary = {"cash":100,"day_cost":7,"total_wholesale":19,"backroom_stock":_stock(24),"condition_reserve":{"0":[3,7]},"textile_reserve_variants":{"1":[1,2]}}
    var original: Dictionary = current.duplicate(true)
    var attempt: Dictionary = Capacity.prepare_upgrade(current,27,1,35,36)
    _expect(bool(attempt.get("ok",false)),"first expansion candidate")
    if bool(attempt.get("ok",false)):
        var next: Dictionary = attempt["payload"]
        _expect(int(next["cash"])==65 and int(next["day_cost"])==42,"upgrade accounting")
        _expect(int(next["total_wholesale"])==19,"expansion not wholesale")
        _expect(next["backroom_stock"]==original["backroom_stock"] and next["condition_reserve"]==original["condition_reserve"] and next["textile_reserve_variants"]==original["textile_reserve_variants"],"upgrade preserves reserve ledgers")
        _expect(not bool(Capacity.prepare_upgrade(next,27,1,35,36).get("ok",false)),"duplicate purchase rejected")
        var final_attempt: Dictionary = Capacity.prepare_upgrade(next,27,2,65,48)
        _expect(bool(final_attempt.get("ok",false)),"second upgrade exact funds")
        if bool(final_attempt.get("ok",false)):
            var final_payload: Dictionary = final_attempt["payload"]
            _expect(int(final_payload["cash"])==0 and int(final_payload["day_cost"])==107,"second upgrade accounting")
            _expect(not bool(Capacity.prepare_upgrade(final_payload,27,3,1,60).get("ok",false)),"max tier rejected")
        next["backroom_stock"][0]=0
        next["condition_reserve"]["0"][0]=0
    _expect(current==original,"discarded staged purchase leaves original intact")
    _expect(not bool(Capacity.prepare_upgrade(current,27,2,35,48).get("ok",false)),"cannot skip tier")
    _expect(not bool(Capacity.prepare_upgrade(current,27,1,101,36).get("ok",false)),"insufficient funds")
    _expect(not bool(Capacity.prepare_upgrade(current,27,1,35,24).get("ok",false)),"missing physical capacity")
    for invalid_fee in [0,-1,1.5,"35",true,null,INF,NAN]:
        _expect(not bool(Capacity.prepare_upgrade(current,27,1,invalid_fee,36).get("ok",false)),"invalid expansion fee")
    var overflowing: Dictionary = current.duplicate(true)
    overflowing["day_cost"]=2147483647
    _expect(not bool(Capacity.prepare_upgrade(overflowing,27,1,1,36).get("ok",false)),"outlay overflow rejected")
    _expect(current==original,"rejected purchases never mutate snapshot")


func _check_upgrade_quotes() -> void:
    var snapshot: Dictionary = {"cash":100,"day_cost":7,"total_sales":7,"backroom_stock":_stock(24)}
    var before: Dictionary = snapshot.duplicate(true)
    var quote: Dictionary = Capacity.quote_next_upgrade(snapshot,27)
    _expect(not bool(quote.get("available",false)) and quote.get("reason")=="sales_locked" and quote.get("sales_remaining")==1,"first tier sales gate")
    _expect(snapshot==before,"locked quote does not mutate save")
    snapshot["total_sales"]=8
    snapshot["cash"]=44
    quote=Capacity.quote_next_upgrade(snapshot,27)
    _expect(not bool(quote.get("available",false)) and quote.get("reason")=="insufficient_cash","first tier affordability")
    snapshot["cash"]=45
    before=snapshot.duplicate(true)
    quote=Capacity.quote_next_upgrade(snapshot,27)
    _expect(bool(quote.get("available",false)) and quote.get("target")==1 and quote.get("capacity")==36 and quote.get("fee")==45 and quote.get("cash_after")==0,"first tier exact funds")
    _expect(snapshot==before and not quote.has("payload"),"quote cannot commit or expose staged save")
    snapshot["backroom_upgrade_level"]=1
    snapshot["backroom_stock"]=_stock(36)
    snapshot["cash"]=100
    snapshot["total_sales"]=19
    quote=Capacity.quote_next_upgrade(snapshot,27)
    _expect(not bool(quote.get("available",false)) and quote.get("reason")=="sales_locked" and quote.get("required_sales")==20,"second tier sales gate")
    snapshot["total_sales"]=20
    quote=Capacity.quote_next_upgrade(snapshot,27)
    _expect(bool(quote.get("available",false)) and quote.get("target")==2 and quote.get("capacity")==48 and quote.get("fee")==85 and quote.get("cash_after")==15,"second tier quote")
    snapshot["backroom_upgrade_level"]=2
    _expect(Capacity.quote_next_upgrade(snapshot,27).get("reason")=="maximum_level","no fourth tier")
    snapshot["backroom_upgrade_level"]=1
    for invalid in [-1,1.5,"20",true,null,INF,NAN]:
        snapshot["total_sales"]=invalid
        _expect(Capacity.quote_next_upgrade(snapshot,27).get("reason")=="invalid_sales","invalid sales rejected")
    snapshot["total_sales"]=20
    snapshot["day_cost"]=2147483647
    _expect(Capacity.quote_next_upgrade(snapshot,27).get("reason")=="outlay_overflow","quote rejects outlay overflow")
    snapshot["backroom_stock"]=_stock(37)
    _expect(Capacity.quote_next_upgrade(snapshot,27).get("reason")=="invalid_current_reserve","quote rejects invalid reserve")
