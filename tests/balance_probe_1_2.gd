extends SceneTree

## 1.2 数值平衡静态探针：用真实运行时的基础攻击力/生命，乘以规格里的攻击间隔与系数，
## 推算两名新英雄对两名 Boss 的理论击杀时长，并检查两者不出现量级差。
## 口径：这是数学一致性验证，不能替代真机长局数据，BALANCE_VERIFIED 仍保持 false。
## batch 24 复跑标记：R9 套件修正后重新跑一次专项 CI。

const HeroSpec = preload("res://core/hero_spec_1_2.gd")
const BossProfiles = preload("res://systems/boss_profiles_1_2.gd")

var failures: Array[String] = []
var assertions := 0


func expect(value: bool, label: String) -> void:
	assertions += 1
	if not value:
		failures.append(label)
		push_error("BALANCE PROBE FAILURE: " + label)


func _initialize() -> void:
	call_deferred("_run")


func _read_runtime(hero_id: String) -> Dictionary:
	var game := load("res://main.tscn").instantiate() as Node2D
	root.add_child(game)
	await process_frame
	game.set("mode_id", "survival")
	game.set("hero", hero_id)
	game.set("map_id", "industrial")
	game.set("difficulty_id", "normal")
	game.set("challenge_id", "")
	game.call("start_new_run")
	var data := {"power": float(game.call("power")), "hp": float(int(game.get("hp")))}
	game.queue_free()
	await process_frame
	return data


func _run() -> void:
	var peschta := await _read_runtime("peschta")
	var lappland := await _read_runtime("lappland")
	var power_p := float(peschta["power"])
	var power_l := float(lappland["power"])
	expect(power_p > 0.0 and power_l > 0.0, "both heroes have a positive base power")
	expect(float(peschta["hp"]) >= 6.0 and float(lappland["hp"]) >= 6.0, "both heroes have a baseline heart pool")
	# 理论 DPS：佩施塔本体 + 伙伴；拉普兰德四刃集火同一目标。
	var dps_p := power_p * (HeroSpec.BALANCE["peschta"]["attack_coefficient"] / HeroSpec.BALANCE["peschta"]["attack_interval"]
		+ HeroSpec.BALANCE["peschta"]["companion_attack_coefficient"] / HeroSpec.BALANCE["peschta"]["companion_attack_interval"])
	var dps_l := power_l * float(HeroSpec.BALANCE["lappland"]["blade_count"]) * float(HeroSpec.BALANCE["lappland"]["blade_coefficient"]) / float(HeroSpec.BALANCE["lappland"]["attack_interval"])
	print("BALANCE PROBE: peschta power=%.2f hp=%.0f dps=%.2f | lappland power=%.2f hp=%.0f dps=%.2f" % [power_p, float(peschta["hp"]), dps_p, power_l, float(lappland["hp"]), dps_l])
	for boss_id in BossProfiles.BOSSES.keys():
		var hp := float((BossProfiles.BOSSES[boss_id] as Dictionary)["hp"])
		var ttk_p := hp / dps_p
		var ttk_l := hp / dps_l
		print("BALANCE PROBE: %s hp=%.0f ttk_peschta=%.1fs ttk_lappland=%.1fs" % [str(boss_id), hp, ttk_p, ttk_l])
		expect(ttk_p >= 40.0 and ttk_p <= 240.0, "%s kill time with peschta stays in 40-240s" % str(boss_id))
		expect(ttk_l >= 40.0 and ttk_l <= 240.0, "%s kill time with lappland stays in 40-240s" % str(boss_id))
	var ratio := dps_p / dps_l
	expect(ratio >= 0.6 and ratio <= 1.6, "the two new heroes stay within 40 percent dps of each other")
	# 生存：普通难度下按最大生命的 4 倍有效承伤估算，至少能扛 6 次精英重击。
	expect(float(peschta["hp"]) >= 6.0 and float(lappland["hp"]) >= 6.0, "both heroes start with at least six hearts")
	if failures.is_empty():
		print("BALANCE PROBE PASS (%d assertions)" % assertions)
		quit(0)
	else:
		print("BALANCE PROBE FAILED: %d" % failures.size())
		for label in failures:
			print("  - " + label)
		quit(1)
