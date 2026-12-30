extends Node3D
## Connects the world, movement controller, progress, and clean (non-ASCII) HUD.
@onready var player = $Player
@onready var court = $Court
@onready var hud = $HUD
var run_time: float = 0.0
var finished: bool = false
var message_time: float = 0.0
var message: String = ""
var best_time: float = 0.0
var audio: Node
var encounters: Node
var resonance = preload("res://scripts/combat_resonance.gd").new()
var feedback: Node3D
var court_route_complete: bool = false
const RunSave = preload("res://scripts/run_save.gd")
var resumed: bool = false
var death_delay: float = 0.0
var deaths: int = 0
var save_enabled: bool = true
const STAT_NAMES := ["Vitality", "Endurance", "Focus", "Technique"]
const STAT_EFFECTS := ["+15 max HP", "+10 max stamina", "+20 max magic / +4 pulse", "+4 cut damage"]
var stats: Array[int] = [0,0,0,0]
var marks: int = 0
var rewarded_enemies: Array[String] = []
var level_menu: bool = false
var stat_selection: int = 0

func _ready() -> void:
    save_enabled = DisplayServer.get_name() != "headless"
    if save_enabled:
        var record := RunSave.read_state(RunSave.RECORD)
        best_time = maxf(0.0,float(record.get("best",0.0)))
    encounters = preload("res://scripts/encounters.gd").new()
    add_child(encounters)
    feedback = preload("res://scripts/combat_feedback.gd").new()
    add_child(feedback)
    player.movement_fx.connect(feedback.movement)
    encounters.contact_feedback.connect(feedback.contact)
    court.contact_feedback.connect(feedback.contact)
    player.weapon_changed.connect(func(_weapon): _announce(player.weapon_name(),1.1))
    encounters.enemy_defeated.connect(func(title):
        if not rewarded_enemies.has(title):
            rewarded_enemies.append(title)
            marks += 6 if title == "The Hollow Conductor" else 3
        _announce(title + " defeated"))
    encounters.victory.connect(func():
        court.boss_defeated = true
        _announce("The Hollow Conductor defeated · Raise the gallery shortcut", 6.0)
        if save_enabled: save_checkpoint())
    audio = preload("res://scripts/impact_audio.gd").new()
    add_child(audio)
    player.damaged.connect(func(_amount):
        audio.cue("hit")
        if level_menu:
            _toggle_level_menu(false))
    player.parried.connect(func(): audio.cue("parry"))
    player.evaded.connect(func(): audio.cue("evade"))
    player.noise_emitted.connect(func(cue): audio.cue(cue))
    player.magic_cast.connect(_on_magic)
    player.strike.connect(_on_strike)
    player.weapon_sweep.connect(_on_weapon_sweep)
    player.interact_requested.connect(_on_interact)
    player.reset_requested.connect(reset_run)

func _process(delta: float) -> void:
    resonance.tick(delta)
    if not player.dead and not level_menu:
        var motion: Vector3 = player.real_motion
        motion.y = 0.0
        feedback.wind(player.global_position,motion.normalized(),motion.length(),delta,player.movement_state == player.MovementState.ROLL)
    if level_menu:
        if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_forward"):
            stat_selection = posmod(stat_selection - 1, stats.size())
        elif Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("move_back"):
            stat_selection = posmod(stat_selection + 1, stats.size())
        if not finished:
            run_time += delta
        hud.refresh(player, court, run_time, finished, best_time, message if message_time > 0.0 else "")
        message_time = maxf(0.0, message_time - delta)
        return
    if Input.is_action_just_pressed("save_checkpoint") and not player.dead:
        _announce("Checkpoint saved" if save_checkpoint() else "Save unavailable")
    if Input.is_action_just_pressed("load_checkpoint"):
        _announce("Checkpoint restored · practice run" if load_checkpoint() else "No valid checkpoint")
    if player.dead:
        death_delay += delta
        if death_delay < 1.8:
            if not finished: run_time += delta
            hud.refresh(player, court, run_time, finished, best_time, "FALLEN · Return to sanctuary")
            return
        deaths += 1
        death_delay = 0.0
    if player.global_position.z < -35.0 and not encounters.started and not court.boss_defeated:
        encounters.start(player, court.FORUM)
        _announce("The Conductor trial begins")
    if not finished:
        run_time += delta
    message_time = maxf(message_time - delta, 0.0)
    if player.global_position.y < -7.0 or player.dead:
        if not court.boss_defeated: encounters.reset()
        resonance.clear()
        feedback.clear()
        player.respawn(court.SANCTUARY if court.checkpoint_active else court.START)
        _announce("Returned to checkpoint")
    if court.gate_open and player.global_position.distance_to(court.START) < 2.2:
        court_route_complete = true
    if court_route_complete and court.boss_defeated and court.north_gate_open and not finished and player.global_position.distance_to(court.START) < 2.2:
        finished = true
        if not resumed and (best_time <= 0.0 or run_time < best_time):
            best_time = run_time
            if save_enabled: RunSave.write_state({"version":1,"best":best_time},RunSave.RECORD)
        _announce("Court completed · %.2fs · Best %.2fs · R / Start" % [run_time,best_time],8.0)
    hud.refresh(player, court, run_time, finished, best_time, message if message_time > 0.0 else "")

func _on_strike(_origin: Vector3, _direction: Vector3) -> void:
    audio.cue("cut")

func _on_weapon_sweep(previous: PackedVector3Array,current: PackedVector3Array) -> void:
    var contacts: int = encounters.sweep(previous,current,player.global_position,player.strike_damage,player.strike_impact(),player.struck_ids,resonance,player.weapon_mode,player.attack_move,player.attack_charge)
    var training_hits: int = court.register_sweep(previous,current,player.global_position,player.struck_ids,resonance,player.weapon_mode,player.attack_move,player.attack_charge)
    if contacts>0 or training_hits>0:
        player.confirm_weapon_contact()
        audio.cue("hit")

func _on_interact() -> void:
    if level_menu:
        _upgrade(stat_selection)
        return
    if court.checkpoint_active and player.global_position.distance_to(court.SANCTUARY) < 2.2:
        _toggle_level_menu(true)
        return
    var result: String = court.interact(player.global_position)
    if not result.is_empty():
        audio.cue("attune")
        if result.begins_with("Silver Thread"):
            player.relic_owned = true
            player.magic = player.max_magic
        if result.begins_with("Resonance"):
            marks += 2
            player.stamina = player.max_stamina
        _announce(result)
        if save_enabled: save_checkpoint()

func _input(event: InputEvent) -> void:
    if not level_menu or event.is_echo():
        return
    if event.is_action_pressed("menu_back") or event.is_action_pressed("ui_cancel"):
        _toggle_level_menu(false)
        get_viewport().set_input_as_handled()
    elif event.is_action_pressed("interact"):
        _upgrade(stat_selection)
        get_viewport().set_input_as_handled()

func _toggle_level_menu(open: bool) -> void:
    level_menu = open
    player.menu_open = open
    if open:
        player.velocity = Vector3.ZERO
        player.health = player.max_health
        player.stamina = player.max_stamina
        player.magic = player.max_magic
        player.heal_charges = 3
        stat_selection = 0

func level() -> int:
    return 1 + stats[0] + stats[1] + stats[2] + stats[3]

func upgrade_cost() -> int:
    return 2 + level()

func _apply_stats(refill: bool) -> void:
    player.max_health = 100.0 + stats[0] * 15.0
    player.max_stamina = 100.0 + stats[1] * 10.0
    player.max_magic = 60.0 + stats[2] * 20.0
    player.magic_power = 26.0 + stats[2] * 4.0
    player.technique_bonus = stats[3] * 4.0
    if refill:
        player.health = player.max_health
        player.stamina = player.max_stamina
        player.magic = player.max_magic
    else:
        player.health = minf(player.health, player.max_health)
        player.stamina = minf(player.stamina, player.max_stamina)
        player.magic = minf(player.magic, player.max_magic)

func _upgrade(index: int) -> bool:
    if not level_menu or not court.checkpoint_active or index < 0 or index >= stats.size():
        return false
    if marks < upgrade_cost() or stats[index] >= 5:
        _announce("Not enough marks" if marks < upgrade_cost() else "Attribute at demo cap")
        return false
    marks -= upgrade_cost()
    stats[index] += 1
    _apply_stats(true)
    _announce(STAT_NAMES[index] + " increased")
    audio.cue("attune")
    if save_enabled:
        save_checkpoint()
    return true

func _on_magic(origin: Vector3) -> void:
    var hits: int = encounters.pulse(origin, player.magic_power)
    var ring := MeshInstance3D.new()
    var mesh := TorusMesh.new()
    mesh.inner_radius = 0.8
    mesh.outer_radius = 1.0
    ring.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color = Color(0.28, 0.85, 1.0)
    ring.material_override = mat
    add_child(ring)
    ring.global_position = origin - Vector3.UP*0.68
    ring.scale = Vector3(0.15, 0.1, 0.15)
    var tween := ring.create_tween()
    tween.tween_property(ring, "scale", Vector3(4.6,0.10,4.6), 0.28)
    tween.tween_callback(ring.queue_free)
    audio.cue("attune")
    _announce("Resonant pulse · %d hit" % hits,1.3)

func reset_run() -> void:
    resonance.clear()
    feedback.clear()
    _toggle_level_menu(false)
    stats = [0,0,0,0]
    marks = 0
    rewarded_enemies.clear()
    _apply_stats(true)
    encounters.reset()
    court.reset_progress()
    court_route_complete = false
    resumed = false
    death_delay = 0.0
    deaths = 0
    player.relic_owned = false
    player.weapon_mode = 0
    player.respawn(court.START)
    run_time = 0.0
    finished = false
    _announce("New run")

func _announce(value: String, duration: float = 3.0) -> void:
    message = value
    message_time = duration

func save_checkpoint(path: String = RunSave.PATH) -> bool:
    return RunSave.write_state({
        "version": RunSave.VERSION,
        "collected": court.collected,
        "court_gate": court.gate_open,
        "sanctuary": court.checkpoint_active,
        "boss": court.boss_defeated,
        "north_gate": court.north_gate_open,
        "relic": court.relic_taken,
        "weapon": player.weapon_mode,
        "time": run_time,
        "route": court_route_complete,
        "stats": stats,
        "marks": marks,
        "rewarded": rewarded_enemies
    },path)

func load_checkpoint(path: String = RunSave.PATH) -> bool:
    var data := RunSave.read_state(path)
    if data.is_empty(): return false
    var sigils = data.get("collected",[])
    if not sigils is Array or sigils.size()!=3: return false
    for value in sigils:
        if not value is bool: return false
    var time_val = data.get("time",0.0)
    if not (time_val is float or time_val is int) or not is_finite(float(time_val)): return false
    for key in ["court_gate","sanctuary","boss","north_gate","relic","route"]:
        if not data.get(key,false) is bool: return false
    if data.get("north_gate",false) and not data.get("boss",false): return false
    if data.get("court_gate",false) and sigils.count(true)!=3: return false
    var raw_stats = data.get("stats",[0,0,0,0])
    var raw_marks = data.get("marks",0)
    var raw_rewarded = data.get("rewarded",[])
    if not raw_stats is Array or raw_stats.size() != 4 or not raw_rewarded is Array:
        return false
    for value in raw_stats:
        if not (value is float or value is int) or value < 0 or value > 5 or value != int(value):
            return false
    if not (raw_marks is float or raw_marks is int) or raw_marks < 0 or raw_marks > 100 or raw_marks != int(raw_marks):
        return false
    for title in raw_rewarded:
        if not title is String or title not in ["Ash Vigil","Glass Vigil","The Hollow Conductor"]:
            return false
    reset_run()
    for i in range(4):
        stats[i] = int(raw_stats[i])
    marks = int(raw_marks)
    rewarded_enemies.assign(raw_rewarded)
    _apply_stats(true)
    for i in range(3):
        court.collected[i] = sigils[i]
        court.sigils[i].visible = not sigils[i]
    court.checkpoint_active = data.get("sanctuary",false)
    court.boss_defeated = data.get("boss",false)
    court.gate_open = data.get("court_gate",false)
    if court.gate_open:
        court.gate.collision_layer = 0
        court.gate.position.y = 5.0
    court.north_gate_open = data.get("north_gate",false)
    if court.north_gate_open:
        court.north_gate.collision_layer = 0
        court.north_gate.position.y = 5.0
    court.relic_taken = data.get("relic",false)
    court.relic.visible = not court.relic_taken
    player.relic_owned = court.relic_taken
    player.weapon_mode = 1 if data.get("weapon",0)==1 else 0
    player.respawn(court.SANCTUARY if court.checkpoint_active else court.START)
    court_route_complete = data.get("route",false)
    run_time = clampf(float(time_val),0.0,86400.0)
    resumed = true
    return true
