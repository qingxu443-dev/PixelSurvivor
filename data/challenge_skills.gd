extends RefCounted

const CharacterTable = preload("res://data.gd")

# Challenge-local upgrade pools. These dictionaries are read-only definitions;
# the live per-run levels and evolutions remain in main.gd's run-local state.
const MACHINE := {
	"exclusive": {
		"turret": ["哨戒炮", "稳定远程火力；部署数量达到上限后，等级继续转为伤害与射速强化。"],
		"guardian": ["守卫机偶", "部署驻守机偶，周期性嘲讽范围内普通敌人，保护工程师与召唤物阵地。"],
		"tesla": ["电磁塔", "部署范围电击塔，连锁攻击并压制接近阵地的敌群。"],
		"repair": ["维修站", "部署维修站，恢复玩家并周期性维修范围内友方召唤物。"],
		"drone": ["伴飞无人机", "无人机跟随工程师自动攻击，并优先响应被嘲讽或电磁塔命中的目标。"],
		"overload": ["协同过载", "多类召唤物协同命中时追加电弧或伤害，不依赖工程师普攻。"]
	},
	"evolutions": {
		"turret": {
			"evo_gatling": ["旋转机炮", "提高哨戒炮射速，持续压制单个目标。"],
			"evo_rocket": ["爆裂弹仓", "哨戒炮命中/击杀时产生小范围爆炸。"]
		},
		"guardian": {
			"mc_guardian_fortress": ["堡垒协议", "机偶耐久提高，嘲讽脉冲范围扩大。"],
			"mc_guardian_emergency": ["紧急诱导", "机偶被摧毁或持续时间结束时，释放一次短时大范围嘲讽脉冲。"]
		},
		"tesla": {
			"evo_field": ["磁暴网", "增加连锁目标并稳定减速。"],
			"evo_highv": ["过载放电", "对被其他召唤物持续攻击的目标追加电弧伤害。"]
		},
		"repair": {
			"evo_overheal": ["战地工坊", "提高范围内召唤物维修量与频率。"],
			"evo_fortify": ["应急护盾", "维修站周期性为范围内召唤物提供少量临时护盾。"]
		},
		"drone": {
			"evo_swarm": ["双机编队", "增加一架无人机，分担攻击目标。"],
			"evo_pulse": ["猎杀号令", "无人机优先攻击被守卫机偶嘲讽或被电磁塔命中的目标。"]
		},
		"overload": {
			"evo_feedback": ["反馈回路", "召唤物命中时有冷却限制地返还少量召唤技能冷却。"],
			"evo_network": ["火力网络", "两种及以上召唤物共同攻击同一目标时触发协同伤害。"]
		}
	}
}


const PHASE_DODGE := {
	"exclusive": {
		"pd_afterimage": ["残影回刺", "有效相位穿越后留下短暂残影，对接近残影的普通敌人造成少量伤害。"],
		"pd_mark": ["裂隙标记", "有效相位穿越后标记本轮攻击来源；标记目标受到相位行者伤害提高。"],
		"pd_harvest": ["破绽收割", "攻击破绽目标时造成额外伤害；强化收割效率但不延长无限窗口。"],
		"pd_guard": ["相位护层", "有效穿越后获得短暂、有限的伤害减免，不会叠加成长时间无敌。"],
		"pd_counter": ["折返突袭", "相位位移结束后的下一次攻击获得短暂强化。"],
		"pd_echo": ["裂隙回响", "有效穿越返还少量相位充能；内部冷却防止连续刷取。"]
	},
	"evolutions": {
		"pd_afterimage": {
			"pd_afterimage_double": ["双重残影", "一次有效穿越留下两个较短持续时间的残影。"],
			"pd_afterimage_lure": ["诱敌回刺", "残影消失时对附近敌人进行一次小范围反击。"]
		},
		"pd_mark": {
			"pd_mark_hunt": ["追猎印记", "标记精英/Boss 时效果略强，但持续时间更短。"],
			"pd_mark_spread": ["扩散印记", "被标记目标死亡时，将较弱标记传给附近普通敌人。"]
		},
		"pd_harvest": {
			"pd_harvest_execute": ["精准处决", "对破绽目标的首次命中造成额外伤害。"],
			"pd_harvest_chain": ["连锁收割", "击败破绽中的普通敌人后，短暂延长附近破绽窗口。"]
		},
		"pd_guard": {
			"pd_guard_dusk": ["薄暮护层", "护层持续时间增加，减伤幅度不变。"],
			"pd_guard_critical": ["临界偏移", "生命值较低时，成功穿越额外获得一次短暂护层；拥有独立触发冷却。"]
		},
		"pd_counter": {
			"pd_counter_pierce": ["贯穿折返", "强化攻击可穿透额外普通敌人。"],
			"pd_counter_focus": ["定点折返", "强化攻击命中精英/Boss 时额外积累少量破绽值。"]
		},
		"pd_echo": {
			"pd_echo_chain": ["连续相位", "连续完成不同攻击实例的有效穿越时，额外返还少量充能。"],
			"pd_echo_charge": ["蓄势跃迁", "下一次成功穿越获得更多破绽值；不成功时不返还冷却。"]
		}
	}
}

const FLAME_CALAMITY := {
	# 池会替换角色表，术士本体的弹幕/爆炎必须在这里重新出现，否则
	# lv("bullet") 恒为 0，普攻永远只有 1 发火球 —— 对群特化完全体现不出来。
	# focus 把弹幕固定在每次升级的候选首位，保证主攻成长不被四条 fc_* 稀释。
	"focus": "bullet",
	"exclusive": {
		"bullet": ["弹幕", "普攻同时发射多枚火球（最多 7 枚）；挑战里负责快速清掉灰烬群与吞焰者。"],
		"fc_spread": ["燎原火种", "火焰攻击点燃敌人后传播给附近普通敌人；升级提高传播距离或目标数。"],
		"fc_ember": ["灰烬余烬", "燃烧结束或目标死亡时留下短暂余烬，灼烧经过的敌人。"],
		"fc_core": ["熔核引爆", "对持续燃烧目标再次施加火焰攻击时积累引爆值，满值后产生小范围爆燃。"],
		"fc_wall": ["炽焰壁垒", "火焰攻击在地面留下短时火墙/火径，限制普通敌人接近。"],
		"fc_resonance": ["灾厄共鸣", "点燃灾厄火种相连区域的敌人时获得少量挑战能量，用于强化下一次火焰技能。"],
		"fc_ritual": ["焚身仪式", "对精英/Boss 持续燃烧时积累仪式层数，满层后短暂提高对该目标的火焰伤害。"]
	},
	"evolutions": {
		"bullet": {
			"evo_pierce": ["贯穿", "火球穿透 3 个敌人，清群时不会在第一个目标上停下。"],
			"evo_nova": ["新星", "每 2.5 秒向四周发射 12 枚火球，把包围圈直接打开。"]
		},
		"fc_spread": {
			"fc_spread_chain": ["连环燎原", "燃烧敌人死亡时向附近敌人传播一次较弱燃烧。"],
			"fc_spread_direct": ["定向蔓延", "火焰优先传播至灾厄火种相连区域内的敌人。"]
		},
		"fc_ember": {
			"fc_ember_reignite": ["余烬回燃", "余烬区域中的敌人再次被点燃时延长燃烧时间，有上限。"],
			"fc_ember_barrier": ["灰烬屏障", "余烬形成短暂阻隔区，降低普通敌人通过速度。"]
		},
		"fc_core": {
			"fc_core_focus": ["聚焦爆燃", "爆燃范围较小，但对精英/Boss 造成更高伤害。"],
			"fc_core_chain": ["连锁爆燃", "爆燃命中多个燃烧目标时传递少量引爆值，不会无限连锁。"]
		},
		"fc_wall": {
			"fc_wall_ring": ["环形火墙", "火墙形成更完整防线，但持续时间较短。"],
			"fc_wall_walk": ["穿行烈焰", "术士穿过自身火墙后获得短暂移动强化，不获得火焰免疫。"]
		},
		"fc_resonance": {
			"fc_resonance_seed": ["火种共振", "点燃不同区域的火种时额外获得能量。"],
			"fc_resonance_ember": ["余烬蓄能", "能量获取较慢，但下一次火焰技能范围更大或传播更远。"]
		},
		"fc_ritual": {
			"fc_ritual_heart": ["灼心", "仪式层数更少、单次增益更高，适合集中爆发。"],
			"fc_ritual_domain": ["焚域", "仪式完成时在目标周围形成短时火场，压制附近普通敌人。"]
		}
	}
}

const CRIMSON_CIRCULATION := {
	# Named by the pool so the level-up screen always keeps one slot for the
	# damage branch. The other three are utility and cannot kill the boss alone.
	"focus": "coagulation",
	"exclusive": {
		# The pool replaces the character table, so the bolt branch has to be in
		# here explicitly. Without it lv("coagulation") is always 0 and the boss
		# check becomes unreachable (see docs/CRIMSON_BALANCE_BASELINE.md).
		"coagulation": ["凝血飞弹", "血液飞弹的主攻分支：提高基础伤害；等级 2/6 提高弹速，5/10 级追加侧向齐射。"],
		"cc_blood_return": ["血液回流", "普通敌人击杀有概率返还少量血液；进阶后首次激活循环节点可恢复生命。"],
		"cc_domain_resonance": ["血域共鸣", "血红之域脉冲强化节点附近的输出；进阶后命中多个敌人可扩大下一次脉冲。"],
		"cc_rune_proliferation": ["术阵增殖", "血液飞弹命中时有概率生成临时术阵；进阶后术阵可触发受限连锁爆发。"]
	},
	"evolutions": {
		"coagulation": {
			"evo_twin_clot": ["双生凝血", "额外发射一枚 70% 伤害的血液飞弹，共享穿透与弹速。"],
			"evo_deep_clot": ["深层凝结", "穿透 +2；对精英与首领的血液飞弹伤害额外 +20%。"]
		},
		"cc_blood_return": {
			"cc_blood_return_mending": ["节点愈合", "每个循环节点首次激活时恢复 3% 最大生命；单局最多恢复 9%。"]
		},
		"cc_domain_resonance": {
			"cc_domain_expansion": ["脉冲扩张", "领域脉冲命中至少 3 名敌人后，下一次脉冲范围提高 15%；最多储存一次。"]
		},
		"cc_rune_proliferation": {
			"cc_rune_chain": ["连锁爆发", "两个以上术阵命中同一敌群时触发额外爆发；对 Boss 有独立冷却和伤害上限。"]
		}
	}
}

## ===== 1.2 专属试炼升级池 =====
## 池会整体替换角色数据表，所以试炼池必须完整包含该角色的六条分支与进化，
## 否则试炼里的 lv() 永远读不到等级。这里直接引用 data.gd 的角色表，
## 角色数值改动与试炼池天然同步。
const WINTER_RETURN := {
	"focus": "vow_guard",
	"exclusive": CharacterTable.CHARACTERS["peschta"]["exclusive"],
	"evolutions": CharacterTable.CHARACTERS["peschta"]["evolutions"]
}

const MOONHUNT := {
	"focus": "blades",
	"exclusive": CharacterTable.CHARACTERS["lappland"]["exclusive"],
	"evolutions": CharacterTable.CHARACTERS["lappland"]["evolutions"]
}

const POOLS := {
	"machine": MACHINE,
	"phase_dodge": PHASE_DODGE,
	"flame_calamity": FLAME_CALAMITY,
	"crimson_circulation": CRIMSON_CIRCULATION,
	"winter_return": WINTER_RETURN,
	"moonhunt": MOONHUNT
}

# A challenge pool may only load when mode, challenge and character all match.
# Keeping the required hero in data (not in main.gd) means a pool can never be
# loaded for the wrong character, even if an entry path is added later.
const POOL_HERO := {
	"machine": "engineer",
	"phase_dodge": "phase",
	"flame_calamity": "mage",
	"crimson_circulation": "semmelweis",
	"winter_return": "peschta",
	"moonhunt": "lappland"
}

# Frozen tuning from the 1.0 design decision section 5.1.5. Values are the
# first-round prototype baseline; balance passes change numbers, not the loop.
const PHASE_TUNING := {
	"meter_max": 100.0,
	"crossing_gain": 25.0,
	"exposure_time": 4.0,
	"exposure_bonus": 0.20,
	"pending_hold": 8.0,
	"pending_decay": 20.0,
	"window_before": 0.30,
	"window_after": 0.10,
	"dash_distance": 180.0,
	"boss_at": 390.0,
	"afterimage_damage": 0.35,
	"afterimage_delay": 0.55,
	"mark_bonus": 0.06,
	"mark_time": 2.0,
	"harvest_bonus": 0.35,
	"guard_time": 0.6,
	"guard_reduce": 0.15,
	"return_bonus": 0.15,
	"return_window": 1.5,
	"echo_refund": 12.0,
	"echo_cd": 2.5
}

const FLAME_TUNING := {
	"duration": 600.0,
	"boss_at": 420.0,
	"pre_burn": 1.2,
	"burn_time": 6.0,
	"ember_time": 3.0,
	"spread_interval": 3.0,
	"node_cap": 5,
	"nodes_by_difficulty": {"normal": 9, "hard": 11, "extreme": 13},
	"seed_durations": [900.0, 1100.0, 1300.0],
	"seed_open_at": [0.0, 180.0, 300.0],
	"seed_flame_ratio": 1.0,
	"seed_other_ratio": 0.6,
	"player_burn_per_second": 0.75,
	"player_burn_grace": 0.5,
	# 弹幕占掉一个专属槽，普通敌人的环境燃烧补回一点；精英与 Boss 的
	# 燃烧比例不动，避免缩短 Boss 战时长。
	"enemy_burn_normal": 0.017,
	"enemy_burn_elite": 0.008,
	"enemy_burn_boss": 0.0035,
	"boss_hp": 2000.0,
	"boss_guard_per_seed": 0.15,
	"boss_other_ratio_locked": 0.6,
	"boss_other_ratio_open": 0.8,
	"burn_source_cap": 2,
	"swarm_cap": 8,
	"extinguish_time": 4.0,
	"extinguish_break_radius": 70.0,
	"burst_radius": 70.0,
	"devour_interval": 5.0,
	"devour_max": 3,
	"overload_time": 3.0,
	"overload_bonus": 0.25
}
