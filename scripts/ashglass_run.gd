extends Node3D
## Isolated lab: the accepted v0.16 scene, save and world are not changed.
@onready var player = $Player
@onready var world = $World
@onready var hud = $HUD
const Curse = preload("res://scripts/ashglass_curse.gd")
var curse := Curse.new()
var resonance = preload("res://scripts/combat_resonance.gd").new()
var feedback: Node3D
var encounters: Node3D
var ravens: Node3D
var audio: Node
var level_menu := false
var checkpoint := 0
var notice := ""
var notice_timer := 0.0
var lived_time := 0.0
var death_delay := 0.0
var baseline_regen := 30.0

func _ready() -> void:
    baseline_regen = player.stamina_regen
    # In the lab both weapons and magic can be tested without collecting
    # a relic. The normal campaign and its save schema remain untouched.
    player.relic_owned = true
    feedback = preload("res://scripts/combat_feedback.gd").new()
    add_child(feedback)
    audio = preload("res://scripts/impact_audio.gd").new()
    add_child(audio)
    ravens = preload("res://scripts/ashglass_ravens.gd").new()
    add_child(ravens)
    ravens.player = player
    encounters = preload("res://scripts/encounters.gd").new()
    add_child(encounters)
    encounters.contact_feedback.connect(feedback.contact)
    _spawn_practice_guards()
    player.movement_fx.connect(feedback.movement)
    player.noise_emitted.connect(audio.cue)
    player.damaged.connect(func(_amount): audio.cue("hit"))
    player.parried.connect(func(): audio.cue("parry"))
    player.evaded.connect(func(): audio.cue("evade"))
    player.magic_cast.connect(_pulse)
    player.weapon_sweep.connect(_sweep)
    player.interact_requested.connect(_interact)
    player.reset_requested.connect(reset_lab)
    player.weapon_changed.connect(func(_weapon): _announce(player.weapon_name(),1.1))
    _announce("Ashglass · follow the ravens and colored light",3.0)

func _spawn_practice_guards() -> void:
    encounters.reset()
    encounters.player = player
    # Two isolated familiar prototype guards, not new boss designs. Space
    # for dodges remains available on both routes; no enemy locks a shortcut.
    encounters._spawn(false,"Ashbound Warden",Vector3(-21,-3.96,-23))
    encounters._spawn(false,"Rookery Warden",Vector3(24,6.04,25))

func _physics_process(delta: float) -> void:
    resonance.tick(delta)
    lived_time += delta
    var where: Vector3 = player.global_position
    if not player.dead:
        var message := curse.tick(delta,world.in_curse(where),world.in_light(where))
        player.stamina_regen = baseline_regen*curse.regen_multiplier()
        if not message.is_empty(): _announce(message,3.0)
    if player.dead:
        death_delay += delta
        if death_delay<1.6: return
    if player.dead or where.y<-12.0:
        death_delay = 0.0
        respawn_at_checkpoint()
    # Guards can be lost to a fall in the blockout; clear lock-on without
    # respawning indefinitely. Resting is the explicit encounter reset.
    for enemy in encounters.enemies:
        if enemy.global_position.y<-12.0 and enemy.health>0.0:
            enemy.take_hit(enemy.health,1000)

func _process(delta: float) -> void:
    notice_timer = maxf(0.0,notice_timer-delta)
    if not player.dead:
        var move: Vector3 = player.real_motion
        move.y = 0.0
        feedback.wind(player.global_position,move.normalized(),move.length(),delta,player.movement_state==player.MovementState.ROLL)
    world.show_player_curse(player.global_position,curse.exposure if not player.dead else 0.0)
    hud.refresh(player,world,lived_time,false,0.0,notice if notice_timer>0.0 else "")

func _sweep(previous: PackedVector3Array,current: PackedVector3Array) -> void:
    var hits: int = encounters.sweep(previous,current,player.global_position,player.strike_damage,player.strike_impact(),player.struck_ids,resonance,player.weapon_mode,player.attack_move,player.attack_charge)
    if hits>0:
        player.confirm_weapon_contact()
        audio.cue("hit")

func _pulse(at: Vector3) -> void:
    var hits: int = encounters.pulse(at,player.magic_power)
    feedback.contact(at+Vector3.UP*0.3,"fracture",25.0,0)
    audio.cue("attune")
    if hits>0: _announce("Pulse · %d hit" % hits,1.1)

func _interact() -> void:
    var result: Dictionary = world.interact(player.global_position)
    if String(result.message).is_empty(): return
    if int(result.checkpoint)>=0:
        checkpoint = result.checkpoint
        player.health = player.max_health
        player.stamina = player.max_stamina
        player.magic = player.max_magic
        player.heal_charges = 3
        curse.reset()
        player.stamina_regen = baseline_regen
        resonance.clear()
        _spawn_practice_guards()
    _announce(result.message,2.5)
    audio.cue("attune")

func respawn_at_checkpoint() -> void:
    curse.reset()
    resonance.clear()
    feedback.clear()
    player.stamina_regen = baseline_regen
    player.respawn(world.BELL_REST if checkpoint==1 else world.START)
    player.relic_owned = true
    _spawn_practice_guards()
    _announce("Returned to the lantern",2.0)

func reset_lab() -> void:
    checkpoint = 0
    world.reset_gates()
    lived_time = 0.0
    respawn_at_checkpoint()
    _announce("Ashglass · new exploration",2.0)

func _announce(message: String,duration: float) -> void:
    notice = message
    notice_timer = duration
