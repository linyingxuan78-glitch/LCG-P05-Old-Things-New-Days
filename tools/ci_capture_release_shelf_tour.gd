extends SceneTree
## Developer-only frame capture of actual stocked New Game; not human play.
const OUT: String = "res://documentation/windows_visual_previews" + "/shelf_tour_frames"
var frame_index: int = 0
func _initialize() -> void:
    call_deferred("_run")
func _frame() -> bool:
    await RenderingServer.frame_post_draw
    var img: Image = root.get_texture().get_image()
    if img == null or img.is_empty() or img.get_size() != Vector2i(1280,720):
        return false
    var path: String = OUT.path_join("frame_%04d.jpg" % frame_index)
    if img.save_jpg(ProjectSettings.globalize_path(path),0.90) != OK:
        return false
    frame_index += 1
    return true
func _run() -> void:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    root.size = Vector2i(1280,720)
    var scene: PackedScene = load("res://main.tscn") as PackedScene
    var shop: Node3D = scene.instantiate() as Node3D
    shop.set("qa_mode",true)
    root.add_child(shop)
    await create_timer(3.0).timeout
    shop.set("qa_stocked_opening",true)
    shop.call("_new_game")
    await create_timer(2.0).timeout
    shop.set_process(false)
    shop.set_physics_process(false)
    var camera: Camera3D = shop.get("camera")
    var before: Dictionary = shop.call("_build_save_payload")
    for i in range(24):
        if not await _frame():
            quit(1)
            return
    var shelves: Array = shop.get("shelves")
    if shelves.size() != 9:
        quit(1)
        return
    for slot in range(shelves.size()):
        var fixture: Node3D = shelves[slot] as Node3D
        var focus: Vector3 = fixture.global_position + Vector3(0,0.15,0)
        var front: Vector3 = focus + fixture.global_basis.z.normalized()*2.8 + Vector3(0,0.48,0)
        var oblique: Vector3 = focus + fixture.global_basis.z.normalized()*2.65 + fixture.global_basis.x.normalized()*0.62 + Vector3(0,0.50,0)
        for i in range(24):
            var t: float = float(i)/23.0
            camera.global_position = front.lerp(oblique,t)
            camera.look_at(focus,Vector3.UP)
            if not await _frame():
                quit(1)
                return
        if int(shop.call("_shelf_inventory_count",slot)) != 5:
            quit(1)
            return
    if before != shop.call("_build_save_payload") or frame_index != 240:
        quit(1)
        return
    print("STOCKED SHELF TOUR PASS: 240 actual rendered frames")
    quit(0)
