extends Node
## Original non-musical synthesized cues. No imported recordings.
var clips: Dictionary = {}
var rng := RandomNumberGenerator.new()
func _ready() -> void:
    rng.seed = 1907
    clips["cut"] = _make(0.13, 420.0, 120.0, 0.65)
    clips["hit"] = _make(0.19, 110.0, 45.0, 0.8)
    clips["parry"] = _make(0.20, 1180.0, 650.0, 0.24)
    clips["evade"] = _make(0.16, 300.0, 90.0, 0.48)
    clips["attune"] = _make(0.24, 680.0, 950.0, 0.12)
    clips["quiet_step"] = _make(0.07, 100.0, 60.0, 0.89)
    clips["step"] = _make(0.10, 125.0, 65.0, 0.82)
    clips["run_step"] = _make(0.11, 155.0, 70.0, 0.86)
    clips["movement"] = _make(0.16, 160.0, 75.0, 0.92)
    clips["landing"] = _make(0.15, 105.0, 45.0, 0.80)
func _make(duration: float, start: float, end: float, noise: float) -> AudioStreamWAV:
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = 22050
    var buffer := PackedByteArray()
    var count := int(duration * wav.mix_rate)
    buffer.resize(count * 2)
    var phase := 0.0
    for i in range(count):
        var t := float(i) / float(count)
        phase += TAU * lerpf(start,end,t) / wav.mix_rate
        var envelope := minf(t*50.0,1.0)*pow(1.0-t,2.4)
        var sample := (sin(phase)*(1.0-noise)+rng.randf_range(-1,1)*noise)*envelope*0.42
        buffer.encode_s16(i*2,int(sample*32767.0))
    wav.data = buffer
    return wav
func cue(id: String) -> void:
    if DisplayServer.get_name() == "headless": return
    if not clips.has(id): return
    var voice := AudioStreamPlayer.new()
    add_child(voice)
    voice.stream = clips[id]
    voice.volume_db = -24.0 if id == "quiet_step" else (-19.0 if id == "step" else (-15.0 if id == "run_step" else -12.0))
    voice.finished.connect(voice.queue_free)
    voice.play()
