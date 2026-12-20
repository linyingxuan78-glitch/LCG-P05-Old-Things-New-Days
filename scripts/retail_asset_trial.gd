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
                                local.albedo_color=source.albedo_color.lerp(tints[posmod(key,4)],0.24)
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
            model.rotation.x+=deg_to_rad(-28.0)
            bounds=shop.call("_preview_mesh_bounds",anchor,Transform3D.IDENTITY)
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
            # Low neutral stand behind the visible lower edge. Staging
            # only, not a stock unit or an asserted physical support.
            var stand:=MeshInstance3D.new()
            var mesh:=BoxMesh.new()
            mesh.size=Vector3(minf(actual.size.x*0.52,0.16),0.045,0.09)
            stand.mesh=mesh
            var finish:=StandardMaterial3D.new()
            finish.albedo_color=Color("9b8266")
            finish.roughness=0.90
            stand.material_override=finish
            stand.position=Vector3(actual.get_center().x,cell.y+0.0225,actual.get_center().z-0.04)
            stage.add_child(stand)
            var stand_bounds:=AABB(stand.position-mesh.size*0.5,mesh.size)
            if absf(stand_bounds.position.y-cell.y)>0.002 or stand_bounds.position.x< -0.861 or stand_bounds.end.x>0.861 or stand_bounds.position.z<0.058 or stand_bounds.end.z>0.902 or stand_bounds.end.y>cell.y+cell.z+0.002:
                return _abort(stage,"stand_clearance")
            # AABB union protects other products/supports. The stand may
            # intersect its own plate envelope: not a triangle-contact proof.
            combined=actual.merge(stand_bounds)
            metrics[index]["stand_size"]=[mesh.size.x,mesh.size.y,mesh.size.z]
            metrics[index]["stand_bottom"]=stand_bounds.position.y
            metrics[index]["stand_top"]=stand_bounds.end.y
            metrics[index]["stand_centre"]=[stand.position.x,stand.position.y,stand.position.z]
            # Broad-phase observation only: a true result is NOT proof
            # that actual ceramic triangles touch a physical stand.
            metrics[index]["stand_plate_aabb_intersects"]=stand_bounds.intersects(actual)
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
