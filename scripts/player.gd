extends CharacterBody3D
## Qss:in — responsive locomotion; cosmetic motion never drives collision or camera.
signal strike(origin: Vector3, direction: Vector3)
signal weapon_sweep(previous: PackedVector3Array, current: PackedVector3Array)
signal reset_requested
signal interact_requested
signal damaged(amount: float)
signal evaded
signal died
signal parried
signal noise_emitted(cue: String)
signal magic_cast(origin: Vector3)
signal movement_fx(kind: String, origin: Vector3, direction: Vector3, intensity: float)
signal weapon_changed(weapon: int)

enum MovementState { NORMAL, ROLL }
@export_category("Movement")
@export var walk_speed: float = 4.5
@export var sprint_speed: float = 8.0
@export var acceleration: float = 31.0
@export var deceleration: float = 38.0
@export var rotation_speed: float = 14.0
@export var gravity: float = 18.0
@export var jump_velocity: float = 4.8
@export var air_control: float = 0.4
@export_category("Camera")
@export var mouse_sensitivity: float = 0.0025
@export var gamepad_camera_speed: float = 2.6
@export var min_camera_pitch: float = -0.85
@export var max_camera_pitch: float = 0.35
@export var camera_distance: float = 4.9
@export var combat_camera_distance: float = 5.6
@export_category("Stamina")
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 30.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var visual_root: Node3D = $VisualRoot
@onready var rig: Node3D = $VisualRoot/DancerRig

@export_category("Combat")
@export var max_health: float = 100.0
@export var roll_distance: float = 3.35
@export var roll_duration: float = 0.58
@export var jump_buffer_window: float = 0.16
@export var coyote_window: float = 0.085
const Balance = preload("res://scripts/balance.gd")
var balance := Balance.new(36.0, 2.6)
var noise_radius: float = 0.0
var noise_origin := Vector3.ZERO
var noise_time: float = 0.0
var step_timer: float = 0.0
var health: float = 100.0
var max_magic: float = 60.0
var magic: float = 60.0
var magic_cooldown: float = 0.0
var magic_power: float = 26.0
var technique_bonus: float = 0.0
var menu_open: bool = false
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
var pitch: float = -0.27
var facing_yaw: float = 0.0
var movement_state: MovementState = MovementState.NORMAL
var action_timer: float = 0.0
var action_duration: float = 0.0
var recovery_timer: float = 0.0
var action_direction: Vector3 = Vector3.ZERO
var action_distance: float = 0.0
var roll_start_facing: float = 0.0
var roll_facing: float = 0.0
var queued_direction := Vector3.ZERO
var queued_action: int = -1
var queue_timer: float = 0.0
var stamina: float = 100.0
var regen_delay: float = 0.0
var attack_timer: float = 0.0
var attack_hit: bool = false
var suppress_capture_attack: bool = false
const Weapons = preload("res://scripts/weapon_moves.gd")
const Motion = preload("res://scripts/motion_profile.gd")
var attack_duration: float = 0.0
var attack_move: int = Weapons.Move.LIGHT_1
var attack_facing: float = 0.0
var attack_start_facing: float = 0.0
var attack_data: Array = []
var buffered_heavy: bool = false
var air_attack_used: bool = false
var roll_counter_timer: float = 0.0
var previous_edges := PackedVector3Array()
var struck_ids: Dictionary = {}
var idle_time: float = 0.0
var idle_index: int = 0
var idle_gesture_time: float = -1.0
var last_visual_speed: float = 0.0
var landing_time: float = 0.0
var jump_buffer: float = 0.0
var coyote: float = 0.0
var jump_used: bool = false
var real_motion := Vector3.ZERO
var sprinting: bool = false
var heavy_charging: bool = false
var heavy_charge_time: float = 0.0
var queued_charge: float = 0.0
var attack_charge: float = 0.0
var impact_pause: float = 0.0
var hit_flash: float = 0.0
var confirmed_attack: bool = false
var cadence: int = 0
var cadence_timer: float = 0.0
var landing_strength: float = 0.0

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
    if absf(dx)+absf(dy)>0.001:
        idle_time = 0.0
        idle_gesture_time = -1.0
    if is_instance_valid(lock_target):
        return
    yaw = wrapf(yaw - dx, -PI, PI)
    pitch = clampf(pitch - dy, min_camera_pitch, max_camera_pitch)
    rotation.y = yaw
    camera_pivot.rotation.x = pitch

func _physics_process(delta: float) -> void:
    if dead or menu_open:
        return
    magic_cooldown = maxf(0.0, magic_cooldown - delta)
    impact_pause = maxf(0.0,impact_pause-delta)
    hit_flash = maxf(0.0,hit_flash-delta*5.0)
    cadence_timer = maxf(0.0,cadence_timer-delta)
    if cadence_timer<=0.0:
        cadence = 0
    jump_buffer = maxf(0.0,jump_buffer-delta)
    if Input.is_action_just_pressed("cast_magic"):
        cast_magic()
    balance.tick(delta)
    noise_time = maxf(0.0, noise_time - delta)
    if noise_time <= 0.0:
        noise_radius = 0.0
    stagger_timer = maxf(0.0, stagger_timer - delta)
    parry_timer = maxf(0.0, parry_timer - delta)
    combo_window = maxf(0.0, combo_window - delta)
    attack_buffer = maxf(0.0, attack_buffer - delta)
    flow_timer = maxf(0.0, flow_timer - delta)
    if flow_timer <= 0.0:
        flow = 0
    if Input.is_action_just_pressed("weapon_swap") and attack_timer <= 0.0 and movement_state==MovementState.NORMAL and recovery_timer<=0.0 and heal_timer<=0.0 and stagger_timer<=0.0 and not heavy_charging:
        weapon_mode = 1 - weapon_mode
        combo_window = 0.0
        attack_buffer = 0.0
        rig.equip_weapon(weapon_mode)
        cadence = 0
        cadence_timer = 0.0
        queued_charge = 0.0
        weapon_changed.emit(weapon_mode)
        idle_time = 0.0
        idle_gesture_time = -1.0
    if Input.is_action_just_pressed("lock_on"):
        _toggle_lock()
    if is_instance_valid(lock_target):
        if not lock_target.is_in_group("lockable") or global_position.distance_to(lock_target.global_position) > 24.0:
            lock_target = null
        else:
            var offset := lock_target.global_position - global_position
            yaw = lerp_angle(yaw, atan2(-offset.x, -offset.z), 1.0 - exp(-10.0 * delta))
            rotation.y = yaw
            var planar_distance := maxf(Vector2(offset.x,offset.z).length(),1.0)
            var aim_pitch := clampf(-0.25 + atan2(offset.y,planar_distance)*0.36,-0.65,0.12)
            pitch = lerpf(pitch,aim_pitch,1.0-exp(-6.0*delta))
            camera_pivot.rotation.x = pitch
    var desired_distance := combat_camera_distance if is_instance_valid(lock_target) else camera_distance
    camera_arm.spring_length = lerpf(camera_arm.spring_length,desired_distance,1.0-exp(-5.0*delta))
    if heal_timer > 0.0:
        heal_timer = maxf(0.0, heal_timer - delta)
        if heal_timer <= 0.0:
            health = minf(max_health, health + 55.0)
    if Input.is_action_just_pressed("heal") and heal_charges > 0 and heal_timer <= 0.0 and movement_state == MovementState.NORMAL and attack_timer <= 0.0 and stagger_timer <= 0.0:
        heal_charges -= 1
        heal_timer = 0.85
    guarding = Input.is_action_pressed("guard") and movement_state == MovementState.NORMAL and attack_timer <= 0.0 and heal_timer <= 0.0 and stagger_timer <= 0.0 and not heavy_charging
    if Input.is_action_just_pressed("guard") and guarding:
        parry_timer = 0.13
    recovery_timer = maxf(recovery_timer - delta, 0.0)
    roll_counter_timer = maxf(0.0,roll_counter_timer-delta)
    landing_time = maxf(0.0,landing_time-delta)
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
    if grounded and velocity.y<=0.0:
        air_attack_used = false
        jump_used = false
        coyote = coyote_window
    else:
        coyote = maxf(0.0,coyote-delta)
    if Input.is_action_just_pressed("jump"):
        jump_buffer = jump_buffer_window
    if Input.is_action_just_pressed("roll"):
        _queue(MovementState.ROLL,direction)
        _cancel_charge()
    if Input.is_action_just_pressed("attack") and not suppress_capture_attack:
        _cancel_charge()
        attack_buffer = 0.37
        buffered_heavy = false
        queued_charge = 0.0
    if Input.is_action_just_pressed("heavy_attack"):
        if grounded and movement_state==MovementState.NORMAL and attack_timer<=0.0 and heal_timer<=0.0 and stagger_timer<=0.0 and recovery_timer<=0.0 and not guarding:
            heavy_charging = true
            heavy_charge_time = 0.0
            attack_buffer = 0.0
        else:
            attack_buffer = 0.37
            buffered_heavy = true
            queued_charge = 0.0
    if heavy_charging:
        if stagger_timer>0.0 or heal_timer>0.0 or movement_state!=MovementState.NORMAL or not grounded or jump_buffer>0.0:
            _cancel_charge()
        else:
            heavy_charge_time = minf(0.85,heavy_charge_time+delta)
            if not Input.is_action_pressed("heavy_attack") or heavy_charge_time>=0.85:
                queued_charge = smoothstep(0.16,0.82,heavy_charge_time)
                heavy_charging = false
                attack_buffer = 0.37
                buffered_heavy = true
    if not grounded:
        velocity.y -= gravity * delta
    elif velocity.y < 0.0:
        velocity.y = 0.0

    var can_cancel := attack_timer<=0.0 or (_attack_progress()>=float(attack_data[2])+0.07 if not attack_data.is_empty() else false)
    if movement_state==MovementState.NORMAL and grounded and recovery_timer<=0.0 and queued_action>=0 and stagger_timer<=0.0 and heal_timer<=0.0 and can_cancel:
        queued_action = -1
        if _spend(18.0):
            _start_action(MovementState.ROLL,queued_direction if not queued_direction.is_zero_approx() else direction,roll_distance,roll_duration)
    if movement_state == MovementState.NORMAL:
        if (grounded or coyote>0.0) and not jump_used and jump_buffer>0.0 and attack_timer<=0.0 and not guarding and heal_timer<=0.0 and stagger_timer<=0.0 and recovery_timer<=0.0:
            velocity.y = jump_velocity
            jump_buffer = 0.0
            coyote = 0.0
            jump_used = true
            movement_fx.emit("jump",global_position-Vector3.UP*0.90,_forward(),0.55)
            _emit_noise(3.0,"step")
        var airborne := not grounded or velocity.y>0.1
        if attack_buffer>0.0 and attack_timer<=0.0 and recovery_timer<=0.0 and heal_timer<=0.0 and stagger_timer<=0.0 and not guarding and not heavy_charging and (not airborne or not air_attack_used):
            var move := Weapons.Move.LIGHT_1
            if airborne:
                move = Weapons.Move.JUMPING
            elif buffered_heavy:
                move = Weapons.Move.HEAVY
            elif roll_counter_timer>0.0:
                move = Weapons.Move.ROLLING
            elif Input.is_action_pressed("sprint") and not direction.is_zero_approx() and Vector2(velocity.x,velocity.z).length()>walk_speed+0.3:
                move = Weapons.Move.RUNNING
            elif combo_window>0.0:
                move = (combo+1)%3
            if _begin_attack(move,direction,queued_charge if move==Weapons.Move.HEAVY else 0.0):
                if airborne: air_attack_used = true
                attack_buffer = 0.0
                queued_charge = 0.0
                roll_counter_timer = 0.0
        _normal_move(direction,input_vector.length(),grounded,delta)
    else:
        _action_move(direction,delta)
    suppress_capture_attack = false

    var active_state := movement_state
    var progress := 1.0 - action_timer / maxf(action_duration, 0.001)
    var old_position := global_position
    var falling_speed := maxf(-velocity.y,0.0)
    move_and_slide()
    real_motion = (global_position-old_position)/maxf(delta,0.001)
    if not grounded and is_on_floor():
        _emit_noise(5.5,"landing")
        landing_strength = clampf(falling_speed/7.0,0.25,1.0)
        landing_time = 0.30
        movement_fx.emit("land",global_position-Vector3.UP*0.91,_forward(),landing_strength)
    if active_state==MovementState.ROLL and action_timer<=0.0:
        recovery_timer = 0.10
        roll_counter_timer = 0.54
        velocity.x *= 0.70
        velocity.z *= 0.70
        movement_fx.emit("roll_end",global_position-Vector3.UP*0.91,action_direction,0.65)
        movement_state = MovementState.NORMAL
    if regen_delay<=0.0 and movement_state==MovementState.NORMAL and attack_timer<=0.0:
        stamina = minf(stamina+stamina_regen*delta,max_stamina)

    _update_idle(delta,input_vector.length())
    var before := _attack_progress()
    if attack_timer>0.0 and impact_pause<=0.0:
        attack_timer = maxf(0.0,attack_timer-delta)
    var after := 1.0-attack_timer/maxf(attack_duration,0.001) if before>=0.0 else -1.0
    _update_visual(delta,active_state,clampf(progress,0.0,1.0),after)
    _update_footsteps(delta)
    var current_edges: PackedVector3Array = rig.cutting_edges()
    var active := before>=0.0 and not attack_data.is_empty() and after>=float(attack_data[1]) and before<=float(attack_data[2])
    if active:
        if not attack_hit:
            attack_hit = true
            _emit_noise(6.5,"swing")
            strike.emit(global_position,_forward())
        if previous_edges.size()==current_edges.size():
            weapon_sweep.emit(previous_edges,current_edges)
        if dead or stagger_timer>0.0:
            active = false
    rig.update_trail(delta,active,current_edges)
    previous_edges = current_edges
    if before>=0.0 and attack_timer<=0.0:
        combo_window = 0.70 if attack_move<=Weapons.Move.LIGHT_3 else 0.0
        if not confirmed_attack and weapon_mode==Weapons.Weapon.TWINBLADE:
            cadence = 0
            cadence_timer = 0.0
        attack_charge = 0.0

func _attack_progress() -> float:
    return 1.0-attack_timer/maxf(attack_duration,0.001) if attack_timer>0.0 else -1.0

func _begin_attack(move: int, direction: Vector3, charge: float = 0.0) -> bool:
    if dead or menu_open or attack_timer>0.0 or stagger_timer>0.0 or heal_timer>0.0 or movement_state!=MovementState.NORMAL or guarding or recovery_timer>0.0:
        return false
    var data := Weapons.profile(weapon_mode,move)
    attack_charge = clampf(charge,0.0,1.0) if move==Weapons.Move.HEAVY else 0.0
    var cost := float(data[3])*(1.0+attack_charge*0.25)
    if stamina<float(data[3]):
        attack_charge = 0.0
        return false
    if stamina<cost:
        attack_charge = clampf((stamina/float(data[3])-1.0)/0.25,0.0,attack_charge)
        cost = float(data[3])*(1.0+attack_charge*0.25)
    if not _spend(cost):
        return false
    attack_move = move
    attack_data = data
    combo = move if move<=Weapons.Move.LIGHT_3 else 0
    var rhythm := 1.0+0.07*float(cadence) if weapon_mode==Weapons.Weapon.TWINBLADE and move<=Weapons.Move.LIGHT_3 else 1.0
    strike_damage = float(data[4])*rhythm*(1.0+0.35*attack_charge)+float(flow)*(2.0 if weapon_mode==0 else 2.5)+technique_bonus
    confirmed_attack = false
    impact_pause = 0.0
    attack_duration = data[0]
    attack_timer = attack_duration
    attack_hit = false
    struck_ids.clear()
    combo_window = 0.0
    attack_start_facing = facing_yaw
    attack_facing = facing_yaw
    if is_instance_valid(lock_target):
        var offset := lock_target.global_position-global_position
        attack_facing = atan2(-offset.x,-offset.z)
    elif not direction.is_zero_approx():
        attack_facing = atan2(-direction.x,-direction.z)
    previous_edges = rig.cutting_edges()
    rig.clear_trail()
    idle_time = 0.0
    idle_gesture_time = -1.0
    return true

func _update_idle(delta: float, input_strength: float) -> void:
    var busy := heavy_charging or input_strength>0.05 or Vector2(velocity.x,velocity.z).length()>0.12 or not is_on_floor() or attack_timer>0.0 or attack_buffer>0.0 or movement_state!=MovementState.NORMAL or guarding or heal_timer>0.0 or stagger_timer>0.0 or is_instance_valid(lock_target)
    if busy:
        idle_time = 0.0
        idle_gesture_time = -1.0
        return
    if idle_gesture_time>=0.0:
        idle_gesture_time += delta
        if idle_gesture_time>=3.2:
            idle_gesture_time = -1.0
            idle_index = (idle_index+1)%3
            idle_time = 0.0
    else:
        idle_time += delta
        if idle_time>=15.0:
            idle_gesture_time = 0.0

func _queue(state: MovementState, direction: Vector3 = Vector3.ZERO) -> void:
    queued_action = state
    queued_direction = direction
    queue_timer = 0.29

func _cancel_charge() -> void:
    heavy_charging = false
    heavy_charge_time = 0.0
    queued_charge = 0.0

func confirm_weapon_contact() -> void:
    # Contact emphasis is local to this attack; world physics/time never stop.
    if confirmed_attack:
        return
    confirmed_attack = true
    impact_pause = 0.058 if attack_move==Weapons.Move.HEAVY else (0.045 if weapon_mode==Weapons.Weapon.SCYTHE else 0.032)
    hit_flash = 1.0
    if weapon_mode==Weapons.Weapon.TWINBLADE and attack_move<=Weapons.Move.LIGHT_3:
        cadence = mini(cadence+1,3)
        cadence_timer = 2.35
        if cadence==3 and attack_move==Weapons.Move.LIGHT_3:
            stamina = minf(max_stamina,stamina+5.0)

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
    var horizontal := Vector3(velocity.x,0,velocity.z)
    sprinting = false
    if Input.is_action_pressed("quiet_walk"):
        speed *= 0.37
    elif grounded and attack_timer<=0.0 and not heavy_charging and not guarding and heal_timer<=0.0 and stagger_timer<=0.0 and not direction.is_zero_approx() and Input.is_action_pressed("sprint") and _spend(9.0*delta):
        speed = sprint_speed
        sprinting = true
    if is_instance_valid(lock_target) and not sprinting:
        var backward := maxf(0.0,-direction.dot(_forward()))
        speed *= lerpf(0.93,0.73,backward)
    if attack_timer>0.0:
        speed *= 0.20
    if heavy_charging:
        speed *= 0.30
    if guarding:
        speed *= 0.48
    if heal_timer>0.0 or stagger_timer>0.0:
        speed *= 0.15
    var target := direction*speed*strength
    if attack_timer>0.0:
        var p := _attack_progress()
        var drive := smoothstep(float(attack_data[1])-0.10,float(attack_data[1])+0.04,p)*(1.0-smoothstep(float(attack_data[2])-0.06,float(attack_data[2])+0.12,p))
        target = _forward()*float(attack_data[6])*drive if grounded else direction*speed*strength
        if impact_pause>0.0 and grounded:
            target *= 0.15
    var rate := deceleration if target.length_squared()<0.01 else acceleration
    if sprinting:
        rate *= 0.82
    # Brake first on a strong reversal, then accelerate in the new direction.
    if target.length_squared()>0.01 and horizontal.length_squared()>0.25 and target.normalized().dot(horizontal.normalized())< -0.30:
        horizontal = horizontal.move_toward(Vector3.ZERO,rate*1.35*delta)
    else:
        if not grounded:
            rate *= air_control
        horizontal = horizontal.move_toward(target,rate*delta)
    velocity.x = horizontal.x
    velocity.z = horizontal.z

func _start_action(state: MovementState, direction: Vector3, distance: float, duration: float) -> void:
    movement_state = state
    _emit_noise(9.0,"movement")
    action_timer = duration
    action_duration = duration
    action_distance = distance
    action_direction = _forward() if direction.is_zero_approx() else direction.normalized()
    roll_start_facing = facing_yaw
    roll_facing = atan2(-action_direction.x,-action_direction.z)
    attack_timer = 0.0
    attack_charge = 0.0
    impact_pause = 0.0
    combo_window = 0.0
    attack_buffer = 0.0
    heavy_charging = false
    jump_buffer = 0.0
    sprinting = false
    rig.clear_trail()
    movement_fx.emit("roll_start",global_position-Vector3.UP*0.91,action_direction,0.85)

func _action_move(_direction: Vector3, delta: float) -> void:
    var elapsed := action_duration-action_timer
    var speed := Motion.roll_speed(action_distance,action_duration,elapsed,delta)
    velocity.x = action_direction.x*speed
    velocity.z = action_direction.z*speed
    action_timer = maxf(0.0,action_timer-delta)

func _update_visual(delta: float, active_state: MovementState, progress: float, attack_progress: float) -> void:
    var horizontal := Vector3(real_motion.x,0,real_motion.z)
    var previous := facing_yaw
    if active_state==MovementState.ROLL:
        facing_yaw = lerp_angle(roll_start_facing,roll_facing,smoothstep(0.0,0.20,progress))
    elif attack_progress>=0.0:
        var aim := smoothstep(0.0,maxf(0.03,float(attack_data[1])*0.90),attack_progress)
        facing_yaw = lerp_angle(attack_start_facing,attack_facing,aim)
    elif is_instance_valid(lock_target) and not sprinting:
        var target_offset := lock_target.global_position-global_position
        facing_yaw = lerp_angle(facing_yaw,atan2(-target_offset.x,-target_offset.z),1.0-exp(-18.0*delta))
    elif horizontal.length_squared()>0.025:
        var target_yaw := atan2(-horizontal.x,-horizontal.z)
        var rate := Motion.turn_rate(horizontal.length(),walk_speed,sprint_speed)
        facing_yaw = lerp_angle(facing_yaw,target_yaw,1.0-exp(-rate*delta))
    visual_root.rotation.y = facing_yaw-yaw
    var lateral := horizontal.dot(Vector3(cos(facing_yaw),0,-sin(facing_yaw)))
    var turn := angle_difference(previous,facing_yaw)/maxf(delta,0.001)
    var motion := "normal"
    if active_state==MovementState.ROLL: motion = "roll"
    elif guarding: motion = "guard"
    elif stagger_timer>0.0: motion = "stagger"
    elif heal_timer>0.0: motion = "heal"
    var accel := (horizontal.length()-last_visual_speed)/maxf(delta,0.001)
    last_visual_speed = horizontal.length()
    rig.trail_strength = maxf(attack_charge,float(cadence)/3.0)
    var charge_pose := smoothstep(0.0,0.82,heavy_charge_time) if heavy_charging else attack_charge
    rig.pose(delta,horizontal.length(),lateral,turn,motion,progress,is_on_floor(),attack_progress,weapon_mode,attack_move,accel,real_motion.y,landing_time,idle_index,idle_gesture_time,horizontal,hit_flash,charge_pose)

func respawn(where: Vector3) -> void:
    global_position = where
    velocity = Vector3.ZERO
    movement_state = MovementState.NORMAL
    action_timer = 0.0
    recovery_timer = 0.0
    queued_action = -1
    queue_timer = 0.0
    attack_timer = 0.0
    attack_duration = 0.0
    attack_data = []
    attack_hit = false
    air_attack_used = false
    roll_counter_timer = 0.0
    struck_ids.clear()
    idle_time = 0.0
    idle_gesture_time = -1.0
    idle_index = 0
    landing_time = 0.0
    last_visual_speed = 0.0
    rig.equip_weapon(weapon_mode)
    rig.clear_trail()
    rig.reset_motion()
    real_motion = Vector3.ZERO
    jump_used = false
    coyote = 0.0
    jump_buffer = 0.0
    cadence = 0
    cadence_timer = 0.0
    impact_pause = 0.0
    hit_flash = 0.0
    confirmed_attack = false
    attack_charge = 0.0
    _cancel_charge()
    stamina = max_stamina
    health = max_health
    balance.reset()
    magic = max_magic
    magic_cooldown = 0.0
    menu_open = false
    noise_radius = 0.0
    noise_time = 0.0
    step_timer = 0.0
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
    pitch = -0.27
    camera_pivot.rotation.x = pitch
    camera_arm.spring_length = camera_distance
    rotation.y = 0.0
    facing_yaw = 0.0
    visual_root.rotation.y = 0.0

func invulnerable() -> bool:
    var t := action_duration - action_timer
    match movement_state:
        MovementState.ROLL: return Motion.roll_iframe(t/maxf(action_duration,0.001))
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
    cadence = 0
    cadence_timer = 0.0
    _cancel_charge()
    heal_timer = 0.0
    var broken := balance.impact(amount)
    if broken or stagger_timer > 0.0:
        attack_timer = 0.0
        attack_buffer = 0.0
        combo_window = 0.0
        rig.clear_trail()
        stagger_timer = maxf(stagger_timer, 0.32)
    _emit_noise(4.5, "impact")
    damaged.emit(amount)
    if health <= 0.0:
        attack_timer = 0.0
        rig.clear_trail()
        dead = true
        died.emit()
    return "hit"

func _emit_noise(radius: float, cue: String) -> void:
    # Twinblade is lighter; the longer scythe makes a louder sweep.
    var actual := radius * (0.82 if weapon_mode == 0 else 1.0)
    if noise_time <= 0.0 or actual >= noise_radius:
        noise_origin = global_position
        noise_radius = actual
        noise_time = 0.32
    noise_emitted.emit(cue)

func _update_footsteps(delta: float) -> void:
    step_timer = maxf(0.0,step_timer-delta)
    if not is_on_floor() or movement_state!=MovementState.NORMAL:
        return
    var speed := Vector2(real_motion.x,real_motion.z).length()
    if speed<0.35 or step_timer>0.0 or rig.foot_contacts.is_empty():
        return
    step_timer = 0.08
    if speed<2.0:
        _emit_noise(1.7,"quiet_step")
    elif speed<5.5:
        _emit_noise(4.0,"step")
    else:
        _emit_noise(7.5,"run_step")
    var direction := Vector3(real_motion.x,0,real_motion.z).normalized()
    for at in rig.foot_contacts:
        movement_fx.emit("foot",at-Vector3.UP*0.055,direction,clampf(speed/sprint_speed,0.2,1.0))

func can_be_heard_at(point: Vector3) -> bool:
    return noise_time > 0.0 and point.distance_to(noise_origin) <= noise_radius

func cast_magic() -> bool:
    if not relic_owned or dead or menu_open or magic < 20.0 or magic_cooldown > 0.0 or stagger_timer > 0.0 or movement_state != MovementState.NORMAL or attack_timer > 0.0:
        return false
    idle_time = 0.0
    idle_gesture_time = -1.0
    magic -= 20.0
    magic_cooldown = 1.4
    _emit_noise(10.0, "movement")
    magic_cast.emit(global_position)
    return true

func strike_impact() -> float:
    return float(Weapons.profile(weapon_mode,attack_move)[5])*(1.0+0.36*attack_charge)+float(flow)

func _toggle_lock() -> void:
    if is_instance_valid(lock_target):
        lock_target = null
        return
    var best: float = 18.0
    for target in get_tree().get_nodes_in_group("lockable"):
        var dist: float = global_position.distance_to(target.global_position)
        if dist < best:
            var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.25,target.global_position+Vector3.UP*0.25,1)
            if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
                continue
            best = dist
            lock_target = target

func motion_name() -> String:
    if dead: return "FALLEN"
    if heal_timer > 0.0: return "MENDING"
    if movement_state == MovementState.ROLL: return "ROLL"
    if guarding: return "GUARD"
    if heavy_charging: return "CHARGING"
    if attack_timer>0.0:
        return Weapons.MOVE_NAMES[attack_move].to_upper()
    if idle_gesture_time>=0.0:
        return "RESTING"
    if not is_on_floor():
        return "AIR"
    if Vector2(velocity.x, velocity.z).length() > walk_speed + 0.3:
        return "SPRINT"
    if Vector2(velocity.x, velocity.z).length() > 0.2:
        return "FLOW"
    return "STILL"

func weapon_name() -> String:
    return Weapons.NAMES[clampi(weapon_mode,0,1)]
