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
const Weapons = preload("res://scripts/weapon_moves.gd")
var weapon_anchor: Node3D
var weapon_models: Array[Node3D] = []
var equipped_weapon: int = -1
var grip_error: float = 0.0
var ease_angles := Vector3.ZERO
var ease_center := Vector3(0,0.22,-0.27)
var trail: MeshInstance3D
var trail_mesh: ImmediateMesh
var trail_frames: Array[Dictionary] = []
var trail_mat: StandardMaterial3D

func _ready() -> void:
    mantle = _material(Color(0.70, 0.13, 0.25), 0.15)
    cloth = _material(Color(0.16, 0.14, 0.30))
    metal = _material(Color(0.76, 0.83, 0.91), 0.38)
    ivory = _material(Color(0.96, 0.92, 0.78))
    gold = _material(Color(0.94, 0.63, 0.24), 0.15)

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

    weapon_anchor = _pivot(torso,"TwoHandGrip",Vector3(0,0.22,-0.27))
    _build_weapons()
    ease_angles = Weapons.idle_angles(0)
    equip_weapon(0)
    _make_trail()

func _build_weapons() -> void:
    var twin := _pivot(weapon_anchor,"Twinblade",Vector3.ZERO)
    var steel := metal.duplicate() as StandardMaterial3D
    steel.cull_mode = BaseMaterial3D.CULL_DISABLED
    # Long central grip and two independently curved pointed ends.
    _taper(twin,0.045,0.045,0.57,Vector3.ZERO,cloth)
    for side in [-1.0,1.0]:
        var mount := _pivot(twin,"BladeMount",Vector3.ZERO)
        if side < 0:
            mount.rotation.z = PI
        _taper(mount,0.053,0.075,0.18,Vector3(0,0.27,0),gold)
        _box(mount,Vector3(0.25,0.065,0.095),Vector3(0,0.35,0),gold)
        _blade(mount,PackedVector2Array([Vector2(-0.082,0.33),Vector2(-0.14,0.65),Vector2(-0.09,0.97),Vector2(0.02,1.17),Vector2(0.11,0.86),Vector2(0.12,0.48),Vector2(0.082,0.33)]),0.065,steel)
        _box(mount,Vector3(0.035,0.49,0.07),Vector3(0,0.64,0),gold)
    weapon_models.append(twin)
    var scythe := _pivot(weapon_anchor,"Scythe",Vector3.ZERO)
    var shaft_mat := _material(Color(0.28,0.16,0.12))
    _taper(scythe,0.038,0.047,1.98,Vector3(0,0.22,0),shaft_mat)
    for y in [-0.71,-0.21,0.21,1.07]:
        _taper(scythe,0.058,0.058,0.095,Vector3(0,y,0),gold)
    _taper(scythe,0.051,0.051,0.45,Vector3.ZERO,cloth)
    _blade(scythe,PackedVector2Array([Vector2(-0.08,1.03),Vector2(0.05,1.27),Vector2(0.44,1.37),Vector2(0.78,1.23),Vector2(1.02,0.77),Vector2(0.76,0.95),Vector2(0.43,1.08),Vector2(0.10,1.05)]),0.072,steel)
    _box(scythe,Vector3(0.15,0.16,0.13),Vector3(0,1.09,0),gold)
    weapon_models.append(scythe)

func _blade(parent: Node3D, outline: PackedVector2Array, thickness: float, mat: Material) -> void:
    var indices := Geometry2D.triangulate_polygon(outline)
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(0,indices.size(),3):
        for j in [0,1,2]:
            var p := outline[indices[i+j]]
            surface.add_vertex(Vector3(p.x,p.y,thickness*0.5))
        for j in [2,1,0]:
            var p := outline[indices[i+j]]
            surface.add_vertex(Vector3(p.x,p.y,-thickness*0.5))
    for i in range(outline.size()):
        var a := outline[i]
        var b := outline[(i+1)%outline.size()]
        var f1 := Vector3(a.x,a.y,thickness*0.5)
        var f2 := Vector3(b.x,b.y,thickness*0.5)
        var b1 := Vector3(a.x,a.y,-thickness*0.5)
        var b2 := Vector3(b.x,b.y,-thickness*0.5)
        for point in [f1,b1,f2,f2,b1,b2]:
            surface.add_vertex(point)
    surface.generate_normals()
    _mesh(parent,surface.commit(),Vector3.ZERO,mat)

func equip_weapon(weapon: int) -> void:
    if equipped_weapon==weapon:
        return
    equipped_weapon = clampi(weapon,0,1)
    for i in range(weapon_models.size()):
        weapon_models[i].visible = i == equipped_weapon
    ease_angles = Weapons.idle_angles(equipped_weapon)
    clear_trail()

func cutting_edges() -> PackedVector3Array:
    var result := PackedVector3Array()
    for point in Weapons.edges(equipped_weapon):
        result.append(weapon_anchor.to_global(point))
    return result

func pose(delta: float, speed: float, lateral: float, turn: float, motion: String, progress: float, grounded: bool, attack_progress: float, weapon: int = 0, move: int = 0, acceleration: float = 0.0, vertical_speed: float = 0.0, landing: float = 0.0, idle_index: int = 0, idle_time: float = -1.0) -> void:
    equip_weapon(weapon)
    var blend := 1.0 - exp(-18.0 * delta)
    var gait := clampf(speed / 8.0, 0.0, 1.0)
    var moving := clampf(speed / 2.5, 0.0, 1.0)
    phase += delta * (3.0 + speed * 1.5)
    var wave := sin(phase) * moving
    var bob := cos(phase * 2.0) * 0.029 * gait if grounded else 0.0
    var breathing := sin(phase*0.35)*0.012
    var lean := -0.19*gait-clampf(acceleration*0.006,-0.13,0.12)
    var body_roll := clampf(-lateral * 0.015 + turn * 0.018, -0.22, 0.22)
    var stride := 0.72 * gait
    var crouch := 0.0
    var twist := wave*0.10+clampf(-turn*0.016,-0.25,0.25)
    var idle_head := Vector3.ZERO
    var scarf_pitch := -0.24 - gait * 0.70
    var combat := attack_progress >= 0.0
    var angles := Weapons.idle_angles(weapon) + Vector3(wave*0.06,breathing*1.8,wave*0.04)
    var center := Vector3(0.055,0.18+bob,-0.26)
    if motion == "roll":
        crouch = 0.32 * sin(progress * PI)
        stride = 0.0
        scarf_pitch = -1.1
        angles = Vector3(1.55,0.10,0.0)
        center = Vector3(0,0.25,-0.18)
    elif motion == "guard":
        angles = Vector3(1.58,0.15,0.0)
        center = Vector3(0,0.35,-0.33)
        crouch = 0.06
    elif motion == "stagger":
        lean = 0.32
        crouch = 0.10
        angles = Vector3(1.4,-0.4,0.0)
    elif not grounded:
        stride = 0.0
        wave = 0.0
        crouch = 0.07+maxf(-vertical_speed,0.0)*0.012
        lean = clampf(-vertical_speed*0.035,-0.18,0.20)
        scarf_pitch = -0.6
        angles += Vector3(0.13,0.14,0)
    if grounded and landing>0.0 and not combat and motion=="normal":
        crouch += 0.12*sin(clampf(landing/0.24,0.0,1.0)*PI)
        lean -= 0.12*landing/0.24
    if idle_time>=0.0 and motion=="normal" and not combat:
        var gesture := sin(clampf(idle_time/3.2,0.0,1.0)*PI)
        if idle_index==0:
            # Slowly check both sides, then return to neutral.
            idle_head.y = sin(idle_time*2.9)*gesture*0.80
            twist += idle_head.y*0.23
        elif idle_index==1:
            # Lift the weapon to examine the edge.
            center += Vector3(0,0.11,-0.04)*gesture
            angles += Vector3(-0.45,0.47,0.5)*gesture
            idle_head.x = 0.28*gesture
            idle_head.y = -0.18*gesture
        else:
            # Settle the stance and adjust the two-handed grip.
            lean += 0.12*gesture
            body_roll += sin(idle_time*3.0)*gesture*0.12
            angles += Vector3(0.18,-0.30,sin(idle_time*5.0)*0.25)*gesture
            center += Vector3(-0.07,-0.03,0.02)*gesture
            crouch += 0.06*gesture
    if combat:
        angles = Weapons.angles(weapon,move,attack_progress)
        var envelope := sin(attack_progress*PI)
        var effort := envelope*(1.15 if weapon==Weapons.Weapon.SCYTHE else 0.85)
        twist = sin(angles.x)*0.56*effort
        lean = -0.13-0.18*effort-0.13*maxf(-angles.y,0.0)
        crouch = 0.06+0.12*effort
        body_roll = -sin(angles.x)*0.13*effort
        center = Vector3(sin(angles.x)*0.09,0.20+0.13*sin(angles.y),-0.28-0.05*effort)
        stride *= 0.23
        scarf_pitch = -0.45-0.48*effort
    var tumble := -TAU * progress if motion == "roll" else 0.0
    rotation.x = tumble
    position = Vector3(0,0.93-0.93*cos(tumble),-0.93*sin(tumble)) if motion == "roll" else Vector3.ZERO
    for i in range(skirt_panels.size()):
        skirt_panels[i].rotation.x = -gait * 0.35 + sin(phase + float(i)) * 0.08
    _smooth_rotation(torso,Vector3(lean,twist,body_roll),blend)
    hips.position.y = lerpf(hips.position.y,0.93+bob+breathing-crouch,blend)
    _smooth_rotation(scarf,Vector3(scarf_pitch,-twist*0.7+sin(phase)*0.11,-body_roll),blend)
    _smooth_rotation(head,Vector3(-lean*0.65,-twist*0.55,-body_roll*0.5)+idle_head,blend)
    for i in range(2):
        var sign_side := -1.0 if i==0 else 1.0
        var leg_pitch := wave*sign_side*stride
        if combat:
            leg_pitch += sign_side*0.22*sin(attack_progress*PI)
        if not grounded:
            leg_pitch = -0.42 if i==0 else 0.25
        if motion=="roll":
            leg_pitch = -1.2
        var bend := maxf(-leg_pitch,0.0)*0.85+(0.25 if not grounded else 0.05)+crouch
        _smooth_rotation(thighs[i],Vector3(leg_pitch,0,sign_side*0.055),blend)
        _smooth_rotation(shins[i],Vector3(bend,0,0),blend)
    ease_angles = angles if combat else ease_angles.lerp(angles,blend)
    ease_center = center if combat else ease_center.lerp(center,blend)
    _set_grip(ease_angles,ease_center,weapon)

func _set_grip(angles: Vector3, center: Vector3, weapon: int) -> void:
    var shaft := Vector3(sin(angles.x)*cos(angles.y),sin(angles.y),-cos(angles.x)*cos(angles.y))
    var right := Vector3(cos(angles.x),0,sin(angles.x))
    var basis := Basis(right,shaft,right.cross(shaft)).rotated(shaft,angles.z)
    var separation := 0.115 if weapon==0 else 0.19
    # Project the two-handed grip into both arms' reachable region, so neither
    # hand floats away from the pole as the shaft changes direction.
    for pass_index in range(5):
        for i in range(2):
            var sign_side := -1.0 if i==0 else 1.0
            var target := center+shaft*separation*sign_side
            var offset := target-upper_arms[i].position
            if offset.length()>0.575:
                center -= offset.normalized()*(offset.length()-0.575)
    weapon_anchor.transform = Transform3D(basis,center)
    grip_error = 0.0
    for i in range(2):
        var sign_side := -1.0 if i==0 else 1.0
        var target := center+shaft*separation*sign_side
        _solve_arm(i,target,Vector3(sign_side*0.65,-0.75,0.50))

func _solve_arm(index: int, target: Vector3, pole: Vector3) -> void:
    var arm := upper_arms[index]
    var elbow := forearms[index]
    var offset := target-arm.position
    var distance := clampf(offset.length(),0.05,0.599)
    var dir := offset.normalized()
    var perpendicular := pole-dir*pole.dot(dir)
    if perpendicular.length_squared()<0.0001:
        perpendicular = Vector3.RIGHT-dir*dir.x
    perpendicular = perpendicular.normalized()
    var mid := arm.position+dir*(distance*0.5)+perpendicular*sqrt(maxf(0.0,0.09-distance*distance*0.25))
    var end := arm.position+dir*distance
    var a_basis := _arm_basis((arm.position-mid).normalized())
    var e_basis := _arm_basis((mid-end).normalized())
    arm.basis = a_basis
    elbow.basis = a_basis.inverse()*e_basis
    grip_error = maxf(grip_error,elbow.to_global(Vector3(0,-0.30,0)).distance_to(torso.to_global(target)))

func _arm_basis(up: Vector3) -> Basis:
    var ref := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT))<0.92 else Vector3.FORWARD
    var x := (ref-up*ref.dot(up)).normalized()
    return Basis(x,up,x.cross(up))

func _make_trail() -> void:
    trail_mesh = ImmediateMesh.new()
    trail = MeshInstance3D.new()
    trail.name = "AttackTrail"
    trail.mesh = trail_mesh
    trail_mat = StandardMaterial3D.new()
    trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    trail_mat.vertex_color_use_as_albedo = true
    trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    trail.material_override = trail_mat
    trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(trail)
    trail.top_level = true
    trail.global_transform = Transform3D.IDENTITY

func clear_trail() -> void:
    trail_frames.clear()
    if trail_mesh != null:
        trail_mesh.clear_surfaces()

func update_trail(delta: float, active: bool, points: PackedVector3Array) -> void:
    for frame in trail_frames:
        frame["age"] += delta
    while not trail_frames.is_empty() and trail_frames[0]["age"]>0.105:
        trail_frames.pop_front()
    if active:
        trail_frames.append({"points":points,"age":0.0})
    trail_mesh.clear_surfaces()
    if trail_frames.size()<2:
        return
    trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
    var tint := Color(0.50,0.81,1.0) if equipped_weapon==0 else Color(1.0,0.70,0.30)
    for j in range(1,trail_frames.size()):
        var a: PackedVector3Array = trail_frames[j-1]["points"]
        var b: PackedVector3Array = trail_frames[j]["points"]
        var alpha := 0.30*(1.0-float(trail_frames[j-1]["age"])/0.105)
        if alpha<=0 or a.size()!=b.size():
            continue
        trail_mesh.surface_set_color(Color(tint.r,tint.g,tint.b,alpha))
        for i in range(0,b.size()-1,2):
            for point in [a[i],a[i+1],b[i],b[i],a[i+1],b[i+1]]:
                trail_mesh.surface_add_vertex(point)
    trail_mesh.surface_end()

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
