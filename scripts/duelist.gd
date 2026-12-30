extends CharacterBody3D
## Deterministic encounter AI: tells, committed strike, recovery, stagger.
signal defeated(enemy)
signal attack_resolved(result: String)
enum State { IDLE, CHASE, TELL, STRIKE, RECOVER, STAGGER, DEAD, INVESTIGATE }
const Balance = preload("res://scripts/balance.gd")
var balance := Balance.new(30.0, 2.8)
var last_known := Vector3.ZERO
var memory_time: float = 0.0
var state: State = State.IDLE
var player: CharacterBody3D
var boss: bool = false
var enemy_name: String = "Vigil"
var health: float = 65.0
var max_health: float = 65.0
var timer: float = 0.0
var attack_index: int = 0
var pattern: int = 0
var heading := Vector3.FORWARD
var home := Vector3.ZERO
var visual: Node3D
var weapon: Node3D
var warning: MeshInstance3D
var label3d: Label3D
var recoil := 0.0
var armor: StandardMaterial3D
var warning_mat: StandardMaterial3D
var phase_two: bool = false
var enabled: bool = true
var resolved: bool = false

func configure(target: CharacterBody3D, is_boss: bool, title: String, where: Vector3) -> void:
    player = target
    boss = is_boss
    enemy_name = title
    position = where
    home = where
    max_health = 320.0 if boss else 72.0
    health = max_health
    balance = Balance.new(75.0 if boss else 30.0, 3.2 if boss else 2.8)
    last_known = where

func _ready() -> void:
    collision_layer = 4
    collision_mask = 1 | 2
    floor_snap_length = 0.25
    var radius := 0.65 if boss else 0.40
    var height := 3.2 if boss else 2.0
    var shape := CapsuleShape3D.new()
    shape.radius = radius
    shape.height = height
    var col := CollisionShape3D.new()
    col.shape = shape
    add_child(col)
    add_to_group("lockable")
    visual = Node3D.new()
    add_child(visual)
    armor = _mat(Color(0.52,0.28,0.30) if boss else Color(0.46,0.42,0.32))
    var trim := _mat(Color(0.98,0.67,0.36))
    var dark := _mat(Color(0.19,0.22,0.28))
    var scale_factor := height/2.0
    _box(visual,Vector3(0.82,0.75,0.45)*scale_factor,Vector3(0,0.21,0)*scale_factor,armor)
    _box(visual,Vector3(0.40,0.37,0.38)*scale_factor,Vector3(0,0.83,0)*scale_factor,trim)
    _box(visual,Vector3(0.62,0.10,0.42)*scale_factor,Vector3(0,0.81,-0.05)*scale_factor,dark)
    for side in [-1.0,1.0]:
        _box(visual,Vector3(0.29,0.36,0.49)*scale_factor,Vector3(side*0.52,0.45,0)*scale_factor,trim)
        _box(visual,Vector3(0.22,0.62,0.24)*scale_factor,Vector3(side*0.24,-0.55,0)*scale_factor,dark)
        _box(visual,Vector3(0.22,0.65,0.25)*scale_factor,Vector3(side*0.56,0,0)*scale_factor,armor)
    weapon = Node3D.new()
    visual.add_child(weapon)
    weapon.position = Vector3(0.66,0.16,0)*scale_factor
    _box(weapon,Vector3(0.12,1.45,0.12)*scale_factor,Vector3(0,-0.55,0)*scale_factor,trim)
    _box(weapon,Vector3(0.60,0.16,0.20)*scale_factor,Vector3(0,-1.12,0)*scale_factor,armor)
    warning = MeshInstance3D.new()
    var disk := CylinderMesh.new()
    disk.top_radius = 1.0
    disk.bottom_radius = 1.0
    disk.height = 0.02
    disk.radial_segments = 48
    warning.mesh = disk
    warning_mat = _mat(Color(0.95,0.34,0.14))
    warning_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    warning_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    warning_mat.albedo_color.a = 0.38
    warning.material_override = warning_mat
    add_child(warning)
    warning.position.y = -height/2.0+0.035
    warning.hide()
    label3d = Label3D.new()
    label3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label3d.font_size = 34
    label3d.pixel_size = 0.006
    label3d.position.y = height*0.75
    add_child(label3d)
    label3d.hide()

func _physics_process(delta: float) -> void:
    if state == State.DEAD or not enabled or not is_instance_valid(player): return
    if not is_on_floor(): velocity.y -= 18.0 * delta
    elif velocity.y < 0: velocity.y = 0
    var offset := player.global_position-global_position
    offset.y = 0
    var distance := offset.length()
    var direction := offset.normalized()
    timer = maxf(0.0,timer-delta)
    balance.tick(delta)
    memory_time = maxf(0.0, memory_time - delta)
    var sense := perceive()
    if not sense.is_empty():
        last_known = player.noise_origin if sense == "sound" else player.global_position
        memory_time = 3.0
    velocity.x = 0
    velocity.z = 0
    phase_two = boss and health <= max_health*0.5
    match state:
        State.IDLE:
            if sense == "sound":
                state = State.INVESTIGATE
            elif not sense.is_empty():
                state = State.CHASE
        State.INVESTIGATE, State.CHASE:
            if distance > 29.0 or memory_time <= 0.0:
                state = State.IDLE
            elif (sense == "sight" or sense == "resonance") and distance < (4.0 if boss else 2.3):
                _begin_tell(direction)
            else:
                var trace := last_known - global_position
                trace.y = 0.0
                if trace.length() < 0.65:
                    state = State.INVESTIGATE
                else:
                    heading = trace.normalized()
                    var speed := (3.8 if phase_two else (2.7 if boss else 3.1)) if state == State.CHASE else 2.2
                    velocity.x = heading.x * speed
                    velocity.z = heading.z * speed
                if sense == "sight" or sense == "resonance":
                    state = State.CHASE
        State.TELL:
            if timer <= 0.0:
                state = State.STRIKE
                timer = 0.17
                warning.hide()
                resolved = false
        State.STRIKE:
            if pattern == 1:
                velocity.x = heading.x * (8.5 if boss else 6.0)
                velocity.z = heading.z * (8.5 if boss else 6.0)
            if not resolved:
                resolved = true
                _resolve_attack()
            if timer <= 0.0:
                state = State.RECOVER
                timer = (0.65 if phase_two else 0.95) if boss else 0.65
        State.RECOVER, State.STAGGER:
            if timer <= 0.0:
                state = State.CHASE if memory_time > 0.0 else State.IDLE
    if heading.length_squared()>0.01:
        rotation.y = atan2(-heading.x,-heading.z)
    weapon.rotation.x = lerpf(weapon.rotation.x,-1.6 if state == State.TELL else (1.2 if state == State.STRIKE else -0.15), minf(delta*14.0,1.0))
    visual.position.y = sin(Time.get_ticks_msec()*0.008)*0.035 if state == State.CHASE else 0.0
    visual.rotation.z = lerpf(visual.rotation.z, 0.18 if state == State.STAGGER else 0.0, minf(delta*14.0,1.0))
    recoil = move_toward(recoil,0.0,delta*4.5)
    visual.rotation.x = -sin(recoil*PI*0.5)*0.18
    move_and_slide()

func perceive() -> String:
    if not enabled or not is_instance_valid(player) or player.dead:
        return ""
    var offset := player.global_position - global_position
    var height := absf(offset.y)
    offset.y = 0.0
    var distance := offset.length()
    # The Conductor senses resonance independently of sight and noise.
    if boss and distance <= 24.0 and height < 4.0:
        return "resonance"
    # Directional sight and wall occlusion; no hidden omniscient tracking.
    if height < 2.8 and distance <= 12.0 and (distance < 1.2 or heading.dot(offset.normalized()) > 0.43):
        var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP*0.4, player.global_position + Vector3.UP*0.3, 1)
        if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
            return "sight"
    if player.can_be_heard_at(global_position):
        return "sound"
    return ""

func _begin_tell(direction: Vector3) -> void:
    state = State.TELL
    heading = direction
    pattern = attack_index % (3 if boss else 2)
    attack_index += 1
    timer = (0.48 if phase_two else 0.78) if boss else 0.58
    warning.scale = Vector3(_reach(),1,_reach())
    warning.show()

func _reach() -> float:
    return [3.8,5.0,5.4][pattern] if boss else [2.4,3.3,3.4][pattern]

func _resolve_attack() -> void:
    var offset := player.global_position-global_position
    var height := absf(offset.y)
    offset.y = 0.0
    if height > 2.0 or offset.length()>_reach() or (pattern != 2 and heading.dot(offset.normalized())<0.20): return
    var ray := PhysicsRayQueryParameters3D.create(global_position,player.global_position,1)
    if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): return
    var result: String = player.receive_hit((35.0 if phase_two else 27.0) if boss else 17.0,global_position)
    attack_resolved.emit(result)
    if result == "parry":
        balance.reset()
        state = State.STAGGER
        timer = 1.2

func take_hit(amount: float, force: float = -1.0) -> bool:
    if state == State.DEAD: return false
    health = maxf(0.0,health-amount)
    recoil = 1.0
    if health <= 0.0:
        state = State.DEAD
        remove_from_group("lockable")
        collision_layer = 0
        collision_mask = 0
        warning.hide()
        label3d.hide()
        visual.rotation.z = PI*0.5
        defeated.emit(self)
    else:
        last_known = player.global_position if is_instance_valid(player) else global_position
        memory_time = 3.0
        var broke := balance.impact(force if force >= 0.0 else amount * 0.65)
        if broke:
            state = State.STAGGER
            timer = 0.58 if boss else 0.48
            warning.hide()
        elif state == State.IDLE or state == State.INVESTIGATE:
            state = State.CHASE
    return true

func _mat(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.65
    return m
func _box(parent: Node3D, size: Vector3, where: Vector3, mat: Material) -> void:
    var m := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    m.mesh = mesh
    m.material_override = mat
    parent.add_child(m)
    m.position = where
