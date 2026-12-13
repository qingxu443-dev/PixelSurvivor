extends SceneTree

## batch 27：撤离事件池的场景级接线（真实 main.tscn）。
##
## 纯逻辑测试只能证明"抽得对、排得对"，证明不了事件真的能落到世界里。
## 这里逐个强制开始五个事件，检查它们是否真的改到了对应的运行时状态：
## 刷出守卫、给设施断电、刷出巡逻精英、救援进度、撤离信号中断。

const MissionGraph = preload("res://systems/mission_graph.gd")
const FacilitySites = preload("res://systems/facility_sites_1_2.gd")
const ExtractionFlow = preload("res://systems/extraction_flow.gd")

var game: Node2D
var failures: Array[String] = []
var assertions := 0


func _expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("EXTRACTION EVENT SCENE FAILURE: " + label)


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

	_click_card("start_run")
	_click_card("mode:extraction")
	# 1.2 §34：首次进入撤离模式会先弹规则说明（可跳过）；已看过的档不会再出现。
	for card in (game.get("cards") as Array):
		if str(card.get("id", "")) == "rules_continue":
			_click_card("rules_continue")
			break
	_click_card("hero:mage")
	_click_card("map:industrial")
	_click_card("difficulty:normal")
	await process_frame
	game.set("invincible", 999.0)
	_expect(str(game.get("mode_id")) == "extraction", "撤离模式已进入")

	var state: Dictionary = game.get("ext_event_state")
	_expect(not state.is_empty(), "调度器必须在本局初始化")
	var queue: Array = state.get("queue", [])
	_expect(queue.size() >= 2 and queue.size() <= 3, "本局抽到 2～3 个撤离事件")

	# --- 失联补给箱 ---
	game.call("_begin_ext_event", "supply_cache")
	_expect(str(game.get("ext_event_id")) == "supply_cache", "补给箱事件已开始")
	game.call("_activate_ext_event")
	_expect(int(game.get("ext_event_uid")) >= 0, "补给箱必须刷出守卫精英")
	game.call("_finish_ext_event", "timeout")
	_expect(str(game.get("ext_event_id")) == "", "事件超时后必须清空")

	# --- 临时电力故障 ---
	game.call("_begin_ext_event", "power_fault")
	game.call("_activate_ext_event")
	var site_index := int(game.get("ext_event_site"))
	var sites: Array = game.get("facility_sites")
	_expect(site_index >= 0, "断电事件必须选中一处设施")
	_expect(FacilitySites.faulted(sites, site_index), "设施必须真的进入断电状态")
	# 抢修：把玩家挪到设施旁，推进设施与事件状态机
	var site: Dictionary = sites[site_index]
	game.set("pos", Vector2(site["pos"]))
	var started := FacilitySites.begin_channel(sites, site_index, Vector2(site["pos"]))
	_expect(bool(started.get("ok", false)), "断电设施必须可以开始抢修")
	for i in range(12):
		game.call("update_facilities", 0.5)
		game.call("_update_extraction_events", 0.5)
	_expect(str(game.get("ext_event_id")) == "", "抢修完成后断电事件必须收尾")
	_expect(not FacilitySites.faulted(sites, site_index), "抢修后设施必须恢复供电")

	# --- 精英巡逻队 ---
	game.call("_begin_ext_event", "elite_patrol")
	game.call("_activate_ext_event")
	_expect(int(game.get("ext_event_uid")) >= 0, "巡逻队必须刷出精英")
	game.call("_finish_ext_event", "timeout")

	# --- 求救信号：站进信号点推满 6 秒 ---
	game.call("_begin_ext_event", "distress_signal")
	game.call("_activate_ext_event")
	var signal_pos: Vector2 = game.get("ext_event_pos")
	game.set("pos", signal_pos)
	for i in range(16):
		game.call("_update_extraction_events", 0.5)
	_expect(str(game.get("ext_event_id")) == "", "救援完成后事件必须收尾")

	# --- 撤离点异常：先完成主任务，再制造信号中断 ---
	var mission: Dictionary = game.get("extraction_mission")
	var ctx: Dictionary = game.get("extraction_ctx")
	MissionGraph.interact(mission, "main", ctx)
	game.set("extraction_mission", mission)
	game.set("extraction_ctx", ctx)
	game.call("_begin_ext_event", "extraction_delay")
	_expect(str(game.get("ext_event_id")) == "extraction_delay", "主任务完成后撤离点异常应立即生效")
	game.call("_activate_ext_event")
	var flow: Dictionary = game.get("extraction_flow")
	_expect(not bool(flow.get("signal_available", true)), "撤离信号必须被中断")
	for i in range(45):
		game.call("_update_extraction_events", 0.5)
	_expect(bool(flow.get("signal_available", false)), "异常结束后撤离信号必须恢复")

	print("EXTRACTION EVENT SCENE: assertions=%d failures=%d" % [assertions, failures.size()])
	if failures.is_empty():
		print("EXTRACTION EVENT SCENE: ALL PASS")
		quit(0)
	else:
		for item in failures:
			print(" - " + item)
		quit(1)
