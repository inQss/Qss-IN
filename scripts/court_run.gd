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

func _ready() -> void:
    encounters = preload("res://scripts/encounters.gd").new()
    add_child(encounters)
    encounters.enemy_defeated.connect(func(title): _announce(title + " defeated"))
    encounters.victory.connect(func():
        court.boss_defeated = true
        _announce("The Hollow Conductor defeated · Raise the gallery shortcut", 6.0))
    audio = preload("res://scripts/impact_audio.gd").new()
    add_child(audio)
    player.damaged.connect(func(_amount): audio.cue("hit"))
    player.parried.connect(func(): audio.cue("parry"))
    player.evaded.connect(func(): audio.cue("evade"))
    player.strike.connect(_on_strike)
    player.interact_requested.connect(_on_interact)
    player.reset_requested.connect(reset_run)

func _process(delta: float) -> void:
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
        if best_time <= 0.0 or run_time < best_time:
            best_time = run_time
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

func reset_run() -> void:
    encounters.reset()
    court.reset_progress()
    court_route_complete = false
    player.relic_owned = false
    player.weapon_mode = 0
    player.respawn(court.START)
    run_time = 0.0
    finished = false
    _announce("New run")

func _announce(value: String, duration: float = 3.0) -> void:
    message = value
    message_time = duration
