extends RefCounted

const MODES := {
	"survival": {"name":"常规生存", "desc":"20 分钟后进入终局，击败地图 Boss 获胜。", "target":1200.0},
	"infinite": {"name":"无限模式", "desc":"每 5 分钟进入新阶段，直到死亡或主动撤离。", "target":-1.0},
	"challenge": {"name":"挑战模式", "desc":"选择特殊规则与明确目标，独立结算。", "target":-1.0}
}
const CHALLENGES := {
	"breakout": {"name":"限时突围", "desc":"10 分钟内击败 120 名敌人并击败悬赏精英。", "time":600.0, "kills":120, "elite":true},
	"trial": {"name":"精英试炼", "desc":"完成 5 波精英攻势并击败试炼核心。", "time":-1.0, "waves":5},
	"machine": {"name":"机械军团", "desc":"工程师召唤物强化，主攻击受限；12 分钟内击败核心。", "time":720.0, "kills":-1, "engineer_only":true}
}
const MAPS := {
	"industrial": {"name":"废弃工业区", "desc":"机械精英活跃；周期性危险电区。", "rule":"电区会在地面预警后短暂放电。", "color":"68758c"},
	"wastes": {"name":"灼热荒原", "desc":"灼烧地带与火焰事件；持续移动更安全。", "rule":"每隔一段时间出现灼热地带。", "color":"b66b3d"},
	"rift": {"name":"相位遗迹", "desc":"空间裂隙改变战场位置与敌群路线。", "rule":"裂隙周期性牵引附近单位。", "color":"7863b5"}
}
const DIFFICULTIES := {
	"normal": {"name":"普通", "hp":1.0, "damage":1.0, "pressure":1.0},
	"hard": {"name":"困难", "hp":1.25, "damage":1.15, "pressure":1.15},
	"extreme": {"name":"极限", "hp":1.5, "damage":1.3, "pressure":1.3}
}

static func mode_ids() -> Array:
	return MODES.keys()
