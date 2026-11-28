class_name TacticalGadgets
extends Node

# High-Detail 3D Models + Live World Entities for All 8 Tactical Consumables & Gadgets:
# - bandage, ai2, grizzly (1 slot, 4 uses, +70 HP, 5s), vodka
# - frag_f1 (ricochet frag grenade), smoke_rdg2 (14s LOS-blocking smoke, FLIR-transparent!),
#   mine_mon50 (laser claymore mine), artillery_beacon (red smoke + 5-shell artillery strike!)

const VFXFactoryScript = preload("res://scripts/effects/vfx_factory.gd")

static func _m(col: Color, met: float = 0.25, rough: float = 0.55) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = met
	mat.roughness = rough
	return mat

static func _box(p: Node3D, n: String, sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	p.add_child(mi)
	return mi

static func _cyl(p: Node3D, n: String, tr: float, br: float, h: float, pos: Vector3, mat: Material, segs: int = 12, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var cm := CylinderMesh.new()
	cm.top_radius = tr
	cm.bottom_radius = br
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	p.add_child(mi)
	return mi

# Shared 3D Item Model Factory (used in First-Person Hands, World Projectiles, Shop & Handbook!)
static func create_item_model(item_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "ItemModel_" + item_id

	match item_id:
		"bandage":
			var m_wrap := _m(Color(0.92, 0.90, 0.85), 0.02, 0.88)
			var m_stripe := _m(Color(0.76, 0.16, 0.14), 0.05, 0.72)
			_cyl(root, "Roll", 0.055, 0.055, 0.095, Vector3.ZERO, m_wrap, 14, Vector3(0, 0, 90))
			_cyl(root, "Core", 0.024, 0.024, 0.098, Vector3.ZERO, _m(Color(0.65, 0.62, 0.56), 0.0, 0.95), 10, Vector3(0, 0, 90))
			_box(root, "LabelBand", Vector3(0.032, 0.114, 0.114), Vector3.ZERO, m_stripe)
		"ai2":
			# Iconic Soviet Orange AI-2 Medkit Plastic Case
			var m_org := _m(Color(0.96, 0.44, 0.08), 0.12, 0.36)
			var m_white := _m(Color(0.95, 0.95, 0.94), 0.05, 0.45)
			var m_latch := _m(Color(0.18, 0.18, 0.20), 0.6, 0.4)
			_box(root, "CaseBody", Vector3(0.11, 0.036, 0.125), Vector3.ZERO, m_org)
			_box(root, "CaseRib", Vector3(0.114, 0.008, 0.128), Vector3(0, 0.002, 0), _m(Color(0.82, 0.32, 0.04), 0.12, 0.42))
			_box(root, "CrossH", Vector3(0.044, 0.004, 0.014), Vector3(0, 0.019, 0), m_white)
			_box(root, "CrossV", Vector3(0.014, 0.004, 0.044), Vector3(0, 0.019, 0), m_white)
			_box(root, "Latch", Vector3(0.026, 0.014, 0.012), Vector3(0, 0.0, -0.064), m_latch)
		"grizzly":
			# Heavy Escape-from-Tarkov Grizzly First Aid Trauma Bag (rugged red-orange nylon + black straps + big white cross!)
			var m_bag := _m(Color(0.84, 0.24, 0.12), 0.06, 0.78)
			var m_trim := _m(Color(0.12, 0.13, 0.14), 0.18, 0.75)
			var m_white := _m(Color(0.96, 0.96, 0.95), 0.04, 0.55)
			var m_zip := _m(Color(0.75, 0.76, 0.78), 0.85, 0.28)
			_box(root, "BagMain", Vector3(0.24, 0.16, 0.15), Vector3.ZERO, m_bag)
			_box(root, "FrontPocket", Vector3(0.20, 0.11, 0.035), Vector3(0, -0.01, -0.082), m_bag)
			_box(root, "StrapL", Vector3(0.028, 0.168, 0.158), Vector3(-0.075, 0, 0), m_trim)
			_box(root, "StrapR", Vector3(0.028, 0.168, 0.158), Vector3(0.075, 0, 0), m_trim)
			_box(root, "HandleTop", Vector3(0.10, 0.018, 0.022), Vector3(0, 0.095, 0), m_trim)
			_box(root, "ZipLine", Vector3(0.242, 0.010, 0.012), Vector3(0, 0.055, -0.072), m_zip)
			_box(root, "CrossH", Vector3(0.072, 0.022, 0.008), Vector3(0, -0.006, -0.102), m_white)
			_box(root, "CrossV", Vector3(0.022, 0.072, 0.008), Vector3(0, -0.006, -0.102), m_white)
		"vodka":
			var m_gl := StandardMaterial3D.new()
			m_gl.albedo_color = Color(0.76, 0.90, 0.96, 0.74)
			m_gl.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_gl.roughness = 0.08
			var m_lbl := _m(Color(0.92, 0.88, 0.74), 0.05, 0.65)
			var m_cap := _m(Color(0.84, 0.16, 0.14), 0.45, 0.35)
			_cyl(root, "Bottle", 0.038, 0.038, 0.17, Vector3(0, -0.02, 0), m_gl, 12)
			_cyl(root, "Neck", 0.016, 0.034, 0.08, Vector3(0, 0.095, 0), m_gl, 10)
			_cyl(root, "Cap", 0.018, 0.018, 0.026, Vector3(0, 0.145, 0), m_cap, 10)
			_cyl(root, "Label", 0.040, 0.040, 0.075, Vector3(0, -0.015, 0), m_lbl, 12)
		"frag_f1":
			# Soviet F-1 Pineapple Frag Grenade
			var m_grn := _m(Color(0.24, 0.32, 0.20), 0.55, 0.48)
			var m_fuse := _m(Color(0.42, 0.44, 0.40), 0.82, 0.32)
			var m_ring := _m(Color(0.84, 0.78, 0.42), 0.88, 0.26)
			var body := MeshInstance3D.new()
			var sp := SphereMesh.new(); sp.radius = 0.042; sp.height = 0.115; sp.radial_segments = 10; sp.rings = 6
			body.mesh = sp; body.material_override = m_grn
			root.add_child(body)
			_cyl(root, "Neck", 0.015, 0.020, 0.036, Vector3(0, 0.068, 0), m_fuse, 10)
			_box(root, "Spoon", Vector3(0.014, 0.085, 0.008), Vector3(0.032, 0.028, 0), m_fuse, Vector3(0, 0, -18))
			_cyl(root, "PinRing", 0.015, 0.015, 0.004, Vector3(-0.024, 0.074, 0), m_ring, 10, Vector3(90, 0, 0))
		"smoke_rdg2":
			# Soviet RDG-2 White/Olive Cylindrical Smoke Grenade
			var m_cyl := _m(Color(0.76, 0.78, 0.74), 0.18, 0.62)
			var m_band := _m(Color(0.18, 0.20, 0.22), 0.25, 0.65)
			var m_cap := _m(Color(0.32, 0.38, 0.26), 0.35, 0.52)
			_cyl(root, "Tube", 0.030, 0.030, 0.20, Vector3.ZERO, m_cyl, 12)
			_cyl(root, "Band", 0.0315, 0.0315, 0.035, Vector3(0, 0.02, 0), m_band, 12)
			_cyl(root, "CapTop", 0.031, 0.031, 0.022, Vector3(0, 0.10, 0), m_cap, 12)
			_cyl(root, "CapBot", 0.031, 0.031, 0.022, Vector3(0, -0.10, 0), m_cap, 12)
		"mine_mon50":
			# Curved Green MON-50 Directional Claymore Mine + Folding Legs + Red Aiming Slot
			var m_mine := _m(Color(0.24, 0.34, 0.20), 0.32, 0.56)
			var m_dark := _m(Color(0.14, 0.15, 0.16), 0.78, 0.36)
			var m_led := StandardMaterial3D.new()
			m_led.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m_led.albedo_color = Color(1.0, 0.15, 0.12)
			_box(root, "BodyCenter", Vector3(0.16, 0.11, 0.055), Vector3(0, 0.08, 0), m_mine)
			_box(root, "BodyL", Vector3(0.08, 0.11, 0.052), Vector3(-0.10, 0.08, -0.012), m_mine, Vector3(0, 14, 0))
			_box(root, "BodyR", Vector3(0.08, 0.11, 0.052), Vector3(0.10, 0.08, -0.012), m_mine, Vector3(0, -14, 0))
			_cyl(root, "DetL", 0.012, 0.014, 0.028, Vector3(-0.055, 0.148, 0), m_dark, 8)
			_cyl(root, "DetR", 0.012, 0.014, 0.028, Vector3(0.055, 0.148, 0), m_dark, 8)
			_box(root, "LaserEye", Vector3(0.024, 0.012, 0.010), Vector3(0, 0.142, -0.028), m_led)
			_box(root, "LegL", Vector3(0.012, 0.08, 0.012), Vector3(-0.07, 0.025, 0.02), m_dark, Vector3(18, 0, -16))
			_box(root, "LegR", Vector3(0.012, 0.08, 0.012), Vector3(0.07, 0.025, 0.02), m_dark, Vector3(18, 0, 16))
		"artillery_beacon":
			# Red Tactical Artillery Smoke Flare + Radio Antenna Cap
			var m_red := _m(Color(0.84, 0.16, 0.14), 0.35, 0.42)
			var m_blk := _m(Color(0.12, 0.13, 0.15), 0.75, 0.35)
			var m_glow := StandardMaterial3D.new()
			m_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m_glow.albedo_color = Color(1.0, 0.24, 0.18)
			_cyl(root, "Can", 0.036, 0.036, 0.16, Vector3.ZERO, m_red, 12)
			_cyl(root, "Collar", 0.040, 0.040, 0.028, Vector3(0, 0.072, 0), m_blk, 12)
			_cyl(root, "Antenna", 0.004, 0.005, 0.10, Vector3(0.018, 0.13, 0), m_blk, 6)
			_cyl(root, "BeaconLED", 0.012, 0.012, 0.012, Vector3(0, 0.092, 0), m_glow, 8)
		_:
			_box(root, "Fallback", Vector3(0.08, 0.08, 0.08), Vector3.ZERO, _m(Color(0.6, 0.6, 0.6)))

	return root

# =============================================================================
# THROWN PROJECTILES (F-1 Frag, RDG-2 Smoke, Artillery Beacon)
# =============================================================================
class ThrownGrenade extends Node3D:
	var item_id: String = "frag_f1"
	var velocity: Vector3 = Vector3.ZERO
	var gravity: float = 15.5
	var fuse_timer: float = 3.0
	var shooter: Node = null
	var weapon_manager: Node = null
	var exclude_rids: Array[RID] = []
	var visual: Node3D = null
	var spin_vel: Vector3 = Vector3.ZERO
	var triggered: bool = false
	var last_bounce_t: float = -1.0

	func _lib() -> Script:
		return ResourceLoader.load("res://scripts/weapons/tactical_gadgets.gd") as Script

	func init(iid: String, start_pos: Vector3, throw_vel: Vector3, shooter_node: Node, wm_node: Node) -> void:
		item_id = iid
		global_position = start_pos
		velocity = throw_vel
		shooter = shooter_node
		weapon_manager = wm_node
		fuse_timer = 3.0 if iid == "frag_f1" else (1.5 if iid == "smoke_rdg2" else 1.2)
		spin_vel = Vector3(randf_range(6.0, 12.0), randf_range(-8.0, 8.0), randf_range(5.0, 11.0))
		if shooter is CollisionObject3D:
			exclude_rids.append((shooter as CollisionObject3D).get_rid())
		visual = _lib().create_item_model(item_id)
		visual.scale = Vector3(1.4, 1.4, 1.4)
		add_child(visual)

	func _physics_process(delta: float) -> void:
		if triggered:
			return
		fuse_timer -= delta
		if fuse_timer <= 0.0:
			_trigger()
			return

		velocity.y -= gravity * delta
		var next_pos: Vector3 = global_position + velocity * delta
		if visual and velocity.length_squared() > 0.25:
			visual.rotation += spin_vel * delta

		var space_state := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(global_position, next_pos)
		q.exclude = exclude_rids
		q.collide_with_bodies = true
		var res := space_state.intersect_ray(q)
		if not res.is_empty():
			var n: Vector3 = res.normal.normalized()
			global_position = res.position + n * 0.06
			var spd: float = velocity.length()
			if spd > 1.2:
				velocity = velocity.bounce(n) * 0.44
				if n.y > 0.5:
					velocity.x *= 0.72
					velocity.z *= 0.72
				spin_vel *= 0.55
				var now_t: float = Time.get_ticks_msec() * 0.001
				if now_t - last_bounce_t > 0.14:
					last_bounce_t = now_t
					_lib()._play_3d(get_tree(), SoundEffects.create_tiger_ricochet_sound(), global_position, randf_range(1.25, 1.55), -6.5)
			else:
				velocity = Vector3.ZERO
				spin_vel = Vector3.ZERO
		else:
			if next_pos.y <= 0.08:
				next_pos.y = 0.08
				if absf(velocity.y) > 1.0:
					velocity.y = -velocity.y * 0.38
					velocity.x *= 0.65
					velocity.z *= 0.65
				else:
					velocity = Vector3.ZERO
			global_position = next_pos

	func _trigger() -> void:
		triggered = true
		set_physics_process(false)
		match item_id:
			"frag_f1":
				_detonate_frag()
			"smoke_rdg2":
				_deploy_smoke_cloud()
			"artillery_beacon":
				_deploy_artillery_strike()

	func _detonate_frag() -> void:
		var pos := global_position + Vector3(0, 0.2, 0)
		VFXFactoryScript.spawn_explosion(get_tree().root, pos, Vector3.UP, 1.35)
		_lib()._play_3d(get_tree(), SoundEffects.create_rpg_explosion_sound(), pos, randf_range(1.02, 1.16), 3.0)
		_lib().apply_blast_damage(get_tree(), pos, 460.0, 10.5, 5.5, shooter, weapon_manager)
		queue_free()

	func _deploy_smoke_cloud() -> void:
		var pos := Vector3(global_position.x, 0.12, global_position.z)
		_lib()._play_3d(get_tree(), SoundEffects.create_smoke_hiss_sound(), pos, 1.0, 1.0)
		var cloud := Node3D.new()
		cloud.name = "RDG2_SmokeCloud"
		cloud.add_to_group("smoke_cloud")
		cloud.set_meta("smoke_radius", 6.2)
		get_tree().root.add_child(cloud)
		cloud.global_position = pos

		# Dense volumetric billowing smoke (Layer 1 only — completely invisible in FLIR thermal Layer 3!)
		var p := CPUParticles3D.new()
		p.amount = 65
		p.lifetime = 3.2
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 2.6
		p.direction = Vector3(0, 1, 0)
		p.spread = 65.0
		p.gravity = Vector3(0, 0.35, 0)
		p.initial_velocity_min = 0.8
		p.initial_velocity_max = 2.2
		var spm := SphereMesh.new(); spm.radius = 1.65; spm.height = 3.3
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(0.84, 0.86, 0.88, 0.72)
		spm.material = smat
		p.mesh = spm
		cloud.add_child(p)

		var tw := cloud.create_tween()
		tw.tween_interval(14.0)
		tw.tween_callback(func():
			p.emitting = false
			cloud.remove_from_group("smoke_cloud")
		)
		tw.tween_interval(3.0)
		tw.tween_callback(cloud.queue_free)
		queue_free()

	func _deploy_artillery_strike() -> void:
		var target_center := Vector3(global_position.x, 0.12, global_position.z)
		_lib()._play_3d(get_tree(), SoundEffects.create_smoke_hiss_sound(), target_center, 1.15, 2.0)

		# Notify HUD of incoming friendly artillery barrage
		var hud := get_tree().root.find_child("HUD", true, false)
		if hud and hud.has_method("show_arena_toast"):
			hud.show_arena_toast("📡 АРТНАЛЁТ ПОДТВЕРЖДЁН — УДАР ЧЕРЕЗ 3.5 СЕК!")

		# Bright red beacon smoke & warning ring on ground
		var beacon := Node3D.new()
		get_tree().root.add_child(beacon)
		beacon.global_position = target_center
		var smoke := CPUParticles3D.new()
		smoke.amount = 34; smoke.lifetime = 2.2
		smoke.direction = Vector3(0, 1, 0); smoke.spread = 16.0
		smoke.initial_velocity_min = 3.0; smoke.initial_velocity_max = 5.0
		var sm := SphereMesh.new(); sm.radius = 0.45; sm.height = 0.90
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(0.96, 0.16, 0.12, 0.64)
		sm.material = smat; smoke.mesh = sm
		beacon.add_child(smoke)

		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new(); tm.inner_radius = 7.4; tm.outer_radius = 7.8
		ring.mesh = tm
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.albedo_color = Color(1.0, 0.22, 0.16, 0.72)
		ring.material_override = rmat
		beacon.add_child(ring)

		_lib().run_artillery_salvo(get_tree(), beacon, target_center, shooter, weapon_manager)
		queue_free()

static func run_artillery_salvo(tree: SceneTree, beacon: Node3D, center: Vector3, shooter: Node, wm: Node) -> void:
	var runner := Node.new()
	tree.root.add_child(runner)
	await tree.create_timer(2.4).timeout
	_play_3d(tree, SoundEffects.create_artillery_whistle_sound(), center + Vector3(0, 12.0, 0), 1.0, 4.0)
	await tree.create_timer(1.1).timeout
	for i in range(5):
		var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-6.8, 6.8), 0.0, randf_range(-6.8, 6.8))
		var hit_p := Vector3(clampf(center.x + off.x, -44.0, 44.0), 0.2, clampf(center.z + off.z, -44.0, 44.0))
		VFXFactoryScript.spawn_explosion(tree.root, hit_p, Vector3.UP, 2.15)
		_play_3d(tree, SoundEffects.create_rpg_explosion_sound(), hit_p, randf_range(0.76, 0.94), 5.5)
		apply_blast_damage(tree, hit_p, 760.0, 11.5, 6.0, shooter, wm)
		if i < 4:
			await tree.create_timer(0.45).timeout
	if is_instance_valid(beacon):
		beacon.queue_free()
	runner.queue_free()

# =============================================================================
# DEPLOYED DIRECTIONAL CLAYMORE MINE (MON-50)
# =============================================================================
class ClaymoreMine extends Node3D:
	var shooter: Node = null
	var weapon_manager: Node = null
	var armed: bool = false
	var arm_timer: float = 0.65
	var detonated: bool = false
	var laser_l: MeshInstance3D = null
	var laser_r: MeshInstance3D = null

	func _lib() -> Script:
		return ResourceLoader.load("res://scripts/weapons/tactical_gadgets.gd") as Script

	func init(pos: Vector3, yaw: float, shooter_node: Node, wm_node: Node) -> void:
		add_to_group("player_mine")
		shooter = shooter_node
		weapon_manager = wm_node
		global_position = pos
		rotation.y = yaw
		var mdl: Node3D = _lib().create_item_model("mine_mon50")
		mdl.scale = Vector3(1.55, 1.55, 1.55)
		add_child(mdl)

		# Dual red laser tripwire beams fanning forward (-Z)
		var lmat := StandardMaterial3D.new()
		lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lmat.albedo_color = Color(1.0, 0.14, 0.10, 0.78)
		lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for sgn in [-1.0, 1.0]:
			var bm := MeshInstance3D.new()
			var cm := CylinderMesh.new(); cm.top_radius = 0.008; cm.bottom_radius = 0.008; cm.height = 4.2
			bm.mesh = cm; bm.material_override = lmat
			bm.position = Vector3(sgn * 0.72, 0.22, -2.0)
			bm.rotation_degrees = Vector3(90.0, sgn * -20.0, 0.0)
			bm.visible = false
			add_child(bm)
			if sgn < 0.0: laser_l = bm
			else: laser_r = bm

		_lib()._play_3d(get_tree(), SoundEffects.create_turret_deploy_sound(), pos, 1.25, -1.0)

	func _physics_process(delta: float) -> void:
		if detonated:
			return
		if not armed:
			arm_timer -= delta
			if arm_timer <= 0.0:
				armed = true
				if laser_l: laser_l.visible = true
				if laser_r: laser_r.visible = true
			return

		var fwd: Vector3 = -global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		for e in get_tree().get_nodes_in_group("enemy"):
			if not is_instance_valid(e) or not (e is Node3D) or e.is_in_group("mi24_boss"):
				continue
			if "is_dead" in e and bool(e.get("is_dead")):
				continue
			var diff: Vector3 = (e as Node3D).global_position - global_position
			diff.y = 0.0
			var d: float = diff.length()
			if d <= 4.6 and (d <= 1.5 or fwd.dot(diff.normalized()) >= 0.45):
				detonate()
				return

	func detonate() -> void:
		if detonated:
			return
		detonated = true
		var blast_pt: Vector3 = global_position + (-global_transform.basis.z) * 1.4 + Vector3(0, 0.4, 0)
		VFXFactoryScript.spawn_explosion(get_tree().root, blast_pt, Vector3.UP, 1.45)
		_lib()._play_3d(get_tree(), SoundEffects.create_rpg_explosion_sound(), blast_pt, 1.12, 3.0)
		_lib().apply_blast_damage(get_tree(), blast_pt, 520.0, 9.2, 4.5, shooter, weapon_manager)
		queue_free()

# Shared AoE Damage Helper (supports Infantry, Shields, Turrets, Busik, Tiger I, Mi-24 & Player Sapper perk!)
static func apply_blast_damage(tree: SceneTree, pos: Vector3, max_dmg: float, radius: float, self_radius: float, shooter: Node, wm: Node) -> void:
	var hit_any := false
	for e in tree.get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node3D):
			continue
		if e.is_in_group("tiger_boss") and e.has_method("on_rpg_hit"):
			if e.on_rpg_hit(pos, Vector3.UP, null, max_dmg * 0.65, radius, "standard"):
				hit_any = true
			continue
		if e.is_in_group("mi24_boss") and e.has_method("on_rpg_hit"):
			if e.on_rpg_hit(pos, Vector3.UP, null, max_dmg * 0.80, radius, "standard"):
				hit_any = true
			continue
		if e.is_in_group("black_minivan") and e.has_method("on_bullet_hit"):
			if pos.distance_to((e as Node3D).global_position) <= radius:
				e.on_bullet_hit("front", max_dmg * 0.75, pos, Vector3.UP)
				hit_any = true
			continue
		var d: float = pos.distance_to((e as Node3D).global_position + Vector3(0, 0.8, 0))
		if d <= radius and e.has_method("take_damage"):
			var falloff: float = 1.0 if d <= 3.0 else lerpf(1.0, 0.30, clampf((d - 3.0) / maxf(0.1, radius - 3.0), 0.0, 1.0))
			e.take_damage(max_dmg * falloff, false)
			hit_any = true

	for tur in tree.get_nodes_in_group("enemy_turret"):
		if is_instance_valid(tur) and tur is Node3D and pos.distance_to((tur as Node3D).global_position) <= radius:
			if tur.has_method("take_damage"):
				tur.take_damage(max_dmg)
				hit_any = true

	if hit_any and is_instance_valid(wm):
		wm.hit_enemy.emit()

	if is_instance_valid(shooter) and shooter is Node3D:
		var pd: float = pos.distance_to((shooter as Node3D).global_position + Vector3(0, 0.9, 0))
		if pd <= self_radius and shooter.has_method("take_damage"):
			var sdmg: float = lerpf(42.0, 8.0, pd / maxf(0.1, self_radius))
			shooter.take_damage(sdmg, pos, true)
		if pd <= 26.0 and shooter.has_method("add_camera_shake"):
			shooter.add_camera_shake(lerpf(0.24, 0.04, pd / 26.0))

static func _play_3d(tree: SceneTree, stream: AudioStream, pos: Vector3, pitch: float = 1.0, vol_db: float = 0.0) -> void:
	if not stream or not tree or not tree.root:
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = vol_db
	p.max_distance = 80.0
	tree.root.add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)
