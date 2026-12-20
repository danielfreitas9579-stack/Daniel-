## HUD: vida, chakra, XP, nível, moedas, minimapa, objetivo da missão, avisos,
## barra do chefe, faixa de evolução e a cena de ataque (barras de cinema + título).
class_name Hud
extends Control

var hp_bar: ProgressBar
var ck_bar: ProgressBar
var xp_bar: ProgressBar
var hp_lbl: Label
var ck_lbl: Label
var lv_lbl: Label
var coin_lbl: Label
var pts_badge: Label
var obj_title: Label
var obj_text: Label
var obj_panel: PanelContainer
var toasts: VBoxContainer
var boss_box: VBoxContainer
var boss_bar: ProgressBar
var boss_lbl: Label
var banner: VBoxContainer
var banner_big: Label
var banner_small: Label
var hint_lbl: Label
var minimap: Minimap
var cine_top: ColorRect
var cine_bot: ColorRect
var cine_title: Label
var cine_sub: Label
var cine_flash: ColorRect
var _hp_shown := 1.0
var _banner_tw: Tween

signal pause_pressed
signal menu_pressed

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	_build_status()
	_build_right()
	_build_center()
	_build_cinematic()
	Events.stats_changed.connect(_refresh)
	Events.vitals_changed.connect(_refresh_vitals)
	Events.toast.connect(toast)
	Events.level_up.connect(_on_level_up)
	Events.objective_changed.connect(_refresh_objective)
	Events.quests_changed.connect(_refresh_objective)
	Events.boss_bar.connect(_on_boss_bar)
	Events.area_discovered.connect(func(n): show_banner(n, "Nova região descoberta", UiKit.CYAN))
	Events.interact_hint.connect(_on_hint)
	Events.attack_cinematic.connect(_on_attack_cinematic)
	# técnicas comuns: linhas de velocidade rápidas e suaves
	Events.skill_used.connect(func(id): if id != "pulso_celeste" and id != "ceu_partido": speed_burst(Color(0.5, 0.85, 1.0), 0.4, 0.45))
	_refresh()
	_refresh_objective()

func _on_hint(t: String) -> void:
	hint_lbl.text = ("[E]  " + t) if t != "" else ""
	hint_lbl.visible = t != "" and not _is_touch()

func _is_touch() -> bool:
	return DisplayServer.is_touchscreen_available()

# ------------------------------------------------------------------ construção
func _build_status() -> void:
	var root := UiKit.hbox(12)
	root.position = Vector2(18, 14)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# selo do nível
	var badge := PanelContainer.new()
	var sb := UiKit.box(Color(0.1, 0.08, 0.25, 0.95), UiKit.VIOLET, 40, 3)
	badge.add_theme_stylebox_override("panel", sb)
	badge.custom_minimum_size = Vector2(78, 78)
	var bv := UiKit.vbox(-6)
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	var nv := UiKit.label("NV", 16, UiKit.DIM, UiKit.font_bold)
	nv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv_lbl = UiKit.title("1", 32, Color.WHITE)
	lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(nv)
	bv.add_child(lv_lbl)
	badge.add_child(bv)
	root.add_child(badge)
	var bars := UiKit.vbox(5)
	root.add_child(bars)
	var nm := UiKit.label("KAITO", 20, UiKit.CYAN, UiKit.font_title)
	bars.add_child(nm)
	var r1 := UiKit.hbox(8)
	hp_bar = UiKit.bar(Color(0.95, 0.3, 0.4), 300, 22)
	hp_lbl = UiKit.label("", 18)
	r1.add_child(hp_bar)
	r1.add_child(hp_lbl)
	bars.add_child(r1)
	var r2 := UiKit.hbox(8)
	ck_bar = UiKit.bar(Color(0.35, 0.7, 1.0), 260, 16)
	ck_lbl = UiKit.label("", 16, Color(0.7, 0.85, 1.0))
	r2.add_child(ck_bar)
	r2.add_child(ck_lbl)
	bars.add_child(r2)
	xp_bar = UiKit.bar(Color(0.7, 0.5, 1.0), 260, 8)
	bars.add_child(xp_bar)

func _build_right() -> void:
	var col := UiKit.vbox(8)
	col.custom_minimum_size = Vector2(236, 0)
	UiKit.place(col, Vector2(1, 0), Vector2(-250, 12), Vector2(236, 0))
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var top := UiKit.hbox(8)
	top.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(top)
	var cp := PanelContainer.new()
	cp.add_theme_stylebox_override("panel", UiKit.box(UiKit.BG, Color(UiKit.GOLD, 0.6), 20, 2))
	coin_lbl = UiKit.label("100", 22, UiKit.GOLD, UiKit.font_bold)
	var ch := UiKit.hbox(6)
	var coin := Panel.new()
	coin.custom_minimum_size = Vector2(18, 18)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.add_theme_stylebox_override("panel", UiKit.box(UiKit.GOLD, Color(1.0, 0.95, 0.7), 9, 2))
	ch.add_child(coin)
	ch.add_child(coin_lbl)
	cp.add_child(ch)
	cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(cp)
	var menu_btn := Button.new()
	menu_btn.text = "EVOLUÇÃO"
	menu_btn.custom_minimum_size = Vector2(0, 48)
	menu_btn.add_theme_font_size_override("font_size", 20)
	menu_btn.pressed.connect(func(): Audio.sfx("ui"); menu_pressed.emit())
	top.add_child(menu_btn)
	pts_badge = UiKit.label("", 16, Color.WHITE, UiKit.font_bold)
	var pb := UiKit.box(Color(0.85, 0.2, 0.4), Color(1, 1, 1, 0.8), 12, 2)
	pts_badge.add_theme_stylebox_override("normal", pb)
	pts_badge.position = Vector2(-14, -10)
	menu_btn.add_child(pts_badge)
	var pause_btn := Button.new()
	pause_btn.text = "II"
	pause_btn.custom_minimum_size = Vector2(48, 48)
	pause_btn.add_theme_font_size_override("font_size", 22)
	pause_btn.pressed.connect(func(): Audio.sfx("ui"); pause_pressed.emit())
	top.add_child(pause_btn)
	minimap = Minimap.new()
	minimap.custom_minimum_size = Vector2(170, 170)
	minimap.size_flags_horizontal = Control.SIZE_SHRINK_END
	col.add_child(minimap)
	obj_panel = UiKit.panel(Color(0.05, 0.05, 0.12, 0.78), Color(UiKit.GOLD, 0.45))
	obj_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ov := UiKit.vbox(2)
	obj_title = UiKit.label("", 18, UiKit.GOLD, UiKit.font_bold)
	obj_text = UiKit.label("", 18, UiKit.TEXT)
	obj_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obj_text.custom_minimum_size = Vector2(196, 0)
	ov.add_child(obj_title)
	ov.add_child(obj_text)
	obj_panel.add_child(ov)
	col.add_child(obj_panel)

func _build_center() -> void:
	toasts = UiKit.vbox(6)
	toasts.custom_minimum_size = Vector2(520, 0)
	UiKit.place(toasts, Vector2(0.5, 0), Vector2(-260, 110), Vector2(520, 0))
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toasts)
	boss_box = UiKit.vbox(2)
	boss_box.custom_minimum_size = Vector2(600, 0)
	UiKit.place(boss_box, Vector2(0.5, 0), Vector2(-300, 16), Vector2(600, 0))
	boss_box.visible = false
	boss_lbl = UiKit.label("", 22, Color(1.0, 0.6, 0.4), UiKit.font_title)
	boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar = UiKit.bar(Color(1.0, 0.4, 0.2), 600, 18)
	boss_box.add_child(boss_lbl)
	boss_box.add_child(boss_bar)
	add_child(boss_box)
	banner = UiKit.vbox(0)
	banner.custom_minimum_size = Vector2(800, 0)
	UiKit.place(banner, Vector2(0.5, 0.5), Vector2(-400, -170), Vector2(800, 0))
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_big = UiKit.title("", 54, UiKit.GOLD)
	banner_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_big.add_theme_constant_override("outline_size", 10)
	banner_small = UiKit.label("", 26, Color.WHITE, UiKit.font_bold)
	banner_small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(banner_big)
	banner.add_child(banner_small)
	banner.modulate.a = 0.0
	add_child(banner)
	hint_lbl = UiKit.label("", 24, UiKit.CYAN, UiKit.font_bold)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(hint_lbl, Vector2(0.5, 1.0), Vector2(-200, -150), Vector2(400, 30))
	hint_lbl.visible = false
	add_child(hint_lbl)

var speed_lines: ColorRect
var _sl_mat: ShaderMaterial

func _build_cinematic() -> void:
	# linhas de velocidade (golpes especiais)
	speed_lines = ColorRect.new()
	speed_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	speed_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sl_mat = ShaderMaterial.new()
	_sl_mat.shader = load("res://assets/shaders/speed_lines.gdshader")
	speed_lines.material = _sl_mat
	speed_lines.visible = false
	add_child(speed_lines)
	cine_flash = ColorRect.new()
	cine_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cine_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cine_flash.color = Color(1, 1, 1, 0)
	add_child(cine_flash)
	cine_top = ColorRect.new()
	cine_top.color = Color(0, 0, 0.02)
	cine_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cine_top)
	cine_bot = ColorRect.new()
	cine_bot.color = Color(0, 0, 0.02)
	cine_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cine_bot)
	cine_title = UiKit.title("", 64, Color.WHITE)
	cine_title.add_theme_constant_override("outline_size", 14)
	cine_title.modulate.a = 0.0
	add_child(cine_title)
	cine_sub = UiKit.label("", 26, UiKit.CYAN, UiKit.font_bold)
	cine_sub.modulate.a = 0.0
	add_child(cine_sub)
	_set_bars(0.0)

func _set_bars(h: float) -> void:
	var vs := get_viewport_rect().size if is_inside_tree() else Vector2(1280, 720)
	cine_top.position = Vector2(0, 0)
	cine_top.size = Vector2(vs.x, h)
	cine_bot.position = Vector2(0, vs.y - h)
	cine_bot.size = Vector2(vs.x, h)

## Barras de cinema (também usadas pelas cenas da história).
func letterbox(on: bool, dur := 0.35) -> void:
	var vs := get_viewport_rect().size
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_method(_set_bars, cine_top.size.y, vs.y * 0.12 if on else 0.0, dur)

# ------------------------------------------------------------------ atualização
func _refresh() -> void:
	if Game.profile.is_empty():
		return
	lv_lbl.text = str(Game.profile.level)
	coin_lbl.text = "%d" % int(Game.profile.coins)
	var need := Stats.xp_to_next(int(Game.profile.level))
	xp_bar.max_value = maxi(1, need)
	xp_bar.value = int(Game.profile.xp) if int(Game.profile.level) < Stats.max_level() else need
	var pts := int(Game.profile.points)
	pts_badge.text = " +%d " % pts
	pts_badge.visible = pts > 0
	_refresh_vitals()

func _refresh_vitals() -> void:
	if Game.d.is_empty():
		return
	hp_bar.max_value = float(Game.d.max_hp)
	ck_bar.max_value = float(Game.d.max_chakra)
	hp_bar.value = Game.hp
	ck_bar.value = Game.chakra
	hp_lbl.text = "%d/%d" % [ceili(Game.hp), int(Game.d.max_hp)]
	ck_lbl.text = "%d" % int(Game.chakra)
	var low := Game.hp < float(Game.d.max_hp) * 0.25
	hp_lbl.add_theme_color_override("font_color", UiKit.RED if low else UiKit.TEXT)

func _refresh_objective() -> void:
	var o := Game.tracked_objective()
	obj_panel.visible = not o.is_empty()
	if o.is_empty():
		return
	obj_title.text = "» " + str(o.title)
	var ob: Dictionary = o.objective
	var txt := str(ob.get("text", ""))
	var cnt := int(ob.get("count", 1))
	if cnt > 1 or ob.get("type", "") in ["kill", "collect", "train"]:
		txt += "  (%d/%d)" % [mini(int(o.progress), cnt), cnt]
	obj_text.text = txt

func _process(_delta: float) -> void:
	# piscar a barra de vida quando baixa
	if not Game.d.is_empty() and Game.hp < float(Game.d.max_hp) * 0.25:
		hp_bar.modulate = Color(1, 1, 1, 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.012))
	else:
		hp_bar.modulate = Color.WHITE

# ------------------------------------------------------------------ avisos
func toast(text: String, kind := "info") -> void:
	var col: Color = { "info": UiKit.TEXT, "gold": UiKit.GOLD, "blue": UiKit.CYAN, "red": UiKit.RED }.get(kind, UiKit.TEXT)
	var p := UiKit.panel(Color(0.04, 0.04, 0.1, 0.85), Color(col, 0.6))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.label(text, 22, col, UiKit.font_bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(480, 0)
	p.add_child(l)
	toasts.add_child(p)
	if toasts.get_child_count() > 4:
		toasts.get_child(0).queue_free()
	if kind == "gold":
		Audio.sfx("quest", 0.0, -4.0)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)

func show_banner(big: String, small: String, color: Color, hold := 2.2) -> void:
	banner_big.text = big
	banner_big.add_theme_color_override("font_color", color)
	banner_small.text = small
	if _banner_tw and _banner_tw.is_valid():
		_banner_tw.kill()
	banner.scale = Vector2(0.8, 0.8)
	banner.pivot_offset = banner.size * 0.5
	_banner_tw = create_tween().set_ignore_time_scale(true)
	_banner_tw.set_parallel(true)
	_banner_tw.tween_property(banner, "modulate:a", 1.0, 0.25)
	_banner_tw.tween_property(banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tw.chain().tween_interval(hold)
	_banner_tw.chain().tween_property(banner, "modulate:a", 0.0, 0.5)

func _on_level_up(lv: int, levels: int) -> void:
	Audio.sfx("levelup")
	show_banner("NÍVEL %d!" % lv, "+%d pontos de atributo  ·  vida e chakra restaurados" % (levels * int(Db.config.get("points_per_level", 5))), UiKit.GOLD, 2.6)
	_flash(Color(1.0, 0.85, 0.4, 0.45), 0.5)
	speed_burst(Color(1.0, 0.85, 0.4), 0.9, 0.7)
	var pl := Game.player
	if pl and is_instance_valid(pl):
		# animação de evolução: coluna de luz e anel dourado ao redor do personagem
		Fx.burst(pl.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.4), 40, 4.0, 1.0, 1.4, 3.0)
		Fx.shockwave(pl.global_position, 4.0, Color(1.0, 0.85, 0.4), 0.6)
		Fx.explosion(pl.global_position + Vector3(0, 1.0, 0), 1.2, Color(1.0, 0.8, 0.35))

## Linhas de velocidade por alguns instantes (cenas de ataque, técnica secreta, subir de nível).
func speed_burst(color: Color, dur: float, strength := 0.85) -> void:
	if Settings.quality == 0 and strength < 0.9:
		strength *= 0.6
	var vs := get_viewport_rect().size
	_sl_mat.set_shader_parameter("aspect", vs.x / maxf(1.0, vs.y))
	_sl_mat.set_shader_parameter("line_color", Color(color.lightened(0.5), 0.9))
	speed_lines.visible = true
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_method(func(v): _sl_mat.set_shader_parameter("strength", v), 0.0, strength, 0.08)
	tw.tween_interval(maxf(0.05, dur - 0.35))
	tw.tween_method(func(v): _sl_mat.set_shader_parameter("strength", v), strength, 0.0, 0.27)
	tw.tween_callback(func(): speed_lines.visible = false)

func _flash(c: Color, dur: float) -> void:
	cine_flash.color = c
	create_tween().set_ignore_time_scale(true).tween_property(cine_flash, "color:a", 0.0, dur)

func _on_boss_bar(vis: bool, t: String, hp: float, mx: float) -> void:
	boss_box.visible = vis
	boss_lbl.text = t
	boss_bar.max_value = mx
	boss_bar.value = hp

# ------------------------------------------------------------------ cena de ataque
func _on_attack_cinematic(t: String, sub: String, color: Color, dur: float) -> void:
	var vs := get_viewport_rect().size
	_flash(Color(color.r, color.g, color.b, 0.55), 0.35)
	letterbox(true, 0.18)
	speed_burst(color, dur)
	cine_title.text = t
	cine_sub.text = sub
	cine_title.add_theme_color_override("font_color", color.lightened(0.35))
	cine_title.add_theme_color_override("font_outline_color", color.darkened(0.7))
	var y := vs.y * 0.5 - 40
	cine_title.position = Vector2(vs.x, y)
	cine_sub.position = Vector2(-500, y + 72)
	var tw := create_tween().set_ignore_time_scale(true).set_parallel(true)
	tw.tween_property(cine_title, "modulate:a", 1.0, 0.12)
	tw.tween_property(cine_title, "position:x", 70.0, 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(cine_sub, "modulate:a", 1.0, 0.2).set_delay(0.12)
	tw.tween_property(cine_sub, "position:x", 76.0, 0.3).set_delay(0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var out := create_tween().set_ignore_time_scale(true)
	out.tween_interval(maxf(0.4, dur - 0.25))
	out.tween_callback(func():
		_flash(Color(1, 1, 1, 0.6), 0.3)
		letterbox(false, 0.25))
	out.set_parallel(true)
	out.tween_property(cine_title, "modulate:a", 0.0, 0.25)
	out.tween_property(cine_sub, "modulate:a", 0.0, 0.25)
