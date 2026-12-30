extends SceneTree
var failures := 0
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
    print(("PASS " if ok else "FAIL ") + label)
    if not ok: failures += 1
func _run() -> void:
    var scene = load("res://scenes/main.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    var p = scene.player
    var e = scene.encounters
    e.start(p,Vector3(0,0,2))
    for i in range(25): await physics_frame
    check(e.enemies.size()==3 and not e.boss.enabled,"wardens protect dormant boss")
    var first = e.enemies[0]
    p.respawn(first.global_position+Vector3(0,0,1.6))
    for i in range(8): await physics_frame
    p._toggle_lock()
    check(is_instance_valid(p.lock_target),"lock selects living opponent")
    var at: Vector3 = first.global_position
    var prev := PackedVector3Array([at+Vector3(-0.65,0,0),at+Vector3(-0.65,0.5,0)])
    var next := PackedVector3Array([at+Vector3(0.65,0,0),at+Vector3(0.65,0.5,0)])
    var hit_ids := {}
    check(e.sweep(prev,next,p.global_position,24.0,12.0,hit_ids)==1 and first.health<first.max_health,"swept blade deals damage to enemy")
    var after_hit: float = first.health
    check(e.sweep(prev,next,p.global_position,24.0,12.0,hit_ids)==0 and first.health==after_hit,"same attack cannot hit enemy twice")
    first.take_hit(200.0)
    e.enemies[1].take_hit(200.0)
    check(e.boss.enabled and e.boss.is_in_group("lockable"),"defeat wardens activates boss")
    e.boss.take_hit(180.0)
    p.respawn(e.boss.global_position+Vector3(0,-0.6,3))
    for i in range(12): await physics_frame
    check(e.boss.phase_two,"boss changes phase below half health")
    e.boss._begin_tell(Vector3.BACK)
    check(e.boss.warning.visible and e.boss.state==e.boss.State.TELL,"boss telegraphs attack")
    e.boss.pattern = 0
    e.boss.heading = Vector3.BACK
    var before: float = p.health
    e.boss._resolve_attack()
    check(p.health < before, "boss strike damages player within telegraph reach")
    p.guarding = true
    p.parry_timer = 0.1
    p.facing_yaw = 0.0
    e.boss._resolve_attack()
    check(e.boss.state == e.boss.State.STAGGER, "player parry opens boss punish window")
    e.boss.take_hit(500.0)
    check(e.won,"boss defeat triggers victory")
    e.reset()
    check(not e.started and e.enemies.is_empty(),"encounter reset")
    print("ENCOUNTER SMOKE: ",failures," failures")
    quit(1 if failures else 0)
