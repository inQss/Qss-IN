extends RefCounted
## Hidden, deterministic stance integrity. The whole reserve returns after a
## quiet interval, not in fractions that make the same attack unpredictable.
var capacity: float
var reserve: float
var recovery: float
var remaining: float = 0.0

func _init(maximum: float = 36.0, quiet_seconds: float = 2.6) -> void:
    capacity = maximum
    recovery = quiet_seconds
    reset()

func reset() -> void:
    reserve = capacity
    remaining = 0.0

func tick(delta: float) -> void:
    if remaining <= 0.0:
        return
    remaining = maxf(0.0, remaining - delta)
    if remaining == 0.0:
        reserve = capacity

func impact(force: float) -> bool:
    if force <= 0.0:
        return false
    reserve = maxf(0.0, reserve - force)
    remaining = recovery
    if reserve <= 0.0:
        # A break starts a new stance cycle as soon as the stagger ends.
        reserve = capacity
        return true
    return false
