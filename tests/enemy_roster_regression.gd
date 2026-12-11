extends SceneTree

## 1.2 WP4 — 六个具名敌人的「数值 / 美术 / 调度」三处键集交叉校验与生成链路回归。
##
## 为什么需要这张测试：敌人的身份散在三个文件里 —— data.gd 给数值、art.gd 给造型、
## encounter_director.gd 给 role 与权重。任何一处漏一个键，游戏都不会报错，只会安静地
## 退化成「一个占位圆」或者「长得一样的杂兵」。所以这里做三向对齐，并把
## 调度器 → _extraction_kind_for → spawn_enemy 这条链跑到真敌人对象上。
##
## 运行：godot --headless --path . --script res://tests/enemy_roster_regression.gd

const Data = preload("res://data.gd")
const Art = preload("res://art.gd")
const Director = preload("res://systems/encounter_director.gd")
const Catalog = preload("res://data/content_catalog.gd")

const NAMED: Array = ["armored_guard", "bomber", "jammer", "looter", "signal_summoner", "tracking_drone"]
const ROLES: Array = ["chase", "hold", "signal"]

var failures: Array = []
var assertions := 0
var game: Node2D


func expect(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
		push_error("ENEMY ROSTER FAILURE: " + label)


func _extraction_kind_ids() -> Array:
	var out: Array = []
	for id in Data.KINDS:
		var modes: Array = Data.KINDS[id].get("modes", [])
		if modes.has("extraction"):
			out.append(str(id))
	out.sort()
	return out


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_three_way_tables()
	_test_roles()
	await _test_runtime_chain()
	if is_instance_valid(game):
		game.free()
	if failures.is_empty():
		print("ENEMY ROSTER REGRESSION PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("ENEMY ROSTER REGRESSION FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)


## 三处键集必须一字不差：多一个键意味着某个文件里有个没人用的孤儿条目。
func _test_three_way_tables() -> void:
	var roster_keys: Array = Director.ROSTER.keys()
	roster_keys.sort()
	expect(roster_keys == NAMED, "director roster keys match the six named enemies: " + str(roster_keys))
	expect(_extraction_kind_ids() == NAMED, "data.gd marks exactly six extraction kinds: " + str(_extraction_kind_ids()))

	var art_keys: Array = []
	for id in NAMED:
		if Art.SHAPES.has(id):
			art_keys.append(id)
	expect(art_keys == NAMED, "art.gd declares a shape for every named enemy")
	var color_keys: Array = []
	for id in NAMED:
		if Art.COLORS.has(id):
			color_keys.append(id)
	expect(color_keys == NAMED, "art.gd declares a color for every named enemy")

	# 字符画行宽不一致会让贴图右侧出现透明竖条，且 Image 尺寸按首行算会截断。
	for id in NAMED:
		if not Art.SHAPES.has(id):
			continue
		var rows: Array = Art.SHAPES[id]
		var width: int = str(rows[0]).length()
		var uniform := true
		for row in rows:
			if str(row).length() != width:
				uniform = false
		expect(uniform, "%s char art rows share one width" % id)
		expect(width >= 9 and width <= 14, "%s stays inside the 18~21 px display budget" % id)
		expect(rows.size() >= 8, "%s has enough rows to read as a body" % id)

	# 数值面：六个都必须能被 spawn_enemy 直接用，缺字段会在运行时取属性报错。
	for id in NAMED:
		var d: Dictionary = Data.KINDS.get(id, {})
		expect(not d.is_empty(), "%s exists in Data.KINDS" % id)
		for field in ["hp", "speed", "size", "hit", "xp", "from", "weight"]:
			expect(d.has(field), "%s declares %s" % [id, field])
		expect(float(d.get("hp", 0.0)) > 0.0, "%s has positive hp" % id)
		expect(float(d.get("size", 0.0)) >= 10.0, "%s is big enough to see" % id)
		expect(int(d.get("hit", 0)) >= 1, "%s deals contact damage" % id)
		expect(int(d.get("xp", 0)) >= 1, "%s drops xp" % id)
		expect(int(d.get("weight", 0)) >= 1, "%s has a spawn weight" % id)

	# 反向：1.1 的五种不能被带上 modes，否则常规关卡的刷怪池会被改写。
	for id in ["grunt", "runner", "shooter", "tank", "dasher"]:
		expect(not (Data.KINDS[id].get("modes", []) as Array).has("extraction"), "%s stays out of the extraction roster" % id)


func _test_roles() -> void:
	expect(Director.ELITE_ARCHETYPES.size() == 3, "three tactical elite archetypes remain")
	var seen: Dictionary = {}
	for role in ROLES:
		var members: Array = Director.role_members(role)
		expect(members.size() >= 1, "role %s has at least one named enemy" % role)
		for m in members:
			seen[str(m)] = true
			expect(NAMED.has(str(m)), "role %s member %s is a declared enemy" % [role, str(m)])
	var covered: Array = seen.keys()
	covered.sort()
	expect(covered == NAMED, "every named enemy belongs to a role: " + str(covered))

	# 每个 elite 原型都要能抽到成员，否则精英波次会抽到空数组、variant 变空串。
	for archetype in Director.ELITE_ARCHETYPES:
		var role := str((Director.ELITE_ARCHETYPES[archetype] as Dictionary)["role"])
		expect(Director.role_members(role).size() >= 1, "%s can resolve a member for its role" % archetype)
		expect(ROLES.has(role), "%s uses a known role" % archetype)

	# data 里的 role 与调度器必须一致，两处各写一份就是为了被这里抓住。
	for id in NAMED:
		expect(str(Data.KINDS[id].get("role", "")) == str(Director.ROSTER[id]["role"]), "%s role agrees across data and director" % id)

	# 猎印：具名敌人按 role 抗性算，不能因为不在 ELITE_ARCHETYPES 里就当无抗性杂兵。
	var d := Director.create("run-roster-mark", 1)
	var guard_mark := Director.apply_mark(d, "armored_guard")
	expect(bool(guard_mark["marked"]), "armored guard can be marked")
	expect(is_equal_approx(float(guard_mark["lure_effectiveness"]), 0.75), "armored guard inherits hold-role lure resistance")
	var summoner_mark := Director.apply_mark(d, "signal_summoner")
	expect(not bool(summoner_mark["marked"]), "signal summoner resists marks like its role")


func _test_runtime_chain() -> void:
	game = load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame

	# 先确认 main.gd 真的解析成功。脚本解析失败时 instantiate 仍会返回一个空 Node2D，
	# 后面所有 call() 都只是「调用不存在的函数」——测试会静默全绿。
	expect(game.has_method("pick_kind"), "main.gd loaded and exposes the spawn pool")
	if not game.has_method("pick_kind"):
		return

	# 1) 常规模式绝不能刷出撤离专属敌人。
	game.set("mode_id", "survival")
	var leaked: Dictionary = {}
	for i in 400:
		var kind := str(game.call("pick_kind"))
		if NAMED.has(kind):
			leaked[kind] = true
	expect(leaked.is_empty(), "survival mode never rolls an extraction enemy: " + str(leaked.keys()))

	# 2) 撤离模式只用具名敌人（事件波也从同一池子取，不能混进 1.1 五种）。
	game.set("mode_id", "extraction")
	var mixed: Dictionary = {}
	for i in 400:
		var kind := str(game.call("pick_kind"))
		if not NAMED.has(kind):
			mixed[kind] = true
	expect(mixed.is_empty(), "extraction mode only rolls named enemies: " + str(mixed.keys()))

	# 3) 调度器条目 → 贴图键：有 variant 直通，只有 role 时落到该 role 的成员。
	for id in NAMED:
		expect(str(game.call("_extraction_kind_for", id, "")) == id, "%s resolves to itself" % id)
	expect(str(game.call("_extraction_kind_for", "signal_jammer", "jammer")) == "jammer", "variant wins over role")
	var fallback := str(game.call("_extraction_kind_for", "signal_jammer", ""))
	expect(Director.role_members("signal").has(fallback), "role-only entry falls back to a role member: " + fallback)
	expect(str(game.call("_extraction_kind_for", "not_a_kind", "")) == "grunt", "unknown kind falls back to grunt")

	# 4) 精英原型 → 1.1 精英状态机，三类各有一条，且互不相同。
	var elite_types: Dictionary = {}
	for archetype in Director.ELITE_ARCHETYPES:
		var mapped := str(game.call("_extraction_elite_type_for", archetype))
		expect(mapped != "", "%s maps to an elite state machine" % archetype)
		expect(Catalog.ELITES.has(mapped), "%s maps to a declared 1.1 elite: %s" % [archetype, mapped])
		elite_types[mapped] = true
	expect(elite_types.size() == 3, "three archetypes map to three distinct state machines")

	# 5) 真生成：每种敌人都能进 enemies 列表，且体量与 data 一致。
	var before := (game.get("enemies") as Array).size()
	for i in NAMED.size():
		var id: String = NAMED[i]
		game.call("spawn_enemy", id, Vector2(400, 400) + Vector2(0, i * 6))
	var spawned: Array = game.get("enemies")
	expect(spawned.size() == before + NAMED.size(), "all six named enemies spawn, got %d" % (spawned.size() - before))
	for entry in spawned.slice(before):
		var kind := str(entry.get("kind", ""))
		expect(Data.KINDS.has(kind), "spawned enemy kind exists in data: " + kind)
		if Data.KINDS.has(kind):
			expect(is_equal_approx(float(entry.get("size", 0.0)), float(Data.KINDS[kind]["size"])), "%s uses its data size" % kind)
			expect(float(entry.get("max_life", 0.0)) > 0.0, "%s spawned with hp" % kind)

	# 6) 调度器产出的每个条目都要能解析成场上贴图键，且不吃到 grunt 兜底。
	var d := Director.create("run-roster", 20261211, {"elite_chance": 1.0})
	var waves: Array = Director.spawn_wave(d, "hold", [], [[0, 0]], 10, 10)
	expect(not waves.is_empty(), "director produces a wave")
	for entry in waves:
		var resolved := str(game.call("_extraction_kind_for", str(entry["kind"]), str(entry.get("variant", ""))))
		expect(NAMED.has(resolved), "wave entry resolves to a named enemy: %s" % resolved)
		var is_elite := bool(entry.get("elite", false))
		if is_elite:
			var role := Director.role_of(str(entry["kind"]))
			expect(Director.role_members(role).has(str(entry.get("variant", ""))), "elite variant belongs to its role")
			expect(str(Data.KINDS[resolved].get("role", "")) == role, "elite visual matches its role: %s" % resolved)

	await _test_behaviors()


## 行为层：把 update_enemies 真的推几秒，验证六条 match 分支持行得通。
## 只测「存在/消失/位移/掉血」这类可观察结果 —— 具体数值仍是 PLACEHOLDER，
## 所以这里不锁伤害或速度，只锁「这个分支真的跑了」。
func _test_behaviors() -> void:
	var enemies: Array = game.get("enemies")
	var player: Vector2 = game.get("pos")

	# 自爆机械体：贴脸后 1.2 秒引信应当炸掉自己，而不是站着不动。
	enemies.clear()
	game.set("hp", 5)
	var bomber: Dictionary = _place("bomber", player + Vector2(34, 0))
	_step(2.0)
	expect(not bomber.is_empty(), "bomber spawned for the behavior check")
	expect(float(bomber.get("hp", 1.0)) <= 0.0, "bomber detonates after its fuse")
	expect(int(game.get("hp")) < 5 or float(game.get("invincible")) > 0.0, "bomber blast reaches a player standing on it")

	# 干扰者：进入 320 px 就投干扰区，产物是既有的 disruptor_zone 弹体。
	enemies.clear()
	_place("jammer", player + Vector2(300, 0))
	_step(2.0)
	var zones := 0
	for shot in game.get("enemy_shots"):
		if str(shot.get("type", "")) == "disruptor_zone":
			zones += 1
	expect(zones >= 1, "jammer casts a disruptor zone")

	# 信号召唤者：站桩，每 4 秒拉一架无人机。
	enemies.clear()
	_place("signal_summoner", player + Vector2(300, 0))
	var before_summon: int = enemies.size()
	_step(4.5)
	var drones := 0
	for e in enemies:
		if str(e.get("kind", "")) == "tracking_drone":
			drones += 1
	expect(enemies.size() > before_summon and drones >= 1, "signal summoner pulls in a tracking drone")

	# 物资掠夺者：贴着掉落物时会把它抢掉。
	enemies.clear()
	var looter: Dictionary = _place("looter", player + Vector2(300, 0))
	looter["speed"] = 0.0
	var gems: Array = game.get("gems")
	gems.clear()
	gems.append({"pos": Vector2(looter.get("pos")), "value": 7, "pulled": false})
	_step(2.5)
	expect(int(gems[0].get("value", -1)) == 0, "looter grabs a nearby gem")

	# 装甲守卫：慢但会推进，重踏音走节流不报错。
	enemies.clear()
	var guard: Dictionary = _place("armored_guard", player + Vector2(300, 0))
	var guard_start := Vector2(guard.get("pos"))
	_step(1.0)
	expect(Vector2(guard.get("pos")).distance_to(player) < guard_start.distance_to(player), "armored guard closes distance")

	# 追踪无人机：沿切线绕行，不正面扑（位移方向与直线方向有夹角）。
	enemies.clear()
	var drone: Dictionary = _place("tracking_drone", player + Vector2(0, -320))
	var drone_start := Vector2(drone.get("pos"))
	_step(0.5)
	var moved: Vector2 = Vector2(drone.get("pos")) - drone_start
	var straight := (player - drone_start).normalized()
	expect(moved.length() > 1.0, "tracking drone moves")
	expect(absf(moved.normalized().dot(straight)) < 0.995, "tracking drone strafes instead of charging head-on")
	enemies.clear()


## 在离玩家足够远的位置生成，再把它搬到目标点 —— spawn_enemy 自带 180 px 贴身保护，
## 直接往玩家身上生成会被它挪走或直接放弃。
func _place(kind: String, target: Vector2) -> Dictionary:
	var enemies: Array = game.get("enemies")
	var before := enemies.size()
	game.call("spawn_enemy", kind, Vector2(400, 400))
	if enemies.size() == before:
		return {}
	var e: Dictionary = enemies[before]
	e["pos"] = target
	return e


func _step(seconds: float) -> void:
	var ticks := int(ceil(seconds / 0.05))
	for i in ticks:
		game.call("update_enemies", 0.05)
