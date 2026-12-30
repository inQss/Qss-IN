extends SceneTree
## Logic checks for renderer configuration; headless does not prove pixel output.
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, label: String) -> void:
    print(("PASS " if ok else "FAIL ") + label)
    if not ok:
        failures += 1

func action(name: StringName) -> InputEventAction:
    var event := InputEventAction.new()
    event.action = name
    event.pressed = true
    return event

func _run() -> void:
    var scene = load("res://scenes/main.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    await process_frame
    var effect = scene.get_node("AsciiEffect")
    check(effect.layer == 1 and scene.get_node("HUD").layer == 5, "HUD stays above renderer")
    check(effect.get_node("BackBufferCopy").copy_mode == BackBufferCopy.COPY_MODE_VIEWPORT, "full screen snapshot retained")
    check(effect.layer_count == 3 and effect.mode_name() == "TRIPLE / BALANCED", "default triple-layer mode")
    check(effect.cell_width == 10 and effect.cell_height == 16, "balanced grid default")
    check(effect.shader_material.get_shader_parameter("layer_count") == 3, "triple shader parameter")
    var atlas: Texture2D = effect.shader_material.get_shader_parameter("glyph_atlas")
    check(atlas.get_size() == Vector2(288,18), "24 original glyphs")
    effect._unhandled_input(action("ascii_detail"))
    check(effect.layer_count == 2 and effect.mode_name() == "DUAL / BALANCED", "dual-layer comparison")
    effect._unhandled_input(action("ascii_detail"))
    check(effect.layer_count == 1 and effect.mode_name() == "SINGLE / BALANCED", "single-layer comparison")
    effect._unhandled_input(action("ascii_detail"))
    check(effect.layer_count == 3, "layer cycle wraps")
    effect._unhandled_input(action("ascii_quality"))
    check(effect.cell_width == 14 and effect.cell_height == 20 and effect.mode_name() == "TRIPLE / COARSE", "coarse mode")
    effect._unhandled_input(action("ascii_quality"))
    check(effect.cell_width == 8 and effect.cell_height == 12, "fine mode")
    effect._unhandled_input(action("ascii_quality"))
    check(effect.cell_width == 10 and effect.cell_height == 16, "quality wraps")
    effect._unhandled_input(action("toggle_ascii"))
    check(effect.show_source_image and effect.mode_name() == "RAW 3D", "raw fallback remains available")
    effect._unhandled_input(action("toggle_ascii"))
    check(not effect.show_source_image and effect.layer_count == 3, "raw toggle preserves triple mode")
    check(InputMap.has_action("ascii_detail"), "F3 action registered")
    scene.player.global_position = Vector3(0, 1.76, -42)
    effect._process(2.0)
    check(effect.zone_mix > 0.95, "north palette transition")
    scene.player.global_position = Vector3(0, 0.96, 17)
    effect._process(2.0)
    check(effect.zone_mix < 0.01, "court palette restoration")
    check(scene.court.stone is ShaderMaterial and scene.court.floor_mat is ShaderMaterial, "world-space stone materials assigned")
    var scenery = scene.court.get_node("Scenery")
    check(scenery.get_node("CanopiesAndFlowers").multimesh.instance_count > 200, "instanced colorful foliage")
    check(scenery.get_node("DistantRidges").multimesh.instance_count > 0, "layered distant scenery")
    check(scenery.find_children("*","CollisionObject3D",true,false).is_empty(), "scenery has no gameplay collision")
    var hud = scene.get_node("HUD")
    check(hud.health_bar.size.y == 10 and hud.stamina.size.y == 10 and hud.magic_bar.size.y == 10, "resource bars have explicit height")
    check(scene.get_node("WorldEnvironment").environment.sky != null, "gradient sky assigned")
    print("RENDERER SMOKE: ", failures, " failures")
    quit(1 if failures else 0)
