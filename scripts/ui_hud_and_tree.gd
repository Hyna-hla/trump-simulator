class_name GameUI
extends CanvasLayer

signal start_run_clicked()

var world: WorldDirector = null
var root_ctrl: Control = null
var ui_theme: Theme = null

# Screens
var title_screen: Control = null
var hud_screen: Control = null
var tree_screen: Control = null
var popups_layer: Control = null

# HUD widgets
var lbl_dist_main: Label = null
var lbl_best_dist: Label = null
var lbl_mic_mult: Label = null
var lbl_next_mic_info: Label = null
var bar_mic_prog: ProgressBar = null

var lbl_stage_badge: Label = null
var bar_hp: ProgressBar = null
var lbl_hp_val: Label = null
var lbl_shield_state: Label = null
var lbl_threat_tier: Label = null

var lbl_run_cash: Label = null
var lbl_wallet_hud: Label = null
var lbl_combo: Label = null
var minimap_ctrl: CityMinimap = null
var limo_banner_card: PanelContainer = null
var lbl_limo_bomb: Label = null
var bar_limo_hp: ProgressBar = null

var skill_slots: Array[Dictionary] = []
var lbl_milestone_banner: Label = null
var banner_timer: float = 0.0
var vignette_rect: ColorRect = null
var vignette_mat: ShaderMaterial = null
var edge_flash_alpha: float = 0.0
var edge_flash_color: Color = Color(1.0, 0.90, 0.45)
var prev_hp_seen: float = -1.0
var prev_combo_seen: int = 0

# Tree / Receipt widgets
var lbl_tree_header_title: Label = null
var lbl_wallet_tree: Label = null
var lbl_receipt_body: RichTextLabel = null
var bar_awakening: ProgressBar = null
var lbl_awakening_status: Label = null
var talent_cards: Dictionary = {}

# Floating 3D-to-2D popups
var active_popups: Array[Dictionary] = []


func _ready() -> void:
	_build_chinese_theme()
	_build_root_layout()
	GameData.wallet_changed.connect(_on_wallet_or_talents_changed)
	GameData.talents_changed.connect(_on_wallet_or_talents_changed)


func bind_world(w: WorldDirector) -> void:
	world = w
	if minimap_ctrl != null:
		minimap_ctrl.world = w
	world.floating_text_requested.connect(spawn_floating_text)
	world.milestone_reached.connect(_on_milestone_reached)
	world.run_ended.connect(_on_world_run_ended)
	show_title_screen()


func _build_chinese_theme() -> void:
	ui_theme = Theme.new()
	var sys_font: SystemFont = SystemFont.new()
	sys_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "SimHei", "PingFang SC", "Sans-Serif"])
	sys_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	ui_theme.default_font = sys_font
	ui_theme.default_font_size = 18


func _make_panel_style(bg: Color, border: Color, radius: int = 12, border_w: int = 2) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


func _make_bar_styles(bg: Color, fill: Color) -> Array[StyleBoxFlat]:
	var s_bg: StyleBoxFlat = StyleBoxFlat.new()
	s_bg.bg_color = bg
	s_bg.set_corner_radius_all(7)
	var s_fg: StyleBoxFlat = StyleBoxFlat.new()
	s_fg.bg_color = fill
	s_fg.set_corner_radius_all(7)
	return [s_bg, s_fg]


func _style_button(btn: Button, bg: Color, hover_bg: Color, border: Color, fsize: int = 18) -> void:
	btn.add_theme_font_size_override("font_size", fsize)
	btn.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.78))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.64))
	btn.add_theme_stylebox_override("normal", _make_panel_style(bg, border, 10, 2))
	btn.add_theme_stylebox_override("hover", _make_panel_style(hover_bg, Color(1.0, 0.88, 0.35), 10, 2))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(bg.darkened(0.18), Color(1.0, 0.92, 0.45), 10, 2))
	btn.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.14, 0.16, 0.20, 0.78), Color(0.28, 0.30, 0.36, 0.7), 10, 1))


func _build_root_layout() -> void:
	root_ctrl = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.theme = ui_theme
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	vignette_rect = ColorRect.new()
	vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vsh: Shader = Shader.new()
	vsh.code = """
shader_type canvas_item;
uniform vec4 flash_col : source_color = vec4(1.0, 0.2, 0.15, 0.0);
uniform float base_vig = 0.22;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float r2 = dot(d, d) * 2.4;
	float edge = smoothstep(0.32, 1.15, r2);
	vec3 col = mix(vec3(0.02, 0.04, 0.09), flash_col.rgb, flash_col.a);
	float a = clamp(edge * (base_vig + flash_col.a * 0.78), 0.0, 0.85);
	COLOR = vec4(col, a);
}
"""
	vignette_mat = ShaderMaterial.new()
	vignette_mat.shader = vsh
	vignette_rect.material = vignette_mat
	root_ctrl.add_child(vignette_rect)

	popups_layer = Control.new()
	popups_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	popups_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(popups_layer)

	_build_title_screen()
	_build_hud_screen()
	_build_tree_screen()


func _build_title_screen() -> void:
	title_screen = Control.new()
	title_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.add_child(title_screen)

	var card: PanelContainer = PanelContainer.new()
	card.position = Vector2(56.0, 64.0)
	card.custom_minimum_size = Vector2(650.0, 0.0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.16, 0.88), Color(0.96, 0.78, 0.22, 0.95), 16, 3))
	title_screen.add_child(card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var tag_lbl: Label = Label.new()
	tag_lbl.text = "🏙️ 3D 开放街区多路线突围 · 防弹林肯炸弹专车 · 超人进化"
	tag_lbl.add_theme_font_size_override("font_size", 16)
	tag_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
	vb.add_child(tag_lbl)

	var main_t: Label = Label.new()
	main_t.text = "川普模拟器：迈向超人之路"
	main_t.add_theme_font_size_override("font_size", 42)
	main_t.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	vb.add_child(main_t)

	var sub_t: Label = Label.new()
	sub_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_t.text = "白宫门口停着被安放定时炸弹的加长豪华林肯防弹专车！\n你可以选择按 [F] 不上车徒步穿行秘密小巷与樱花公园，也可以冒险踩油门飙车冲关并在爆炸前飞身跳车！躲避全城随机刷新的高楼狙击手与街头地雷陷阱，越靠近演讲台麦克风赚得越多，最终进化为飞越摩天楼的氪星超人！"
	sub_t.add_theme_font_size_override("font_size", 17)
	sub_t.add_theme_color_override("font_color", Color(0.84, 0.89, 0.96))
	vb.add_child(sub_t)

	var guide_panel: PanelContainer = PanelContainer.new()
	guide_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.14, 0.25, 0.85), Color(0.30, 0.45, 0.72, 0.7), 10, 1))
	vb.add_child(guide_panel)

	var g_lbl: Label = Label.new()
	g_lbl.text = "🎮 自由街区指南：\n• [WASD] 360° 全向驾驶林肯专车 / 徒步自由穿梭大街小巷（高楼可挡狙击线！）\n• [F / G] 随时弃车徒步 / 飞身跳车引爆敌群（也可开局直接下车走小巷）\n• [Shift / 右键] 经典“歪头闪避”（极限擦弹触发记者抓拍印钞！）\n• [Space] 跳过地刺激光网 ➔ 解锁红披风后直飞摩天大楼楼顶反杀狙击手！\n• [左键 / Q切换自动] 双目热视线  • [E] 咆哮清场震波  • [R] 太阳神金身"
	g_lbl.add_theme_font_size_override("font_size", 16)
	g_lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	guide_panel.add_child(g_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 16)
	vb.add_child(btn_row)

	var btn_play: Button = Button.new()
	btn_play.text = "🎤 从白宫出发！冲向麦克风"
	btn_play.custom_minimum_size = Vector2(320.0, 58.0)
	_style_button(btn_play, Color(0.78, 0.14, 0.14), Color(0.92, 0.22, 0.18), Color(1.0, 0.84, 0.26), 22)
	btn_play.pressed.connect(_on_play_pressed)
	btn_row.add_child(btn_play)

	var btn_tree: Button = Button.new()
	btn_tree.text = "🧬 天赋树与超人装备"
	btn_tree.custom_minimum_size = Vector2(240.0, 58.0)
	_style_button(btn_tree, Color(0.12, 0.24, 0.48), Color(0.18, 0.34, 0.65), Color(0.45, 0.72, 1.0), 20)
	btn_tree.pressed.connect(func() -> void:
		AudioMgr.play_sfx("ui_click", -5.0, 0.04)
		show_tree_screen(false)
	)
	btn_row.add_child(btn_tree)


func _build_hud_screen() -> void:
	hud_screen = Control.new()
	hud_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_screen.visible = false
	root_ctrl.add_child(hud_screen)

	# 1. Top-Center Distance & Microphone Proximity Bar
	var top_center: PanelContainer = PanelContainer.new()
	top_center.anchor_left = 0.5
	top_center.anchor_right = 0.5
	top_center.offset_left = -330.0
	top_center.offset_right = 330.0
	top_center.offset_top = 16.0
	top_center.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.09, 0.18, 0.86), Color(0.95, 0.78, 0.22, 0.90), 14, 2))
	hud_screen.add_child(top_center)

	var tc_vb: VBoxContainer = VBoxContainer.new()
	tc_vb.add_theme_constant_override("separation", 6)
	top_center.add_child(tc_vb)

	var tc_row1: HBoxContainer = HBoxContainer.new()
	tc_vb.add_child(tc_row1)

	lbl_dist_main = Label.new()
	lbl_dist_main.text = "🏛️ 推进距离: 0.0 m"
	lbl_dist_main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_dist_main.add_theme_font_size_override("font_size", 22)
	lbl_dist_main.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	tc_row1.add_child(lbl_dist_main)

	lbl_mic_mult = Label.new()
	lbl_mic_mult.text = "📈 麦克风收益倍率: x1.00"
	lbl_mic_mult.add_theme_font_size_override("font_size", 20)
	lbl_mic_mult.add_theme_color_override("font_color", Color(1.0, 0.86, 0.22))
	tc_row1.add_child(lbl_mic_mult)

	bar_mic_prog = ProgressBar.new()
	bar_mic_prog.show_percentage = false
	bar_mic_prog.custom_minimum_size = Vector2(0.0, 16.0)
	var m_styles: Array[StyleBoxFlat] = _make_bar_styles(Color(0.12, 0.16, 0.26), Color(0.98, 0.78, 0.16))
	bar_mic_prog.add_theme_stylebox_override("background", m_styles[0])
	bar_mic_prog.add_theme_stylebox_override("fill", m_styles[1])
	tc_vb.add_child(bar_mic_prog)

	var tc_row2: HBoxContainer = HBoxContainer.new()
	tc_vb.add_child(tc_row2)

	lbl_next_mic_info = Label.new()
	lbl_next_mic_info.text = "🎤 距离第 1 站演讲台麦克风还剩 280 m"
	lbl_next_mic_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_next_mic_info.add_theme_font_size_override("font_size", 15)
	lbl_next_mic_info.add_theme_color_override("font_color", Color(0.78, 0.88, 1.0))
	tc_row2.add_child(lbl_next_mic_info)

	lbl_best_dist = Label.new()
	lbl_best_dist.text = "🏆 最高纪录: 0.0 m"
	lbl_best_dist.add_theme_font_size_override("font_size", 15)
	lbl_best_dist.add_theme_color_override("font_color", Color(0.88, 0.84, 0.68))
	tc_row2.add_child(lbl_best_dist)

	# 2. Top-Left HP, Shield & Awakening Badge
	var top_left: PanelContainer = PanelContainer.new()
	top_left.position = Vector2(20.0, 16.0)
	top_left.custom_minimum_size = Vector2(355.0, 0.0)
	top_left.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.09, 0.18, 0.84), Color(0.32, 0.56, 0.92, 0.85), 14, 2))
	hud_screen.add_child(top_left)

	var tl_vb: VBoxContainer = VBoxContainer.new()
	tl_vb.add_theme_constant_override("separation", 6)
	top_left.add_child(tl_vb)

	lbl_stage_badge = Label.new()
	lbl_stage_badge.text = "🦸 形态：凡人候选人"
	lbl_stage_badge.add_theme_font_size_override("font_size", 18)
	lbl_stage_badge.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
	tl_vb.add_child(lbl_stage_badge)

	bar_hp = ProgressBar.new()
	bar_hp.show_percentage = false
	bar_hp.custom_minimum_size = Vector2(0.0, 20.0)
	var hp_styles: Array[StyleBoxFlat] = _make_bar_styles(Color(0.20, 0.08, 0.10), Color(0.90, 0.18, 0.22))
	bar_hp.add_theme_stylebox_override("background", hp_styles[0])
	bar_hp.add_theme_stylebox_override("fill", hp_styles[1])
	tl_vb.add_child(bar_hp)

	lbl_hp_val = Label.new()
	lbl_hp_val.text = "❤️ 生命值: 100 / 100"
	lbl_hp_val.add_theme_font_size_override("font_size", 15)
	tl_vb.add_child(lbl_hp_val)

	lbl_shield_state = Label.new()
	lbl_shield_state.text = "🛡️ 特勤护盾: 未解锁"
	lbl_shield_state.add_theme_font_size_override("font_size", 15)
	lbl_shield_state.add_theme_color_override("font_color", Color(0.38, 0.90, 1.0))
	tl_vb.add_child(lbl_shield_state)

	lbl_threat_tier = Label.new()
	lbl_threat_tier.text = "⚠️ 暗杀火力: Lv.1 特工冷枪"
	lbl_threat_tier.add_theme_font_size_override("font_size", 14)
	lbl_threat_tier.add_theme_color_override("font_color", Color(1.0, 0.56, 0.42))
	tl_vb.add_child(lbl_threat_tier)

	# 3. Top-Right Cash & Viral Hype Combo
	var top_right: PanelContainer = PanelContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -345.0
	top_right.offset_right = -20.0
	top_right.offset_top = 16.0
	top_right.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.09, 0.18, 0.84), Color(0.28, 0.85, 0.48, 0.85), 14, 2))
	hud_screen.add_child(top_right)

	var tr_vb: VBoxContainer = VBoxContainer.new()
	tr_vb.add_theme_constant_override("separation", 6)
	top_right.add_child(tr_vb)

	lbl_run_cash = Label.new()
	lbl_run_cash.text = "💰 本局收益: +$0"
	lbl_run_cash.add_theme_font_size_override("font_size", 24)
	lbl_run_cash.add_theme_color_override("font_color", Color(0.38, 1.0, 0.52))
	tr_vb.add_child(lbl_run_cash)

	lbl_wallet_hud = Label.new()
	lbl_wallet_hud.text = "🏦 账户储备: $0"
	lbl_wallet_hud.add_theme_font_size_override("font_size", 16)
	lbl_wallet_hud.add_theme_color_override("font_color", Color(0.92, 0.92, 0.82))
	tr_vb.add_child(lbl_wallet_hud)

	lbl_combo = Label.new()
	lbl_combo.text = "📸 歪头擦弹连击: 待触发"
	lbl_combo.add_theme_font_size_override("font_size", 17)
	lbl_combo.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	tr_vb.add_child(lbl_combo)

	# 3b. Open City District Radar Minimap (Top-Right under Cash Card!)
	var map_box: PanelContainer = PanelContainer.new()
	map_box.anchor_left = 1.0
	map_box.anchor_right = 1.0
	map_box.offset_left = -236.0
	map_box.offset_right = -20.0
	map_box.offset_top = 148.0
	map_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.07, 0.15, 0.88), Color(0.40, 0.65, 0.96, 0.85), 12, 2))
	hud_screen.add_child(map_box)

	var map_vb: VBoxContainer = VBoxContainer.new()
	map_vb.add_theme_constant_override("separation", 4)
	map_box.add_child(map_vb)

	var map_lbl: Label = Label.new()
	map_lbl.text = "🗺️ 街区雷达 (黄点=麦克风 红点=狙击)"
	map_lbl.add_theme_font_size_override("font_size", 12)
	map_lbl.add_theme_color_override("font_color", Color(0.82, 0.90, 1.0))
	map_vb.add_child(map_lbl)

	minimap_ctrl = CityMinimap.new()
	minimap_ctrl.custom_minimum_size = Vector2(188.0, 188.0)
	map_vb.add_child(minimap_ctrl)

	# 3c. Presidential Stretch Lincoln Limo Bomb Warning HUD Card!
	limo_banner_card = PanelContainer.new()
	limo_banner_card.anchor_left = 0.5
	limo_banner_card.anchor_right = 0.5
	limo_banner_card.anchor_top = 1.0
	limo_banner_card.anchor_bottom = 1.0
	limo_banner_card.offset_left = -410.0
	limo_banner_card.offset_right = 410.0
	limo_banner_card.offset_top = -176.0
	limo_banner_card.offset_bottom = -96.0
	limo_banner_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.04, 0.06, 0.92), Color(1.0, 0.32, 0.22, 0.95), 12, 2))
	hud_screen.add_child(limo_banner_card)

	var limo_hb: HBoxContainer = HBoxContainer.new()
	limo_hb.add_theme_constant_override("separation", 14)
	limo_banner_card.add_child(limo_hb)

	var limo_vb: VBoxContainer = VBoxContainer.new()
	limo_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	limo_vb.add_theme_constant_override("separation", 5)
	limo_hb.add_child(limo_vb)

	lbl_limo_bomb = Label.new()
	lbl_limo_bomb.text = "🚘 加长林肯防弹专车 · 💣 底盘炸弹倒计时 14.5s！"
	lbl_limo_bomb.add_theme_font_size_override("font_size", 17)
	lbl_limo_bomb.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
	limo_vb.add_child(lbl_limo_bomb)

	bar_limo_hp = ProgressBar.new()
	bar_limo_hp.show_percentage = false
	bar_limo_hp.custom_minimum_size = Vector2(0.0, 12.0)
	var l_styles: Array[StyleBoxFlat] = _make_bar_styles(Color(0.15, 0.08, 0.08), Color(0.95, 0.72, 0.18))
	bar_limo_hp.add_theme_stylebox_override("background", l_styles[0])
	bar_limo_hp.add_theme_stylebox_override("fill", l_styles[1])
	limo_vb.add_child(bar_limo_hp)

	var btn_bail: Button = Button.new()
	btn_bail.text = "🚪 [F] 立即弃车徒步"
	btn_bail.custom_minimum_size = Vector2(185.0, 48.0)
	_style_button(btn_bail, Color(0.85, 0.20, 0.12), Color(1.0, 0.32, 0.18), Color(1.0, 0.88, 0.32), 16)
	btn_bail.pressed.connect(func() -> void:
		if world != null:
			world.call("_on_player_toggle_limo")
	)
	limo_hb.add_child(btn_bail)

	# 4. Center Milestone Celebration Banner
	lbl_milestone_banner = Label.new()
	lbl_milestone_banner.anchor_left = 0.5
	lbl_milestone_banner.anchor_right = 0.5
	lbl_milestone_banner.offset_left = -480.0
	lbl_milestone_banner.offset_right = 480.0
	lbl_milestone_banner.offset_top = 152.0
	lbl_milestone_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_milestone_banner.add_theme_font_size_override("font_size", 30)
	lbl_milestone_banner.add_theme_color_override("font_color", Color(1.0, 0.92, 0.24))
	lbl_milestone_banner.add_theme_color_override("font_outline_color", Color(0.03, 0.05, 0.12, 0.98))
	lbl_milestone_banner.add_theme_constant_override("outline_size", 9)
	lbl_milestone_banner.visible = false
	hud_screen.add_child(lbl_milestone_banner)

	# 5. Bottom Ability Bar
	var bot_bar: HBoxContainer = HBoxContainer.new()
	bot_bar.anchor_left = 0.5
	bot_bar.anchor_right = 0.5
	bot_bar.anchor_top = 1.0
	bot_bar.anchor_bottom = 1.0
	bot_bar.offset_left = -520.0
	bot_bar.offset_right = 520.0
	bot_bar.offset_top = -86.0
	bot_bar.offset_bottom = -18.0
	bot_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_bar.add_theme_constant_override("separation", 12)
	hud_screen.add_child(bot_bar)

	var defs: Array[Dictionary] = [
		{"key": "F / G", "title": "上下林肯专车"},
		{"key": "Shift/右键", "title": "歪头闪避"},
		{"key": "Space", "title": "跳跃 / 飞行"},
		{"key": "左键 / Q", "title": "双目热视线"},
		{"key": "E / R", "title": "震波 & 金身"},
	]
	for d: Dictionary in defs:
		var pc: PanelContainer = PanelContainer.new()
		pc.custom_minimum_size = Vector2(194.0, 64.0)
		pc.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.10, 0.20, 0.86), Color(0.42, 0.58, 0.85, 0.85), 10, 2))
		bot_bar.add_child(pc)

		var svb: VBoxContainer = VBoxContainer.new()
		svb.add_theme_constant_override("separation", 3)
		pc.add_child(svb)

		var tl: Label = Label.new()
		tl.text = "[%s] %s" % [str(d["key"]), str(d["title"])]
		tl.add_theme_font_size_override("font_size", 15)
		tl.add_theme_color_override("font_color", Color(0.96, 0.96, 1.0))
		svb.add_child(tl)

		var sl: Label = Label.new()
		sl.text = "就绪"
		sl.add_theme_font_size_override("font_size", 14)
		sl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.58))
		svb.add_child(sl)

		skill_slots.append({"panel": pc, "title_lbl": tl, "state_lbl": sl})


func _build_tree_screen() -> void:
	tree_screen = Control.new()
	tree_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	tree_screen.visible = false
	root_ctrl.add_child(tree_screen)

	# Slight dim backdrop leaving upper-left 3D character showcase visible or framed cleanly
	var outer_margin: MarginContainer = MarginContainer.new()
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 28)
	outer_margin.add_theme_constant_override("margin_right", 28)
	outer_margin.add_theme_constant_override("margin_top", 22)
	outer_margin.add_theme_constant_override("margin_bottom", 22)
	tree_screen.add_child(outer_margin)

	var main_hb: HBoxContainer = HBoxContainer.new()
	main_hb.add_theme_constant_override("separation", 14)
	outer_margin.add_child(main_hb)

	# Left Column: Run Receipt + Awakening Progress + Start Next Run Button
	var left_card: PanelContainer = PanelContainer.new()
	left_card.custom_minimum_size = Vector2(370.0, 0.0)
	left_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.16, 0.90), Color(0.96, 0.78, 0.24, 0.95), 16, 2))
	main_hb.add_child(left_card)

	var l_vb: VBoxContainer = VBoxContainer.new()
	l_vb.add_theme_constant_override("separation", 10)
	left_card.add_child(l_vb)

	lbl_tree_header_title = Label.new()
	lbl_tree_header_title.text = "🛡️ 特勤护送退场 · 结算与进化"
	lbl_tree_header_title.add_theme_font_size_override("font_size", 25)
	lbl_tree_header_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.32))
	l_vb.add_child(lbl_tree_header_title)

	lbl_wallet_tree = Label.new()
	lbl_wallet_tree.text = "🏦 当前可用竞选超人基金: $0"
	lbl_wallet_tree.add_theme_font_size_override("font_size", 21)
	lbl_wallet_tree.add_theme_color_override("font_color", Color(0.38, 1.0, 0.55))
	l_vb.add_child(lbl_wallet_tree)

	var rec_panel: PanelContainer = PanelContainer.new()
	rec_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rec_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.12, 0.22, 0.85), Color(0.26, 0.40, 0.65, 0.75), 10, 1))
	l_vb.add_child(rec_panel)

	lbl_receipt_body = RichTextLabel.new()
	lbl_receipt_body.bbcode_enabled = true
	lbl_receipt_body.fit_content = false
	lbl_receipt_body.scroll_active = false
	lbl_receipt_body.add_theme_font_size_override("normal_font_size", 16)
	rec_panel.add_child(lbl_receipt_body)

	# Superman Awakening Progress Box
	var awk_box: PanelContainer = PanelContainer.new()
	awk_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.09, 0.22, 0.90), Color(0.85, 0.55, 1.0, 0.85), 10, 2))
	l_vb.add_child(awk_box)

	var awk_vb: VBoxContainer = VBoxContainer.new()
	awk_vb.add_theme_constant_override("separation", 6)
	awk_box.add_child(awk_vb)

	lbl_awakening_status = Label.new()
	lbl_awakening_status.text = "🦸 当前进化阶位：凡人候选人 (0 / 30)"
	lbl_awakening_status.add_theme_font_size_override("font_size", 16)
	lbl_awakening_status.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	awk_vb.add_child(lbl_awakening_status)

	bar_awakening = ProgressBar.new()
	bar_awakening.max_value = 30.0
	bar_awakening.show_percentage = false
	bar_awakening.custom_minimum_size = Vector2(0.0, 16.0)
	var a_styles: Array[StyleBoxFlat] = _make_bar_styles(Color(0.18, 0.12, 0.28), Color(0.95, 0.35, 0.25))
	bar_awakening.add_theme_stylebox_override("background", a_styles[0])
	bar_awakening.add_theme_stylebox_override("fill", a_styles[1])
	awk_vb.add_child(bar_awakening)

	var btn_relaunch: Button = Button.new()
	btn_relaunch.text = "🚀 再次出发！冲向更远麦克风"
	btn_relaunch.custom_minimum_size = Vector2(0.0, 58.0)
	_style_button(btn_relaunch, Color(0.80, 0.14, 0.14), Color(0.95, 0.24, 0.18), Color(1.0, 0.86, 0.28), 22)
	btn_relaunch.pressed.connect(_on_play_pressed)
	l_vb.add_child(btn_relaunch)

	var bottom_row: HBoxContainer = HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 10)
	l_vb.add_child(bottom_row)

	var btn_back: Button = Button.new()
	btn_back.text = "🏛️ 返回白宫全景"
	btn_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_back, Color(0.14, 0.22, 0.38), Color(0.20, 0.32, 0.54), Color(0.45, 0.65, 0.95), 16)
	btn_back.pressed.connect(func() -> void:
		AudioMgr.play_sfx("ui_click", -5.0, 0.04)
		show_title_screen()
	)
	bottom_row.add_child(btn_back)

	var btn_reset: Button = Button.new()
	btn_reset.text = "重置存档"
	_style_button(btn_reset, Color(0.24, 0.12, 0.14), Color(0.42, 0.16, 0.18), Color(0.65, 0.30, 0.32), 15)
	btn_reset.pressed.connect(func() -> void:
		AudioMgr.play_sfx("ui_click", -5.0, 0.04)
		GameData.reset_all_progress()
		refresh_tree_ui()
	)
	bottom_row.add_child(btn_reset)

	# Middle Open 3D Character Live Showcase Window (lets player see 3D Trump evolve in real time!)
	var mid_showcase: Control = Control.new()
	mid_showcase.custom_minimum_size = Vector2(235.0, 0.0)
	mid_showcase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_hb.add_child(mid_showcase)

	var mid_tag: PanelContainer = PanelContainer.new()
	mid_tag.anchor_left = 0.0
	mid_tag.anchor_right = 1.0
	mid_tag.anchor_top = 1.0
	mid_tag.anchor_bottom = 1.0
	mid_tag.offset_top = -54.0
	mid_tag.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.09, 0.18, 0.85), Color(1.0, 0.84, 0.28, 0.90), 10, 2))
	mid_showcase.add_child(mid_tag)

	var mid_lbl: Label = Label.new()
	mid_lbl.text = "👀 实时 3D 进化预览"
	mid_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid_lbl.add_theme_font_size_override("font_size", 16)
	mid_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34))
	mid_tag.add_child(mid_lbl)

	# Right Column: 4-Branch Talent Tree Grid!
	var right_card: PanelContainer = PanelContainer.new()
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.16, 0.90), Color(0.38, 0.62, 0.95, 0.90), 16, 2))
	main_hb.add_child(right_card)

	var r_vb: VBoxContainer = VBoxContainer.new()
	r_vb.add_theme_constant_override("separation", 10)
	right_card.add_child(r_vb)

	var tree_top_lbl: Label = Label.new()
	tree_top_lbl.text = "🧬 超人进化四系天赋树（解锁装备与神力后左侧 3D 川普外观实时进化！）"
	tree_top_lbl.add_theme_font_size_override("font_size", 21)
	tree_top_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	r_vb.add_child(tree_top_lbl)

	var cols_hb: HBoxContainer = HBoxContainer.new()
	cols_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols_hb.add_theme_constant_override("separation", 12)
	r_vb.add_child(cols_hb)

	var branch_titles: Array[String] = [
		"🛡️ 钢铁躯体 (生存)",
		"🦅 机动飞行 (披风)",
		"☀️ 氪星神力 (激光)",
		"💵 商业帝国 (暴富)",
	]
	var branch_colors: Array[Color] = [
		Color(0.32, 0.72, 1.0),
		Color(1.0, 0.78, 0.25),
		Color(1.0, 0.38, 0.28),
		Color(0.35, 0.95, 0.55),
	]

	var branch_boxes: Array[VBoxContainer] = []
	for b_i in range(4):
		var b_vb: VBoxContainer = VBoxContainer.new()
		b_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b_vb.add_theme_constant_override("separation", 8)
		cols_hb.add_child(b_vb)

		var bh_lbl: Label = Label.new()
		bh_lbl.text = branch_titles[b_i]
		bh_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bh_lbl.add_theme_font_size_override("font_size", 18)
		bh_lbl.add_theme_color_override("font_color", branch_colors[b_i])
		b_vb.add_child(bh_lbl)
		branch_boxes.append(b_vb)

	for def_item: Dictionary in GameData.TALENT_DEFS:
		var tid: String = str(def_item["id"])
		var b_idx: int = int(def_item["branch"])
		var b_col: Color = branch_colors[b_idx]

		var t_card: PanelContainer = PanelContainer.new()
		t_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		t_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.13, 0.24, 0.92), b_col.darkened(0.35), 10, 2))
		branch_boxes[b_idx].add_child(t_card)

		var tvb: VBoxContainer = VBoxContainer.new()
		tvb.add_theme_constant_override("separation", 4)
		t_card.add_child(tvb)

		var name_row: HBoxContainer = HBoxContainer.new()
		tvb.add_child(name_row)

		var n_lbl: Label = Label.new()
		n_lbl.text = str(def_item["name"])
		n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n_lbl.add_theme_font_size_override("font_size", 16)
		n_lbl.add_theme_color_override("font_color", Color(1.0, 0.97, 0.90))
		name_row.add_child(n_lbl)

		var lv_lbl: Label = Label.new()
		lv_lbl.text = "0/%d" % int(def_item["max_lv"])
		lv_lbl.add_theme_font_size_override("font_size", 15)
		lv_lbl.add_theme_color_override("font_color", b_col)
		name_row.add_child(lv_lbl)

		var d_lbl: Label = Label.new()
		d_lbl.text = str(def_item["desc"])
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		d_lbl.add_theme_font_size_override("font_size", 13)
		d_lbl.add_theme_color_override("font_color", Color(0.78, 0.84, 0.94))
		tvb.add_child(d_lbl)

		var buy_btn: Button = Button.new()
		buy_btn.custom_minimum_size = Vector2(0.0, 36.0)
		_style_button(buy_btn, b_col.darkened(0.55), b_col.darkened(0.35), b_col, 15)
		var captured_id: String = tid
		buy_btn.pressed.connect(func() -> void:
			if GameData.buy_talent(captured_id):
				AudioMgr.play_sfx("ui_upgrade", -3.0, 0.05)
				refresh_tree_ui()
		)
		tvb.add_child(buy_btn)

		talent_cards[tid] = {
			"card": t_card,
			"lv_lbl": lv_lbl,
			"btn": buy_btn,
			"color": b_col,
		}


func show_title_screen() -> void:
	if world != null:
		world.state = WorldDirector.RunState.TITLE
	title_screen.visible = true
	hud_screen.visible = false
	tree_screen.visible = false
	_clear_popups()


func show_tree_screen(after_death: bool) -> void:
	if world != null:
		world.state = WorldDirector.RunState.UPGRADE_TREE
	title_screen.visible = false
	hud_screen.visible = false
	tree_screen.visible = true
	lbl_tree_header_title.text = "🛡️ 本局护送退场 · 搞钱账单与进化" if after_death else "🧬 超人基因实验室 · 天赋加点"
	refresh_tree_ui()


func _on_play_pressed() -> void:
	AudioMgr.play_sfx("ui_click", -4.0, 0.04)
	title_screen.visible = false
	tree_screen.visible = false
	hud_screen.visible = true
	_clear_popups()
	start_run_clicked.emit()


func _on_world_run_ended() -> void:
	show_tree_screen(true)


func _on_wallet_or_talents_changed(_arg: Variant = null) -> void:
	if tree_screen.visible:
		refresh_tree_ui()


func refresh_tree_ui() -> void:
	lbl_wallet_tree.text = "🏦 可用竞选超人基金: $%d" % GameData.wallet

	var r: Dictionary = GameData.last_receipt
	var d_m: float = float(r.get("distance_m", 0.0))
	if GameData.total_runs == 0 and d_m <= 0.01:
		lbl_receipt_body.text = "[color=#ffd966][b]📌 致富与超人进化秘籍：[/b][/color]\n\n• 类似《纸飞机》，每次向黄金麦克风冲刺越远，单米奖金和金币面额越高！\n• 抵达 [color=#ffe57f]280m / 720m / 1400m / 2300m+[/color] 演讲台将触发巨额演讲大奖！\n• 看到红外激光变亮瞬间按 [color=#7fd8ff][Shift][/color] 歪头擦弹，抓拍名场面上热搜狂赚打赏！\n• 点出 [color=#ff8a75]红披风立体飞行[/color] 与 [color=#ff8a75]双目热视线[/color] 即可蜕变为真正的超人！"
	else:
		lbl_receipt_body.text = (
			"[color=#ffd966][b]📊 最近一局搞钱明细（最高纪录 %.1f m）：[/b][/color]\n" % GameData.best_distance
			+ "• 推进总距离：[b]%.1f m[/b]（抵达演讲台 %d 座）\n" % [d_m, int(r.get("mics_reached", 0))]
			+ "• 🛣️ 距离推进与临近麦克风奖：[color=#7dff9b]+$%d[/color]\n" % int(r.get("dist_cash", 0))
			+ "• 🎤 黄金麦克风站台演讲大奖：[color=#ffe066]+$%d[/color]\n" % int(r.get("mic_jackpot", 0))
			+ "• 🪙 沿途金币与高空捐款箱：[color=#7dff9b]+$%d[/color]\n" % int(r.get("pickup_cash", 0))
			+ "• 📸 歪头擦弹名场面热搜费：[color=#ffd166]+$%d[/color]\n" % int(r.get("graze_cash", 0))
			+ "• 💥 击毁敌军火力赏金：[color=#ff9f66]+$%d[/color]\n" % int(r.get("bounty_cash", 0))
			+ "• 🧢 商业帝国保底分红：[color=#8ce9ff]+$%d[/color]\n" % int(r.get("sponsor_cash", 0))
			+ "────────────────────────\n"
			+ "[b]💰 本局合计入账：[color=#5cff85]+$%d[/color][/b]" % int(r.get("total_cash", 0))
		)

	var pts: int = GameData.get_total_talent_points()
	bar_awakening.value = minf(30.0, float(pts))
	lbl_awakening_status.text = "🦸 形态：%s（已投入 %d 点天赋）" % [GameData.get_awakening_title(), pts]

	for def_item: Dictionary in GameData.TALENT_DEFS:
		var tid: String = str(def_item["id"])
		var ui_entry: Dictionary = talent_cards[tid] as Dictionary
		var lv: int = GameData.get_talent_lv(tid)
		var max_lv: int = int(def_item["max_lv"])
		var lv_lbl: Label = ui_entry["lv_lbl"] as Label
		var btn: Button = ui_entry["btn"] as Button
		var card: PanelContainer = ui_entry["card"] as PanelContainer
		var b_col: Color = ui_entry["color"] as Color

		lv_lbl.text = "Lv.%d/%d" % [lv, max_lv]
		var unlocked: bool = GameData.is_talent_unlocked(tid)
		var cost: int = GameData.get_talent_cost(tid)

		if lv >= max_lv:
			btn.text = "★ 已满级 MAX"
			btn.disabled = true
			card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.18, 0.30, 0.96), Color(1.0, 0.85, 0.28), 10, 2))
		elif not unlocked:
			var req_def: Dictionary = GameData.get_talent_def(str(def_item["req"]))
			btn.text = "🔒 需先点亮「%s」" % str(req_def.get("name", "前置"))
			btn.disabled = true
			card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.14, 0.85), Color(0.22, 0.26, 0.34), 10, 1))
		else:
			btn.text = "升级  $%d" % cost
			btn.disabled = GameData.wallet < cost
			var border_c: Color = b_col if GameData.wallet >= cost else b_col.darkened(0.45)
			card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.14, 0.26, 0.94), border_c, 10, 2))


func _process(dt: float) -> void:
	_step_popups(dt)
	if edge_flash_alpha > 0.0:
		edge_flash_alpha = maxf(0.0, edge_flash_alpha - dt * 2.8)
		if vignette_mat != null:
			vignette_mat.set_shader_parameter("flash_col", Color(edge_flash_color.r, edge_flash_color.g, edge_flash_color.b, edge_flash_alpha))

	if tree_screen.visible and Input.is_key_pressed(KEY_ENTER):
		_on_play_pressed()
		return

	if not hud_screen.visible or world == null or world.player == null:
		return

	var p: PlayerTrump = world.player
	if prev_hp_seen > 0.0 and p.hp < prev_hp_seen - 0.5:
		edge_flash_color = Color(1.0, 0.12, 0.12)
		edge_flash_alpha = 0.85
	prev_hp_seen = p.hp

	if world.hype_combo > prev_combo_seen and world.hype_combo > 0:
		edge_flash_color = Color(1.0, 0.92, 0.45)
		edge_flash_alpha = 0.55
	prev_combo_seen = world.hype_combo

	var d_m: float = world.current_dist
	var mult: float = world.get_live_mic_multiplier()
	var rem_m: float = world.get_remaining_meters_to_mic()
	var seg_prog: float = clampf(1.0 - rem_m / maxf(1.0, world.stage_total_span), 0.0, 1.0) * 100.0

	lbl_dist_main.text = "🏙️ 街区累计推进: %.1f m" % d_m
	lbl_mic_mult.text = "📈 临近麦克风倍率: x%.2f" % mult
	bar_mic_prog.value = seg_prog
	lbl_next_mic_info.text = "🎤 距第 %d 场演讲台麦克风直线 %.0f m（可走大道/穿小巷/飞楼顶）" % [world.next_podium_stage + 1, rem_m]
	lbl_best_dist.text = "🏆 最高纪录: %.1f m" % maxf(GameData.best_distance, d_m)

	if limo_banner_card != null:
		if p.in_limo and world.limo_alive:
			limo_banner_card.visible = true
			bar_limo_hp.max_value = world.limo_max_hp
			bar_limo_hp.value = world.limo_hp
			if not world.limo_bomb_armed:
				lbl_limo_bomb.text = "🚘 加长林肯专车底盘发现炸弹！按 [F] 可不上车徒步，或按 [WASD] 强行飙车冲街 (%.1fs)" % world.limo_bomb_timer
			else:
				lbl_limo_bomb.text = "💣 专车底盘炸弹倒计时 %.1fs！(防弹装甲 %d/%d) 快在爆炸前按 [F/Space] 飞身跳车！" % [maxf(0.0, world.limo_bomb_timer), int(world.limo_hp), int(world.limo_max_hp)]
		else:
			limo_banner_card.visible = false

	lbl_stage_badge.text = "🦸 形态：%s" % GameData.get_awakening_title()
	bar_hp.max_value = p.max_hp
	bar_hp.value = p.hp
	lbl_hp_val.text = "❤️ 生命值: %d / %d" % [int(ceil(p.hp)), int(round(p.max_hp))]

	var sh_cd: float = GameData.get_shield_cooldown()
	if sh_cd <= 0.0:
		lbl_shield_state.text = "🛡️ 特勤护盾: 天赋未解锁"
	elif p.shield_ready:
		lbl_shield_state.text = "🛡️ 特勤护盾: 已充能就绪!"
	else:
		lbl_shield_state.text = "🛡️ 特勤护盾: 充能中 (%.1fs)" % maxf(0.0, sh_cd - p.shield_timer)

	if world.next_podium_stage == 0:
		lbl_threat_tier.text = "⚠️ 街区警戒: ★ 高楼狙击 + 路面陷阱"
	elif world.next_podium_stage == 1:
		lbl_threat_tier.text = "⚠️ 街区警戒: ★★ 武装直升机 + 泰坦机甲"
	else:
		lbl_threat_tier.text = "⚠️ 街区警戒: ★★★★★ 轨道激光 + 外星舰队入侵!"

	var live_cash: int = world.run_dist_cash + world.run_mic_cash + world.run_pickup_cash + world.run_graze_cash + world.run_bounty_cash
	lbl_run_cash.text = "💰 本局收益: +$%d" % live_cash
	lbl_wallet_hud.text = "🏦 金库储备: $%d" % GameData.wallet
	if world.hype_combo > 0:
		lbl_combo.text = "📸 热搜名场面连击: 🔥 x%d (%.1fs)" % [world.hype_combo, world.hype_timer]
	else:
		lbl_combo.text = "📸 歪头擦弹可触发记者抓拍印钞!"

	# Update 5 bottom skill slots
	_update_slot(0, world.limo_alive, 0.0, "驾驶中(按F跳车)" if p.in_limo else "徒步中")
	_update_slot(1, true, p.dodge_cd_left, "歪头就绪!")
	_update_slot(2, true, 0.0, "红披风飞越摩天楼!" if GameData.can_fly_3d() else ("%d段跳就绪" % GameData.get_max_jumps()))
	_update_slot(3, GameData.has_heat_vision(), 0.0, ("自动锁定开启" if GameData.auto_aim_heat_vision else "按住左键发射"))
	if p.overdrive_left > 0.0:
		_update_slot(4, true, 0.0, "⚡ 金身爆发 %.1fs" % p.overdrive_left)
	else:
		_update_slot(4, GameData.has_shockwave() or GameData.has_overdrive(), minf(p.shockwave_cd_left, p.overdrive_cd_left), "技能就绪!")

	if banner_timer > 0.0:
		banner_timer -= dt
		if banner_timer <= 0.0:
			lbl_milestone_banner.visible = false


func _update_slot(idx: int, unlocked: bool, cd: float, ready_txt: String) -> void:
	if idx >= skill_slots.size():
		return
	var sl: Label = skill_slots[idx]["state_lbl"] as Label
	if not unlocked:
		sl.text = "🔒 待天赋解锁"
		sl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.66))
	elif cd > 0.02:
		sl.text = "冷却 %.1fs" % cd
		sl.add_theme_color_override("font_color", Color(1.0, 0.65, 0.30))
	else:
		sl.text = ready_txt
		sl.add_theme_color_override("font_color", Color(0.42, 1.0, 0.58))


func _on_milestone_reached(stage_num: int, bonus_cash: int, next_dist: float) -> void:
	lbl_milestone_banner.text = "🎉 抵达第 %d 站黄金演讲台！演讲狂赚 +$%d！下一站 %.0fm！" % [stage_num, bonus_cash, next_dist]
	lbl_milestone_banner.visible = true
	banner_timer = 3.6


func spawn_floating_text(world_pos: Vector3, text: String, col: Color, big: bool) -> void:
	if world == null or world.camera == null:
		return
	if world.camera.is_position_behind(world_pos):
		return
	var screen_pt: Vector2 = world.camera.unproject_position(world_pos)
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 24 if big else 18)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.95))
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.position = screen_pt - Vector2(90.0, 16.0)
	popups_layer.add_child(lbl)
	active_popups.append({
		"lbl": lbl,
		"t": 0.0,
		"dur": 1.15 if big else 0.85,
	})


func _step_popups(dt: float) -> void:
	for i in range(active_popups.size() - 1, -1, -1):
		var item: Dictionary = active_popups[i]
		var lbl: Label = item["lbl"] as Label
		if not is_instance_valid(lbl):
			active_popups.remove_at(i)
			continue
		var t: float = float(item["t"]) + dt
		var dur: float = float(item["dur"])
		if t >= dur:
			lbl.queue_free()
			active_popups.remove_at(i)
			continue
		item["t"] = t
		lbl.position.y -= 42.0 * dt
		lbl.modulate.a = clampf(1.0 - (t / dur) * (t / dur), 0.0, 1.0)


func _clear_popups() -> void:
	for item: Dictionary in active_popups:
		var lbl: Label = item["lbl"] as Label
		if is_instance_valid(lbl):
			lbl.queue_free()
	active_popups.clear()
	if lbl_milestone_banner != null:
		lbl_milestone_banner.visible = false
