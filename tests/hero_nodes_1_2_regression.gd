extends SceneTree

## 1.2 R7 / R8 回归。
## R7：佩施塔 18 个普通节点可抽取、每分支 3 阶封顶、抽到节点才升阶。
## R8：两名角色的数值常量与 HeroSpec 一致，main 的攻速也来自 HeroSpec。

const HeroSpec = preload("res://core/hero_spec_1_2.gd")
const PeschtaCompanion = preload("res://systems/peschta_companion.gd")
const LapplandBlades = preload("res://systems/lappland_blades.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("HERO NODES FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_threefold_rotation()
	_test_node_table()
	_test_spec_authority()
	await _test_node_drafting()

	game.free()
	if failures.is_empty():
		print("HERO NODES REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("HERO NODES REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _test_threefold_rotation() -> void:
	var c := PeschtaCompanion.create(6.0, {}, {"threefold_rotation": true, "winter_hunt": true})
	expect(not PeschtaCompanion.rotation_active(c), "no tri-form buff before a full cycle")
	for i in 3:
		PeschtaCompanion.auto_cycle(c)
	expect(PeschtaCompanion.rotation_active(c), "a full cycle opens the six second tri-form buff")
	expect(PeschtaCompanion.winter_hunt_active(c), "a full cycle also opens the four second multi-target hunt")
	PeschtaCompanion.tick_boosts(c, 4.1)
	expect(not PeschtaCompanion.winter_hunt_active(c), "the multi-target hunt ends after four seconds")
	expect(PeschtaCompanion.rotation_active(c), "the tri-form buff outlives the hunt")
	PeschtaCompanion.tick_boosts(c, 2.0)
	expect(not PeschtaCompanion.rotation_active(c), "the tri-form buff ends after six seconds")


func _test_node_table() -> void:
	expect(HeroSpec.PESCHTA_NODE_TABLE.size() == 18, "the node table holds 18 nodes")
	expect(HeroSpec.PESCHTA_NODE_CAP == 3, "each branch holds three node tiers")
	var per_branch := {}
	for node_id in HeroSpec.PESCHTA_NODE_TABLE:
		var branch := HeroSpec.node_branch(str(node_id))
		per_branch[branch] = int(per_branch.get(branch, 0)) + 1
	expect(per_branch.size() == 6, "the 18 nodes spread over six branches")
	var all_three := true
	for branch in per_branch:
		if int(per_branch[branch]) != 3:
			all_three = false
	expect(all_three, "every branch has exactly three tiers")
	# 抽取顺序：0→01，1→02，2→03，3→空。
	var first := HeroSpec.next_node("vow_guard", 0)
	var second := HeroSpec.next_node("vow_guard", 1)
	var third := HeroSpec.next_node("vow_guard", 2)
	expect(first == "vow_guard_01", "the first tier is the level-1 node")
	expect(second == "vow_guard_02", "the second tier is the level-2 node")
	expect(third == "vow_guard_03", "the third tier is the level-3 node")
	expect(HeroSpec.next_node("vow_guard", 3) == "", "a maxed branch offers no more nodes")
	# 节点文本必须带实际数值，不能是空泛描述。
	var node := HeroSpec.node_data("thorn_hunt_02")
	expect(str(node.get("desc", "")).contains("+1"), "node text carries concrete numbers")


func _test_spec_authority() -> void:
	expect(is_equal_approx(float(PeschtaCompanion.COMPANION_HP_RATIO), float(HeroSpec.COMPANION_DEFAULTS["max_hp_ratio"])),
		"companion HP ratio comes from HeroSpec")
	expect(is_equal_approx(float(PeschtaCompanion.TRANSFER_CAP_RATIO), float(HeroSpec.COMPANION_DEFAULTS["transfer_cap_ratio"])),
		"transfer cap comes from HeroSpec")
	expect(int(PeschtaCompanion.RECALL_BASE_COST) == int(HeroSpec.COMPANION_DEFAULTS["recall_cost"]),
		"recall cost comes from HeroSpec")
	expect(int(PeschtaCompanion.RESOURCE_BASE_CAP) == int(HeroSpec.COMPANION_DEFAULTS["resource_cap"]),
		"resource cap comes from HeroSpec")
	expect(is_equal_approx(float(PeschtaCompanion.ATTACK_BASE_COEFFICIENT), float(HeroSpec.BALANCE["peschta"]["companion_attack_coefficient"])),
		"companion damage coefficient comes from HeroSpec")
	expect(is_equal_approx(float(LapplandBlades.BLADE_COEFFICIENT), float(HeroSpec.BALANCE["lappland"]["blade_coefficient"])),
		"blade coefficient comes from HeroSpec")
	expect(is_equal_approx(float(LapplandBlades.BASE_ATTACK_INTERVAL), float(HeroSpec.BALANCE["lappland"]["attack_interval"])),
		"blade attack interval comes from HeroSpec")
	expect(is_equal_approx(float(LapplandBlades.HIT_STREAK_STEP), float(HeroSpec.BALANCE["lappland"]["hit_streak_step"])),
		"streak step comes from HeroSpec")
	expect(int(LapplandBlades.BLADE_COUNT) == int(HeroSpec.BALANCE["lappland"]["blade_count"]),
		"blade count comes from HeroSpec")


func _test_node_drafting() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("hero", "peschta")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	game.call("start_new_run")
	game.set("choosing", false)
	expect(int(game.call("_branch_level_cap")) == 3, "Peschta branches cap at three tiers")

	# 抽第一张专属：必须是节点 ID，并且把分支推到 1 阶。
	game.set("xp", 99999.0)
	game.call("level_up")
	game.set("choose_delay", 0.0)
	var cards: Array = game.get("cards")
	var node_card: Dictionary = {}
	for card in cards:
		if HeroSpec.node_branch(str(card.get("id", ""))) != "":
			node_card = card
			break
	expect(not node_card.is_empty(), "exclusive cards are node cards, not branch cards")
	if node_card.is_empty():
		return
	var node_id := str(node_card["id"])
	var branch := HeroSpec.node_branch(node_id)
	game.call("choose", node_card)
	expect(int(game.call("lv", branch)) == 1, "taking a node raises its branch by one tier")
	expect(int(game.call("lv", node_id)) == 1, "the node itself is recorded for the codex")

	# 同一分支连抽三张：分支不一定每级都出，最多试 12 级。
	for tier in [2, 3]:
		var next_card: Dictionary = {}
		for attempt in 12:
			game.set("choosing", false)
			game.set("xp", 99999.0)
			game.call("level_up")
			game.set("choose_delay", 0.0)
			for card in game.get("cards"):
				if HeroSpec.node_branch(str(card.get("id", ""))) == branch:
					next_card = card
					break
			if not next_card.is_empty():
				break
		expect(not next_card.is_empty(), "the branch keeps offering its next tier (%d)" % tier)
		if next_card.is_empty():
			break
		game.call("choose", next_card)
	expect(int(game.call("lv", branch)) == 3, "three nodes take the branch to tier three")
	game.set("choosing", false)
	game.set("xp", 99999.0)
	game.call("level_up")
	game.set("choose_delay", 0.0)
	var maxed_offer := false
	for card in game.get("cards"):
		if HeroSpec.node_branch(str(card.get("id", ""))) == branch:
			maxed_offer = true
	expect(not maxed_offer, "a maxed branch stops appearing in the draft")
