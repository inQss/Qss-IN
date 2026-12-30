extends SceneTree
const Motion = preload("res://scripts/motion_profile.gd")
const Weapons = preload("res://scripts/weapon_moves.gd")
const Resonance = preload("res://scripts/combat_resonance.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, label: String) -> void:
    print(("PASS " if ok else "FAIL ")+label)
    if not ok: failures += 1

func frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func tap(action: String) -> void:
    Input.action_press(action)
    await frames(2)
    Input.action_release(action)
    await frames(2)

func _run() -> void:
    var scene = load("res://scenes/main.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    var player = scene.player
    var rig = player.rig
    await frames(12)
    var monotonic := true
    var last := 0.0
    var distance := 0.0
    for i in range(60):
        var now := Motion.roll_travel(float(i+1)/60.0)
        monotonic = monotonic and now>=last
        last = now
        distance += Motion.roll_speed(3.35,0.58,float(i)*0.58/60.0,0.58/60.0)*0.58/60.0
    check(monotonic and absf(distance-3.35)<0.001,"roll curve integrates to exact desired travel")
    check(Motion.roll_speed(3.35,0.58,0.26,0.016)>Motion.roll_speed(3.35,0.58,0.0,0.016)*4.0,"roll accelerates through tuck")
    check(not Motion.roll_iframe(0.0) and Motion.roll_iframe(0.4) and not Motion.roll_iframe(0.9),"roll invulnerability confined to committed middle")
    var origin: Vector3 = player.global_position
    Input.action_press("roll")
    await frames(2)
    Input.action_release("roll")
    var low := 2.0
    var floor_min := 2.0
    for i in range(40):
        await frames(1)
        if rig.last_motion=="roll":
            low = minf(low,rig.visual_roll_height)
            floor_min = minf(floor_min,rig._lowest_body(player.visual_root))
    var actual := Vector2(player.global_position.x-origin.x,player.global_position.z-origin.z).length()
    print("roll travel=",actual," min pelvis=",low," min floor=",floor_min)
    check(absf(actual-3.35)<0.25,"collision-aware roll covers expected distance in open space")
    check(low<0.72 and floor_min>=-0.01,"roll tucks low and keeps tracked body above floor")
    check(rig.rotation.length()<0.01 and rig.position.length()<0.01,"roll unfolds into upright stance")

    player.respawn(Vector3(0,0.96,16))
    await frames(10)
    Input.action_press("move_forward")
    var fixed := 0
    var max_steady_error := 0.0
    var max_sprint_error := 0.0
    var max_turn_error := 0.0
    var support_slip := 0.0
    var planted_start: int = rig.feet.plant_count
    var last_boot := Vector3.ZERO
    var last_anchor := Vector3.ZERO
    var last_support := false
    for i in range(90):
        if i==40: Input.action_press("sprint")
        if i==70:
            Input.action_release("move_forward")
            Input.action_press("move_right")
        await frames(1)
        if rig.feet.valid:
            var foot: Dictionary = rig.feet.feet[0]
            var boot: Vector3 = rig.boots[0].global_position
            if last_support and foot.support and last_anchor.distance_to(foot.anchor)<0.00001:
                fixed += 1
                support_slip = maxf(support_slip,boot.distance_to(last_boot))
            last_support = foot.support
            last_anchor = foot.anchor
            last_boot = boot
            if i>=15 and i<40: max_steady_error = maxf(max_steady_error,rig.foot_error)
            elif i>=50 and i<70: max_sprint_error = maxf(max_sprint_error,rig.foot_error)
            elif i>=70: max_turn_error = maxf(max_turn_error,rig.foot_error)
    Input.action_release("move_forward")
    Input.action_release("move_right")
    Input.action_release("sprint")
    await frames(25)
    print("foot errors walk=",max_steady_error," sprint=",max_sprint_error," turn=",max_turn_error," slip=",support_slip," fixed=",fixed," steps=",rig.feet.plant_count-planted_start)
    check(fixed>=12 and rig.feet.plant_count-planted_start>=4,"world-space support and alternating steps")
    check(max_steady_error<0.20 and max_sprint_error<0.28 and max_turn_error<0.35,"legs reach most planted targets through walk, sprint and turn")
    check(support_slip<0.14,"planted foot avoids major frame-to-frame skating")
    check(rig.cloth_links.size()==4 and rig.cloth_links[3].rotation.is_finite(),"four independently sprung cloth joints")

    player.respawn(Vector3(0,0.96,17))
    await frames(10)
    await tap("jump")
    var peak: float = player.global_position.y
    for i in range(45):
        if i==8: Input.action_press("jump")
        if i==10: Input.action_release("jump")
        await frames(1)
        peak = maxf(peak,player.global_position.y)
    check(peak>1.3 and peak<1.9 and player.is_on_floor(),"jump arcs and cannot double jump")
    Input.action_press("heavy_attack")
    await frames(41)
    check(player.heavy_charging and player.attack_timer<=0.0,"heavy windup holds before release")
    check(rig.weapon_energy>0.45,"charged blade visibly signals stored energy")
    Input.action_release("heavy_attack")
    await frames(4)
    check(player.attack_charge>0.6 and player.attack_move==Weapons.Move.HEAVY,"release converts charge to heavy attack")
    await frames(80)
    player.weapon_mode = Weapons.Weapon.TWINBLADE
    player.attack_move = Weapons.Move.LIGHT_1
    player.confirmed_attack = false
    player.confirm_weapon_contact()
    var saved_cadence: int = player.cadence
    player.confirm_weapon_contact()
    check(saved_cadence==1 and player.cadence==1 and player.impact_pause>0.0,"confirmed twin hit adds rhythm and hit pause once")
    var marks = Resonance.new()
    var target := scene.court.targets[0] as Node3D
    var id := target.get_instance_id()
    var first: Dictionary = marks.apply(id,Weapons.Weapon.SCYTHE,Weapons.Move.LIGHT_1,28.0,19.0)
    var second: Dictionary = marks.apply(id,Weapons.Weapon.SCYTHE,Weapons.Move.HEAVY,51.0,38.0,0.8)
    check(first.stacks==1 and second.effect=="fracture" and second.damage==63.0 and second.impact==53.0,"scythe charged heavy can break three resonance marks")
    marks.apply(id,Weapons.Weapon.SCYTHE,Weapons.Move.LIGHT_1,28.0,19.0)
    marks.tick(4.1)
    check(marks.marks.is_empty(),"target resonance expires")
    for i in range(30): scene.feedback.contact(target.global_position,"fracture",51.0,0)
    check(scene.feedback.get_child_count()==80,"bounded VFX pool under repeated impacts")
    scene.feedback.clear()
    check(scene.feedback.particles.all(func(p): return not p.node.visible),"feedback clears without orphan effects")
    print("MOTION SMOKE: ",failures," failures")
    quit(1 if failures else 0)
