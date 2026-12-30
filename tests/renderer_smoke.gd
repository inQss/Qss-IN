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
    check(effect.detail_enabled and effect.mode_name() == "DUAL / BALANCED", "default dual-layer mode")
    check(effect.cell_width == 10 and effect.cell_height == 16, "balanced grid default")
    effect._unhandled_input(action("ascii_detail"))
    check(not effect.detail_enabled and effect.mode_name() == "SINGLE / BALANCED", "single-layer comparison")
    effect._unhandled_input(action("ascii_detail"))
    effect._unhandled_input(action("ascii_quality"))
    check(effect.cell_width == 14 and effect.cell_height == 20 and effect.mode_name() == "DUAL / COARSE", "coarse mode")
    effect._unhandled_input(action("ascii_quality"))
    check(effect.cell_width == 8 and effect.cell_height == 12, "fine mode")
    effect._unhandled_input(action("ascii_quality"))
    check(effect.cell_width == 10 and effect.cell_height == 16, "quality wraps")
    effect._unhandled_input(action("toggle_ascii"))
    check(effect.show_source_image and effect.mode_name() == "RAW 3D", "raw fallback remains available")
    effect._unhandled_input(action("toggle_ascii"))
    check(not effect.show_source_image and effect.detail_enabled, "raw toggle preserves dual mode")
    check(InputMap.has_action("ascii_detail"), "F3 action registered")
    scene.player.global_position = Vector3(0, 1.76, -42)
    effect._process(2.0)
    check(effect.zone_mix > 0.95, "north palette transition")
    scene.player.global_position = Vector3(0, 0.96, 17)
    effect._process(2.0)
    check(effect.zone_mix < 0.01, "court palette restoration")
    check(scene.court.stone is ShaderMaterial and scene.court.floor_mat is ShaderMaterial, "world-space stone materials assigned")
    print("RENDERER SMOKE: ", failures, " failures")
    quit(1 if failures else 0)
