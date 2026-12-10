extends Node

signal wallet_changed(new_amount: int)
signal talents_changed()

const SAVE_PATH: String = "user://trump_superman_save.json"

var wallet: int = 0
var best_distance: float = 0.0
var total_runs: int = 0
var auto_aim_heat_vision: bool = true
var shake_strength: float = 1.0

# Talent levels keyed by talent id
var talents: Dictionary = {}

# Last run receipt breakdown
var last_receipt: Dictionary = {
	"distance_m": 0.0,
	"dist_cash": 0,
	"mic_jackpot": 0,
	"pickup_cash": 0,
	"graze_cash": 0,
	"bounty_cash": 0,
	"sponsor_cash": 0,
	"total_cash": 0,
	"mics_reached": 0,
}

# 16 Talents across 4 Branches -> Total max points = 76; Awakening Superman at 32+ points (or keystones unlocked!)
const TALENT_DEFS: Array[Dictionary] = [
	# Branch 0: 钢铁躯体 (Defense)
	{
		"id": "def_suit",
		"branch": 0,
		"branch_name": "钢铁躯体",
		"name": "防弹定制西装",
		"desc": "每级提升 +45 最大生命值，减少暗杀致命风险",
		"max_lv": 5,
		"base_cost": 45,
		"cost_mult": 1.65,
		"req": "",
	},
	{
		"id": "def_shield",
		"branch": 0,
		"branch_name": "钢铁躯体",
		"name": "特勤能量护盾",
		"desc": "解锁自动充能护盾，每隔数秒免费抵挡一次致命伤害",
		"max_lv": 5,
		"base_cost": 90,
		"cost_mult": 1.75,
		"req": "def_suit",
	},
	{
		"id": "def_regen",
		"branch": 0,
		"branch_name": "钢铁躯体",
		"name": "氪星细胞自愈",
		"desc": "每秒自动恢复生命值，且抵达麦克风时额外大额回血",
		"max_lv": 5,
		"base_cost": 160,
		"cost_mult": 1.75,
		"req": "def_shield",
	},
	{
		"id": "def_steel",
		"branch": 0,
		"branch_name": "钢铁躯体",
		"name": "钢铁胸甲弹反",
		"desc": "换装黄金超人胸甲！减免伤害并有高概率直接弹飞子弹反杀敌人",
		"max_lv": 5,
		"base_cost": 320,
		"cost_mult": 1.85,
		"req": "def_regen",
	},

	# Branch 1: 机动飞行 (Mobility & 3D Flight)
	{
		"id": "mob_shoes",
		"branch": 1,
		"branch_name": "机动飞行",
		"name": "黄金高帮战靴",
		"desc": "换装闪耀黄金战靴！每级提升 +12% 推进与横移速度",
		"max_lv": 5,
		"base_cost": 40,
		"cost_mult": 1.60,
		"req": "",
	},
	{
		"id": "mob_headtilt",
		"branch": 1,
		"branch_name": "机动飞行",
		"name": "神级歪头闪避",
		"desc": "缩短 [Shift] 歪头冲刺冷却，延长无敌帧并扩大擦弹判定圈",
		"max_lv": 5,
		"base_cost": 75,
		"cost_mult": 1.70,
		"req": "mob_shoes",
	},
	{
		"id": "mob_airjump",
		"branch": 1,
		"branch_name": "机动飞行",
		"name": "踏空多段跳",
		"desc": "提升跳跃高度并依次解锁二段跳、三段跳与滞空滑翔",
		"max_lv": 3,
		"base_cost": 140,
		"cost_mult": 1.90,
		"req": "mob_headtilt",
	},
	{
		"id": "mob_cape_fly",
		"branch": 1,
		"branch_name": "机动飞行",
		"name": "超人红披风立体飞行",
		"desc": "【核心质变】披上红披风！按住 [Space] 自由升空立体飞行，穿梭高空金币环",
		"max_lv": 5,
		"base_cost": 380,
		"cost_mult": 1.85,
		"req": "mob_airjump",
	},

	# Branch 2: 氪星神力 (Superman Powers)
	{
		"id": "pow_shockwave",
		"branch": 2,
		"branch_name": "氪星神力",
		"name": "超级咆哮震波 [E]",
		"desc": "解锁 [E] 金色声波冲击，瞬间震碎周围一切子弹导弹并击退敌军",
		"max_lv": 5,
		"base_cost": 110,
		"cost_mult": 1.75,
		"req": "",
	},
	{
		"id": "pow_heatvision",
		"branch": 2,
		"branch_name": "氪星神力",
		"name": "双目热视线扫射",
		"desc": "【核心质变】双目燃起金焰！左键或自动发射热视线激光，融化刺客与机甲",
		"max_lv": 5,
		"base_cost": 350,
		"cost_mult": 1.85,
		"req": "pow_shockwave",
	},
	{
		"id": "pow_melt",
		"branch": 2,
		"branch_name": "氪星神力",
		"name": "电浆贯穿熔毁",
		"desc": "热视线威力倍增，可直接凌空烧毁敌方导弹并触发额外爆金币",
		"max_lv": 5,
		"base_cost": 560,
		"cost_mult": 1.85,
		"req": "pow_heatvision",
	},
	{
		"id": "pow_overdrive",
		"branch": 2,
		"branch_name": "氪星神力",
		"name": "太阳神超载金身 [R]",
		"desc": "解锁 [R] 终极超人形态：纯粹金身无敌、极速音障飞行、热视线火力全开！",
		"max_lv": 5,
		"base_cost": 850,
		"cost_mult": 1.90,
		"req": "pow_melt",
	},

	# Branch 3: 商业帝国 (Economy & Paper-Airplane Scaling)
	{
		"id": "eco_mic",
		"branch": 3,
		"branch_name": "商业帝国",
		"name": "麦克风引力狂热",
		"desc": "离演讲台麦克风越近，距离收益倍率飙升越猛（每级 +38% 距离与演讲奖金）",
		"max_lv": 5,
		"base_cost": 35,
		"cost_mult": 1.60,
		"req": "",
	},
	{
		"id": "eco_merch",
		"branch": 3,
		"branch_name": "商业帝国",
		"name": "限量红帽周边帝国",
		"desc": "戴上经典红帽！所有金币面额提升 +30%/级，且每局结算获商业帝国固定分红",
		"max_lv": 5,
		"base_cost": 65,
		"cost_mult": 1.68,
		"req": "eco_mic",
	},
	{
		"id": "eco_viral",
		"branch": 3,
		"branch_name": "商业帝国",
		"name": "热搜名场面印钞机",
		"desc": "每次歪头极限擦弹触发记者抓拍，热搜打赏金额 +45%/级，连击时间延长",
		"max_lv": 5,
		"base_cost": 130,
		"cost_mult": 1.72,
		"req": "eco_merch",
	},
	{
		"id": "eco_magnet",
		"branch": 3,
		"branch_name": "商业帝国",
		"name": "华尔街吸金磁场",
		"desc": "大幅扩张三维吸金半径，高空飞行时自动鲸吞整条街区的金币与捐款箱！",
		"max_lv": 5,
		"base_cost": 220,
		"cost_mult": 1.78,
		"req": "eco_viral",
	},
]


func _ready() -> void:
	_setup_input_map()
	for def_item: Dictionary in TALENT_DEFS:
		var tid: String = str(def_item["id"])
		talents[tid] = 0
	load_save()


func _setup_input_map() -> void:
	_bind_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys("move_forward", [KEY_W, KEY_UP])
	_bind_keys("move_back", [KEY_S, KEY_DOWN])
	_bind_keys("jump_fly", [KEY_SPACE])
	_bind_keys("descend", [KEY_CTRL, KEY_C])
	_bind_keys("dodge", [KEY_SHIFT])
	_bind_keys("interact_limo", [KEY_F, KEY_G])
	_bind_keys("skill_shockwave", [KEY_E])
	_bind_keys("skill_overdrive", [KEY_R])
	_bind_keys("toggle_auto_aim", [KEY_Q])

	if not InputMap.has_action("fire_laser"):
		InputMap.add_action("fire_laser")
	var ev_mb: InputEventMouseButton = InputEventMouseButton.new()
	ev_mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("fire_laser", ev_mb)

	var ev_rb: InputEventMouseButton = InputEventMouseButton.new()
	ev_rb.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("dodge", ev_rb)


func _bind_keys(action: String, keys: Array[Key]) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	for k: Key in keys:
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func get_talent_lv(tid: String) -> int:
	return int(talents.get(tid, 0))


func get_total_talent_points() -> int:
	var total: int = 0
	for k: Variant in talents.keys():
		total += int(talents[k])
	return total


func get_talent_def(tid: String) -> Dictionary:
	for d: Dictionary in TALENT_DEFS:
		if str(d["id"]) == tid:
			return d
	return {}


func get_talent_cost(tid: String) -> int:
	var d: Dictionary = get_talent_def(tid)
	if d.is_empty():
		return 999999
	var lv: int = get_talent_lv(tid)
	var base_c: float = float(d["base_cost"])
	var mult: float = float(d["cost_mult"])
	return int(round(base_c * pow(mult, float(lv))))


func is_talent_unlocked(tid: String) -> bool:
	var d: Dictionary = get_talent_def(tid)
	if d.is_empty():
		return false
	var req: String = str(d["req"])
	if req == "":
		return true
	return get_talent_lv(req) >= 1


func can_buy_talent(tid: String) -> bool:
	var d: Dictionary = get_talent_def(tid)
	if d.is_empty():
		return false
	var lv: int = get_talent_lv(tid)
	var max_lv: int = int(d["max_lv"])
	if lv >= max_lv:
		return false
	if not is_talent_unlocked(tid):
		return false
	return wallet >= get_talent_cost(tid)


func buy_talent(tid: String) -> bool:
	if not can_buy_talent(tid):
		return false
	var cost: int = get_talent_cost(tid)
	wallet -= cost
	talents[tid] = get_talent_lv(tid) + 1
	save_game()
	wallet_changed.emit(wallet)
	talents_changed.emit()
	return true


func add_funds(amount: int) -> void:
	wallet += maxi(0, amount)
	save_game()
	wallet_changed.emit(wallet)


func get_awakening_stage() -> int:
	var pts: int = get_total_talent_points()
	var has_cape: bool = get_talent_lv("mob_cape_fly") >= 1
	var has_laser: bool = get_talent_lv("pow_heatvision") >= 1
	if (has_cape and has_laser) or pts >= 30:
		return 4
	if pts >= 20 or get_talent_lv("def_steel") >= 1 or has_cape or has_laser:
		return 3
	if pts >= 11:
		return 2
	if pts >= 4:
		return 1
	return 0


func get_awakening_title() -> String:
	var st: int = get_awakening_stage()
	match st:
		0: return "凡人候选人"
		1: return "天选红帽演说家"
		2: return "黄金战靴特工"
		3: return "钢铁之躯半神"
		_: return "终极氪星超人 (SUPERMAN)"


# Derived stats
func get_max_hp() -> float:
	return 100.0 + float(get_talent_lv("def_suit")) * 45.0 + float(get_talent_lv("def_steel")) * 30.0


func get_hp_regen() -> float:
	return float(get_talent_lv("def_regen")) * 2.8


func get_shield_cooldown() -> float:
	var lv: int = get_talent_lv("def_shield")
	if lv <= 0:
		return 0.0
	return maxf(3.5, 14.0 - float(lv - 1) * 2.4)


func get_damage_reduction() -> float:
	return clampf(float(get_talent_lv("def_steel")) * 0.11, 0.0, 0.60)


func get_bullet_deflect_chance() -> float:
	var lv: int = get_talent_lv("def_steel")
	if get_awakening_stage() >= 4:
		return clampf(0.35 + float(lv) * 0.12, 0.35, 0.90)
	return clampf(float(lv) * 0.14, 0.0, 0.75)


func get_forward_speed() -> float:
	var base_spd: float = 11.8
	base_spd *= (1.0 + float(get_talent_lv("mob_shoes")) * 0.13)
	base_spd *= (1.0 + float(get_talent_lv("mob_cape_fly")) * 0.10)
	return base_spd


func get_strafe_speed() -> float:
	return 11.5 * (1.0 + float(get_talent_lv("mob_shoes")) * 0.11 + float(get_talent_lv("mob_cape_fly")) * 0.06)


func get_dodge_cooldown() -> float:
	return maxf(0.42, 1.35 - float(get_talent_lv("mob_headtilt")) * 0.17)


func get_dodge_iframes() -> float:
	return 0.34 + float(get_talent_lv("mob_headtilt")) * 0.06


func get_graze_radius() -> float:
	return 1.85 + float(get_talent_lv("mob_headtilt")) * 0.28 + float(get_talent_lv("eco_viral")) * 0.15


func get_max_jumps() -> int:
	return 1 + get_talent_lv("mob_airjump")


func can_fly_3d() -> bool:
	return get_talent_lv("mob_cape_fly") >= 1


func get_fly_max_height() -> float:
	var lv: int = get_talent_lv("mob_cape_fly")
	if lv <= 0:
		return 0.0
	return 16.0 + float(lv) * 2.8


func has_shockwave() -> bool:
	return get_talent_lv("pow_shockwave") >= 1


func get_shockwave_cooldown() -> float:
	return maxf(3.2, 8.5 - float(get_talent_lv("pow_shockwave")) * 1.0)


func get_shockwave_radius() -> float:
	return 9.0 + float(get_talent_lv("pow_shockwave")) * 2.6


func has_heat_vision() -> bool:
	return get_talent_lv("pow_heatvision") >= 1


func get_heat_vision_dps() -> float:
	var lv: int = get_talent_lv("pow_heatvision")
	if lv <= 0:
		return 0.0
	var melt_lv: int = get_talent_lv("pow_melt")
	return (65.0 + float(lv) * 38.0) * (1.0 + float(melt_lv) * 0.32)


func can_melt_missiles() -> bool:
	return get_talent_lv("pow_melt") >= 1


func has_overdrive() -> bool:
	return get_talent_lv("pow_overdrive") >= 1


func get_overdrive_duration() -> float:
	return 4.5 + float(get_talent_lv("pow_overdrive")) * 1.2


func get_overdrive_cooldown() -> float:
	return maxf(10.0, 22.0 - float(get_talent_lv("pow_overdrive")) * 2.2)


func get_magnet_radius() -> float:
	return 2.4 + float(get_talent_lv("eco_magnet")) * 3.0


func get_sponsor_dividend() -> int:
	var lv: int = get_talent_lv("eco_merch")
	if lv <= 0:
		return 0
	return lv * 45 + lv * lv * 18


# Paper-Airplane style Milestone Podiums & Mic Proximity Multiplier!
func get_podium_distance(stage_idx: int) -> float:
	var presets: Array[float] = [280.0, 720.0, 1400.0, 2300.0]
	if stage_idx < presets.size():
		return presets[stage_idx]
	return 2300.0 + float(stage_idx - 3) * 1100.0


func compute_mic_proximity_mult(dist_m: float) -> float:
	# Find current segment [prev_podium, next_podium]
	var prev_d: float = 0.0
	var stage_i: int = 0
	var next_d: float = get_podium_distance(0)
	while dist_m >= next_d:
		prev_d = next_d
		stage_i += 1
		next_d = get_podium_distance(stage_i)
	var progress: float = clampf((dist_m - prev_d) / maxf(1.0, next_d - prev_d), 0.0, 1.0)
	# Closer to the microphone = steep exponential surge in payout!
	var stage_base: float = pow(1.85, float(stage_i))
	var prox_curve: float = 1.0 + 2.6 * pow(progress, 1.45)
	var talent_boost: float = 1.0 + float(get_talent_lv("eco_mic")) * 0.38
	return stage_base * prox_curve * talent_boost


func get_coin_unit_value(dist_m: float) -> int:
	var mult: float = compute_mic_proximity_mult(dist_m)
	var merch_boost: float = 1.0 + float(get_talent_lv("eco_merch")) * 0.30
	return maxi(5, int(round(8.0 * mult * merch_boost)))


func save_game() -> void:
	var data: Dictionary = {
		"wallet": wallet,
		"best_distance": best_distance,
		"total_runs": total_runs,
		"auto_aim": auto_aim_heat_vision,
		"talents": talents,
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		wallet = int(d.get("wallet", 0))
		best_distance = float(d.get("best_distance", 0.0))
		total_runs = int(d.get("total_runs", 0))
		auto_aim_heat_vision = bool(d.get("auto_aim", true))
		if d.has("talents") and d["talents"] is Dictionary:
			var saved_t: Dictionary = d["talents"] as Dictionary
			for k: Variant in saved_t.keys():
				var ks: String = str(k)
				if talents.has(ks):
					talents[ks] = int(saved_t[k])


func reset_all_progress() -> void:
	wallet = 0
	best_distance = 0.0
	total_runs = 0
	for k: Variant in talents.keys():
		talents[str(k)] = 0
	save_game()
	wallet_changed.emit(wallet)
	talents_changed.emit()
