extends Node3D
signal victory
signal enemy_defeated(title: String)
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
func strike(origin: Vector3, direction: Vector3, damage: float) -> bool:
    var best: Node3D
    var dist := 3.2
    for e in enemies:
        if e.health <= 0.0 or not e.enabled: continue
        var offset: Vector3 = e.global_position-origin
        if absf(offset.y)>2.0: continue
        offset.y = 0.0
        if offset.length()<dist and (offset.length()<0.4 or direction.dot(offset.normalized())>0.38):
            var ray := PhysicsRayQueryParameters3D.create(origin,e.global_position,1)
            if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
            best = e
            dist = offset.length()
    return best.take_hit(damage, player.strike_impact()) if is_instance_valid(best) else false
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
