extends RefCounted

const COMBO_EVOLUTIONS := {
	"magma_burst":{"name":"熔核连爆","requires":["explode","burn"],"desc":"爆炎命中灼烧目标时，额外引爆一次；单目标 1.2 秒冷却。","budget":1.15},
	"orbit_barrage":{"name":"环轨弹幕","requires":["multi","orbital"],"desc":"主炮命中后召唤轨道副弹，最多 3 枚；每轮攻击最多触发一次。","budget":1.10},
	"prism_pierce":{"name":"棱镜贯穿","requires":["charge","multi"],"desc":"主炮贯穿后分裂两道衰减光束；每次主炮最多分裂一次。","budget":1.15},
	"cooperative_mark":{"name":"协同标定","requires":["turret","drone"],"desc":"炮台命中目标后标记 2 秒，无人机优先攻击标记目标。","budget":1.10},
	"electro_fire_net":{"name":"电磁火网","requires":["tesla","overload"],"desc":"电塔命中灼烧目标时扩散电弧，最多跳跃 3 次。","budget":1.15},
	"frontline_maintenance":{"name":"前线维护","requires":["repair","turret"],"desc":"维修站周期性修复最近炮台；玩家在范围内时获得少量护盾。","budget":1.10},
	"stasis_singularity":{"name":"迟滞奇点","requires":["chill","well"],"desc":"引力井对已减速目标额外牵引；每个目标每秒结算一次。","budget":1.15},
	"rift_slash":{"name":"裂空斩","requires":["riftblade","afterimage"],"desc":"星刃斩击留下短暂裂隙，残影沿裂隙补斩一次。","budget":1.15}
}

const ELITES := {
	"guardian":{"name":"守护型精英","behavior":"每 6 秒为半径 130 内普通敌人提供 3 秒、吸收 20% 最大生命的护盾。","counter":"优先击杀或离开保护范围。","hp":3.0,"speed":0.9},
	"hunter":{"name":"猎杀型精英","behavior":"每 8 秒锁定玩家，预警 1 秒后冲刺 0.8 秒，结束后恢复 1.2 秒。","counter":"观察锁定方向并横向闪避。","hp":2.8,"speed":1.1},
	"devourer":{"name":"吞噬型精英","behavior":"每 5 秒吞噬半径 90 内最多 3 个经验晶体，死亡返还已吞噬经验的 70%。","counter":"尽早击杀，避免资源损失。","hp":3.0,"speed":0.85},
	"mirror":{"name":"镜像型精英","behavior":"每 7 秒复制玩家最近攻击方向，预警 1 秒后反击。","counter":"改变攻击方向和移动路线。","hp":2.7,"speed":1.0},
	"disruptor":{"name":"干扰型精英","behavior":"每 6 秒标记半径 75 区域，1.2 秒预警后爆发并持续 2 秒。","counter":"离开标记区域。","hp":3.0,"speed":0.9}
}

const BOSSES := {
	"industrial":{"name":"重构守门机","phases":["机械臂扇形扫击与矩形冲撞线","召唤两个供能节点，节点存活时减伤 35%","每 8 秒释放电网，预警安全通道并留下输出窗口"],"weakness":"摧毁供能节点，利用攻击后摇输出。","attack_pattern":"三道机械臂扫射；第三阶段扩展为五道交叉弹道。","weakness_nodes":2,"counter_window":1.4},
	"wastes":{"name":"熔核巨兽","phases":["火线预警后喷发并留下灼烧地带","标记三枚陨石，落地留下可拾取冷却碎片","两轮方向不同的扇形火焰后进入冷却"],"weakness":"沿火线间隙移动，利用冷却窗口攻击。","attack_pattern":"七道扇形火线分段喷发；后期缩短间隔并提高弹速。","weakness_nodes":2,"counter_window":1.2},
	"rift":{"name":"裂隙监察者","phases":["直线裂隙冲击并造成短暂减速","召唤两个空间锚点，存活时周期位移","交叉裂隙预警后暴露弱点窗口"],"weakness":"摧毁空间锚点，识别裂隙方向。","attack_pattern":"两组垂直裂隙弹幕；第三阶段增加交叉补射。","weakness_nodes":2,"counter_window":1.3}
}

const EVENTS := {
	"drop":{"name":"空投补给","when":"3 分钟后","warning":"落点提前 4 秒标记","effect":"靠近领取保底补给；守卫精英出现时可争取高阶箱。","reward":"经验与临时生命；高阶箱提供藏品三选一。","failure":"45 秒后撤离，无额外惩罚。"},
	"storm":{"name":"能量风暴","when":"6 分钟后","warning":"风暴边界提前 5 秒显示","effect":"持续 35 秒，敌人加速 15%，经验价值提高 20%。","reward":"存活至结束获得经验包。","failure":"可离开风暴区域，不额外惩罚。"},
	"seal":{"name":"封印核心","when":"8 分钟后","warning":"核心位置与敌潮提前 5 秒显示","effect":"启动后 25 秒内抵御三波敌群。","reward":"史诗藏品三选一。","failure":"核心消失，无额外惩罚。"},
	"bounty":{"name":"精英悬赏","when":"5 分钟后","warning":"目标位置显示 30 秒","effect":"标记精英主动追踪玩家。","reward":"击杀后宝箱三选一。","failure":"超时后目标撤离。"},
	"fracture":{"name":"空间裂变","when":"相位遗迹优先","warning":"裂隙路径提前 3 秒显示","effect":"穿越裂隙触发经验奖励与伏击。","reward":"击败伏击精英提高机制藏品权重。","failure":"放弃无惩罚。"}
}

## 1.2 WP6 —— 撤离模式专用随机事件池（预案 §20.4）。
##
## 与上面的 EVENTS 分开存放的原因：
##  1. `EVENTS` 是 1.1 常规关卡的生存向事件（空投/风暴/封印/悬赏/裂变），
##     `tests/content_audit.gd` 对它的大小有硬断言，混进来会直接打红；
##  2. 撤离事件的效果全部围绕「任务、物资、撤离点」展开，不能漏进生存模式。
##
## `weight` 是地图权重（工业区偏电力/撤离压力，城区偏巡逻/救援），
## 具体抽取与冷却在 systems/extraction_events_1_2.gd。
const EXTRACTION_EVENTS := {
	"supply_cache": {
		"name": "失联补给箱",
		"kind": "point",
		"warning": 4.0,
		"duration": 45.0,
		"cooldown": 80.0,
		"effect": "补给箱限时出现，守卫会增援；清掉守卫后开箱。",
		"reward": "高价值物资 + 藏品三选一",
		"failure": "45 秒后自毁，不扣资源。",
		"weight": {"industrial": 1.2, "city": 1.0},
	},
	"power_fault": {
		"name": "临时电力故障",
		"kind": "facility",
		"warning": 3.0,
		"duration": 25.0,
		"cooldown": 90.0,
		"effect": "一处设施断电，靠近重启；重启成功给额外奖励。",
		"reward": "能量碎片 1 + 经验 25",
		"failure": "超时自动恢复，无额外奖励。",
		"weight": {"industrial": 1.4, "city": 0.9},
	},
	"elite_patrol": {
		"name": "精英巡逻队",
		"kind": "patrol",
		"warning": 5.0,
		"duration": 60.0,
		"cooldown": 85.0,
		"effect": "路线交汇处出现精英巡逻队，击败后获得高价值奖励。",
		"reward": "高价值箱 + 能量碎片 2",
		"failure": "超时后巡逻队撤离。",
		"weight": {"industrial": 1.0, "city": 1.3},
	},
	"distress_signal": {
		"name": "求救信号",
		"kind": "rescue",
		"warning": 3.0,
		"duration": 30.0,
		"cooldown": 95.0,
		"effect": "可选择绕路救援：在信号点停留 6 秒，期间持续刷怪。",
		"reward": "经验 30 + 临时生命 1 + 能量碎片 1",
		"failure": "离开信号点 6 秒或超时后信号消失。",
		"weight": {"industrial": 0.8, "city": 1.4},
	},
	"extraction_delay": {
		"name": "撤离点异常",
		"kind": "pad",
		"warning": 5.0,
		"duration": 20.0,
		"cooldown": 100.0,
		"effect": "撤离台信号中断，信标暂时无法启动；其他任务照常。",
		"reward": "恢复后立即可以撤离，额外经验 15",
		"failure": "不适用；20 秒后自动恢复。",
		"weight": {"industrial": 1.3, "city": 1.1},
	},
}

const FACILITIES := {
	"altar":{"name":"强化祭坛","effect":"支付 1 HP（不会降至 1 HP 以下），获得 120 秒伤害 +12% 或范围 +15%。","limit":"每局一次。"},
	"repair":{"name":"维修装置","effect":"消耗 1 能量碎片，回复 2 HP 或获得 2 点临时生命。","limit":"每个装置一次。"},
	"seal":{"name":"封印核心","effect":"防守 20 秒，击退两波敌人和一名精英，获得藏品三选一。","limit":"每局一次。"},
	"warehouse":{"name":"废弃仓库","effect":"预览补给/经验/风险宝箱类别后再确认；风险箱由守卫精英看守。","limit":"每局一次。"}
}

## 1.2 WP3 前置 —— 六类撤离设施的 ID 与资源映射（只建目录，不定数值）。
##
## 为什么单独放一张表，而不是并进上面的 FACILITIES：
##  1. 上面那张是 1.1 常规关卡的随机设施，`main.gd` 开局会从里面随机撒 3 个，混进来会让
##     撤离设施漏进普通关卡；
##  2. `tests/content_audit.gd` 对 `FACILITIES.size() == 4` 有硬断言，并表会直接打红。
##
## `numbers_frozen` 一律为 false：交互时长/阈值只是占位，等《1.2 更新预案》评审冻结后回填；
## 冻结前任何 UI 都不得把这里的数字当最终值展示（对齐《资源补齐与美术交付验收标准》§10）。
## `audio` 的键与 `core/entity_feedback.gd` 里 facility 类目的 12 条一一对应，
## `tests/facility_catalog_regression.gd` 做双向校验，防止两张表各改一半。
const EXTRACTION_FACILITIES := {
	"power_node": {
		"name": "电力节点",
		"kind": "interactive",
		"area": "power",
		"states": ["offline", "activated"],
		"default_state": "offline",
		"audio": {"offline": "fac_power_off", "activated": "fac_power_on"},
		"art": {"offline": "power_node_idle", "activated": "power_node_active"},
		"interact_seconds": 2.5,
		"numbers_frozen": true,
		"effect_state": "implemented",
	},
	"furnace_valve": {
		"name": "熔炉阀门",
		"kind": "interactive",
		"area": "furnace",
		"states": ["locked", "operating"],
		"default_state": "locked",
		"audio": {"locked": "fac_valve_lock", "operating": "fac_valve_open"},
		"art": {"locked": "furnace_valve_idle", "operating": "furnace_valve_active"},
		"interact_seconds": 1.5,
		"state_hold_seconds": {"operating": 5.0},
		"numbers_frozen": true,
		"effect_state": "implemented",
	},
	"alarm_tower": {
		"name": "警报塔",
		"kind": "interactive",
		"area": "alarm",
		"states": ["silent", "alarm"],
		"default_state": "silent",
		"audio": {"silent": "fac_alarm_clear", "alarm": "fac_alarm_trigger"},
		"art": {"silent": "alarm_tower_idle", "alarm": "alarm_tower_active"},
		"interact_seconds": 2.0,
		"numbers_frozen": true,
		"effect_state": "implemented",
	},
	"surveillance_terminal": {
		"name": "监控终端",
		"kind": "interactive",
		"area": "surveillance",
		"states": ["denied", "accessed"],
		"default_state": "denied",
		"audio": {"denied": "fac_terminal_denied", "accessed": "fac_terminal_access"},
		"art": {"denied": "surveillance_terminal_idle", "accessed": "surveillance_terminal_active"},
		"interact_seconds": 2.0,
		"numbers_frozen": true,
		"effect_state": "implemented",
	},
	"jam_zone": {
		"name": "电子干扰区",
		"kind": "zone",
		"area": "jamming",
		"states": ["left", "entered"],
		"default_state": "left",
		"audio": {"left": "fac_jam_exit", "entered": "fac_jam_enter"},
		"art": {"left": "jam_zone_idle", "entered": "jam_zone_active"},
		"interact_seconds": 0.0,
		"numbers_frozen": true,
		"effect_state": "implemented",
	},
	"transfer_point": {
		"name": "转移撤离点",
		"kind": "exit",
		"area": "extraction",
		"states": ["lost", "online"],
		"default_state": "lost",
		"audio": {"lost": "fac_transfer_lost", "online": "fac_transfer_online"},
		"art": {"lost": "transfer_point_idle", "online": "transfer_point_active"},
		"interact_seconds": 0.0,
		"numbers_frozen": true,
		"effect_state": "implemented",
	}
}


static func extraction_facility_ids() -> Array:
	var out: Array = EXTRACTION_FACILITIES.keys()
	out.sort()
	return out


## 返回深拷贝：调用方可以随便改返回值，不会污染常量表。
static func extraction_facility(id: String) -> Dictionary:
	if not EXTRACTION_FACILITIES.has(id):
		return {}
	return (EXTRACTION_FACILITIES[id] as Dictionary).duplicate(true)
