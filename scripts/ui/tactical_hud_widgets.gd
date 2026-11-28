class_name TacticalHUDWidgets
extends RefCounted

# Minimalist Tactical HUD Widgets:
# 1. DamageDirectionIndicator: Red directional arcs around crosshair pointing toward incoming hit source
# 2. TacticalCompassBar: Top azimuth tape (С / СВ / В / ЮВ / Ю / ЮЗ / З / СЗ) + Shop / Workbench / Airdrop / Boss markers
# 3. ConsumableProgressBar: Centered interruptible progress bar for Bandage / AI-2 / Grizzly / Vodka

class DamageDirectionIndicator extends Control:
	var pulses: Array[Dictionary] = [] # [{world_pos: Vector3, alpha: float, max_time: float}]
	var player_ref: Node3D = null

	func _ready() -> void:
		name = "DamageDirectionIndicator"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func add_hit_from(world_pos: Vector3) -> void:
		if not is_finite(world_pos.x):
			return
		pulses.append({"world_pos": world_pos, "time": 0.0, "dur": 1.15})
		if pulses.size() > 6:
			pulses.pop_front()
		queue_redraw()

	func _process(delta: float) -> void:
		if pulses.is_empty():
			return
		for i in range(pulses.size() - 1, -1, -1):
			pulses[i]["time"] = float(pulses[i]["time"]) + delta
			if float(pulses[i]["time"]) >= float(pulses[i]["dur"]):
				pulses.remove_at(i)
		queue_redraw()

	func _draw() -> void:
		if pulses.is_empty() or not is_instance_valid(player_ref):
			return
		var c: Vector2 = size * 0.5
		var rad: float = minf(size.x, size.y) * 0.165
		var cam: Camera3D = player_ref.camera if ("camera" in player_ref) else null
		var fwd: Vector3 = -cam.global_transform.basis.z if cam else -player_ref.global_transform.basis.z
		var rgt: Vector3 = cam.global_transform.basis.x if cam else player_ref.global_transform.basis.x
		fwd.y = 0.0; rgt.y = 0.0
		if fwd.length_squared() < 0.001:
			return
		fwd = fwd.normalized()
		rgt = rgt.normalized()

		for p in pulses:
			var t: float = clampf(float(p["time"]) / float(p["dur"]), 0.0, 1.0)
			var alpha: float = pow(1.0 - t, 1.35) * 0.90
			var to_src: Vector3 = (p["world_pos"] as Vector3) - player_ref.global_position
			to_src.y = 0.0
			if to_src.length_squared() < 0.04:
				continue
			to_src = to_src.normalized()
			var f_dot: float = fwd.dot(to_src)
			var r_dot: float = rgt.dot(to_src)
			# Screen angle: -PI/2 is straight ahead (top of screen)
			var ang: float = atan2(-f_dot, r_dot)
			var span: float = 0.34
			var col := Color(0.98, 0.18, 0.14, alpha)
			draw_arc(c, rad, ang - span, ang + span, 14, col, 6.0, true)
			# Sharp inward chevron tip
			var tip_o: Vector2 = c + Vector2(cos(ang), sin(ang)) * (rad + 10.0)
			var tip_l: Vector2 = c + Vector2(cos(ang - 0.11), sin(ang - 0.11)) * (rad + 1.0)
			var tip_r: Vector2 = c + Vector2(cos(ang + 0.11), sin(ang + 0.11)) * (rad + 1.0)
			draw_colored_polygon(PackedVector2Array([tip_o, tip_l, tip_r]), col)

class TacticalCompassBar extends Control:
	var player_ref: Node3D = null
	var compass_font: Font = null

	func _ready() -> void:
		name = "TacticalCompassBar"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_CENTER_TOP)
		anchor_left = 0.5
		anchor_right = 0.5
		offset_left = -210.0
		offset_right = 210.0
		offset_top = 12.0
		offset_bottom = 44.0
		compass_font = ThemeDB.fallback_font

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(player_ref):
			return
		var w: float = size.x
		var h: float = size.y
		var cx: float = w * 0.5
		# Sleek semi-transparent tape backdrop
		draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.06, 0.08, 0.62), true)
		draw_line(Vector2(0, h - 1), Vector2(w, h - 1), Color(0.76, 0.64, 0.38, 0.45), 1.0)
		# Center heading caret
		draw_colored_polygon(PackedVector2Array([Vector2(cx, h - 2), Vector2(cx - 5, h - 8), Vector2(cx + 5, h - 8)]), Color(0.96, 0.80, 0.36, 0.95))

		var cam: Camera3D = player_ref.camera if ("camera" in player_ref) else null
		var fwd: Vector3 = -cam.global_transform.basis.z if cam else -player_ref.global_transform.basis.z
		# Azimuth in degrees: 0 = North (-Z), 90 = East (+X), 180 = South (+Z), 270 = West (-X)
		var heading_deg: float = fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
		var px_per_deg: float = w / 130.0 # 130 deg visible FOV tape

		var cardinals := {0: "С", 45: "СВ", 90: "В", 135: "ЮВ", 180: "Ю", 225: "ЮЗ", 270: "З", 315: "СЗ"}
		for d_i in range(0, 360, 15):
			var delta_d: float = wrapf(float(d_i) - heading_deg, -180.0, 180.0)
			if absf(delta_d) > 62.0:
				continue
			var x: float = cx + delta_d * px_per_deg
			var edge_a: float = clampf(1.0 - absf(delta_d) / 62.0, 0.0, 1.0)
			var is_card: bool = cardinals.has(d_i)
			draw_line(Vector2(x, 4), Vector2(x, 10 if is_card else 7), Color(0.84, 0.86, 0.90, edge_a * 0.75), 1.5 if is_card else 1.0)
			if is_card and compass_font:
				var txt: String = cardinals[d_i]
				var col := Color(0.98, 0.82, 0.40, edge_a) if d_i == 0 else Color(0.88, 0.90, 0.94, edge_a * 0.92)
				draw_string(compass_font, Vector2(x - 8, 24), txt, HORIZONTAL_ALIGNMENT_CENTER, 18, 12, col)

		# Dynamic Tactical POI Markers (Shop, Workbench, Airdrop, Bosses!)
		var markers: Array[Dictionary] = []
		var tree := get_tree()
		if tree:
			for sh in tree.get_nodes_in_group("minivan_shop"):
				if is_instance_valid(sh) and sh is Node3D:
					markers.append({"pos": (sh as Node3D).global_position, "lbl": "МАГ", "col": Color(0.42, 0.86, 0.48)})
					break
			if "workbench_node" in player_ref and is_instance_valid(player_ref.workbench_node):
				markers.append({"pos": (player_ref.workbench_node as Node3D).global_position, "lbl": "ВЕР", "col": Color(0.88, 0.74, 0.36)})
			for mgr in tree.get_nodes_in_group("arena_interactables"):
				if is_instance_valid(mgr) and "active_airdrops" in mgr:
					for ad in mgr.active_airdrops:
						var an: Node3D = ad.get("node", null)
						if is_instance_valid(an) and not bool(ad.get("opened", false)):
							markers.append({"pos": an.global_position, "lbl": "AIR", "col": Color(0.98, 0.80, 0.24)})
			for tb in tree.get_nodes_in_group("tiger_boss"):
				if is_instance_valid(tb) and tb is Node3D:
					markers.append({"pos": (tb as Node3D).global_position, "lbl": "TGR", "col": Color(1.0, 0.30, 0.22)})
			for mb in tree.get_nodes_in_group("mi24_boss"):
				if is_instance_valid(mb) and mb is Node3D:
					markers.append({"pos": (mb as Node3D).global_position, "lbl": "M24", "col": Color(1.0, 0.42, 0.20)})

		for m in markers:
			var diff: Vector3 = (m["pos"] as Vector3) - player_ref.global_position
			var bear: float = fposmod(rad_to_deg(atan2(diff.x, -diff.z)), 360.0)
			var dd: float = clampf(wrapf(bear - heading_deg, -180.0, 180.0), -60.0, 60.0)
			var mx: float = cx + dd * px_per_deg
			var mc: Color = m["col"]
			draw_circle(Vector2(mx, 10), 3.2, mc)
			if compass_font:
				draw_string(compass_font, Vector2(mx - 12, 30), str(m["lbl"]), HORIZONTAL_ALIGNMENT_CENTER, 24, 9, mc)

class ConsumableProgressBar extends PanelContainer:
	var title_lbl: Label = null
	var bar: ProgressBar = null
	var hint_lbl: Label = null

	func _ready() -> void:
		name = "ConsumableProgressBar"
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		anchor_left = 0.5
		anchor_right = 0.5
		anchor_top = 1.0
		anchor_bottom = 1.0
		offset_left = -155.0
		offset_right = 155.0
		offset_top = -152.0
		offset_bottom = -98.0

		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.07, 0.08, 0.88)
		st.border_width_left = 2; st.border_width_top = 1; st.border_width_right = 1; st.border_width_bottom = 1
		st.border_color = Color(0.92, 0.68, 0.28, 0.85)
		st.content_margin_left = 10; st.content_margin_right = 10; st.content_margin_top = 6; st.content_margin_bottom = 6
		add_theme_stylebox_override("panel", st)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		add_child(vb)

		title_lbl = Label.new()
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_lbl.add_theme_font_size_override("font_size", 12)
		title_lbl.add_theme_color_override("font_color", Color(0.96, 0.86, 0.58))
		vb.add_child(title_lbl)

		bar = ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 10)
		bar.show_percentage = false
		var bg := StyleBoxFlat.new(); bg.bg_color = Color(0.14, 0.15, 0.17)
		var fg := StyleBoxFlat.new(); fg.bg_color = Color(0.42, 0.84, 0.46)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fg)
		vb.add_child(bar)

		hint_lbl = Label.new()
		hint_lbl.text = "[1–5 / ЛКМ / V] — отменить"
		hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint_lbl.add_theme_font_size_override("font_size", 10)
		hint_lbl.add_theme_color_override("font_color", Color(0.62, 0.66, 0.72))
		vb.add_child(hint_lbl)

	func update_progress(item_name: String, remaining: float, total: float) -> void:
		visible = true
		if title_lbl:
			title_lbl.text = "%s... %.1fс" % [item_name.to_upper(), maxf(0.0, remaining)]
		if bar:
			bar.max_value = maxf(0.01, total)
			bar.value = clampf(total - remaining, 0.0, total)
