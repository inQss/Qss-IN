extends Node3D
## Bounded world-space wind, dust and impact marks. Only 80 reusable meshes;
## no per-frame material creation or screen-space smearing.
const CAPACITY := 80
const PALETTE := [Color(0.65,0.93,1.0),Color(1.0,0.76,0.35),Color(0.76,0.61,1.0),Color(0.66,0.55,0.43)]
var particles: Array[Dictionary] = []
var cursor := 0
var wind_clock := 0.0
var materials: Array[StandardMaterial3D] = []
var random := RandomNumberGenerator.new()

func _ready() -> void:
    random.seed = 1616
    var blade := BoxMesh.new()
    blade.size = Vector3.ONE
    for tint in PALETTE:
        var mat := StandardMaterial3D.new()
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.albedo_color = tint
        materials.append(mat)
    for i in range(CAPACITY):
        var node := MeshInstance3D.new()
        node.mesh = blade
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(node)
        node.hide()
        particles.append({"node":node,"life":0.0,"duration":1.0,"velocity":Vector3.ZERO,"size":Vector3.ONE,"gravity":0.0})

func _spawn(at: Vector3, velocity: Vector3, size: Vector3, duration: float, tint: int, gravity: float = 0.0) -> void:
    var p := particles[cursor]
    cursor = (cursor+1)%CAPACITY
    var node: MeshInstance3D = p.node
    node.global_position = at
    if velocity.length_squared()>0.001:
        node.look_at(at+velocity,Vector3.RIGHT if absf(velocity.normalized().y)>0.98 else Vector3.UP)
    node.scale = size
    node.material_override = materials[tint]
    node.show()
    p.life = duration
    p.duration = duration
    p.velocity = velocity
    p.size = size
    p.gravity = gravity

func movement(kind: String, at: Vector3, direction: Vector3, strength: float) -> void:
    var n := 2 if kind=="foot" else 10
    for i in range(n):
        var spread := Vector3(random.randf_range(-1,1),random.randf_range(0.1,0.7),random.randf_range(-1,1))
        var velocity := spread*(0.6+strength*2.0)-direction*strength
        _spawn(at+Vector3.UP*0.055,velocity,Vector3(0.038,0.038,0.09+strength*0.08),0.19+random.randf()*0.16,3,2.2)

func contact(at: Vector3, effect: String, damage: float, stacks: int) -> void:
    var n := 18 if effect=="fracture" else (8+stacks*2)
    var tint := 1 if effect=="twin" else 2
    for i in range(n):
        var a := TAU*float(i)/float(n)+random.randf_range(-0.2,0.2)
        var v := Vector3(cos(a),random.randf_range(-0.5,1.0),sin(a))*(2.5+minf(damage*0.025,1.8))
        if effect=="fracture": v *= 1.6
        _spawn(at,v,Vector3(0.045,0.045,0.20 if effect=="fracture" else 0.13),0.23+random.randf()*0.17,tint,3.8)

func wind(at: Vector3, direction: Vector3, speed: float, delta: float, rolling: bool) -> void:
    if speed<4.8 and not rolling:
        wind_clock = 0.0
        return
    if direction.length_squared()<0.001: return
    wind_clock += delta
    if wind_clock<0.065: return
    wind_clock = fmod(wind_clock,0.065)
    var side := direction.cross(Vector3.UP).normalized()
    for i in [-1,1]:
        var start := at+side*float(i)*0.46-direction*0.30+Vector3.UP*random.randf_range(-0.55,0.30)
        _spawn(start,-direction*(0.9 if rolling else 1.6)+Vector3.UP*0.12,Vector3(0.027,0.037,0.39 if rolling else 0.52),0.24,0)

func clear() -> void:
    for p in particles:
        p.life = 0.0
        p.node.hide()
    wind_clock = 0.0

func _process(delta: float) -> void:
    for p in particles:
        if float(p.life)<=0.0: continue
        p.life = maxf(0.0,float(p.life)-delta)
        var node: MeshInstance3D = p.node
        if float(p.life)<=0.0:
            node.hide()
            continue
        var velocity: Vector3 = p.velocity
        velocity.y -= float(p.gravity)*delta
        p.velocity = velocity
        node.global_position += velocity*delta
        var fade := smoothstep(0.0,0.45,float(p.life)/float(p.duration))
        node.scale = (p.size as Vector3)*maxf(0.02,fade)
