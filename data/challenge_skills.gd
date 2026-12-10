extends RefCounted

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

const POOLS := {
	"machine": MACHINE
}
