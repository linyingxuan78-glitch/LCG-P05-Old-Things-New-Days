extends SceneTree
## Isolated MAT-E01/R01 diagnostic, not a player feature or a replacement for W3.
## The merchandise fixtures select a SKU and appearance without procurement;
## care actions are actual production methods with QA-only save isolation.
const OUT: String = "res://documentation/windows_visual_previews/mat_coverage"
const Catalog = preload("res://scripts/renovation_catalog.gd")
const Layout = preload("res://scripts/renovation_calibrated_layout.gd")
# One-based product numbers 4,6,8,17,26: television, toaster,
# speaker, luggage and folded clothes. Existing front views remain mandatory.
const OBLIQUE_SKUS = [3,5,7,16,25]
var rows: Array[Dictionary]=[]

func _initialize() -> void:
    call_deferred("_run")

func _frame(label: String) -> bool:
    await RenderingServer.frame_post_draw
    var image: Image=root.get_texture().get_image()
    if image==null or image.is_empty() or image.get_size()!=Vector2i(1280,720):
        push_error("MAT frame missing or wrong dimensions: "+label)
        return false
    var status: Error=image.save_png(ProjectSettings.globalize_path(OUT.path_join(label+".png")))
    if status!=OK:
        push_error("MAT PNG write failed: "+label+" code="+str(status))
        return false
    return true

func _merchandise(shop: Node3D) -> bool:
    var camera: Camera3D=shop.get("camera")
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var held: Node3D=shop.get("held_item")
    var bench: Node3D=shop.get("backroom_receiving")
    var old_position: Vector3=held.position
    player.global_position=bench.global_position+Vector3(0,0.12,-2.35)
    player.rotation=Vector3.ZERO
    head.rotation=Vector3.ZERO
    camera.look_at(bench.global_position+Vector3(0,1.32,-0.20),Vector3.UP)
    var view: Transform3D=camera.global_transform
    var constants: Dictionary=shop.get_script().get_script_constant_map()
    var products: Array=constants["PRODUCTS"]
    var repair_cost: int=int(constants["ITEM_REPAIR_COST"])
    if products.size()!=27:
        return false
    var baseline: Dictionary=shop.call("_build_save_payload")
    var original_last_notice: String=str(shop.get("last_status_message"))
    # Isolate the merchandise comparison from changing world-space notices.
    # Restore these labels before the separate decor capture.
    var label_visibility: Dictionary={}
    for node in shop.find_children("*","Label3D",true,false):
        var label: Label3D=node as Label3D
        label_visibility[label]=label.visible
        label.hide()
    var total_variants: int=0
    var actions: Array[String]=["_inspect_held_condition","_clean_held_condition","_repair_held_condition"]
    var states: Array[String]=["unchecked","inspected","cleaned","restored"]
    var records: Array[int]=[0,3,7,11]
    for sku in range(products.size()):
        var variants: int=int(shop.call("_appearance_variant_count",sku))
        if variants<2:
            return false
        total_variants+=variants
        # One authored style per SKU; not all 182 variant images.
        shop.set("carrying",sku)
        shop.set("held_textile_variant",1)
        shop.set("held_condition",0)
        shop.set("held_acquired_day",int(shop.get("day")))
        shop.set("cash",1000)
        shop.set("day_cost",0)
        shop.call("_set_carried_model",sku)
        if held.get_child_count()!=1:
            return false
        var model: Node3D=held.get_child(0) as Node3D
        var identity: int=model.get_instance_id()
        shop.call("_fit_reserve_model",model,Vector3(0.78,0.48,0.40),Vector3(0,-0.24,0))
        held.position=Vector3(0,-0.05,-1.20)
        shop.call("_hide_world_guides")
        var prefix: String="sku_%02d_v01" % (sku+1)
        var fixture: Dictionary=shop.call("_build_save_payload")
        # Far/near baseline with same actual held model, transform otherwise fixed.
        held.position=Vector3(0,-0.05,-2.35)
        await create_timer(0.3).timeout
        if not await _frame(prefix+"_unchecked_normal"):
            return false
        held.position=Vector3(0,-0.05,-1.20)
        var pose: Transform3D=model.global_transform
        # Same camera, same scene, one absent-model reference per SKU.
        # Visibility-only change, no removal, save, sale or replacement.
        for node in label_visibility:
            (node as Label3D).hide()
        var background: String=prefix+"_background_near"
        model.hide()
        await create_timer(0.35).timeout
        var background_ok: bool=await _frame(background)
        model.show()
        if not background_ok:
            return false
        var image_paths: Array[String]=[prefix+"_unchecked_normal.png"]
        var oblique_paths: Array[String]=[]
        for i in range(states.size()):
            if i>0 and not bool(shop.call(actions[i-1])):
                push_error("MAT care action rejected SKU "+str(sku+1)+" "+actions[i-1])
                return false
            shop.call("_hide_world_guides")
            for node in label_visibility:
                (node as Label3D).hide()
            var expected: Dictionary=fixture.duplicate(true)
            expected["held_condition"]=records[i]
            # The actual care actions also publish their normal status notices.
            # Predict the exact bounded history; do not ignore unrelated payload changes.
            var history: Array=expected["notice_history"]
            for step in range(1,i+1):
                var verb: String=["","Inspected","Cleaned","Restored"][step]
                var notice: String="%s: %s · %s." % [verb,products[sku]["name"],shop.call("_condition_label",records[step])]
                if step==3:
                    notice+=" Cost $%d." % repair_cost
                if history.is_empty() or history.back()!=notice:
                    history.append(notice)
                    if history.size()>50:
                        history.pop_front()
            if i==3:
                expected["cash"]=1000-repair_cost
                expected["day_cost"]=repair_cost
            await create_timer(0.35).timeout
            if int(shop.get("held_condition"))!=records[i] or int(model.get_meta("condition_record",-1))!=records[i] or model.get_instance_id()!=identity or not model.global_transform.is_equal_approx(pose) or not camera.global_transform.is_equal_approx(view) or expected!=shop.call("_build_save_payload"):
                var actual: Dictionary=shop.call("_build_save_payload")
                var differing: Array[String]=[]
                for key in expected:
                    if expected[key]!=actual.get(key):
                        differing.append(str(key))
                push_error("MAT-R01 state/identity guard failed SKU "+str(sku+1)+" "+states[i]+" payload keys="+str(differing))
                return false
            var label: String=prefix+"_"+states[i]+"_near"
            if not await _frame(label):
                return false
            image_paths.append(label+".png")
            if sku in OBLIQUE_SKUS:
                # Rotate the existing held model only, not the inventory unit,
                # camera or condition. Restore its exact local pose before
                # the next real care action; the absent-model reference is
                # unchanged because camera and world are unchanged.
                var original_pose: Transform3D=model.transform
                model.rotate_y(0.65)
                var oblique_pose: Transform3D=model.global_transform
                await create_timer(0.35).timeout
                var oblique_label: String=prefix+"_"+states[i]+"_oblique"
                var oblique_ok: bool=await _frame(oblique_label)
                oblique_ok=oblique_ok and model.global_transform.is_equal_approx(oblique_pose) and camera.global_transform.is_equal_approx(view) and model.get_instance_id()==identity and expected==shop.call("_build_save_payload")
                model.transform=original_pose
                if not oblique_ok or not model.global_transform.is_equal_approx(pose):
                    push_error("MAT oblique pose/state guard failed SKU "+str(sku+1))
                    return false
                oblique_paths.append(oblique_label+".png")
        rows.append({"kind":"merchandise","sku":sku+1,"name":products[sku]["name"],"variant":1,"configured_variants":variants,"condition_records":records.duplicate(),"repair_cost":repair_cost,"images":image_paths,"oblique_images":oblique_paths,"background":background+".png","scope":"actual held model, synthetic acquisition, real care actions"})
        print("MAT-E01/R01 SKU ",sku+1," ",products[sku]["name"]," variants=",variants," records=",records," five frames")
    held.position=old_position
    for key in ["carrying","held_textile_variant","held_condition","held_acquired_day","cash","day_cost"]:
        shop.set(key,baseline[key])
    shop.call("_set_carried_model",int(baseline["carrying"]))
    var notices: Array=shop.get("notice_history")
    notices.assign(baseline["notice_history"])
    shop.set("last_status_message",original_last_notice)
    for node in label_visibility:
        (node as Label3D).visible=bool(label_visibility[node])
    print("MAT-E01 MERCHANDISE COVERAGE: 27 SKUs; configured variants=",total_variants,"; 135 original product frames, 20 oblique frames and 27 matched backgrounds captured")
    return total_variants==182 and baseline==shop.call("_build_save_payload")

func _decor(shop: Node3D) -> bool:
    var before: Dictionary=shop.call("_build_save_payload")
    var old_paused: bool=bool(shop.get("paused"))
    var previous: Camera3D=root.get_camera_3d()
    if previous==null:
        return false
    shop.set("paused",true)
    var controller=Layout.new()
    shop.add_child(controller)
    var camera:=Camera3D.new()
    shop.add_child(camera)
    camera.fov=50.0
    camera.near=0.05
    camera.make_current()
    await physics_frame
    await physics_frame
    var ok: bool=true
    for entry in Catalog.entries():
        var id: String=entry["id"]
        var tabletop: bool=entry["surface"]=="Tabletop"
        var floor_id: String="EntryPlantStand" if tabletop else id
        var found: Dictionary=controller.find_floor(shop,floor_id,Vector2(-3,-2),true)
        if not bool(found.get("ok",false)):
            push_error("MAT decor floor search rejected "+id+" "+str(found.get("reason","")))
            ok=false
            break
        var centre: Vector2=found["centre"]
        var requests: Array=[{"key":"base","id":floor_id,"centre":centre,"turn":0,"support":""}]
        if tabletop:
            requests.append({"key":"item","id":id,"centre":centre,"turn":0,"support":"base"})
        var result: Dictionary=controller.show_layout(shop,requests,true)
        if not bool(result.get("ok",false)):
            push_error("MAT decor layout rejected "+id+" "+str(result.get("reason","")))
            ok=false
            break
        var record: Dictionary=result["records"]["item" if tabletop else "base"]
        var bounds: AABB=record["bounds"]
        var focus: Vector3=bounds.get_center()
        var extent: float=maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
        camera.global_position=focus+Vector3(0.65,0.42,1.0)*maxf(0.55,extent*1.9)
        camera.look_at(focus,Vector3.UP)
        var view: Transform3D=camera.global_transform
        var images: Array[String]=[]
        for comfort in [false,true]:
            shop.set("high_contrast",comfort)
            shop.set("large_text",comfort)
            shop.set("soft_lighting",comfort)
            shop.call("_apply_accessibility")
            await create_timer(0.35).timeout
            var label: String="decor_"+id+("_comfort" if comfort else "_normal")
            ok=(await _frame(label)) and ok
            ok=ok and camera.global_transform.is_equal_approx(view) and before==shop.call("_build_save_payload")
            images.append(label+".png")
        rows.append({"kind":"decoration","id":id,"surface":entry["surface"],"images":images,"scope":"actual isolated calibrated floor/tabletop placement"})
        controller.clear_layout()
        ok=ok and controller.get_child_count()==0
        if not ok:
            break
    controller.clear_layout()
    controller.free()
    previous.make_current()
    camera.free()
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.set("soft_lighting",false)
    shop.call("_apply_accessibility")
    shop.set("paused",old_paused)
    return ok and before==shop.call("_build_save_payload")

func _run() -> void:
    if DisplayServer.get_name()=="headless" or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))!=OK:
        quit(1)
        return
    root.size=Vector2i(1280,720)
    var scene: PackedScene=load("res://main.tscn") as PackedScene
    var shop: Node3D=scene.instantiate() as Node3D
    shop.set("qa_mode",true)
    root.add_child(shop)
    await create_timer(3.0).timeout
    shop.call("_new_game")
    await create_timer(2.0).timeout
    shop.set_process(false)
    shop.set_physics_process(false)
    shop.set("tutorial_active",false)
    shop.set("customer_timer",1000000.0)
    shop.set("high_contrast",false)
    shop.set("large_text",false)
    shop.set("reduced_motion",true)
    shop.set("soft_lighting",false)
    shop.call("_apply_accessibility")
    shop.call("_dismiss_customer")
    shop.call("_hide_world_guides")
    shop.call("_sync_ambient_particles",false)
    var ui: CanvasLayer=shop.get("ui_layer")
    ui.visible=false
    var merchandise_ok: bool=await _merchandise(shop)
    var decor_ok: bool=false
    if merchandise_ok:
        decor_ok=await _decor(shop)
    var manifest: FileAccess=FileAccess.open(ProjectSettings.globalize_path(OUT.path_join("coverage.json")),FileAccess.WRITE)
    if manifest!=null:
        manifest.store_string(JSON.stringify({"merchandise_ok":merchandise_ok,"decoration_ok":decor_ok,"rows":rows}, "  "))
        manifest.close()
    shop.free()
    await process_frame
    await process_frame
    if merchandise_ok and decor_ok and rows.size()==35 and manifest!=null:
        print("MAT COVERAGE CAPTURE PASSED: 27 merchandise + 8 decor; manual review still required")
        quit(0)
    else:
        push_error("MAT COVERAGE CAPTURE FAILED: incomplete or state guard failed")
        quit(1)
