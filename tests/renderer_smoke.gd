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
    check(effect.layer_count == 5 and effect.mode_name() == "PENTA / FINE", "default five-layer mode")
    check(effect.cell_width == 8 and effect.cell_height == 12, "fine grid default")
    check(effect.shader_material.get_shader_parameter("layer_count") == 5, "five-layer shader parameter")
    check(is_equal_approx(effect.shader_material.get_shader_parameter("texture_strength"),effect.texture_strength), "texture detail parameter")
    check(is_equal_approx(effect.shader_material.get_shader_parameter("micro_contour_strength"),effect.micro_contour_strength), "fine contour parameter")
    check(is_equal_approx(effect.shader_material.get_shader_parameter("flat_noise_reduction"),effect.flat_noise_reduction), "smooth-field noise reduction parameter")
    var atlas: Texture2D = effect.shader_material.get_shader_parameter("glyph_atlas")
    check(atlas.get_size() == Vector2(288,18), "24 original glyphs")
    effect._unhandled_input(action("ascii_detail"))
    check(effect.layer_count == 4 and effect.mode_name() == "QUAD / FINE" and effect.shader_material.get_shader_parameter("layer_count") == 4, "four-layer comparison")
    effect._unhandled_input(action("ascii_detail"))
    check(effect.layer_count == 3 and effect.mode_name() == "TRIPLE / FINE" and effect.shader_material.get_shader_parameter("layer_count") == 3, "three-layer comparison")
    effect._unhandled_input(action("ascii_detail"))
    check(effect.layer_count == 2 and effect.mode_name() == "DUAL / FINE", "dual-layer comparison")
    effect._unhandled_input(action("ascii_detail"))
    check(effect.layer_count == 1 and effect.mode_name() == "SINGLE / FINE", "single-layer comparison")
    effect._unhandled_input(action("ascii_detail"))
    check(effect.layer_count == 5, "five-step layer cycle wraps")
    effect._unhandled_input(action("ascii_quality"))
    check(effect.cell_width == 10 and effect.cell_height == 16 and effect.mode_name() == "PENTA / BALANCED", "balanced mode")
    effect._unhandled_input(action("ascii_quality"))
    check(effect.cell_width == 14 and effect.cell_height == 20, "coarse mode")
    effect._unhandled_input(action("ascii_quality"))
    check(effect.cell_width == 8 and effect.cell_height == 12, "quality wraps")
    effect._unhandled_input(action("toggle_ascii"))
    check(effect.show_source_image and effect.mode_name() == "RAW 3D", "raw fallback remains available")
    effect._unhandled_input(action("toggle_ascii"))
    check(not effect.show_source_image and effect.layer_count == 5, "raw toggle preserves five-layer mode")
    check(InputMap.has_action("ascii_detail"), "F3 action registered")
    scene.player.global_position = Vector3(0, 1.76, -42)
    effect._process(2.0)
    check(effect.zone_mix > 0.95, "north palette transition")
    scene.player.global_position = Vector3(0, 0.96, 17)
    effect._process(2.0)
    check(effect.zone_mix < 0.01, "court palette restoration")
    check(scene.court.stone is ShaderMaterial and scene.court.floor_mat is ShaderMaterial, "world-space stone materials assigned")
    check(scene.court.stone.get_shader_parameter("fine_surface_detail") > 0.0, "distance-filtered stone grain enabled")
    var scenery = scene.court.get_node("Scenery")
    check(scenery.get_node("CanopiesAndFlowers").multimesh.instance_count > 200, "instanced colorful foliage")
    check(scenery.get_node("DistantRidges").multimesh.instance_count > 0, "layered distant scenery")
    check(scenery.find_children("*","CollisionObject3D",true,false).is_empty(), "scenery has no gameplay collision")
    var hud = scene.get_node("HUD")
    check(hud.health_bar.size.y == 10 and hud.stamina.size.y == 10 and hud.magic_bar.size.y == 10, "resource bars have explicit height")
    check(hud.resources.get_child_count()==6 and hud.root.get_child_count()==4,"only three persistent resource meters; no minimap")
    check(hud.magic_bar.visible and hud.magic_bar.value==0.0,"mana shown dim until relic unlocked")
    check(effect.shader_material.get_shader_parameter("clarity_strength")>0.6,"selective shadow and edge clarity active")
    check(scene.get_node("WorldEnvironment").environment.sky != null, "gradient sky assigned")
    print("RENDERER SMOKE: ", failures, " failures")
    quit(1 if failures else 0)
