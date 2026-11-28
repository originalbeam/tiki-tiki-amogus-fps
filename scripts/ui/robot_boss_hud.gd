class_name RobotBossHUD
extends PanelContainer

# Minimalist Tactical Boss Status HUD for Giant Robot-Impostor (Matches TigerBossHUD & Mi24BossHUD Style!)
# Displays:
# - Compact Header + Mobility/Dash Status Badge + Backpack Reactor HP Bar
# - 4 Vector Module Icons: ВИЗОР (RPG), РАНЕЦ (HP), НОГА-Л, НОГА-П (white -> yellow -> red -> black)
# - Flashing "РОБОТ УНИЧТОЖЕН!" overlay + confirmation beep on destruction

class RobotVectorIcon extends Control:
	var icon_type: String = "visor"
	var icon_color: Color = Color(0.94, 0.96, 0.98)
	var damage_stage: int = 0

	func _init(itype: String, col: Color) -> void:
		icon_type = itype
		icon_color = col
		custom_minimum_size = Vector2(26, 20)

	func set_icon_state(col: Color, stage: int = 0) -> void:
		if icon_color != col or damage_stage != stage:
			icon_color = col
			damage_stage = stage
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var c := Vector2(w * 0.5, h * 0.5)
		var col := icon_color
		var lw := 1.6

		match icon_type:
			"visor":
				# Iconic rounded Among Us robot visor + internal scanner line + cracks when hit
				draw_rect(Rect2(c.x - 8.5, c.y - 4.8, 17.0, 9.6), col, false, lw)
				draw_line(Vector2(c.x - 6.0, c.y), Vector2(c.x + 6.0, c.y), col, 1.3, true)
				draw_circle(c, 1.8, col)
				if damage_stage >= 1:
					draw_line(Vector2(c.x - 4.5, c.y - 4.5), Vector2(c.x + 1.5, c.y + 3.8), col, 1.3, true)
				if damage_stage >= 2:
					draw_line(Vector2(c.x + 5.0, c.y - 4.0), Vector2(c.x - 2.0, c.y + 4.5), col, 1.3, true)
			"backpack":
				# Twin-thruster jetpack reactor silhouette
				draw_rect(Rect2(c.x - 6.5, c.y - 7.0, 13.0, 10.5), col, false, lw)
				draw_circle(Vector2(c.x, c.y - 1.8), 2.5, col)
				# Twin bottom thruster nozzles
				draw_rect(Rect2(c.x - 5.5, c.y + 3.5, 4.0, 4.2), col, true)
				draw_rect(Rect2(c.x + 1.5, c.y + 3.5, 4.0, 4.2), col, true)
			"leg_l", "leg_r":
				# Heavy articulated hydraulic mech leg + knee joint + armored boot
				var dir: float = -1.0 if icon_type == "leg_l" else 1.0
				draw_rect(Rect2(c.x - 3.2, c.y - 8.0, 6.4, 5.5), col, false, lw)
				draw_circle(Vector2(c.x, c.y - 1.0), 2.3, col)
				draw_rect(Rect2(c.x - 2.8, c.y + 1.2, 5.6, 4.8), col, false, lw)
				draw_rect(Rect2(c.x - 4.2 + dir * 1.4, c.y + 5.8, 8.4, 2.8), col, true)

var mod_slots: Dictionary = {}
var backpack_bar: ProgressBar = null
var state_badge: Label = null
var root_box: Control = null

var destroyed_overlay: Panel = null
var destroyed_label: Label = null
var is_destroyed_flashing: bool = false
var flash_timer: float = 0.0
var destroy_hide_timer: float = 0.0

func _ready() -> void:
	name = "RobotBossHUD"
	visible = false
	_build_ui()

func _build_ui() -> void:
	var root_style := StyleBoxFlat.new()
	root_style.bg_color = Color(0.05, 0.06, 0.07, 0.86)
	root_style.border_width_left = 2
	root_style.border_width_top = 1
	root_style.border_width_right = 1
	root_style.border_width_bottom = 1
	root_style.border_color = Color(0.92, 0.24, 0.22, 0.68)
	root_style.content_margin_left = 8.0
	root_style.content_margin_right = 8.0
	root_style.content_margin_top = 6.0
	root_style.content_margin_bottom = 6.0
	add_theme_stylebox_override("panel", root_style)

	root_box = Control.new()
	root_box.custom_minimum_size = Vector2(248, 102)
	add_child(root_box)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 4)
	root_box.add_child(vbox)

	# Header Row: Boss Name + Mobility / Dash Status Badge
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 6)
	vbox.add_child(hdr_row)

	var title := Label.new()
	title.text = "РОБОТ-ИМПОСТОР"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(0.98, 0.42, 0.36))
	hdr_row.add_child(title)

	state_badge = Label.new()
	state_badge.text = "ХОД 100%"
	state_badge.add_theme_font_size_override("font_size", 10)
	state_badge.add_theme_color_override("font_color", Color(0.74, 0.88, 0.96))
	hdr_row.add_child(state_badge)

	# Backpack Reactor HP Bar
	backpack_bar = ProgressBar.new()
	backpack_bar.custom_minimum_size = Vector2(0, 8)
	backpack_bar.max_value = 100.0
	backpack_bar.value = 100.0
	backpack_bar.show_percentage = false
	var hb_bg := StyleBoxFlat.new()
	hb_bg.bg_color = Color(0.14, 0.15, 0.17, 0.95)
	var hb_fg := StyleBoxFlat.new()
	hb_fg.bg_color = Color(0.92, 0.26, 0.20, 0.95)
	backpack_bar.add_theme_stylebox_override("background", hb_bg)
	backpack_bar.add_theme_stylebox_override("fill", hb_fg)
	vbox.add_child(backpack_bar)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.80, 0.35, 0.32, 0.30)
	vbox.add_child(sep)

	# 4 Key Weakpoints / Subsystems Row: Visor (RPG), Backpack (Reactor), Left Leg, Right Leg
	var mod_row := HBoxContainer.new()
	mod_row.add_theme_constant_override("separation", 5)
	vbox.add_child(mod_row)

	var mod_defs := [
		["visor", "visor", "ВИЗОР"],
		["backpack", "backpack", "РАНЕЦ"],
		["leg_l", "leg_l", "НОГА-Л"],
		["leg_r", "leg_r", "НОГА-П"],
	]
	for md in mod_defs:
		var mslot := _create_icon_slot(md[1], md[2], Color(0.90, 0.94, 0.98))
		mslot["panel"].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mod_row.add_child(mslot["panel"])
		mod_slots[md[0]] = mslot

	# Destroyed Overlay
	destroyed_overlay = Panel.new()
	destroyed_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	destroyed_overlay.visible = false
	var ov_style := StyleBoxFlat.new()
	ov_style.bg_color = Color(0.06, 0.03, 0.03, 0.94)
	ov_style.border_width_left = 2
	ov_style.border_width_top = 1
	ov_style.border_width_right = 1
	ov_style.border_width_bottom = 1
	ov_style.border_color = Color(0.98, 0.28, 0.20, 0.95)
	destroyed_overlay.add_theme_stylebox_override("panel", ov_style)
	root_box.add_child(destroyed_overlay)

	destroyed_label = Label.new()
	destroyed_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	destroyed_label.text = "РОБОТ УНИЧТОЖЕН!"
	destroyed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	destroyed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	destroyed_label.add_theme_font_size_override("font_size", 18)
	destroyed_label.add_theme_color_override("font_color", Color(1.0, 0.36, 0.22))
	destroyed_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	destroyed_label.add_theme_constant_override("outline_size", 4)
	destroyed_overlay.add_child(destroyed_label)

func _create_icon_slot(itype: String, short_name: String, initial_col: Color) -> Dictionary:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(54, 42)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.10, 0.12, 0.88)
	st.border_width_left = 1
	st.border_width_top = 1
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.border_color = Color(initial_col.r, initial_col.g, initial_col.b, 0.45)
	st.content_margin_left = 2.0
	st.content_margin_right = 2.0
	st.content_margin_top = 2.0
	st.content_margin_bottom = 2.0
	p.add_theme_stylebox_override("panel", st)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	p.add_child(vb)

	var center := CenterContainer.new()
	vb.add_child(center)

	var ic := RobotVectorIcon.new(itype, initial_col)
	center.add_child(ic)

	var lb := Label.new()
	lb.text = short_name
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.add_theme_font_size_override("font_size", 9)
	lb.add_theme_color_override("font_color", initial_col)
	vb.add_child(lb)

	return {"panel": p, "icon": ic, "lbl": lb, "style": st}

static func _ratio_to_color(ratio: float) -> Color:
	if ratio <= 0.001:
		return Color(0.14, 0.14, 0.16)
	if ratio >= 0.99:
		return Color(0.92, 0.95, 0.98)
	if ratio > 0.55:
		return Color(1.0, 0.88, 0.28)
	if ratio > 0.25:
		return Color(1.0, 0.48, 0.18)
	return Color(0.96, 0.20, 0.16)

func _apply_slot(slot: Dictionary, col: Color, dead: bool, label_txt: String, stage: int = 0) -> void:
	var ic: RobotVectorIcon = slot["icon"]
	var lb: Label = slot["lbl"]
	var st: StyleBoxFlat = slot["style"]
	ic.set_icon_state(Color(0.24, 0.24, 0.28) if dead else col, stage)
	lb.text = label_txt
	lb.add_theme_color_override("font_color", Color(0.76, 0.28, 0.22) if dead else col)
	st.bg_color = Color(0.04, 0.04, 0.05, 0.94) if dead else Color(0.09, 0.10, 0.12, 0.88)
	st.border_color = Color(0.65, 0.20, 0.18, 0.72) if dead else Color(col.r, col.g, col.b, 0.58)

func show_boss() -> void:
	is_destroyed_flashing = false
	if destroyed_overlay:
		destroyed_overlay.visible = false
	visible = true

func hide_boss() -> void:
	is_destroyed_flashing = false
	visible = false

func update_status(state: Dictionary) -> void:
	if is_destroyed_flashing:
		return
	if not visible:
		visible = true

	var bp_ratio: float = clampf(float(state.get("backpack_ratio", 1.0)), 0.0, 1.0)
	var leg_l_ratio: float = clampf(float(state.get("leg_l_ratio", 1.0)), 0.0, 1.0)
	var leg_r_ratio: float = clampf(float(state.get("leg_r_ratio", 1.0)), 0.0, 1.0)
	var visor_integrity: int = int(state.get("visor_integrity", 15))
	var visor_max: int = maxi(1, int(state.get("visor_max", 15)))
	var visor_ratio: float = clampf(float(visor_integrity) / float(visor_max), 0.0, 1.0)
	var is_dashing: bool = bool(state.get("is_dashing", false))
	var is_immobilized: bool = bool(state.get("is_immobilized", false))
	var is_slowed: bool = bool(state.get("is_slowed", false))

	if backpack_bar:
		backpack_bar.value = bp_ratio * 100.0

	if state_badge:
		if is_immobilized:
			state_badge.text = "ОБЕЗДВИЖЕН"
			state_badge.add_theme_color_override("font_color", Color(1.0, 0.34, 0.24))
		elif is_dashing:
			state_badge.text = "РЫВОК!"
			state_badge.add_theme_color_override("font_color", Color(1.0, 0.74, 0.22))
		elif is_slowed:
			state_badge.text = "ЗАМЕДЛЕН"
			state_badge.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
		else:
			state_badge.text = "ХОД 100%"
			state_badge.add_theme_color_override("font_color", Color(0.74, 0.88, 0.96))

	# Visor label & crack stage (15=intact; std RPG = -3 -> 5 hits, tandem RPG = -5 -> 3 hits)
	var visor_dmg_stage: int = 0
	var visor_lbl: String = "ВИЗОР"
	if visor_integrity <= 0:
		visor_dmg_stage = 2
		visor_lbl = "РАЗБИТ"
	elif visor_integrity >= visor_max:
		visor_dmg_stage = 0
		visor_lbl = "ВИЗОР"
	else:
		visor_dmg_stage = 2 if visor_integrity <= 6 else 1
		if visor_max == 15 and visor_integrity % 5 == 0:
			visor_lbl = "ВИЗ %d/3" % ((15 - visor_integrity) / 5)
		elif visor_max == 15 and visor_integrity % 3 == 0:
			visor_lbl = "ВИЗ %d/5" % ((15 - visor_integrity) / 3)
		else:
			visor_lbl = "ВИЗ %d%%" % int(round(visor_ratio * 100.0))

	_apply_slot(mod_slots["visor"], _ratio_to_color(visor_ratio), visor_integrity <= 0, visor_lbl, visor_dmg_stage)
	_apply_slot(mod_slots["backpack"], _ratio_to_color(bp_ratio), bp_ratio <= 0.001, "РАНЕЦ %d%%" % int(round(bp_ratio * 100.0)))
	_apply_slot(mod_slots["leg_l"], _ratio_to_color(leg_l_ratio), leg_l_ratio <= 0.001, "НОГА-Л")
	_apply_slot(mod_slots["leg_r"], _ratio_to_color(leg_r_ratio), leg_r_ratio <= 0.001, "НОГА-П")

func trigger_destroyed() -> void:
	visible = true
	is_destroyed_flashing = true
	flash_timer = 0.0
	destroy_hide_timer = 4.6
	if destroyed_overlay:
		destroyed_overlay.visible = true
	var beep := AudioStreamPlayer.new()
	beep.bus = "SFX"
	beep.stream = SoundEffects.create_tiger_destroyed_beep_sound()
	beep.volume_db = 1.5
	get_tree().root.add_child(beep)
	beep.play()
	beep.finished.connect(beep.queue_free)

func _process(delta: float) -> void:
	if not is_destroyed_flashing:
		return
	flash_timer += delta * 10.0
	destroy_hide_timer -= delta
	if destroyed_label:
		var pulse: float = 0.55 + 0.45 * sin(flash_timer)
		destroyed_label.modulate = Color(1.0, 1.0, 1.0, pulse)
	if destroy_hide_timer <= 0.0:
		is_destroyed_flashing = false
		visible = false
