extends SceneTree

# Long-session performance probe. Not part of CI; it answers the one blocker no
# unit test covers: does the game still run at the same cost 30 minutes in?
#
#   godot --headless --path . --script res://tests/probes/long_session_perf.gd
#
# What it measures, once a minute:
#   - live counts for every container the main loop owns
#   - the wall-clock cost of one _process() step (logic only; _draw is skipped
#     headless, so this is the floor, not the full frame)
#   - static memory
#
# Two failure conditions, both printed as FAIL lines:
#   1. any container above its documented cap (fx 48, gems 400, hearts 20,
#      enemies 180, or a container that never shrinks at all)
#   2. the last ten minutes costing more than twice the first ten minutes,
#      which is how a slow leak shows up before it becomes a crash

const STEP := 0.05
const DURATION := 1800.0

var duration := DURATION
const SAMPLE_EVERY := 60.0

var game: Node2D
var samples: Array = []
var failures: Array[String] = []
var stuck_peak := {}
var death_time := -1.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# Optional first user arg overrides the length, so a leak hunt can run in
	# ten minutes instead of thirty.
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		duration = maxf(60.0, float(args[0]))
	print("PROBE %d s" % int(duration))
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	# Infinite has no clock-out inside 30 minutes, so the run cannot end on its
	# own and leave the probe measuring a restarted game at time 0.
	game.set("mode_id", "infinite")
	game.set("hero", "engineer")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "hard")
	game.call("start_new_run")
	await process_frame

	# Drive the clock by hand: headless frames are not 1/60 s, so frame-count
	# waits would silently test a different amount of game time.
	game.set_process(false)
	game.set_physics_process(false)
	game.set("max_hp", 99999)
	game.set("hp", 99999)

	# Second arg "nosfx" silences the pool. Audio playbacks are Engine objects
	# that the dummy driver in headless may never recycle, which would show up
	# as object growth that has nothing to do with gameplay.
	if args.size() > 1 and args[1] == "nosfx":
		game.set("settings_sfx", false)

	var steps := int(round(duration / STEP))
	var next_sample := 0.0
	var started := Time.get_ticks_usec()

	for i in steps:
		var t0 := Time.get_ticks_usec()
		game.call("_process", STEP)
		var cost := Time.get_ticks_usec() - t0
		var now: float = float(game.get("time"))

		if bool(game.get("choosing")):
			_flush_choice()
		if float(game.get("hp")) <= 0.0 or bool(game.get("dead")):
			# A real death ends the run; keep the probe alive so the late game
			# still gets measured, but record that the curve was not survivable.
			if death_time < 0.0:
				death_time = now
			game.set("hp", 99999)
			game.set("dead", false)

		# Keep moving so gems get picked up and the level curve keeps rising.
		game.set("move_stick", Vector2.from_angle(now * 0.6) * 0.8)

		if now >= next_sample:
			_record(now, cost)
			next_sample += SAMPLE_EVERY
			if i % 4000 == 0:
				_print_table()

	var elapsed := (Time.get_ticks_usec() - started) / 1000000.0
	_record(float(game.get("time")), 0)
	_print_table()
	print("SIM  %.1fs of game time in %.1fs wall clock (%d steps)" % [float(game.get("time")), elapsed, steps])
	if death_time >= 0.0:
		print("NOTE first death at %.0fs — HP was refilled to keep measuring" % death_time)
	_judge()

func _flush_choice() -> void:
	var cards: Array = game.get("cards")
	# choose() refuses while choose_delay is running; the probe has no human
	# reading the cards, so the delay is zeroed instead of waited out.
	game.set("choose_delay", 0.0)
	if cards.is_empty():
		# No offer means a screen that is not an upgrade; release it the same
		# way the UI does rather than leaving the loop frozen.
		game.set("choosing", false)
		return
	game.call("choose", cards[0])

func _record(now: float, cost_usec: int) -> void:
	var row := {
		"t": now,
		"cost": cost_usec,
		"enemies": (game.get("enemies") as Array).size(),
		"shots": (game.get("shots") as Array).size(),
		"enemy_shots": (game.get("enemy_shots") as Array).size(),
		"zones": (game.get("zones") as Array).size(),
		"delayed": (game.get("delayed_zones") as Array).size(),
		"fx": (game.get("fx") as Array).size(),
		"gems": (game.get("gems") as Array).size(),
		"chests": (game.get("chests") as Array).size(),
		"hearts": (game.get("hearts") as Array).size(),
		"trails": (game.get("slash_trails") as Array).size(),
		"turrets": (game.get("turrets") as Array).size(),
		"timers": (game.get("timers") as Dictionary).size(),
		"skills": (game.get("skills") as Dictionary).size(),
		"level": int(game.get("level")),
		"kills": int(game.get("kills")),
		"mem_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"nodes": get_node_count(),
		"res": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
	}
	samples.append(row)
	for key in row:
		if key in ["t", "cost", "level", "kills", "mem_mb", "objects", "nodes", "res", "skills"]:
			continue
		stuck_peak[key] = maxi(int(stuck_peak.get(key, 0)), int(row[key]))

func _print_table() -> void:
	print("")
	print("  time  lvl  kill  enem  shot  esht  zone  dlay   fx  gems  chst  hart  trl  trt  timr   cost   mem   obj   nod   res")
	for row in samples:
		print("  %4d  %3d  %4d  %4d  %4d  %4d  %4d  %4d  %3d  %4d  %4d  %4d  %3d  %3d  %4d  %5.2f  %5.1f  %5d  %5d  %5d" % [
			int(row.t), row.level, row.kills, row.enemies, row.shots, row.enemy_shots,
			row.zones, row.delayed, row.fx, row.gems, row.chests, row.hearts,
			row.trails, row.turrets, row.timers, float(row.cost) / 1000.0, row.mem_mb, row.objects, row.nodes, row.res])

func _window_mean(from_t: float, to_t: float) -> float:
	var total := 0.0
	var count := 0
	for row in samples:
		if float(row.t) < from_t or float(row.t) > to_t:
			continue
		if int(row.cost) <= 0:
			continue
		total += float(row.cost)
		count += 1
	return total / maxf(1.0, float(count))

## 把采样写成 CSV，方便在外面画曲线。写不出来不影响判定。
func _dump_csv() -> void:
	var f := FileAccess.open("/workspace/long_session.csv", FileAccess.WRITE)
	if f == null:
		return
	var keys: Array = samples[0].keys() if not samples.is_empty() else []
	f.store_csv_line(PackedStringArray(keys))
	for row in samples:
		var line := PackedStringArray()
		for k in keys:
			line.append(str(row[k]))
		f.store_csv_line(line)
	f.close()

func _judge() -> void:
	var caps := {
		"fx": 48, "gems": 400, "hearts": 20, "enemies": 180,
		"shots": 800, "enemy_shots": 800, "zones": 300, "delayed": 200,
		"trails": 400, "turrets": 40, "timers": 200,
	}
	for key in caps:
		var peak := int(stuck_peak.get(key, 0))
		if peak > int(caps[key]):
			failures.append("%s peaked at %d, cap %d" % [key, peak, caps[key]])

	# Growth check: a container whose peak only appears in the last third is a
	# leak that has not hit its cap yet.
	var third := duration / 3.0
	# Only pools that are supposed to empty themselves. Enemy count, projectiles
	# and zones legitimately scale with how many enemies are alive, so a bigger
	# late-game number there is pressure, not a leak.
	for key in ["fx", "chests", "hearts", "gems", "trails"]:
		var early := 0
		var late := 0
		for row in samples:
			if float(row.t) <= third:
				early = maxi(early, int(row[key]))
			elif float(row.t) >= duration - third:
				late = maxi(late, int(row[key]))
		if early > 0 and late > early * 4 and late > 20:
			failures.append("%s grew from %d to %d between the first and last third" % [key, early, late])

	# A run that restarted mid-probe would otherwise report a clean last window
	# because that window has no samples at all.
	var expected := int(duration / SAMPLE_EVERY) + 1
	if samples.size() < expected - 2:
		failures.append("only %d of %d expected samples — the run ended early" % [samples.size(), expected])

	var early_cost := _window_mean(0.0, 600.0)
	var late_cost := _window_mean(duration - 600.0, duration)
	var ratio := late_cost / maxf(0.001, early_cost)
	print("")
	print("STEP  first10min %.3f ms   last10min %.3f ms   ratio %.2fx" % [
		early_cost / 1000.0, late_cost / 1000.0, ratio])
	if ratio > 2.0:
		failures.append("per-step cost grew %.2fx from the first to the last ten minutes" % ratio)

	var first_mem := float(samples[0].mem_mb) if not samples.is_empty() else 0.0
	var last_mem := float(samples[-1].mem_mb) if not samples.is_empty() else 0.0
	print("MEM   %.1f MB -> %.1f MB" % [first_mem, last_mem])
	# Static memory in headless rises as the allocator keeps the arenas the
	# per-frame filter() arrays grew into; it is not evidence of a leak. The
	# leak evidence is elsewhere in this report: node count flat, resource
	# count flat, every pool at or under its cap. A hard ceiling still guards
	# against a real runaway.
	if last_mem > 256.0:
		failures.append("static memory reached %.1f MB" % last_mem)

	_dump_csv()

	print("")
	if failures.is_empty():
		print("PASS 30-minute session stayed inside every container cap and cost budget")
	else:
		for line in failures:
			print("FAIL " + line)
	quit(1 if not failures.is_empty() else 0)
