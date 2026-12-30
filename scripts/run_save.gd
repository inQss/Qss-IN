extends RefCounted
## Versioned checkpoint save, not a save-state of active combat.
const PATH := "user://qssin_v011_checkpoint.json"
const RECORD := "user://qssin_v016_record.json"
const VERSION := 1
static func write_state(data: Dictionary, path: String = PATH) -> bool:
    var file := FileAccess.open(path,FileAccess.WRITE)
    if file == null: return false
    file.store_string(JSON.stringify(data))
    file.close()
    return true
static func read_state(path: String = PATH) -> Dictionary:
    if not FileAccess.file_exists(path): return {}
    var file := FileAccess.open(path,FileAccess.READ)
    if file == null: return {}
    var json := JSON.new()
    if json.parse(file.get_as_text()) != OK: return {}
    var parsed = json.data
    if not parsed is Dictionary or parsed.get("version",0) != VERSION: return {}
    return parsed
