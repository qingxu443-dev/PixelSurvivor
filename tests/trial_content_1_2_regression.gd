extends SceneTree

## 1.2 两名角色专属试炼的内容层回归：
## 时间轴分离、节点稳定度/失守/修复、守卫精英、腐化区、阶段临时强化、
## 首领阶段与遭遇隔离。全部为纯数据层校验，不需要启动场景。

const TrialRunner = preload("res://challenges/trial_runner.gd")
const ChallengeFramework = preload("res://core/challenge_framework.gd")
const ModeRegistry = preload("res://core/mode_registry.gd")

var failures: Array[String] = []

func expect(cond: bool, label: String) -> void:
	if not cond:
		failures.append(label)
		push_error("TRIAL CONTENT FAILURE: " + label)

func _initialize() -> void:
	_test_timelines()
	_test_node_flow()
	_test_stability_and_repair()
	_test_corruption()
	_test_buffs()
	_test_boss_phases_and_isolation()
	_test_registry_params()

	if failures.is_empty():
		print("TRIAL CONTENT 1.2 REGRESSION PASS (6 checks)")
		quit(0)
	else:
		push_error("TRIAL CONTENT 1.2 REGRESSION FAILED: %d checks" % failures.size())
		quit(1)

func _winter() -> Dictionary:
	var state := TrialRunner.create("winter_return", "peschta", {
		"node_count": 2, "node_label": "枯枝节点", "boss_name": "枯冠猎主",
		"boss_at": 210.0, "node_spread": 420.0, "node_radius": 58.0,
	})
	TrialRunner.place_nodes(state, Vector2(800, 600))
	TrialRunner.place_corruption(state, Vector2(800, 600))
	return state

func _test_timelines() -> void:
	var winter: Dictionary = ChallengeFramework.TIMELINES["winter_return"]
	var moon: Dictionary = ChallengeFramework.TIMELINES["moonhunt"]
	expect((winter["stages"] as Array).size() == 4, "winter timeline has four stages")
	expect(float((winter["stages"] as Array)[1]["start"]) == 60.0, "winter stage 2 starts at 60s")
	expect(float((moon["stages"] as Array)[1]["start"]) == 45.0, "moonhunt stage 2 starts at 45s")
	expect(float((moon["stages"] as Array)[2]["start"]) == 105.0, "moonhunt stage 3 starts at 105s")
	expect(float((moon["stages"] as Array)[3]["start"]) == 180.0, "moonhunt stage 4 starts at 180s")
	expect(ChallengeFramework.stage_at(50.0, "winter_return") == 0, "winter at 50s is still stage 1")
	expect(ChallengeFramework.stage_at(50.0, "moonhunt") == 1, "moonhunt at 50s is already stage 2")

func _test_node_flow() -> void:
	var state := _winter()
	var nodes: Array = state["nodes"]
	expect(nodes.size() == 2, "two nodes placed for a 2-node trial")
	expect(not bool(nodes[0]["active"]), "nodes start inactive")
	expect(float(nodes[0]["stability"]) == 1.0, "nodes start fully stable")
	var first := TrialRunner.activate_node(state, "node_0")
	expect(bool(first.get("guard", false)), "activation first spawns a guard elite")
	expect(not bool(first.get("activated", false)), "guarded node is not counted before the guard dies")
	expect(str(first.get("guard_kind", "")) == "枯枝守卫", "winter guard is 枯枝守卫")
	var resolved := TrialRunner.resolve_guard_defeated(state, "node_0")
	expect(bool(resolved.get("activated", false)), "killing the guard activates the node")
	expect(int(state["nodes_activated"]) == 1, "one node counted after the guard dies")
	TrialRunner.activate_node(state, "node_1")
	var done := TrialRunner.resolve_guard_defeated(state, "node_1")
	expect(bool(done.get("all_active", false)), "all nodes active once both guards die")
	expect(not bool(TrialRunner.resolve_guard_defeated(state, "node_1").get("activated", true)), "guard resolution is idempotent")

func _test_stability_and_repair() -> void:
	var state := _winter()
	state["config"]["guard_enabled"] = false
	TrialRunner.activate_node(state, "node_0")
	var far := Vector2(40, 40)
	var events: Array = []
	for i in range(600):
		events.append_array(TrialRunner.stability_tick(state, 0.1, far, true))
	expect(float((state["nodes"] as Array)[0]["stability"]) < 1.0, "leaving a node in corruption drains stability")
	expect(events.has("node_unstable"), "stability crossing the warning line emits node_unstable")
	# 继续流失到 0 → 失守，计数回退。
	for i in range(4000):
		TrialRunner.stability_tick(state, 0.1, far, true)
	expect(float((state["nodes"] as Array)[0]["stability"]) <= 0.0, "stability reaches zero")
	expect(not bool((state["nodes"] as Array)[0]["active"]), "a lost node stops being active")
	expect(int(state["nodes_activated"]) == 0, "losing the node rolls the activation count back")
	var repair := TrialRunner.repair_node(state, "node_0")
	expect(bool(repair.get("repaired", false)), "a lost node can be repaired by interaction")
	expect(bool(repair.get("reactivated", false)), "repairing past zero reactivates the node")
	expect(int(state["nodes_activated"]) == 1, "reactivated node counts again")

func _test_corruption() -> void:
	var state := _winter()
	expect((state["corruption"] as Array).size() == 2, "two corruption zones are placed by default")
	expect(TrialRunner.in_corruption(state, Vector2((state["corruption"] as Array)[0]["pos"])), "zone centre counts as inside corruption")
	expect(not TrialRunner.in_corruption(state, Vector2(20, 20)), "far point is outside corruption")

func _test_buffs() -> void:
	var state := _winter()
	var stage_one := TrialRunner.grant_buff(state, 1)
	expect(not stage_one.is_empty(), "stage 1 grants a temporary buff")
	expect((state["temporary_buffs"] as Array).size() == 1, "buffs accumulate one per stage")
	expect(TrialRunner.grant_buff(state, 1).is_empty(), "the same stage cannot grant twice")
	var mods := TrialRunner.buff_modifiers(state)
	expect(float(mods["move_speed"]) > 0.0, "the first winter buff raises move speed")
	var stage_two := TrialRunner.grant_buff(state, 2)
	var stage_three := TrialRunner.grant_buff(state, 3)
	expect(not stage_two.is_empty() and not stage_three.is_empty(), "stages 2 and 3 grant distinct buffs")
	expect((state["temporary_buffs"] as Array).size() == 3, "exactly three temporary buffs per run")
	expect(TrialRunner.grant_buff(state, 4).is_empty(), "no fourth buff is available")
	expect(TrialRunner.validate(state).is_empty(), "state with three buffs still validates")
	var moon := TrialRunner.create("moonhunt", "lappland", {"node_count": 4, "boss_name": "狩场主宰", "boss_at": 180.0})
	expect((TrialRunner.buff_library("moonhunt") as Array).size() == 3, "moonhunt has its own three buffs")
	expect((TrialRunner.buff_library("moonhunt") as Array)[0]["id"] != (TrialRunner.buff_library("winter_return") as Array)[0]["id"], "buff libraries do not share ids")
	expect(TrialRunner.validate(moon).is_empty(), "fresh moonhunt state validates")
	# 专属强化不能只是属性换皮：两条试炼各有一个「改机制」的强化，必须能被数据层查出来。
	var winter_mech := {}
	for buff in TrialRunner.buff_library("winter_return"):
		if float((buff as Dictionary).get("form_echo", 0.0)) > 0.0:
			winter_mech = buff
	expect(not winter_mech.is_empty(), "winter trial has a form-echo mechanic buff")
	expect(str(winter_mech.get("desc", "")).find("形态") >= 0, "form-echo buff explains the mechanic in its text")
	var moon_mech := {}
	for buff in TrialRunner.buff_library("moonhunt"):
		if float((buff as Dictionary).get("blade_ricochet", 0.0)) > 0.0:
			moon_mech = buff
	expect(not moon_mech.is_empty(), "moonhunt trial has a blade-ricochet mechanic buff")
	expect(str(moon_mech.get("desc", "")).find("弹射") >= 0, "ricochet buff explains the mechanic in its text")

func _test_boss_phases_and_isolation() -> void:
	expect(TrialRunner.boss_phase(0.0) == 1, "boss starts in phase 1")
	expect(TrialRunner.boss_phase(40.0) == 2, "boss reaches phase 2 after 38s")
	expect(TrialRunner.boss_phase(80.0) == 3, "boss reaches phase 3 after 76s")
	expect(TrialRunner.boss_phase_text("winter_return", 2).contains("落冠"), "winter phase 2 names its mechanic")
	expect(TrialRunner.boss_phase_text("moonhunt", 3).contains("狩场咆哮"), "moonhunt phase 3 unlocks the roar move")
	expect((TrialRunner.boss_spec("moonhunt").get("moves", []) as Array).size() == 4, "moonhunt boss has four moves")
	var state := _winter()
	var isolation := TrialRunner.isolation(state)
	expect(str(isolation.get("owner", "")) == "winter_return", "isolation is owned by the trial")
	expect(bool(isolation.get("suppress_other_aggro", false)), "trial suppresses foreign aggro")
	# 首领登场后 tick 会推进阶段并只发一次事件。
	state["boss_spawned"] = true
	state["boss_time"] = 0.0
	expect(TrialRunner.tick(state, 0.1, 40.0).has("boss_phase"), "crossing phase 2 emits boss_phase")
	expect(not TrialRunner.tick(state, 0.1, 41.0).has("boss_phase"), "the same phase is not re-emitted")

func _test_registry_params() -> void:
	var winter: Dictionary = ModeRegistry.CHALLENGES["winter_return"]["trial"]
	var moon: Dictionary = ModeRegistry.CHALLENGES["moonhunt"]["trial"]
	expect(float(winter.get("boss_at", 0.0)) == 210.0, "winter trial fallback boss time is 3:30")
	expect(float(moon.get("boss_at", 0.0)) == 180.0, "moonhunt trial fallback boss time is 3:00")
	expect(str(winter.get("guard_kind", "")) == "枯枝守卫", "winter registry names its guard")
	expect(str(moon.get("guard_kind", "")) == "裂面猎手", "moonhunt registry names its guard")
