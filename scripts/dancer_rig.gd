extends Node3D
## Lightweight articulated silhouette. All poses are cosmetic; collision and camera stay independent.

var hips: Node3D
var torso: Node3D
var head: Node3D
var upper_arms: Array[Node3D] = []
var forearms: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var scarf: Node3D
var skirt_panels: Array[Node3D] = []
var phase: float = 0.0
var mantle: StandardMaterial3D
var cloth: StandardMaterial3D
var metal: StandardMaterial3D
var ivory: StandardMaterial3D
var gold: StandardMaterial3D

func _ready() -> void:
    mantle = _material(Color(0.20, 0.49, 0.50), 0.15)
    cloth = _material(Color(0.18, 0.28, 0.38))
    metal = _material(Color(0.52, 0.72, 0.76), 0.38)
    ivory = _material(Color(0.90, 0.84, 0.68))
    gold = _material(Color(0.80, 0.48, 0.22), 0.15)

    hips = _pivot(self, "Hips", Vector3(0, 0.93, 0))
    _box(hips, Vector3(0.37, 0.23, 0.25), Vector3(0, 0.02, 0), cloth)
    _box(hips, Vector3(0.41, 0.075, 0.28), Vector3(0, 0.12, 0), gold)
    for i in range(6):
        var angle := TAU * float(i) / 6.0
        var panel := _pivot(hips, "Coattail", Vector3(sin(angle)*0.17, 0, cos(angle)*0.14))
        panel.rotation.y = angle
        _taper(panel, 0.11, 0.17, 0.39, Vector3(0,-0.23,0.07), mantle if i % 2 == 0 else cloth)
        _box(panel, Vector3(0.18,0.04,0.025), Vector3(0,-0.40,0.15), gold)
        skirt_panels.append(panel)
    torso = _pivot(hips, "Torso", Vector3(0, 0.12, 0))
    _taper(torso, 0.22, 0.145, 0.43, Vector3(0, 0.22, 0), mantle)
    _taper(torso, 0.27, 0.20, 0.11, Vector3(0, 0.38, 0), metal)
    _box(torso, Vector3(0.06, 0.31, 0.03), Vector3(0, 0.23, -0.18), gold)
    head = _pivot(torso, "Head", Vector3(0, 0.47, 0))
    _taper(head, 0.065, 0.08, 0.10, Vector3.ZERO, metal)
    _sphere(head, Vector3(0, 0.18, 0), Vector3(0.15, 0.18, 0.14), ivory)
    _box(head, Vector3(0.24, 0.045, 0.035), Vector3(0, 0.20, -0.128), cloth)
    _taper(head, 0.035, 0.12, 0.13, Vector3(0, 0.36, 0.015), metal)
    _box(head, Vector3(0.035,0.26,0.035), Vector3(0,0.19,-0.15), gold)
    for side in [-1.0, 1.0]:
        var plate := _pivot(torso, "ShoulderPlate", Vector3(side*0.25,0.40,0))
        plate.rotation.z = side * 0.28
        _taper(plate, 0.13, 0.19, 0.14, Vector3.ZERO, metal)
        _box(plate, Vector3(0.22,0.04,0.21), Vector3(0,0.06,0), gold)
    scarf = _pivot(torso, "MantleTail", Vector3(0, 0.34, 0.19))
    _box(scarf, Vector3(0.26, 0.70, 0.065), Vector3(0, -0.34, 0.065), mantle)
    _box(scarf, Vector3(0.26, 0.07, 0.068), Vector3(0, -0.67, 0.065), gold)

    for side in [-1.0, 1.0]:
        var arm := _pivot(torso, "UpperArm", Vector3(side * 0.24, 0.35, 0))
        _sphere(arm, Vector3.ZERO, Vector3(0.105, 0.12, 0.11), metal)
        _taper(arm, 0.075, 0.055, 0.30, Vector3(0, -0.15, 0), cloth)
        var elbow := _pivot(arm, "Forearm", Vector3(0, -0.30, 0))
        _taper(elbow, 0.065, 0.05, 0.27, Vector3(0, -0.135, 0), metal)
        _sphere(elbow, Vector3(0, -0.30, 0), Vector3(0.055, 0.075, 0.055), ivory)
        upper_arms.append(arm)
        forearms.append(elbow)

        var thigh := _pivot(hips, "Thigh", Vector3(side * 0.12, -0.04, 0))
        _taper(thigh, 0.108, 0.067, 0.43, Vector3(0, -0.215, 0), cloth)
        var knee := _pivot(thigh, "Shin", Vector3(0, -0.43, 0))
        _sphere(knee, Vector3.ZERO, Vector3(0.075, 0.075, 0.075), metal)
        _taper(knee, 0.075, 0.05, 0.36, Vector3(0, -0.18, 0), metal)
        _box(knee, Vector3(0.13, 0.13, 0.27), Vector3(0, -0.37, -0.055), cloth)
        thighs.append(thigh)
        shins.append(knee)

    # A thin, bright training blade, visible even with coarse ASCII cells.
    var hand := _pivot(forearms[1], "BladeGrip", Vector3(0, -0.28, 0))
    hand.rotation.x = -0.9
    _box(hand, Vector3(0.055, 0.19, 0.055), Vector3(0, -0.03, 0), cloth)
    _box(hand, Vector3(0.25, 0.045, 0.08), Vector3(0, -0.11, 0), gold)
    _taper(hand, 0.034, 0.012, 0.83, Vector3(0, -0.55, 0), metal)

func pose(delta: float, speed: float, lateral: float, turn: float, motion: String, progress: float, grounded: bool, attack_progress: float) -> void:
    var blend := 1.0 - exp(-18.0 * delta)
    var gait := clampf(speed / 8.0, 0.0, 1.0)
    var moving := clampf(speed / 2.5, 0.0, 1.0)
    phase += delta * (3.0 + speed * 1.5)
    var wave := sin(phase) * moving
    var bob := cos(phase * 2.0) * 0.022 * gait if grounded else 0.0
    var lean := -0.11 * gait
    var roll := clampf(-lateral * 0.015 + turn * 0.018, -0.22, 0.22)
    var spread := 0.20 + gait * 0.12
    var stride := 0.62 * gait
    var crouch := 0.0
    var arm_lift := 0.0
    var scarf_pitch := -0.24 - gait * 0.70
    if motion == "quickstep":
        var arc := sin(progress * PI)
        lean = -0.30 * arc
        spread = 0.75 * arc + 0.15
        stride = 0.15
        crouch = 0.12 * arc
        scarf_pitch = -1.05
    elif motion == "glide":
        var arc := sin(progress * PI)
        lean = -0.12
        spread = 0.95 * arc + 0.18
        arm_lift = -0.4 * arc
        stride = 0.10
        crouch = 0.09 * arc
        scarf_pitch = -1.35
    elif motion == "roll":
        crouch = 0.45 * sin(progress * PI)
        spread = 0.10
        stride = 0.0
        scarf_pitch = -1.1
    elif motion == "guard":
        spread = 0.35
        arm_lift = -0.75
    elif not grounded:
        stride = 0.0
        wave = 0.0
        spread = 0.58
        arm_lift = -0.25
        crouch = 0.07
        scarf_pitch = -0.6
    var tumble := -TAU * progress if motion == "roll" else 0.0
    rotation.x = tumble
    position = Vector3(0,0.93-0.93*cos(tumble),-0.93*sin(tumble)) if motion == "roll" else Vector3.ZERO
    for i in range(skirt_panels.size()):
        skirt_panels[i].rotation.x = -gait * 0.35 + sin(phase + float(i)) * 0.08
    _smooth_rotation(torso, Vector3(lean, 0, roll), blend)
    hips.position.y = lerpf(hips.position.y, 0.93 + bob - crouch, blend)
    _smooth_rotation(scarf, Vector3(scarf_pitch, sin(phase) * 0.11, -roll), blend)
    _smooth_rotation(head, Vector3(-lean * 0.65, 0, -roll * 0.5), blend)
    for i in range(2):
        var sign_side := -1.0 if i == 0 else 1.0
        var step := wave * sign_side
        var leg_pitch := step * stride
        if not grounded:
            leg_pitch = -0.42 if i == 0 else 0.25
        elif motion != "normal":
            leg_pitch = -0.33 if i == 0 else 0.40
        if motion == "roll":
            leg_pitch = -1.2
        var bend := maxf(-leg_pitch, 0.0) * 0.85 + (0.25 if not grounded else 0.05)
        _smooth_rotation(thighs[i], Vector3(leg_pitch, 0, sign_side * 0.035), blend)
        _smooth_rotation(shins[i], Vector3(bend, 0, 0), blend)
        var arm_pitch := -step * stride * 0.7 + arm_lift
        var arm_yaw := 0.0
        var arm_roll := sign_side * spread
        var elbow_pitch := -0.30
        if i == 1 and attack_progress >= 0.0:
            var swing := sin(attack_progress * PI)
            arm_pitch = -0.65 - swing * 0.65
            arm_yaw = lerpf(-1.25, 1.25, attack_progress)
            arm_roll = 0.45 + swing * 0.78
            elbow_pitch = -0.6
        _smooth_rotation(upper_arms[i], Vector3(arm_pitch, arm_yaw, arm_roll), blend)
        _smooth_rotation(forearms[i], Vector3(elbow_pitch, 0, 0), blend)

func _smooth_rotation(node: Node3D, target: Vector3, weight: float) -> void:
    node.rotation = node.rotation.lerp(target, weight)

func _material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = metallic
    mat.roughness = 0.72
    return mat

func _pivot(parent: Node3D, title: String, where: Vector3) -> Node3D:
    var node := Node3D.new()
    node.name = title
    parent.add_child(node)
    node.position = where
    return node

func _mesh(parent: Node3D, mesh: Mesh, where: Vector3, mat: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.material_override = mat
    parent.add_child(node)
    node.position = where
    return node

func _box(parent: Node3D, dimensions: Vector3, where: Vector3, mat: Material) -> void:
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    _mesh(parent, mesh, where, mat)

func _taper(parent: Node3D, top: float, bottom: float, height: float, where: Vector3, mat: Material) -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = top
    mesh.bottom_radius = bottom
    mesh.height = height
    mesh.radial_segments = 8
    _mesh(parent, mesh, where, mat)

func _sphere(parent: Node3D, where: Vector3, dimensions: Vector3, mat: Material) -> void:
    var mesh := SphereMesh.new()
    mesh.radial_segments = 10
    mesh.rings = 5
    var node := _mesh(parent, mesh, where, mat)
    node.scale = dimensions * 2.0
