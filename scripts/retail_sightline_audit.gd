extends RefCounted
## Explicit QA-only external geometry diagnostic, not a rendered-visibility
## certificate. Excludes the target fixture itself, batched MultiMeshes,
## transparent material assessment and triangles beyond the bounded budget.
const MAX_FACE_VERTICES: int=150000

static func _nearest(world: Node3D, fixture: Node3D, origin: Vector3, target: Vector3, meshes: Array, cache: Dictionary) -> Dictionary:
    var best_distance: float=origin.distance_to(target)
    var hit_path: String=""
    var source_path: String=""
    var hit_position: Vector3=target
    var skipped: int=0
    for value in meshes:
        var visual: MeshInstance3D=value as MeshInstance3D
        if visual==null or not visual.is_visible_in_tree() or fixture.is_ancestor_of(visual) or visual.mesh==null:
            continue
        var pose: Transform3D=visual.global_transform
        if absf(pose.basis.determinant())<0.00000001:
            continue
        var inverse: Transform3D=pose.affine_inverse()
        var a: Vector3=inverse*origin
        var b: Vector3=inverse*target
        var bounds: AABB=visual.get_aabb()
        if not bounds.has_point(a) and not bounds.has_point(b) and bounds.intersects_segment(a,b)==null:
            continue
        var resource: Mesh=visual.mesh
        if not cache.has(resource):
            cache[resource]=resource.get_faces()
        var faces: PackedVector3Array=cache[resource]
        if faces.is_empty() or faces.size()>MAX_FACE_VERTICES or faces.size()%3!=0:
            skipped+=1
            continue
        for i in range(0,faces.size(),3):
            var hit: Variant=Geometry3D.segment_intersects_triangle(a,b,faces[i],faces[i+1],faces[i+2])
            if hit is Vector3:
                var distance: float=origin.distance_to(pose*(hit as Vector3))
                if distance<best_distance-0.001:
                    best_distance=distance
                    hit_path=str(world.get_path_to(visual))
                    hit_position=pose*(hit as Vector3)
                    source_path=""
                    var ancestor: Node=visual
                    while ancestor!=null and ancestor!=world:
                        if ancestor.has_meta("decor_source"):
                            source_path=str(ancestor.get_meta("decor_source"))
                            break
                        if not ancestor.scene_file_path.is_empty():
                            source_path=ancestor.scene_file_path
                            break
                        ancestor=ancestor.get_parent()
    return {"first_external_mesh":hit_path,"source_path":source_path,"hit_position":[hit_position.x,hit_position.y,hit_position.z],"distance":best_distance,"skipped_meshes":skipped}

static func audit(shop: Node, slot: int, origins: Array[Vector3]) -> Dictionary:
    if not bool(shop.get("qa_mode")) or shop.is_processing() or shop.is_physics_processing():
        return {"ok":false,"reason":"qa_not_frozen"}
    var shelves: Array=shop.get("shelves")
    var holders: Array=shop.get("product_visuals")
    if slot<0 or slot>=shelves.size() or origins.is_empty() or origins.size()>4:
        return {"ok":false,"reason":"invalid_request"}
    var world: Node3D=shop.get("world")
    var fixture: Node3D=shelves[slot]
    var holder: Node3D=holders[slot]
    var meshes: Array=world.find_children("*","MeshInstance3D",true,false)
    var cache: Dictionary={}
    var rays: Array=[]
    for view in range(origins.size()):
        if not origins[view].is_finite():
            return {"ok":false,"reason":"invalid_origin"}
        for value in holder.get_children():
            var visual: Node3D=value as Node3D
            var local: AABB=shop.call("_fixture_stock_bounds",visual)
            var target: Vector3=visual.global_transform*local.get_center()
            var result: Dictionary=_nearest(world,fixture,origins[view],target,meshes,cache)
            result["view"]=view
            result["sku"]=int(visual.get_meta("stock_sku",-1))
            result["cell"]=int(visual.get_meta("fixture_slot",-1))
            result["origin"]=[origins[view].x,origins[view].y,origins[view].z]
            result["target"]=[target.x,target.y,target.z]
            rays.append(result)
    return {"ok":true,"slot":slot,"rays":rays,"method":"external MeshInstance3D triangle segments; ignores own fixture, MultiMesh, material opacity"}
