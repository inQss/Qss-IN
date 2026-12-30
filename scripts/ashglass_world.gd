extends Node3D
## Dense, multi-level ORIGINAL world-design laboratory. All traversable
## surfaces are physical solids; no teleport between rooms or painted exits.
const Graph = preload("res://scripts/ashglass_topology.gd")
const Windows = preload("res://scripts/ashglass_windows.gd")
const START := Vector3(0,0.96,25)
const BELL_REST := Vector3(26,0.96,5)
const CURSE_CENTER := Vector3(-19,-5,-23)
const CURSE_RADIUS := 4.0
const LIGHT_WELLS := [Vector3(0,0,26),Vector3(-2,0,-1),Vector3(5,-5,-23),Vector3(26,0,5)]
var floors: Array[Material] = []
var stone: Material
var trim: Material
var glass_blue: Material
var glass_amber: Material
var glass_purple: Material
var gate_states: Dictionary = {}
var motes: Array[MeshInstance3D] = []
var rests: Array[Node3D] = []
var windows: Array[Node3D] = []
var time := 0.0
var ash_traces: Array[MeshInstance3D] = []

func _ready() -> void:
    floors = [_stone(Color(0.32,0.31,0.41)),_stone(Color(0.23,0.15,0.29)),_stone(Color(0.31,0.38,0.52))]
    stone = _stone(Color(0.26,0.27,0.37))
    trim = _mat(Color(0.55,0.48,0.57))
    glass_blue = _mat(Color(0.27,0.79,0.91),true)
    glass_amber = _mat(Color(0.94,0.58,0.25),true)
    glass_purple = _mat(Color(0.76,0.25,0.85),true)
    for room in Graph.ROOMS:
        _room(room)
    for link in Graph.LINKS:
        _link(link)
    _gate("bell_gate",Vector3(13.5,0,3),Vector3(1,0,0),5.0,Vector3(16,0,3))
    _gate("well_gate",Vector3(4,-0.75,-9.5),Vector3(0,0,-1),5.0,Vector3(4,-1.7,-11.4))
    _architecture()
    _curse_field()
    _support_architecture()
    _rest(0,LIGHT_WELLS[0],glass_amber)
    _rest(1,LIGHT_WELLS[3],glass_blue)
    _light_pool(LIGHT_WELLS[1],glass_blue)
    _light_pool(LIGHT_WELLS[2],glass_amber)

func _process(delta: float) -> void:
    time += delta
    for i in motes.size():
        var node := motes[i]
        var angle := TAU*float(i)/float(motes.size())+time*0.28
        var radius := 2.2+sin(time*0.55+i*1.8)*1.25
        node.position = CURSE_CENTER+Vector3(cos(angle)*radius,0.22+fposmod(time*0.48+i*0.37,2.1),sin(angle)*radius)
        node.rotation.y = time*0.7+i

func _stone(color: Color) -> ShaderMaterial:
    var result := ShaderMaterial.new()
    result.shader = preload("res://shaders/court_stone.gdshader")
    result.set_shader_parameter("court_color",color)
    result.set_shader_parameter("forum_color",color)
    result.set_shader_parameter("block_scale",0.86)
    result.set_shader_parameter("weathering",0.18)
    result.set_shader_parameter("fine_surface_detail",0.75)
    return result

func _mat(color: Color, unlit: bool = false) -> StandardMaterial3D:
    var result := StandardMaterial3D.new()
    result.albedo_color = color
    result.roughness = 0.81
    if unlit: result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return result

func _box(title: String, at: Vector3, dimensions: Vector3, mat: Material, collision: bool = false, rotation_basis: Basis = Basis.IDENTITY, parent: Node3D = self) -> Node3D:
    var anchor: Node3D = StaticBody3D.new() if collision else Node3D.new()
    anchor.name = title
    parent.add_child(anchor)
    anchor.position = at
    anchor.basis = rotation_basis
    var shape := BoxMesh.new()
    shape.size = dimensions
    var model := MeshInstance3D.new()
    model.mesh = shape
    model.material_override = mat
    anchor.add_child(model)
    if collision:
        var body := anchor as StaticBody3D
        body.collision_layer = 1
        body.collision_mask = 0
        var box := BoxShape3D.new()
        box.size = dimensions
        var col := CollisionShape3D.new()
        col.shape = box
        body.add_child(col)
    return anchor

func _room(room: Dictionary) -> void:
    var center: Vector3 = room.center
    var size: Vector2 = room.size
    var half := size*0.5
    _box("Room_"+room.id,center-Vector3.UP*0.40,Vector3(size.x,0.80,size.y),floors[room.tone],true)
    # Generate parapets from graph openings. A link can never silently meet
    # a rail; each genuine connecting endpoint cuts an opening of its width.
    for axis in [0,2]:
        for side in [-1.0,1.0]:
            var fixed: float = center[axis]+side*(half.x if axis==0 else half.y)
            var moving := 2 if axis==0 else 0
            var extent := half.y if axis==0 else half.x
            var begin: float = center[moving]-extent
            var finish: float = center[moving]+extent
            var gaps: Array[Vector2] = []
            for link in Graph.LINKS:
                if link.a!=room.id and link.b!=room.id: continue
                var p: Vector3 = link.from if link.a==room.id else link.to
                if absf(p[axis]-fixed)<0.02:
                    gaps.append(Vector2(p[moving]-float(link.width)*0.5-0.18,p[moving]+float(link.width)*0.5+0.18))
            gaps.sort_custom(func(a,b): return a.x<b.x)
            for gap in gaps:
                _rail_segment(axis,fixed,begin,minf(finish,gap.x),center.y)
                begin = maxf(begin,gap.y)
            _rail_segment(axis,fixed,begin,finish,center.y)
    # A pulse of distinctive colored masonry at the corners, not a maze of
    # identical rooms. These low caps never obstruct a route opening.
    for x in [-1.0,1.0]:
        for z in [-1.0,1.0]:
            var p := center+Vector3(x*(half.x-0.34),1.0,z*(half.y-0.34))
            _box("CornerFinial",p,Vector3(0.42,0.32,0.42),glass_purple if room.tone==1 else (glass_blue if room.tone==2 else trim))

func _rail_segment(axis: int,fixed: float,start: float,finish: float,y: float) -> void:
    var length := finish-start
    if length<0.24: return
    var at := Vector3(fixed,y+0.49,(start+finish)*0.5) if axis==0 else Vector3((start+finish)*0.5,y+0.49,fixed)
    var size := Vector3(0.37,0.98,length) if axis==0 else Vector3(length,0.98,0.37)
    _box("Parapet",at,size,stone,true)
    size.y = 0.11
    _box("ParapetCap",at+Vector3.UP*0.51,size+Vector3(0.04,0,0.04),trim)

func _link(link: Dictionary) -> void:
    var a: Vector3 = link.from
    var b: Vector3 = link.to
    var direction := (b-a).normalized()
    var right := Vector3.UP.cross(direction).normalized()
    var up := direction.cross(right).normalized()
    var frame := Basis(right,up,direction)
    var width: float = link.width
    var length := a.distance_to(b)+0.13
    var mid := a.lerp(b,0.5)
    _box("Link_"+link.a+"_"+link.b,mid-up*0.30,Vector3(width,0.60,length),floors[Graph.room(link.b).tone],true,frame)
    for side in [-1.0,1.0]:
        var edge: Vector3 = mid+right*side*(width*0.5-0.10)
        _box("WalkRail",edge+up*0.44,Vector3(0.24,0.88,length),stone,true,frame)
        _box("WalkCap",edge+up*0.91,Vector3(0.28,0.09,length),trim,false,frame)
    # Visible structural ribs beneath suspended paths, not collision hazards.
    if minf(a.y,b.y)>4.5:
        for i in range(1,5):
            var p := a.lerp(b,float(i)/5.0)-Vector3.UP*0.72
            _box("BridgeRib",p,Vector3(width+0.40,0.38,0.30),trim,false,frame)

func _gate(id: String,floor_at: Vector3,normal: Vector3,width: float,lever: Vector3) -> void:
    var frame := Basis(Vector3.UP.cross(normal).normalized(),Vector3.UP,normal)
    var body := StaticBody3D.new()
    body.name = id
    add_child(body)
    body.position = floor_at+Vector3.UP*1.7
    body.basis = frame
    body.collision_layer = 1
    body.collision_mask = 0
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(width,3.8,0.52)
    collision.shape = shape
    body.add_child(collision)
    for i in range(11):
        var x := lerpf(-width*0.5+0.10,width*0.5-0.10,float(i)/10.0)
        _box("GateBar",Vector3(x,0,0),Vector3(0.17,3.8,0.32),trim,false,Basis.IDENTITY,body)
    for y in [-1.45,0.0,1.55]:
        _box("GateCrossbar",Vector3(0,y,0),Vector3(width,0.26,0.39),stone,false,Basis.IDENTITY,body)
    var sign := _box("Latch",lever+Vector3(1.48,0.55,0),Vector3(0.24,1.1,0.24),glass_amber)
    # Center of the interaction, nearer the walkable lane than the visual latch.
    gate_states[id] = {"body":body,"closed_y":body.position.y,"floor":floor_at,"normal":normal,"lever":lever,"sign":sign,"open":false,"tween":null}

func _can_open(state: Dictionary,where: Vector3) -> bool:
    var delta: Vector3 = where-state.floor
    return delta.dot(state.normal)>0.42 and where.distance_to((state.lever as Vector3)+Vector3.UP*0.96)<2.7

func open_gate(id: String,where: Vector3) -> bool:
    if not gate_states.has(id): return false
    var state: Dictionary = gate_states[id]
    if state.open or not _can_open(state,where): return false
    state.open = true
    state.sign.hide()
    # Raise actual masonry on a short physical tween. Collision remains
    # until the moving gate has cleared the lane.
    var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
    state.tween = tween
    tween.tween_property(state.body,"position:y",float(state.closed_y)+4.2,0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
    tween.tween_callback(func(): state.body.collision_layer = 0)
    return true

func open_ids() -> Array[String]:
    var result: Array[String] = []
    for key in gate_states:
        if gate_states[key].open: result.append(key)
    return result

func interaction_at(where: Vector3) -> String:
    for key in gate_states:
        var state: Dictionary = gate_states[key]
        if state.open: continue
        if _can_open(state,where): return "F / Y · Raise the latch"
        if where.distance_to((state.floor as Vector3)+Vector3.UP*0.95)<2.4: return "Sealed from the far side"
    for i in rests.size():
        if where.distance_to(rests[i].global_position+Vector3.UP*0.95)<2.2:
            return "F / Y · Rest at the glass lantern"
    return ""

func interact(where: Vector3) -> Dictionary:
    for key in gate_states:
        if open_gate(key,where): return {"message":"A familiar road opens","checkpoint":-1}
    for i in rests.size():
        if where.distance_to(rests[i].global_position+Vector3.UP*0.95)<2.2:
            return {"message":"The colored light lifts the Ash Veil","checkpoint":i}
    return {"message":"","checkpoint":-1}

func reset_gates() -> void:
    for state in gate_states.values():
        if state.tween != null and state.tween.is_valid(): state.tween.kill()
        state.tween = null
        state.open = false
        state.body.position.y = state.closed_y
        state.body.collision_layer = 1
        state.sign.show()

func in_curse(where: Vector3) -> bool:
    return absf(where.y-(CURSE_CENTER.y+0.95))<1.6 and Vector2(where.x-CURSE_CENTER.x,where.z-CURSE_CENTER.z).length()<=CURSE_RADIUS

func in_light(where: Vector3) -> bool:
    for p in LIGHT_WELLS:
        if where.distance_to(p+Vector3.UP*0.95)<2.2: return true
    return false

func _rest(index: int,at: Vector3,material: Material) -> void:
    var rest := Node3D.new()
    rest.name = "RestLantern"+str(index)
    add_child(rest)
    rest.position = at
    _box("Plinth",Vector3(0,0.16,0),Vector3(0.8,0.32,0.8),stone,false,Basis.IDENTITY,rest)
    _box("Glass",Vector3(0,0.58,0),Vector3(0.32,0.60,0.32),material,false,Basis(Vector3.UP,PI*0.25),rest)
    _box("Crown",Vector3(0,0.94,0),Vector3(0.52,0.14,0.52),trim,false,Basis.IDENTITY,rest)
    rests.append(rest)
    _light_pool(at,material)

func _light_pool(at: Vector3,material: Material) -> void:
    # Painted geometry is a deliberately stylized approximation of stained
    # light (not true projected transparent shadow). It remains visible in ASCII.
    for i in range(8):
        var angle := TAU*float(i)/8.0
        _box("LightShard",at+Vector3(cos(angle)*0.88,0.022,sin(angle)*0.88),Vector3(0.16,0.028,0.56),material,false,Basis(Vector3.UP,-angle+PI*0.5))
    var lamp := OmniLight3D.new()
    lamp.light_color = Color(0.45,0.75,1.0) if material==glass_blue else Color(1.0,0.56,0.29)
    lamp.light_energy = 0.65
    lamp.omni_range = 5.2
    add_child(lamp)
    lamp.position = at+Vector3.UP*1.0

func _curse_field() -> void:
    for i in range(24):
        var angle := TAU*float(i)/24.0
        _box("AshBoundary",CURSE_CENTER+Vector3(cos(angle)*CURSE_RADIUS,0.045,sin(angle)*CURSE_RADIUS),Vector3(0.09,0.05,0.43),glass_purple,false,Basis(Vector3.UP,-angle))
    var mesh := PrismMesh.new()
    mesh.size = Vector3(0.13,0.27,0.10)
    for i in range(18):
        var mote := MeshInstance3D.new()
        mote.mesh = mesh
        mote.material_override = glass_purple
        mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(mote)
        motes.append(mote)
    for i in range(3):
        var trace := MeshInstance3D.new()
        trace.name = "CarriedAshTrace"
        trace.mesh = mesh
        trace.material_override = glass_purple
        trace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(trace)
        trace.hide()
        ash_traces.append(trace)

func show_player_curse(where: Vector3,exposure: float) -> void:
    # A lingering curse stays readable without adding another HUD meter.
    for i in ash_traces.size():
        var node := ash_traces[i]
        node.visible = exposure>0.20
        if not node.visible: continue
        var angle := time*2.7+TAU*float(i)/ash_traces.size()
        node.global_position = where+Vector3(cos(angle)*0.46,-0.25+sin(time*2.0+i)*0.20,sin(angle)*0.46)
        node.scale = Vector3.ONE*lerpf(0.35,0.80,exposure)
        node.rotation.y = -angle

func _architecture() -> void:
    # A single large landmark readable from the entry, cloister and high
    # walk. Its silhouette is unmistakable without icons or minimap.
    windows.append(Windows.build(self,Vector3(-2.1,4.35,-5.7),3.0,0.0,0))
    windows.append(Windows.build(self,Vector3(28.2,3.05,2.0),1.65,PI*0.5,3))
    windows.append(Windows.build(self,Vector3(-20,8.2,28.5),1.9,0.0,1))
    windows.append(Windows.build(self,Vector3(7,-2.2,-26.7),1.5,0.0,4))
    _box("BellRoseBase",Vector3(28.2,0.70,2.0),Vector3(0.64,1.40,3.15),stone,true)
    _box("RidgeRoseBase",Vector3(-20,5.65,28.5),Vector3(3.60,1.30,0.62),stone,true)
    _box("CisternRoseBase",Vector3(7,-4.35,-26.7),Vector3(2.85,1.30,0.62),stone,true)
    _box("RoseBase",Vector3(-2.1,0.67,-5.7),Vector3(5.5,1.34,0.74),stone,true)
    for x in [-5.4,1.2]:
        _box("RosePillar",Vector3(x,3.65,-5.7),Vector3(0.55,7.30,0.62),stone,true)
        _box("RoseCapital",Vector3(x,7.28,-5.7),Vector3(0.90,0.42,0.84),trim)
        _box("RoseFinial",Vector3(x,7.77,-5.7),Vector3(0.23,0.68,0.25),glass_blue)
    # A fork you can read before committing: cold upper stones, violet
    # below. Two distinct angled portal profiles are built from real geometry.
    _arch(Vector3(-20,0,-2.8),0.0,5.0,4.6,glass_purple)
    _arch(Vector3(-20,0,6.6),0.0,5.0,4.6,glass_blue)
    _arch(Vector3(24,0,7.8),0.0,5.0,4.8,glass_blue)
    _arch(Vector3(0,0,15.2),0.0,6.3,4.8,glass_amber)
    # Layered buttresses and distant spires are cosmetic silhouette geometry
    # off the walkable routes; they do not fake explorable doors.
    for i in range(9):
        var x := -43.0+float(i)*10.4
        var z := -40.0+sin(float(i)*1.6)*6.0
        var height := 9.0+float((i*7)%6)*1.7
        _box("DistantButtress",Vector3(x,-8+height*0.5,z),Vector3(3.2,height,3.0),stone)
        _box("DistantCrown",Vector3(x,-8+height+0.9,z),Vector3(1.6,1.8,1.6),stone,false,Basis(Vector3.UP,PI*0.25))
    # Colored floor shards below the main rose, broad enough to survive ASCII.
    var shards := [glass_blue,glass_purple,glass_amber]
    for i in range(9):
        _box("RoseRefraction",Vector3(-4.8+float(i)*0.64,0.025,-3.0+sin(float(i)*1.1)*0.65),Vector3(0.30,0.03,1.9),shards[i%3],false,Basis(Vector3.UP,0.18*float(i-4)))

func _support_architecture() -> void:
    # Shared vertical masonry makes the levels look like one structure
    # rather than independent floating slabs. Below-ground piers are decor.
    for room in Graph.ROOMS:
        var c: Vector3 = room.center
        if room.tone==2:
            for x in [-1.0,1.0]:
                var at := c+Vector3(x*(float(room.size.x)*0.5-0.18),-2.85,0)
                _box("HighButtress",at,Vector3(0.44,4.14,float(room.size.y)*0.80),stone,true)
        elif room.tone==1:
            for x in [-1.0,1.0]:
                var at := c+Vector3(x*(float(room.size.x)*0.37),-3.0,0)
                _box("FoundationPillar",at,Vector3(2.0,5.2,float(room.size.y)*0.75),stone)
        else:
            for x in [-1.0,1.0]:
                var at := c+Vector3(x*(float(room.size.x)*0.39),-2.0,0)
                _box("Pier",at,Vector3(1.0,3.2,float(room.size.y)*0.72),stone)
    # The crypt feels compressed and enclosed; the rookery is exposed sky.
    for x in [-25.7,-14.3]:
        if x> -20.0:
            for z in [-27.1,-19.0]:
                _box("ScriptoriumWall",Vector3(x,-3.35,z),Vector3(0.40,3.3,1.65),stone,true)
        else:
            _box("ScriptoriumWall",Vector3(x,-3.35,-23),Vector3(0.40,3.3,8.5),stone,true)
    _box("ScriptoriumBack",Vector3(-20,-3.0,-27.72),Vector3(11.9,4.0,0.39),stone,true)
    for z in [-25.9,-20.4]:
        _arch(Vector3(-20,-5,z),0.0,10.8,4.3,glass_purple)
    for x in [-24.3,-21.5,-18.5,-15.7]:
        _box("VaultRib",Vector3(x,-0.65,-23),Vector3(0.28,0.36,8.5),trim)
    for x in [20.0,28.0]:
        _box("RookeryObelisk",Vector3(x,7.0,27.75),Vector3(0.55,4.0,0.55),stone,true)
        _box("RookeryRune",Vector3(x,9.12,27.75),Vector3(0.27,0.24,0.27),glass_blue)
    # Distinct bell silhouette visible from both routes.
    var bell := Node3D.new()
    bell.name = "BellLandmark"
    add_child(bell)
    bell.position = Vector3(24,0,-0.7)
    for step in range(5):
        var radius := lerpf(1.35,0.57,float(step)/4.0)
        var mesh := CylinderMesh.new()
        mesh.top_radius = radius*0.84
        mesh.bottom_radius = radius
        mesh.height = 0.50
        mesh.radial_segments = 24
        var band := MeshInstance3D.new()
        band.mesh = mesh
        band.material_override = trim if step==0 else stone
        bell.add_child(band)
        band.position.y = 3.2+float(step)*0.48
    for side in [-1.0,1.0]:
        _box("BellStand",Vector3(24+side*2.65,2.4,-0.7),Vector3(0.35,4.8,0.36),stone,true)
    _box("BellCross",Vector3(24,5.1,-0.7),Vector3(5.8,0.40,0.45),trim)

func _arch(at: Vector3,yaw: float,width: float,height: float,accent: Material) -> void:
    var root := Node3D.new()
    root.name = "RibbedPortal"
    add_child(root)
    root.position = at
    root.rotation.y = yaw
    for side in [-1.0,1.0]:
        _box("RibPillar",Vector3(side*width*0.5,1.45,0),Vector3(0.46,2.9,0.62),stone,false,Basis.IDENTITY,root)
        var a := Vector3(side*width*0.5,2.85,0)
        var b := Vector3(0,height,0)
        var v := b-a
        var basis := Basis(Vector3(0,0,1),v.normalized(),Vector3(0,0,1).cross(v.normalized()))
        _box("Rib",a.lerp(b,0.5),Vector3(0.50,v.length()+0.16,0.38),trim,false,basis,root)
        _box("SignalGlass",Vector3(side*width*0.49,2.65,-0.36),Vector3(0.24,0.85,0.16),accent,false,Basis.IDENTITY,root)
