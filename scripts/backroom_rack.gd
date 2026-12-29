extends RefCounted
## Reusable 12-cell reserve rack, extracted from the original shop layout.
## No stock mutations, prices, upgrade purchases or material ownership.
## Callbacks preserve shop-owned geometry/material caches and packing tape.

const Capacity = preload("res://scripts/backroom_capacity.gd")
const ROWS: int = 4
const COLUMNS: int = 3
const SIZE: Vector3 = Vector3(2.30,2.35,0.85)

static func cell_position(index: int) -> Vector3:
    if index < 0 or index >= Capacity.CELLS_PER_RACK:
        return Vector3.INF
    return Vector3(-0.74 + float(index % COLUMNS) * 0.74, 0.15 + floorf(float(index) / float(COLUMNS)) * 0.55, 0)

static func build(parent: Node3D, rack_index: int, at: Vector3, steel: Color, board: Color, surface_box: Callable, box: Callable, tape: Callable) -> Dictionary:
    if not is_instance_valid(parent) or rack_index < 0 or rack_index >= Capacity.MAX_CAPACITY / Capacity.CELLS_PER_RACK:
        return {}
    if not at.is_finite() or not surface_box.is_valid() or not box.is_valid() or not tape.is_valid():
        return {}
    var rack_name: String = "ReserveRack%d" % (rack_index+1)
    if parent.has_node(NodePath(rack_name)):
        return {}
    var rack := StaticBody3D.new()
    rack.name = rack_name
    rack.position = at
    rack.set_meta("kind","reserve_rack")
    parent.add_child(rack)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = SIZE
    collision.shape = shape
    collision.position = Vector3(0,SIZE.y*0.5,0)
    rack.add_child(collision)
    var cells: Array[Node3D] = []
    var labels: Array[Label3D] = []
    var uprights: Array[Node3D]=[]
    var shelves: Array[Node3D]=[]
    for x in [-1.10,1.10]:
        for z in [-0.36,0.36]:
            uprights.append(surface_box.call(rack,Vector3(x,1.175,z),Vector3(0.08,2.35,0.08),steel,"Upright","paint"))
    for row in range(ROWS):
        var support: float = cell_position(row*COLUMNS).y
        shelves.append(surface_box.call(rack,Vector3(0,support-0.035,0),Vector3(2.28,0.07,0.82),board,"ShelfSurface","wood"))
        for column in range(COLUMNS):
            var index: int = row*COLUMNS+column
            var cell := Node3D.new()
            cell.name = "ReserveSlot%02d" % (rack_index*Capacity.CELLS_PER_RACK+index+1)
            cell.position = cell_position(index)
            rack.add_child(cell)
            var parcel: Node3D = box.call(cell,Vector3(0,0.20,0),Vector3(0.62,0.40,0.66),Color("bba47c"),"ReservePackage")
            tape.call(parcel,Vector3(0,0,0.335),Vector3(0.09,0.40,0.006),"Tape")
            tape.call(parcel,Vector3(0,0.203,0),Vector3(0.09,0.006,0.66),"TapeTop")
            box.call(cell,Vector3(0,0.15,0.345),Vector3(0.58,0.22,0.018),Color("f0e7d3"),"StockLabelBacking")
            box.call(cell,Vector3(0,0.02,0.30),Vector3(0.58,0.04,0.12),Color("9b8d73"),"StockLabelFoot")
            var label := Label3D.new()
            label.name = "ReserveSkuLabel"
            label.position = Vector3(0,0.15,0.36)
            label.font_size = 25
            label.pixel_size = 0.0022
            label.outline_size = 0
            label.modulate = Color("332c25")
            cell.add_child(label)
            cell.visible = false
            cells.append(cell)
            labels.append(label)
    # Rack identification within the existing frame, no new storage cell.
    box.call(rack,Vector3(0,2.29,0.38),Vector3(1.84,0.11,0.035),Color("344a44"),"ReserveRackHeader")
    var header:=Label3D.new()
    header.name="ReserveRackIdentifier"
    header.position=Vector3(0,2.29,0.405)
    header.text="RESERVE %02d · 12 CELLS" % (rack_index+1)
    header.font_size=26
    header.pixel_size=0.0025
    header.outline_size=0
    header.modulate=Color("ffffff")
    rack.add_child(header)
    _batch_structure(rack,uprights,"ReserveUprightBatch")
    _batch_structure(rack,shelves,"ReserveShelfBatch")
    return {"rack":rack,"cells":cells,"labels":labels}

# DEV 137: use local transforms because expansion racks are staged off-tree.
# Only original fixed structural meshes are eligible. Mock geometry factories
# used by the isolated capacity contract may return no visual mesh.
static func _batch_structure(rack: Node3D, holders: Array[Node3D], label: String) -> void:
    if holders.size()!=4:
        return
    var sources: Array[MeshInstance3D]=[]
    var submitted: Array[Transform3D]=[]
    var shared: Mesh=null
    var finish: Material=null
    for holder in holders:
        if holder==null or holder.get_child_count()!=1:
            return
        var visual: MeshInstance3D=holder.get_child(0) as MeshInstance3D
        if visual==null or not visual.mesh is BoxMesh or visual.material_override==null:
            return
        if shared==null:
            shared=visual.mesh
            finish=visual.material_override
        elif (visual.mesh as BoxMesh).size!=(shared as BoxMesh).size or visual.material_override!=finish or visual.cast_shadow!=sources[0].cast_shadow:
            return
        sources.append(visual)
        submitted.append(holder.transform*visual.transform)
    var instances:=MultiMesh.new()
    instances.transform_format=MultiMesh.TRANSFORM_3D
    instances.mesh=shared
    instances.instance_count=sources.size()
    for i in range(submitted.size()):
        instances.set_instance_transform(i,submitted[i])
    var batch:=MultiMeshInstance3D.new()
    batch.name=label
    batch.multimesh=instances
    batch.material_override=finish
    batch.cast_shadow=sources[0].cast_shadow
    batch.set_meta("reserve_structure_sources",sources)
    batch.set_meta("reserve_structure_transforms",submitted)
    rack.add_child(batch)
    for visual in sources:
        visual.set_meta("reserve_structure_batch",batch)
        visual.visible=false

