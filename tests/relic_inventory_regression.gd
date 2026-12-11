extends SceneTree

const Game = preload("res://main.gd")
const Data = preload("res://data.gd")
const Relics1_2 = preload("res://systems/relics_1_2.gd")

var failures: Array[String] = []

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error("RELIC INVENTORY REGRESSION FAILURE: " + label)

## 把 1.2 藏品填到叠加上限，等价于「全收集」。
func _full_1_2_state() -> Dictionary:
	var out: Dictionary = {}
	for relic_id in Relics1_2.DEFINITIONS.keys():
		var def: Dictionary = Relics1_2.DEFINITIONS[relic_id]
		var rule := str(def.get("stack_rule", "none"))
		var entry := {"stacks": 1}
		if rule == "unique":
			entry["value"] = 1.0
		elif rule in ["additive_capped", "duration_extension"]:
			entry["value"] = float(def.get("stack_cap", 0.0))
		elif rule == "charge_limited":
			entry["charges"] = int(def.get("stack_cap", 4))
		out[relic_id] = entry
	return out

func _initialize() -> void:
	var game := Game.new()
	var relics: Dictionary = {}
	var upgrades: Dictionary = {}
	var added := 0
	for relic_id in Data.RELICS.keys():
		if relic_id == "phoenix" or added >= 7:
			continue
		relics[relic_id] = 0.0
		upgrades[relic_id] = 1
		added += 1
	game.set("relics", relics)
	game.set("relic_upgrades", upgrades)
	_expect(added == 7, "test fixture contains seven unique relics")
	# 1.2 藏品填满上限，只有 phoenix 与未选中的旧藏品留在池中。
	game.set("relic_1_2_state", _full_1_2_state())
	var pool_after_seven: Array = game.call("available_relic_pool")
	_expect(pool_after_seven.has("phoenix"), "unowned one-time Phoenix remains obtainable")
	_expect(not pool_after_seven.is_empty(), "pool still offers relics beyond the seven owned")

	# A consumed Phoenix is absent from the active inventory and therefore returns to the pool.
	relics["phoenix"] = 0.0
	upgrades["phoenix"] = 0
	game.set("relics", relics)
	game.set("relic_upgrades", upgrades)
	relics.erase("phoenix")
	upgrades.erase("phoenix")
	game.set("relics", relics)
	game.set("relic_upgrades", upgrades)
	_expect((game.call("available_relic_pool") as Array).has("phoenix"), "consumed one-time Phoenix can be reacquired")

	# Once every relic is owned and its limited upgrade is exhausted, the fallback is a shield.
	var all_relics: Dictionary = {}
	var all_upgrades: Dictionary = {}
	for relic_id in Data.RELICS.keys():
		all_relics[relic_id] = 0.0
		all_upgrades[relic_id] = 1
	game.set("relics", all_relics)
	game.set("relic_upgrades", all_upgrades)
	game.set("relic_1_2_state", _full_1_2_state())
	game.set("chest_shields", [])
	game.set("run_shield_gained", 0)
	_expect((game.call("available_relic_pool") as Array).is_empty(), "fully collected and upgraded relic pool is empty")
	game.call("award_chest_exhaustion_shield")
	_expect((game.get("chest_shields") as Array).size() == 1 and is_equal_approx(float((game.get("chest_shields") as Array)[0]), 10.0), "exhausted chest grants exactly ten seconds of shield")
	_expect(int(game.get("run_shield_gained")) == 1, "shield fallback increments run shield statistics")

	# The exhausted-pool branch returns before any choice UI is opened.
	var source := FileAccess.get_file_as_string("res://main.gd")
	var open_start := source.find("func open_chest()")
	var open_end := source.find("func grant_relic(", open_start)
	var chest_source := source.substr(open_start, open_end - open_start)
	_expect(chest_source.find("if pool.is_empty()") < chest_source.find("choosing = true"), "exhausted chest exits before opening selection UI")

	if failures.is_empty():
		print("RELIC INVENTORY REGRESSION PASS: uncapped inventory, Phoenix reacquisition, shield fallback")
		game.free()
		quit(0)
	else:
		push_error("RELIC INVENTORY REGRESSION FAILED: %d checks" % failures.size())
		game.free()
		quit(1)
