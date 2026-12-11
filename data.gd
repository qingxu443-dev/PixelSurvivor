# 所有可调的数据都在这里：怪物、强化、角色、藏品

const KINDS := {
	"grunt":   {"hp": 1.0, "speed": 52.0, "size": 12.0, "hit": 1, "xp": 1, "from": 0.0,   "weight": 10},
	"runner":  {"hp": 0.4, "speed": 98.0, "size": 10.0, "hit": 1, "xp": 1, "from": 20.0,  "weight": 4},
	"shooter": {"hp": 1.2, "speed": 45.0, "size": 14.0, "hit": 1, "xp": 2, "from": 45.0,  "weight": 1},
	"tank":    {"hp": 4.5, "speed": 34.0, "size": 21.0, "hit": 2, "xp": 4, "from": 70.0,  "weight": 2},
	"dasher":  {"hp": 1.5, "speed": 48.0, "size": 14.0, "hit": 2, "xp": 3, "from": 100.0, "weight": 2},
	# ===== 1.2 六个具名敌人（WP4，撤离模式专用）=====
	# modes 是刷怪门槛：pick_kind() 只让 modes 为空或含当前模式的条目进加权池，
	# 因此这六个不会漏进常规/无尽关卡。撤离模式的波次由 EncounterDirector 点名生成。
	# size 是碰撞体量，显示宽度 = size × 1.5（被精英化时再 × 1.5）。
	# role 与 EncounterDirector.ROSTER 一致，仅用于猎印与精英化取行为。
	# 体量取 12~18 是为了让六者在 640×360 视口里同屏可分，又不至于挤成一堵墙。
	"tracking_drone":  {"hp": 0.8, "speed": 110.0, "size": 14.0, "hit": 1, "xp": 2, "from": 0.0, "weight": 4, "modes": ["extraction"], "role": "chase"},
	"looter":          {"hp": 1.2, "speed": 86.0,  "size": 13.0, "hit": 1, "xp": 3, "from": 0.0, "weight": 2, "modes": ["extraction"], "role": "chase"},
	"jammer":          {"hp": 1.6, "speed": 42.0,  "size": 14.0, "hit": 1, "xp": 3, "from": 0.0, "weight": 2, "modes": ["extraction"], "role": "signal"},
	"signal_summoner": {"hp": 2.4, "speed": 26.0,  "size": 14.0, "hit": 1, "xp": 4, "from": 0.0, "weight": 1, "modes": ["extraction"], "role": "signal"},
	"armored_guard":   {"hp": 5.0, "speed": 30.0,  "size": 18.0, "hit": 2, "xp": 5, "from": 0.0, "weight": 2, "modes": ["extraction"], "role": "hold"},
	"bomber":          {"hp": 1.0, "speed": 70.0,  "size": 12.0, "hit": 2, "xp": 2, "from": 0.0, "weight": 3, "modes": ["extraction"], "role": "hold"},
}

# 通用强化：每局等级上限由数据表控制
const COMMON := {
	"damage": {"name": "火力校准", "desc": "所有伤害 +10%", "max": 5},
	"supply": {"name": "战地补给", "desc": "回复 2 生命，获得 1 点限时生命", "max": 3},
	"rate":   {"name": "快速装填", "desc": "攻击与技能间隔 -6%", "max": 5},
	"area":   {"name": "力场扩展", "desc": "所有范围效果 +10%", "max": 5},
	"crit":   {"name": "弱点洞察", "desc": "暴击率 +6%，暴击双倍", "max": 5},
	"speed":  {"name": "推进背包", "desc": "移动速度 +8%", "max": 5},
	"heart":  {"name": "强化骨架", "desc": "生命上限 +1，回复 1", "max": 4},
	"regen":  {"name": "纳米修复", "desc": "定时回复 1 生命，等级越高越快", "max": 4},
	"shield": {"name": "应急护盾", "desc": "定时获得 1 限时生命", "max": 3},
	"dodge":  {"name": "相位闪避", "desc": "闪避率 +5%", "max": 4},
	"guard":  {"name": "反应装甲", "desc": "受伤后无敌更久，并震退敌人", "max": 3},
	"magnet": {"name": "回收磁场", "desc": "吸收范围 +35%", "max": 4},
	"growth": {"name": "战术学习", "desc": "经验获取 +15%", "max": 4},
	"luck":   {"name": "搜刮直觉", "desc": "血包与精英宝箱概率提升", "max": 4},
}

# 专属分支没有等级上限；3 级进化二选一，每 5 级觉醒
const CHARACTERS := {
	"mage": {
		"name": "爆炎术师", "code": "PYRO", "desc": "攻速快，范围爆炸，清理成群敌人", "color": "ff7a2f", "range": 280.0,
		"exclusive": {
			"explode": ["爆炎", "火球命中即爆炸；半径随等级扩到 59 px，伤害同步提高。"],
			"bullet": ["弹幕", "普攻同时发射多枚火球；最多 7 枚，之后只涨单发伤害。"],
			"blade": ["火环", "环绕自身旋转的火球；最多 8 颗，接触即造成伤害。"],
			"thunder": ["天火", "定时雷击最近的敌人；连锁后一次可打 4 个目标。"],
			"burn": ["余烬", "在敌群脚下点燃火海；野火后最多同时烧 3 处。"],
			"corona": ["日冕", "定时向周身释放热浪；半径随等级扩到 115 px。"],
		},
		"evolutions": {
			"explode": {"evo_cluster": ["连爆", "爆炸后四周再炸一圈"], "evo_inferno": ["烈焰", "爆炸伤害 +60%"]},
			"bullet": {"evo_pierce": ["贯穿", "火球穿透 3 个敌人"], "evo_nova": ["新星", "定时向四周发射火球"]},
			"blade": {"evo_giant": ["巨焰", "环绕火球体积加倍，单次伤害翻倍"], "evo_storm": ["风暴", "火环更远更快"]},
			"thunder": {"evo_chain": ["连锁", "一次轰击 4 个目标"], "evo_blast": ["陨石", "轰击造成范围伤害"]},
			"burn": {"evo_lava": ["熔岩", "火海同时减速敌人"], "evo_wildfire": ["野火", "一次点燃 3 处"]},
			"corona": {"evo_flare": ["耀斑", "热浪击退敌人"], "evo_pulse": ["脉冲", "热浪频率翻倍"]},
		},
	},
	"sniper": {
		"name": "轨道狙击手", "code": "RAIL", "desc": "攻速慢，直线贯穿，单发极高", "color": "35d0ff", "range": 390.0,
		"exclusive": {
			"charge": ["蓄能", "强化主炮；每级 +12% 伤害，每 5 级再额外 +20%。"],
			"caliber": ["口径", "加宽主炮光束；每级 +8% 伤害，宽度随等级增长。"],
			"multi": ["分光", "主炮两侧追加副光束；最多 4 道，之后只涨副光束伤害。"],
			"drone": ["浮游炮", "僚机跟随并定时发射光束；高等级射速更快。"],
			"mine": ["磁轨雷", "在脚下布设地雷，敌人靠近即范围爆炸。"],
			"orbital": ["卫星炮", "定时打击血量最高的敌人，每次 5 倍基础伤害。"],
		},
		"evolutions": {
			"charge": {"evo_execute": ["处决", "对精英和半血敌人 +80%"], "evo_overload": ["过载", "每第 3 发威力翻倍"]},
			"caliber": {"evo_knock": ["冲击", "命中击退敌人"], "evo_trail": ["灼痕", "弹道稍后再次灼烧"]},
			"multi": {"evo_back": ["背射", "同时向身后开火"], "evo_seek": ["索敌", "副光束自动瞄准"]},
			"drone": {"evo_twin": ["双机", "两台僚机开火"], "evo_rapid": ["速射", "僚机射速翻倍"]},
			"mine": {"evo_bigmine": ["反物质", "地雷爆炸范围翻倍"], "evo_emp": ["电磁脉冲", "爆炸后强力减速"]},
			"orbital": {"evo_barrage": ["齐射", "同时打击 3 个目标"], "evo_scorch": ["焦土", "打击点留下灼烧区"]},
		},
	},
	"engineer": {
		"name": "星舰工程师", "code": "ENGI", "desc": "攻速快伤害低射程近，部署定点炮台", "color": "ffd23f", "range": 160.0,
		"exclusive": {
			"turret": ["哨戒炮", "部署哨戒炮自动射击；最多 6 门，超出部分转为伤害与射速。"],
			"smg": ["冲锋枪", "普攻散射多发子弹；最多 4 发，射程短、贴脸更强。"],
			"tesla": ["电塔", "部署电塔持续电击范围内所有敌人；最多 4 座。"],
			"repair": ["维修站", "部署维修站：站内回血，并周期性维修召唤物。"],
			"drone": ["伴飞无人机", "无人机跟随工程师，自动攻击附近敌人。"],
			"overload": ["协同过载", "召唤物攻击时追加电弧，不依赖工程师普攻。"],
		},
		"evolutions": {
			"turret": {"evo_gatling": ["机炮", "炮台射击间隔 0.48→0.32 秒"], "evo_rocket": ["火箭", "炮台弹药会爆炸"]},
			"smg": {"evo_ricochet": ["穿甲", "子弹穿透 2 个敌人"], "evo_shock": ["震荡弹", "子弹附带减速"]},
			"tesla": {"evo_field": ["磁场", "电塔减速敌人"], "evo_highv": ["高压", "电塔伤害翻倍"]},
			"repair": {"evo_overheal": ["超载", "满血时给限时生命"], "evo_fortify": ["堡垒", "站内伤害 +40%"]},
			"drone": {"evo_swarm": ["蜂群", "无人机增加至 2 架"], "evo_pulse": ["脉冲机", "无人机攻击附带范围电击"]},
			"overload": {"evo_feedback": ["反馈回路", "召唤物命中返还部分技能冷却"], "evo_network": ["火力网络", "召唤物同时攻击同一目标时伤害提高"]},
		},
	},
	"warden": {
		"name": "引力使", "code": "GRAV", "desc": "射程远伤害低，大范围减速控场", "color": "b78bff", "range": 400.0,
		"exclusive": {
			"orb": ["引力弹", "发射会爆开的引力弹，附带强减速；爆开半径随等级扩大。"],
			"chill": ["时滞", "减速更强更久；对减速敌人伤害 +14%/级，越控越痛。"],
			"well": ["引力井", "定时生成牵引区域，把敌人拧成一团并持续造成伤害。"],
			"ripple": ["引力波", "震波击退并减速；被压住的敌人立即吃一次引力坍缩爆发。"],
			"lance": ["潮汐长矛", "周期性发射贯穿直线的引力矛。"],
			"singularity": ["微型奇点", "标记高威胁敌人，持续牵引并灼烧。"],
		},
		"evolutions": {
			"orb": {"evo_split": ["分裂", "一次发射 3 枚"], "evo_heavy": ["重质量", "弹体伤害翻倍"]},
			"chill": {"evo_freeze": ["冻结", "命中有 12% 几率定身"], "evo_shatter": ["碎裂", "减速敌人死亡时爆炸"]},
			"well": {"evo_hole": ["黑洞", "引力井伤害 3 倍"], "evo_wide": ["星系", "引力井范围更大更久"]},
			"ripple": {"evo_repulse": ["斥力", "震波强力击退"], "evo_echo": ["回响", "震波频率翻倍"]},
			"lance": {"evo_tidal": ["潮汐贯穿", "引力矛命中后分裂出侧向矛"], "evo_crush": ["质量坍缩", "对满血敌人伤害 +60%"]},
			"singularity": {"evo_orbit": ["轨道锁定", "奇点同时标记更多敌人"], "evo_collapse": ["终极坍缩", "奇点结束时发生范围爆炸"]},
		},
	},
	"knight": {
		"name": "星刃卫士", "code": "BLADE", "desc": "近战高伤，吸血续航，血量越高越强", "color": "7dffb0", "range": 90.0,
		"exclusive": {
			"slash": ["星刃", "扇形斩击；距离随等级扩到 85 px，伤害同步提高。近战清群偏弱，靠剑气补远程。"],
			"drain": ["虹吸", "击杀累积到阈值回复 1 生命；所需次数随等级从 42 降到 22。"],
			"valor": ["昂扬", "生命高于 80% 时伤害提高；每级 +4 个百分点。"],
			"wave": ["剑气", "斩击时放出远程剑气，可穿透多个敌人。"],
			"dash": ["突进斩", "周期性朝敌群突进，斩击路径上的所有敌人。"],
			"parry": ["偏斜架势", "周期性进入架势，抵挡一次接触伤害并反击；冷却 8→3 秒。"],
		},
		"evolutions": {
			"slash": {"evo_spin": ["回旋", "斩击变为 360 度"], "evo_cleave": ["重斩", "斩击伤害 +50%"]},
			"drain": {"evo_overflow": ["溢出", "满血吸血转为限时生命"], "evo_feast": ["盛宴", "击杀精英回复 3 生命"]},
			"valor": {"evo_aegis": ["圣盾", "满血时定时获得限时生命"], "evo_zeal": ["狂热", "高血量时攻击间隔 -20%"]},
			"wave": {"evo_triple": ["三叠", "剑气变为 3 道"], "evo_long": ["长虹", "剑气穿透一切"]},
			"dash": {"evo_afterimage": ["追影斩", "突进后追加一道反向剑气"], "evo_execution": ["处刑步", "突进优先锁定低生命敌人并增伤"]},
			"parry": {"evo_counter": ["完美反击", "成功格挡后释放范围反击"], "evo_guard": ["钢铁意志", "架势期间获得减伤并延长无敌"]},
		},
	},
	"phase": {
		"name": "相位行者", "code": "PHASE", "desc": "以移动充能，穿梭突袭并以残影追击", "color": "55d9e8", "range": 260.0,
		"exclusive": {
			"riftblade": ["裂隙飞刃", "强化飞刃攻击；数量最多 3 枚，穿透与伤害随等级提高。"],
			"afterimage": ["相位残影", "穿梭后留下残影自动追击；最多 3 道飞刃，每级伤害 +8%。"],
			"rift": ["空间裂隙", "生成牵引裂隙，持续把敌人拉向中心并造成伤害。"],
			"resonance": ["超频共振", "提高移动充能效率，并强化穿梭的爆发伤害。"],
			"phase_guard": ["相位护壳", "穿梭后获得短暂护壳；每次穿梭最多响应一次。"],
			"dimension_hunt": ["维度追猎", "穿梭优先标记精英与 Boss，后续攻击触发追猎回响。"],
		},
		"evolutions": {
			"riftblade": {"evo_voidpierce": ["虚空穿刺", "飞刃无限穿透，不再被敌人挡下"], "evo_dualphase": ["双相刃", "额外投射一枚反向飞刃"]},
			"afterimage": {"evo_mirrorarmy": ["镜像军团", "生成两道残影攻击不同方向"], "evo_echoattack": ["时序回响", "残影重复上一次飞刃攻击"]},
			"rift": {"evo_collapse": ["坍缩奇点", "牵引范围扩大，结束时高额爆炸"], "evo_network": ["裂隙网络", "同时生成多个相连裂隙" ]},
			"resonance": {"evo_infinitefold": ["无限折跃", "穿梭命中返还部分充能"], "evo_finalresonance": ["终末共振", "满充能穿梭后引发大型爆发"]},
			"phase_guard": {"phase_guard_prism_barrier": ["折光屏障", "穿梭后获得短暂减伤；命中至少两名敌人时增强"], "phase_guard_phase_return": ["相位回流", "护壳窗口内成功规避攻击时返还充能，每次穿梭限一次"]},
			"dimension_hunt": {"dimension_hunt_rift_mark": ["裂界印记", "穿梭命中精英或 Boss 后标记，后续攻击触发一次追加伤害"], "dimension_hunt_fold_execute": ["折跃处决", "再次穿梭命中标记目标时消耗印记造成集中爆发"]},
		},
	},
	"semmelweis": {
		"name": "塞梅尔维斯", "code": "BLOOD", "desc": "以生命开启血红之域，血液积累后爆发范围伤害", "color": "c94b63", "range": 260.0,
		"exclusive": {
			"coagulation": ["凝血武装", "飞弹穿透 2，3 级 +1；命中溅射周围敌人，5/10 级侧向齐射。"],
			"red_domain": ["血红之域", "脉冲伤害随级成长；半径/持续/间隔分档，关闭回存 20~32 Blood。"],
			"circulation": ["血液循环", "命中/击杀产 Blood，冷却 0.60→0.46 秒，收益 +5%/级。"],
			"sacrifice": ["献血契约", "缺失生命 ≥50% 时领域增伤，结束按击杀恢复，至多 2 HP。"],
			"spreading": ["鲜血共鸣", "血术阵与缺失生命共鸣，8 级起作用于术阵与血池。"],
			"finale": ["终末血宴", "领域结束爆发；按领域内击杀最多 +35%，5 级对精英与 Boss +15%。"],
		},
		"evolutions": {
			"coagulation": {"evo_twin_clot": ["双生凝血", "额外一枚 70% 伤害飞弹；不产血、不铺阵、不递归"], "evo_deep_clot": ["深层凝结", "穿透 +2；对精英/Boss +20%，独立乘区"]},
			"red_domain": {"evo_broad_rite": ["广域仪式", "领域范围 +25%，脉冲伤害 ×0.90"], "evo_high_pulse": ["高压脉冲", "脉冲伤害 ×1.25，范围 ×0.90"]},
			"circulation": {"evo_fast_cycle": ["快速循环", "命中获取 +2，单敌冷却固定 0.50 秒"], "evo_precise_bleed": ["精准采血", "精英与 Boss 击杀额外 +8 Blood，再乘循环倍率"]},
			"sacrifice": {"evo_blood_pact": ["血契回响", "结束爆发命中至少 5 名敌人时保证恢复 1 HP，不叠第二次"], "evo_danger_bloom": ["危境盛放", "低血领域伤害 +20pp；取消领域恢复与 Blood 返还"]},
			"spreading": {"evo_chain_rune": ["连锁术阵", "追加 55% 术阵伤害至最近目标，不产血"], "evo_blood_pool": ["持续血池", "1.5 秒血池：半径 80%，每 0.5 秒结算，每敌 3 次"]},
			"finale": {"evo_execution_feast": ["处决盛宴", "普通敌人 HP≤50% 时 ×1.35；Boss 额外 ×1.10"], "evo_aftershock_finale": ["余震终章", "0.8 秒后余震，半径 70%、伤害 45%，不再触发恢复与产血"]},
		},
	},
	# ===== 1.2 新增角色 =====
	# 佩施塔：唯一伙伴三形态。六分支 × 3 节点 × 2 互斥进化（预案 98.12）。
	"peschta": {
		"name": "佩施塔", "code": "VOW", "desc": "与唯一旅伴同行，守誓承伤、引猎控场、猎杀输出", "color": "d8d2c6", "range": 350.0,
		"exclusive": {
			"vow_guard": ["白枝守誓", "守誓形态的承伤比例与伙伴生存能力。"],
			"lure_path": ["迷途引路", "引猎形态的诱饵范围与猎印持续时间。"],
			"thorn_hunt": ["荆棘猎手", "伙伴攻击的伤害与出手频率。"],
			"blood_echo": ["血色回响", "雪恨上限与各类雪恨获取效率。"],
			"nameless_vessel": ["无名替身", "伙伴召回消耗与召回后的初始生命。"],
			"winter_finale": ["冬林终曲", "形态循环的累计收益与终曲威力。"],
		},
		"evolutions": {
			"vow_guard": {"unbroken_vow": ["不破之约", "每次有效承伤叠加守誓层数，最多 3 层，每层伙伴受伤 -4%"], "last_companion": ["最后的同行者", "佩施塔生命低于 25% 时守誓承伤比例额外提高 20 个百分点"]},
			"lure_path": {"red_fruit_lure": ["红果诱饵", "引猎触发时生成一个 2 秒红果幻象吸引普通敌人"], "mistwood": ["迷雾森林", "诱饵结束时生成 2 秒迷雾，普通敌人减速 15%，精英减速 5%"]},
			"thorn_hunt": {"splintering_bough": ["裂枝", "伙伴每第三次有效攻击追加一次 60% 伤害的荆棘穿刺"], "pack_hunt": ["群猎", "伙伴命中猎印目标时向 120 px 内第二名敌人弹射 45% 伤害"]},
			"blood_echo": {"resentment_blade": ["积怨成刃", "雪恨达到 50 点时荆棘飞刃获得一次额外穿透"], "hundred_grudges": ["百怨归林", "雪恨达到 100 点时自动消耗 30 点触发一次 250% 范围爆发"]},
			"nameless_vessel": {"enduring_shadow": ["不灭的影子", "伙伴休眠期间雪恨恢复效率 +50%，召回后额外恢复 10% 生命"], "suffer_for_me": ["替我受难", "低血时守誓承伤 +15 个百分点，伙伴受伤 +20%"]},
			"winter_finale": {"threefold_rotation": ["三相轮转", "完成一次守誓→引猎→猎杀循环后伙伴下次猎杀造成 200% 伤害"], "winter_hunt": ["冬日狩猎", "消耗 60 雪恨触发终曲，按形态强化承伤/诱饵/荆棘"]},
		},
	},
	# 拉普兰德：四枚浮游刃。沿用项目无封顶成长（3 级进化、每 5 级觉醒），预案 101.9。
	"lappland": {
		"name": "拉普兰德", "code": "MOON", "desc": "四枚浮游刃自动追猎，可手动集火，半自动操作", "color": "8fc8ff", "range": 280.0,
		"exclusive": {
			"blades": ["追月之刃", "四枚浮游刃的基础伤害与出手频率。"],
			"fracture": ["裂痕回响", "刃痕层数上限与满层时的额外伤害。"],
			"hunt_mark": ["猩红猎印", "猎印的触发概率与持续时间。"],
			"dispersion": ["群星离散", "群刃解放的持续时间与索敌覆盖。"],
			"moon_trace": ["月蚀循环", "月痕的获取效率与上限。"],
			"night_judgment": ["终夜裁决", "爆发阶段的攻击强度与结算收益。"],
		},
		"evolutions": {
			"blades": {"moonlit_combo": ["月下连斩", "刃痕满层后追加一次受限伤害的连斩"], "star_chase": ["逐星追猎", "刃击杀目标后短暂提升攻速，最多储存一次"]},
			"fracture": {"deep_fracture": ["深层裂痕", "满层攻击伤害大幅提高，且设有明确上限"], "breaking_point": ["破碎临界", "满层后下一次有效攻击追加伤害并清空该刃层数"]},
			"hunt_mark": {"blood_echo_field": ["血色回响", "猎印目标死亡时造成一次范围伤害，带内置冷却且不连锁"], "silent_domain": ["静默领域", "猎印目标附近普通敌人受到范围减速，Boss 不受影响"]},
			"dispersion": {"star_swarm": ["星群扩散", "生成短暂幻刃，幻刃不产生月痕、刃痕与猎印"], "endless_chase": ["无尽追逐", "技能期间击杀奖励下一次攻击，最多储存一次"]},
			"moon_trace": {"eclipse_backlash": ["月蚀反噬", "群刃解放结束时按有效命中次数产生一次范围伤害，设总倍率上限"], "lingering_moon": ["残月不灭", "降低触发成本但延长爆发冷却与周期"]},
			"night_judgment": {"blade_finale": ["群刃终幕", "群刃解放结束时四刃对集火目标发动终结攻击，无集火则选最近目标"], "eternal_hunt": ["永夜巡狩", "延长群刃解放持续时间并调整攻击间隔与冷却"]},
		},
	},
}

# 藏品：type = passive 常驻 / cond 条件触发 / cool 冷却型 / once 一次性
const RELICS := {
	"pact":      {"name": "血色契约", "icon": "血", "type": "cond", "desc": "持有限时生命时伤害 +20%（获得时 +1 限时生命）"},
	"shell":     {"name": "爆裂晶壳", "icon": "晶", "type": "cond", "desc": "限时生命破碎时引发大爆炸"},
	"phoenix":   {"name": "不死鸟羽", "icon": "凰", "type": "once", "desc": "抵挡一次死亡"},
	"overclock": {"name": "超频核心", "icon": "频", "type": "passive", "desc": "攻击间隔 -15%"},
	"prism":     {"name": "星界棱镜", "icon": "棱", "type": "passive", "desc": "暴击率 +12 个百分点（总上限 50%）"},
	"lens":      {"name": "扩张透镜", "icon": "镜", "type": "passive", "desc": "范围效果 +20%"},
	"comet":     {"name": "彗星尾迹", "icon": "彗", "type": "cond", "desc": "移动时留下灼烧尾迹"},
	"anchor":    {"name": "引力锚", "icon": "锚", "type": "cond", "desc": "连续移动 3 秒后蓄能，下一次攻击额外造成 20% 伤害"},
	"redgiant":  {"name": "红巨星", "icon": "巨", "type": "cond", "desc": "生命不高于 3 时伤害 +50%"},
	"medbeacon": {"name": "医疗信标", "icon": "医", "type": "passive", "desc": "每击败 60 个敌人回复 1 生命"},
	"stasis":    {"name": "时停怀表", "icon": "时", "type": "cool", "cd": 30.0, "desc": "受伤时定住全场 2 秒"},
	"blackhole": {"name": "奇点瓶", "icon": "奇", "type": "cool", "cd": 20.0, "desc": "定时在敌群中生成黑洞"},
	"satellite": {"name": "回收卫星", "icon": "卫", "type": "cool", "cd": 30.0, "desc": "定时吸取全图经验"},
	# ===== 1.2 新增 18 件藏品（预案 77 节，提案版未冻结）=====
	# 8 通用
	"overclock_chip":   {"name": "超频芯片", "icon": "芯", "type": "cond", "desc": "击败精英或 Boss 后攻速 +12%，持续 5 秒（12 秒内置冷却）"},
	"tactical_marker":  {"name": "战术标记器", "icon": "标", "type": "cond", "desc": "精英/Boss 首次进入视野自动标记 4 秒，对其伤害 +8%"},
	"insulation_coat":  {"name": "绝缘涂层", "icon": "涂", "type": "passive", "desc": "地面危险/火焰/电击区域伤害 -25%（递减叠加，上限 40%）"},
	"magnet_collector": {"name": "回收磁吸器", "icon": "吸", "type": "passive", "desc": "自动吸附 120px 内经验与掉落，速度 1.5 倍"},
	"emergency_stim":   {"name": "急救注射器", "icon": "注", "type": "cond", "desc": "生命首次低于 30% 时立即回复最大生命 12%（每局一次）"},
	"shock_magazine":   {"name": "震荡弹匣", "icon": "震", "type": "cond", "desc": "普攻命中 8% 概率使普通敌人减速 25% 持续 1.5 秒"},
	"decoy_beacon":     {"name": "诱饵信号器", "icon": "饵", "type": "cool", "cd": 25.0, "desc": "主动放置诱饵吸引普通敌人 4 秒（每局 2 次）"},
	"warsector_scanner": {"name": "战区扫描器", "icon": "扫", "type": "passive", "desc": "每 18 秒扫描 260px 标记掉落与精英方向"},
	# 4 双模式适配
	"emergency_armor":  {"name": "应急装甲", "icon": "甲", "type": "cond", "desc": "撤离时启动信标获 15% 生命护盾 5 秒；经典模式生命低于 35% 触发（每局一次）"},
	"portable_capacitor": {"name": "便携电容", "icon": "容", "type": "cond", "desc": "完成设施交互/击败精英恢复 8% 技能冷却（每局 3 次）"},
	"elite_tracker":    {"name": "精英追踪器", "icon": "踪", "type": "cond", "desc": "精英/Boss 进入视野在 HUD 显示方向 3 秒"},
	"overload_fuse":    {"name": "过载保险丝", "icon": "丝", "type": "once", "desc": "设施交互失败或技能被额外惩罚时抵消一次（每局一次）"},
	# 6 撤离专属
	"backup_battery":   {"name": "备用电池", "icon": "池", "type": "passive", "desc": "撤离信标启动时长缩短 12%（最多叠加 2 件，上限 20%）"},
	"signal_cracker":   {"name": "信号破解器", "icon": "破", "type": "passive", "desc": "警报增援持续时间缩短 20%，增援延迟 +1 秒"},
	"breach_tool":      {"name": "破拆工具", "icon": "拆", "type": "passive", "desc": "封锁门/仓库/路障交互时间缩短 25%（上限 35%）"},
	"anti_recon":       {"name": "反侦察模块", "icon": "隐", "type": "passive", "desc": "普通巡逻敌人发现距离降低 15%（上限 25%）"},
	"backup_beacon":    {"name": "备用信标", "icon": "备", "type": "once", "desc": "撤离点失效时可在备用位置启动一次替代信标（每局一次）"},
	"battle_recorder":  {"name": "战场记录仪", "icon": "录", "type": "passive", "desc": "成功撤离时将一项支线记为额外档案（不增加战斗属性）"},
}
