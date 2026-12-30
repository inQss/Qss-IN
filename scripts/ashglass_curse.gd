extends RefCounted
## Readable, reversible route pressure. No random death penalty or hidden
## permanent stat loss: leaving the field or touching colored light clears it.
const MAX_EXPOSURE := 1.0
const BUILD_SECONDS := 3.2
const RECOVER_SECONDS := 4.5
const MAX_REGEN_LOSS := 0.40
var exposure := 0.0
var in_field := false
var threshold_active := false

func tick(delta: float, exposed: bool, cleansing: bool = false) -> String:
    var prior := in_field
    var old_threshold := threshold_active
    in_field = exposed and not cleansing
    if in_field: exposure = minf(MAX_EXPOSURE,exposure+delta/BUILD_SECONDS)
    else: exposure = maxf(0.0,exposure-delta/(1.0 if cleansing else RECOVER_SECONDS))
    threshold_active = exposure>=0.60 if not threshold_active else exposure>=0.22
    if in_field and not prior: return "Ash whispers · stamina recovery slows in the violet field"
    if threshold_active and not old_threshold: return "Ash Veil · seek colored light or leave the field"
    if not threshold_active and old_threshold: return "Ash Veil recedes"
    return ""

func regen_multiplier() -> float:
    return 1.0-MAX_REGEN_LOSS*smoothstep(0.0,1.0,exposure)

func reset() -> void:
    exposure = 0.0
    in_field = false
    threshold_active = false
