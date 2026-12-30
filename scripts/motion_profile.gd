extends RefCounted
## Original continuous action curves. Movement remains collision-aware; these
## curves specify desired displacement and cosmetic pose, not root motion.

static func roll_travel(t: float) -> float:
    var p := clampf(t,0.0,1.0)
    # Brief loading phase, strong drive through the tuck, controlled exit.
    return 0.08*p+0.92*smoothstep(0.025,0.94,p)

static func roll_turn(t: float) -> float:
    return -TAU*smoothstep(0.09,0.93,clampf(t,0.0,1.0))

static func roll_tuck(t: float) -> float:
    return smoothstep(0.0,0.22,t)*(1.0-smoothstep(0.69,1.0,t))

static func roll_iframe(t: float) -> bool:
    return t>=0.13 and t<=0.62

static func roll_speed(distance: float, duration: float, elapsed: float, delta: float) -> float:
    var a := elapsed/maxf(duration,0.001)
    var b := (elapsed+delta)/maxf(duration,0.001)
    return distance*(roll_travel(b)-roll_travel(a))/maxf(delta,0.001)

static func turn_rate(speed: float, walk_speed: float, sprint_speed: float) -> float:
    # Slow foot pivots are more nimble; fast direction changes carry weight.
    return lerpf(19.0,11.0,smoothstep(walk_speed,sprint_speed,speed))
