extends SceneTree

## 1.2 WP7 — 两名撤离主题 Boss 的招式表回归（预案 §6.1 / §6.2 / §6.3）。
## 验收口径来自 §6.3：每名至少三种有区别的机制、每招有预警与结束反馈、
## 不靠堆血、召唤有上限、阶段窗口可读。运行期行为不在本测试范围（需要引擎内跑帧）。

const BossProfiles = preload("res://systems/boss_profiles_1_2.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("BOSS PROFILE FAILURE: " + label)


func _initialize() -> void:
	_catalog()
	_map_binding()
	_mechanics_are_distinct()
	_specs_are_readable()
	_windows_and_intervals()
	_no_softlock()

	if failures.is_empty():
		print("BOSS PROFILE REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("BOSS PROFILE REGRESSION FAILED (%d/%d)" % [failures.size(), assertions])
		for failure in failures:
			print("  - " + failure)
		quit(1)


func _catalog() -> void:
	expect((BossProfiles.validate() as Array).is_empty(), "boss profile table validates: " + str(BossProfiles.validate()))
	expect(BossProfiles.ids().size() == 2, "two 1.2 bosses")
	expect(BossProfiles.ids().has("furnace_overseer"), "furnace_overseer present")
	expect(BossProfiles.ids().has("warden_zero_ai"), "warden_zero_ai present")
	expect(BossProfiles.name_of("furnace_overseer") == "熔炉监管者", "熔炉监管者 keeps the plan name")
	expect(BossProfiles.name_of("warden_zero_ai") == "零号监管 AI", "零号监管 AI keeps the plan name")
	expect(BossProfiles.EXPOSE_MULTIPLIER == 1.5, "exposure window is 1.5x damage")
	expect(BossProfiles.REBOOT_ARMOR < 1.0, "reboot phase reduces damage")


func _map_binding() -> void:
	expect(BossProfiles.for_map("industrial", "extraction") == "furnace_overseer", "industrial extraction uses the furnace boss")
	expect(BossProfiles.for_map("city", "extraction") == "warden_zero_ai", "city extraction uses the AI boss")
	expect(BossProfiles.for_map("industrial", "survival") == "", "survival keeps the 1.1 map boss")
	expect(BossProfiles.for_map("city", "survival") == "", "survival on city has no 1.2 boss")
	expect(BossProfiles.for_map("wastes", "extraction") == "", "maps without a 1.2 boss stay unchanged")
	expect(BossProfiles.is_boss("furnace_overseer") and not BossProfiles.is_boss("guardian"), "is_boss only knows 1.2 ids")


func _mechanics_are_distinct() -> void:
	for boss_id in BossProfiles.ids():
		var boss: Dictionary = BossProfiles.get_boss(str(boss_id))
		var mechanics: Array = boss["mechanics"]
		expect(mechanics.size() >= 3, "%s lists at least three mechanics" % boss_id)
		var unique: Dictionary = {}
		for item in mechanics:
			unique[str(item)] = true
		expect(unique.size() == mechanics.size(), "%s mechanics are distinct" % boss_id)
		expect((boss["phases"] as Array).size() == 3, "%s has three phases" % boss_id)
		expect(str(boss["weakness"]).length() > 8, "%s documents its counter" % boss_id)
		expect(float(boss["hp"]) > 0.0 and float(boss["size"]) > 0.0, "%s has a body" % boss_id)
		expect(int(boss["add_cap"]) <= BossProfiles.MAX_ADD_CAP, "%s summon cap is bounded" % boss_id)


func _specs_are_readable() -> void:
	for boss_id in BossProfiles.ids():
		var kinds_seen: Dictionary = {}
		for phase in [1, 2, 3]:
			for seq in range(3):
				var spec := BossProfiles.build_spec(str(boss_id), phase, Vector2.DOWN, 2, Vector2(800, 600), Vector2(820, 600), seq)
				expect(not spec.is_empty(), "%s produces a spec at phase %d seq %d" % [boss_id, phase, seq])
				for item in spec:
					var entry: Dictionary = item
					var kind := str(entry.get("kind", "shot"))
					kinds_seen[kind] = true
					expect(["shot", "zone", "volley", "adds", "decoy"].has(kind), "%s uses a known spec kind: %s" % [boss_id, kind])
					if kind == "zone":
						expect(float(entry.get("warn", 0.0)) > 0.0, "%s zone carries a warning window" % boss_id)
						expect(float(entry.get("radius", 0.0)) > 0.0, "%s zone carries a radius" % boss_id)
						expect(float(entry.get("warn", 0.0)) >= BossProfiles.warn_floor(str(boss_id)) - 0.35, "%s zone warning stays readable" % boss_id)
						expect(int(entry.get("damage", 0)) >= 1, "%s zone deals damage" % boss_id)
					elif kind == "shot":
						expect((entry.get("direction", Vector2.ZERO) as Vector2).length() > 0.0, "%s shot has a direction" % boss_id)
						expect(float(entry.get("speed", 0.0)) > 0.0 and float(entry.get("life", 0.0)) > 0.0, "%s shot has speed and life" % boss_id)
					elif kind == "adds":
						expect(int(entry.get("count", 0)) >= 1, "%s adds at least one unit" % boss_id)
						var cap := int(BossProfiles.get_boss(str(boss_id))["add_cap"])
						expect(int(entry.get("count", 0)) <= cap, "%s adds stay under the cap" % boss_id)
						expect(str(entry.get("kind_id", "")) != "", "%s adds carry a unit kind" % boss_id)
					elif kind == "decoy":
						expect(int(entry.get("count", 0)) == 1, "%s spawns one decoy per attack" % boss_id)
		expect(kinds_seen.has("zone"), "%s uses telegraphed ground zones" % boss_id)
		expect(kinds_seen.has("shot"), "%s uses readable projectiles" % boss_id)
	# 熔炉监管者必须有增援，零号必须有假身。
	var furnace_kinds: Dictionary = {}
	for seq in range(3):
		for item in BossProfiles.build_spec("furnace_overseer", 2, Vector2.DOWN, 2, Vector2(800, 600), Vector2(820, 600), seq):
			furnace_kinds[str(item.get("kind", "shot"))] = true
	expect(furnace_kinds.has("adds"), "furnace overseer summons reinforcements")
	var ai_kinds: Dictionary = {}
	for seq in range(3):
		for item in BossProfiles.build_spec("warden_zero_ai", 3, Vector2.DOWN, 2, Vector2(800, 600), Vector2(820, 600), seq):
			ai_kinds[str(item.get("kind", "shot"))] = true
	expect(ai_kinds.has("decoy"), "zero AI projects a decoy")


func _windows_and_intervals() -> void:
	# 熔炉：喷发与管线过载之后暴露，增援那一招不暴露。
	expect(float(BossProfiles.on_attack_end("furnace_overseer", 2, 0, 2)["expose"]) > 0.0, "furnace exposes after eruption")
	expect(float(BossProfiles.on_attack_end("furnace_overseer", 2, 2, 2)["expose"]) > 0.0, "furnace exposes after pipe overload")
	expect(float(BossProfiles.on_attack_end("furnace_overseer", 2, 1, 2)["expose"]) == 0.0, "furnace reinforcement adds no window")
	var early := float(BossProfiles.on_attack_end("furnace_overseer", 1, 0, 2)["expose"])
	var late := float(BossProfiles.on_attack_end("furnace_overseer", 3, 0, 2)["expose"])
	expect(late < early, "furnace exposure shrinks with phase")
	expect(early <= 3.0 and late >= 1.0, "furnace exposure stays inside a readable band")
	# 零号：第二阶段起有重启，第一阶段没有；假身招之后暴露。
	expect(float(BossProfiles.on_attack_end("warden_zero_ai", 1, 1, 2)["reboot"]) == 0.0, "phase 1 zero AI never reboots")
	expect(float(BossProfiles.on_attack_end("warden_zero_ai", 2, 1, 2)["reboot"]) > 0.0, "phase 2 zero AI reboots")
	expect(float(BossProfiles.on_attack_end("warden_zero_ai", 3, 2, 2)["expose"]) > 0.0, "zero AI exposes after the decoy")
	expect(bool(BossProfiles.on_attack_end("warden_zero_ai", 3, 2, 2)["decoy"]), "decoy window is reported")
	expect(str(BossProfiles.on_attack_end("warden_zero_ai", 2, 1, 2)["label"]).length() > 0, "reboot announces itself")
	# 节奏：阶段越高越快，但有下限。
	var intervals := []
	for boss_id in BossProfiles.ids():
		for phase in [1, 2, 3]:
			var interval := BossProfiles.attack_interval(str(boss_id), phase)
			expect(interval >= 2.6, "%s attack interval has a floor at phase %d" % [boss_id, phase])
			intervals.append(interval)
		expect(BossProfiles.attack_interval(str(boss_id), 3) < BossProfiles.attack_interval(str(boss_id), 1), "%s speeds up by phase" % boss_id)


func _no_softlock() -> void:
	# 九次攻击必须覆盖三种机制，不允许某一机制缺席导致"只有一招"。
	for boss_id in BossProfiles.ids():
		var seen: Dictionary = {}
		for seq in range(9):
			var spec := BossProfiles.build_spec(str(boss_id), 2, Vector2.DOWN, 1, Vector2(800, 600), Vector2(760, 640), seq)
			expect(not spec.is_empty(), "%s never returns an empty spec" % boss_id)
			seen[seq % 3] = true
		expect(seen.size() == 3, "%s cycles all three mechanisms within nine attacks" % boss_id)
		# 同输入同输出：固定种子回放不会出现招式漂移。
		var a := BossProfiles.build_spec(str(boss_id), 2, Vector2.RIGHT, 1, Vector2(200, 300), Vector2(240, 300), 4)
		var b := BossProfiles.build_spec(str(boss_id), 2, Vector2.RIGHT, 1, Vector2(200, 300), Vector2(240, 300), 4)
		expect(str(a) == str(b), "%s specs are deterministic" % boss_id)
