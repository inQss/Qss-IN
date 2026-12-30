extends SceneTree
var failures := 0
const TEST_PATH := "user://qssin_v012_test_attributes.json"
const Balance = preload("res://scripts/balance.gd")
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
    print(("PASS " if ok else "FAIL ") + label)
    if not ok: failures += 1
func _run() -> void:
    var integrity := Balance.new(30.0,2.8)
    check(not integrity.impact(15.0) and integrity.reserve == 15.0,"first hit consumes hidden balance")
    integrity.tick(2.0)
    check(integrity.reserve == 15.0,"balance does not drip-recover")
    integrity.tick(1.0)
    check(integrity.reserve == 30.0,"balance restores after quiet interval")
    integrity.impact(15.0)
    check(integrity.impact(15.0),"repeat hits break balance predictably")
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    current_scene = game
    var p = game.player
    var c = game.court
    for i in range(10): await physics_frame
    check(InputMap.has_action("quiet_walk") and InputMap.has_action("cast_magic"),"quiet walk and magic actions registered")
    p.weapon_mode = 1
    p._emit_noise(4.0,"step")
    check(p.can_be_heard_at(p.global_position+Vector3(3,0,0)) and not p.can_be_heard_at(p.global_position+Vector3(6,0,0)),"hearing radius is deterministic")
    p.weapon_mode = 0
    p.noise_time = 0.0
    p._emit_noise(4.0,"step")
    check(p.noise_radius < 4.0,"Twinblade is quieter")
    p.weapon_mode = 0
    game.encounters.start(p,Vector3(0,0,2))
    var e = game.encounters.enemies[0]
    p.respawn(e.global_position+Vector3(0,0,3))
    e.heading = Vector3.FORWARD
    p.noise_time = 0.0
    check(e.perceive().is_empty(),"stationary player behind Vigil not seen")
    p._emit_noise(6.0,"step")
    check(e.perceive()=="sound","Vigil hears outside vision cone")
    e.take_hit(5.0,15.0)
    check(e.state != e.State.STAGGER,"first light impact does not stagger Vigil")
    e.take_hit(5.0,15.0)
    check(e.state == e.State.STAGGER,"second impact breaks Vigil balance")
    game.encounters.reset()
    c.checkpoint_active = true
    p.respawn(c.SANCTUARY)
    game.marks = 7
    game._on_interact()
    check(game.level_menu and p.menu_open,"sanctuary opens attribute menu")
    check(game._upgrade(0) and game.level()==2 and p.max_health==115.0 and game.marks==4,"vitality upgrade and cost")
    check(game._upgrade(2) and p.max_magic==80.0 and game.marks==0,"focus upgrade and increasing cost")
    check(not game._upgrade(1),"insufficient marks cannot upgrade")
    game._toggle_level_menu(false)
    check(not p.cast_magic(),"magic unavailable before relic")
    p.relic_owned = true
    c.relic_taken = true
    check(p.cast_magic() and p.magic==60.0,"unlocked magic spends resource")
    check(not p.cast_magic(),"magic respects cooldown")
    check(game.save_checkpoint(TEST_PATH),"attribute save writes")
    game.reset_run()
    check(game.load_checkpoint(TEST_PATH) and game.level()==3 and game.stats[0]==1 and game.stats[2]==1 and p.max_health==115.0 and p.max_magic==80.0 and p.relic_owned,"attribute save restores progression")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
    game.reset_run()
    check(game.level()==1 and p.max_health==100.0 and p.max_magic==60.0,"new run resets attributes")
    print("SYSTEMS SMOKE: ",failures," failures")
    quit(1 if failures else 0)
