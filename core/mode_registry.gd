extends RefCounted

const MODES := {
	"survival": {"name":"常规生存", "desc":"20 分钟后进入终局，击败地图 Boss 获胜。", "target":1200.0},
	"infinite": {"name":"无限模式", "desc":"每 5 分钟进入新阶段，直到死亡或主动撤离。", "target":-1.0},
	"challenge": {"name":"挑战模式", "desc":"选择特殊规则与明确目标，独立结算。", "target":-1.0}
}
const CHALLENGES := {
	"breakout": {"available":true, "name":"限时突围", "desc":"10 分钟内击败 120 名敌人，并击败随后出现的悬赏 Boss。", "objective":"在 10 分钟内累计击败 120 名敌人，并击败悬赏 Boss。", "failure":"玩家死亡或 10:00 倒计时结束。", "time":600.0, "kills":120, "elite":true, "hero_id":"", "map_id":"", "map_fixed":false, "hud":"timer"},
	"trial": {"available":true, "name":"精英试炼", "desc":"完成五波精英攻势，并击败第五波后出现的最终 Boss。", "objective":"依次完成五波精英攻势（每波敌人数递增），击败最终 Boss。", "failure":"玩家死亡；无独立时间限制。", "time":-1.0, "waves":5, "hero_id":"", "map_id":"", "map_fixed":false, "hud":"waves"},
	"machine": {"name":"机械军团", "desc":"仅限工程师；部署召唤物并在 12 分钟内击败机械核心。", "objective":"工程师无法使用常规主攻击，依靠召唤物完成战斗；机械核心于 9:00 出现。", "failure":"玩家死亡或 12:00 倒计时结束。", "time":720.0, "kills":-1, "engineer_only":true, "hero_id":"engineer", "map_id":"", "map_fixed":false, "hud":"timer", "available":true},
	"phase_dodge": {"name":"极限闪避", "desc":"相位行者专属；通过精准相位穿越积累破绽，9 分钟内击败裂隙猎手。", "objective":"击败 6:30 登场的裂隙猎手；精准穿越是高收益路线，不是通关硬门槛。", "failure":"玩家死亡或 9:00 倒计时结束。", "time":540.0, "boss_at":390.0, "hero_id":"phase", "map_id":"rift", "map_fixed":true, "hud":"phase", "available":false},
	"flame_calamity": {"name":"火焰灾厄", "desc":"爆炎术师专属；摧毁三处灾厄火种并击败烬灾之心。", "objective":"摧毁三处火种；7:00 烬灾之心登场，剩余火种会为其提供防护。", "failure":"玩家死亡或 10:00 倒计时结束。", "time":600.0, "boss_at":420.0, "hero_id":"mage", "map_id":"wastes", "map_fixed":true, "hud":"flame", "available":false}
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
