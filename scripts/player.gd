extends CharacterBody3D
## Qss:in — responsive locomotion; cosmetic motion never drives collision or camera.
signal strike(origin: Vector3, direction: Vector3)
signal reset_requested
signal interact_requested
signal damaged(amount: float)
signal evaded
signal died
signal parried

enum MovementState { NORMAL, QUICKSTEP, GLIDE, BACKSTEP, ROLL }
@export_category("Movement")
@export var walk_speed: float = 4.5
@export var sprint_speed: float = 8.0
@export var acceleration: float = 28.0
@export var deceleration: float = 32.0
@export var rotation_speed: float = 14.0
@export var gravity: float = 18.0
@export var jump_velocity: float = 4.8
@export var air_control: float = 0.4
@export_category("Quickstep")
@export var quickstep_speed: float = 12.0
@export var quickstep_duration: float = 0.18
@export var quickstep_recovery: float = 0.12
@export_category("Glide Dash")
@export var glide_speed: float = 15.0
@export var glide_duration: float = 0.32
@export var glide_recovery: float = 0.25
@export var momentum_retention: float = 0.65
@export_category("Camera")
@export var mouse_sensitivity: float = 0.0025
@export var gamepad_camera_speed: float = 2.6
@export var min_camera_pitch: float = -0.85
@export var max_camera_pitch: float = 0.35
@export_category("Stamina")
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 30.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var visual_root: Node3D = $VisualRoot
@onready var rig: Node3D = $VisualRoot/DancerRig

@export_category("Combat")
@export var max_health: float = 100.0
@export var roll_speed: float = 10.5
@export var roll_duration: float = 0.48
var health: float = 100.0
var heal_charges: int = 3
var heal_timer: float = 0.0
var stagger_timer: float = 0.0
var parry_timer: float = 0.0
var guarding: bool = false
var dead: bool = false
var flow: int = 0
var flow_timer: float = 0.0
var combo: int = 0
var combo_window: float = 0.0
var attack_buffer: float = 0.0
var strike_damage: float = 24.0
var relic_owned: bool = false
var weapon_mode: int = 0
var lock_target: Node3D
var yaw: float = 0.0
var pitch: float = -0.32
var facing_yaw: float = 0.0
var movement_state: MovementState = MovementState.NORMAL
var action_timer: float = 0.0
var action_duration: float = 0.0
var recovery_timer: float = 0.0
var action_direction: Vector3 = Vector3.ZERO
var action_speed: float = 0.0
var queued_action: int = -1
var queue_timer: float = 0.0
var spin_direction: float = 1.0
var spin_elapsed: float = 1.0
var spin_duration: float = 0.42
var keep_facing_timer: float = 0.0
var stamina: float = 100.0
var regen_delay: float = 0.0
var attack_timer: float = 0.0
var attack_hit: bool = false
var suppress_capture_attack: bool = false
const ATTACK_DURATION: float = 0.38

func _ready() -> void:
    yaw = rotation.y
    facing_yaw = yaw
    camera_pivot.rotation.x = pitch
    stamina = max_stamina
    health = max_health
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        return
    if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
        suppress_capture_attack = true
        get_viewport().set_input_as_handled()
        return
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _rotate_camera(event.relative.x * mouse_sensitivity, event.relative.y * mouse_sensitivity)
    if event.is_action_pressed("interact") and not event.is_echo():
        interact_requested.emit()
    if event.is_action_pressed("reset_run") and not event.is_echo():
        reset_requested.emit()

func _rotate_camera(dx: float, dy: float) -> void:
    yaw = wrapf(yaw - dx, -PI, PI)
    pitch = clampf(pitch - dy, min_camera_pitch, max_camera_pitch)
    rotation.y = yaw
    camera_pivot.rotation.x = pitch

func _physics_process(delta: float) -> void:
    if dead:
        return
    stagger_timer = maxf(0.0, stagger_timer - delta)
    parry_timer = maxf(0.0, parry_timer - delta)
    combo_window = maxf(0.0, combo_window - delta)
    attack_buffer = maxf(0.0, attack_buffer - delta)
    flow_timer = maxf(0.0, flow_timer - delta)
    if flow_timer <= 0.0:
        flow = 0
    if Input.is_action_just_pressed("weapon_swap") and relic_owned and attack_timer <= 0.0:
        weapon_mode = 1 - weapon_mode
    if Input.is_action_just_pressed("lock_on"):
        _toggle_lock()
    if is_instance_valid(lock_target):
        if not lock_target.is_in_group("lockable") or global_position.distance_to(lock_target.global_position) > 24.0:
            lock_target = null
        else:
            var offset := lock_target.global_position - global_position
            yaw = lerp_angle(yaw, atan2(-offset.x, -offset.z), 1.0 - exp(-10.0 * delta))
            rotation.y = yaw
    if heal_timer > 0.0:
        heal_timer = maxf(0.0, heal_timer - delta)
        if heal_timer <= 0.0:
            health = minf(max_health, health + 55.0)
    if Input.is_action_just_pressed("heal") and heal_charges > 0 and heal_timer <= 0.0 and movement_state == MovementState.NORMAL and attack_timer <= 0.0 and stagger_timer <= 0.0:
        heal_charges -= 1
        heal_timer = 0.85
    guarding = Input.is_action_pressed("guard") and movement_state == MovementState.NORMAL and attack_timer <= 0.0 and heal_timer <= 0.0 and stagger_timer <= 0.0
    if Input.is_action_just_pressed("guard") and guarding:
        parry_timer = 0.13
    recovery_timer = maxf(recovery_timer - delta, 0.0)
    keep_facing_timer = maxf(keep_facing_timer - delta, 0.0)
    regen_delay = maxf(regen_delay - delta, 0.0)
    queue_timer = maxf(queue_timer - delta, 0.0)
    if queue_timer <= 0.0:
        queued_action = -1
    var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
    if not look.is_zero_approx():
        _rotate_camera(look.x * gamepad_camera_speed * delta, look.y * gamepad_camera_speed * delta)

    var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (global_transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
    var grounded := is_on_floor()
    if not direction.is_zero_approx():
        keep_facing_timer = 0.0
    if Input.is_action_just_pressed("roll"):
        _queue(MovementState.ROLL)
    elif Input.is_action_just_pressed("quickstep"):
        _queue(MovementState.BACKSTEP if direction.is_zero_approx() else MovementState.QUICKSTEP)
    elif Input.is_action_just_pressed("glide_dash"):
        _queue(MovementState.GLIDE)
    if not grounded:
        velocity.y -= gravity * delta
    elif velocity.y < 0.0:
        velocity.y = 0.0

    if movement_state == MovementState.NORMAL and grounded and recovery_timer <= 0.0 and queued_action >= 0 and stagger_timer <= 0.0 and heal_timer <= 0.0 and (attack_timer <= 0.0 or attack_hit):
        var requested := queued_action
        queued_action = -1
        if requested == MovementState.ROLL and _spend(18.0):
            _start_action(MovementState.ROLL, direction, roll_speed, roll_duration)
        elif requested == MovementState.GLIDE and _spend(22.0):
            _start_action(MovementState.GLIDE, direction, glide_speed, glide_duration)
        elif requested == MovementState.QUICKSTEP and _spend(12.0):
            _start_action(MovementState.QUICKSTEP, direction, quickstep_speed, quickstep_duration)
        elif requested == MovementState.BACKSTEP and _spend(10.0):
            _start_action(MovementState.BACKSTEP, -_forward(), quickstep_speed * 0.75, quickstep_duration)
    if movement_state == MovementState.NORMAL:
        if grounded and Input.is_action_just_pressed("jump"):
            velocity.y = jump_velocity
        _normal_move(direction, input_vector.length(), grounded, delta)
        if Input.is_action_just_pressed("attack") and not suppress_capture_attack:
            attack_buffer = 0.24
        if attack_buffer > 0.0 and grounded and attack_timer <= 0.0 and recovery_timer <= 0.0 and heal_timer <= 0.0 and stagger_timer <= 0.0 and not guarding and _spend(10.0 if weapon_mode == 1 else 14.0):
            combo = (combo + 1) % 3 if combo_window > 0.0 else 0
            strike_damage = ([19.0, 23.0, 29.0][combo] if weapon_mode == 1 else [24.0, 29.0, 36.0][combo]) + float(flow) * (4.0 if weapon_mode == 1 else 2.0)
            attack_buffer = 0.0
            attack_timer = ATTACK_DURATION
            attack_hit = false
    else:
        _action_move(direction, delta)
    suppress_capture_attack = false

    var active_state := movement_state
    var progress := 1.0 - action_timer / maxf(action_duration, 0.001)
    move_and_slide()
    if active_state != MovementState.NORMAL and action_timer <= 0.0:
        recovery_timer = 0.21 if active_state == MovementState.ROLL else (glide_recovery if active_state == MovementState.GLIDE else quickstep_recovery)
        velocity.x *= momentum_retention
        velocity.z *= momentum_retention
        movement_state = MovementState.NORMAL
    if regen_delay <= 0.0 and movement_state == MovementState.NORMAL:
        stamina = minf(stamina + stamina_regen * delta, max_stamina)

    _update_visual(delta, active_state, clampf(progress, 0.0, 1.0))
    if attack_timer > 0.0:
        attack_timer = maxf(0.0, attack_timer - delta)
        if not attack_hit and attack_timer <= ATTACK_DURATION * 0.60:
            attack_hit = true
            combo_window = 0.7
            strike.emit(global_position, _forward())

func _queue(state: MovementState) -> void:
    queued_action = state
    queue_timer = 0.23

func _forward() -> Vector3:
    return Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))

func _spend(cost: float) -> bool:
    if stamina < cost:
        return false
    stamina -= cost
    regen_delay = 0.45
    return true

func _normal_move(direction: Vector3, strength: float, grounded: bool, delta: float) -> void:
    var speed := walk_speed
    if grounded and not direction.is_zero_approx() and Input.is_action_pressed("sprint") and _spend(9.0 * delta):
        speed = sprint_speed
    if attack_timer > 0.0:
        speed *= 0.72
    if guarding:
        speed *= 0.48
    if heal_timer > 0.0 or stagger_timer > 0.0:
        speed *= 0.15
    var target := direction * speed * strength
    var horizontal := Vector3(velocity.x, 0.0, velocity.z)
    var rate := deceleration if direction.is_zero_approx() else acceleration
    if not grounded:
        rate *= air_control
    horizontal = horizontal.move_toward(target, rate * delta)
    velocity.x = horizontal.x
    velocity.z = horizontal.z

func _start_action(state: MovementState, direction: Vector3, speed: float, duration: float) -> void:
    movement_state = state
    action_timer = duration
    action_duration = duration
    action_speed = speed
    action_direction = _forward() if direction.is_zero_approx() else direction.normalized()
    attack_timer = 0.0
    if state == MovementState.BACKSTEP:
        keep_facing_timer = duration + 0.35
    if state == MovementState.GLIDE:
        var side := _forward().cross(action_direction).y
        spin_direction = -1.0 if side < 0.0 else 1.0
        spin_elapsed = 0.0

func _action_move(direction: Vector3, delta: float) -> void:
    if movement_state == MovementState.GLIDE and not direction.is_zero_approx():
        var from_yaw := atan2(-action_direction.x, -action_direction.z)
        var to_yaw := atan2(-direction.x, -direction.z)
        var new_yaw := lerp_angle(from_yaw, to_yaw, minf(delta * 2.5, 0.08))
        action_direction = Vector3(-sin(new_yaw), 0.0, -cos(new_yaw))
    var progress := 1.0 - action_timer / maxf(action_duration, 0.001)
    var speed_factor := lerpf(1.0, 0.76, progress) if movement_state == MovementState.GLIDE else 1.0
    if movement_state == MovementState.ROLL:
        speed_factor = 1.0 - 0.5 * progress
    velocity.x = action_direction.x * action_speed * speed_factor
    velocity.z = action_direction.z * action_speed * speed_factor
    action_timer = maxf(0.0, action_timer - delta)

func _update_visual(delta: float, active_state: MovementState, progress: float) -> void:
    var horizontal := Vector3(velocity.x, 0.0, velocity.z)
    var previous := facing_yaw
    if horizontal.length_squared() > 0.04 and active_state != MovementState.BACKSTEP and keep_facing_timer <= 0.0:
        var target_yaw := atan2(-horizontal.x, -horizontal.z)
        facing_yaw = lerp_angle(facing_yaw, target_yaw, 1.0 - exp(-rotation_speed * delta))
    if is_instance_valid(lock_target) and active_state != MovementState.ROLL:
        var target_offset := lock_target.global_position - global_position
        facing_yaw = lerp_angle(facing_yaw, atan2(-target_offset.x, -target_offset.z), 1.0 - exp(-rotation_speed * delta))
    var spin := 0.0
    if spin_elapsed < spin_duration:
        spin_elapsed = minf(spin_elapsed + delta, spin_duration)
        var t := spin_elapsed / spin_duration
        spin = spin_direction * TAU * smoothstep(0.0, 1.0, t)
    visual_root.rotation.y = facing_yaw - yaw + spin
    var lateral := horizontal.dot(Vector3(cos(facing_yaw), 0.0, -sin(facing_yaw)))
    var turn := angle_difference(previous, facing_yaw) / maxf(delta, 0.001)
    var motion := "normal"
    if active_state == MovementState.QUICKSTEP or active_state == MovementState.BACKSTEP:
        motion = "quickstep"
    elif active_state == MovementState.GLIDE:
        motion = "glide"
    elif active_state == MovementState.ROLL:
        motion = "roll"
    elif guarding:
        motion = "guard"
    var attack_progress := 1.0 - attack_timer / ATTACK_DURATION if attack_timer > 0.0 else -1.0
    rig.pose(delta, horizontal.length(), lateral, turn, motion, progress, is_on_floor(), attack_progress)

func respawn(where: Vector3) -> void:
    global_position = where
    velocity = Vector3.ZERO
    movement_state = MovementState.NORMAL
    action_timer = 0.0
    recovery_timer = 0.0
    queued_action = -1
    queue_timer = 0.0
    attack_timer = 0.0
    spin_elapsed = spin_duration
    keep_facing_timer = 0.0
    stamina = max_stamina
    health = max_health
    heal_charges = 3
    dead = false
    heal_timer = 0.0
    stagger_timer = 0.0
    attack_buffer = 0.0
    parry_timer = 0.0
    guarding = false
    flow = 0
    flow_timer = 0.0
    combo_window = 0.0
    lock_target = null
    regen_delay = 0.0
    yaw = 0.0
    rotation.y = 0.0
    facing_yaw = 0.0
    visual_root.rotation.y = 0.0

func invulnerable() -> bool:
    var t := action_duration - action_timer
    match movement_state:
        MovementState.ROLL: return t >= 0.06 and t <= 0.34
        MovementState.QUICKSTEP: return t >= 0.035 and t <= 0.13
        MovementState.BACKSTEP: return t >= 0.04 and t <= 0.11
        MovementState.GLIDE: return t >= 0.07 and t <= 0.16
    return false

func receive_hit(amount: float, source: Vector3) -> String:
    if dead:
        return "dead"
    if invulnerable():
        flow = mini(5, flow + 1)
        flow_timer = 5.0
        evaded.emit()
        return "evade"
    var toward := source - global_position
    toward.y = 0.0
    if guarding and _forward().dot(toward.normalized()) > 0.25:
        if parry_timer > 0.0:
            parry_timer = 0.0
            flow = mini(5, flow + 2)
            flow_timer = 5.0
            parried.emit()
            return "parry"
        if _spend(amount * 0.65):
            amount *= 0.25
        else:
            stagger_timer = 0.65
    health = maxf(0.0, health - amount)
    flow = 0
    heal_timer = 0.0
    attack_timer = 0.0
    stagger_timer = maxf(stagger_timer, 0.22)
    damaged.emit(amount)
    if health <= 0.0:
        dead = true
        died.emit()
    return "hit"

func _toggle_lock() -> void:
    if is_instance_valid(lock_target):
        lock_target = null
        return
    var best: float = 18.0
    for target in get_tree().get_nodes_in_group("lockable"):
        var dist: float = global_position.distance_to(target.global_position)
        if dist < best:
            best = dist
            lock_target = target

func motion_name() -> String:
    if dead: return "FALLEN"
    if heal_timer > 0.0: return "MENDING"
    if movement_state == MovementState.ROLL: return "ROLL"
    if guarding: return "GUARD"
    if movement_state == MovementState.QUICKSTEP:
        return "QUICKSTEP"
    if movement_state == MovementState.GLIDE:
        return "PIROUETTE GLIDE"
    if movement_state == MovementState.BACKSTEP:
        return "BACKSTEP"
    if attack_timer > 0.0:
        return "CUT"
    if not is_on_floor():
        return "AIR"
    if Vector2(velocity.x, velocity.z).length() > walk_speed + 0.3:
        return "SPRINT"
    if Vector2(velocity.x, velocity.z).length() > 0.2:
        return "FLOW"
    return "STILL"
