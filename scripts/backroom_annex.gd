extends RefCounted
## TR-15C isolated east annex prototype. It does not remove the current east
## wall, move the live cabinet, register shop lighting or change saved stock.
## The caller must perform those integration steps atomically in a later stage.
const Rack = preload("res://scripts/backroom_rack.gd")
const Capacity = preload("res://scripts/backroom_capacity.gd")
const ROOM_CENTER: Vector3 = Vector3(8.25,0,-11.55)
const ROOM_SIZE: Vector3 = Vector3(6.0,3.3,6.0)
const JOIN_X: float = 5.25
const DOOR_Z: float = -11.95
const DOOR_WIDTH: float = 1.50
const DOOR_HEIGHT: float = 2.40
const PLAYER_RADIUS: float = 0.30
const PLAYER_HEIGHT: float = 1.70
const CABINET_RELOCATION: Vector3 = Vector3(10.73,0,-10.0)
const CABINET_ROTATION_Y: float = -PI/2.0

static func rack_position(index: int) -> Vector3:
    if index == 2:
        return Vector3(6.8,0,-13.85)
    if index == 3:
        return Vector3(9.9,0,-13.85)
    return Vector3.INF

static func passage_bounds() -> AABB:
    return AABB(Vector3(JOIN_X-0.10,0,DOOR_Z-DOOR_WIDTH*0.5),Vector3(0.20,DOOR_HEIGHT,DOOR_WIDTH))

static func approach_points(level: Variant) -> Array[Vector3]:
    var points: Array[Vector3] = []
    var count: int = Capacity.rack_count_for_level(level)
    if count < 3:
        return points
    points.append(Vector3(3.0,0,DOOR_Z))
    points.append(Vector3(JOIN_X,0,DOOR_Z))
    points.append(Vector3(6.4,0,DOOR_Z))
    for index in range(2,count):
        var at: Vector3 = rack_position(index)
        points.append(Vector3(at.x,0,at.z+1.20))
    return points

# A caller supplies the original shop box/surface/tape factories. Solid shell
# parts carry wall/floor collisions; decorative trim and ceiling do not.
static func build(parent: Node3D, level: Variant, shell_box: Callable, surface_box: Callable, stock_box: Callable, tape: Callable) -> Dictionary:
    var count: int = Capacity.rack_count_for_level(level)
    if not is_instance_valid(parent) or count < 3 or parent.has_node("EastReserveAnnex"):
        return {}
    if not shell_box.is_valid() or not surface_box.is_valid() or not stock_box.is_valid() or not tape.is_valid():
        return {}
    var annex := Node3D.new()
    annex.name = "EastReserveAnnex"
    parent.add_child(annex)
    var wall := Color("d9dcd1")
    var steel := Color("61756c")
    var board := Color("c1af91")
    shell_box.call(annex,Vector3(ROOM_CENTER.x,-0.17,ROOM_CENTER.z),Vector3(6.0,0.34,6.0),Color("9a8d77"),"AnnexFloor",true)
    shell_box.call(annex,Vector3(11.25,1.65,-11.55),Vector3(0.20,3.3,6.0),wall,"AnnexEastWall",true)
    shell_box.call(annex,Vector3(8.25,1.65,-14.55),Vector3(6.0,3.3,0.20),wall,"AnnexNorthWall",true)
    shell_box.call(annex,Vector3(8.25,1.65,-8.55),Vector3(6.0,3.3,0.20),wall,"AnnexSouthWall",true)
    shell_box.call(annex,Vector3(8.25,3.35,-11.55),Vector3(6.0,0.16,6.0),Color("f7f2e9"),"AnnexCeiling",false)
    # Split the replacement west wall around the actual doorway opening.
    shell_box.call(annex,Vector3(JOIN_X,1.65,-13.625),Vector3(0.20,3.3,1.85),wall,"AnnexJoinNorth",true)
    shell_box.call(annex,Vector3(JOIN_X,1.65,-9.875),Vector3(0.20,3.3,2.65),wall,"AnnexJoinSouth",true)
    shell_box.call(annex,Vector3(JOIN_X,2.85,DOOR_Z),Vector3(0.20,0.90,DOOR_WIDTH),wall,"AnnexDoorLintel",true)
    for side in [-1,1]:
        surface_box.call(annex,Vector3(JOIN_X,1.20,DOOR_Z+float(side)*0.79),Vector3(0.26,2.4,0.08),steel,"AnnexDoorJamb","paint")
        var label := Label3D.new()
        label.name = "AnnexWayfinding%d" % side
        label.text = "RESERVE EXPANSION" if side < 0 else "MAIN STOCKROOM"
        label.position = Vector3(JOIN_X+float(side)*0.14,2.57,DOOR_Z)
        label.rotation.y = float(side)*PI/2.0
        label.font_size = 28
        label.pixel_size = 0.0025
        label.modulate = Color("fff1d7")
        label.outline_size = 3
        annex.add_child(label)
    surface_box.call(annex,Vector3(JOIN_X,2.48,DOOR_Z),Vector3(0.26,0.16,1.66),steel,"AnnexDoorHeader","paint")
    # Reuse the shop's cached wood/paint surface materials. These upper
    # trim strips remain inside the room shell and above the player.
    var trim := Color("ad9778")
    surface_box.call(annex,Vector3(11.11,2.70,-11.55),Vector3(0.08,0.12,5.72),trim,"AnnexEastWoodTrim","wood")
    surface_box.call(annex,Vector3(8.25,2.70,-8.69),Vector3(5.72,0.12,0.08),trim,"AnnexSouthWoodTrim","wood")
    surface_box.call(annex,Vector3(11.11,3.10,-11.55),Vector3(0.08,0.10,5.72),steel,"AnnexEastCrownTrim","paint")
    surface_box.call(annex,Vector3(8.25,3.10,-8.69),Vector3(5.72,0.10,0.08),steel,"AnnexSouthCrownTrim","paint")
    # Wall-mounted visual details only: no extra collision bodies, timers,
    # animated lights or changes to the 12-cell-per-rack capacity contract.
    # The plate faces into the room (+Z), safely above the north rack tops.
    surface_box.call(annex,Vector3(8.25,2.83,-14.41),Vector3(3.20,0.54,0.08),steel,"AnnexCapacityPlate","paint")
    var capacity_plate := Label3D.new()
    capacity_plate.name = "AnnexCapacityText"
    capacity_plate.text = "STOCKROOM %02d  |  %d SLOTS" % [int(level)+1,Capacity.capacity_for_level(level)]
    capacity_plate.position = Vector3(8.25,2.83,-14.35)
    capacity_plate.font_size = 42
    capacity_plate.pixel_size = 0.0024
    capacity_plate.modulate = Color("fff1d7")
    capacity_plate.outline_size = 4
    annex.add_child(capacity_plate)
    # A visible fitting gives the existing warm light a believable source.
    # It stays at ceiling height, outside the standing player envelope.
    surface_box.call(annex,Vector3(8.25,3.22,-11.55),Vector3(1.38,0.10,0.40),steel,"AnnexCeilingFixture","paint")
    shell_box.call(annex,Vector3(8.25,3.15,-11.55),Vector3(1.20,0.06,0.30),Color("fff1dc"),"AnnexCeilingDiffuser",false)
    var light := OmniLight3D.new()
    light.name = "AnnexWarmLight"
    light.position = Vector3(8.25,2.85,-11.55)
    light.light_color = Color("fff1dc")
    light.light_energy = 0.85
    light.omni_range = 5.5
    light.shadow_enabled = false
    light.set_meta("normal_energy",0.85)
    annex.add_child(light)
    var cells: Array[Node3D] = []
    var labels: Array[Label3D] = []
    for index in range(2,count):
        var at: Vector3 = rack_position(index)
        var result: Dictionary = Rack.build(annex,index,at,steel,board,surface_box,stock_box,tape)
        if result.is_empty():
            annex.free()
            return {}
        cells.append_array(result["cells"])
        labels.append_array(result["labels"])
        var marker := Label3D.new()
        marker.name = "AnnexRackMarker%d" % (index+1)
        marker.text = "RACK %02d  |  12 SLOTS" % (index+1)
        marker.position = at + Vector3(0,2.48,0.46)
        marker.font_size = 30
        marker.pixel_size = 0.0024
        marker.modulate = Color("fff1d7")
        marker.outline_size = 4
        annex.add_child(marker)
    return {"annex":annex,"cells":cells,"labels":labels,"light":light,"cabinet_position":CABINET_RELOCATION,"cabinet_rotation_y":CABINET_ROTATION_Y}
