extends RefCounted
## Original weapon identity: Twinblade builds rhythm on the player; Crescent
## leaves short-lived resonance on individual targets, never on a global timer.
const Weapons = preload("res://scripts/weapon_moves.gd")
const DURATION := 4.0
var marks: Dictionary = {}
var elapsed := 0.0

func tick(delta: float) -> void:
    elapsed += delta
    for id in marks.keys():
        if float(marks[id].expires)<=elapsed or not is_instance_id_valid(id):
            marks.erase(id)

func clear() -> void:
    marks.clear()
    elapsed = 0.0

func apply(id: int, weapon: int, move: int, damage: float, impact: float, charge: float = 0.0) -> Dictionary:
    if weapon != Weapons.Weapon.SCYTHE:
        return {"damage":damage,"impact":impact,"effect":"twin","stacks":0}
    var old: Dictionary = marks.get(id,{})
    var prior := int(old.get("stacks",0)) if float(old.get("expires",0.0))>elapsed else 0
    var stacks := prior+(2 if move==Weapons.Move.HEAVY and charge>=0.5 else 1)
    if stacks>=3:
        marks.erase(id)
        return {"damage":damage+12.0,"impact":impact+15.0,"effect":"fracture","stacks":0}
    marks[id] = {"stacks":stacks,"expires":elapsed+DURATION}
    return {"damage":damage,"impact":impact,"effect":"mark","stacks":stacks}
