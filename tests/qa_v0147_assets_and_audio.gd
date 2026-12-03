extends SceneTree
## Engine-native test: not a replacement for Windows visual inspection.
func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var scene := load("res://main.tscn") as PackedScene
    if scene == null:
        push_error("QA 0147 FAILED: Main scene unavailable")
        quit(1)
        return
    var shop := scene.instantiate()
    shop.set("qa_mode", true) # Protect local player settings and saves before _ready().
    root.add_child(shop)
    await process_frame
    var problems: Array[String] = []
    for scene_path in [
        "res://assets/curated_v0147/mini_shop/clothing-rack.glb",
        "res://assets/curated_v0147/mini_shop/mannequin.glb",
        "res://assets/curated_v0147/mini_shop/shopping-basket.glb",
        "res://assets/curated_v0147/mini_shop/shelf-bags.glb",
        "res://assets/curated_v0147/mini_shop/hand-truck.glb",
        "res://assets/curated_v0147/furniture/coatRackStanding.glb"
    ]:
        var model := load(scene_path) as PackedScene
        if model == null:
            problems.append("Model import failed: " + scene_path)
    for sound_path in [
        "res://assets/curated_v0147/audio/footstep_wood_000.ogg",
        "res://assets/curated_v0147/audio/footstep_wood_001.ogg",
        "res://assets/curated_v0147/audio/impactBell_heavy_000.ogg",
        "res://assets/curated_v0147/audio/impactGeneric_light_000.ogg"
    ]:
        if not (load(sound_path) is AudioStream):
            problems.append("Audio import failed: " + sound_path)
    if (shop.get("footstep_streams") as Array).size() != 2:
        problems.append("Two alternating footstep streams expected")
    if not (shop.get("audio_entry_bell") is AudioStreamPlayer):
        problems.append("Entry bell player missing")
    if not (shop.get("audio_stock") is AudioStreamPlayer):
        problems.append("Stocking sound player missing")
    # Music regressions: all four existing licensed cues must import, and
    # menu/shop routing must change streams without starting headless audio.
    var tested_music: Array[String] = [
        "res://assets/audio/Swinging Sweet.ogg",
        "res://assets/audio/A Brand New Wisdom.ogg",
        "res://assets/audio/Just Saying Tho.ogg",
        "res://assets/audio/Winter Dust.ogg"
    ]
    for cue in tested_music:
        if not (load(cue) is AudioStream):
            problems.append("Music file not loadable: " + cue)
    var music: AudioStreamPlayer = shop.get("audio_music") as AudioStreamPlayer
    if music == null:
        problems.append("Main music player missing")
    else:
        for i in range(tested_music.size()):
            shop.set("day", i + 1)
            shop.call("_set_music_for_mode", true)
            if str(music.get_meta("current_track", "")) != tested_music[i]:
                problems.append("Daily music selection mismatch on day " + str(i + 1))
        shop.call("_show_title")
        if str(music.get_meta("current_track", "")) != tested_music[0]:
            problems.append("Main menu must restore welcoming soundtrack")
        if music.playing:
            problems.append("QA mode must remain silent for headless stability")
    if problems.is_empty():
        print("QA ASSETS 0147 PASSED: GLB props, SFX, all four game themes, menu/daily cue selection, QA silence")
        quit(0)
    else:
        for item in problems:
            push_error("QA 0147 FAILED: " + item)
        quit(1)
