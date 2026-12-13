extends SceneTree

## 1.2 撤离模式接入回归：真实驱动 main.gd 走完一局限时撤离。
## 覆盖模式入口、终端交互、信标启动、守点、倒计时、结算入账与守点区保护。

const MissionGraph = preload("res://systems/mission_graph.gd")
const RunContext = preload("res://core/run_context.gd")
const ExtractionFlow = preload("res://systems/extraction_flow.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("EXTRACTION MODE FAILURE: " + label)


func _click_card(card_id: String) -> void:
	var offers: Array = game.get("cards")
	for index in offers.size():
		if str(offers[index].get("id", "")) == card_id:
			var buttons: Array = game.get("card_buttons")
			if index < buttons.size() and is_instance_valid(buttons[index]):
				buttons[index].pressed.emit()
			else:
				game.call("choose", offers[index])
			return
	_expect(false, "card not found: " + card_id)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	# --- 模式入口 ---
	_click_card("start_run")
	_expect(str(game.get("title").text).contains("选择作战模式"), "mode selection title")
	_click_card("mode:extraction")
	# 1.2 §34：首次进入撤离模式会先弹规则说明（可跳过）；已看过的档不会再出现。
	for card in (game.get("cards") as Array):
		if str(card.get("id", "")) == "rules_continue":
			_click_card("rules_continue")
			break
	_expect(str(game.get("title").text).contains("选择出战角色"), "hero selection follows the extraction mode")
	_click_card("hero:mage")
	_click_card("map:industrial")
	_click_card("difficulty:normal")
	await process_frame
	_expect(str(game.get("mode_id")) == "extraction", "extraction mode is active")
	_expect(not bool(game.get("choosing")), "extraction run reaches gameplay")

	var flow: Dictionary = game.get("extraction_flow")
	var ctx: Dictionary = game.get("extraction_ctx")
	var mission: Dictionary = game.get("extraction_mission")
	_expect(not flow.is_empty() and not ctx.is_empty() and not mission.is_empty(), "extraction systems are initialised")
	_expect(str(ctx.get("phase", "")) == RunContext.PHASE_EXPLORE, "the run starts in the explore phase")
	_expect(ExtractionFlow.validate(flow).is_empty(), "extraction flow validates: " + str(ExtractionFlow.validate(flow)))
	_expect(MissionGraph.validate(mission).is_empty(), "mission graph validates")
	var device: Vector2 = game.get("extraction_device_pos")
	var pad: Vector2 = game.get("extraction_pad_pos")
	_expect(device.distance_to(pad) > 200.0, "the device and the extraction pad are genuinely apart")
	game.set("invincible", 999.0)

	# --- 暂停界面必须能查到本关的机制与目标 ---
	game.call("toggle_pause")
	_expect(bool(game.get("paused")), "the run pauses")
	var pause_cards: Array = game.get("cards")
	var has_brief := false
	for card in pause_cards:
		if str(card.get("id", "")) == "mission_brief":
			has_brief = true
	_expect(has_brief, "the pause menu offers the mission briefing")
	game.call("choose", {"id": "mission_brief"})
	# 1.2 起正文放进可滚动的 detail_scroll（info 只保留"可滚动"提示），
	# 否则长简报会从面板底边漏出去、也没法滑动。
	var brief_scroll: ScrollContainer = game.get("detail_scroll")
	_expect(bool(brief_scroll.visible), "the briefing body is scrollable")
	_expect(int(brief_scroll.vertical_scroll_mode) == ScrollContainer.SCROLL_MODE_AUTO, "the briefing body allows vertical scrolling")
	var brief_text := ""
	for child in game.get("detail_list").get_children():
		if child is Label:
			brief_text += str(child.text)
	_expect(brief_text.contains("通关目标"), "the briefing states the objective")
	_expect(brief_text.contains("机制详解"), "the briefing explains the mechanics")
	_expect(brief_text.contains("操作引导"), "the briefing gives guidance")
	_expect(brief_text.contains("撤离区范围内永远不会刷怪"), "the briefing states the safe-zone rule")
	game.call("choose", {"id": "mission_brief_back"})
	game.call("toggle_pause")
	_expect(not bool(game.get("paused")), "the run resumes after reading the briefing")

	# --- 终端交互：主任务未完成时撤离点不开放 ---
	game.set("pos", pad)
	game.call("update_facilities", 0.016)
	_expect(str(game.get("extraction_interact")) == "pad", "standing on the pad offers the pad interaction")
	game.call("open_facility")
	_expect(not MissionGraph.main_done(mission), "the main objective is still pending")
	_expect(str(ctx.get("phase", "")) != RunContext.PHASE_BEACON, "the beacon cannot start before the objective")
	_expect(not bool(ExtractionFlow.can_start_beacon(flow)), "extraction is locked until the main objective is done")

	game.set("pos", device)
	game.call("update_facilities", 0.016)
	_expect(str(game.get("extraction_interact")) == "device", "standing on the device offers the device interaction")
	game.call("open_facility")
	_expect(MissionGraph.main_done(mission), "the main objective completes at the device")
	_expect(bool(ExtractionFlow.can_start_beacon(flow)), "the extraction point opens once the objective is done")

	# --- 信标与守点 ---
	game.set("pos", pad)
	game.call("update_facilities", 0.016)
	game.call("open_facility")
	_expect(str(ctx.get("phase", "")) == RunContext.PHASE_BEACON, "the beacon starts on the pad")
	game.call("_update_extraction", 8.2)
	_expect(str(ctx.get("phase", "")) == RunContext.PHASE_HOLD, "the beacon completes into the hold phase")
	game.call("_update_extraction", 30.2)
	_expect(str(ctx.get("phase", "")) == RunContext.PHASE_COUNTDOWN, "the hold completes into the global countdown")
	game.call("_update_extraction", 90.2)
	_expect(bool(game.get("extraction_resolved")), "holding through the countdown resolves the run")
	var pending: Dictionary = game.get("pending_run_result")
	_expect(bool(pending.get("success", false)), "holding through the countdown is a success")
	_expect(str(pending.get("reason", "")) == "撤离成功", "success reason is recorded: " + str(pending.get("reason", "")))
	var ledger: Dictionary = game.get("extraction_ledger")
	_expect((ledger.get("rewards", {}) as Dictionary).size() == 1, "the extraction reward is claimed exactly once")
	var rewards: Dictionary = ledger.get("rewards", {})
	for key in rewards:
		_expect(str(key).contains("extraction"), "the reward uses the composite dedupe key")
	game.call("resolve_pending_run_end")
	await process_frame
	_expect(bool(game.get("dead")), "the run finalises into the result screen")
	var run_result: Dictionary = game.get("run_result")
	_expect(bool(run_result.get("success", false)), "the final result records the success")

	# --- 失败路径：离开守点区后倒计时结束 ---
	_start_second_run()
	await process_frame
	var ctx2: Dictionary = game.get("extraction_ctx")
	var mission2: Dictionary = game.get("extraction_mission")
	game.set("pos", game.get("extraction_device_pos"))
	game.call("update_facilities", 0.016)
	game.call("open_facility")
	_expect(MissionGraph.main_done(mission2), "second run completes the objective")
	game.set("pos", game.get("extraction_pad_pos"))
	game.call("update_facilities", 0.016)
	game.call("open_facility")
	game.call("_update_extraction", 8.2)
	game.call("_update_extraction", 30.2)
	_expect(str(ctx2.get("phase", "")) == RunContext.PHASE_COUNTDOWN, "second run reaches the countdown")
	game.set("pos", Vector2(120, 120))  # 离开撤离区
	game.call("_update_extraction", 90.2)
	_expect(bool(game.get("extraction_resolved")), "leaving the hold area resolves the run as a failure")
	var pending2: Dictionary = game.get("pending_run_result")
	_expect(not bool(pending2.get("success", true)), "leaving the hold area is a failure")
	var ledger2: Dictionary = game.get("extraction_ledger")
	_expect((ledger2.get("rewards", {}) as Dictionary).is_empty(), "a failed run grants no reward")

	# --- 守点区不得刷怪 ---
	_start_second_run()
	await process_frame
	var hold_cells: Array = game.call("_extraction_hold_cells")
	_expect(hold_cells.size() > 0, "the hold area maps to grid cells")
	var pad2: Vector2 = game.get("extraction_pad_pos")
	game.set("pos", Vector2(80, 80))
	game.call("_spawn_extraction_wave", 30.0)
	var enemies: Array = game.get("enemies")
	var inside := 0
	for enemy in enemies:
		if (enemy["pos"] as Vector2).distance_to(pad2) <= 96.0:
			inside += 1
	_expect(inside == 0, "no enemy spawns inside the hold area, found %d" % inside)

	if failures.is_empty():
		print("EXTRACTION MODE REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("EXTRACTION MODE REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


func _start_second_run() -> void:
	game.set("mode_id", "extraction")
	game.set("hero", "mage")
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	game.call("start_new_run")
