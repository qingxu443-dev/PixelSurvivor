# 所有可调的数据都在这里：怪物、强化、角色、藏品

const KINDS := {
	"grunt":   {"hp": 1.0, "speed": 52.0, "size": 12.0, "hit": 1, "xp": 1, "from": 0.0,   "weight": 10},
	"runner":  {"hp": 0.4, "speed": 98.0, "size": 10.0, "hit": 1, "xp": 1, "from": 20.0,  "weight": 4},
	"shooter": {"hp": 1.2, "speed": 45.0, "size": 14.0, "hit": 1, "xp": 2, "from": 45.0,  "weight": 1},
	"tank":    {"hp": 4.5, "speed": 34.0, "size": 21.0, "hit": 2, "xp": 4, "from": 70.0,  "weight": 2},
	"dasher":  {"hp": 1.5, "speed": 48.0, "size": 14.0, "hit": 2, "xp": 3, "from": 100.0, "weight": 2},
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
			"explode": ["爆炎", "爆炸范围和伤害提升"],
			"bullet": ["弹幕", "火球增加（最多 7），之后加伤"],
			"blade": ["火环", "环绕火球增加（最多 8）"],
			"thunder": ["天火", "定时轰击敌人"],
			"burn": ["余烬", "定时在敌人脚下点燃火海"],
			"corona": ["日冕", "定时向周身爆发热浪"],
		},
		"evolutions": {
			"explode": {"evo_cluster": ["连爆", "爆炸后四周再炸一圈"], "evo_inferno": ["烈焰", "爆炸伤害 +60%"]},
			"bullet": {"evo_pierce": ["贯穿", "火球穿透 3 个敌人"], "evo_nova": ["新星", "定时向四周发射火球"]},
			"blade": {"evo_giant": ["巨焰", "环绕火球更大更痛"], "evo_storm": ["风暴", "火环更远更快"]},
			"thunder": {"evo_chain": ["连锁", "一次轰击 4 个目标"], "evo_blast": ["陨石", "轰击造成范围伤害"]},
			"burn": {"evo_lava": ["熔岩", "火海同时减速敌人"], "evo_wildfire": ["野火", "一次点燃 3 处"]},
			"corona": {"evo_flare": ["耀斑", "热浪击退敌人"], "evo_pulse": ["脉冲", "热浪频率翻倍"]},
		},
	},
	"sniper": {
		"name": "轨道狙击手", "code": "RAIL", "desc": "攻速慢，直线贯穿，单发极高", "color": "35d0ff", "range": 390.0,
		"exclusive": {
			"charge": ["蓄能", "主炮伤害提升"],
			"caliber": ["口径", "光束更宽，伤害小幅提升"],
			"multi": ["分光", "副光束增加（最多 4）"],
			"drone": ["浮游炮", "僚机定时发射光束"],
			"mine": ["磁轨雷", "定时在脚下布雷"],
			"orbital": ["卫星炮", "定时打击最强敌人"],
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
			"turret": ["哨戒炮", "炮台数量（最多 6）和伤害"],
			"smg": ["冲锋枪", "子弹增加（最多 4），加伤"],
			"tesla": ["电塔", "部署范围电击塔"],
			"repair": ["维修站", "部署维修站，靠近可回血"],
			"drone": ["伴飞无人机", "无人机跟随玩家并自动攻击附近敌人"],
			"overload": ["协同过载", "召唤物攻击时有概率追加电弧伤害"],
		},
		"evolutions": {
			"turret": {"evo_gatling": ["机炮", "炮台射速翻倍"], "evo_rocket": ["火箭", "炮台弹药会爆炸"]},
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
			"orb": ["引力弹", "弹体爆开范围和伤害"],
			"chill": ["时滞", "减速更强更久，对减速敌人加伤"],
			"well": ["引力井", "定时生成牵引减速区域"],
			"ripple": ["引力波", "定时向周身释放震波"],
			"lance": ["潮汐长矛", "周期性发射贯穿直线的引力矛"],
			"singularity": ["微型奇点", "标记高威胁敌人并造成持续牵引伤害"],
		},
		"evolutions": {
			"orb": {"evo_split": ["分裂", "一次发射 3 枚"], "evo_heavy": ["重质量", "弹体伤害翻倍"]},
			"chill": {"evo_freeze": ["冻结", "命中有 12% 几率定身"], "evo_shatter": ["碎裂", "减速敌人死亡时爆炸"]},
			"well": {"evo_hole": ["黑洞", "引力井伤害 3 倍"], "evo_wide": ["星系", "引力井范围更大更久"]},
			"ripple": {"evo_repulse": ["斥力", "震波强力击退"], "evo_echo": ["回响", "震波频率翻倍"]},
			"lance": {"evo_tidal": ["潮汐贯穿", "引力矛命中后分裂出侧向矛"], "evo_crush": ["质量坍缩", "对满血敌人造成额外伤害"]},
			"singularity": {"evo_orbit": ["轨道锁定", "奇点同时标记更多敌人"], "evo_collapse": ["终极坍缩", "奇点结束时发生范围爆炸"]},
		},
	},
	"knight": {
		"name": "星刃卫士", "code": "BLADE", "desc": "近战高伤，吸血续航，血量越高越强", "color": "7dffb0", "range": 90.0,
		"exclusive": {
			"slash": ["星刃", "斩击范围和伤害提升"],
			"drain": ["虹吸", "击杀回血所需数量减少"],
			"valor": ["昂扬", "高血量时伤害进一步提升"],
			"wave": ["剑气", "斩击时放出远程剑气"],
			"dash": ["突进斩", "周期性朝敌群突进并斩击路径上的敌人"],
			"parry": ["偏斜架势", "周期性进入短暂架势，抵挡一次接触伤害并反击"],
		},
		"evolutions": {
			"slash": {"evo_spin": ["回旋", "斩击变为 360 度"], "evo_cleave": ["重斩", "斩击伤害 +70%"]},
			"drain": {"evo_overflow": ["溢出", "满血吸血转为限时生命"], "evo_feast": ["盛宴", "击杀精英回复 3 生命"]},
			"valor": {"evo_aegis": ["圣盾", "满血时定时获得限时生命"], "evo_zeal": ["狂热", "高血量时攻速 +30%"]},
			"wave": {"evo_triple": ["三叠", "剑气变为 3 道"], "evo_long": ["长虹", "剑气穿透一切"]},
			"dash": {"evo_afterimage": ["追影斩", "突进后追加一道反向剑气"], "evo_execution": ["处刑步", "突进优先锁定低生命敌人并增伤"]},
			"parry": {"evo_counter": ["完美反击", "成功格挡后释放范围反击"], "evo_guard": ["钢铁意志", "架势期间获得减伤并延长无敌"]},
		},
	},
	"phase": {
		"name": "相位行者", "code": "PHASE", "desc": "以移动充能，穿梭突袭并以残影追击", "color": "55d9e8", "range": 260.0,
		"exclusive": {
			"riftblade": ["裂隙飞刃", "强化飞刃攻击与穿透"],
			"afterimage": ["相位残影", "增加残影数量和二次攻击"],
			"rift": ["空间裂隙", "牵引敌人并造成范围伤害"],
			"resonance": ["超频共振", "加快充能并强化穿梭爆发"],
			"phase_guard": ["相位护壳", "穿梭后形成短暂防护；每次穿梭最多响应一次"],
			"dimension_hunt": ["维度追猎", "穿梭优先标记高威胁目标，后续攻击可触发追猎回响"],
		},
		"evolutions": {
			"riftblade": {"evo_voidpierce": ["虚空穿刺", "飞刃贯穿敌群并留下短暂裂隙"], "evo_dualphase": ["双相刃", "额外投射一枚反向飞刃"]},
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
			"coagulation": ["凝血飞弹", "强化基础飞弹的伤害与弹道质量"],
			"red_domain": ["血色领域", "强化领域脉冲伤害与覆盖范围"],
			"circulation": ["血液循环", "提高血液获取效率"],
			"sacrifice": ["献血仪式", "强化献血后的风险与收益"],
			"spreading": ["血之蔓延", "强化小术阵的范围、连锁与触发"],
			"finale": ["终末血宴", "强化领域结束爆发"],
		},
		"evolutions": {
			"coagulation": {"evo_twin_clot": ["双生凝血", "基础飞弹 +1，额外飞弹为 70% 伤害"], "evo_deep_clot": ["深层凝结", "穿透 +2，对精英与 Boss 额外 +20%"]},
			"red_domain": {"evo_broad_rite": ["广域仪式", "领域范围 +25%，脉冲伤害 -10%"], "evo_high_pulse": ["高压脉冲", "脉冲伤害 +25%，范围 -10%"]},
			"circulation": {"evo_fast_cycle": ["快速循环", "命中获取 +2，但单敌冷却固定 0.8 秒"], "evo_precise_bleed": ["精准采血", "精英与 Boss 击杀额外 +8 血液"]},
			"sacrifice": {"evo_blood_pact": ["血契回响", "结束爆发命中至少 5 名敌人时恢复 1 HP"], "evo_danger_bloom": ["危境盛放", "低血时领域伤害 +20%，不再提供回血"]},
			"spreading": {"evo_chain_rune": ["连锁术阵", "术阵向最近敌人传播一次"], "evo_blood_pool": ["持续血池", "术阵留下 1.5 秒持续伤害"]},
			"finale": {"evo_execution_feast": ["处决盛宴", "低血量敌人额外受到 35% 伤害"], "evo_aftershock_finale": ["余震终章", "结束爆发后追加一次小范围余震"]},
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
}
