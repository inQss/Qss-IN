extends RefCounted
## World-space anchored feet, driven by measured displacement rather than
## a clock-only walk loop. Ground queries are supplied by the visual rig.
const ANKLE_HEIGHT := 0.065
var feet: Array[Dictionary] = []
var phase: float = 0.0
var valid: bool = false
var previous_origin := Vector3.ZERO
var contacts: Array[Vector3] = []
var plant_count: int = 0
var settle_phase: float = 0.0
var last_forward := Vector3.FORWARD

func reset() -> void:
    feet.clear()
    valid = false
    phase = 0.0
    contacts.clear()
    settle_phase = 0.0

func _ground(probe: Callable, at: Vector3) -> Dictionary:
    var sample: Dictionary = probe.call(at)
    var normal: Vector3 = sample.get("normal",Vector3.UP)
    var pos: Vector3 = sample.get("position",at)
    return {"position":pos+normal*ANKLE_HEIGHT,"normal":normal}

func _nominal(origin: Vector3, right: Vector3, forward: Vector3, index: int, width: float, stagger: float) -> Vector3:
    var side := -1.0 if index==0 else 1.0
    return origin+right*(side*width)+forward*(side*stagger)

func _init_feet(origin: Vector3, right: Vector3, forward: Vector3, probe: Callable, width: float, stagger: float) -> void:
    feet.clear()
    for i in range(2):
        var g := _ground(probe,_nominal(origin,right,forward,i,width,stagger))
        feet.append({"position":g.position,"anchor":g.position,"normal":g.normal,"start":g.position,"goal":g.position,"goal_normal":g.normal,"support":true,"settle":0.0,"pitch":0.0})
    valid = true
    previous_origin = origin
    last_forward = forward
    phase = 0.0

func update(delta: float, origin: Vector3, facing: Basis, velocity: Vector3, turn: float, probe: Callable, width: float = 0.16, stagger: float = 0.035) -> void:
    contacts.clear()
    var right := facing.x
    right.y = 0.0
    right = right.normalized()
    var forward := -facing.z
    forward.y = 0.0
    forward = forward.normalized()
    var planar := Vector3(velocity.x,0.0,velocity.z)
    var speed := planar.length()
    var moved := Vector2(origin.x-previous_origin.x,origin.z-previous_origin.z).length() if valid else 0.0
    if not valid or moved>2.0 or absf(origin.y-previous_origin.y)>0.85:
        _init_feet(origin,right,forward,probe,width,stagger)
        moved = speed*delta
    var gait := clampf(speed/8.0,0.0,1.0)
    var radius := lerpf(0.13,0.48,gait)
    var support_fraction := lerpf(0.66,0.39,gait)
    var dir := planar.normalized() if speed>0.08 else forward
    var turning := absf(turn)>0.50 and speed<0.24
    var walking := speed>0.18 or turning
    if walking:
        var travel := moved if speed>0.18 else absf(turn)*delta*0.18
        # Avoid a frozen gait when input has just started.
        travel = maxf(travel,speed*delta*0.18)
        phase = fposmod(phase+travel/maxf(2.0*radius/support_fraction,0.20),1.0)
        settle_phase = 0.0
    else:
        settle_phase += delta
    for i in range(2):
        var foot: Dictionary = feet[i]
        var nominal := _nominal(origin,right,forward,i,width,stagger)
        if walking:
            var gait_pos := fposmod(phase+float(i)*0.5,1.0)
            var supporting := gait_pos<support_fraction
            if supporting:
                if not foot.support:
                    var ground := _ground(probe,nominal+dir*radius)
                    # Preserve the last predicted step, unless it has become
                    # unreachable after a very abrupt turn or collision.
                    var goal: Vector3 = foot.goal
                    var anchor: Vector3 = goal if goal.distance_to(ground.position)<0.42 else ground.position
                    foot.anchor = anchor
                    foot.normal = foot.goal_normal if anchor==goal else ground.normal
                    contacts.append(anchor)
                    plant_count += 1
                foot.position = foot.anchor
                foot.pitch = lerpf(-0.15,0.28,smoothstep(0.0,support_fraction,gait_pos))*gait
                foot.settle = 0.0
            else:
                var swing := (gait_pos-support_fraction)/maxf(1.0-support_fraction,0.01)
                if foot.support:
                    foot.start = foot.position
                    foot.goal = _ground(probe,nominal+dir*radius).position
                    foot.goal_normal = Vector3.UP
                var swing_seconds := (2.0*radius/support_fraction)/maxf(speed,0.90)*(1.0-support_fraction)
                var lead := radius+minf(speed*swing_seconds*(1.0-swing),0.90)
                if swing<0.76:
                    var forecast := _ground(probe,nominal+dir*lead)
                    foot.goal = forecast.position
                    foot.goal_normal = forecast.normal
                var ease := smoothstep(0.0,1.0,swing)
                var swing_position: Vector3 = (foot.start as Vector3).lerp(foot.goal,ease)
                swing_position.y += sin(PI*swing)*lerpf(0.10,0.31,gait)
                foot.position = swing_position
                foot.normal = (foot.normal as Vector3).lerp(foot.goal_normal,0.22).normalized()
                foot.pitch = sin(PI*swing)*(-0.42 if speed>4.5 else -0.22)
                foot.settle = 0.0
            foot.support = supporting
        else:
            # Finish the last step gracefully and settle into staggered stance.
            var g := _ground(probe,nominal)
            if (foot.position as Vector3).distance_to(g.position)>0.055 and float(foot.settle)<=0.0:
                foot.start = foot.position
                foot.goal = g.position
                foot.goal_normal = g.normal
                foot.settle = 0.0001
            if float(foot.settle)>0.0:
                foot.settle = minf(float(foot.settle)+delta/0.18,1.0)
                var t: float = foot.settle
                var settle_pos: Vector3 = (foot.start as Vector3).lerp(foot.goal,smoothstep(0.0,1.0,t))
                settle_pos.y += sin(PI*t)*0.045
                foot.position = settle_pos
                if t>=1.0:
                    foot.anchor = foot.goal
                    foot.normal = foot.goal_normal
                    foot.settle = 0.0
            else:
                foot.anchor = foot.position
            foot.support = float(foot.settle)==0.0
            foot.pitch = lerpf(float(foot.pitch),0.0,1.0-exp(-15.0*delta))
        feet[i] = foot
    previous_origin = origin
    last_forward = forward
