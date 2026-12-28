extends CharacterBody3D

## Third-person movement foundation for Qss:in.
@export_category("Movement")
@export_range(1.0, 8.0, 0.1) var walk_speed: float = 4.5
@export_range(1.0, 12.0, 0.1) var sprint_speed: float = 7.0
@export_range(1.0, 40.0, 0.5) var acceleration: float = 18.0
@export_range(1.0, 50.0, 0.5) var deceleration: float = 24.0
@export_range(5.0, 30.0, 0.5) var gravity: float = 18.0
@export_range(1.0, 8.0, 0.1) var jump_velocity: float = 4.8

@export_category("Camera")
@export_range(0.0005, 0.01, 0.0001) var mouse_sensitivity: float = 0.0025
@export_range(-1.2, 0.0, 0.01) var min_camera_pitch: float = -0.85
@export_range(0.0, 1.2, 0.01) var max_camera_pitch: float = 0.35

@onready var camera_pivot: Node3D = $CameraPivot

var yaw: float = 0.0
var pitch: float = -0.28


func _ready() -> void:
    yaw = rotation.y
    camera_pivot.rotation.x = pitch
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        return

    if event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
        return

    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        yaw -= event.relative.x * mouse_sensitivity
        pitch = clamp(
            pitch - event.relative.y * mouse_sensitivity,
            min_camera_pitch,
            max_camera_pitch
        )
        rotation.y = yaw
        camera_pivot.rotation.x = pitch


func _physics_process(delta: float) -> void:
    var input_vector := Input.get_vector(
        "move_left",
        "move_right",
        "move_forward",
        "move_back"
    )

    var move_direction := (transform.basis * Vector3(
        input_vector.x,
        0.0,
        input_vector.y
    )).normalized()

    var current_speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
    var target_velocity := move_direction * current_speed
    var rate := acceleration if not input_vector.is_zero_approx() else deceleration

    velocity.x = move_toward(velocity.x, target_velocity.x, rate * delta)
    velocity.z = move_toward(velocity.z, target_velocity.z, rate * delta)

    if not is_on_floor():
        velocity.y -= gravity * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = jump_velocity

    move_and_slide()
