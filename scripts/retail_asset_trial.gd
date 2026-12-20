extends RefCounted
## TR-21 selected source bytes + TR-16 eight actual imported model envelopes.
## No production SKU IDs, stock mutations, money, save fields or public gate.
const Adaptive = preload("res://scripts/retail_adaptive_layout.gd")
const PLATE: String="res://assets/tr21_quaternius_trial/Plate_1.fbx"
const PLANT: String="res://assets/tr21_quaternius_trial/Houseplant_4.fbx"
const KIND_4: String="res://assets/tr21_quaternius_trial/Light_Desk.fbx"
const KIND_2: String="res://assets/tr21_quaternius_trial/Houseplant_1.fbx"
const KIND_3: String="res://assets/tr21_quaternius_trial/Plate_2.fbx"
const HASHES: Dictionary={
    PLATE:"fa739f25fdd9abbc0dfe1ba39952396b16490bc3da2c43c52d62e1cb96566027",
    PLANT:"90b4799fb67084c3a20226b295c441fce935c425b8f9c94194643862f38460b4",
    KIND_4:"ed95943d36507187b90a1b0965632697e3d427b77030a812d3498fe88c713f85",
    KIND_2:"20029d8f49768d4276968a9b610c49da4d7fb5c7c4e4a8cbeab8a148ae5e1182",
    KIND_3:"933d58a52cfc3f2eda80d0cd3e5145e0ff0e42b928b7e13eb8fa602ae39b3348"
}
const STAGE_NAME: String="QAImportedMerchandiseTrial"

static func _abort(stage: Node3D, reason: String) -> Dictionary:
    stage.free()
    return {"ok":false,"reason":reason}

# Exact triangle vertices in a specified local coordinate space. Detached
# nodes are deliberately supported; never use a global transform here.
static func _faces_in_space(root: Node3D, space: Node3D) -> PackedVector3Array:
    var result:=PackedVector3Array()
    for value in root.find_children("*","MeshInstance3D",true,false):
        var mesh_node: MeshInstance3D=value
        if mesh_node.mesh==null:
            return PackedVector3Array()
        var faces: PackedVector3Array=mesh_node.mesh.get_faces()
        if faces.size()%3!=0 or result.size()+faces.size()>150000:
            return PackedVector3Array()
        var pose:=Transform3D.IDENTITY
        var current: Node=mesh_node
        while current!=space:
            if current==null:
                return PackedVector3Array()
            if current is Node3D:
                pose=(current as Node3D).transform*pose
            current=current.get_parent()
        for vertex in faces:
            var point: Vector3=pose*vertex
            if not point.is_finite():
                return PackedVector3Array()
            result.append(point)
    return result

static func _face_bounds(faces: PackedVector3Array) -> AABB:
    if faces.is_empty():
        return AABB()
    var result:=AABB(faces[0],Vector3.ZERO)
    for vertex in faces:
        result=result.expand(vertex)
    return result

# Lowest actual triangle intersection at a vertical sample. Barycentric
# projection in XZ avoids relying on face winding or mesh collision shapes.
static func _underside_at(faces: PackedVector3Array, point: Vector2) -> float:
    var lowest: float=INF
    for i in range(0,faces.size(),3):
        var a: Vector3=faces[i]
        var b: Vector3=faces[i+1]
        var c: Vector3=faces[i+2]
        var ab:=Vector2(b.x-a.x,b.z-a.z)
        var ac:=Vector2(c.x-a.x,c.z-a.z)
        var delta:=point-Vector2(a.x,a.z)
        var denom: float=ab.cross(ac)
        if absf(denom)<0.00000001:
            continue
        var u: float=delta.cross(ac)/denom
        var v: float=ab.cross(delta)/denom
        if u>=-0.00001 and v>=-0.00001 and u+v<=1.00001:
            lowest=minf(lowest,a.y+u*(b.y-a.y)+v*(c.y-a.y))
    return lowest

# Narrow rear display post, top set to the minimum of nine actual underside
# samples. This is sampled clearance/contact, not rigid-body stability.
static func _sampled_support(faces: PackedVector3Array, actual: AABB, floor_y: float) -> Dictionary:
    var centre: Vector3=actual.get_center()
    for fraction in [0.22,0.12,0.30,0.0,-0.12,-0.22]:
        var x: float=centre.x
        var z: float=centre.z-actual.size.z*float(fraction)
        var low: float=INF
        var high: float=-INF
        var count: int=0
        for dx in [-0.012,0.0,0.012]:
            for dz in [-0.012,0.0,0.012]:
                var hit: float=_underside_at(faces,Vector2(x+float(dx),z+float(dz)))
                if is_finite(hit):
                    low=minf(low,hit)
                    high=maxf(high,hit)
                    count+=1
        if count!=9 or low-floor_y<0.025 or high-low>0.045:
            continue
        # Check a wider foot at floor height independently. Missing
        # triangle at a foot sample means no ceramic at that point.
        var foot_ok: bool=true
        for dx in [-0.042,0.0,0.042]:
            for dz in [-0.020,0.0,0.020]:
                var hit: float=_underside_at(faces,Vector2(x+float(dx),z+float(dz)))
                if is_finite(hit) and hit<floor_y+0.012-0.001:
                    foot_ok=false
        if foot_ok:
            return {"ok":true,"x":x,"z":z,"top":low,"samples":count,"gap_max":high-low}
    return {"ok":false,"reason":"no_sampled_support"}

# Null retains the accepted original 4+4 trial. Explicit unit records carry
# stable IDs, independent of their row or current array position. Detached
# staging is used by the isolated transaction controller before publication.
# The optional polish profile is QA-only; the original appearance remains
# available at the same camera for matched evidence.
static func build(shop: Node, slot: int, requested: Variant=null, attach: bool=true, polished: bool=false, display_angle: bool=false) -> Dictionary:
    if not bool(shop.get("qa_mode")) or shop.is_processing() or shop.is_physics_processing():
        return {"ok":false,"reason":"qa_not_frozen"}
    var shelves: Array=shop.get("shelves")
    if slot<0 or slot>=shelves.size() or int(shop.call("_shelf_inventory_count",slot))!=0 or slot in (shop.get("retail_raised_slots") as Array) or slot in (shop.get("retail_divided_slots") as Array):
        return {"ok":false,"reason":"fixture_not_empty_or_fixed"}
    var fixture: Node3D=shelves[slot]
    if attach and fixture.has_node(STAGE_NAME):
        return {"ok":false,"reason":"trial_already_active"}
    var holder: Node3D=(shop.get("product_visuals") as Array)[slot]
    if holder.get_child_count()!=0:
        return {"ok":false,"reason":"live_stock_present"}
    var profile: String=str(shop.get_script().get_script_constant_map()["SHELF_FIXTURE_PROFILES"][slot])
    var upper: Vector3=shop.call("_fixture_cell_layout",profile,0,false)
    var lower: Vector3=shop.call("_fixture_cell_layout",profile,3,false)
    var stage:=Node3D.new()
    stage.name=STAGE_NAME
    var records: Array=[]
    var items: Array[Node3D]=[]
    var raw_bounds: Array[AABB]=[]
    var metrics: Array=[]
    var units: Array=[]
    if requested==null:
        for key in range(8):
            units.append({"id":key,"kind":0 if key<4 else 1})
    elif requested is Array:
        units=requested.duplicate(true)
    else:
        return _abort(stage,"invalid_units")
    if units.size()>Adaptive.MAX_RECORDS:
        return _abort(stage,"invalid_count")
    var seen: Dictionary={}
    # Two independently chosen size envelopes, fixed before packing.
    # Actual mesh proportions are preserved; no shrink-to-fit after plan.
    for unit in units:
        if not unit is Dictionary or unit.size()!=2 or not unit.get("id") is int or not unit.get("kind") is int:
            return _abort(stage,"invalid_unit")
        var key: int=unit["id"]
        var kind: int=unit["kind"]
        if key<0 or key>999999 or kind not in [0,1,2,3,4] or seen.has(key):
            return _abort(stage,"invalid_unit")
        seen[key]=true
        var tier: int=1 if kind in [1,3] else 0
        var path: String=[PLANT,PLATE,KIND_2,KIND_3,KIND_4][kind]
        if FileAccess.get_sha256(path)!=str(HASHES[path]):
            return _abort(stage,"source_digest")
        var scene: PackedScene=load(path) as PackedScene
        if scene==null:
            return _abort(stage,"source_import")
        var model: Node3D=scene.instantiate() as Node3D
        if model==null:
            return _abort(stage,"invalid_import_root")
        var anchor:=Node3D.new()
        anchor.name="TrialUnit%02d" % key
        stage.add_child(anchor)
        anchor.add_child(model)
        if bool(shop.call("_stock_visual_has_collision",anchor)) or not anchor.find_children("*","Light3D",true,false).is_empty():
            return _abort(stage,"unsafe_import")
        var meshes: Array=anchor.find_children("*","MeshInstance3D",true,false)
        if meshes.is_empty():
            return _abort(stage,"no_mesh")
        var surfaces: int=0
        var materials: Array=[]
        var changed_surfaces: int=0
        for value in meshes:
            var mesh: MeshInstance3D=value
            if mesh.mesh==null:
                return _abort(stage,"invalid_mesh")
            surfaces+=mesh.mesh.get_surface_count()
            for surface in range(mesh.mesh.get_surface_count()):
                var mat: Material=mesh.get_active_material(surface)
                # Keep texture/vertex colour and source identity. Override only
                # per-instance copies of opaque standard imported surfaces.
                # No change to shared source materials or original FBX bytes.
                if polished and mat is StandardMaterial3D:
                    var source: StandardMaterial3D=mat
                    if source.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:
                        var local: StandardMaterial3D=source.duplicate() as StandardMaterial3D
                        if local!=null and local!=source:
                            if tier==1:
                                # Restrained ceramic glaze; keep imported colour
                                # relationships and any texture mapping.
                                var tints: Array[Color]=[Color("f3e8d5"),Color("dbe4d9"),Color("e2d1b9"),Color("dae2eb")]
                                local.albedo_color=source.albedo_color.lerp(tints[posmod(key,4)],0.46 if display_angle else 0.24)
                                local.roughness=0.38
                            elif kind in [0,2]:
                                # Matte foliage/pot profile without guessing
                                # material slot semantics.
                                local.roughness=maxf(source.roughness,0.80)
                            local.metallic=0.0
                            mesh.set_surface_override_material(surface,local)
                            mat=local
                            changed_surfaces+=1
                var info: Dictionary={"class":mat.get_class() if mat!=null else "none"}
                if mat is BaseMaterial3D:
                    var standard: BaseMaterial3D=mat
                    info["albedo"]=[standard.albedo_color.r,standard.albedo_color.g,standard.albedo_color.b,standard.albedo_color.a]
                    info["roughness"]=standard.roughness
                    info["metallic"]=standard.metallic
                    info["albedo_texture"]=standard.albedo_texture!=null
                materials.append(info)
        if surfaces<=0:
            return _abort(stage,"no_surface")
        var bounds: AABB=shop.call("_preview_mesh_bounds",anchor,Transform3D.IDENTITY)
        if not bounds.position.is_finite() or not bounds.size.is_finite() or minf(bounds.size.x,minf(bounds.size.y,bounds.size.z))<=0.000001:
            return _abort(stage,"invalid_bounds")
        var envelope:=Vector3(0.30,0.34,0.30) if tier==0 else Vector3(0.28,0.12,0.28)
        if polished:
            envelope=Vector3(0.32,0.48,0.32) if tier==0 else Vector3(0.32,0.12,0.32)
        if kind==4:
            envelope=Vector3(0.34,0.48,0.34)
        # Rotate the imported model inside its unrotated anchor; measure
        # the rotated bounds BEFORE uniform fitting and row allocation.
        # Tilted ceramic rests on its lowest measured point, with a
        # separate small display support. No physical collision is added.
        if display_angle and kind in [1,3]:
            # Local shelf front is +Z. Positive X rotation turns an
            # upward-facing plate normal toward the aisle, not the back.
            var tilt:=Node3D.new()
            anchor.add_child(tilt)
            anchor.remove_child(model)
            tilt.add_child(model)
            tilt.rotation.x=deg_to_rad(48.0)
            var faces: PackedVector3Array=_faces_in_space(anchor,anchor)
            if faces.is_empty():
                return _abort(stage,"missing_plate_triangles")
            bounds=_face_bounds(faces)
            envelope=Vector3(0.32,0.30,0.32)
        if not bounds.size.is_finite() or minf(bounds.size.x,minf(bounds.size.y,bounds.size.z))<=0.000001:
            return _abort(stage,"invalid_display_bounds")
        var factor: float=minf(envelope.x/bounds.size.x,minf(envelope.y/bounds.size.y,envelope.z/bounds.size.z))
        if not is_finite(factor) or factor<=0.0:
            return _abort(stage,"invalid_calibration")
        anchor.scale=Vector3.ONE*factor
        items.append(anchor)
        raw_bounds.append(bounds)
        var fitted: Vector3=bounds.size*factor
        records.append({"key":key,"sku":1000+kind,"tier":tier,"size":fitted})
        metrics.append({"key":key,"kind":kind,"tilted":display_angle and kind in [1,3],"source":path,"source_sha256":HASHES[path],"mesh_count":meshes.size(),"surface_count":surfaces,"materials":materials,"polished":polished,"changed_surfaces":changed_surfaces,"raw_size":[bounds.size.x,bounds.size.y,bounds.size.z],"fitted_size":[fitted.x,fitted.y,fitted.z],"factor":factor})
    var plan: Dictionary=Adaptive.plan(records,Vector2(upper.z,lower.z),true)
    if not bool(plan.get("ok",false)) or plan.get("poses",{}).size()!=units.size():
        return _abort(stage,"actual_model_packing")
    var occupied: Array[AABB]=[]
    for index in range(items.size()):
        var key: int=units[index]["id"]
        var item: Node3D=items[index]
        var original: AABB=raw_bounds[index]
        var pose: Dictionary=plan["poses"][key]
        var tier: int=pose["tier"]
        var cell: Vector3=upper if tier==0 else lower
        var centre: Vector3=original.get_center()
        var factor: float=item.scale.x
        item.position=Vector3(float(pose["x"])-centre.x*factor,cell.y-original.position.y*factor,0.64-centre.z*factor)
        var actual: AABB=item.transform*original
        if actual.position.x< -0.861 or actual.end.x>0.861 or actual.position.z<0.058 or actual.end.z>0.902 or absf(actual.position.y-cell.y)>0.002 or actual.end.y>cell.y+cell.z+0.002:
            return _abort(stage,"actual_clearance")
        var combined: AABB=actual
        metrics[index]["tier"]=tier
        metrics[index]["centre_x"]=float(pose["x"])
        if bool(metrics[index]["tilted"]):
            var faces: PackedVector3Array=_faces_in_space(item,stage)
            var contact: Dictionary=_sampled_support(faces,actual,cell.y)
            if not bool(contact.get("ok",false)):
                return _abort(stage,"stand_mesh_contact")
            var finish:=StandardMaterial3D.new()
            finish.albedo_color=Color("927454")
            finish.roughness=0.90
            var stand_x: float=contact["x"]
            var stand_z: float=contact["z"]
            var top: float=contact["top"]
            var stand_bounds:=AABB()
            # A low foot and narrow post. Top meets the lowest measured
            # underside sample; upper contact is not an arbitrary box.
            for spec in [
                {"size":Vector3(0.084,0.012,0.040),"bottom":cell.y},
                {"size":Vector3(0.024,top-cell.y-0.012,0.024),"bottom":cell.y+0.012}
            ]:
                var stand:=MeshInstance3D.new()
                var mesh:=BoxMesh.new()
                mesh.size=spec["size"]
                stand.mesh=mesh
                stand.material_override=finish
                stand.position=Vector3(stand_x,float(spec["bottom"])+mesh.size.y*0.5,stand_z)
                stage.add_child(stand)
                var part:=AABB(stand.position-mesh.size*0.5,mesh.size)
                stand_bounds=part if stand_bounds.size==Vector3.ZERO else stand_bounds.merge(part)
            if absf(stand_bounds.position.y-cell.y)>0.002 or stand_bounds.position.x< -0.861 or stand_bounds.end.x>0.861 or stand_bounds.position.z<0.058 or stand_bounds.end.z>0.902 or stand_bounds.end.y>cell.y+cell.z+0.002:
                return _abort(stage,"stand_clearance")
            combined=actual.merge(stand_bounds)
            metrics[index]["stand_size"]=[stand_bounds.size.x,stand_bounds.size.y,stand_bounds.size.z]
            metrics[index]["stand_bottom"]=stand_bounds.position.y
            metrics[index]["stand_top"]=stand_bounds.end.y
            var stand_centre: Vector3=stand_bounds.get_center()
            metrics[index]["stand_centre"]=[stand_centre.x,stand_centre.y,stand_centre.z]
            metrics[index]["stand_plate_aabb_intersects"]=stand_bounds.intersects(actual)
            metrics[index]["stand_contact_samples"]=contact["samples"]
            metrics[index]["stand_sample_gap_max"]=contact["gap_max"]
            metrics[index]["stand_triangle_count"]=faces.size()/3
            metrics[index]["display_angle_degrees"]=48.0
        for previous in occupied:
            if combined.intersects(previous):
                return _abort(stage,"actual_or_stand_overlap")
        occupied.append(combined)
        metrics[index]["occupied_size"]=[combined.size.x,combined.size.y,combined.size.z]
        var label:=Label3D.new()
        label.text="QA %02d" % (key+1)
        label.font_size=24
        label.pixel_size=0.0022
        label.modulate=Color("283c34")
        label.outline_size=0
        label.position=Vector3(float(pose["x"]),cell.y-(0.155 if tier==0 else 0.045),1.008)
        stage.add_child(label)
    var sign:=Label3D.new()
    sign.text="QA MODEL TRIAL - NOT SALE STOCK"
    sign.font_size=30
    sign.pixel_size=0.003
    sign.outline_size=5
    sign.modulate=Color("f4e8ca")
    sign.position=Vector3(0,1.08,0.68)
    stage.add_child(sign)
    if attach:
        fixture.add_child(stage)
    return {"ok":true,"stage":stage,"units":items.size(),"metrics":metrics,"row_widths":[plan["widths"].x,plan["widths"].y],"tier_changes":plan["tier_changes"]}
