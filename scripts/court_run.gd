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
var court_route_complete: bool = false
const RunSave = preload("res://scripts/run_save.gd")
var resumed: bool = false
var death_delay: float = 0.0
var deaths: int = 0
var save_enabled: bool = true

func _ready() -> void:
    save_enabled = DisplayServer.get_name() != "headless"
    if save_enabled:
        var record := RunSave.read_state(RunSave.RECORD)
        best_time = maxf(0.0,float(record.get("best",0.0)))
    encounters = preload("res://scripts/encounters.gd").new()
    add_child(encounters)
    encounters.enemy_defeated.connect(func(title): _announce(title + " defeated"))
    encounters.victory.connect(func():
        court.boss_defeated = true
        _announce("The Hollow Conductor defeated · Raise the gallery shortcut", 6.0)
        if save_enabled: save_checkpoint())
    audio = preload("res://scripts/impact_audio.gd").new()
    add_child(audio)
    player.damaged.connect(func(_amount): audio.cue("hit"))
    player.parried.connect(func(): audio.cue("parry"))
    player.evaded.connect(func(): audio.cue("evade"))
    player.strike.connect(_on_strike)
    player.interact_requested.connect(_on_interact)
    player.reset_requested.connect(reset_run)

func _process(delta: float) -> void:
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
        player.respawn(court.SANCTUARY if court.checkpoint_active else court.START)
        _announce("Returned to checkpoint")
    if court.gate_open and player.global_position.distance_to(court.START) < 2.2:
        court_route_complete = true
    if court_route_complete and court.boss_defeated and court.north_gate_open and not finished and player.global_position.distance_to(court.START) < 2.2:
        finished = true
        if not resumed and (best_time <= 0.0 or run_time < best_time):
            best_time = run_time
            if save_enabled: RunSave.write_state({"version":1,"best":best_time},RunSave.RECORD)
        _announce("Court completed · R / Start to run again", 8.0)
    hud.refresh(player, court, run_time, finished, best_time, message if message_time > 0.0 else "")

func _on_strike(origin: Vector3, direction: Vector3) -> void:
    audio.cue("cut")
    if encounters.strike(origin, direction, player.strike_damage):
        audio.cue("hit")
        return
    if court.register_hit(origin, direction):
        audio.cue("hit")
        _announce("Training hit · " + str(court.hits), 1.4)

func _on_interact() -> void:
    var result: String = court.interact(player.global_position)
    if not result.is_empty():
        audio.cue("attune")
        if result.begins_with("Silver Thread"):
            player.relic_owned = true
        if result.begins_with("Resonance"):
            player.stamina = player.max_stamina
        _announce(result)
        if save_enabled: save_checkpoint()

func reset_run() -> void:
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
        "route": court_route_complete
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
    reset_run()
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
    player.weapon_mode = 1 if player.relic_owned and data.get("weapon",0)==1 else 0
    player.respawn(court.SANCTUARY if court.checkpoint_active else court.START)
    court_route_complete = data.get("route",false)
    run_time = clampf(float(time_val),0.0,86400.0)
    resumed = true
    return true
