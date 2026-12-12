extends RefCounted

## 1.2 WP7 — 两张撤离地图的主题 Boss（预案 §6.1 / §6.2 / §6.3）。
##
## 只做"数据 + 招式表"，不碰 main.gd 的 Boss 主体状态机：
## 主流程已有的 boss_timer / boss_warning / boss_attack_spec 三个原语足够承载
## 预案要求的"预警 → 判定 → 恢复"节奏，这里只负责按阶段产出招式。
##
## 覆盖 §6.3 通用验收：
##  - 每名 Boss 至少三种有区别的攻击机制（熔炉喷发/机械增援/管线过载、信号脉冲/区域锁定/投影复制）；
##  - 每种机制都有预警（zone 的 warn、shot 的 boss_warning 窗口）与结束反馈；
##  - 不靠堆血：核心暴露窗口 EXPOSE_MULTIPLIER 才是主要输出手段，重启期反而是减伤；
##  - 召唤有上限（add_cap / 每次最多 1 个假身）。
##
## 数值已冻结为 1.2 内容基线（BOSS-01~12，见 docs/NUMBERS_1_2_BASELINE.md），
## 冻结的是「发售用基线」，不是「实机平衡已验证」；击杀时长等实测项仍待真机记录。

const SCHEMA_VERSION := 1
const PLACEHOLDER := false
## 1.2 收尾：数值冻结为内容基线（详见 docs/NUMBERS_1_2_BASELINE.md）。
## BALANCE_VERIFIED 为 false 表示「基线已定、实机平衡仍待验收」，不要把基线条目当实测结论。
const FREEZE_TAG := "1.2-baseline-r1"
const BALANCE_VERIFIED := false
const EXPOSE_MULTIPLIER := 1.5
const REBOOT_ARMOR := 0.35
const MAX_ADD_CAP := 3

const BOSSES := {
	"furnace_overseer": {
		"name": "熔炉监管者",
		"map_id": "industrial",
		"role": "场地控制与机械增援",
		"hp": 1650.0, "size": 48.0, "speed": 22.0,
		"weakness_nodes": 2, "counter_window": 1.4,
		"mechanics": ["熔炉喷发", "机械增援", "管线过载", "核心暴露"],
		"phases": [
			"熔炉喷发 + 单点增援",
			"管线过载 + 双向喷发",
			"核心暴露更短、增援更密",
		],
		"weakness": "熔炉喷发结束后核心短暂暴露；管线过载留下的安全缝是唯一稳定的输出位。",
		"add_kind": "bomber",
		"add_cap": 3,
		"decoy": false,
		"color": "ff8b43",
	},
	"warden_zero_ai": {
		"name": "零号监管 AI",
		"map_id": "city",
		"role": "电子干扰与目标欺骗",
		"hp": 1500.0, "size": 44.0, "speed": 26.0,
		"weakness_nodes": 2, "counter_window": 1.3,
		"mechanics": ["信号脉冲", "投影复制", "区域锁定", "系统重启"],
		"phases": [
			"信号脉冲 + 区域锁定",
			"投影复制加入，假身同步推进",
			"系统重启更频繁，暴露窗口更短",
		],
		"weakness": "假身没有核心光点；系统重启期间减伤，重启结束后核心暴露。",
		"add_kind": "tracking_drone",
		"add_cap": 2,
		"decoy": true,
		"color": "7fd6ff",
	},
}


static func ids() -> Array:
	var out: Array = BOSSES.keys()
	out.sort()
	return out


static func get_boss(boss_id: String) -> Dictionary:
	return BOSSES.get(boss_id, {})


static func name_of(boss_id: String) -> String:
	return str((BOSSES.get(boss_id, {}) as Dictionary).get("name", ""))


## 撤离模式才换 1.2 Boss：生存/无限/挑战继续用 1.1 的地图 Boss，避免动冻结数值。
static func for_map(map_id: String, mode_id: String) -> String:
	if mode_id != "extraction":
		return ""
	for boss_id in ids():
		if str((BOSSES[boss_id] as Dictionary)["map_id"]) == map_id:
			return str(boss_id)
	return ""


static func is_boss(boss_id: String) -> bool:
	return BOSSES.has(boss_id)


static func attack_interval(boss_id: String, phase: int) -> float:
	# 阶段越高节奏越紧，但最短不低于 2.6 秒，保证"预警 → 判定 → 恢复"能被读出来。
	var base := 4.6 if boss_id == "furnace_overseer" else 4.2
	return maxf(base - float(maxi(phase, 1) - 1) * 0.7, 2.6)


static func validate() -> Array:
	var problems: Array = []
	for boss_id in ids():
		var spec: Dictionary = BOSSES[boss_id]
		for key in ["name", "map_id", "role", "hp", "size", "speed", "mechanics", "phases", "weakness", "add_kind", "add_cap"]:
			if not spec.has(key):
				problems.append("%s missing %s" % [boss_id, key])
		if (spec.get("mechanics", []) as Array).size() < 3:
			problems.append("%s needs at least three mechanics" % boss_id)
		if (spec.get("phases", []) as Array).size() != 3:
			problems.append("%s needs three phases" % boss_id)
		if int(spec.get("add_cap", 0)) <= 0 or int(spec.get("add_cap", 0)) > MAX_ADD_CAP:
			problems.append("%s add_cap out of range" % boss_id)
		if str(spec.get("map_id", "")) == "":
			problems.append("%s missing map" % boss_id)
	# 两张图各一名，不能重名同图。
	var seen_maps: Dictionary = {}
	for boss_id in ids():
		var map_id := str((BOSSES[boss_id] as Dictionary)["map_id"])
		if seen_maps.has(map_id):
			problems.append("two bosses on map " + map_id)
		seen_maps[map_id] = boss_id
	return problems


## 招式表。seq 是这一局的第几次攻击，按 seq % 3 轮转三种机制，
## 让"三机制"在同一次战斗里都能看到，而不是靠血量随机。
static func build_spec(boss_id: String, phase: int, toward: Vector2, weak_nodes: int, origin: Vector2, player_pos: Vector2, seq: int) -> Array:
	var spec: Array = []
	var boss: Dictionary = BOSSES.get(boss_id, {})
	if boss.is_empty():
		return spec
	var cycle := int(seq) % 3
	var p := clampi(phase, 1, 3)
	if boss_id == "furnace_overseer":
		match cycle:
			0:
				# 熔炉喷发：先标记地面，再喷发；weak_nodes 越多预警越短（装甲破了更疼）。
				var warn := 1.3 - float(2 - clampi(weak_nodes, 0, 2)) * 0.15
				var ring := 3 + p - 1
				for index in ring:
					var angle := TAU * float(index) / float(ring) + toward.angle()
					var at := player_pos + Vector2.from_angle(angle) * (52.0 + 18.0 * float(index % 2))
					spec.append({"kind": "zone", "pos": at, "radius": 46.0 - float(p) * 3.0,
						"warn": warn, "damage": 1, "color": "ff7a3c"})
			1:
				# 机械增援：一次最多 add_cap 个，且不带二次增援。
				spec.append({"kind": "adds", "count": mini(1 + p / 2, int(boss["add_cap"])), "kind_id": str(boss["add_kind"])})
				for side in 2:
					var angle := toward.angle() + (0.28 if side == 0 else -0.28)
					spec.append({"kind": "shot", "direction": Vector2.from_angle(angle), "speed": 150.0 + 20.0 * float(p), "life": 2.6, "damage": 1})
			_:
				# 管线过载：沿玩家所在行铺一条危险带，把场地切成两半，逼玩家换位。
				var row := player_pos.y
				for lane in 5:
					var at := Vector2(120.0 + float(lane) * 340.0, row)
					spec.append({"kind": "zone", "pos": at, "radius": 40.0, "warn": 1.5, "damage": 1, "color": "ffb03a"})
	else:
		match cycle:
			0:
				# 信号脉冲：大范围低伤害，逼玩家离开平地；预警时间随阶段收紧。
				spec.append({"kind": "zone", "pos": player_pos, "radius": 92.0,
					"warn": maxf(1.2 - 0.12 * float(p - 1), 0.9), "damage": 1, "color": "7fd6ff"})
				for lane in 4:
					var angle := toward.angle() + (float(lane) - 1.5) * 0.26
					spec.append({"kind": "shot", "direction": Vector2.from_angle(angle), "speed": 190.0, "life": 2.2, "damage": 1})
			1:
				# 区域锁定：锁定玩家当前位置，不追踪；离开就是反制。
				spec.append({"kind": "zone", "pos": player_pos, "radius": 58.0,
					"warn": maxf(1.1 - 0.1 * float(p - 1), 0.8), "damage": 2, "color": "c78bff"})
				# 投影复制：一次只放一个假身，假身没有核心光点。
				if bool(boss.get("decoy", false)) and p >= 2:
					spec.append({"kind": "decoy", "count": 1, "kind_id": str(boss["add_kind"])})
			_:
				# 投影复制为主：假身 + 真实弹幕，区分线索是"只有真身有核心光点"。
				if bool(boss.get("decoy", false)):
					spec.append({"kind": "decoy", "count": 1, "kind_id": str(boss["add_kind"])})
				for lane in 3:
					var angle := toward.angle() + (float(lane) - 1.0) * 0.34
					spec.append({"kind": "shot", "direction": Vector2.from_angle(angle), "speed": 165.0, "life": 2.4, "damage": 1})
	return spec


## 一次攻击结束后的状态变化。expose 是输出窗口，reboot 是减伤重启期。
static func on_attack_end(boss_id: String, phase: int, seq: int, weak_nodes: int) -> Dictionary:
	var out := {"expose": 0.0, "reboot": 0.0, "decoy": false, "label": ""}
	var p := clampi(phase, 1, 3)
	var cycle := int(seq) % 3
	if boss_id == "furnace_overseer":
		# 熔炉喷发（cycle 0）与管线过载（cycle 2）之后核心暴露：这是主要输出窗口。
		if cycle == 0 or cycle == 2:
			out["expose"] = maxf(2.4 - 0.3 * float(p - 1) - 0.2 * float(clampi(weak_nodes, 0, 2)), 1.2)
			out["label"] = "熔炉核心暴露，抓紧输出。"
		return out
	if boss_id == "warden_zero_ai":
		# 系统重启：第二阶段起每三次攻击一次；重启期减伤，结束后暴露。
		if p >= 2 and cycle == 1:
			out["reboot"] = 3.5
			out["label"] = "零号进入系统重启，攻击暂时无效。"
		elif cycle == 2:
			out["decoy"] = true
			out["expose"] = maxf(2.6 - 0.3 * float(p - 1), 1.4)
			out["label"] = "假身消散，核心暴露。"
		return out
	return out


## 预警窗口长度：主流程用 boss_warning 阶段做前摇，这里给每招一个可读下限。
static func warn_floor(boss_id: String) -> float:
	return 1.2 if boss_id == "furnace_overseer" else 1.0
