extends Node3D
signal contact_feedback(at: Vector3, effect: String, damage: float, stacks: int)
signal victory
signal enemy_defeated(title: String)
const Contact = preload("res://scripts/weapon_contact.gd")
const Duelist = preload("res://scripts/duelist.gd")
var player: CharacterBody3D
var enemies: Array[Node3D] = []
var boss: Node3D
var started: bool = false
var won: bool = false
func start(target: CharacterBody3D, center: Vector3) -> void:
    if started: return
    started = true
    player = target
    _spawn(false,"Ash Vigil",center+Vector3(-3,1.0,0))
    _spawn(false,"Glass Vigil",center+Vector3(3,1.0,-2))
    boss = _spawn(true,"The Hollow Conductor",center+Vector3(0,1.65,-6))
    boss.enabled = false
    boss.remove_from_group("lockable")
func _spawn(is_boss: bool, title: String, where: Vector3) -> Node3D:
    var enemy := Duelist.new()
    enemy.configure(player,is_boss,title,where)
    add_child(enemy)
    enemy.defeated.connect(_defeated)
    enemies.append(enemy)
    return enemy
func _defeated(enemy: Node3D) -> void:
    enemy_defeated.emit(enemy.enemy_name)
    if enemy == boss:
        won = true
        victory.emit()
    elif is_instance_valid(boss):
        var remaining := 0
        for e in enemies:
            if e != boss and e.health > 0.0: remaining += 1
        if remaining == 0:
            boss.enabled = true
            boss.add_to_group("lockable")
func sweep(previous: PackedVector3Array,current: PackedVector3Array,origin: Vector3,damage: float,impact: float,hit_ids: Dictionary, resonance = null, weapon: int = 0, move: int = 0, charge: float = 0.0) -> int:
    var count := 0
    for enemy in enemies:
        if enemy.health<=0.0 or not enemy.enabled or hit_ids.has(enemy.get_instance_id()):
            continue
        if origin.distance_to(enemy.global_position)>4.4:
            continue
        var radius := 0.65 if enemy.boss else 0.40
        var height := 3.2 if enemy.boss else 2.0
        var at := Contact.contact_point(previous,current,enemy.global_position,radius,height)
        if at.is_finite() and Contact.clear_path(get_world_3d(),origin,enemy.global_position):
            hit_ids[enemy.get_instance_id()] = true
            var result: Dictionary = resonance.apply(enemy.get_instance_id(),weapon,move,damage,impact,charge) if resonance != null else {"damage":damage,"impact":impact,"effect":"twin","stacks":0}
            enemy.take_hit(result.damage,result.impact)
            contact_feedback.emit(at,result.effect,result.damage,result.stacks)
            count += 1
    return count

func pulse(origin: Vector3, power: float) -> int:
    var count := 0
    for e in enemies:
        if e.health <= 0.0 or not e.enabled or e.global_position.distance_to(origin) > 4.6:
            continue
        var ray := PhysicsRayQueryParameters3D.create(origin, e.global_position, 1)
        if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
            e.take_hit(power, 22.0)
            count += 1
    return count

func reset() -> void:
    for e in enemies:
        e.remove_from_group("lockable")
        e.queue_free()
    enemies.clear()
    boss = null
    started = false
    won = false
