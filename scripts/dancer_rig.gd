extends Node3D
## Lightweight articulated silhouette. All poses are cosmetic; collision and camera stay independent.

var hips: Node3D
var torso: Node3D
var head: Node3D
var upper_arms: Array[Node3D] = []
var forearms: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
const Footwork = preload("res://scripts/footwork.gd")
const Motion = preload("res://scripts/motion_profile.gd")
var feet := Footwork.new()
var foot_contacts: Array[Vector3] = []
var foot_error: float = 0.0
var cloth_links: Array[Node3D] = []
var cloth_velocity: Array[Vector3] = []
var smooth_accel: float = 0.0
var smooth_bank: float = 0.0
var visual_roll_height: float = 0.0
var last_motion: String = "normal"
var last_weapon_progress: float = -1.0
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
var weapon_steel: Array[StandardMaterial3D] = []
var weapon_energy := 0.0
var equipped_weapon: int = -1
var grip_error: float = 0.0
var ease_angles := Vector3.ZERO
var ease_center := Vector3(0,0.22,-0.27)
var attack_origin_angles := Vector3.ZERO
var attack_origin_center := Vector3.ZERO
var trail: MeshInstance3D
var trail_mesh: ImmediateMesh
var trail_frames: Array[Dictionary] = []
var trail_mat: StandardMaterial3D
var trail_strength := 0.0

func _ready() -> void:
    mantle = _material(Color(0.70, 0.13, 0.25), 0.15)
    cloth = _material(Color(0.16, 0.14, 0.30))
    metal = _material(Color(0.76, 0.83, 0.91), 0.38)
    ivory = _material(Color(0.96, 0.92, 0.78))
    gold = _material(Color(0.94, 0.63, 0.24), 0.15)

    hips = _pivot(self, "Hips", Vector3(0, 0.93, 0))
    _box(hips, Vector3(0.37, 0.23, 0.25), Vector3(0, 0.02, 0), cloth)
    _box(hips, Vector3(0.41, 0.075, 0.28), Vector3(0, 0.12, 0), gold)
    _box(hips, Vector3(0.12,0.10,0.055), Vector3(0,0.10,0.155), metal)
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
    # Narrow etched bands catch the small-scale ASCII edge recovery.
    for side in [-1.0,1.0]:
        var crest := _pivot(torso,"BackCrest",Vector3(side*0.095,0.27,0.164))
        crest.rotation.z = side*0.47
        _box(crest,Vector3(0.032,0.22,0.026),Vector3.ZERO,gold)
    for side in [-1.0, 1.0]:
        var plate := _pivot(torso, "ShoulderPlate", Vector3(side*0.25,0.40,0))
        plate.rotation.z = side * 0.28
        _taper(plate, 0.13, 0.19, 0.14, Vector3.ZERO, metal)
        _box(plate, Vector3(0.22,0.04,0.21), Vector3(0,0.06,0), gold)
        _box(plate, Vector3(0.21,0.035,0.20), Vector3(0,-0.036,0.025), ivory)
    scarf = _pivot(torso, "MantleTail", Vector3(0, 0.34, 0.19))
    # Four overlapping articulated cloth panels; inertia propagates down
    # the chain instead of swinging the entire cape as one rigid rectangle.
    var cloth_parent := scarf
    for i in range(4):
        var link := _pivot(cloth_parent,"MantleLink",Vector3(0,0 if i==0 else -0.18,0.015))
        _box(link,Vector3(0.27-float(i)*0.018,0.204,0.052),Vector3(0,-0.088,0.042),mantle)
        # Small raised seams retain continuity along the airborne mantle.
        for side in [-1.0,1.0]:
            _box(link,Vector3(0.019,0.19,0.014),Vector3(side*(0.105-float(i)*0.008),-0.09,0.073),gold)
        if i==3:
            _box(link,Vector3(0.22,0.043,0.057),Vector3(0,-0.166,0.043),gold)
        cloth_links.append(link)
        cloth_velocity.append(Vector3.ZERO)
        cloth_parent = link

    for side in [-1.0, 1.0]:
        var arm := _pivot(torso, "UpperArm", Vector3(side * 0.24, 0.35, 0))
        _sphere(arm, Vector3.ZERO, Vector3(0.105, 0.12, 0.11), metal)
        _taper(arm, 0.075, 0.055, 0.30, Vector3(0, -0.15, 0), cloth)
        var elbow := _pivot(arm, "Forearm", Vector3(0, -0.30, 0))
        _taper(elbow, 0.065, 0.05, 0.27, Vector3(0, -0.135, 0), metal)
        _taper(elbow,0.069,0.069,0.038,Vector3(0,-0.055,0),gold)
        _taper(elbow,0.058,0.058,0.029,Vector3(0,-0.235,0),cloth)
        _sphere(elbow, Vector3(0, -0.30, 0), Vector3(0.055, 0.075, 0.055), ivory)
        upper_arms.append(arm)
        forearms.append(elbow)

        var thigh := _pivot(hips, "Thigh", Vector3(side * 0.12, -0.04, 0))
        _taper(thigh, 0.108, 0.067, 0.43, Vector3(0, -0.215, 0), cloth)
        var knee := _pivot(thigh, "Shin", Vector3(0, -0.43, 0))
        _sphere(knee, Vector3.ZERO, Vector3(0.075, 0.075, 0.075), metal)
        _taper(knee, 0.075, 0.05, 0.36, Vector3(0, -0.18, 0), metal)
        _box(knee,Vector3(0.045,0.23,0.024),Vector3(0,-0.18,-0.068),gold)
        var boot := _pivot(knee,"Foot",Vector3(0,-0.39,0))
        _box(boot,Vector3(0.145,0.13,0.27),Vector3(0,0,-0.058),cloth)
        _box(boot,Vector3(0.135,0.045,0.13),Vector3(0,0.065,-0.12),metal)
        thighs.append(thigh)
        shins.append(knee)
        boots.append(boot)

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
    weapon_steel.append(steel)
    steel = steel.duplicate() as StandardMaterial3D
    var scythe := _pivot(weapon_anchor,"Scythe",Vector3.ZERO)
    var shaft_mat := _material(Color(0.28,0.16,0.12))
    _taper(scythe,0.038,0.047,1.98,Vector3(0,0.22,0),shaft_mat)
    for y in [-0.71,-0.21,0.21,1.07]:
        _taper(scythe,0.058,0.058,0.095,Vector3(0,y,0),gold)
    _taper(scythe,0.051,0.051,0.45,Vector3.ZERO,cloth)
    _blade(scythe,PackedVector2Array([Vector2(-0.08,1.03),Vector2(0.05,1.27),Vector2(0.44,1.37),Vector2(0.78,1.23),Vector2(1.02,0.77),Vector2(0.76,0.95),Vector2(0.43,1.08),Vector2(0.10,1.05)]),0.072,steel)
    _box(scythe,Vector3(0.15,0.16,0.13),Vector3(0,1.09,0),gold)
    weapon_models.append(scythe)
    weapon_steel.append(steel)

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
    weapon_energy = 0.0
    clear_trail()

func cutting_edges() -> PackedVector3Array:
    var result := PackedVector3Array()
    for point in Weapons.edges(equipped_weapon):
        result.append(weapon_anchor.to_global(point))
    return result

func reset_motion() -> void:
    feet.reset()
    foot_contacts.clear()
    smooth_accel = 0.0
    smooth_bank = 0.0
    last_motion = "normal"
    rotation = Vector3.ZERO
    position = Vector3.ZERO
    for i in range(cloth_velocity.size()):
        cloth_velocity[i] = Vector3.ZERO
        cloth_links[i].rotation = Vector3.ZERO

func _ground_at(at: Vector3) -> Dictionary:
    var query := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.68,at-Vector3.UP*0.72,1)
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty() and (hit.normal as Vector3).y>0.54:
        return {"position":hit.position,"normal":hit.normal}
    return {"position":at,"normal":Vector3.UP}

func pose(delta: float, speed: float, lateral: float, turn: float, motion: String, progress: float, grounded: bool, attack_progress: float, weapon: int = 0, move: int = 0, acceleration: float = 0.0, vertical_speed: float = 0.0, landing: float = 0.0, idle_index: int = 0, idle_time: float = -1.0, world_velocity: Vector3 = Vector3.ZERO, impact: float = 0.0, charge: float = 0.0) -> void:
    equip_weapon(weapon)
    var blend := 1.0-exp(-20.0*delta)
    # Charge and cadence are communicated by the metal itself, even with no
    # weapon meter on screen. The rim remains readable in the ASCII layers.
    weapon_energy = lerpf(weapon_energy,maxf(charge,maxf(impact,trail_strength*0.60)),blend)
    var active_steel := weapon_steel[equipped_weapon]
    active_steel.emission = Color(0.32,0.72,1.0) if equipped_weapon==0 else Color(0.72,0.39,1.0)
    active_steel.emission_energy_multiplier = 0.04+weapon_energy*0.45
    var gait := clampf(speed/8.0,0.0,1.0)
    var moving := smoothstep(0.12,2.1,speed)
    var sprint := smoothstep(4.5,8.0,speed)
    var combat := attack_progress>=0.0
    var rolling := motion=="roll"
    var tuck := Motion.roll_tuck(progress) if rolling else 0.0
    var pose_blend := lerpf(blend,1.0,smoothstep(0.0,0.12,progress)) if rolling else blend
    var parent_frame := get_parent() as Node3D
    var frame_basis := parent_frame.global_basis.orthonormalized()
    var base := parent_frame.global_position
    var forward_speed := world_velocity.dot(-frame_basis.z)
    smooth_accel = lerpf(smooth_accel,clampf(acceleration,-46.0,46.0),1.0-exp(-10.0*delta))
    smooth_bank = lerpf(smooth_bank,clampf(-lateral*0.041+turn*0.025,-0.34,0.34),1.0-exp(-12.0*delta))
    phase += delta*(1.9+speed*2.35)
    foot_contacts.clear()
    var use_ground_ik := grounded and not rolling and motion!="fallen"
    if use_ground_ik:
        rotation = Vector3.ZERO
        position = Vector3.ZERO
        feet.update(delta,base,frame_basis,world_velocity,turn,_ground_at,0.16+(0.055 if combat or motion=="guard" else 0.0),0.065 if combat else 0.035)
        foot_contacts.assign(feet.contacts)
    elif feet.valid:
        feet.reset()

    var cycle := feet.phase*TAU if feet.valid else phase
    var wave := sin(cycle)*moving
    var bob := (0.5-cos(cycle*2.0)*0.5)*lerpf(0.026,0.072,sprint)*moving
    var breathing := sin(phase*0.48)*0.012
    var direction_weight := clampf(forward_speed/maxf(speed,0.25),-1.0,1.0)
    var lean := -0.13*gait-0.27*sprint-clampf(smooth_accel*0.0045,-0.13,0.15)
    lean *= lerpf(0.22,1.0,maxf(0.0,direction_weight))
    if direction_weight< -0.2:
        lean = 0.11*gait
    var body_roll := smooth_bank+wave*0.045
    var hip_twist := wave*lerpf(0.16,0.29,sprint)
    var twist := -wave*lerpf(0.24,0.42,sprint)+clampf(-turn*0.016,-0.25,0.25)
    var crouch := 0.0
    var hip_shift := Vector3(wave*0.045,0.0,-smooth_accel*0.0014)
    var idle_head := Vector3.ZERO
    var angles := Weapons.idle_angles(weapon)+Vector3(wave*0.12,breathing*2.6,wave*0.10)
    var center := Vector3(0.055,0.18+bob,-0.26)
    var cape_pitch := -0.17-0.85*gait-0.27*sprint
    var pelvis_height := lerpf(0.89,0.755,gait)
    if speed>1.0 and not combat:
        if weapon==Weapons.Weapon.TWINBLADE:
            angles = angles.lerp(Vector3(1.42,0.30,-wave*0.20),sprint*0.85)
            center += Vector3(0.045,-0.045,-0.032)*sprint
        else:
            angles = angles.lerp(Vector3(0.95,0.82,-0.42+wave*0.13),sprint*0.78)
            center += Vector3(0.09,-0.04,-0.02)*sprint
    if rolling:
        # Shoulder-first loading, rounded tuck, then unfolding through feet.
        pelvis_height = lerpf(0.89,0.78,tuck)
        lean = -0.66*tuck
        crouch = 0.04*tuck
        body_roll = 0.25*tuck
        twist = -0.21*tuck
        hip_shift = Vector3.ZERO
        hip_twist = 0.12*tuck
        idle_head = Vector3(-0.88*tuck,0,0)
        angles = Weapons.idle_angles(weapon).lerp(Vector3(1.54,0.02,-0.18 if weapon==0 else -1.05),tuck)
        center = Vector3(0,0.28,-0.16)
        cape_pitch = -1.35*tuck
        bob = 0.0
    elif motion=="guard":
        angles = Vector3(1.58,0.15,0.0)
        center = Vector3(0,0.35,-0.33)
        crouch = 0.075
        lean -= 0.10
    elif motion=="stagger":
        lean = 0.35
        crouch = 0.14
        angles = Vector3(1.4,-0.4,0.0)
        hip_shift.z += 0.08
    elif motion=="heal":
        angles = Vector3(1.52,0.47,0.1)
        center = Vector3(0.07,0.42,-0.21)
        idle_head.x = 0.28
        crouch = 0.035
    elif motion=="fallen":
        lean = -0.65
        crouch = 0.35
        body_roll = 0.52
    elif not grounded:
        crouch = 0.045+maxf(-vertical_speed,0.0)*0.013
        lean = clampf(-vertical_speed*0.054,-0.28,0.25)-0.07*gait
        hip_shift = Vector3.ZERO
        cape_pitch = clampf(-0.45+vertical_speed*0.055,-1.2,0.14)
        angles += Vector3(0.17,0.12,0)
    if grounded and landing>0.0 and not rolling:
        var compression := smoothstep(0.0,0.25,landing)*sin(clampf(landing/0.30,0.0,1.0)*PI)
        crouch += 0.16*compression
        lean -= 0.19*compression
        cape_pitch -= 0.36*compression
    if idle_time>=0.0 and motion=="normal" and not combat:
        var gesture := sin(clampf(idle_time/3.2,0.0,1.0)*PI)
        if idle_index==0:
            idle_head.y = sin(idle_time*2.9)*gesture*0.93
            twist += idle_head.y*0.28
            hip_shift.x += sin(idle_time*1.9)*0.06*gesture
        elif idle_index==1:
            center += Vector3(0,0.15,-0.04)*gesture
            angles += Vector3(-0.48,0.48,0.58)*gesture
            idle_head.x = 0.32*gesture
            idle_head.y = -0.18*gesture
        else:
            lean += 0.14*gesture
            body_roll += sin(idle_time*3.0)*gesture*0.17
            angles += Vector3(0.18,-0.30,sin(idle_time*5.0)*0.25)*gesture
            center += Vector3(-0.07,-0.03,0.02)*gesture
            hip_shift.x -= 0.045*gesture
            crouch += 0.065*gesture
    if charge>0.0 and not combat and not rolling:
        angles = Weapons.idle_angles(weapon).lerp(Weapons.windup_angles(weapon,Weapons.Move.HEAVY),smoothstep(0.0,1.0,charge))
        lean = -0.24*charge
        crouch = 0.12*charge
        twist = sin(angles.x)*0.46*charge
        center += Vector3(sin(angles.x)*0.08,0.07*charge,0.0)
    if combat:
        angles = Weapons.angles(weapon,move,attack_progress,charge)
        var body := Weapons.body_pose(weapon,move,attack_progress)
        twist = body.twist
        hip_twist = body.twist*0.32
        lean = body.lean
        crouch = body.crouch
        body_roll = body.bank
        center = body.grip
        hip_shift = body.shift
        pelvis_height = minf(pelvis_height,0.86)
        cape_pitch = -0.35-0.64*float(body.energy)
        idle_head.y = float(body.twist)*0.35
    if impact>0.0 and not rolling:
        lean += impact*0.08
        body_roll += impact*0.045
        cape_pitch -= impact*0.30

    var hip_target := Vector3(hip_shift.x,pelvis_height+bob+breathing-crouch,hip_shift.z)
    hips.position = hips.position.lerp(hip_target,pose_blend)
    _smooth_rotation(hips,Vector3(0,hip_twist,body_roll*0.25),pose_blend)
    _smooth_rotation(torso,Vector3(lean,twist,body_roll),pose_blend)
    _smooth_rotation(head,Vector3(-lean*0.50,-twist*0.48,-body_roll*0.52)+idle_head,pose_blend)
    for i in range(skirt_panels.size()):
        var offset := TAU*float(i)/float(skirt_panels.size())
        var flap := -0.18*gait-0.27*sprint+sin(cycle+offset)*0.13*moving
        skirt_panels[i].rotation.x = lerpf(skirt_panels[i].rotation.x,flap + (0.45*tuck if rolling else 0.0),blend)
        skirt_panels[i].rotation.z = lerpf(skirt_panels[i].rotation.z,body_roll*sin(offset)*0.32,blend)
    _update_cloth(delta,cape_pitch,body_roll,twist,turn,gait,tuck)
    foot_error = 0.0
    if use_ground_ik:
        for i in range(2):
            var foot: Dictionary = feet.feet[i]
            _solve_leg(i,foot.position,foot.normal,float(foot.pitch),frame_basis)
    else:
        for i in range(2):
            var side := -1.0 if i==0 else 1.0
            var thigh_pitch := 0.35 if i==0 else -0.16
            var shin_pitch := -0.55 if i==0 else -0.45
            if rolling:
                thigh_pitch = lerpf(0.22,1.55+side*0.12,tuck)
                shin_pitch = lerpf(-0.25,-2.14,tuck)
            elif vertical_speed< -0.5:
                thigh_pitch = 0.17+side*0.18
                shin_pitch = -0.38
            elif combat and move==Weapons.Move.JUMPING:
                thigh_pitch = 0.66+side*0.12
                shin_pitch = -0.90
            _smooth_rotation(thighs[i],Vector3(thigh_pitch,side*0.12,side*0.14),pose_blend)
            _smooth_rotation(shins[i],Vector3(shin_pitch,0,0),pose_blend)
            _smooth_rotation(boots[i],Vector3(0.15 if not rolling else 0.17*tuck,0,0),blend)
    if combat:
        if last_weapon_progress<0.0 or attack_progress<last_weapon_progress:
            attack_origin_angles = ease_angles
            attack_origin_center = ease_center
        var enter := smoothstep(0.0,float(Weapons.profile(weapon,move)[1])*0.66,attack_progress)
        ease_angles = attack_origin_angles.lerp(angles,enter)
        ease_center = attack_origin_center.lerp(center,enter)
    else:
        ease_angles = ease_angles.lerp(angles,pose_blend)
        ease_center = ease_center.lerp(center,pose_blend)
    _set_grip(ease_angles,ease_center,weapon)
    if rolling:
        # Pivot around the pelvis, lower it toward the ground during the
        # tuck, and keep body contact above the collision floor.
        var turn_angle := Motion.roll_turn(progress)
        rotation = Vector3(turn_angle,0,0.18*tuck)
        var center_height := lerpf(hips.position.y,0.44,tuck)
        position = Vector3(0,center_height,0)-basis*hips.position
        var low := _lowest_body(parent_frame)
        position.y += maxf(0.0,0.025-low)
        visual_roll_height = (parent_frame.to_local(hips.global_position)).y
    else:
        rotation = Vector3.ZERO
        position = Vector3.ZERO
        visual_roll_height = hips.position.y
    last_motion = motion
    last_weapon_progress = attack_progress

func _update_cloth(delta: float,pitch: float,bank: float,twist: float,turn: float,gait: float,tuck: float) -> void:
    _smooth_rotation(scarf,Vector3(pitch,-twist*0.62,bank*0.28),1.0-exp(-14.0*delta))
    for i in range(cloth_links.size()):
        var tail := float(i+1)/float(cloth_links.size())
        var link := cloth_links[i]
        var desired := Vector3((sin(phase*1.18-tail*1.7)*0.16+0.07)*tail*(0.12+gait*0.88)+0.14*tuck,-twist*tail*0.22-turn*0.010*tail,sin(phase*0.83-tail)*0.10*(0.10+gait*0.90)+bank*tail*0.35)
        var spring := (desired-link.rotation)*(75.0-20.0*tail)
        cloth_velocity[i] = (cloth_velocity[i]+spring*delta)*exp(-(10.0-3.0*tail)*delta)
        link.rotation += cloth_velocity[i]*delta
        link.rotation.x = clampf(link.rotation.x,-0.60,0.62)
        link.rotation.z = clampf(link.rotation.z,-0.48,0.48)

func _lowest_body(parent_frame: Node3D) -> float:
    var lowest := parent_frame.to_local(hips.global_position).y-0.15
    lowest = minf(lowest,parent_frame.to_local(head.to_global(Vector3(0,0.18,0))).y-0.18)
    lowest = minf(lowest,parent_frame.to_local(torso.to_global(Vector3(0,0.21,0))).y-0.20)
    for i in range(2):
        lowest = minf(lowest,parent_frame.to_local(shins[i].global_position).y-0.08)
        lowest = minf(lowest,parent_frame.to_local(boots[i].global_position).y-0.105)
        lowest = minf(lowest,parent_frame.to_local(upper_arms[i].global_position).y-0.12)
    return lowest

func _solve_leg(index: int, target_world: Vector3, normal: Vector3, pitch: float, frame_basis: Basis) -> void:
    var thigh := thighs[index]
    var shin := shins[index]
    var boot := boots[index]
    var target := hips.to_local(target_world)
    var offset := target-thigh.position
    var dir := offset.normalized() if offset.length_squared()>0.00001 else Vector3.DOWN
    var a := 0.43
    var b := 0.39
    var dist := clampf(offset.length(),0.055,a+b-0.006)
    # Knees bend forward, with gentle outward support.
    var pole := Vector3((-0.15 if index==0 else 0.15),0,-1)
    var perpendicular := pole-dir*pole.dot(dir)
    if perpendicular.length_squared()<0.00001:
        perpendicular = Vector3.RIGHT-dir*dir.x
    perpendicular = perpendicular.normalized()
    var proj := (a*a-b*b+dist*dist)/(2.0*dist)
    var mid := thigh.position+dir*proj+perpendicular*sqrt(maxf(0.0,a*a-proj*proj))
    var end := thigh.position+dir*dist
    var thigh_basis := _arm_basis((thigh.position-mid).normalized())
    var shin_basis := _arm_basis((mid-end).normalized())
    thigh.basis = thigh_basis
    shin.basis = thigh_basis.inverse()*shin_basis
    var up := normal.normalized() if normal.length_squared()>0.5 else Vector3.UP
    var forward := -frame_basis.z
    forward = (forward-up*forward.dot(up)).normalized()
    if forward.length_squared()<0.001:
        forward = Vector3.FORWARD
    var right := forward.cross(up).normalized()
    var foot_basis := Basis(right,up,-forward).rotated(right,pitch)
    boot.basis = shin.global_basis.inverse()*foot_basis
    foot_error = maxf(foot_error,boot.global_position.distance_to(target_world))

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
    var lifetime := 0.14 if equipped_weapon==0 else 0.19
    while not trail_frames.is_empty() and trail_frames[0]["age"]>lifetime:
        trail_frames.pop_front()
    if active:
        trail_frames.append({"points":points,"age":0.0})
    trail_mesh.clear_surfaces()
    if trail_frames.size()<2:
        return
    trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
    var tint := Color(0.50,0.81,1.0) if equipped_weapon==0 else Color(0.78,0.57,1.0)
    for j in range(1,trail_frames.size()):
        var a: PackedVector3Array = trail_frames[j-1]["points"]
        var b: PackedVector3Array = trail_frames[j]["points"]
        var alpha := (0.32+trail_strength*0.19)*pow(1.0-float(trail_frames[j-1]["age"])/lifetime,1.2)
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
    mat.roughness = 0.68
    mat.rim_enabled = true
    mat.rim = 0.38
    mat.rim_tint = 0.65
    mat.emission_enabled = true
    mat.emission = color*0.10
    mat.emission_energy_multiplier = 0.30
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
