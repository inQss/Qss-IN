extends SceneTree
const Graph = preload("res://scripts/ashglass_topology.gd")
const Curse = preload("res://scripts/ashglass_curse.gd")
var failures := 0

func _initialize() -> void: call_deferred("_run")
func check(ok: bool,label: String) -> void:
    print(("PASS " if ok else "FAIL ")+label)
    if not ok: failures+=1
func frames(n: int) -> void:
    for i in range(n): await physics_frame

func walk(player,point: Vector3,max_frames: int = 550) -> bool:
    # Drive real player movement through world geometry, no teleporting
    # between route landmarks. Reorient camera, then hold forward.
    Input.action_press("move_forward")
    var reached := false
    for i in range(max_frames):
        var offset: Vector3 = point-player.global_position
        offset.y = 0.0
        if offset.length()<0.52:
            reached = absf(player.global_position.y-point.y)<1.15
            break
        player.yaw = atan2(-offset.x,-offset.z)
        player.rotation.y = player.yaw
        await physics_frame
        if player.dead or player.global_position.y<-10.0: break
    Input.action_release("move_forward")
    await frames(10)
    if not reached: print("route obstruction: ",player.global_position," → ",point)
    return reached

func _run() -> void:
    var closed := Graph.distances("refuge")
    var opened := Graph.distances("refuge",["bell_gate","well_gate"])
    check(Graph.ROOMS.size()==10 and Graph.LINKS.size()==12,"ten places, twelve explicit physical connections")
    check(closed.size()==10,"all rooms reachable before shortcut unlock")
    check(opened.bell<closed.bell*0.58 and opened.cistern<closed.cistern*0.68,"both shortcuts substantially shorten return paths")
    var lower: Array[String] = ["refuge","nave","cloister","crypt","cistern","well","bell"]
    var upper: Array[String] = ["refuge","nave","cloister","ridge","overlook","aviary","bell"]
    print("distance lower=",Graph.route_length(lower)," upper=",Graph.route_length(upper)," open shortcut=",opened.bell)
    check(absf(Graph.route_length(lower)-Graph.route_length(upper))>1.0,"two different route lengths")
    var scene = load("res://scenes/ashglass_lab.tscn").instantiate()
    root.add_child(scene)
    current_scene = scene
    var w = scene.world
    var p = scene.player
    for enemy in scene.encounters.enemies: enemy.enabled = false
    await frames(15)
    check(p.is_on_floor() and absf(p.global_position.y-0.925)<0.10,"player spawns in refuge on physical floor")
    var floor_samples := 0
    var samples_valid := true
    for room in Graph.ROOMS:
        var at: Vector3 = room.center
        var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.35,at-Vector3.UP*0.45,1)
        var hit: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(ray)
        samples_valid = samples_valid and not hit.is_empty() and absf((hit.get("position",Vector3.INF) as Vector3).y-at.y)<0.08
        floor_samples+=1
    for link in Graph.LINKS:
        for t in [0.20,0.50,0.80]:
            var at: Vector3 = (link.from as Vector3).lerp(link.to,t)
            var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.30,at-Vector3.UP*0.45,1)
            var hit: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(ray)
            samples_valid = samples_valid and not hit.is_empty() and absf((hit.get("position",Vector3.INF) as Vector3).y-at.y)<0.12
            floor_samples+=1
    check(samples_valid,"all %d floor/ramp samples match actual collision" % floor_samples)
    check(not w.open_gate("bell_gate",Vector3(12,0.96,3)) and not w.open_gate("well_gate",Vector3(4,0.96,-8)),"no shortcut opens from near side")
    var blocked := PhysicsRayQueryParameters3D.create(Vector3(11,1.0,3),Vector3(16,1.0,3),1)
    check(not w.get_world_3d().direct_space_state.intersect_ray(blocked).is_empty(),"bell gate physically blocks the lane")
    check(w.windows.size()==4 and w.windows[0].get_node("ColoredPanes").mesh.get_surface_count()==1,"four generated radial stained windows")
    check(scene.ravens.birds.size()==6 and scene.ravens.find_children("*","CollisionObject3D",true,false).is_empty(),"six articulated nonblocking birds")
    var starts: Array[Vector3] = []
    for bird in scene.ravens.birds: starts.append(bird.node.position)
    # Force one flight to verify that motion stays bounded and reaches its perch.
    var bird: Dictionary = scene.ravens.birds[0]
    scene.ravens._takeoff(bird)
    for i in range(100): scene.ravens._process(0.1)
    check(bird.node.position.is_finite() and bird.node.position.distance_to(starts[0])>2.0,"raven follows an authored flight and landing path")

    # Lower route: real movement, including two slopes, returns through gate.
    var lower_ok := true
    for where in [Vector3(0,0.96,2),Vector3(-20,0.96,2),Vector3(-20,-4.04,-23),Vector3(5,-4.04,-23),Vector3(24,-4.04,-23),Vector3(24,0.96,3),Vector3(16,0.96,3)]:
        if not await walk(p,where):
            lower_ok = false
            break
    check(lower_ok,"lower branch walkable end-to-end including descents and ascent")
    check(w.open_gate("bell_gate",p.global_position),"far-side latch opens after reaching Bell Court")
    await frames(5)
    check(w.gate_states["bell_gate"].body.collision_layer==1,"opening gate remains a collider during the lift")
    await frames(40)
    check(w.get_world_3d().direct_space_state.intersect_ray(blocked).is_empty(),"raised gate clears actual collision")
    check(await walk(p,Vector3(0,0.96,3)),"physical return to familiar nave via shortcut")

    p.respawn(w.START)
    w.reset_gates()
    await frames(10)
    var upper_ok := true
    for where in [Vector3(0,0.96,2),Vector3(-20,0.96,2),Vector3(-20,5.96,24),Vector3(0,5.96,24),Vector3(24,5.96,24),Vector3(24,0.96,3)]:
        if not await walk(p,where):
            upper_ok = false
            break
    check(upper_ok,"upper branch physically traverses bridge above refuge and descends")
    check(w.open_gate("bell_gate",Vector3(16,0.96,3)),"both routes can converge at shared shortcut")

    p.respawn(Vector3(5,-4.04,-23))
    await frames(10)
    check(await walk(p,Vector3(4,-2.36,-14)) and await walk(p,Vector3(4,-0.74,-11.4)),"second shortcut reached by actual ramp from below")
    check(w.open_gate("well_gate",p.global_position),"lower shortcut opens from cistern side")
    check(await walk(p,Vector3(4,0.96,-7.2)),"second open shortcut climbs directly to nave")

    p.respawn(w.CURSE_CENTER+Vector3.UP*0.96)
    await frames(220)
    check(scene.curse.exposure>0.95 and p.stamina_regen<scene.baseline_regen*0.65,"field builds a visible-region curse and slows regeneration")
    check(p.health==p.max_health,"curse does not cause hidden health damage")
    check(w.ash_traces.all(func(trace): return trace.visible),"carried curse visible on character without new HUD bar")
    p.respawn(Vector3(5,-4.04,-23))
    await frames(75)
    check(scene.curse.exposure<0.05 and is_equal_approx(p.stamina_regen,scene.baseline_regen),"colored-light well removes curse and restores regeneration")
    check(w.ash_traces.all(func(trace): return not trace.visible),"curse trace disappears after cleansing")
    p.respawn(w.BELL_REST)
    await frames(10)
    scene._interact()
    check(scene.checkpoint==1 and p.relic_owned,"bell lantern establishes in-session checkpoint, magic enabled for lab")
    scene.respawn_at_checkpoint()
    await frames(10)
    check(p.global_position.distance_to(w.BELL_REST)<0.2 and w.open_ids().size()==2,"death-style return preserves unlocked paths")
    scene.reset_lab()
    await frames(10)
    check(w.open_ids().is_empty() and scene.checkpoint==0,"explicit new exploration resets gates and checkpoint")
    check(scene.hud.resources.get_child_count()==6 and scene.get_node("AsciiEffect").layer_count==5,"same minimal HUD and five-layer renderer")
    print("ASHGLASS SMOKE: ",failures," failures")
    quit(1 if failures else 0)
