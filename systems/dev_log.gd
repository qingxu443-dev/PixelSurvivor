extends RefCounted

# Local-only diagnostic log for 1.0 balance work (design doc 8.10.5).
# It never leaves the device, only runs in debug builds, and is capped so it
# cannot grow without bound. Player-facing records stay in RecordStore.

const PATH := "user://dev_runs.jsonl"
const MAX_LINES := 300

static func write_run(result: Dictionary) -> void:
	if not OS.is_debug_build():
		return
	var entry := {
		"run_id": str(result.get("run_id", "")),
		"mode_id": str(result.get("mode_id", "")),
		"challenge_id": str(result.get("challenge_id", "")),
		"difficulty_id": str(result.get("difficulty_id", "")),
		"hero_id": str(result.get("hero_id", "")),
		"rules_version": int(result.get("rules_version", 2)),
		"seed": int(result.get("seed", 0)),
		"success": bool(result.get("success", false)),
		"reason_id": str(result.get("reason_id", "")),
		"time": float(result.get("time", 0.0)),
		"rating_tier": str(result.get("rating_tier", "")),
		"metrics": result.get("challenge_metrics", {})
	}
	var lines: Array = []
	if FileAccess.file_exists(PATH):
		for existing in FileAccess.get_file_as_string(PATH).split("\n", false):
			if existing.strip_edges() != "":
				lines.append(existing)
	lines.append(JSON.stringify(entry))
	while lines.size() > MAX_LINES:
		lines.pop_front()
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string("\n".join(lines) + "\n")
	file.close()
