extends Node3D
## Original decorative landscape. All geometry is visual-only, with instanced
## foliage and distant hills outside the playable grounds. No new obstacles.
var rng := RandomNumberGenerator.new()
var leaf_transforms: Array[Transform3D] = []
var leaf_colors: Array[Color] = []
var branch_transforms: Array[Transform3D] = []
var branch_colors: Array[Color] = []
var grass_transforms: Array[Transform3D] = []
var grass_colors: Array[Color] = []
var hill_transforms: Array[Transform3D] = []
var hill_colors: Array[Color] = []

func _ready() -> void:
    rng.seed = 13183
    _landscape()
    _gardens()
    _banners()
    var leaf := SphereMesh.new()
    leaf.radius = 1.0
    leaf.height = 2.0
    leaf.radial_segments = 8
    leaf.rings = 4
    _batch("CanopiesAndFlowers", leaf, leaf_transforms, leaf_colors)
    var branch := CylinderMesh.new()
    branch.top_radius = 0.62
    branch.bottom_radius = 1.0
    branch.height = 1.0
    branch.radial_segments = 6
    _batch("TrunksAndBranches", branch, branch_transforms, branch_colors)
    var blade := PrismMesh.new()
    blade.size = Vector3(1.0,1.0,1.0)
    _batch("MeadowBlades", blade, grass_transforms, grass_colors)
    var hill := SphereMesh.new()
    hill.radius = 1.0
    hill.height = 2.0
    hill.radial_segments = 12
    hill.rings = 5
    _batch("DistantRidges",hill,hill_transforms,hill_colors,false)

func _landscape() -> void:
    # Far silhouettes form two overlapping ridgelines beyond the playable map.
    for side in [-1.0,1.0]:
        for i in range(7):
            var x: float = side*(25.0+float(i%3)*12.0)
            var z := 25.0-float(i)*16.0
            var scale := Vector3(rng.randf_range(10,18),rng.randf_range(6,13),rng.randf_range(10,20))
            _put(hill_transforms,hill_colors,Vector3(x,-4.0,z),scale,Vector3(0,rng.randf_range(0,TAU),0),Color(0.26,0.31,0.47).lerp(Color(0.44,0.35,0.47),rng.randf()))
        for i in range(4):
            _put(hill_transforms,hill_colors,Vector3(side*(9+float(i)*17),-3,-82-rng.randf_range(0,12)),Vector3(18,rng.randf_range(9,18),15),Vector3.ZERO,Color(0.43,0.45,0.62))
    # No tree trunk or canopy inside the traversable enclosure.
    for side in [-1.0,1.0]:
        for z in [18.0,7.0,-5.0,-18.0,-34.0,-49.0,-60.0]:
            var color := Color(0.84,0.43,0.12) if z > -26.0 else Color(0.45,0.30,0.73)
            if int(z)%2 == 0:
                color = Color(0.62,0.22,0.29) if z > -26.0 else Color(0.25,0.41,0.70)
            _tree(Vector3(side*23.4,0,z),rng.randf_range(5.2,8.5),color)
    for x in [-15.0,-6.0,8.0,17.0]:
        _tree(Vector3(x,0,-68.5),rng.randf_range(6.5,10.0),Color(0.48,0.38,0.74))

func _tree(base: Vector3, height: float, color: Color) -> void:
    var crown := base+Vector3(rng.randf_range(-0.4,0.4),height*0.78,rng.randf_range(-0.4,0.4))
    _branch(base,crown,0.30,Color(0.31,0.19,0.14))
    for j in range(6):
        var a := float(j)*TAU/6.0+rng.randf_range(-0.25,0.25)
        var spread := rng.randf_range(1.25,2.1)
        var tip := crown+Vector3(cos(a)*spread,rng.randf_range(-0.35,0.8),sin(a)*spread)
        _branch(base.lerp(crown,0.62),tip,0.12,Color(0.38,0.23,0.17))
        for k in range(5):
            var offset := Vector3(rng.randf_range(-0.75,0.75),rng.randf_range(-0.15,0.95),rng.randf_range(-0.75,0.75))
            var size := Vector3(rng.randf_range(0.70,1.35),rng.randf_range(0.6,1.15),rng.randf_range(0.70,1.35))
            var leaf_color := color.lerp(Color(0.99,0.74,0.30) if base.z > -26.0 else Color(0.62,0.66,0.90),rng.randf_range(0.03,0.55))
            _put(leaf_transforms,leaf_colors,tip+offset,size,Vector3(0,rng.randf_range(0,TAU),0),leaf_color)
    _put(leaf_transforms,leaf_colors,crown+Vector3(0,1.3,0),Vector3(1.45,1.35,1.35),Vector3.ZERO,color.lightened(0.15))

func _gardens() -> void:
    # Grass and low flowers are deliberately walk-through, not solid cover.
    var colors := [Color(0.84,0.23,0.35),Color(0.99,0.69,0.14),Color(0.61,0.38,0.89),Color(0.95,0.84,0.65)]
    for side in [-1.0,1.0]:
        for z in [14.2,10.6,5.5,-1.7,-8.2,-17.8,-33.5,-47.0,-58.0]:
            var x: float = side*(7.2 if z >= 10.0 else 17.9)
            if z < -26.0:
                x = side*17.9
            for j in range(48):
                var local := Vector3(rng.randf_range(-0.85,0.85),0,rng.randf_range(-1.35,1.35))
                # Exclude wall bases around x=19.55 and keep ground-level patches.
                var base := Vector3(x,0,z)+local
                var h := rng.randf_range(0.14,0.42)
                var green := Color(0.23,0.43,0.11).lerp(Color(0.55,0.69,0.20),rng.randf())
                if z < -26.0:
                    green = green.lerp(Color(0.24,0.48,0.52),0.60)
                _put(grass_transforms,grass_colors,base+Vector3(0,h*0.5,0),Vector3(0.095,h,0.065),Vector3(rng.randf_range(-0.35,0.35),rng.randf_range(0,TAU),rng.randf_range(-0.4,0.4)),green)
                if j%3 == 0:
                    var bloom: Color = colors[(int(j/3.0)+int(absf(z))) % colors.size()]
                    _put(leaf_transforms,leaf_colors,base+Vector3(0,h,0),Vector3(0.15,0.075,0.15),Vector3.ZERO,bloom)
                    _put(leaf_transforms,leaf_colors,base+Vector3(0,h+0.07,0),Vector3(0.065,0.045,0.065),Vector3.ZERO,Color(1.0,0.84,0.35))

func _banners() -> void:
    var brocade := _material(Color(0.73,0.12,0.23))
    var lapis := _material(Color(0.18,0.28,0.68))
    var brass := _material(Color(0.96,0.66,0.22))
    # Placed just in front of existing masonry, not in doorway openings.
    for z in [12.0,-12.0]:
        for side in [-1.0,1.0]:
            for face in [-1.0,1.0]:
                var x: float = side*4.9
                var at := Vector3(x,2.08,z+face*0.49)
                _box(at,Vector3(1.15,1.76,0.07),brocade if side < 0 else lapis)
                _box(at+Vector3(0,0.90,0),Vector3(1.36,0.09,0.14),brass)
                _box(at+Vector3(0,-0.77,0),Vector3(1.16,0.12,0.09),brass)
                var diamond := _box(at+Vector3(0,0.15,face*0.06),Vector3(0.41,0.41,0.045),brass)
                diamond.rotation.z = PI*0.25

func _put(transforms: Array[Transform3D], colors: Array[Color], at: Vector3, scale: Vector3, rotation: Vector3, color: Color) -> void:
    transforms.append(Transform3D(Basis.from_euler(rotation).scaled_local(scale),at))
    colors.append(color)

func _branch(a: Vector3,b: Vector3,radius: float,color: Color) -> void:
    var direction := b-a
    var basis := Basis(Quaternion(Vector3.UP,direction.normalized())).scaled_local(Vector3(radius,direction.length(),radius))
    branch_transforms.append(Transform3D(basis,(a+b)*0.5))
    branch_colors.append(color)

func _batch(title: String, mesh: Mesh, transforms: Array[Transform3D], colors: Array[Color], shadows: bool = true) -> void:
    var material := _material(Color.WHITE)
    material.vertex_color_use_as_albedo = true
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.use_colors = true
    multi.mesh = mesh
    multi.instance_count = transforms.size()
    for i in range(transforms.size()):
        multi.set_instance_transform(i,transforms[i])
        multi.set_instance_color(i,colors[i])
    var instance := MultiMeshInstance3D.new()
    instance.name = title
    instance.multimesh = multi
    instance.material_override = material
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(instance)

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.91
    return material

func _box(at: Vector3,dimensions: Vector3,material: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.material_override = material
    add_child(node)
    node.position = at
    return node
