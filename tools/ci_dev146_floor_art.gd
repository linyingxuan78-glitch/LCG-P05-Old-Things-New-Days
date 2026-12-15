extends SceneTree
# DEV146 integrated palette verification. A/B/A uses legacy colour only in QA.
# Actual candidate is now the normal player material sync; previous evidence remains at 373df1d.
# The same scene, camera, shop data and materials are reused in each A/B/A pair.
const OUT_DIR: String = "res://documentation/dev146_floor_art"
const KEYS: Array[String] = ["floor_base","floor_dark","floor_light"]
const ORIGINAL: Dictionary = {
    1:["aa8b63","bca078","c7ae86"],
    3:["c2ad8d","d0bda1","dcc9aa"]
}
const CANDIDATE: Dictionary = {
    1:["987c59","a58b6a","b59876"],
    3:["9a907c","ab9f89","baad95"]
}
var ok: bool = true
var sink: FileAccess

func _initialize() -> void:
    call_deferred("_run")

func _settle() -> void:
    for i in range(8):
        await process_frame
        await RenderingServer.frame_post_draw

func _palette(materials: Dictionary) -> Array[String]:
    var values: Array[String] = []
    for key in KEYS:
        values.append((materials[key] as StandardMaterial3D).albedo_color.to_html(false))
    return values

func _ids(materials: Dictionary) -> Array[int]:
    var values: Array[int] = []
    for key in KEYS:
        values.append((materials[key] as StandardMaterial3D).get_instance_id())
    return values

func _apply_legacy(materials: Dictionary, style: int) -> void:
    for i in range(KEYS.size()):
        (materials[KEYS[i]] as StandardMaterial3D).albedo_color = Color(ORIGINAL[style][i])

func _capture(shop: Node3D, materials: Dictionary, style: int, comfort: bool, dims: Vector2i, stage: String, committed: Dictionary, ids: Array[int], view: Transform3D) -> void:
    await _settle()
    var label: String = "%s_%s_%dx%d_%s" % ["botanical" if style==1 else "coastal","comfort" if comfort else "normal",dims.x,dims.y,stage]
    var img: Image = root.get_texture().get_image()
    var valid: bool = img!=null and not img.is_empty() and img.get_size()==dims
    if valid:
        valid = img.save_png(ProjectSettings.globalize_path(OUT_DIR.path_join(label+".png")))==OK
    var observed: Array[String] = _palette(materials)
    var expected: Array = CANDIDATE[style] if stage=="candidate" else ORIGINAL[style]
    var camera: Camera3D = shop.get("camera")
    var unchanged: bool = committed==shop.call("_build_save_payload") and _ids(materials)==ids and camera.global_transform.is_equal_approx(view)
    var passed: bool = valid and observed==expected and unchanged and bool(shop.get("decoration_preview_active")) and int(shop.call("_decoration_style_index"))==style
    ok = ok and passed
    sink.store_line(JSON.stringify({"label":label,"style":style,"comfort":comfort,"width":dims.x,"height":dims.y,"stage":stage,"palette":observed,"material_ids":_ids(materials),"committed_unchanged":unchanged,"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),"pass":passed}))
    sink.flush()

func _run() -> void:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))!=OK:
        quit(1)
        return
    sink=FileAccess.open(OUT_DIR.path_join("floor_ab.jsonl"),FileAccess.WRITE)
    if sink==null:
        quit(1)
        return
    root.size=Vector2i(1280,720)
    var scene: PackedScene=load("res://main.tscn") as PackedScene
    if scene==null:
        quit(1)
        return
    var shop: Node3D=scene.instantiate() as Node3D
    shop.set("qa_mode",true)
    root.add_child(shop)
    shop.set_process(false)
    shop.set_physics_process(false)
    if not str(shop.get("qa_isolated_save_path")).is_empty():
        push_error("DEV146 refuses nonempty QA save path")
        quit(1)
        return
    shop.call("_new_game")
    shop.set("tutorial_active",false)
    shop.set("spoken_ui",false)
    shop.set("customer_timer",1000000.0)
    shop.set("reduced_motion",true)
    shop.call("_dismiss_customer")
    shop.get("ui_vfx").call("reset_session_feedback")
    var player: Node3D=shop.get("player")
    var head: Node3D=shop.get("head")
    var camera: Camera3D=shop.get("camera")
    player.position=Vector3(0,0.12,6.8)
    player.rotation=Vector3.ZERO
    head.rotation=Vector3(0.07,0,0)
    camera.rotation=Vector3.ZERO
    var stock: Array=shop.get("stock")
    for sku in [0,2,15,17,20,23,24,26]:
        stock[sku]=2
        shop.call("_refresh_shelf",sku)
    shop.set("retail_finish_target",2)
    ok=bool(shop.call("_toggle_retail_dividers")) and ok
    ok=bool(shop.call("_cycle_local_retail_finish")) and ok
    ok=bool(shop.call("_cycle_showroom_layout")) and ok
    var materials: Dictionary=shop.get("interior_finish_materials")
    for key in KEYS:
        if not materials.has(key) or not materials[key] is StandardMaterial3D:
            push_error("DEV146 missing floor material: "+key)
            quit(1)
            return
    for style in [1,3]:
        while int(shop.call("_decoration_style_index"))!=style:
            if not bool(shop.call("_preview_decoration_style")):
                push_error("DEV146 cannot enter style draft")
                quit(1)
                return
        for comfort in [false,true]:
            shop.set("high_contrast",comfort)
            shop.set("large_text",comfort)
            shop.set("soft_lighting",comfort)
            shop.set("compact_hud",false)
            shop.call("_apply_accessibility")
            shop.call("_refresh_ui")
            (shop.get("hud_bottom_panel") as Control).visible=false
            for dims in [Vector2i(1280,720),Vector2i(1920,1080)]:
                root.size=dims
                await _settle()
                var committed: Dictionary=shop.call("_build_save_payload")
                var ids: Array[int]=_ids(materials)
                var view: Transform3D=camera.global_transform
                shop.call("_sync_interior_finish")
                ok=(_palette(materials)==CANDIDATE[style]) and ok
                _apply_legacy(materials,style)
                await _capture(shop,materials,style,comfort,dims,"baseline",committed,ids,view)
                shop.call("_sync_interior_finish")
                await _capture(shop,materials,style,comfort,dims,"candidate",committed,ids,view)
                _apply_legacy(materials,style)
                await _capture(shop,materials,style,comfort,dims,"restored",committed,ids,view)
                shop.call("_sync_interior_finish")
                ok=(_palette(materials)==CANDIDATE[style]) and ok
    ok=bool(shop.call("_cancel_decoration_preview")) and ok
    sink.store_line(JSON.stringify({"result":true,"pass":ok,"candidate_default_enabled":true,"pairs":8,"captures":24}))
    sink.close()
    root.remove_child(shop)
    shop.free()
    print("DEV146 FLOOR AB: pass=",ok)
    quit(0 if ok else 1)
