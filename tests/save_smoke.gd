extends SceneTree
var failures := 0
const TEST_PATH := "user://qssin_test_checkpoint.json"
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
    print(("PASS " if ok else "FAIL ") + label)
    if not ok: failures += 1
func _run() -> void:
    var game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    current_scene = game
    for i in range(10): await physics_frame
    var c = game.court
    c.interact(c.SIGIL_POSITIONS[0]+Vector3(0,0.96,0))
    c.checkpoint_active = true
    c.boss_defeated = true
    c.interact_north(c.NORTH_GATE)
    c.interact_north(c.RELIC)
    game.player.relic_owned = true
    game.player.weapon_mode = 1
    game.run_time = 42.0
    check(game.save_checkpoint(TEST_PATH),"checkpoint writes")
    game.reset_run()
    check(game.load_checkpoint(TEST_PATH),"checkpoint reloads")
    check(c.collected[0] and c.boss_defeated and c.north_gate_open and c.relic_taken and game.player.weapon_mode==1,"progress round trips")
    check(game.resumed and game.player.global_position.distance_to(c.SANCTUARY)<0.2,"resume at sanctuary excludes record")
    game.reset_run()
    game.player.weapon_mode = 1
    check(game.save_checkpoint(TEST_PATH) and game.load_checkpoint(TEST_PATH) and game.player.weapon_mode==1 and not game.player.relic_owned,"scythe choice persists independently of relic")
    var file := FileAccess.open(TEST_PATH,FileAccess.WRITE)
    file.store_string("invalid")
    file.close()
    check(not game.load_checkpoint(TEST_PATH),"corrupt save rejected")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
    print("SAVE SMOKE: ", failures, " failures")
    quit(1 if failures else 0)
