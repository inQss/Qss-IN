extends SceneTree
var failures := 0
func _initialize() -> void:
    call_deferred("_run")
func check(ok: bool, label: String) -> void:
    print(("PASS " if ok else "FAIL ") + label)
    if not ok: failures += 1
func _run() -> void:
    var scene = load("res://scenes/main.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    var p = scene.get_node("Player")
    for i in range(20): await physics_frame
    Input.action_press("roll")
    for i in range(10): await physics_frame
    Input.action_release("roll")
    check(p.movement_state == p.MovementState.ROLL, "roll enters state")
    check(p.invulnerable(), "roll active i-frames")
    check(p.receive_hit(25.0, p.global_position + Vector3.FORWARD) == "evade" and p.health == 100.0, "i-frame protects health")
    for i in range(50): await physics_frame
    check(not p.invulnerable(), "roll protection expires")
    check(p.receive_hit(25.0, p.global_position + Vector3.FORWARD) == "hit" and p.health == 75.0, "damage outside i-frames")
    p.guarding = true
    p.parry_timer = 0.1
    check(p.receive_hit(30.0,p.global_position+p._forward()*2.0) == "parry", "timed guard parries")
    p.guarding = false
    for i in range(20): await physics_frame
    Input.action_press("heal")
    for i in range(3): await physics_frame
    Input.action_release("heal")
    for i in range(65): await physics_frame
    check(p.health == p.max_health and p.heal_charges == 2, "mend consumes charge and restores HP after windup")
    p.respawn(scene.court.START)
    check(p.health == p.max_health and p.heal_charges == 3, "respawn restores combat state")
    print("COMBAT SMOKE: ", failures, " failures")
    quit(1 if failures else 0)
