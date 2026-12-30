extends RefCounted
## Original weapon data and procedural choreography, shared by gameplay and rig.
enum Weapon { TWINBLADE, SCYTHE }
enum Move { LIGHT_1, LIGHT_2, LIGHT_3, HEAVY, RUNNING, ROLLING, JUMPING }
const NAMES := ["Twinblade", "Scythe"]
const MOVE_NAMES := ["Chain I","Chain II","Chain III","Heavy","Running cut","Roll counter","Air cut"]
# Seconds, normalized contact start/end, stamina, damage, stagger force, forward lunge (m/s).
const PROFILES := [
    [
        [0.53,0.28,0.62,11.0,19.0,12.0,1.9],
        [0.48,0.25,0.62,11.0,21.0,13.0,1.7],
        [0.69,0.29,0.72,16.0,30.0,21.0,2.1],
        [0.92,0.39,0.75,24.0,39.0,28.0,1.3],
        [0.63,0.28,0.62,15.0,26.0,17.0,3.8],
        [0.56,0.25,0.60,13.0,23.0,15.0,1.8],
        [0.68,0.23,0.66,17.0,31.0,21.0,0.0]
    ],
    [
        [0.76,0.34,0.65,15.0,28.0,19.0,1.4],
        [0.72,0.31,0.65,15.0,31.0,21.0,1.5],
        [0.99,0.38,0.70,21.0,42.0,30.0,1.1],
        [1.15,0.43,0.73,28.0,51.0,38.0,1.2],
        [0.81,0.31,0.64,19.0,35.0,24.0,3.0],
        [0.72,0.30,0.65,17.0,30.0,22.0,1.3],
        [0.82,0.20,0.61,21.0,40.0,29.0,0.0]
    ]
]
# Pose keyframes: weapon shaft azimuth, elevation, roll around shaft.
# Each move has anticipation, end of contact, and follow-through. Original
# motion paths deliberately differ in rhythm and direction; no captured clips.
const TWIN_PATHS := [
    [Vector3(1.72,0.18,0.10),Vector3(-1.75,0.22,-0.25),Vector3(-2.10,0.84,0.0)],
    [Vector3(-1.70,-0.15,-0.35),Vector3(1.80,0.38,0.35),Vector3(2.15,0.90,0.10)],
    [Vector3(1.84,0.62,0.0),Vector3(-2.35,-0.28,0.68),Vector3(-2.85,0.30,0.95)],
    [Vector3(-2.10,0.80,0.0),Vector3(2.42,-0.30,0.80),Vector3(2.90,0.45,0.95)],
    [Vector3(1.35,0.18,0.0),Vector3(-1.52,0.12,0.28),Vector3(-1.75,0.65,0.2)],
    [Vector3(-1.29,-0.37,0.0),Vector3(1.54,0.53,0.34),Vector3(1.75,0.92,0.2)],
    [Vector3(0.82,1.06,0.0),Vector3(-0.74,-0.62,0.40),Vector3(-1.0,-0.22,0.50)]
]
const SCYTHE_PATHS := [
    [Vector3(1.82,0.38,-0.45),Vector3(-1.60,0.15,0.48),Vector3(-2.05,0.35,0.72)],
    [Vector3(-1.82,0.18,0.58),Vector3(1.72,0.46,-0.40),Vector3(2.14,0.75,-0.58)],
    [Vector3(1.46,0.92,-0.30),Vector3(-0.98,-0.45,0.58),Vector3(-1.35,-0.16,0.82)],
    [Vector3(-1.75,1.08,0.15),Vector3(1.17,-0.48,-0.45),Vector3(1.62,-0.18,-0.65)],
    [Vector3(1.26,0.22,-0.25),Vector3(-1.26,0.16,0.45),Vector3(-1.68,0.41,0.66)],
    [Vector3(-1.28,-0.22,0.30),Vector3(1.30,0.49,-0.42),Vector3(1.66,0.66,-0.55)],
    [Vector3(0.55,1.15,-0.20),Vector3(-0.62,-0.58,0.31),Vector3(-0.91,-0.20,0.55)]
]

static func profile(weapon: int, move: int) -> Array:
    return PROFILES[clampi(weapon,0,1)][clampi(move,0,6)]

static func idle_angles(weapon: int) -> Vector3:
    return Vector3(1.12,0.59,0.12) if weapon == Weapon.TWINBLADE else Vector3(0.82,1.03,-0.24)

static func windup_angles(weapon: int,move: int) -> Vector3:
    return (TWIN_PATHS if weapon==Weapon.TWINBLADE else SCYTHE_PATHS)[move][0]

static func angles(weapon: int, move: int, progress: float, charge: float = 0.0) -> Vector3:
    var data := profile(weapon,move)
    var path: Array = (TWIN_PATHS if weapon==Weapon.TWINBLADE else SCYTHE_PATHS)[move]
    var rest := idle_angles(weapon).lerp(path[0],charge if move==Move.HEAVY else 0.0)
    var start: float = data[1]
    var end: float = data[2]
    var follow := minf(end+0.12,0.91)
    var p := clampf(progress,0.0,1.0)
    if p < start:
        return rest.lerp(path[0],smoothstep(0.0,start,p))
    if p < end:
        return path[0].lerp(path[1],smoothstep(start,end,p))
    if p < follow:
        return path[1].lerp(path[2],smoothstep(end,follow,p))
    return path[2].lerp(idle_angles(weapon),smoothstep(follow,1.0,p))

# Whole-body choreography is independent from the shaft path: opposing hip
# twist, anticipatory load, forward transfer, and a recoverable follow-through.
static func body_pose(weapon: int,move: int,p: float) -> Dictionary:
    var data := profile(weapon,move)
    var start: float = data[1]
    var end: float = data[2]
    var wind := smoothstep(0.0,start,p)*(1.0-smoothstep(start,end,p))
    var drive := smoothstep(start-0.07,(start+end)*0.5,p)*(1.0-smoothstep(end,1.0,p))
    var release := smoothstep(start,end,p)*(1.0-smoothstep(end,1.0,p))
    var force := 1.12 if weapon==Weapon.SCYTHE else 0.88
    if move==Move.HEAVY or move==Move.LIGHT_3:
        force *= 1.32
    var side := 1.0 if move in [Move.LIGHT_1,Move.LIGHT_3,Move.RUNNING,Move.JUMPING] else -1.0
    var shaft := angles(weapon,move,p)
    var twist := side*(wind*0.53-release*0.58)*force
    var lean := wind*0.10-drive*0.35*force-release*0.12
    var crouch := (wind*0.06+drive*0.13)*force
    if move==Move.JUMPING:
        lean -= drive*0.24
    var bank := side*(-wind*0.17+release*0.19)*force
    var grip := Vector3(sin(shaft.x)*0.11,0.20+0.14*sin(shaft.y),-0.26-drive*0.09)
    var shift := Vector3(side*(wind*0.065-release*0.075),0,wind*0.055-drive*0.11)
    return {"twist":twist,"lean":lean,"crouch":crouch,"bank":bank,"grip":grip,"shift":shift,"energy":maxf(wind,drive)*force}

# Each pair is a physical cutting segment, not a cone or shaft.
static func edges(weapon: int) -> PackedVector3Array:
    if weapon==Weapon.TWINBLADE:
        return PackedVector3Array([Vector3(0,0.30,0),Vector3(0,1.17,0),Vector3(0,-0.30,0),Vector3(0,-1.17,0)])
    return PackedVector3Array([Vector3(0,1.07,0),Vector3(0.43,1.27,0),Vector3(0.43,1.27,0),Vector3(0.80,1.12,0),Vector3(0.80,1.12,0),Vector3(0.98,0.74,0)])
