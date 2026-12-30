extends Node3D
signal contact_feedback(at: Vector3, effect: String, damage: float, stacks: int)
## First original interconnected practice map, built from inexpensive primitive meshes.
const Contact = preload("res://scripts/weapon_contact.gd")
const START := Vector3(0, 0.96, 17)
const SANCTUARY := Vector3(0, 1.76, -21.4)
const SIGIL_POSITIONS := [
    Vector3(-14.0, 0.0, 0.0),
    Vector3(14.0, 0.0, -5.7),
    Vector3(0.0, 0.8, -23.2)
]
var sigils: Array[Node3D] = []
var sigil_lights: Array[OmniLight3D] = []
var targets: Array[Node3D] = []
var target_heads: Array[MeshInstance3D] = []
var collected: Array[bool] = [false, false, false]
var hits: int = 0
var gate_open: bool = false
var checkpoint_active: bool = false
var gate: StaticBody3D
var north_gate: StaticBody3D
var north_gate_open: bool = false
var boss_defeated: bool = false
var relic_taken: bool = false
var relic: Node3D
const RELIC := Vector3(-14,1,-37)
const NORTH_GATE := Vector3(14,1,-25.5)
const FORUM := Vector3(0,0.78,-46)
var gate_tween: Tween
var floor_mat: Material
var stone: Material
var stone_light: Material
var dark: Material
var brass: StandardMaterial3D
var teal: StandardMaterial3D
var rune: StandardMaterial3D
var amber: StandardMaterial3D
var spent: StandardMaterial3D
var target_mat: StandardMaterial3D
var struck: StandardMaterial3D
var elapsed: float = 0.0

func _ready() -> void:
    floor_mat = _stone_mat(Color(0.47, 0.34, 0.23), Color(0.28, 0.29, 0.44), 0.70, 0.22)
    stone = _stone_mat(Color(0.65, 0.47, 0.32), Color(0.36, 0.33, 0.50), 1.05, 0.26)
    stone_light = _stone_mat(Color(0.82, 0.69, 0.49), Color(0.64, 0.56, 0.76), 0.85, 0.18)
    dark = _stone_mat(Color(0.24, 0.27, 0.37), Color(0.21, 0.16, 0.34), 0.9, 0.16)
    brass = _mat(Color(0.86, 0.52, 0.18), 0.2)
    teal = _mat(Color(0.18, 0.58, 0.63))
    rune = _mat(Color(0.35, 0.95, 0.75), 0.0, 0.85)
    amber = _mat(Color(1.0, 0.66, 0.20), 0.0, 0.7)
    spent = _mat(Color(0.15, 0.24, 0.25))
    target_mat = _mat(Color(0.71, 0.48, 0.29))
    struck = _mat(Color(0.35, 0.9, 0.76), 0.0, 0.6)
    _build_court()
    _build_north()
    _add_stillwater()
    var scenery := Node3D.new()
    scenery.name = "Scenery"
    scenery.set_script(preload("res://scripts/court_scenery.gd"))
    add_child(scenery)
    for i in range(SIGIL_POSITIONS.size()):
        _sigil(SIGIL_POSITIONS[i], i)
    _target(Vector3(-4.3, 0, 0))
    _target(Vector3(4.3, 0, 0))
    _target(Vector3(0, 0, -6.6))

func _build_court() -> void:
    _block("Foundation", Vector3(0, -0.3, -2), Vector3(40, 0.6, 48), floor_mat)
    # Continuous exterior enclosure, keeping the camera and player on the map.
    _wall(Vector3(-19.55, 1.5, -2), Vector3(0.9, 3.0, 48))
    _wall(Vector3(19.55, 1.5, -2), Vector3(0.9, 3.0, 48))
    _wall(Vector3(-17.7,1.5,-25.55),Vector3(4.6,3,0.9))
    _wall(Vector3(-8.8,1.5,-25.55),Vector3(8.8,3,0.9))
    _wall(Vector3(8.0,1.5,-25.55),Vector3(7.7,3,0.9))
    _wall(Vector3(18.0,1.5,-25.55),Vector3(4.0,3,0.9))
    north_gate = _block("NorthShortcut",Vector3(14,1.45,-25.55),Vector3(4.1,2.9,0.65),brass)
    _wall(Vector3(0, 1.5, 21.55), Vector3(40, 3.0, 0.9))
    # Arrival court: main portal and shortcut to east cloister.
    _wall(Vector3(-5.65, 1.65, 12), Vector3(6.7, 3.3, 0.85))
    _wall(Vector3(5.65, 1.65, 12), Vector3(6.7, 3.3, 0.85))
    _arch(Vector3(0, 0, 12), 4.6, 3.4)
    _wall(Vector3(10.65, 1.5, 12), Vector3(3.3, 3, 0.85))
    _wall(Vector3(17.9, 1.5, 12), Vector3(3.3, 3, 0.85))
    _arch(Vector3(14.25, 0, 12), 4.0, 3.5)
    gate = _block("ResonanceGate", Vector3(14.25, 1.45, 12), Vector3(3.8, 2.9, 0.42), dark)
    for i in range(7):
        _visual_box(gate, Vector3(-1.65 + float(i) * 0.55, 0, 0), Vector3(0.14, 2.75, 0.64), brass)
    _visual_box(gate, Vector3(0, 0.75, 0), Vector3(3.8, 0.15, 0.65), brass)

    # Central court framed by broken walls. Openings on both sides create loops.
    for side in [-1.0, 1.0]:
        for segment in [Vector2(9.8, 4.4), Vector2(0, 5.5), Vector2(-9.8, 4.6)]:
            _wall(Vector3(side * 9.0, 1.45, segment.x), Vector3(0.8, 2.9, segment.y))
        for z in [7.3, 3.2, -3.2, -7.3, -12.0]:
            _pillar(Vector3(side * 9.0, 0, z), 3.4, 0.65)
        for z in [6.8, 1.1, -8.7, -15.1]:
            _pillar(Vector3(side * 17.4, 0, z), 3.7, 0.7)
        # Low, collidable fragments break up straight sprinting lanes.
        _block("BrokenBench", Vector3(side * 15.9, 0.35, 4.8), Vector3(2.4, 0.7, 1.05), stone_light)
        _block("BrokenBench", Vector3(side * 12.1, 0.30, -10.0), Vector3(1.05, 0.6, 2.8), stone)

    # Northern sanctuary and accessible raised dais.
    _wall(Vector3(-5.65, 1.5, -12), Vector3(6.7, 3, 0.85))
    _wall(Vector3(5.65, 1.5, -12), Vector3(6.7, 3, 0.85))
    _arch(Vector3(0, 0, -12), 4.6, 3.5)
    _block("SanctuaryDais", Vector3(0, 0.39, -21.25), Vector3(10.1, 0.78, 8.5), stone_light)
    var slope := atan2(0.78, 4.0)
    var ramp := _block("SanctuaryRamp", Vector3(0, 0.39 - 0.10 * cos(slope), -15), Vector3(4.6, 0.20, sqrt(16.0 + 0.78 * 0.78)), stone_light)
    ramp.rotation.x = slope
    for side in [-1.0, 1.0]:
        _pillar(Vector3(side * 4.1, 0.78, -23.1), 4.0, 0.9)
        _pillar(Vector3(side * 4.1, 0.78, -18.0), 3.4, 0.65)
        _block("SanctuaryRail", Vector3(side * 4.9, 1.20, -20.9), Vector3(0.4, 0.84, 6.7), stone)
    _altar(Vector3(0, 0.78, -21.4))
    _altar(Vector3(0, 0, 17.0))

    # Graphic floor inlays are flat visuals, never invisible collision obstacles.
    for z in range(-10, 11, 2):
        _visual_box(self, Vector3(0, 0.014, float(z)), Vector3(0.06, 0.02, 1.8), brass)
        for x in [-7.3, 7.3]:
            _visual_box(self, Vector3(x, 0.01, float(z)), Vector3(0.13, 0.02, 1.9), stone_light)
    for i in range(32):
        var angle := TAU * float(i) / 32.0
        var piece := _visual_box(self, Vector3(cos(angle) * 5.8, 0.017, sin(angle) * 5.8), Vector3(1.05, 0.025, 0.13), brass)
        piece.rotation.y = -angle - PI * 0.5
    for x in [-14.0, 14.0]:
        for z in range(-22, 16, 3):
            _visual_box(self, Vector3(x, 0.012, float(z)), Vector3(1.7, 0.018, 0.10), teal)
    for x in [-7.8, 7.8]:
        for z in [-10.0, 9.4]:
            _lantern(Vector3(x, 0, z))
    _lantern(Vector3(-3.8, 0.78, -23.5))
    _lantern(Vector3(3.8, 0.78, -23.5))
    _lantern(Vector3(-13.7, 0, -2.0))
    _lantern(Vector3(13.7, 0, -7.8))

func _build_north() -> void:
    # Original geography: a high spine plus two lower galleries forming a loop.
    _block("ForumFloor",Vector3(0,-0.3,-45),Vector3(40,0.6,38),floor_mat)
    _block("SanctuaryBridge",Vector3(0,0.39,-25.5),Vector3(8,0.78,1.5),stone_light)
    _block("HighSpine",Vector3(0,0.39,-45),Vector3(10,0.78,38),stone_light)
    _wall(Vector3(-19.55,1.5,-45),Vector3(0.9,3,38))
    _wall(Vector3(19.55,1.5,-45),Vector3(0.9,3,38))
    _wall(Vector3(0,1.5,-63.55),Vector3(40,3,0.9))
    _block("ForumDais",Vector3(0,0.39,-49),Vector3(25,0.78,22),stone_light)
    # Slope between lower gallery and central raised dais.
    var rise := atan2(0.78,4.0)
    for side in [-1.0,1.0]:
        var ramp := _block("GalleryRamp",Vector3(side*14.5,0.39-0.1*cos(rise),-44),Vector3(sqrt(16+0.78*0.78),0.2,4.5),stone_light)
        ramp.rotation.z = -side*rise
        for z in [-30.0,-35.0,-40.0,-55.0,-60.0]:
            _pillar(Vector3(side*17.6,0,z),4.4,0.8)
        _lantern(Vector3(side*15.0,0,-34))
        _lantern(Vector3(side*9.0,0.78,-56))
        _pillar(Vector3(side*10.0,0.78,-40),4.5,0.85)
        _pillar(Vector3(side*10.0,0.78,-59),4.5,0.85)
    _arch(Vector3(0,0.78,-31),6.5,4.2)
    for i in range(48):
        var a := TAU*float(i)/48.0
        var piece := _visual_box(self,Vector3(cos(a)*9.4,0.80,-49+sin(a)*9.4),Vector3(1.0,0.025,0.15),brass)
        piece.rotation.y = -a-PI/2
    relic = Node3D.new()
    add_child(relic)
    relic.position = RELIC
    var shard := _visual_box(relic,Vector3.ZERO,Vector3(0.55,0.55,0.55),rune)
    shard.rotation = Vector3(PI/4,0,PI/4)
    _visual_box(relic,Vector3(0,-0.9,0),Vector3(1.4,0.15,1.4),brass)

func north_interaction(where: Vector3) -> String:
    if not relic_taken and where.distance_to(RELIC)<2.4:
        return "F / Y · Take the Silver Thread"
    if where.distance_to(NORTH_GATE)<3.0 and not north_gate_open:
        return "F / Y · Raise the gallery shortcut" if boss_defeated else "The Conductor seals this gate"
    return ""

func interact_north(where: Vector3) -> String:
    if not relic_taken and where.distance_to(RELIC)<2.4:
        relic_taken = true
        relic.hide()
        return "Silver Thread acquired"
    if where.distance_to(NORTH_GATE)<3.0 and boss_defeated and not north_gate_open:
        north_gate_open = true
        north_gate.collision_layer = 0
        north_gate.position.y = 5.0
        return "Gallery shortcut opened"
    return ""

func _wall(where: Vector3, size: Vector3) -> void:
    _block("Masonry", where, size, stone)
    _visual_box(self, where + Vector3(0, size.y * 0.5 + 0.065, 0), Vector3(size.x + 0.13, 0.13, size.z + 0.13), stone_light)
    _visual_box(self, where + Vector3(0, -size.y * 0.35, 0), Vector3(size.x + 0.1, 0.13, size.z + 0.1), dark)

    if size.x > 5.0 and size.x < 15.0:
        var count := int(size.x / 2.0)
        for i in range(count):
            var x := -size.x*0.5 + (float(i)+0.5)*size.x/float(count)
            for side in [-1.0,1.0]:
                _visual_box(self,where+Vector3(x,0,side*(size.z*0.5+0.07)),Vector3(0.20,size.y*0.82,0.16),stone_light)
                _visual_box(self,where+Vector3(x,size.y*0.34,side*(size.z*0.5+0.1)),Vector3(0.46,0.12,0.26),brass)

func _pillar(base: Vector3, height: float, width: float) -> void:
    _block("Pillar", base + Vector3(0, height / 2.0, 0), Vector3(width, height, width), stone_light)
    _visual_box(self, base + Vector3(0, 0.13, 0), Vector3(width * 1.35, 0.25, width * 1.35), dark)
    _visual_box(self, base + Vector3(0, height - 0.08, 0), Vector3(width * 1.3, 0.22, width * 1.3), brass)

func _arch(base: Vector3, width: float, height: float) -> void:
    for side in [-1.0, 1.0]:
        _pillar(base + Vector3(side * (width * 0.5 + 0.23), 0, 0), height, 0.56)
    _block("Lintel", base + Vector3(0, height - 0.28, 0), Vector3(width + 0.7, 0.56, 1.08), stone_light)
    for i in range(9):
        var x := (float(i)/8.0-0.5)*width
        var y := height - 0.12 + sin(float(i)/8.0*PI)*0.63
        var wedge := _visual_box(self,base+Vector3(x,y,0),Vector3(width/8.0+0.1,0.32,1.1),stone_light)
        wedge.rotation.z = cos(float(i)/8.0*PI)*0.35
    _visual_box(self, base + Vector3(0, height - 0.26, 0.59), Vector3(0.57, 0.57, 0.15), brass).rotation.z = PI / 4.0

func _altar(base: Vector3) -> void:
    # Non-colliding engraved floor marker; the player stands directly on it.
    _visual_box(self, base + Vector3(0, 0.018, 0), Vector3(2.5, 0.026, 2.5), dark)
    for side in [-1.0, 1.0]:
        _visual_box(self, base + Vector3(side * 1.1, 0.035, 0), Vector3(0.09, 0.03, 2.3), rune)
        _visual_box(self, base + Vector3(0, 0.035, side * 1.1), Vector3(2.3, 0.03, 0.09), rune)

func _lantern(base: Vector3) -> void:
    _visual_box(self, base + Vector3(0, 0.65, 0), Vector3(0.22, 1.3, 0.22), dark)
    _visual_box(self, base + Vector3(0, 1.4, 0), Vector3(0.38, 0.28, 0.38), brass)
    _visual_box(self, base + Vector3(0, 1.62, 0), Vector3(0.24, 0.32, 0.24), amber)
    var light := OmniLight3D.new()
    add_child(light)
    light.position = base + Vector3(0, 1.8, 0)
    light.light_color = Color(1.0, 0.60, 0.30)
    light.light_energy = 2.0
    light.omni_range = 6.4
    light.shadow_enabled = false

func _sigil(base: Vector3, index: int) -> void:
    var pivot := Node3D.new()
    pivot.name = "Sigil" + str(index + 1)
    add_child(pivot)
    pivot.position = base + Vector3(0, 1.1, 0)
    var diamond := _visual_box(pivot, Vector3.ZERO, Vector3(0.45, 0.45, 0.45), rune)
    diamond.rotation = Vector3(PI / 4.0, 0, PI / 4.0)
    _visual_box(pivot, Vector3.ZERO, Vector3(0.11, 0.82, 0.11), amber)
    var light := OmniLight3D.new()
    pivot.add_child(light)
    light.light_color = Color(0.35, 0.95, 0.78)
    light.light_energy = 1.6
    light.omni_range = 4.5
    sigils.append(pivot)
    sigil_lights.append(light)
    _visual_box(self, base + Vector3(0, 0.07, 0), Vector3(1.35, 0.14, 1.35), teal)

func _target(base: Vector3) -> void:
    var target := Node3D.new()
    target.name = "TrainingTarget"
    add_child(target)
    target.position = base
    _visual_box(target, Vector3(0, 0.13, 0), Vector3(0.9, 0.26, 0.85), dark)
    _visual_box(target, Vector3(0, 0.70, 0), Vector3(0.20, 1.2, 0.20), brass)
    var head := _visual_box(target, Vector3(0, 1.25, 0), Vector3(0.68, 0.68, 0.38), target_mat)
    head.rotation.z = PI / 4.0
    _visual_box(target, Vector3(0, 1.25, -0.22), Vector3(0.20, 0.20, 0.10), brass)
    targets.append(target)
    target_heads.append(head)

func _process(delta: float) -> void:
    elapsed += delta
    for i in range(sigils.size()):
        if not collected[i]:
            sigils[i].rotation.y += delta * 1.5
            sigils[i].position.y = SIGIL_POSITIONS[i].y + 1.1 + sin(elapsed * 2.5 + float(i)) * 0.16

func sigil_count() -> int:
    var count := 0
    for found in collected:
        if found:
            count += 1
    return count

func interaction_at(where: Vector3) -> String:
    var north := north_interaction(where)
    if not north.is_empty(): return north
    for i in range(sigils.size()):
        if not collected[i] and where.distance_to(sigils[i].global_position) < 2.25:
            return "F / Y  ·  Attune resonance " + str(i + 1)
    if where.distance_to(SANCTUARY) < 2.2:
        return "F / Y  ·  Develop attributes" if checkpoint_active else "F / Y  ·  Activate sanctuary"
    if absf(where.x - 14.25) < 2.8 and absf(where.z - 12) < 2.8 and not gate_open:
        return "F / Y  ·  Open shortcut" if sigil_count() == 3 else "Shortcut requires 3 resonances"
    return ""

func interact(where: Vector3) -> String:
    var north := interact_north(where)
    if not north.is_empty(): return north
    for i in range(sigils.size()):
        if not collected[i] and where.distance_to(sigils[i].global_position) < 2.25:
            collected[i] = true
            sigils[i].hide()
            return "Resonance " + str(i + 1) + " attuned"
    if where.distance_to(SANCTUARY) < 2.2 and not checkpoint_active:
        checkpoint_active = true
        return "Sanctuary activated · respawn updated"
    if absf(where.x - 14.25) < 2.8 and absf(where.z - 12) < 2.8 and not gate_open:
        if sigil_count() < 3:
            return "Find all three resonances first"
        gate_open = true
        gate.collision_layer = 0
        gate_tween = create_tween()
        gate_tween.tween_property(gate, "position:y", 5.0, 0.8)
        return "Shortcut opened"
    return ""

func register_sweep(previous: PackedVector3Array,current: PackedVector3Array,origin: Vector3,hit_ids: Dictionary, resonance = null, weapon: int = 0, move: int = 0, charge: float = 0.0) -> int:
    var count := 0
    for i in range(targets.size()):
        var target := targets[i]
        var key := target.get_instance_id()
        if hit_ids.has(key):
            continue
        var center := target.global_position+Vector3(0,0.95,0)
        if origin.distance_to(center)>4.4:
            continue
        var at := Contact.contact_point(previous,current,center,0.36,1.15)
        if not at.is_finite() or not Contact.clear_path(get_world_3d(),origin,center):
            continue
        hit_ids[key] = true
        var result: Dictionary = resonance.apply(key,weapon,move,20.0,10.0,charge) if resonance != null else {"damage":20.0,"effect":"twin","stacks":0}
        contact_feedback.emit(at,result.effect,result.damage,result.stacks)
        hits += 1
        count += 1
        var head := target_heads[i]
        head.material_override = struck
        var tween := head.create_tween()
        tween.tween_property(head,"scale",Vector3.ONE*1.14,0.08)
        tween.tween_property(head,"scale",Vector3.ONE,0.15)
        tween.tween_callback(func(): head.material_override = target_mat)
    return count

func reset_progress() -> void:
    for i in range(collected.size()):
        collected[i] = false
        sigils[i].show()
    hits = 0
    boss_defeated = false
    north_gate_open = false
    north_gate.collision_layer = 1
    north_gate.position.y = 1.45
    relic_taken = false
    relic.show()
    checkpoint_active = false
    gate_open = false
    if gate_tween and gate_tween.is_valid():
        gate_tween.kill()
    gate.position.y = 1.45
    gate.collision_layer = 1

func _add_stillwater() -> void:
    var water := ShaderMaterial.new()
    water.shader = preload("res://shaders/stillwater.gdshader")
    for side in [-1.0, 1.0]:
        for z in [15.7, -4.4]:
            var x: float = side * 11.7
            _visual_box(self, Vector3(x, 0.021, z), Vector3(2.4, 0.035, 3.4), water)
            for edge in [-1.0, 1.0]:
                _visual_box(self, Vector3(x + edge * 1.24, 0.034, z), Vector3(0.08, 0.06, 3.55), brass)
                _visual_box(self, Vector3(x, 0.034, z + edge * 1.74), Vector3(2.56, 0.06, 0.08), brass)

func _stone_mat(court_color: Color, forum_color: Color, block_scale: float, weathering: float) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://shaders/court_stone.gdshader")
    mat.set_shader_parameter("court_color", court_color)
    mat.set_shader_parameter("forum_color", forum_color)
    mat.set_shader_parameter("block_scale", block_scale)
    mat.set_shader_parameter("weathering", weathering)
    mat.set_shader_parameter("fine_surface_detail", 0.74)
    return mat

func _mat(color: Color, metallic: float = 0.0, emission: float = 0.0) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = metallic
    mat.roughness = 0.82
    if emission > 0.0:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = emission
    return mat

func _visual_box(parent: Node3D, where: Vector3, dimensions: Vector3, mat: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.material_override = mat
    parent.add_child(node)
    node.position = where
    return node

func _block(title: String, where: Vector3, dimensions: Vector3, mat: Material) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = title
    add_child(body)
    body.position = where
    body.collision_layer = 1
    body.collision_mask = 0
    _visual_box(body, Vector3.ZERO, dimensions, mat)
    var shape := BoxShape3D.new()
    shape.size = dimensions
    var collider := CollisionShape3D.new()
    collider.shape = shape
    body.add_child(collider)
    return body
