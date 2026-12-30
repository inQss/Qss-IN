extends RefCounted
## Swept cutting segments against vertical target capsules. The sample
## geometry comes from the same dressed rig used for rendering.
static func touches(previous: PackedVector3Array, current: PackedVector3Array, center: Vector3, radius: float, height: float) -> bool:
    return contact_point(previous,current,center,radius,height).is_finite()

static func contact_point(previous: PackedVector3Array, current: PackedVector3Array, center: Vector3, radius: float, height: float) -> Vector3:
    if current.size()!=previous.size() or current.size()<2:
        return Vector3.INF
    var axis_half := maxf(0.0,height*0.5-radius)
    var low := center-Vector3.UP*axis_half
    var high := center+Vector3.UP*axis_half
    # Interpolate intermediate positions to cover motion between physics ticks.
    for i in range(0,current.size()-1,2):
        var movement := maxf(previous[i].distance_to(current[i]),previous[i+1].distance_to(current[i+1]))
        var steps := clampi(ceili(movement/0.14),1,12)
        for j in range(steps+1):
            var t := float(j)/float(steps)
            var a := previous[i].lerp(current[i],t)
            var b := previous[i+1].lerp(current[i+1],t)
            var closest := Geometry3D.get_closest_points_between_segments(a,b,low,high)
            if closest[0].distance_squared_to(closest[1]) <= pow(radius+0.07,2.0):
                return closest[0]
    return Vector3.INF

static func clear_path(world: World3D, origin: Vector3, center: Vector3) -> bool:
    var ray := PhysicsRayQueryParameters3D.create(origin,center,1)
    return world.direct_space_state.intersect_ray(ray).is_empty()
