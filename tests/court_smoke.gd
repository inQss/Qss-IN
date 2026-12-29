extends SceneTree
## Run: godot --headless --path . --script res://tests/court_smoke.gd
var failures: int = 0
var checks: int = 0
var game
var player
var court

func _initialize() -> void:
    call_deferred("_run")

func _check(condition: bool, description: String) -> void:
    checks += 1
    if condition:
        print("PASS  ", description)
    else:
        failures += 1
        push_error("FAIL  " + description)

func _frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func _tap(action: StringName) -> void:
    Input.action_press(action)
    await _frames(3)
    Input.action_release(action)
    await _frames(2)

func _run() -> void:
    game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    current_scene = game
    player = game.get_node("Player")
    court = game.get_node("Court")
    await _frames(30)
    _check(player.is_on_floor(), "Player lands on arrival court")
    _check(court.sigils.size() == 3 and court.targets.size() == 3, "World builds three resonances and three training targets")
    _check(player.get_node("VisualRoot/DancerRig").get_child_count() > 0, "Articulated silhouette exists")
    _check(InputMap.action_get_events("move_forward").size() == 2, "Keyboard and analog movement bindings")
    _check(InputMap.action_get_events("toggle_ascii")[0].physical_keycode == KEY_F1, "ASCII toggle is F1")
    _check(InputMap.action_get_events("ascii_quality")[0].physical_keycode == KEY_F2, "ASCII scale is F2")

    var initial_z: float = player.global_position.z
    Input.action_press("move_forward")
    await _frames(100)
    Input.action_release("move_forward")
    await _frames(20)
    _check(player.global_position.z < initial_z - 5.0 and player.global_position.z < 12.0, "Walk through main portal")
    _check(player.is_on_floor(), "Movement stays grounded")
    _check(absf(player.velocity.z) < 0.15, "Smooth stop")

    var step_origin: Vector3 = player.global_position
    Input.action_press("move_forward")
    await _tap("quickstep")
    _check(player.movement_state == player.MovementState.QUICKSTEP, "Directional quickstep")
    Input.action_release("move_forward")
    await _frames(32)
    _check(player.global_position.distance_to(step_origin) > 1.5, "Quickstep travels")
    _check(player.stamina < player.max_stamina, "Quickstep consumes stamina")
    await _frames(100)
    _check(player.stamina >= player.max_stamina - 0.1, "Stamina regenerates")

    await _tap("quickstep")
    _check(player.movement_state == player.MovementState.BACKSTEP, "No-direction quickstep backsteps")
    var backstep_facing: float = player.facing_yaw
    await _frames(18)
    _check(absf(angle_difference(player.facing_yaw, backstep_facing)) < 0.1, "Backstep preserves facing in recovery")
    await _frames(12)
    Input.action_press("move_right")
    await _tap("glide_dash")
    _check(player.movement_state == player.MovementState.GLIDE, "Glide action enters movement state")
    _check(player.spin_elapsed < player.spin_duration, "Glide triggers cosmetic pirouette")
    Input.action_release("move_right")
    await _frames(45)
    _check(player.movement_state == player.MovementState.NORMAL, "Glide returns to normal")

    player.respawn(Vector3(0, 0.96, 5))
    await _frames(12)
    Input.action_press("move_forward")
    await _tap("quickstep")
    await _frames(7)
    await _tap("glide_dash")
    await _frames(9)
    _check(player.movement_state == player.MovementState.GLIDE, "Buffered glide chains after quickstep recovery")
    Input.action_release("move_forward")
    await _frames(36)

    player.respawn(Vector3(0, 0.96, 5))
    await _frames(15)
    var y: float = player.global_position.y
    await _tap("jump")
    await _frames(8)
    _check(player.global_position.y > y + 0.2, "Jump rises")
    await _frames(70)
    _check(player.is_on_floor(), "Jump lands")

    player.respawn(Vector3(0, 0.96, 7))
    await _frames(15)
    Input.action_press("move_forward")
    Input.action_press("sprint")
    await _frames(25)
    _check(Vector2(player.velocity.x, player.velocity.z).length() > player.walk_speed + 1.0, "Sprint reaches higher speed")
    Input.action_release("sprint")
    Input.action_release("move_forward")
    await _frames(20)

    player.respawn(Vector3(6, 0.96, 5.5))
    await _frames(15)
    Input.action_press("move_right")
    await _frames(115)
    Input.action_release("move_right")
    await _frames(15)
    _check(player.global_position.x > 12.5, "East cloister is accessible through open side passage")
    player.respawn(Vector3(-6, 0.96, 5.5))
    await _frames(15)
    Input.action_press("move_left")
    await _frames(115)
    Input.action_release("move_left")
    await _frames(15)
    _check(player.global_position.x < -12.5, "West cloister is accessible through open side passage")
    player.respawn(Vector3(14.25, 0.96, 9.5))
    await _frames(15)
    Input.action_press("move_back")
    await _frames(65)
    Input.action_release("move_back")
    await _frames(12)
    _check(player.global_position.z < 11.8, "Closed gate physically blocks shortcut")

    # Real physics traversal: northward ascent of the sloped sanctuary approach.
    player.respawn(Vector3(0, 0.96, -12.6))
    await _frames(15)
    Input.action_press("move_forward")
    await _frames(105)
    Input.action_release("move_forward")
    await _frames(15)
    print("Ramp endpoint: ", player.global_position)
    _check(player.global_position.z < -17.5 and player.global_position.y > 1.55, "Ramp is traversable onto elevated sanctuary")

    player.respawn(Vector3(-4.3, 0.96, 2.0))
    await _frames(15)
    await _tap("attack")
    await _frames(25)
    _check(court.hits == 1, "Training strike registers once")
    _check(not court.gate_open, "Shortcut initially closed")
    _check(court.interact(Vector3(14.25, 0.96, 10.1)).contains("three"), "Gate requires all resonances")
    for i in range(3):
        player.respawn(court.SIGIL_POSITIONS[i] + Vector3(0, 0.96, 0))
        await _frames(3)
        game._on_interact()
    _check(court.sigil_count() == 3, "All three resonances can be collected")
    player.respawn(court.SANCTUARY)
    await _frames(3)
    game._on_interact()
    _check(court.checkpoint_active, "Sanctuary checkpoint activates")
    player.respawn(Vector3(14.25, 0.96, 10.1))
    await _frames(3)
    game._on_interact()
    await _frames(60)
    _check(court.gate_open and court.gate.collision_layer == 0, "Shortcut opens and removes collision")
    player.respawn(Vector3(14.25, 0.96, 10.1))
    await _frames(12)
    Input.action_press("move_back")
    await _frames(85)
    Input.action_release("move_back")
    await _frames(12)
    _check(player.global_position.z > 14.5, "Open gate physically permits shortcut")
    player.respawn(court.START)
    await _frames(8)
    _check(game.finished and game.best_time > 0.0, "Return completes timed run")
    game.reset_run()
    await _frames(8)
    _check(court.sigil_count() == 0 and not court.gate_open and not game.finished and player.stamina == player.max_stamina, "Reset restores run state")
    # F1/F2 update the material rather than replacing the capture architecture.
    var effect = game.get_node("AsciiEffect")
    var event := InputEventAction.new()
    event.action = "toggle_ascii"
    event.pressed = true
    effect._unhandled_input(event)
    _check(effect.show_source_image and effect.shader_material.get_shader_parameter("show_source_image"), "Source image toggle updates shader")
    event.action = "ascii_quality"
    effect._unhandled_input(event)
    _check(effect.cell_width == 12 and effect.cell_height == 18, "ASCII scale cycle updates grid")
    print("COURT SMOKE: ", checks - failures, "/", checks, " passed")
    quit(1 if failures else 0)
