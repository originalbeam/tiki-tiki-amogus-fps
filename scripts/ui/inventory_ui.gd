class_name InventoryUI
extends Panel

# Escape from Tarkov Drag-and-Drop Inventory ([I]):
# - Slots [1]..[5]: Firearm slots (1-3 unlocked, 4-5 unlockable for $600 in Shop)
#   NO slot buttons on weapons — drag any weapon with mouse cursor onto any open slot [1]..[5],
#   swap between slots, or drag back to Weapons Stash!
# - Slots [6]..[0]: 5 Universal Tactical Consumables / Gadgets slots
#   Drag any purchased consumable/gadget (Bandage, AI-2, Grizzly 4/4, Vodka, F-1, Smoke, MON-50, Artillery)
#   from Gear Stash onto [6]..[0], stack identical types, swap slots, or drag back to Gear Stash!

const TacticalInvScript = preload("res://scripts/player/tactical_inventory.gd")

var hud_ref: Node = null
var quickbar_row: HBoxContainer = null
var melee_info_label: Label = null
var perks_strip_label: Label = null
var weapons_stash_grid: GridContainer = null
var gear_stash_grid: GridContainer = null
var weapons_drop_zone: Control = null
var gear_drop_zone: Control = null

# =============================================================================
# DRAG-AND-DROP UI WIDGETS
# =============================================================================
class DragSlotPanel extends PanelContainer:
	var inv_ui: InventoryUI = null
	var drag_payload: Dictionary = {}
	var drop_kind: String = "" # "weapon_slot", "gear_slot", "weapon_stash", "gear_stash"
	var drop_index: int = -1
	var is_locked: bool = false
	var base_border: Color = Color(0.36, 0.38, 0.42)
	var style_ref: StyleBoxFlat = null

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if drag_payload.is_empty():
			return null
		var preview := PanelContainer.new()
		var pst := StyleBoxFlat.new()
		pst.bg_color = Color(0.14, 0.16, 0.19, 0.94)
		pst.border_width_left = 2; pst.border_width_top = 2; pst.border_width_right = 2; pst.border_width_bottom = 2
		pst.border_color = Color(0.96, 0.80, 0.36, 0.96)
		pst.content_margin_left = 10; pst.content_margin_right = 10; pst.content_margin_top = 6; pst.content_margin_bottom = 6
		preview.add_theme_stylebox_override("panel", pst)
		var lbl := Label.new()
		lbl.text = str(drag_payload.get("label", "ПРЕДМЕТ"))
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
		preview.add_child(lbl)
		set_drag_preview(preview)
		return drag_payload

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		if is_locked or not (data is Dictionary):
			return false
		var kind: String = str(data.get("kind", ""))
		if drop_kind == "weapon_slot":
			return kind == "weapon"
		elif drop_kind == "gear_slot":
			return kind == "gear"
		elif drop_kind == "weapon_stash":
			return kind == "weapon" and str(data.get("source", "")) == "slot"
		elif drop_kind == "gear_stash":
			return kind == "gear" and str(data.get("source", "")) == "slot"
		return false

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if not inv_ui or not (data is Dictionary):
			return
		inv_ui.handle_drop(data as Dictionary, drop_kind, drop_index)

func setup(hud: Node) -> void:
	hud_ref = hud
	name = "InventoryPanel"
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	set_anchors_preset(Control.PRESET_CENTER)
	anchor_left = 0.5
	anchor_top = 0.5
	anchor_right = 0.5
	anchor_bottom = 0.5
	offset_left = -560.0
	offset_top = -325.0
	offset_right = 560.0
	offset_bottom = 325.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH

	add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.065, 0.075, 0.99), Color(0.76, 0.64, 0.38, 0.88), 1, 0))

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.offset_left = 14
	root_vbox.offset_top = 12
	root_vbox.offset_right = -14
	root_vbox.offset_bottom = -12
	root_vbox.add_theme_constant_override("separation", 8)
	add_child(root_vbox)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "🎒 ИНВЕНТАРЬ — ПЕРЕТАСКИВАЙТЕ ОРУЖИЕ [1–5] И СНАРЯЖЕНИЕ [6–0] МЫШКОЙ"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.90, 0.78, 0.46))
	header.add_child(title)

	melee_info_label = Label.new()
	melee_info_label.text = "[V] НОЖ (70)"
	melee_info_label.add_theme_font_size_override("font_size", 12)
	melee_info_label.add_theme_color_override("font_color", Color(0.54, 0.80, 0.48))
	header.add_child(melee_info_label)

	var close_btn := Button.new()
	close_btn.text = "✕ ЗАКРЫТЬ (I / ESC)"
	close_btn.custom_minimum_size = Vector2(155, 30)
	close_btn.add_theme_font_size_override("font_size", 12)
	close_btn.add_theme_stylebox_override("normal", _make_box(Color(0.14, 0.15, 0.17), Color(0.42, 0.45, 0.50), 1))
	close_btn.pressed.connect(func(): if hud_ref and hud_ref.has_method("close_inventory"): hud_ref.close_inventory())
	header.add_child(close_btn)

	# Top Quickbar Panel ([1]-[5] Weapons | [6]-[0] Universal Consumables/Gadgets)
	var qb_panel := PanelContainer.new()
	qb_panel.add_theme_stylebox_override("panel", _make_box(Color(0.04, 0.05, 0.06, 0.96), Color(0.32, 0.30, 0.24, 0.90), 1, 8))
	root_vbox.add_child(qb_panel)

	var qb_vbox := VBoxContainer.new()
	qb_vbox.add_theme_constant_override("separation", 5)
	qb_panel.add_child(qb_vbox)

	var qb_hdr := Label.new()
	qb_hdr.text = "── БЫСТРЫЕ СЛОТЫ:  [1–3] ОРУЖИЕ  |  [4–5] ДОП. ОРУЖИЕ ($600)  |  [6–0] СНАРЯЖЕНИЕ, МЕДИЦИНА И ГРАНАТЫ ──"
	qb_hdr.add_theme_font_size_override("font_size", 11)
	qb_hdr.add_theme_color_override("font_color", Color(0.76, 0.64, 0.38))
	qb_vbox.add_child(qb_hdr)

	quickbar_row = HBoxContainer.new()
	quickbar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	quickbar_row.add_theme_constant_override("separation", 5)
	qb_vbox.add_child(quickbar_row)

	# Compact Active Perks Summary Strip
	perks_strip_label = Label.new()
	perks_strip_label.text = "⭐ Перки: пока не куплены (вкладка «ПЕРКИ» в Магазине [B])"
	perks_strip_label.add_theme_font_size_override("font_size", 11)
	perks_strip_label.add_theme_color_override("font_color", Color(0.68, 0.80, 0.92))
	root_vbox.add_child(perks_strip_label)

	# Bottom Split Stash: Left = Weapons Arsenal Stash, Right = Tactical Consumables/Gadgets Stash
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 10)
	root_vbox.add_child(split)

	# Left Column: Weapons Stash Drop Zone
	var w_drop := DragSlotPanel.new()
	w_drop.inv_ui = self
	w_drop.drop_kind = "weapon_stash"
	w_drop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_drop.size_flags_stretch_ratio = 1.25
	w_drop.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.06, 0.07, 0.96), Color(0.28, 0.30, 0.34), 1, 8))
	split.add_child(w_drop)
	weapons_drop_zone = w_drop

	var w_vbox := VBoxContainer.new()
	w_vbox.add_theme_constant_override("separation", 6)
	w_drop.add_child(w_vbox)

	var w_hdr := Label.new()
	w_hdr.text = "🔫 СКЛАД ОРУЖИЯ (тяните на [1–5] или сюда, чтобы снять)"
	w_hdr.add_theme_font_size_override("font_size", 12)
	w_hdr.add_theme_color_override("font_color", Color(0.86, 0.74, 0.44))
	w_vbox.add_child(w_hdr)

	var w_scroll := ScrollContainer.new()
	w_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	w_vbox.add_child(w_scroll)

	weapons_stash_grid = GridContainer.new()
	weapons_stash_grid.columns = 2
	weapons_stash_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapons_stash_grid.add_theme_constant_override("h_separation", 8)
	weapons_stash_grid.add_theme_constant_override("v_separation", 8)
	w_scroll.add_child(weapons_stash_grid)

	# Right Column: Gear/Consumables Stash Drop Zone
	var g_drop := DragSlotPanel.new()
	g_drop.inv_ui = self
	g_drop.drop_kind = "gear_stash"
	g_drop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_drop.size_flags_stretch_ratio = 1.0
	g_drop.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.065, 0.075, 0.96), Color(0.26, 0.36, 0.44), 1, 8))
	split.add_child(g_drop)
	gear_drop_zone = g_drop

	var g_vbox := VBoxContainer.new()
	g_vbox.add_theme_constant_override("separation", 6)
	g_drop.add_child(g_vbox)

	var g_hdr := Label.new()
	g_hdr.text = "🧰 СКЛАД СНАРЯЖЕНИЯ (тяните на [6–0] или сюда)"
	g_hdr.add_theme_font_size_override("font_size", 12)
	g_hdr.add_theme_color_override("font_color", Color(0.56, 0.84, 0.98))
	g_vbox.add_child(g_hdr)

	var g_scroll := ScrollContainer.new()
	g_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g_vbox.add_child(g_scroll)

	gear_stash_grid = GridContainer.new()
	gear_stash_grid.columns = 2
	gear_stash_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gear_stash_grid.add_theme_constant_override("h_separation", 8)
	gear_stash_grid.add_theme_constant_override("v_separation", 8)
	g_scroll.add_child(gear_stash_grid)

func handle_drop(data: Dictionary, drop_kind: String, drop_index: int) -> void:
	if not hud_ref:
		return
	var player = hud_ref.get_parent()
	if not player or not player.weapon_manager:
		return
	var wm = player.weapon_manager
	var tinv = player.tactical_inv if ("tactical_inv" in player) else null

	var kind: String = str(data.get("kind", ""))
	var src: String = str(data.get("source", ""))

	if kind == "weapon":
		var wid: String = str(data.get("weapon_id", ""))
		if drop_kind == "weapon_slot":
			if not wm.is_weapon_slot_unlocked(drop_index):
				return
			if src == "slot":
				var from_idx: int = int(data.get("slot_idx", -1))
				if from_idx >= 0 and from_idx != drop_index:
					var tmp = wm.weapon_slots[drop_index]
					wm.weapon_slots[drop_index] = wm.weapon_slots[from_idx]
					wm.weapon_slots[from_idx] = tmp
					if wm.current_weapon_idx == from_idx:
						wm.current_weapon_idx = drop_index
					elif wm.current_weapon_idx == drop_index:
						wm.current_weapon_idx = from_idx
					wm.current_weapon = wm.weapon_slots[wm.current_weapon_idx]
					wm.set_active_model_visible(wm.current_weapon_idx)
					wm.emit_ammo_state()
					wm.emit_slots_state()
			else:
				wm.assign_weapon_to_slot(wid, drop_index)
		elif drop_kind == "weapon_stash" and src == "slot":
			var from_idx: int = int(data.get("slot_idx", -1))
			if from_idx >= 0:
				wm.unequip_weapon_slot(from_idx)
	elif kind == "gear" and tinv:
		if drop_kind == "gear_slot":
			if src == "slot":
				var from_g: int = int(data.get("gear_idx", -1))
				tinv.move_quick_slot_to_quick_slot(from_g, drop_index)
			elif src == "stash":
				var stash_i: int = int(data.get("stash_idx", -1))
				tinv.move_stash_to_quick_slot(stash_i, drop_index)
		elif drop_kind == "gear_stash" and src == "slot":
			var from_g2: int = int(data.get("gear_idx", -1))
			tinv.move_quick_slot_to_stash(from_g2)
		if player.has_method("sync_tactical_inventory_state"):
			player.sync_tactical_inventory_state()

	refresh()

func refresh() -> void:
	if not hud_ref:
		return
	var player = hud_ref.get_parent()
	if not player or not player.weapon_manager:
		return
	var wm = player.weapon_manager
	var tinv = player.tactical_inv if ("tactical_inv" in player) else null

	for c in quickbar_row.get_children():
		c.queue_free()
	for c in weapons_stash_grid.get_children():
		c.queue_free()
	for c in gear_stash_grid.get_children():
		c.queue_free()

	if melee_info_label and wm.melee_slot:
		melee_info_label.text = "[V] %s (%d)" % [wm.melee_slot.name.to_upper(), int(wm.melee_slot.damage)]

	# Perks summary strip
	if perks_strip_label and tinv:
		var perk_tags: Array[String] = []
		for pid in TacticalInvScript.PERK_ORDER:
			var lv: int = tinv.get_perk_level(pid)
			if lv > 0:
				var pinfo: Dictionary = TacticalInvScript.PERKS_DB[pid]
				perk_tags.append("%s %s Ур.%d" % [pinfo["icon"], pinfo["name"], lv])
		if perk_tags.is_empty():
			perks_strip_label.text = "⭐ Перки: пока не куплены — откройте вкладку «ПЕРКИ» в Магазине [B]"
		else:
			perks_strip_label.text = "⭐ Активные перки: " + "  |  ".join(perk_tags)

	# 1. Build ALL 10 EFT Drag-and-Drop Quick Slots [1]..[5] (Weapons) & [6]..[0] (Gear)
	var slot_keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
	for idx in range(10):
		var key_str: String = slot_keys[idx]
		var slot_box := DragSlotPanel.new()
		slot_box.name = "InvQuickSlot_%s" % key_str
		slot_box.inv_ui = self
		slot_box.custom_minimum_size = Vector2(98, 86)
		slot_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quickbar_row.add_child(slot_box)

		var inner := Control.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_box.add_child(inner)

		var num_bg := ColorRect.new()
		num_bg.color = Color(0.14, 0.15, 0.17, 0.96)
		num_bg.size = Vector2(20, 18)
		num_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(num_bg)

		var num_lbl := Label.new()
		num_lbl.text = key_str
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num_lbl.size = Vector2(20, 18)
		num_lbl.add_theme_font_size_override("font_size", 11)
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_bg.add_child(num_lbl)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 4; vb.offset_right = -4; vb.offset_top = 18; vb.offset_bottom = -4
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 2)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(vb)

		var name_lbl := Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(name_lbl)

		var sub_lbl := Label.new()
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.add_theme_font_size_override("font_size", 10)
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(sub_lbl)

		if idx < 5:
			slot_box.drop_kind = "weapon_slot"
			slot_box.drop_index = idx
			var unlocked: bool = wm.is_weapon_slot_unlocked(idx)
			slot_box.is_locked = not unlocked
			var w: Weapon = wm.weapon_slots[idx] if idx < wm.weapon_slots.size() else null
			var is_active: bool = unlocked and (idx == wm.current_weapon_idx) and w != null

			if not unlocked:
				slot_box.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.05, 0.06, 0.85), Color(0.42, 0.24, 0.22, 0.72), 1, 0))
				num_lbl.add_theme_color_override("font_color", Color(0.65, 0.40, 0.38))
				name_lbl.text = "🔒 ЗАКРЫТ"
				name_lbl.add_theme_color_override("font_color", Color(0.66, 0.44, 0.42))
				sub_lbl.text = "$600 в маг."
				sub_lbl.add_theme_color_override("font_color", Color(0.55, 0.48, 0.36))
			elif w != null:
				slot_box.drag_payload = {"kind": "weapon", "source": "slot", "slot_idx": idx, "weapon_id": w.weapon_id, "label": "🔫 " + w.name.to_upper()}
				slot_box.mouse_default_cursor_shape = Control.CURSOR_DRAG
				var brd: Color = Color(0.95, 0.78, 0.34) if is_active else Color(0.56, 0.54, 0.46)
				slot_box.add_theme_stylebox_override("panel", _make_box(Color(0.13, 0.13, 0.11, 0.96) if is_active else Color(0.09, 0.10, 0.12, 0.95), brd, 2 if is_active else 1, 0))
				num_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.38))
				name_lbl.text = w.name.to_upper()
				name_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86))
				sub_lbl.text = "%d / %d" % [w.current_ammo, wm.get_reserve_ammo(w)]
				sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.78, 0.82))
			else:
				slot_box.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.07, 0.08, 0.92), Color(0.30, 0.32, 0.36), 1, 0))
				num_lbl.add_theme_color_override("font_color", Color(0.62, 0.64, 0.68))
				name_lbl.text = "ПУСТО"
				name_lbl.add_theme_color_override("font_color", Color(0.42, 0.44, 0.48))
				sub_lbl.text = "перетащите"
				sub_lbl.add_theme_color_override("font_color", Color(0.36, 0.38, 0.42))
		else:
			var g_idx: int = idx - 5
			slot_box.drop_kind = "gear_slot"
			slot_box.drop_index = g_idx
			var entry = tinv.get_slot_entry(g_idx) if tinv else null
			if entry is Dictionary:
				var iid: String = str(entry["id"])
				var info: Dictionary = TacticalInvScript.get_item_info(iid)
				var acc: Color = info.get("accent", Color(0.56, 0.84, 0.98))
				var u_max: int = int(info.get("uses_per_item", 1))
				var qty_str: String = "%d/%d исп." % [int(entry.get("uses", u_max)), u_max] if u_max > 1 else "x%d / %d" % [int(entry["count"]), int(info.get("max_stack", 1))]
				slot_box.drag_payload = {"kind": "gear", "source": "slot", "gear_idx": g_idx, "item_id": iid, "label": "🧰 %s (%s)" % [str(info.get("short", iid)), qty_str]}
				slot_box.mouse_default_cursor_shape = Control.CURSOR_DRAG
				slot_box.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.11, 0.14, 0.95), acc, 1, 0))
				num_lbl.add_theme_color_override("font_color", acc)
				name_lbl.text = str(info.get("short", iid.to_upper()))
				name_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
				sub_lbl.text = qty_str
				sub_lbl.add_theme_color_override("font_color", acc.lightened(0.22))
			else:
				slot_box.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.07, 0.085, 0.88), Color(0.26, 0.34, 0.42), 1, 0))
				num_lbl.add_theme_color_override("font_color", Color(0.54, 0.72, 0.86))
				name_lbl.text = "ПУСТО"
				name_lbl.add_theme_color_override("font_color", Color(0.42, 0.48, 0.54))
				sub_lbl.text = "предмет"
				sub_lbl.add_theme_color_override("font_color", Color(0.36, 0.42, 0.48))

	# 2. Populate Owned Weapons Stash (Draggable Cards — NO Slot Buttons!)
	for w in wm.weapons:
		var equipped_idx: int = wm.get_slot_index_for_weapon(w)
		var card := DragSlotPanel.new()
		card.inv_ui = self
		card.custom_minimum_size = Vector2(0, 68)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.drag_payload = {
			"kind": "weapon",
			"source": "slot" if equipped_idx >= 0 else "stash",
			"slot_idx": equipped_idx,
			"weapon_id": w.weapon_id,
			"label": "🔫 " + w.name.to_upper()
		}
		card.mouse_default_cursor_shape = Control.CURSOR_DRAG
		card.add_theme_stylebox_override("panel", _make_box(
			Color(0.10, 0.11, 0.12) if equipped_idx >= 0 else Color(0.07, 0.08, 0.09),
			Color(0.76, 0.64, 0.38) if equipped_idx >= 0 else Color(0.32, 0.34, 0.38), 1, 8
		))
		weapons_stash_grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 3)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cv)

		var top_r := HBoxContainer.new()
		top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(top_r)

		var w_lbl := Label.new()
		w_lbl.text = w.name.to_upper()
		w_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		w_lbl.add_theme_font_size_override("font_size", 13)
		w_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82))
		w_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_r.add_child(w_lbl)

		var badge := Label.new()
		badge.text = ("СЛОТ [%d]" % (equipped_idx + 1)) if equipped_idx >= 0 else "НА СКЛАДЕ"
		badge.add_theme_font_size_override("font_size", 10)
		badge.add_theme_color_override("font_color", Color(0.96, 0.80, 0.36) if equipped_idx >= 0 else Color(0.52, 0.56, 0.62))
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_r.add_child(badge)

		var det := Label.new()
		det.text = "Урон: %d  |  Патроны: %d / %d  •  [Тяните в слот 1–5]" % [int(w.damage), w.current_ammo, wm.get_reserve_ammo(w)]
		det.add_theme_font_size_override("font_size", 10)
		det.add_theme_color_override("font_color", Color(0.68, 0.72, 0.76))
		det.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(det)

	# 3. Populate Tactical Gear Stash (Draggable Cards for Overflow/Stored Consumables & Gadgets)
	if tinv:
		if tinv.stash.is_empty():
			var empty_l := Label.new()
			empty_l.text = "Склад снаряжения пуст.\nПокупайте Бинты, АИ-2, Grizzly, Гранаты,\nМины и Артмаяки в Магазине [B]!"
			empty_l.add_theme_font_size_override("font_size", 11)
			empty_l.add_theme_color_override("font_color", Color(0.52, 0.58, 0.64))
			gear_stash_grid.add_child(empty_l)
		else:
			for si in range(tinv.stash.size()):
				var st_entry: Dictionary = tinv.stash[si]
				var iid: String = str(st_entry["id"])
				var info: Dictionary = TacticalInvScript.get_item_info(iid)
				var acc: Color = info.get("accent", Color(0.56, 0.84, 0.98))
				var u_max: int = int(info.get("uses_per_item", 1))
				var qty_s: String = "%d/%d исп." % [int(st_entry.get("uses", u_max)), u_max] if u_max > 1 else "x%d" % int(st_entry["count"])

				var gcard := DragSlotPanel.new()
				gcard.inv_ui = self
				gcard.custom_minimum_size = Vector2(0, 62)
				gcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				gcard.drag_payload = {"kind": "gear", "source": "stash", "stash_idx": si, "item_id": iid, "label": "🧰 %s (%s)" % [str(info.get("short", iid)), qty_s]}
				gcard.mouse_default_cursor_shape = Control.CURSOR_DRAG
				gcard.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.09, 0.11), acc.darkened(0.2), 1, 7))
				gear_stash_grid.add_child(gcard)

				var gv := VBoxContainer.new()
				gv.add_theme_constant_override("separation", 2)
				gv.mouse_filter = Control.MOUSE_FILTER_IGNORE
				gcard.add_child(gv)

				var gn := Label.new()
				gn.text = "%s (%s)" % [str(info.get("name", iid)), qty_s]
				gn.add_theme_font_size_override("font_size", 11)
				gn.add_theme_color_override("font_color", Color(0.94, 0.95, 0.96))
				gn.mouse_filter = Control.MOUSE_FILTER_IGNORE
				gv.add_child(gn)

				var gh := Label.new()
				gh.text = "Тяните в любой слот [6–0]"
				gh.add_theme_font_size_override("font_size", 10)
				gh.add_theme_color_override("font_color", acc)
				gh.mouse_filter = Control.MOUSE_FILTER_IGNORE
				gv.add_child(gh)

static func _make_box(bg: Color, border: Color, bw: int = 1, pad: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_top = bw
	sb.border_width_right = bw
	sb.border_width_bottom = bw
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb
