extends CharacterBody3D

## Qss:in - Fluid Movement Foundation v0.5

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
@export var min_camera_pitch: float = -0.85
@export var max_camera_pitch: float = 0.35

@onready var camera_pivot: Node3D = $CameraPivot

var visual_root: Node3D
var yaw: float = 0.0
var pitch: float = -0.28
var facing_yaw: float = 0.0

enum MovementState {
    NORMAL,
    QUICKSTEP,
    GLIDE
}

var movement_state: MovementState = MovementState.NORMAL
var action_timer: float = 0.0
var recovery_timer: float = 0.0
var action_direction: Vector3 = Vector3.ZERO
var action_speed: float = 0.0


func _ready() -> void:
    yaw = rotation.y
    facing_yaw = yaw
    camera_pivot.rotation.x = pitch

    visual_root = Node3D.new()
    visual_root.name = "VisualRoot"
    add_child(visual_root)

    $Body.reparent(visual_root, true)
    $Head.reparent(visual_root, true)

    register_key("quickstep", KEY_Q)
    register_key("glide_dash", KEY_E)

    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func register_key(action: StringName, key: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)

        var event := InputEventKey.new()
        event.physical_keycode = key

        InputMap.action_add_event(action, event)


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        return

    if event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
        return

    if event is InputEventMouseMotion:
        if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            yaw -= event.relative.x * mouse_sensitivity

            pitch = clampf(
                pitch - event.relative.y * mouse_sensitivity,
                min_camera_pitch,
                max_camera_pitch
            )

            rotation.y = yaw
            camera_pivot.rotation.x = pitch


func _physics_process(delta: float) -> void:
    recovery_timer = maxf(recovery_timer - delta, 0.0)

    var input_vector := Input.get_vector(
        "move_left",
        "move_right",
        "move_forward",
        "move_back"
    )

    var move_direction := (
        transform.basis *
        Vector3(input_vector.x, 0.0, input_vector.y)
    ).normalized()

    if not is_on_floor():
        velocity.y -= gravity * delta
    elif movement_state == MovementState.NORMAL:
        if Input.is_action_just_pressed("jump"):
            velocity.y = jump_velocity

    if movement_state == MovementState.NORMAL:
        if is_on_floor() and recovery_timer <= 0.0:
            if Input.is_action_just_pressed("quickstep"):
                start_action(
                    MovementState.QUICKSTEP,
                    move_direction,
                    quickstep_speed,
                    quickstep_duration
                )

            elif Input.is_action_just_pressed("glide_dash"):
                start_action(
                    MovementState.GLIDE,
                    move_direction,
                    glide_speed,
                    glide_duration
                )

    if movement_state == MovementState.NORMAL:
        update_normal_movement(
            move_direction,
            input_vector.length(),
            delta
        )
    else:
        update_action(delta)

    update_visual_rotation(delta)
    move_and_slide()


func update_normal_movement(
    direction: Vector3,
    strength: float,
    delta: float
) -> void:

    var speed := walk_speed

    if Input.is_action_pressed("sprint"):
        speed = sprint_speed

    var target := direction * speed * strength

    var horizontal := Vector3(
        velocity.x, 0.0, velocity.z
    )

    var rate := acceleration

    if direction.is_zero_approx():
        rate = deceleration

    if not is_on_floor():
        rate *= air_control

    horizontal = horizontal.move_toward(
        target,
        rate * delta
    )

    velocity.x = horizontal.x
    velocity.z = horizontal.z


func start_action(
    state: MovementState,
    direction: Vector3,
    speed: float,
    duration: float
) -> void:

    movement_state = state
    action_timer = duration
    action_speed = speed

    if direction.is_zero_approx():
        direction = Vector3(
            -sin(facing_yaw),
            0.0,
            -cos(facing_yaw)
        )

    action_direction = direction.normalized()


func update_action(delta: float) -> void:
    velocity.x = action_direction.x * action_speed
    velocity.z = action_direction.z * action_speed

    action_timer -= delta

    if action_timer <= 0.0:
        if movement_state == MovementState.QUICKSTEP:
            recovery_timer = quickstep_recovery
        else:
            recovery_timer = glide_recovery

        velocity.x *= momentum_retention
        velocity.z *= momentum_retention

        movement_state = MovementState.NORMAL


func update_visual_rotation(delta: float) -> void:
    var direction := Vector3(
        velocity.x, 0.0, velocity.z
    )

    if direction.length_squared() > 0.04:
        var target_yaw := atan2(
            -direction.x,
            -direction.z
        )

        facing_yaw = lerp_angle(
            facing_yaw,
            target_yaw,
            1.0 - exp(-rotation_speed * delta)
        )

    visual_root.rotation.y = facing_yaw - yaw
