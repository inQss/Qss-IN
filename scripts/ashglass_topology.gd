extends RefCounted
## Physical graph of the experimental monastery. Positions describe walkable
## top surfaces, not teleports. Each link has the exact physical deck ends.
const ROOMS := [
    {"id":"refuge","name":"Cinder Perch","center":Vector3(0,0,22),"size":Vector2(12,12),"tone":0},
    {"id":"nave","name":"Nave of Broken Light","center":Vector3(0,0,2),"size":Vector2(14,20),"tone":0},
    {"id":"cloister","name":"Forked Cloister","center":Vector3(-20,0,2),"size":Vector2(12,12),"tone":0},
    {"id":"crypt","name":"Ash Scriptorium","center":Vector3(-20,-5,-23),"size":Vector2(14,10),"tone":1},
    {"id":"cistern","name":"Drowned Orrery","center":Vector3(5,-5,-23),"size":Vector2(16,10),"tone":1},
    {"id":"well","name":"The Dry Well","center":Vector3(24,-5,-23),"size":Vector2(12,12),"tone":1},
    {"id":"bell","name":"Bell Court","center":Vector3(24,0,3),"size":Vector2(12,12),"tone":0},
    {"id":"aviary","name":"High Rookery","center":Vector3(24,5,24),"size":Vector2(10,10),"tone":2},
    {"id":"overlook","name":"Shattered Choir","center":Vector3(0,5,24),"size":Vector2(10,8),"tone":2},
    {"id":"ridge","name":"Raven's Traverse","center":Vector3(-20,5,24),"size":Vector2(10,12),"tone":2}
]
const LINKS := [
    {"a":"refuge","b":"nave","from":Vector3(0,0,16),"to":Vector3(0,0,12),"width":6.0,"gate":""},
    {"a":"nave","b":"cloister","from":Vector3(-7,0,2),"to":Vector3(-14,0,2),"width":5.0,"gate":""},
    {"a":"cloister","b":"crypt","from":Vector3(-20,0,-4),"to":Vector3(-20,-5,-18),"width":5.0,"gate":""},
    {"a":"crypt","b":"cistern","from":Vector3(-13,-5,-23),"to":Vector3(-3,-5,-23),"width":5.0,"gate":""},
    {"a":"cistern","b":"well","from":Vector3(13,-5,-23),"to":Vector3(18,-5,-23),"width":5.0,"gate":""},
    {"a":"well","b":"bell","from":Vector3(24,-5,-17),"to":Vector3(24,0,-3),"width":5.0,"gate":""},
    {"a":"bell","b":"aviary","from":Vector3(24,0,9),"to":Vector3(24,5,19),"width":5.0,"gate":""},
    {"a":"aviary","b":"overlook","from":Vector3(19,5,24),"to":Vector3(5,5,24),"width":4.6,"gate":""},
    {"a":"overlook","b":"ridge","from":Vector3(-5,5,24),"to":Vector3(-15,5,24),"width":4.6,"gate":""},
    {"a":"ridge","b":"cloister","from":Vector3(-20,5,18),"to":Vector3(-20,0,8),"width":5.0,"gate":""},
    {"a":"nave","b":"bell","from":Vector3(7,0,3),"to":Vector3(18,0,3),"width":5.0,"gate":"bell_gate"},
    {"a":"nave","b":"cistern","from":Vector3(4,0,-8),"to":Vector3(4,-5,-18),"width":5.0,"gate":"well_gate"}
]

static func room(id: String) -> Dictionary:
    for r in ROOMS:
        if r.id==id: return r
    return {}

static func distances(start: String, opened: Array[String] = []) -> Dictionary:
    # Dijkstra in walkable 3D units; center-to-center includes room travel.
    var distance: Dictionary = {start:0.0}
    var visited: Array[String] = []
    while true:
        var current := ""
        var shortest := INF
        for key in distance:
            if key not in visited and float(distance[key])<shortest:
                shortest = distance[key]
                current = key
        if current.is_empty(): break
        visited.append(current)
        for link in LINKS:
            if not String(link.gate).is_empty() and link.gate not in opened: continue
            if current!=link.a and current!=link.b: continue
            var other: String = link.b if current==link.a else link.a
            var a: Vector3 = room(link.a).center
            var b: Vector3 = room(link.b).center
            var cost: float = a.distance_to(link.from)+(link.from as Vector3).distance_to(link.to)+b.distance_to(link.to)
            if shortest+cost<float(distance.get(other,INF)):
                distance[other] = shortest+cost
    return distance

static func route_length(route: Array[String]) -> float:
    var length := 0.0
    for i in range(route.size()-1):
        for link in LINKS:
            if (link.a==route[i] and link.b==route[i+1]) or (link.a==route[i+1] and link.b==route[i]):
                var a: Vector3 = room(link.a).center
                var b: Vector3 = room(link.b).center
                length += a.distance_to(link.from)+(link.from as Vector3).distance_to(link.to)+b.distance_to(link.to)
    return length
