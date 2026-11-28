class_name RobotImpostorBoss
extends Node3D

# =============================================================================
# BOSS ENEMY: GIANT ROBOT-IMPOSTOR (ГИГАНТСКИЙ РОБОТ-ИМПОСТОР)
# - Towering ~5.3m mechanical Among Us Impostor warmachine with bolted crimson
#   iron armor, glowing scanning visor, twin-thruster reactor jetpack, rotary
#   plasma autocannon (right arm) & hydraulic impostor energy cleaver (left arm).
# - Modular Weakpoints & Mechanics:
#   1. LEGS (leg_l, leg_r): Destroying 1 leg visibly cripples & slows the boss
#      to ~41% speed with a limping gait; destroying BOTH legs collapses the
#      boss and COMPLETELY IMMOBILIZES it (0 movement, Jet Dash disabled!).
#   2. DESTRUCTION PATHS (Either kills the boss):
#      A) BACKPACK (backpack): Deal enough damage to the reactor jetpack on its
#         back with ANY weapon (bullets, snipers, MG, DShK, UGL, RPG, melee).
#      B) VISOR (visor): Hit the armored front visor 5 times with RPG-7 rockets
#         (or 3 times using PG-7VR Tandem Warhead!).
#   3. JET DASH (Реактивный рывок): Telegraphed windup -> high-speed blazing
#      afterburner charge -> skid recovery (exposing backpack when dodged!).
# - Thermal FLIR Ready: Hot fusion backpack core, twin nozzles, knee actuators,
#   rotary barrel & visor optic core glow bright in FLIR thermal scopes.
# =============================================================================

signal died(points: int)

const VFXFactoryScript = preload("res://scripts/effects/vfx_factory.gd")
const EnemyBulletScene: PackedScene = preload("res://scenes/enemy_bullet.tscn")

enum BossState {
	ACTIVE,
	JET_WINDUP,
	JET_DASH,
	JET_RECOVERY,
	MELTDOWN,
	DESTROYED
}

var boss_state: BossState = BossState.ACTIVE
var is_dead: bool = false
var is_preview_only: bool = false
var health: float = 9999.0 # Kept > 0 while alive so EnemySpawner tracks boss properly
var score_value: int = 580

# ==========================================
# MODULAR HITPOINTS & WEAKPOINT STATE
# ==========================================
const LEG_MAX_HP: float = 420.0
const BACKPACK_MAX_HP: float = 1100.0
const VISOR_MAX_INTEGRITY: int = 15 # Standard/Thermo RPG = -3 (5 shots); Tandem RPG = -5 (3 shots)

var leg_l_hp: float = LEG_MAX_HP
var leg_r_hp: float = LEG_MAX_HP
var leg_l_destroyed: bool = false
var leg_r_destroyed: bool = false

var backpack_hp: float = BACKPACK_MAX_HP
var visor_integrity: int = VISOR_MAX_INTEGRITY
var destroy_cause: String = "" # "backpack" or "visor"

# ==========================================
# MOVEMENT, AI & JET DASH STATE
# ==========================================
const BASE_MOVE_SPEED: float = 5.6
const SLOWED_MOVE_SPEED: float = 2.3
const BASE_TURN_SPEED: float = 2.05
const SLOWED_TURN_SPEED: float = 1.25
const IMMOBILIZED_TURN_SPEED: float = 0.28

const JET_WINDUP_DURATION: float = 0.95
const JET_DASH_SPEED_FULL: float = 24.5
const JET_DASH_SPEED_SLOWED: float = 16.5
const JET_DASH_DURATION_FULL: float = 0.74
const JET_DASH_DURATION_SLOWED: float = 0.56
const JET_RECOVERY_DURATION: float = 1.20

var player: Node3D = null
var move_speed: float = 0.0
var walk_phase: float = 0.0
var last_stomp_half: int = 0
var avoid_turn_bias: float = 1.0

# Jet Dash timers & tracking
var jet_cooldown: float = 5.5
var state_timer: float = 0.0
var dash_dir: Vector3 = Vector3.FORWARD
var dash_hit_player: bool = false

# Weapons (Rotary Plasma Autocannon & Impostor Blade Slam)
var gun_burst_timer: float = 2.2
var gun_burst_left: int = 0
var gun_shot_cd: float = 0.0
var gun_barrel_spin: float = 0.0

var melee_cooldown: float = 0.0
var melee_swing_t: float = 0.0
var melee_did_hit: bool = false

# Visual animation & recoil state
var body_sink_y: float = 0.0
var target_body_sink_y: float = 0.0
var body_pitch_offset: float = 0.0
var body_roll_offset: float = 0.0
var flinch_pitch: float = 0.0
var scanner_phase: float = 0.0
var meltdown_timer: float = 0.0
var meltdown_boom_cd: float = 0.0
var hud_sync_timer: float = 0.0
var wreck_aabb_registered: bool = false

# ==========================================
# SCENE / VISUAL / HITBOX / AUDIO NODES
# ==========================================
var model_root: Node3D = null
var body_pivot: Node3D = null
var left_leg_pivot: Node3D = null
var right_leg_pivot: Node3D = null
var right_arm_pivot: Node3D = null
var left_arm_pivot: Node3D = null
var rotary_barrels: Node3D = null
var gun_muzzle: Marker3D = null

var visor_glass_mesh: MeshInstance3D = null
var visor_scanner_eye: MeshInstance3D = null
var visor_crack_1: Node3D = null
var visor_crack_2: Node3D = null
var visor_warning_light: OmniLight3D = null
var visor_sparks_fx: CPUParticles3D = null

var backpack_core_mesh: MeshInstance3D = null
var backpack_core_light: OmniLight3D = null
var backpack_smoke_fx: CPUParticles3D = null
var backpack_fire_fx: CPUParticles3D = null

var jet_flame_l: MeshInstance3D = null
var jet_flame_r: MeshInstance3D = null
var jet_light: OmniLight3D = null
var jet_trail_l: CPUParticles3D = null
var jet_trail_r: CPUParticles3D = null

var leg_smoke_l: CPUParticles3D = null
var leg_smoke_r: CPUParticles3D = null
var leg_sparks_l: CPUParticles3D = null
var leg_sparks_r: CPUParticles3D = null

var wreck_fire_light: OmniLight3D = null
var wreck_fire_audio: AudioStreamPlayer3D = null

var all_hitboxes: Array[StaticBody3D] = []
var own_rids: Array[RID] = []
var flying_debris: Array[Dictionary] = []

var audio_jet: AudioStreamPlayer3D = null
var audio_meltdown: AudioStreamPlayer3D = null

func _exit_tree() -> void:
	if audio_jet and is_instance_valid(audio_jet):
		audio_jet.stop()
	if audio_meltdown and is_instance_valid(audio_meltdown):
		audio_meltdown.stop()
	if wreck_fire_audio and is_instance_valid(wreck_fire_audio):
		wreck_fire_audio.stop()

func _ready() -> void:
	if is_preview_only:
		set_physics_process(false)
		_build_robot_model()
		return
	add_to_group("enemy")
	add_to_group("robot_impostor_boss")
	_build_robot_model()
	_setup_audio()
	_find_player()

	var bhud := _get_boss_hud()
	if bhud and bhud.has_method("show_boss"):
		bhud.show_boss()
	_push_hud_state()

static func create_preview() -> Node3D:
	var holder := Node3D.new()
	var mdl := create_preview_model()
	mdl.scale = Vector3(0.32, 0.32, 0.32)
	mdl.position = Vector3(0.0, -0.82, 0.0)
	mdl.rotation_degrees.y = 152.0
	holder.add_child(mdl)
	return holder

# ==========================================
# SHARED PROCEDURAL 3D MODEL BUILDER
# (Used by BOTH live Robot Impostor Boss AND Handbook 3D Preview!)
# Forward = -Z (Visor), Back = +Z (Jetpack Reactor), Left = -X, Right = +X
# ==========================================
static func _m(col: Color, met: float = 0.55, rough: float = 0.42) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = met
	mat.roughness = rough
	return mat

static func _em(col: Color, energy: float = 2.6) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.22
	return mat

static func _add_box(parent: Node3D, n: String, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _add_cyl(parent: Node3D, n: String, tr: float, br: float, h: float, pos: Vector3, mat: Material, segs: int = 14, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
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
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _add_capsule(parent: Node3D, n: String, r: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	cm.radial_segments = 22
	cm.rings = 8
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func create_preview_model() -> Node3D:
	var root := Node3D.new()
	root.name = "RobotImpostorModel"

	var m_armor_red := _m(Color(0.58, 0.11, 0.10), 0.72, 0.36)       # Heavy crimson-iron mech armor
	var m_armor_dark := _m(Color(0.32, 0.08, 0.08), 0.78, 0.42)      # Dark crimson reinforcement plates
	var m_steel := _m(Color(0.18, 0.20, 0.23), 0.88, 0.30)           # Gunmetal structural frame
	var m_joint := _m(Color(0.11, 0.12, 0.14), 0.82, 0.44)           # Dark hydraulic joints
	var m_piston := _m(Color(0.76, 0.62, 0.28), 0.92, 0.22)          # Brass/titanium hydraulic pistons
	var m_hazard := _m(Color(0.92, 0.72, 0.10), 0.35, 0.45)          # Warning hazard yellow
	var m_nozzle := _m(Color(0.20, 0.17, 0.16), 0.90, 0.34)          # Scorched thruster metal

	var m_visor_glass := StandardMaterial3D.new()
	m_visor_glass.albedo_color = Color(0.16, 0.62, 0.76)
	m_visor_glass.metallic = 0.78
	m_visor_glass.roughness = 0.08
	m_visor_glass.emission_enabled = true
	m_visor_glass.emission = Color(0.08, 0.34, 0.44)
	m_visor_glass.emission_energy_multiplier = 0.95

	var m_eye_red := _em(Color(1.0, 0.14, 0.10), 4.2)
	var m_core_glow := _em(Color(0.22, 0.86, 1.0), 3.4)
	var m_blade_glow := _em(Color(1.0, 0.22, 0.12), 2.8)
	var m_knee_glow := _em(Color(1.0, 0.62, 0.14), 2.0)

	# ---------------------------------------------------------
	# 1. BODY PIVOT (Main Oval Mech-Impostor Chassis, Visor, Backpack, Arms)
	# ---------------------------------------------------------
	var b_piv := Node3D.new()
	b_piv.name = "BodyPivot"
	root.add_child(b_piv)

	# Iconic towering Among Us oval chassis capsule
	_add_capsule(b_piv, "ChassisCore", 1.32, 3.65, Vector3(0, 3.42, 0), m_armor_red)
	# Heavy lower pelvic armor girdle & mechanical spine
	_add_cyl(b_piv, "WaistGirdle", 1.38, 1.30, 0.42, Vector3(0, 2.05, 0), m_steel, 18)
	_add_box(b_piv, "PelvisBlock", Vector3(1.65, 0.52, 1.25), Vector3(0, 1.72, 0), m_joint)
	_add_box(b_piv, "HazardBeltFront", Vector3(1.35, 0.20, 0.18), Vector3(0, 2.05, -1.28), m_hazard)
	_add_box(b_piv, "ChestPlateMain", Vector3(1.88, 1.15, 0.32), Vector3(0, 2.75, -1.20), m_armor_dark)
	# Bolted chest ribs & vent louvers
	for ri in range(3):
		var ry: float = 2.42 + float(ri) * 0.28
		_add_box(b_piv, "ChestVent_%d" % ri, Vector3(1.26, 0.10, 0.14), Vector3(0, ry, -1.35), m_steel)
	# Menacing robotic "impostor jaw" serrated grille right below visor!
	_add_box(b_piv, "JawBar", Vector3(1.56, 0.14, 0.22), Vector3(0, 3.22, -1.32), m_steel)
	for ti in range(5):
		var tx: float = -0.56 + float(ti) * 0.28
		_add_box(b_piv, "ImpostorTooth_%d" % ti, Vector3(0.11, 0.19, 0.10), Vector3(tx, 3.12, -1.42), m_piston)

	# Armored dome crest & twin comms antennae on head
	_add_box(b_piv, "HeadCrest", Vector3(0.76, 0.26, 1.55), Vector3(0, 5.18, 0.05), m_steel)
	_add_box(b_piv, "ArmoredBrow", Vector3(2.24, 0.22, 0.62), Vector3(0, 4.46, -1.16), m_steel, Vector3(12.0, 0, 0))
	_add_cyl(b_piv, "AntennaL", 0.03, 0.05, 0.95, Vector3(-0.78, 5.45, 0.35), m_steel, 8, Vector3(-12.0, 0, 8.0))
	_add_cyl(b_piv, "AntennaR", 0.03, 0.05, 0.70, Vector3(0.78, 5.32, 0.35), m_steel, 8, Vector3(-10.0, 0, -8.0))

	# Heavy Shoulder Pauldrons
	for sx in [-1.0, 1.0]:
		var tag: String = "L" if sx < 0.0 else "R"
		_add_box(b_piv, "ShoulderPauldron" + tag, Vector3(0.78, 0.96, 1.48), Vector3(sx * 1.55, 3.38, -0.05), m_armor_dark, Vector3(0, 0, sx * -14.0))
		_add_box(b_piv, "PauldronStripe" + tag, Vector3(0.82, 0.18, 1.15), Vector3(sx * 1.58, 3.74, -0.05), m_hazard, Vector3(0, 0, sx * -14.0))

	# ---------------------------------------------------------
	# 2. ICONIC ARMORED VISOR (Front -Z: 3 RPG / 2 Tandem Weakpoint!)
	# ---------------------------------------------------------
	var visor_grp := Node3D.new()
	visor_grp.name = "VisorGroup"
	visor_grp.position = Vector3(0, 3.85, -1.24)
	b_piv.add_child(visor_grp)

	# Heavy bolted steel outer bezel frame
	var v_frame := _add_capsule(visor_grp, "VisorFrame", 0.56, 2.08, Vector3(0, 0, 0.02), m_steel, Vector3(0, 0, 90.0))
	v_frame.scale = Vector3(1.0, 1.0, 0.58)

	# Thick curved ballistic visor glass
	var v_glass := _add_capsule(visor_grp, "VisorGlass", 0.45, 1.88, Vector3(0, 0, -0.08), m_visor_glass, Vector3(0, 0, 90.0))
	v_glass.scale = Vector3(1.0, 1.0, 0.62)

	# Menacing animated glowing crimson scanner eye inside visor!
	_add_box(visor_grp, "ScannerEye", Vector3(0.46, 0.16, 0.12), Vector3(0, 0.0, -0.34), m_eye_red)

	# Visor Crack Overlays (Stage 1 & Stage 2 — hidden until hit by RPG!)
	var m_crack := _em(Color(1.0, 0.36, 0.12), 2.8)
	var cr1 := Node3D.new()
	cr1.name = "VisorCrack1"
	cr1.visible = false
	visor_grp.add_child(cr1)
	_add_box(cr1, "C1A", Vector3(0.82, 0.045, 0.05), Vector3(-0.24, 0.08, -0.35), m_crack, Vector3(0, 0, 32.0))
	_add_box(cr1, "C1B", Vector3(0.55, 0.038, 0.05), Vector3(0.06, -0.14, -0.35), m_crack, Vector3(0, 0, -44.0))

	var cr2 := Node3D.new()
	cr2.name = "VisorCrack2"
	cr2.visible = false
	visor_grp.add_child(cr2)
	_add_box(cr2, "C2A", Vector3(1.05, 0.052, 0.06), Vector3(0.22, 0.05, -0.36), m_crack, Vector3(0, 0, -28.0))
	_add_box(cr2, "C2B", Vector3(0.76, 0.045, 0.06), Vector3(-0.35, -0.16, -0.36), m_crack, Vector3(0, 0, 56.0))
	_add_box(cr2, "C2C", Vector3(0.62, 0.045, 0.06), Vector3(0.0, 0.24, -0.36), m_crack, Vector3(0, 0, 12.0))

	# ---------------------------------------------------------
	# 3. GIANT JETPACK REACTOR BACKPACK (Rear +Z: Primary HP Weakpoint!)
	# ---------------------------------------------------------
	var bp_grp := Node3D.new()
	bp_grp.name = "BackpackGroup"
	bp_grp.position = Vector3(0, 3.12, 1.46)
	b_piv.add_child(bp_grp)

	# Armored outer shell of the iconic Among Us backpack
	_add_box(bp_grp, "BackpackMain", Vector3(1.88, 2.38, 0.94), Vector3(0, 0, 0), m_armor_dark)
	_add_box(bp_grp, "BackpackTopCap", Vector3(1.72, 0.24, 0.84), Vector3(0, 1.26, -0.02), m_steel)
	_add_box(bp_grp, "BackpackHazardTop", Vector3(1.66, 0.16, 0.12), Vector3(0, 1.02, 0.46), m_hazard)
	_add_box(bp_grp, "BackpackHazardBot", Vector3(1.66, 0.16, 0.12), Vector3(0, -0.96, 0.46), m_hazard)

	# Exposed glowing Fusion Core Cylinder in the center of the backpack (clear visual weakpoint!)
	_add_cyl(bp_grp, "BackpackCore", 0.44, 0.44, 1.42, Vector3(0, 0.04, 0.36), m_core_glow, 16)
	for ci in range(4):
		var cy: float = -0.45 + float(ci) * 0.30
		_add_box(bp_grp, "CoreCageRib_%d" % ci, Vector3(1.12, 0.08, 0.36), Vector3(0, cy, 0.44), m_steel)
	for sx in [-0.66, 0.66]:
		_add_cyl(bp_grp, "FuelCellPipe", 0.12, 0.12, 1.75, Vector3(sx, 0.05, 0.28), m_piston, 10)

	# Twin Heavy Jet Dash Thruster Nozzles (angled down-back +Z!)
	for side_i in [-1, 1]:
		var s_tag: String = "L" if side_i < 0 else "R"
		var nx: float = float(side_i) * 0.58
		var nozzle := _add_cyl(bp_grp, "ThrusterNozzle" + s_tag, 0.24, 0.36, 0.72, Vector3(nx, -1.24, 0.16), m_nozzle, 14, Vector3(-22.0, 0, 0))
		_add_cyl(nozzle, "NozzleRing", 0.39, 0.39, 0.12, Vector3(0, -0.28, 0), m_steel, 14)

		# Dynamic Afterburner Flame Cone (hidden unless winding up or dashing!)
		var flame := MeshInstance3D.new()
		flame.name = "JetFlame" + s_tag
		var fc := CylinderMesh.new()
		fc.top_radius = 0.30
		fc.bottom_radius = 0.04
		fc.height = 2.65
		fc.radial_segments = 12
		flame.mesh = fc
		flame.position = Vector3(0, -1.62, 0)
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.albedo_color = Color(1.0, 0.58, 0.16, 0.92)
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		flame.material_override = fmat
		flame.visible = false
		nozzle.add_child(flame)

		var inner_f := MeshInstance3D.new()
		var ifc := CylinderMesh.new()
		ifc.top_radius = 0.16
		ifc.bottom_radius = 0.02
		ifc.height = 1.75
		ifc.radial_segments = 10
		inner_f.mesh = ifc
		inner_f.position = Vector3(0, 0.32, 0)
		var ifmat := StandardMaterial3D.new()
		ifmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ifmat.albedo_color = Color(0.75, 0.92, 1.0, 0.96)
		ifmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ifmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		inner_f.material_override = ifmat
		flame.add_child(inner_f)

	# ---------------------------------------------------------
	# 4. RIGHT ARM: ROTARY PLASMA AUTOCANNON
	# ---------------------------------------------------------
	var r_arm := Node3D.new()
	r_arm.name = "RightWeaponArm"
	r_arm.position = Vector3(1.72, 2.75, -0.15)
	b_piv.add_child(r_arm)

	_add_cyl(r_arm, "ShoulderJointR", 0.34, 0.34, 0.48, Vector3(-0.15, 0.25, 0), m_joint, 12, Vector3(0, 0, 90.0))
	_add_box(r_arm, "WeaponReceiver", Vector3(0.54, 0.56, 1.48), Vector3(0.08, -0.12, -0.45), m_steel)
	_add_box(r_arm, "WeaponAmmoDrum", Vector3(0.42, 0.48, 0.58), Vector3(0.28, -0.46, -0.25), m_armor_dark)

	var barrels := Node3D.new()
	barrels.name = "RotaryBarrels"
	barrels.position = Vector3(0.08, -0.12, -1.72)
	r_arm.add_child(barrels)
	for bi in range(4):
		var ang: float = float(bi) * (TAU / 4.0)
		_add_cyl(barrels, "GunBarrel_%d" % bi, 0.065, 0.065, 1.38, Vector3(cos(ang) * 0.14, sin(ang) * 0.14, 0), m_steel, 8, Vector3(90.0, 0, 0))
	_add_cyl(barrels, "BarrelClamp", 0.24, 0.24, 0.14, Vector3(0, 0, -0.46), m_piston, 12, Vector3(90.0, 0, 0))

	var muz := Marker3D.new()
	muz.name = "GunMuzzle"
	muz.position = Vector3(0.08, -0.12, -2.52)
	r_arm.add_child(muz)

	# ---------------------------------------------------------
	# 5. LEFT ARM: HYDRAULIC IMPOSTOR ENERGY CLEAVER
	# ---------------------------------------------------------
	var l_arm := Node3D.new()
	l_arm.name = "LeftBladeArm"
	l_arm.position = Vector3(-1.72, 2.75, -0.10)
	b_piv.add_child(l_arm)

	_add_cyl(l_arm, "ShoulderJointL", 0.34, 0.34, 0.48, Vector3(0.15, 0.25, 0), m_joint, 12, Vector3(0, 0, 90.0))
	_add_box(l_arm, "ForearmL", Vector3(0.48, 0.50, 1.22), Vector3(-0.06, -0.18, -0.35), m_armor_dark)
	_add_box(l_arm, "BladeSpine", Vector3(0.16, 0.34, 1.65), Vector3(-0.08, -0.18, -1.55), m_steel)
	_add_box(l_arm, "BladeEdge", Vector3(0.07, 0.24, 1.58), Vector3(-0.08, -0.38, -1.62), m_blade_glow, Vector3(-5.0, 0, 0))

	# ---------------------------------------------------------
	# 6. ARTICULATED HYDRAULIC MECH LEGS (Left & Right Slow/Immobilize Weakpoints!)
	# ---------------------------------------------------------
	for side_i in [-1, 1]:
		var s_tag: String = "Left" if side_i < 0 else "Right"
		var leg_piv := Node3D.new()
		leg_piv.name = s_tag + "LegPivot"
		leg_piv.position = Vector3(float(side_i) * 0.82, 1.72, 0.0)
		root.add_child(leg_piv)

		# Armored thigh + exposed hydraulic cylinder
		_add_cyl(leg_piv, "ThighArmor", 0.44, 0.38, 0.84, Vector3(0, -0.34, 0), m_armor_red, 14)
		_add_cyl(leg_piv, "ThighPiston", 0.10, 0.10, 0.72, Vector3(float(side_i) * 0.32, -0.45, -0.18), m_piston, 10)
		# Glowing amber Knee Actuator Joint (draws the player's eye to shoot the legs!)
		_add_cyl(leg_piv, "KneeJoint", 0.36, 0.36, 0.64, Vector3(0, -0.82, -0.04), m_joint, 14, Vector3(0, 0, 90.0))
		_add_cyl(leg_piv, "KneeActuatorGlow", 0.20, 0.20, 0.70, Vector3(0, -0.82, -0.04), m_knee_glow, 12, Vector3(0, 0, 90.0))
		# Heavy shin armor + hazard band
		_add_box(leg_piv, "ShinArmor", Vector3(0.68, 0.78, 0.76), Vector3(0, -1.24, -0.02), m_steel)
		_add_box(leg_piv, "ShinHazard", Vector3(0.72, 0.14, 0.78), Vector3(0, -1.10, -0.02), m_hazard)
		# Massive Stomping Mech Boot + Twin Steel Toe Claws
		_add_box(leg_piv, "MechBoot", Vector3(0.88, 0.30, 1.26), Vector3(0, -1.57, -0.14), m_joint)
		for tx in [-0.24, 0.24]:
			_add_box(leg_piv, "ToeClaw", Vector3(0.22, 0.18, 0.42), Vector3(tx, -1.62, -0.82), m_steel, Vector3(14.0, 0, 0))

	return root

func _build_robot_model() -> void:
	model_root = create_preview_model()
	add_child(model_root)

	body_pivot = model_root.get_node_or_null("BodyPivot")
	left_leg_pivot = model_root.get_node_or_null("LeftLegPivot")
	right_leg_pivot = model_root.get_node_or_null("RightLegPivot")

	if body_pivot:
		right_arm_pivot = body_pivot.get_node_or_null("RightWeaponArm")
		left_arm_pivot = body_pivot.get_node_or_null("LeftBladeArm")
		if right_arm_pivot:
			rotary_barrels = right_arm_pivot.get_node_or_null("RotaryBarrels")
			gun_muzzle = right_arm_pivot.get_node_or_null("GunMuzzle") as Marker3D

		var visor_grp := body_pivot.get_node_or_null("VisorGroup")
		if visor_grp:
			visor_glass_mesh = visor_grp.get_node_or_null("VisorGlass") as MeshInstance3D
			visor_scanner_eye = visor_grp.get_node_or_null("ScannerEye") as MeshInstance3D
			visor_crack_1 = visor_grp.get_node_or_null("VisorCrack1")
			visor_crack_2 = visor_grp.get_node_or_null("VisorCrack2")

			visor_warning_light = OmniLight3D.new()
			visor_warning_light.light_color = Color(1.0, 0.18, 0.12)
			visor_warning_light.light_energy = 1.6
			visor_warning_light.omni_range = 7.5
			visor_warning_light.position = Vector3(0, 0, -0.55)
			visor_grp.add_child(visor_warning_light)

			visor_sparks_fx = _create_spark_emitter(Vector3(0, 0, -0.38))
			visor_grp.add_child(visor_sparks_fx)

		var bp_grp := body_pivot.get_node_or_null("BackpackGroup")
		if bp_grp:
			backpack_core_mesh = bp_grp.get_node_or_null("BackpackCore") as MeshInstance3D
			backpack_core_light = OmniLight3D.new()
			backpack_core_light.light_color = Color(0.24, 0.86, 1.0)
			backpack_core_light.light_energy = 2.4
			backpack_core_light.omni_range = 8.0
			backpack_core_light.position = Vector3(0, 0.05, 0.72)
			bp_grp.add_child(backpack_core_light)

			backpack_smoke_fx = _create_damage_smoke(Vector3(0, 0.55, 0.45), false)
			bp_grp.add_child(backpack_smoke_fx)

			backpack_fire_fx = _create_fire_emitter(Vector3(0, 0.20, 0.48))
			bp_grp.add_child(backpack_fire_fx)

			var noz_l := bp_grp.get_node_or_null("ThrusterNozzleL")
			var noz_r := bp_grp.get_node_or_null("ThrusterNozzleR")
			if noz_l:
				jet_flame_l = noz_l.get_node_or_null("JetFlameL") as MeshInstance3D
				jet_trail_l = _create_jet_trail(Vector3(0, -0.52, 0))
				noz_l.add_child(jet_trail_l)
			if noz_r:
				jet_flame_r = noz_r.get_node_or_null("JetFlameR") as MeshInstance3D
				jet_trail_r = _create_jet_trail(Vector3(0, -0.52, 0))
				noz_r.add_child(jet_trail_r)

			jet_light = OmniLight3D.new()
			jet_light.light_color = Color(1.0, 0.62, 0.20)
			jet_light.light_energy = 0.0
			jet_light.omni_range = 18.0
			jet_light.position = Vector3(0, -1.65, 0.55)
			jet_light.visible = false
			bp_grp.add_child(jet_light)

	if left_leg_pivot:
		leg_smoke_l = _create_damage_smoke(Vector3(0, -0.82, 0), false)
		leg_sparks_l = _create_spark_emitter(Vector3(0, -0.82, 0))
		left_leg_pivot.add_child(leg_smoke_l)
		left_leg_pivot.add_child(leg_sparks_l)

	if right_leg_pivot:
		leg_smoke_r = _create_damage_smoke(Vector3(0, -0.82, 0), false)
		leg_sparks_r = _create_spark_emitter(Vector3(0, -0.82, 0))
		right_leg_pivot.add_child(leg_smoke_r)
		right_leg_pivot.add_child(leg_sparks_r)

	# Modular Physical Hitboxes (NON-OVERLAPPING weakpoints so shots always register cleanly!)
	if not is_preview_only:
		if body_pivot:
			_add_hitbox(body_pivot, "visor", Vector3(2.26, 1.18, 0.90), Vector3(0, 3.85, -1.28))
			_add_hitbox(body_pivot, "backpack", Vector3(2.12, 2.58, 1.18), Vector3(0, 3.12, 1.56))
			_add_hitbox(body_pivot, "armor_body", Vector3(2.58, 3.16, 1.92), Vector3(0, 3.30, 0.0))
		if left_leg_pivot:
			_add_hitbox(left_leg_pivot, "leg_l", Vector3(1.12, 1.82, 1.38), Vector3(0, -0.85, -0.08))
		if right_leg_pivot:
			_add_hitbox(right_leg_pivot, "leg_r", Vector3(1.12, 1.82, 1.38), Vector3(0, -0.85, -0.08))

func _add_hitbox(parent: Node3D, zone_id: String, sz: Vector3, pos: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = "HB_" + zone_id
	sb.position = pos
	sb.collision_layer = 1 | 2 | 4
	sb.collision_mask = 0
	sb.add_to_group("robot_hitbox")
	sb.set_meta("robot_owner", self)
	sb.set_meta("hit_zone", zone_id)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	sb.add_child(col)
	parent.add_child(sb)
	all_hitboxes.append(sb)
	own_rids.append(sb.get_rid())
	return sb

func _create_damage_smoke(pos: Vector3, big: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.emitting = false
	p.local_coords = false
	p.amount = 30 if big else 18
	p.lifetime = 1.25 if big else 0.90
	p.direction = Vector3(0, 1.0, 0)
	p.spread = 26.0
	p.gravity = Vector3(0, 1.5, 0)
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 3.2
	var sm := QuadMesh.new()
	sm.size = Vector2(1.1, 1.1) if big else Vector2(0.68, 0.68)
	sm.material = VFXFactoryScript.create_soft_smoke_material(Color(0.14, 0.13, 0.13, 0.80))
	p.mesh = sm
	return p

func _create_fire_emitter(pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.emitting = false
	p.local_coords = false
	p.amount = 24
	p.lifetime = 0.55
	p.direction = Vector3(0, 1.0, 0.25)
	p.spread = 30.0
	p.gravity = Vector3(0, 2.2, 0)
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 4.0
	var sm := SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.48
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.45, 0.10, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.material = mat
	p.mesh = sm
	return p

func _create_spark_emitter(pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.emitting = false
	p.local_coords = false
	p.amount = 14
	p.lifetime = 0.42
	p.direction = Vector3(0, 0.4, -0.8)
	p.spread = 70.0
	p.gravity = Vector3(0, -14.0, 0)
	p.initial_velocity_min = 2.8
	p.initial_velocity_max = 6.8
	var bm := BoxMesh.new()
	bm.size = Vector3(0.055, 0.055, 0.22)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.82, 0.28)
	bm.material = mat
	p.mesh = bm
	return p

func _create_jet_trail(pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.emitting = false
	p.local_coords = false
	p.amount = 44
	p.lifetime = 0.72
	p.direction = Vector3(0, -0.4, 1.0)
	p.spread = 20.0
	p.gravity = Vector3(0, 1.8, 0)
	p.initial_velocity_min = 3.5
	p.initial_velocity_max = 7.5
	var qm := QuadMesh.new()
	qm.size = Vector2(0.95, 0.95)
	qm.material = VFXFactoryScript.create_soft_smoke_material(Color(1.0, 0.65, 0.26, 0.78))
	p.mesh = qm
	return p

func _setup_audio() -> void:
	audio_jet = AudioStreamPlayer3D.new()
	audio_jet.bus = "SFX"
	audio_jet.max_distance = 135.0
	audio_jet.unit_size = 24.0
	audio_jet.position = Vector3(0, 2.4, 1.4)
	add_child(audio_jet)

func _play_3d_sfx(stream: AudioStream, pos: Vector3, bus_name: String = "SFX", vol_db: float = 0.0, pitch: float = 1.0, max_dist: float = 120.0, unit_sz: float = 22.0) -> void:
	if not stream or not is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = bus_name
	p.stream = stream
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.max_distance = max_dist
	p.unit_size = unit_sz
	get_tree().root.add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)

func _find_player() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0 and is_instance_valid(players[0]):
		player = players[0] as Node3D

func _get_boss_hud() -> Node:
	if not is_instance_valid(player):
		_find_player()
	if is_instance_valid(player):
		var hud := player.get_node_or_null("HUD")
		if hud and hud.has_method("get_robot_boss_hud"):
			return hud.get_robot_boss_hud()
	return null

func is_immobilized() -> bool:
	return leg_l_destroyed and leg_r_destroyed

func is_slowed() -> bool:
	return (leg_l_destroyed or leg_r_destroyed) and not is_immobilized()

func _push_hud_state() -> void:
	var bhud := _get_boss_hud()
	if bhud and bhud.has_method("update_status"):
		bhud.update_status({
			"backpack_ratio": clampf(backpack_hp / BACKPACK_MAX_HP, 0.0, 1.0),
			"leg_l_ratio": 0.0 if leg_l_destroyed else clampf(leg_l_hp / LEG_MAX_HP, 0.0, 1.0),
			"leg_r_ratio": 0.0 if leg_r_destroyed else clampf(leg_r_hp / LEG_MAX_HP, 0.0, 1.0),
			"visor_integrity": visor_integrity,
			"visor_max": VISOR_MAX_INTEGRITY,
			"is_dashing": boss_state == BossState.JET_WINDUP or boss_state == BossState.JET_DASH,
			"is_immobilized": is_immobilized(),
			"is_slowed": is_slowed(),
		})

func _notify_toast(msg: String) -> void:
	if is_instance_valid(player):
		var hud := player.get_node_or_null("HUD")
		if hud and hud.has_method("show_arena_toast"):
			hud.show_arena_toast(msg)

# ==========================================
# MAIN PHYSICS, COMBAT & JET DASH LOOP
# ==========================================
func _physics_process(delta: float) -> void:
	var dt := minf(delta, 0.05)

	if not flying_debris.is_empty():
		_update_flying_debris(dt)

	if boss_state == BossState.DESTROYED:
		if wreck_fire_light and is_instance_valid(wreck_fire_light):
			wreck_fire_light.light_energy = randf_range(2.2, 4.2)
		return

	if boss_state == BossState.MELTDOWN:
		_process_meltdown(dt)
		return

	if not is_instance_valid(player):
		_find_player()
	if not is_instance_valid(player):
		return

	# Visor scanner animation & flinch recovery
	scanner_phase += dt * (7.5 if boss_state == BossState.JET_WINDUP else 2.8)
	if visor_scanner_eye and is_instance_valid(visor_scanner_eye):
		visor_scanner_eye.position.x = sin(scanner_phase) * 0.56
	if visor_warning_light and is_instance_valid(visor_warning_light):
		if boss_state == BossState.JET_WINDUP or boss_state == BossState.JET_DASH:
			visor_warning_light.light_energy = 3.6 + 2.4 * sin(scanner_phase * 2.5)
		else:
			visor_warning_light.light_energy = 1.4

	flinch_pitch = lerpf(flinch_pitch, 0.0, dt * 6.5)
	melee_cooldown = maxf(0.0, melee_cooldown - dt)
	jet_cooldown = maxf(0.0, jet_cooldown - dt)

	# State Machine
	match boss_state:
		BossState.ACTIVE:
			_set_jet_fx(false, 0.0)
			_process_active(dt)
		BossState.JET_WINDUP:
			_process_jet_windup(dt)
		BossState.JET_DASH:
			_process_jet_dash(dt)
		BossState.JET_RECOVERY:
			_process_jet_recovery(dt)

	_update_visual_animation(dt)

	hud_sync_timer += dt
	if hud_sync_timer >= 0.14:
		hud_sync_timer = 0.0
		_push_hud_state()

func _process_active(dt: float) -> void:
	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	var dist: float = to_p.length()
	var dir_to_p: Vector3 = to_p.normalized() if dist > 0.05 else -global_transform.basis.z
	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()

	var immobilized: bool = is_immobilized()
	var slowed: bool = is_slowed()

	# 1. Turning & Movement (Zero movement if BOTH legs destroyed!)
	if immobilized:
		move_speed = 0.0
		var angle_diff: float = fwd.signed_angle_to(dir_to_p, Vector3.UP)
		rotation.y += clampf(angle_diff, -IMMOBILIZED_TURN_SPEED * dt, IMMOBILIZED_TURN_SPEED * dt)
	else:
		var max_spd: float = SLOWED_MOVE_SPEED if slowed else BASE_MOVE_SPEED
		var turn_spd: float = SLOWED_TURN_SPEED if slowed else BASE_TURN_SPEED
		var steer_dir: Vector3 = _compute_avoidance_dir(dir_to_p, fwd) if dist > 5.0 else dir_to_p
		var angle_diff: float = fwd.signed_angle_to(steer_dir, Vector3.UP)
		rotation.y += clampf(angle_diff, -turn_spd * dt, turn_spd * dt)

		var want_move: bool = dist > 4.2 and absf(angle_diff) < 1.05
		var desired_spd: float = max_spd if want_move else 0.0
		move_speed = move_toward(move_speed, desired_spd, 8.5 * dt)

		if move_speed > 0.05:
			var step_vec: Vector3 = (-global_transform.basis.z) * move_speed * dt
			step_vec.y = 0.0
			_try_move_horizontal(step_vec)

	# 2. Trigger Jet Dash (Реактивный рывок) when at least 1 leg is intact!
	if not immobilized and jet_cooldown <= 0.0 and melee_swing_t <= 0.0 and dist >= 10.0 and dist <= 48.0:
		var angle_to_p: float = absf(fwd.signed_angle_to(dir_to_p, Vector3.UP))
		if angle_to_p < 0.72 and _has_los_to_player(global_position + Vector3(0, 3.2, 0)):
			_start_jet_windup()
			return

	# 3. Close-Range Impostor Blade Slash
	if melee_swing_t > 0.0:
		_process_melee_swing(dt)
	elif dist < 4.6 and melee_cooldown <= 0.0:
		melee_swing_t = 0.65
		melee_did_hit = false
		melee_cooldown = 1.95
		_play_3d_sfx(SoundEffects.create_axe_swing_sound(), global_position + Vector3(0, 2.5, 0), "SFX", 2.0, 0.65, 65.0)

	# 4. Rotary Plasma Autocannon Bursts (Active even while immobilized if facing player!)
	_update_rotary_gun(dt, dir_to_p, fwd, dist)

func _start_jet_windup() -> void:
	if is_immobilized():
		return
	boss_state = BossState.JET_WINDUP
	state_timer = JET_WINDUP_DURATION
	move_speed = 0.0
	gun_burst_left = 0
	dash_hit_player = false

	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	dash_dir = to_p.normalized() if to_p.length() > 0.1 else -global_transform.basis.z

	if audio_jet:
		audio_jet.stream = SoundEffects.create_robot_jet_charge_sound()
		audio_jet.volume_db = 4.0
		audio_jet.pitch_scale = 1.0
		audio_jet.play()
	_push_hud_state()

func _process_jet_windup(dt: float) -> void:
	if is_immobilized():
		boss_state = BossState.ACTIVE
		_set_jet_fx(false, 0.0)
		return

	state_timer -= dt
	var progress: float = clampf(1.0 - (state_timer / JET_WINDUP_DURATION), 0.0, 1.0)

	# Track player during first 70% of windup, then LOCK trajectory in last 0.28s so player can dodge!
	if progress < 0.70 and is_instance_valid(player):
		var to_p: Vector3 = player.global_position - global_position
		to_p.y = 0.0
		if to_p.length() > 0.2:
			var target_dir := to_p.normalized()
			var fwd := -global_transform.basis.z
			fwd.y = 0.0
			var ad := fwd.normalized().signed_angle_to(target_dir, Vector3.UP)
			rotation.y += clampf(ad, -3.2 * dt, 3.2 * dt)
			dash_dir = (-global_transform.basis.z)
			dash_dir.y = 0.0
			dash_dir = dash_dir.normalized()

	# Pre-ignition thruster glow & forward crouch
	_set_jet_fx(true, 0.35 + progress * 0.55)
	body_pitch_offset = lerpf(body_pitch_offset, deg_to_rad(-16.0), dt * 6.0)

	if state_timer <= 0.0:
		boss_state = BossState.JET_DASH
		state_timer = JET_DASH_DURATION_SLOWED if is_slowed() else JET_DASH_DURATION_FULL
		if audio_jet:
			audio_jet.stream = SoundEffects.create_robot_jet_dash_sound()
			audio_jet.volume_db = 6.5
			audio_jet.pitch_scale = 0.94 if is_slowed() else 1.04
			audio_jet.play()
		if is_instance_valid(player) and global_position.distance_to(player.global_position) < 42.0 and player.has_method("add_camera_shake"):
			player.add_camera_shake(0.18)
		_push_hud_state()

func _process_jet_dash(dt: float) -> void:
	if is_immobilized():
		boss_state = BossState.ACTIVE
		_set_jet_fx(false, 0.0)
		return

	state_timer -= dt
	var dash_spd: float = JET_DASH_SPEED_SLOWED if is_slowed() else JET_DASH_SPEED_FULL
	_set_jet_fx(true, 1.35)
	body_pitch_offset = lerpf(body_pitch_offset, deg_to_rad(-24.0), dt * 10.0)

	# Sub-step movement so high-speed jet dash never tunnels past obstacles or player!
	var sub_steps: int = 3
	var sub_dt: float = dt / float(sub_steps)
	var crashed: bool = false

	for _si in range(sub_steps):
		var next_pos: Vector3 = global_position + dash_dir * dash_spd * sub_dt
		if _collides_map_obstacles(next_pos):
			crashed = true
			break
		global_position = next_pos

		# Check player ram impact
		if not dash_hit_player and is_instance_valid(player):
			var d_horiz: float = Vector2(global_position.x - player.global_position.x, global_position.z - player.global_position.z).length()
			var d_vert: float = absf((global_position.y + 1.8) - (player.global_position.y + 0.9))
			if d_horiz < 2.65 and d_vert < 3.0:
				dash_hit_player = true
				if player.has_method("take_damage"):
					player.take_damage(36.0)
				if player.has_method("add_camera_shake"):
					player.add_camera_shake(0.42)
				if player is CharacterBody3D:
					var push_dir: Vector3 = (player.global_position - global_position)
					push_dir.y = 0.0
					if push_dir.length_squared() < 0.05:
						push_dir = dash_dir.rotated(Vector3.UP, PI * 0.35)
					else:
						push_dir = push_dir.normalized()
					(player as CharacterBody3D).velocity += push_dir * 14.5 + Vector3(0, 5.2, 0)
				_play_3d_sfx(SoundEffects.create_robot_stomp_sound(), player.global_position, "SFX", 5.5, 0.78, 90.0)

	if crashed:
		# Heavy metallic impact against cover/wall!
		VFXFactoryScript.spawn_explosion(get_tree().root, global_position + dash_dir * 1.6 + Vector3(0, 1.8, 0), -dash_dir, 0.58)
		_play_3d_sfx(SoundEffects.create_robot_stomp_sound(), global_position, "SFX", 6.0, 0.72, 110.0)
		if is_instance_valid(player) and global_position.distance_to(player.global_position) < 35.0 and player.has_method("add_camera_shake"):
			player.add_camera_shake(0.24)
		_enter_jet_recovery()
		return

	if state_timer <= 0.0:
		_enter_jet_recovery()

func _enter_jet_recovery() -> void:
	boss_state = BossState.JET_RECOVERY
	state_timer = JET_RECOVERY_DURATION
	jet_cooldown = randf_range(11.0, 13.8) if is_slowed() else randf_range(7.8, 10.5)
	_set_jet_fx(false, 0.0)
	_push_hud_state()

func _process_jet_recovery(dt: float) -> void:
	state_timer -= dt
	# Brief deceleration skid while venting reactor heat (leaves backpack exposed to a player who dodged!)
	if not is_immobilized() and state_timer > JET_RECOVERY_DURATION * 0.65:
		var skid_spd: float = 5.5 * ((state_timer - JET_RECOVERY_DURATION * 0.65) / (JET_RECOVERY_DURATION * 0.35))
		_try_move_horizontal(dash_dir * skid_spd * dt)
	body_pitch_offset = lerpf(body_pitch_offset, deg_to_rad(8.0), dt * 5.0)
	if state_timer <= 0.0:
		boss_state = BossState.ACTIVE
		_push_hud_state()

func _set_jet_fx(active: bool, intensity: float) -> void:
	var flk: float = randf_range(0.86, 1.24) * maxf(0.1, intensity)
	if jet_flame_l and is_instance_valid(jet_flame_l):
		jet_flame_l.visible = active
		if active:
			jet_flame_l.scale = Vector3(0.85 + intensity * 0.32, flk, 0.85 + intensity * 0.32)
	if jet_flame_r and is_instance_valid(jet_flame_r):
		jet_flame_r.visible = active
		if active:
			jet_flame_r.scale = Vector3(0.85 + intensity * 0.32, flk, 0.85 + intensity * 0.32)
	if jet_light and is_instance_valid(jet_light):
		jet_light.visible = active
		jet_light.light_energy = (5.5 * intensity * randf_range(0.85, 1.15)) if active else 0.0
	if jet_trail_l and is_instance_valid(jet_trail_l):
		jet_trail_l.emitting = active and intensity >= 0.85
	if jet_trail_r and is_instance_valid(jet_trail_r):
		jet_trail_r.emitting = active and intensity >= 0.85

func _process_melee_swing(dt: float) -> void:
	melee_swing_t = maxf(0.0, melee_swing_t - dt)
	if left_arm_pivot:
		var u: float = 1.0 - (melee_swing_t / 0.65)
		if u < 0.45:
			# Windup raise
			left_arm_pivot.rotation.x = lerpf(0.0, deg_to_rad(72.0), u / 0.45)
		else:
			# Downward cleaver slam!
			var s: float = (u - 0.45) / 0.55
			left_arm_pivot.rotation.x = lerpf(deg_to_rad(72.0), deg_to_rad(-55.0), minf(1.0, s * 2.2))
			if not melee_did_hit and u >= 0.58:
				melee_did_hit = true
				if is_instance_valid(player) and global_position.distance_to(player.global_position) <= 5.2:
					if player.has_method("take_damage"):
						player.take_damage(26.0)
					if player.has_method("add_camera_shake"):
						player.add_camera_shake(0.32)
					_play_3d_sfx(SoundEffects.create_axe_hit_sound(), player.global_position, "SFX", 3.5, 0.72, 70.0)
	if melee_swing_t <= 0.0 and left_arm_pivot:
		left_arm_pivot.rotation.x = 0.0

func _update_rotary_gun(dt: float, dir_to_p: Vector3, fwd: Vector3, dist: float) -> void:
	if not gun_muzzle or not is_instance_valid(player):
		return
	var in_front: bool = fwd.dot(dir_to_p) > 0.55
	var has_los: bool = in_front and dist < 68.0 and _has_los_to_player(gun_muzzle.global_position)

	if right_arm_pivot and in_front:
		var target_world: Vector3 = player.global_position + Vector3(0, 1.0, 0)
		var local_t: Vector3 = body_pivot.to_local(target_world) - right_arm_pivot.position
		var h_dist: float = maxf(0.5, Vector2(local_t.x, local_t.z).length())
		var desired_pitch: float = clampf(atan2(local_t.y, h_dist), deg_to_rad(-28.0), deg_to_rad(25.0))
		right_arm_pivot.rotation.x = lerpf(right_arm_pivot.rotation.x, desired_pitch, dt * 6.5)

	if gun_burst_left > 0:
		gun_barrel_spin += dt * 24.0
		if rotary_barrels:
			rotary_barrels.rotation.z = gun_barrel_spin
		gun_shot_cd -= dt
		if gun_shot_cd <= 0.0:
			if in_front:
				_fire_rotary_bolt()
			gun_burst_left -= 1
			gun_shot_cd = 0.125
			if gun_burst_left <= 0:
				gun_burst_timer = randf_range(2.4, 3.4)
	else:
		if gun_burst_timer > 0.0:
			gun_burst_timer -= dt
		if gun_burst_timer <= 0.0 and has_los and dist > 4.2:
			gun_burst_left = 6
			gun_shot_cd = 0.08

func _fire_rotary_bolt() -> void:
	if not gun_muzzle or not EnemyBulletScene or not is_instance_valid(player):
		return
	var m_pos: Vector3 = gun_muzzle.global_position
	var t_pos: Vector3 = player.global_position + Vector3(0, 0.95, 0)
	var dir: Vector3 = (t_pos - m_pos).normalized()
	var spread: float = 0.036
	dir.x += randf_range(-spread, spread)
	dir.y += randf_range(-spread * 0.5, spread * 0.5)
	dir.z += randf_range(-spread, spread)
	dir = dir.normalized()

	var bullet := EnemyBulletScene.instantiate()
	if "ignore_owner" in bullet:
		bullet.ignore_owner = self
	get_tree().root.add_child(bullet)
	bullet.global_position = m_pos
	if bullet.has_method("init"):
		bullet.init(dir, 10.0, Color(1.0, 0.24, 0.16), 38.0)
	_play_3d_sfx(SoundEffects.create_tiger_mg_sound(), m_pos, "Weapons", -1.0, randf_range(0.76, 0.86), 115.0)

func _update_visual_animation(dt: float) -> void:
	if not body_pivot:
		return

	# Smooth sink down when BOTH legs are destroyed!
	target_body_sink_y = -0.84 if is_immobilized() else (-0.18 if is_slowed() else 0.0)
	body_sink_y = lerpf(body_sink_y, target_body_sink_y, dt * 6.0)

	var target_roll: float = 0.0
	if leg_l_destroyed and not leg_r_destroyed:
		target_roll = deg_to_rad(10.5)
	elif leg_r_destroyed and not leg_l_destroyed:
		target_roll = deg_to_rad(-10.5)
	body_roll_offset = lerpf(body_roll_offset, target_roll, dt * 5.0)

	if boss_state == BossState.ACTIVE:
		body_pitch_offset = lerpf(body_pitch_offset, 0.0, dt * 6.0)

	# Heavy stomping gait animation + metallic footstep audio
	var bob_y: float = 0.0
	if boss_state == BossState.ACTIVE and move_speed > 0.25 and not is_immobilized():
		var stride_rate: float = 3.2 if is_slowed() else 5.2
		walk_phase += dt * stride_rate
		var half_cycle: int = int(floor(walk_phase / PI))
		if half_cycle != last_stomp_half:
			last_stomp_half = half_cycle
			_play_3d_sfx(SoundEffects.create_robot_stomp_sound(), global_position, "SFX", -2.0, randf_range(0.86, 1.04), 85.0)
			if is_instance_valid(player):
				var p_dist: float = global_position.distance_to(player.global_position)
				if p_dist < 22.0 and player.has_method("add_camera_shake"):
					player.add_camera_shake(lerpf(0.06, 0.01, p_dist / 22.0))

		var swing: float = sin(walk_phase)
		bob_y = absf(cos(walk_phase)) * (0.10 if is_slowed() else 0.16)
		if left_leg_pivot:
			var l_amp: float = 0.14 if leg_l_destroyed else 0.44
			left_leg_pivot.rotation.x = swing * l_amp
		if right_leg_pivot:
			var r_amp: float = 0.14 if leg_r_destroyed else 0.44
			right_leg_pivot.rotation.x = -swing * r_amp
	elif boss_state == BossState.JET_DASH:
		# Legs swept back heroically during high-speed jet dash!
		if left_leg_pivot:
			left_leg_pivot.rotation.x = lerpf(left_leg_pivot.rotation.x, deg_to_rad(-28.0), dt * 10.0)
		if right_leg_pivot:
			right_leg_pivot.rotation.x = lerpf(right_leg_pivot.rotation.x, deg_to_rad(-28.0), dt * 10.0)
	elif is_immobilized():
		# Crippled buckled knees when both legs are destroyed!
		if left_leg_pivot:
			left_leg_pivot.rotation.x = lerpf(left_leg_pivot.rotation.x, deg_to_rad(42.0), dt * 7.0)
			left_leg_pivot.rotation.z = lerpf(left_leg_pivot.rotation.z, deg_to_rad(14.0), dt * 7.0)
		if right_leg_pivot:
			right_leg_pivot.rotation.x = lerpf(right_leg_pivot.rotation.x, deg_to_rad(-36.0), dt * 7.0)
			right_leg_pivot.rotation.z = lerpf(right_leg_pivot.rotation.z, deg_to_rad(-14.0), dt * 7.0)
	else:
		if left_leg_pivot:
			left_leg_pivot.rotation.x = lerpf(left_leg_pivot.rotation.x, 0.0, dt * 6.0)
		if right_leg_pivot:
			right_leg_pivot.rotation.x = lerpf(right_leg_pivot.rotation.x, 0.0, dt * 6.0)

	body_pivot.position.y = body_sink_y + bob_y
	body_pivot.rotation.x = body_pitch_offset + flinch_pitch
	body_pivot.rotation.z = body_roll_offset

# ==========================================
# OBSTACLE AVOIDANCE & COLLISION HELPERS
# ==========================================
func _try_move_horizontal(step_vec: Vector3) -> void:
	var next_pos: Vector3 = global_position + step_vec
	if not _collides_map_obstacles(next_pos):
		global_position = next_pos
		return
	var slide_x := Vector3(next_pos.x, global_position.y, global_position.z)
	var slide_z := Vector3(global_position.x, global_position.y, next_pos.z)
	if not _collides_map_obstacles(slide_x):
		global_position = slide_x
	elif not _collides_map_obstacles(slide_z):
		global_position = slide_z

func _probe_clearance(dir: Vector3, max_dist: float) -> float:
	var step: float = 1.4
	var d: float = step
	var n_dir := Vector3(dir.x, 0.0, dir.z).normalized()
	if n_dir.length_squared() < 0.01:
		return 0.0
	while d <= max_dist:
		if _collides_map_obstacles(global_position + n_dir * d):
			return maxf(0.0, d - step)
		d += step
	return max_dist

func _compute_avoidance_dir(goal_dir: Vector3, fwd: Vector3) -> Vector3:
	if _probe_clearance(goal_dir, 9.5) >= 9.0:
		return goal_dir
	var offsets_deg: Array[float] = [0.0, 24.0, -24.0, 50.0, -50.0, 78.0, -78.0, 110.0, -110.0]
	var best_dir: Vector3 = goal_dir
	var best_score: float = -9999.0
	var chosen_sign: float = avoid_turn_bias
	for deg in offsets_deg:
		var cand: Vector3 = goal_dir.rotated(Vector3.UP, deg_to_rad(deg)).normalized()
		var clr: float = _probe_clearance(cand, 11.0)
		var score: float = clr * 2.4 + cand.dot(goal_dir) * 4.5 + cand.dot(fwd) * 1.2
		if deg != 0.0 and signf(deg) == avoid_turn_bias:
			score += 1.4
		if clr < 3.6:
			score -= 22.0
		if score > best_score:
			best_score = score
			best_dir = cand
			if deg != 0.0:
				chosen_sign = signf(deg)
	avoid_turn_bias = chosen_sign
	return best_dir

func _collides_map_obstacles(cand_pos: Vector3) -> bool:
	if absf(cand_pos.x) > 70.0 or absf(cand_pos.z) > 70.0:
		return true
	var r_box := AABB(cand_pos - Vector3(2.1, 0.0, 2.1), Vector3(4.2, 5.2, 4.2))
	for obs in MapObstacles.obstacle_aabbs:
		if obs.intersects(r_box):
			return true
	for v in get_tree().get_nodes_in_group("minivan_shop"):
		if is_instance_valid(v) and v is Node3D and (v as Node3D).visible:
			var vp: Vector3 = (v as Node3D).global_position
			if Vector2(cand_pos.x - vp.x, cand_pos.z - vp.z).length() < 5.6:
				return true
	for wb in get_tree().get_nodes_in_group("weapon_workbench"):
		if is_instance_valid(wb) and wb is Node3D:
			var wp: Vector3 = (wb as Node3D).global_position
			if Vector2(cand_pos.x - wp.x, cand_pos.z - wp.z).length() < 4.2:
				return true
	return false

func _has_los_to_player(from_pos: Vector3) -> bool:
	if not is_instance_valid(player):
		return false
	var target_pos: Vector3 = player.global_position + Vector3(0, 1.0, 0)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from_pos, target_pos)
	q.exclude = own_rids
	q.collide_with_bodies = true
	q.collide_with_areas = false
	var res := space.intersect_ray(q)
	if res.is_empty():
		return true
	var col: Object = res.collider
	return col == player or (col != null and col.is_in_group("player"))

# ==========================================
# MODULAR BULLET, MELEE & RPG DAMAGE SYSTEM
# ==========================================
func take_damage(amount: float, _is_shotgun: bool = false) -> void:
	if amount >= 9000.0 and boss_state != BossState.DESTROYED:
		force_instant_destroy()

func force_instant_destroy() -> void:
	if boss_state == BossState.DESTROYED:
		return
	backpack_hp = 0.0
	visor_integrity = 0
	leg_l_destroyed = true
	leg_r_destroyed = true
	leg_l_hp = 0.0
	leg_r_hp = 0.0
	_push_hud_state()
	_complete_final_explosion()

func on_bullet_hit(zone_id: String, dmg: float, _ap_mult: float, hit_pos: Vector3, hit_normal: Vector3) -> bool:
	if boss_state == BossState.DESTROYED or boss_state == BossState.MELTDOWN:
		_spawn_ricochet(hit_pos, hit_normal, false)
		return false

	# 1. LEGS (Slows on 1 leg destroyed, completely immobilizes on both legs destroyed!)
	if zone_id == "leg_l":
		if not leg_l_destroyed:
			_damage_leg("leg_l", dmg, hit_pos)
			return true
		_spawn_ricochet(hit_pos, hit_normal, true)
		return false

	if zone_id == "leg_r":
		if not leg_r_destroyed:
			_damage_leg("leg_r", dmg, hit_pos)
			return true
		_spawn_ricochet(hit_pos, hit_normal, true)
		return false

	# 2. BACKPACK REACTOR (Primary bullet-vulnerable kill weakpoint!)
	if zone_id == "backpack":
		_damage_backpack(dmg, hit_pos)
		return true

	# 3. ARMORED VISOR (Requires RPG-7 rockets — 3 standard / 2 tandem; bullets bounce off armored glass!)
	if zone_id == "visor":
		_spawn_ricochet(hit_pos, hit_normal, true)
		return false

	# 4. HEAVY ARMOR BODY (Bullets ricochet!)
	_spawn_ricochet(hit_pos, hit_normal, true)
	return false

func on_rpg_hit(hit_pos: Vector3, hit_normal: Variant = Vector3.UP, direct_collider: Variant = null, dmg: float = 900.0, blast_radius: float = 16.5, ammo_mode: String = "standard") -> bool:
	if boss_state == BossState.DESTROYED or boss_state == BossState.MELTDOWN:
		return false

	# Compatibility shim for 3-arg barrel blast calls from arena_interactables.gd: on_rpg_hit(origin, dmg, "standard")
	if typeof(hit_normal) == TYPE_FLOAT or typeof(hit_normal) == TYPE_INT:
		var ext_dmg: float = float(hit_normal)
		var ext_mode: String = str(direct_collider) if typeof(direct_collider) == TYPE_STRING else "explosion"
		return _on_external_blast(hit_pos, ext_dmg, ext_mode)

	var h_norm: Vector3 = hit_normal as Vector3 if (hit_normal is Vector3) else Vector3.UP

	var zone_id: String = ""
	if direct_collider != null and direct_collider is Node and (direct_collider as Node).has_meta("robot_owner"):
		if (direct_collider as Node).get_meta("robot_owner") == self:
			zone_id = str((direct_collider as Node).get_meta("hit_zone"))

	var local_hit: Vector3 = body_pivot.to_local(hit_pos) if body_pivot else to_local(hit_pos)
	var dist_root: float = global_position.distance_to(hit_pos)
	if zone_id == "" and dist_root > minf(blast_radius, 12.5):
		return false

	var is_rpg_warhead: bool = ammo_mode in ["standard", "tandem", "thermobaric"]

	# A. VISOR HIT WITH RPG-7: 5 Standard/Thermo RPG shots OR 3 Tandem (PG-7VR) RPG shots destroy boss!
	var hit_visor_region: bool = (zone_id == "visor") or (
		is_rpg_warhead and zone_id == "armor_body" and local_hit.z < -0.55 and local_hit.y >= 3.05 and local_hit.y <= 4.65 and absf(local_hit.x) <= 1.35
	)
	if is_rpg_warhead and hit_visor_region:
		var visor_dmg: int = 5 if ammo_mode == "tandem" else 3
		_apply_visor_rpg_hit(visor_dmg, hit_pos, ammo_mode == "tandem")
		return true

	# B. BACKPACK DIRECT HIT OR CLOSE REAR BLAST
	var hit_backpack_region: bool = (zone_id == "backpack") or (
		local_hit.z > 0.72 and local_hit.y >= 1.55 and local_hit.distance_to(Vector3(0, 3.12, 1.56)) <= 4.2
	)
	if hit_backpack_region:
		var bp_dmg: float = 560.0
		if ammo_mode == "tandem":
			bp_dmg = 760.0
		elif ammo_mode == "thermobaric":
			bp_dmg = 640.0
		elif ammo_mode == "ugl":
			bp_dmg = 260.0
		elif ammo_mode == "explosion":
			bp_dmg = dmg * 0.65
		_damage_backpack(bp_dmg, hit_pos)
		flinch_pitch = deg_to_rad(-11.0)
		return true

	# C. DIRECT LEG HIT
	if zone_id == "leg_l" or zone_id == "leg_r":
		var leg_dmg: float = 460.0 if is_rpg_warhead else (240.0 if ammo_mode == "ugl" else dmg * 0.55)
		_damage_leg(zone_id, leg_dmg, hit_pos)
		var other_leg: String = "leg_r" if zone_id == "leg_l" else "leg_l"
		_damage_leg(other_leg, leg_dmg * 0.30, hit_pos)
		flinch_pitch = deg_to_rad(8.0)
		return true

	# D. SPLASH / ARMOR HIT: Damages nearby legs & rear backpack if within close blast radius, sparks on armor!
	var did_any: bool = false
	if zone_id == "armor_body" or zone_id == "visor":
		_spawn_ricochet(hit_pos, h_norm, true)
		flinch_pitch = deg_to_rad(7.0)

	# Splash legs if blast is low/close
	for leg_info in [["leg_l", left_leg_pivot], ["leg_r", right_leg_pivot]]:
		var lid: String = leg_info[0]
		var lpiv: Node3D = leg_info[1]
		if lpiv and is_instance_valid(lpiv):
			var l_center: Vector3 = lpiv.to_global(Vector3(0, -0.82, 0))
			var ld: float = hit_pos.distance_to(l_center)
			if ld <= 5.0:
				var f: float = clampf(1.0 - ld / 5.0, 0.20, 1.0)
				_damage_leg(lid, dmg * 0.36 * f, hit_pos)
				did_any = true

	# Splash backpack if blast occurred behind or near the backpack
	if body_pivot:
		var bp_world: Vector3 = body_pivot.to_global(Vector3(0, 3.12, 1.56))
		var bpd: float = hit_pos.distance_to(bp_world)
		if bpd <= 4.2 and local_hit.z > 0.15:
			var bf: float = clampf(1.0 - bpd / 4.2, 0.25, 1.0)
			_damage_backpack(dmg * 0.42 * bf, hit_pos)
			did_any = true

	return did_any

func _on_external_blast(origin: Vector3, blast_dmg: float, _mode: String) -> bool:
	var did_any: bool = false
	for leg_info in [["leg_l", left_leg_pivot], ["leg_r", right_leg_pivot]]:
		var lpiv: Node3D = leg_info[1]
		if lpiv and is_instance_valid(lpiv):
			var ld: float = origin.distance_to(lpiv.to_global(Vector3(0, -0.82, 0)))
			if ld <= 8.5:
				_damage_leg(leg_info[0], blast_dmg * 0.55 * clampf(1.0 - ld / 8.5, 0.25, 1.0), origin)
				did_any = true
	if body_pivot:
		var bpd: float = origin.distance_to(body_pivot.to_global(Vector3(0, 3.12, 1.56)))
		if bpd <= 8.0:
			_damage_backpack(blast_dmg * 0.50 * clampf(1.0 - bpd / 8.0, 0.25, 1.0), origin)
			did_any = true
	return did_any

func _damage_leg(leg_id: String, dmg: float, hit_pos: Vector3) -> void:
	if dmg <= 0.0:
		return
	if leg_id == "leg_l":
		if leg_l_destroyed:
			return
		leg_l_hp = maxf(0.0, leg_l_hp - dmg)
		if leg_sparks_l and leg_l_hp < LEG_MAX_HP * 0.55:
			leg_sparks_l.emitting = true
		if leg_l_hp <= 0.0:
			_break_leg("leg_l", hit_pos)
	elif leg_id == "leg_r":
		if leg_r_destroyed:
			return
		leg_r_hp = maxf(0.0, leg_r_hp - dmg)
		if leg_sparks_r and leg_r_hp < LEG_MAX_HP * 0.55:
			leg_sparks_r.emitting = true
		if leg_r_hp <= 0.0:
			_break_leg("leg_r", hit_pos)
	_push_hud_state()

func _break_leg(leg_id: String, hit_pos: Vector3) -> void:
	var piv: Node3D = left_leg_pivot if leg_id == "leg_l" else right_leg_pivot
	if leg_id == "leg_l":
		leg_l_destroyed = true
		leg_l_hp = 0.0
		if leg_smoke_l: leg_smoke_l.emitting = true
		if leg_sparks_l: leg_sparks_l.emitting = true
	else:
		leg_r_destroyed = true
		leg_r_hp = 0.0
		if leg_smoke_r: leg_smoke_r.emitting = true
		if leg_sparks_r: leg_sparks_r.emitting = true

	# Visibly char/darken damaged leg & turn off knee actuator glow
	if piv and is_instance_valid(piv):
		var charred := _m(Color(0.11, 0.11, 0.12), 0.55, 0.85)
		for ch in piv.get_children():
			if ch is MeshInstance3D:
				(ch as MeshInstance3D).material_override = charred

	VFXFactoryScript.spawn_explosion(get_tree().root, hit_pos, Vector3.UP, 0.52)
	_play_3d_sfx(SoundEffects.create_robot_leg_break_sound(), hit_pos, "SFX", 4.5, randf_range(0.92, 1.06), 115.0)
	flinch_pitch = deg_to_rad(14.0)

	if is_immobilized():
		# BOTH LEGS DESTROYED -> COMPLETE IMMOBILIZATION!
		move_speed = 0.0
		if boss_state == BossState.JET_WINDUP or boss_state == BossState.JET_DASH or boss_state == BossState.JET_RECOVERY:
			boss_state = BossState.ACTIVE
			_set_jet_fx(false, 0.0)
			if audio_jet:
				audio_jet.stop()
		_play_3d_sfx(SoundEffects.create_robot_stomp_sound(), global_position, "SFX", 7.0, 0.65, 130.0)
		if is_instance_valid(player) and global_position.distance_to(player.global_position) < 40.0 and player.has_method("add_camera_shake"):
			player.add_camera_shake(0.28)
		_notify_toast("🦿 ОБЕ НОГИ РАЗРУШЕНЫ — РОБОТ-ИМПОСТОР ПОЛНОСТЬЮ ОБЕЗДВИЖЕН!")
	else:
		_notify_toast("🦿 НОГА РОБОТА ПОВРЕЖДЕНА — БОСС ЗАМЕДЛЕН!")

	_push_hud_state()

func _damage_backpack(dmg: float, hit_pos: Vector3) -> void:
	if dmg <= 0.0 or boss_state == BossState.MELTDOWN or boss_state == BossState.DESTROYED:
		return
	backpack_hp = maxf(0.0, backpack_hp - dmg)
	var ratio: float = clampf(backpack_hp / BACKPACK_MAX_HP, 0.0, 1.0)

	# Visual escalation on backpack reactor core!
	if backpack_core_mesh and is_instance_valid(backpack_core_mesh):
		var core_col: Color = Color(0.22, 0.86, 1.0)
		if ratio < 0.30:
			core_col = Color(1.0, 0.16, 0.10)
		elif ratio < 0.65:
			core_col = Color(1.0, 0.64, 0.14)
		backpack_core_mesh.material_override = _em(core_col, lerpf(5.0, 3.2, ratio))
		if backpack_core_light:
			backpack_core_light.light_color = core_col
			backpack_core_light.light_energy = lerpf(4.8, 2.4, ratio)

	if backpack_smoke_fx and ratio < 0.65:
		backpack_smoke_fx.emitting = true
	if backpack_fire_fx and ratio < 0.32:
		backpack_fire_fx.emitting = true

	_spawn_metal_sparks(hit_pos, (hit_pos - global_position).normalized())
	_push_hud_state()

	if backpack_hp <= 0.0:
		_start_meltdown("backpack")

func _apply_visor_rpg_hit(visor_dmg: int, hit_pos: Vector3, is_tandem: bool) -> void:
	visor_integrity = maxi(0, visor_integrity - visor_dmg)
	flinch_pitch = deg_to_rad(18.0)

	# Interrupt jet dash windup if player lands a gutsy RPG shot right to its face!
	if boss_state == BossState.JET_WINDUP:
		boss_state = BossState.ACTIVE
		_set_jet_fx(false, 0.0)
		jet_cooldown = 4.5
		if audio_jet:
			audio_jet.stop()

	_play_3d_sfx(SoundEffects.create_robot_visor_crack_sound(), hit_pos, "SFX", 5.5, 0.88 if is_tandem else 1.02, 130.0)
	_spawn_metal_sparks(hit_pos, -global_transform.basis.z)

	# Progressive shatter visuals on the visor!
	if visor_integrity <= 12 and visor_crack_1:
		visor_crack_1.visible = true
	if visor_integrity <= 6 and visor_crack_2:
		visor_crack_2.visible = true
	if visor_sparks_fx and visor_integrity < VISOR_MAX_INTEGRITY:
		visor_sparks_fx.emitting = true

	if visor_glass_mesh and is_instance_valid(visor_glass_mesh):
		if visor_integrity <= 0:
			var shattered := _m(Color(0.05, 0.05, 0.06), 0.3, 0.92)
			visor_glass_mesh.material_override = shattered
		elif visor_integrity <= 9:
			var dmg_glass := StandardMaterial3D.new()
			dmg_glass.albedo_color = Color(0.75, 0.24, 0.16)
			dmg_glass.metallic = 0.65
			dmg_glass.roughness = 0.25
			dmg_glass.emission_enabled = true
			dmg_glass.emission = Color(0.95, 0.26, 0.10)
			dmg_glass.emission_energy_multiplier = 1.8
			visor_glass_mesh.material_override = dmg_glass

	_push_hud_state()

	if visor_integrity <= 0:
		_notify_toast("💥 ВИЗОР РОБОТА-ИМПОСТОРА ПРОБИТ НАСКВОЗЬ!")
		_start_meltdown("visor")
	else:
		var hits_left_std: int = int(ceil(float(visor_integrity) / 3.0))
		var hits_left_tan: int = int(ceil(float(visor_integrity) / 5.0))
		if is_tandem:
			_notify_toast("🚀 ТАНДЕМНАЯ БЧ В ВИЗОР! ОСТАЛОСЬ: %d ТАНДЕМ / %d ОБЫЧН." % [hits_left_tan, hits_left_std])
		else:
			_notify_toast("🚀 ПОПАДАНИЕ В ВИЗОР! ОСТАЛОСЬ: %d РПГ" % hits_left_std)

# ==========================================
# MELTDOWN & CATASTROPHIC DESTRUCTION SEQUENCE
# ==========================================
func _start_meltdown(cause: String) -> void:
	if boss_state == BossState.MELTDOWN or boss_state == BossState.DESTROYED:
		return
	destroy_cause = cause
	boss_state = BossState.MELTDOWN
	meltdown_timer = 2.05
	meltdown_boom_cd = 0.15
	move_speed = 0.0
	gun_burst_left = 0
	_set_jet_fx(false, 0.0)
	if audio_jet:
		audio_jet.stop()

	if visor_sparks_fx: visor_sparks_fx.emitting = true
	if backpack_smoke_fx: backpack_smoke_fx.emitting = true
	if backpack_fire_fx: backpack_fire_fx.emitting = true

	# Play looping cookoff hiss on a tracked child player so it ALWAYS stops on final explosion!
	if audio_meltdown and is_instance_valid(audio_meltdown):
		audio_meltdown.stop()
		audio_meltdown.queue_free()
	audio_meltdown = AudioStreamPlayer3D.new()
	audio_meltdown.bus = "SFX"
	audio_meltdown.stream = SoundEffects.create_tiger_ammo_cookoff_sound()
	audio_meltdown.volume_db = 4.5
	audio_meltdown.pitch_scale = 1.08
	audio_meltdown.max_distance = 130.0
	audio_meltdown.unit_size = 22.0
	audio_meltdown.position = Vector3(0, 3.0, 0)
	add_child(audio_meltdown)
	audio_meltdown.play()
	_push_hud_state()

func _process_meltdown(dt: float) -> void:
	meltdown_timer -= dt
	meltdown_boom_cd -= dt

	# Dramatic violent shuddering & collapse before detonation!
	if body_pivot:
		body_pivot.position.y = lerpf(body_pivot.position.y, -0.95, dt * 2.5)
		body_pivot.rotation.x = sin(meltdown_timer * 24.0) * 0.14 + deg_to_rad(18.0)
		body_pivot.rotation.z = cos(meltdown_timer * 19.0) * 0.16

	if meltdown_boom_cd <= 0.0:
		meltdown_boom_cd = randf_range(0.28, 0.45)
		var off := Vector3(randf_range(-1.4, 1.4), randf_range(1.5, 4.4), randf_range(-1.2, 1.2))
		VFXFactoryScript.spawn_explosion(get_tree().root, global_position + off, Vector3.UP, 0.65)
		_play_3d_sfx(SoundEffects.create_tiger_explosion_sound(), global_position + off, "SFX", 0.5, randf_range(1.15, 1.42), 110.0)

	if meltdown_timer <= 0.0:
		_complete_final_explosion()

func _complete_final_explosion() -> void:
	if boss_state == BossState.DESTROYED:
		return
	boss_state = BossState.DESTROYED
	is_dead = true
	health = 0.0
	_set_jet_fx(false, 0.0)
	if audio_jet:
		audio_jet.stop()
	if audio_meltdown and is_instance_valid(audio_meltdown):
		audio_meltdown.stop()
		audio_meltdown.queue_free()
		audio_meltdown = null

	if is_in_group("enemy"):
		remove_from_group("enemy")
	if is_in_group("robot_impostor_boss"):
		remove_from_group("robot_impostor_boss")
	add_to_group("robot_wreck")

	# Strip active hitboxes so dead wreck doesn't intercept bullets
	for hb in all_hitboxes:
		if is_instance_valid(hb):
			hb.queue_free()
	all_hitboxes.clear()
	own_rids.clear()

	# Massive multi-layered detonation VFX & audio!
	var blast_center: Vector3 = global_position + Vector3(0, 2.8, 0)
	VFXFactoryScript.spawn_explosion(get_tree().root, blast_center, Vector3.UP, 2.35)
	VFXFactoryScript.spawn_explosion(get_tree().root, global_position + Vector3(0, 1.2, 0), Vector3.UP, 1.65)
	_play_3d_sfx(SoundEffects.create_tiger_ammo_explosion_sound(), blast_center, "SFX", 8.0, 0.88, 180.0, 36.0)

	if is_instance_valid(player):
		var pd: float = global_position.distance_to(player.global_position)
		if pd < 55.0 and player.has_method("add_camera_shake"):
			player.add_camera_shake(lerpf(0.45, 0.12, pd / 55.0))

	# Launch detached permanent weapon arms & armor debris flying across the arena!
	for part_node in [right_arm_pivot, left_arm_pivot]:
		if part_node and is_instance_valid(part_node):
			var eject_dir := Vector3(randf_range(-1.0, 1.0), randf_range(1.1, 1.7), randf_range(-1.0, 1.0)).normalized()
			_launch_permanent_debris(
				part_node,
				eject_dir * randf_range(8.5, 14.0),
				Vector3(randf_range(-7.5, 7.5), randf_range(-6.0, 6.0), randf_range(-7.5, 7.5)),
				0.34
			)

	# Char & topple remaining chassis wreck onto the battlefield floor!
	var charred := _m(Color(0.08, 0.08, 0.09), 0.45, 0.90)
	if model_root:
		_apply_material_recursive(model_root, charred)
	if body_pivot:
		body_pivot.position = Vector3(0, -0.55, 0.4)
		body_pivot.rotation = Vector3(deg_to_rad(72.0), 0.0, deg_to_rad(14.0))
	if visor_warning_light:
		visor_warning_light.visible = false
	if backpack_core_light:
		backpack_core_light.visible = false
	if visor_sparks_fx:
		visor_sparks_fx.emitting = false

	# Lingering wreck fire glow & crackling fire audio
	wreck_fire_light = OmniLight3D.new()
	wreck_fire_light.light_color = Color(1.0, 0.44, 0.14)
	wreck_fire_light.light_energy = 3.2
	wreck_fire_light.omni_range = 14.0
	wreck_fire_light.position = Vector3(0, 1.4, 0.4)
	add_child(wreck_fire_light)

	wreck_fire_audio = AudioStreamPlayer3D.new()
	wreck_fire_audio.bus = "SFX"
	wreck_fire_audio.stream = SoundEffects.create_tiger_fire_sound()
	wreck_fire_audio.volume_db = -5.0
	wreck_fire_audio.max_distance = 55.0
	add_child(wreck_fire_audio)
	wreck_fire_audio.play()
	# Fade out and stop looping wreck fire sound cleanly after a few seconds
	var fire_tw := create_tween()
	fire_tw.tween_interval(4.0)
	fire_tw.tween_property(wreck_fire_audio, "volume_db", -40.0, 2.5)
	fire_tw.tween_callback(func():
		if wreck_fire_audio and is_instance_valid(wreck_fire_audio):
			wreck_fire_audio.stop()
			wreck_fire_audio.queue_free()
			wreck_fire_audio = null
	)

	if not wreck_aabb_registered:
		wreck_aabb_registered = true
		MapObstacles.obstacle_aabbs.append(AABB(global_position - Vector3(2.4, 0.0, 2.4), Vector3(4.8, 2.4, 4.8)))

	var bhud := _get_boss_hud()
	if bhud and bhud.has_method("trigger_destroyed"):
		bhud.trigger_destroyed()

	died.emit(score_value)

func _launch_permanent_debris(node: Node3D, impulse: Vector3, spin: Vector3, rest_y: float) -> void:
	if not node or not is_instance_valid(node) or not is_inside_tree():
		return
	var world_xf: Transform3D = node.global_transform
	var par := node.get_parent()
	if par:
		par.remove_child(node)
	get_tree().root.add_child(node)
	node.global_transform = world_xf
	flying_debris.append({
		"node": node,
		"vel": impulse,
		"ang": spin,
		"rest_y": rest_y,
		"settled": false,
	})

func _update_flying_debris(dt: float) -> void:
	var any_active := false
	for item in flying_debris:
		if item["settled"]:
			continue
		var n: Node3D = item["node"]
		if not is_instance_valid(n):
			item["settled"] = true
			continue
		any_active = true
		var vel: Vector3 = item["vel"]
		var ang: Vector3 = item["ang"]
		var rest_y: float = item["rest_y"]
		vel.y -= 17.0 * dt
		n.global_position += vel * dt
		n.rotation += ang * dt
		if n.global_position.y <= rest_y:
			n.global_position.y = rest_y
			if absf(vel.y) > 1.5:
				vel.y = -vel.y * 0.30
				vel.x *= 0.56
				vel.z *= 0.56
				ang *= 0.45
				_play_3d_sfx(SoundEffects.create_tiger_ricochet_sound(), n.global_position, "SFX", -5.0, randf_range(0.85, 1.15), 65.0)
			else:
				vel = Vector3.ZERO
				ang = Vector3.ZERO
				item["settled"] = true
		item["vel"] = vel
		item["ang"] = ang
	if not any_active:
		flying_debris.clear()

func _spawn_ricochet(pos: Vector3, normal: Vector3, play_sound: bool) -> void:
	_spawn_metal_sparks(pos, normal)
	if play_sound:
		_play_3d_sfx(SoundEffects.create_tiger_ricochet_sound(), pos, "SFX", -2.5, randf_range(0.95, 1.32), 55.0)

func _spawn_metal_sparks(pos: Vector3, normal: Vector3) -> void:
	if not is_inside_tree():
		return
	var cp := CPUParticles3D.new()
	cp.one_shot = true
	cp.explosiveness = 0.95
	cp.amount = 14
	cp.lifetime = 0.28
	cp.direction = normal.normalized() if normal.length_squared() > 0.01 else Vector3.UP
	cp.spread = 52.0
	cp.initial_velocity_min = 4.0
	cp.initial_velocity_max = 10.5
	cp.gravity = Vector3(0, -14.0, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.038, 0.038, 0.16)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.84, 0.36)
	bm.material = mat
	cp.mesh = bm
	get_tree().root.add_child(cp)
	cp.global_position = pos
	cp.emitting = true
	get_tree().create_timer(0.45).timeout.connect(cp.queue_free)

func _apply_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for ch in node.get_children():
		_apply_material_recursive(ch, mat)
