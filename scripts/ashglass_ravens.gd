extends Node3D
## Six small original articulated silhouettes. Perches are placed at actual
## entrances and overlooks, so flight can suggest routes without quest icons.
const ROUTES := [
    [Vector3(-3.15,3.10,15.2),Vector3(-5.4,7.99,-5.7),Vector3(-22.5,3.25,-2.8)],
    [Vector3(3.15,3.10,15.2),Vector3(1.2,8.0,-5.7),Vector3(-17.5,3.25,6.6)],
    [Vector3(-22.5,3.24,-2.8),Vector3(-25.65,-4.0,-27.65),Vector3(4.5,-0.6,-26.7)],
    [Vector3(-17.5,3.24,6.6),Vector3(-20,10.45,28.5),Vector3(0,6.14,20.4)],
    [Vector3(21.5,3.24,7.8),Vector3(28.65,6.15,28.65),Vector3(0,6.14,27.6)],
    [Vector3(-5.4,7.99,-5.7),Vector3(28.2,5.0,2.0),Vector3(26.5,3.25,7.8)]
]
var birds: Array[Dictionary] = []
var player: Node3D
var time := 0.0
var plumage: StandardMaterial3D
var wing_color: StandardMaterial3D
var beak: StandardMaterial3D

func _ready() -> void:
    plumage = _material(Color(0.055,0.065,0.105))
    wing_color = _material(Color(0.10,0.12,0.19))
    beak = _material(Color(0.30,0.29,0.39))
    for i in ROUTES.size():
        var bird := Node3D.new()
        bird.name = "Raven"+str(i+1)
        add_child(bird)
        bird.position = ROUTES[i][0]
        _mesh(bird,PackedVector3Array([
            Vector3(0,0.13,-0.24),Vector3(-0.15,0,-0.02),Vector3(0,-0.12,0.03),
            Vector3(0,0.13,-0.24),Vector3(0,-0.12,0.03),Vector3(0.15,0,-0.02),
            Vector3(0,0.13,-0.24),Vector3(0.15,0,-0.02),Vector3(0,0.05,0.28),
            Vector3(0,0.13,-0.24),Vector3(0,0.05,0.28),Vector3(-0.15,0,-0.02),
            Vector3(-0.15,0,-0.02),Vector3(0,0.05,0.28),Vector3(0,-0.12,0.03),
            Vector3(0.15,0,-0.02),Vector3(0,-0.12,0.03),Vector3(0,0.05,0.28),
            Vector3(-0.08,0,0.20),Vector3(0.08,0,0.20),Vector3(0,0.02,0.58)
        ]),plumage)
        _mesh(bird,PackedVector3Array([
            Vector3(-0.055,0.06,-0.19),Vector3(0.055,0.06,-0.19),Vector3(0,0.025,-0.39),
            Vector3(-0.055,0.06,-0.19),Vector3(0,-0.01,-0.19),Vector3(0,0.025,-0.39),
            Vector3(0.055,0.06,-0.19),Vector3(0,0.025,-0.39),Vector3(0,-0.01,-0.19)
        ]),beak)
        var wings: Array[Node3D] = []
        for side in [-1.0,1.0]:
            var pivot := Node3D.new()
            bird.add_child(pivot)
            pivot.position.x = side*0.08
            _mesh(pivot,PackedVector3Array([
                Vector3.ZERO,Vector3(side*0.40,0,-0.14),Vector3(side*0.93,0,0.08),
                Vector3.ZERO,Vector3(side*0.93,0,0.08),Vector3(side*0.52,0,0.36),
                Vector3.ZERO,Vector3(side*0.52,0,0.36),Vector3(side*0.13,0,0.22),
                Vector3(side*0.40,0,-0.14),Vector3(side*0.93,0,0.08),Vector3(side*0.79,-0.035,0.22)
            ]),wing_color)
            wings.append(pivot)
        birds.append({"node":bird,"wings":wings,"route":i,"index":0,"start":bird.position,"end":bird.position,"t":0.0,"duration":1.0,"flying":false,"wait":1.2+i*0.35})
        _fold(birds[-1])

func _material(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.roughness = 0.72
    mat.rim_enabled = true
    mat.rim = 0.55
    mat.rim_tint = 0.50
    mat.emission_enabled = true
    mat.emission = color
    mat.emission_energy_multiplier = 0.13
    return mat

func _mesh(parent: Node3D,vertices: PackedVector3Array,mat: Material) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for vertex in vertices: st.add_vertex(vertex)
    st.generate_normals()
    var model := MeshInstance3D.new()
    model.mesh = st.commit()
    model.material_override = mat
    model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(model)

func _fold(bird: Dictionary) -> void:
    bird.wings[0].rotation = Vector3(0,1.15,0.15)
    bird.wings[1].rotation = Vector3(0,-1.15,-0.15)

func _takeoff(bird: Dictionary) -> void:
    var route: Array = ROUTES[bird.route]
    bird.index = (int(bird.index)+1)%route.size()
    bird.start = bird.node.position
    bird.end = route[bird.index]
    bird.t = 0.0
    bird.duration = maxf(2.0,(bird.start as Vector3).distance_to(bird.end)/5.5)
    bird.flying = true

func _process(delta: float) -> void:
    time += delta
    for bird in birds:
        var node := bird.node as Node3D
        if not bird.flying:
            bird.wait = float(bird.wait)-delta
            var close := is_instance_valid(player) and player.global_position.distance_to(node.global_position)<6.4
            if (close and float(bird.wait)<0.0) or float(bird.wait)<-10.0-float(bird.route)*1.3: _takeoff(bird)
            continue
        bird.t = minf(float(bird.t)+delta/float(bird.duration),1.0)
        var t: float = bird.t
        var flight: float = smoothstep(0.0,1.0,t)
        var a: Vector3 = bird.start
        var b: Vector3 = bird.end
        var target := a.lerp(b,flight)+Vector3.UP*sin(PI*t)*(1.8+minf(a.distance_to(b)*0.07,2.4))
        var offset := target-node.position
        if Vector2(offset.x,offset.z).length()>0.001:
            node.rotation.y = lerp_angle(node.rotation.y,atan2(-offset.x,-offset.z),1.0-exp(-8.0*delta))
        node.position = target
        var beat := sin(time*13.0+float(bird.route)*1.4)
        var spread := smoothstep(0.0,0.16,t)*(1.0-smoothstep(0.87,1.0,t))
        bird.wings[0].rotation = Vector3(0,lerpf(1.15,0.0,spread),lerpf(0.15,beat*0.86,spread))
        bird.wings[1].rotation = Vector3(0,lerpf(-1.15,0.0,spread),lerpf(-0.15,-beat*0.86,spread))
        if t>=1.0:
            node.position = b
            bird.flying = false
            bird.wait = 3.5+float(bird.route)*0.31
            _fold(bird)
