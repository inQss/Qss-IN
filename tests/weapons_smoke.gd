extends SceneTree
const Weapons = preload("res://scripts/weapon_moves.gd")
const Contact = preload("res://scripts/weapon_contact.gd")
var failures := 0
func _initialize() -> void: call_deferred("_run")
func check(ok: bool, label: String) -> void:
    print(("PASS " if ok else "FAIL ")+label)
    if not ok: failures += 1
func frames(n: int) -> void:
    for i in range(n): await physics_frame
func tap(action: StringName) -> void:
    Input.action_press(action)
    await frames(2)
    Input.action_release(action)
    await frames(2)
func _run() -> void:
    var scene = load("res://scenes/main.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    var p = scene.player
    var rig = p.rig
    var c = scene.court
    await frames(12)
    check(p.weapon_mode==0 and rig.weapon_models[0].visible and not rig.weapon_models[1].visible,"Twinblade equipped at start")
    check(InputMap.has_action("heavy_attack") and InputMap.has_action("roll") and not InputMap.has_action("glide_dash"),"heavy attack and roll registered; pirouette gone")
    check(Weapons.edges(0).size()==4 and Weapons.edges(1).size()==6,"distinct twin edges and curved scythe segments")
    check(Weapons.profile(0,0)[0]<Weapons.profile(1,0)[0] and Weapons.profile(0,0)[3]<Weapons.profile(1,0)[3],"twinblade faster and lower stamina cost")
    check(Weapons.profile(0,0)[4]<Weapons.profile(1,0)[4],"scythe heavier impact")
    await tap("weapon_swap")
    check(p.weapon_mode==1 and not p.relic_owned and rig.weapon_models[1].visible,"scythe available immediately without relic")
    await tap("weapon_swap")
    check(p.weapon_mode==0,"swap back to twinblade")
    p.respawn(Vector3(-4.3,0.96,1.35))
    await frames(15)
    var before: int = c.hits
    await tap("attack")
    check(p.attack_move==Weapons.Move.LIGHT_1 and p.attack_timer>0.0 and c.hits==before,"windup does not hit")
    await frames(22)
    check(c.hits==before+1,"twinblade swept cutting edges hit training target exactly once")
    check(p.cadence==1 and p.confirmed_attack,"real twinblade hit activates cadence")
    check(scene.feedback.particles.any(func(particle): return particle.node.visible),"real swept strike emits pooled world feedback")
    var held_error: float = rig.grip_error
    await frames(10)
    await tap("attack")
    check(p.attack_move==Weapons.Move.LIGHT_2 and p.attack_timer>0.0,"second chain starts within combo window")
    await frames(40)
    await tap("attack")
    check(p.attack_move==Weapons.Move.LIGHT_3,"third distinct chain animation")
    await frames(60)
    p.respawn(Vector3(-4.3,0.96,1.62))
    p.weapon_mode = 1
    await frames(12)
    before = c.hits
    await tap("attack")
    await frames(55)
    check(c.hits==before+1,"scythe contacts once using curved blade")
    check(not scene.resonance.marks.is_empty(),"real scythe hit applies per-target resonance")
    check(held_error<0.035 and rig.grip_error<0.035,"both hands stay aligned to grip")
    await frames(30)
    await tap("heavy_attack")
    check(p.attack_move==Weapons.Move.HEAVY and p.attack_timer>0.0,"heavy attack uses separate profile")
    check(not p._begin_attack(0,Vector3.ZERO),"cannot start second attack during commitment")
    await frames(85)
    p.respawn(Vector3(0,0.96,5))
    await frames(10)
    await tap("roll")
    await frames(36)
    await tap("attack")
    check(p.attack_move==Weapons.Move.ROLLING and p.attack_timer>0.0,"roll counter available in recovery")
    await frames(65)
    p.respawn(Vector3(0,0.96,5))
    await frames(10)
    await tap("jump")
    await frames(5)
    await tap("attack")
    check(p.attack_move==Weapons.Move.JUMPING and p.air_attack_used,"jump attack recognized")
    await frames(65)
    p.respawn(Vector3(0,0.96,5))
    await frames(10)
    Input.action_press("move_forward")
    Input.action_press("sprint")
    await frames(15)
    await tap("attack")
    check(p.attack_move==Weapons.Move.RUNNING,"sprint attack recognized")
    Input.action_release("sprint")
    Input.action_release("move_forward")
    await frames(70)
    p.respawn(Vector3(0,0.96,5))
    await frames(12)
    p.idle_time = 14.94
    await frames(8)
    check(p.idle_gesture_time>=0.0 and p.idle_index==0,"idle gesture begins after fifteen seconds")
    await frames(210)
    check(p.idle_gesture_time<0.0 and p.idle_index==1,"idle gesture completes and queues a different gesture")
    p.idle_time = 15.0
    await frames(2)
    await tap("move_right")
    check(p.idle_gesture_time<0.0 and p.idle_time<1.0,"input immediately interrupts idle gesture")
    # Pure contact test: crossing between endpoint samples is still detected.
    var a := PackedVector3Array([Vector3(-1,0,-0.5),Vector3(-1,0,0.5)])
    var b := PackedVector3Array([Vector3(1,0,-0.5),Vector3(1,0,0.5)])
    check(Contact.touches(a,b,Vector3.ZERO,0.25,1.5),"sweep detects crossing between physics ticks")
    check(not Contact.touches(a,b,Vector3(0,0,3),0.25,1.5),"sweep rejects distant target")
    check(not Contact.clear_path(p.get_world_3d(),Vector3(4.9,1.0,13.2),Vector3(4.9,1.0,10.8)),"existing masonry blocks a weapon hit")
    # Sample the original procedural pose paths for all moves and both grips.
    var max_gap := 0.0
    var valid_paths := true
    for weapon in range(2):
        for move in range(7):
            for j in range(13):
                rig.pose(1.0/60.0,0.0,0.0,0.0,"normal",0.0,true,float(j)/12.0,weapon,move)
                max_gap = maxf(max_gap,rig.grip_error)
                for point in rig.cutting_edges():
                    valid_paths = valid_paths and point.is_finite()
    check(valid_paths and max_gap<0.035,"all fourteen original move paths maintain finite blades and two-hand grip")
    rig.equip_weapon(p.weapon_mode)
    print("WEAPONS SMOKE: ",failures," failures")
    quit(1 if failures else 0)
