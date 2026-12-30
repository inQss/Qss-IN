extends RefCounted
## Original radial glass construction: colored triangular panes with real
## gaps in the pigment over a dark lead disk. No imported stained-glass art.
const COLORS := [
    Color(0.13,0.64,0.76),Color(0.37,0.17,0.73),Color(0.84,0.25,0.37),
    Color(0.94,0.62,0.23),Color(0.18,0.39,0.74),Color(0.63,0.81,0.89)
]

static func build(parent: Node3D, at: Vector3, radius: float, yaw: float = 0.0, variant: int = 0) -> Node3D:
    var window := Node3D.new()
    window.name = "AshglassRose"
    parent.add_child(window)
    window.position = at
    window.rotation.y = yaw
    var colors := StandardMaterial3D.new()
    colors.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    colors.vertex_color_use_as_albedo = true
    colors.cull_mode = BaseMaterial3D.CULL_DISABLED
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var sectors := 12
    for i in range(sectors):
        var a := TAU*float(i)/sectors
        var b := TAU*float(i+1)/sectors
        var mid := (a+b)*0.5
        var p := Vector2(cos(a),sin(a))
        var q := Vector2(cos(b),sin(b))
        var m := Vector2(cos(mid),sin(mid))
        for side in [-1,1]:
            var z := float(side)*0.035
            _triangle(st,Vector2.ZERO,p*radius*0.28,q*radius*0.28,z,COLORS[(i+variant)%COLORS.size()],0.07)
            _triangle(st,p*radius*0.28,q*radius*0.28,m*radius*0.64,z,COLORS[(i+2+variant)%COLORS.size()],0.055)
            _triangle(st,p*radius*0.28,p*radius*0.70,m*radius*0.64,z,COLORS[(i+4+variant)%COLORS.size()],0.05)
            _triangle(st,q*radius*0.28,m*radius*0.64,q*radius*0.70,z,COLORS[(i+5+variant)%COLORS.size()],0.05)
            _triangle(st,p*radius*0.70,p*radius*0.94,m*radius,z,COLORS[(i+1+variant)%COLORS.size()],0.055)
            _triangle(st,p*radius*0.70,m*radius,m*radius*0.64,z,COLORS[(i+3+variant)%COLORS.size()],0.045)
            _triangle(st,q*radius*0.70,m*radius*0.64,m*radius,z,COLORS[(i+4+variant)%COLORS.size()],0.045)
            _triangle(st,q*radius*0.70,m*radius,q*radius*0.94,z,COLORS[(i+variant)%COLORS.size()],0.055)
    st.generate_normals()
    var panes := MeshInstance3D.new()
    panes.name = "ColoredPanes"
    panes.mesh = st.commit()
    panes.material_override = colors
    window.add_child(panes)
    panes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var lead := StandardMaterial3D.new()
    lead.albedo_color = Color(0.055,0.045,0.083)
    lead.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    lead.cull_mode = BaseMaterial3D.CULL_DISABLED
    var backing := SurfaceTool.new()
    backing.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(48):
        var a := TAU*float(i)/48
        var b := TAU*float(i+1)/48
        _triangle(backing,Vector2.ZERO,Vector2(cos(a),sin(a))*radius*1.04,Vector2(cos(b),sin(b))*radius*1.04,0.0,Color.WHITE,0.0)
    backing.generate_normals()
    var disk := MeshInstance3D.new()
    disk.name = "LeadAndFrame"
    disk.mesh = backing.commit()
    disk.material_override = lead
    window.add_child(disk)
    disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return window

static func _triangle(st: SurfaceTool,a: Vector2,b: Vector2,c: Vector2,z: float,color: Color,shrink: float) -> void:
    var center := (a+b+c)/3.0
    for p in [a,b,c]:
        var v := (p as Vector2).lerp(center,shrink)
        st.set_color(color)
        st.add_vertex(Vector3(v.x,v.y,z))
