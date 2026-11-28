class_name TacticalInventory
extends RefCounted

# Unified Tactical Consumables/Gadgets Inventory (Quick Slots [6]..[0] + Stash)
# AND Persistent 6-Perk Progression System (survives death within the run!)

const ITEM_ORDER: Array[String] = [
	"bandage", "ai2", "grizzly", "vodka",
	"frag_f1", "smoke_rdg2", "mine_mon50", "artillery_beacon"
]

const ITEMS_DB: Dictionary = {
	"bandage": {
		"id": "bandage",
		"name": "Полевой бинт",
		"short": "БИНТ",
		"price": 25,
		"max_stack": 4,
		"uses_per_item": 1,
		"mode": "consume",
		"duration": 1.3,
		"heal": 20.0,
		"accent": Color(0.86, 0.90, 0.94),
		"desc": "Стерильный перевязочный пакет. Прерываемая анимация 1.3 сек, восстанавливает +20 HP. Стак до 4 шт. в одном слоте [6]–[0]."
	},
	"ai2": {
		"id": "ai2",
		"name": "Аптечка АИ-2",
		"short": "АИ-2",
		"price": 70,
		"max_stack": 2,
		"uses_per_item": 1,
		"mode": "consume",
		"duration": 2.5,
		"heal": 55.0,
		"accent": Color(0.96, 0.56, 0.22),
		"desc": "Армейская индивидуальная аптечка с обезболивающим. Прерываемая анимация 2.5 сек, лечит +55 HP. Стак до 2 шт. в слоте."
	},
	"grizzly": {
		"id": "grizzly",
		"name": "Аптечка Grizzly",
		"short": "GRIZZLY",
		"price": 185,
		"max_stack": 1,
		"uses_per_item": 4,
		"mode": "consume",
		"duration": 5.0,
		"heal": 70.0,
		"accent": Color(0.94, 0.30, 0.18),
		"desc": "Тяжёлый травматологический набор Grizzly. Влезает строго 1 шт. в слот, хватает на 4 применения (+70 HP за 5.0 сек прерываемой анимации каждое)."
	},
	"vodka": {
		"id": "vodka",
		"name": "Водка «Чекунец 67»",
		"short": "ВОДКА",
		"price": 67,
		"max_stack": 3,
		"uses_per_item": 1,
		"mode": "consume",
		"duration": 1.6,
		"heal": 6.5,
		"accent": Color(0.46, 0.78, 0.96),
		"desc": "Легендарная 40-градусная: прерываемый глоток 1.6 сек -> +6–7 HP, стамина x2 (300) и спринт x1.5 на 15 сек! Стак до 3 шт."
	},
	"frag_f1": {
		"id": "frag_f1",
		"name": "Граната Ф-1",
		"short": "Ф-1",
		"price": 45,
		"max_stack": 3,
		"uses_per_item": 1,
		"mode": "equip",
		"accent": Color(0.54, 0.76, 0.40),
		"desc": "Оборонительная осколочная граната Ф-1. Берётся в руки [ЛКМ — бросок, ПКМ — подкат]. Рикошетит от стен, взрыв через 3.0 сек (460 урона, пробивает щитовиков!)."
	},
	"smoke_rdg2": {
		"id": "smoke_rdg2",
		"name": "Дымовая РДГ-2",
		"short": "ДЫМ",
		"price": 35,
		"max_stack": 3,
		"uses_per_item": 1,
		"mode": "equip",
		"accent": Color(0.70, 0.74, 0.80),
		"desc": "Дымовая шашка РДГ-2. Создаёт плотное облако дыма на 14 сек — враги теряют видимость сквозь дым, а ты видишь их в тепловизор FLIR!"
	},
	"mine_mon50": {
		"id": "mine_mon50",
		"name": "Мина МОН-50",
		"short": "МОН-50",
		"price": 65,
		"max_stack": 3,
		"uses_per_item": 1,
		"mode": "equip",
		"accent": Color(0.92, 0.42, 0.24),
		"desc": "Направленная противопехотная мина с лазерным датчиком. Ставится на землю [ЛКМ] и детонирует (520 урона) при приближении пехоты, Клокера или Бусика!"
	},
	"artillery_beacon": {
		"id": "artillery_beacon",
		"name": "Артмаяк (Удар)",
		"short": "АРТ-УДАР",
		"price": 160,
		"max_stack": 2,
		"uses_per_item": 1,
		"mode": "equip",
		"accent": Color(0.98, 0.34, 0.34),
		"desc": "Красная сигнальная шашка вызова артиллерии. Бросок [ЛКМ/ПКМ] -> через 3.5 сек накрывает зону серией из 5 тяжёлых артразрывов с неба!"
	}
}

const PERK_ORDER: Array[String] = [
	"sleight_of_hand", "athlete", "sapper",
	"toughness", "field_medic", "steady_hand"
]

const PERKS_DB: Dictionary = {
	"sleight_of_hand": {
		"id": "sleight_of_hand",
		"name": "ЛОВКИЕ РУКИ",
		"icon": "⚡",
		"prices": [140, 260, 420],
		"desc": "Ускоряет перезарядку и смену оружия (+12% / +22% / +30%)."
	},
	"athlete": {
		"id": "athlete",
		"name": "АТЛЕТ",
		"icon": "🏃",
		"prices": [130, 240, 390],
		"desc": "Макс. выносливость (+25 / +50 / +80), скорость спринта и восстановление стамины."
	},
	"sapper": {
		"id": "sapper",
		"name": "САПЁР",
		"icon": "💣",
		"prices": [150, 270, 430],
		"desc": "Снижает урон от взрывов (-20% / -35% / -50%) и ускоряет бросок гранат/установку мин."
	},
	"toughness": {
		"id": "toughness",
		"name": "СТОЙКОСТЬ",
		"icon": "❤",
		"prices": [160, 290, 460],
		"desc": "Повышает макс. HP (+15 / +30 / +50) и сокращает нокдаун от Клокера (1.2с → 0.5с)."
	},
	"field_medic": {
		"id": "field_medic",
		"name": "ПОЛЕВОЙ МЕДИК",
		"icon": "✚",
		"prices": [140, 250, 400],
		"desc": "Ускоряет применение Бинта/АИ-2/Grizzly/Водки (-18% / -32% / -45%) и усиливает лечение (+15% / +25% / +35%)."
	},
	"steady_hand": {
		"id": "steady_hand",
		"name": "ТВЁРДАЯ РУКА",
		"icon": "🎯",
		"prices": [160, 280, 450],
		"desc": "Снижает отдачу и разброс (-10% / -18% / -25%), ускоряет вход в прицеливание (ADS)."
	}
}

# 5 universal quick slots corresponding to HUD keys [6], [7], [8], [9], [0]
var quick_slots: Array = [null, null, null, null, null]
# Overflow / storage stash for purchased consumables/gadgets
var stash: Array[Dictionary] = []
# Perk levels (0..3)
var perk_levels: Dictionary = {}

func _init() -> void:
	for pid in PERK_ORDER:
		perk_levels[pid] = 0

static func get_item_info(item_id: String) -> Dictionary:
	return ITEMS_DB.get(item_id, {})

static func make_entry(item_id: String, count: int = 1, uses: int = -1) -> Dictionary:
	var info: Dictionary = ITEMS_DB.get(item_id, {})
	var u_max: int = int(info.get("uses_per_item", 1))
	return {
		"id": item_id,
		"count": maxi(1, count),
		"uses": u_max if uses <= 0 else mini(uses, u_max)
	}

func add_item(item_id: String, amount: int = 1) -> bool:
	if not ITEMS_DB.has(item_id) or amount <= 0:
		return false
	var info: Dictionary = ITEMS_DB[item_id]
	var max_stk: int = int(info["max_stack"])
	var rem: int = amount

	# 1. Stack into matching quick slot first (only for multi-stack items)
	if max_stk > 1:
		for i in range(quick_slots.size()):
			if rem <= 0:
				break
			var cur = quick_slots[i]
			if cur is Dictionary and str(cur["id"]) == item_id:
				var space: int = max_stk - int(cur["count"])
				if space > 0:
					var add_n: int = mini(space, rem)
					cur["count"] = int(cur["count"]) + add_n
					rem -= add_n

	# 2. Place into first empty quick slot
	for i in range(quick_slots.size()):
		if rem <= 0:
			break
		if quick_slots[i] == null:
			var add_n: int = mini(max_stk, rem)
			quick_slots[i] = make_entry(item_id, add_n)
			rem -= add_n

	# 3. Overflow goes cleanly into Stash (merging into existing stash stacks when allowed)
	while rem > 0:
		var merged := false
		if max_stk > 1:
			for s_entry in stash:
				if str(s_entry["id"]) == item_id and int(s_entry["count"]) < max_stk:
					var add_n: int = mini(max_stk - int(s_entry["count"]), rem)
					s_entry["count"] = int(s_entry["count"]) + add_n
					rem -= add_n
					merged = true
					break
		if not merged:
			var add_n: int = mini(max_stk, rem)
			stash.append(make_entry(item_id, add_n))
			rem -= add_n
	return true

func consume_one_from_slot(slot_idx: int) -> Dictionary:
	if slot_idx < 0 or slot_idx >= quick_slots.size():
		return {}
	var entry = quick_slots[slot_idx]
	if not (entry is Dictionary):
		return {}
	var item_id: String = str(entry["id"])
	var info: Dictionary = ITEMS_DB.get(item_id, {})
	var u_max: int = int(info.get("uses_per_item", 1))
	if u_max > 1:
		entry["uses"] = int(entry.get("uses", u_max)) - 1
		if int(entry["uses"]) <= 0:
			entry["count"] = int(entry["count"]) - 1
			if int(entry["count"]) <= 0:
				quick_slots[slot_idx] = null
			else:
				entry["uses"] = u_max
	else:
		entry["count"] = int(entry["count"]) - 1
		if int(entry["count"]) <= 0:
			quick_slots[slot_idx] = null
	return info

func get_slot_entry(slot_idx: int):
	if slot_idx < 0 or slot_idx >= quick_slots.size():
		return null
	return quick_slots[slot_idx]

func get_total_item_count(item_id: String) -> int:
	var total: int = 0
	for s in quick_slots:
		if s is Dictionary and str(s["id"]) == item_id:
			total += int(s["count"])
	for st in stash:
		if str(st["id"]) == item_id:
			total += int(st["count"])
	return total

# Drag-and-Drop Operations
func move_stash_to_quick_slot(stash_idx: int, slot_idx: int) -> bool:
	if stash_idx < 0 or stash_idx >= stash.size() or slot_idx < 0 or slot_idx >= quick_slots.size():
		return false
	var src: Dictionary = stash[stash_idx]
	var dst = quick_slots[slot_idx]
	var item_id: String = str(src["id"])
	var max_stk: int = int(ITEMS_DB[item_id]["max_stack"])

	if dst == null:
		quick_slots[slot_idx] = src
		stash.remove_at(stash_idx)
		return true

	if dst is Dictionary and str(dst["id"]) == item_id and max_stk > 1:
		var space: int = max_stk - int(dst["count"])
		if space > 0:
			var mv: int = mini(space, int(src["count"]))
			dst["count"] = int(dst["count"]) + mv
			src["count"] = int(src["count"]) - mv
			if int(src["count"]) <= 0:
				stash.remove_at(stash_idx)
			return true

	# Swap different items between stash and quick slot
	quick_slots[slot_idx] = src
	stash[stash_idx] = dst
	return true

func move_quick_slot_to_quick_slot(from_idx: int, to_idx: int) -> bool:
	if from_idx == to_idx or from_idx < 0 or from_idx >= quick_slots.size() or to_idx < 0 or to_idx >= quick_slots.size():
		return false
	var src = quick_slots[from_idx]
	if src == null:
		return false
	var dst = quick_slots[to_idx]
	var item_id: String = str(src["id"])
	var max_stk: int = int(ITEMS_DB[item_id]["max_stack"])

	if dst is Dictionary and str(dst["id"]) == item_id and max_stk > 1:
		var space: int = max_stk - int(dst["count"])
		if space > 0:
			var mv: int = mini(space, int(src["count"]))
			dst["count"] = int(dst["count"]) + mv
			src["count"] = int(src["count"]) - mv
			if int(src["count"]) <= 0:
				quick_slots[from_idx] = null
			return true

	quick_slots[to_idx] = src
	quick_slots[from_idx] = dst
	return true

func move_quick_slot_to_stash(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= quick_slots.size():
		return false
	var src = quick_slots[slot_idx]
	if src == null:
		return false
	quick_slots[slot_idx] = null
	var item_id: String = str(src["id"])
	var max_stk: int = int(ITEMS_DB[item_id]["max_stack"])
	if max_stk > 1:
		for st in stash:
			if str(st["id"]) == item_id and int(st["count"]) < max_stk:
				var mv: int = mini(max_stk - int(st["count"]), int(src["count"]))
				st["count"] = int(st["count"]) + mv
				src["count"] = int(src["count"]) - mv
				if int(src["count"]) <= 0:
					return true
	if int(src["count"]) > 0:
		stash.append(src)
	return true

# =============================================================================
# PERK PROGRESSION HELPERS
# =============================================================================
func get_perk_level(perk_id: String) -> int:
	return int(perk_levels.get(perk_id, 0))

func get_perk_next_price(perk_id: String) -> int:
	var lv: int = get_perk_level(perk_id)
	if lv >= 3 or not PERKS_DB.has(perk_id):
		return -1
	var prices: Array = PERKS_DB[perk_id]["prices"]
	return int(prices[lv])

func upgrade_perk(perk_id: String) -> bool:
	if not PERKS_DB.has(perk_id):
		return false
	var lv: int = get_perk_level(perk_id)
	if lv >= 3:
		return false
	perk_levels[perk_id] = lv + 1
	return true

func max_all_perks() -> void:
	for pid in PERK_ORDER:
		perk_levels[pid] = 3

func get_reload_time_mult() -> float:
	match get_perk_level("sleight_of_hand"):
		1: return 0.88
		2: return 0.78
		3: return 0.70
		_: return 1.0

func get_bonus_max_stamina() -> float:
	match get_perk_level("athlete"):
		1: return 25.0
		2: return 50.0
		3: return 80.0
		_: return 0.0

func get_sprint_speed_mult() -> float:
	match get_perk_level("athlete"):
		1: return 1.06
		2: return 1.11
		3: return 1.16
		_: return 1.0

func get_stamina_regen_mult() -> float:
	match get_perk_level("athlete"):
		1: return 1.18
		2: return 1.35
		3: return 1.55
		_: return 1.0

func get_explosion_damage_mult() -> float:
	match get_perk_level("sapper"):
		1: return 0.80
		2: return 0.65
		3: return 0.50
		_: return 1.0

func get_gadget_speed_mult() -> float:
	match get_perk_level("sapper"):
		1: return 1.15
		2: return 1.30
		3: return 1.45
		_: return 1.0

func get_bonus_max_hp() -> float:
	match get_perk_level("toughness"):
		1: return 15.0
		2: return 30.0
		3: return 50.0
		_: return 0.0

func get_cloaker_stun_duration() -> float:
	match get_perk_level("toughness"):
		1: return 0.95
		2: return 0.72
		3: return 0.50
		_: return 1.20

func get_med_duration_mult() -> float:
	match get_perk_level("field_medic"):
		1: return 0.82
		2: return 0.68
		3: return 0.55
		_: return 1.0

func get_heal_mult() -> float:
	match get_perk_level("field_medic"):
		1: return 1.15
		2: return 1.25
		3: return 1.35
		_: return 1.0

func get_recoil_mult() -> float:
	match get_perk_level("steady_hand"):
		1: return 0.90
		2: return 0.82
		3: return 0.75
		_: return 1.0

func get_ads_speed_mult() -> float:
	match get_perk_level("steady_hand"):
		1: return 1.18
		2: return 1.32
		3: return 1.48
		_: return 1.0

func export_state() -> Dictionary:
	var qs_copy: Array = []
	for s in quick_slots:
		qs_copy.append(s.duplicate() if s is Dictionary else null)
	var st_copy: Array[Dictionary] = []
	for st in stash:
		st_copy.append(st.duplicate())
	return {
		"quick_slots": qs_copy,
		"stash": st_copy,
		"perk_levels": perk_levels.duplicate()
	}

func import_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	if data.has("quick_slots") and data["quick_slots"] is Array:
		var qs: Array = data["quick_slots"]
		for i in range(mini(5, qs.size())):
			quick_slots[i] = qs[i].duplicate() if qs[i] is Dictionary else null
	if data.has("stash") and data["stash"] is Array:
		stash.clear()
		for st in data["stash"]:
			if st is Dictionary:
				stash.append(st.duplicate())
	if data.has("perk_levels") and data["perk_levels"] is Dictionary:
		for pid in PERK_ORDER:
			perk_levels[pid] = int(data["perk_levels"].get(pid, 0))
