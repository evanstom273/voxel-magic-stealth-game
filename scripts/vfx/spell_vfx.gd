extends Node
class_name SpellVfx

const PARTICLE_BURST_SCENE := preload("res://scenes/vfx/ParticleBurst.tscn")
const PARTICLE_SMOKE_SCENE := preload("res://scenes/vfx/ParticleSmoke.tscn")
const PARTICLE_CAST_BEAM_SCENE := preload("res://scenes/vfx/ParticleCastBeam.tscn")
const SPATIAL_STREAK_SCENE := preload("res://scenes/vfx/SpatialStreak.tscn")
const HEAVY_IMPACT_SCENE := preload("res://scenes/vfx/HeavyImpact.tscn")
const PARTICLE_STATUS_SCENE := preload("res://scenes/vfx/ParticleStatus.tscn")


static func particles_allowed() -> bool:
	var settings: Node = Engine.get_main_loop().root.get_node_or_null("/root/GameSettings")
	if settings == null:
		return true
	return bool(settings.get("particles_enabled"))


static func _spawn_burst(
	parent: Node,
	world_position: Vector3,
	color: Color,
	duration: float,
	scale: float,
	amount: int,
	profile: ParticleBurstVfx.Profile
) -> void:
	if not particles_allowed() or parent == null:
		return
	var effect: ParticleBurstVfx = PARTICLE_BURST_SCENE.instantiate() as ParticleBurstVfx
	parent.add_child(effect)
	effect.play(world_position, color, duration, scale, amount, profile)


static func spawn_cast_beam(
	caster: Node3D,
	to_position: Vector3,
	color: Color,
	duration: float = 0.28,
	width: float = 0.04
) -> void:
	if not particles_allowed() or caster == null:
		return
	var parent: Node = caster.get_tree().current_scene
	var from_position: Vector3 = SpellEffects.get_wand_tip(caster)
	var effect: ParticleCastBeamVfx = PARTICLE_CAST_BEAM_SCENE.instantiate() as ParticleCastBeamVfx
	parent.add_child(effect)
	effect.play(from_position, to_position, color, duration, width)


static func spawn_beam(
	parent: Node,
	from_position: Vector3,
	to_position: Vector3,
	color: Color,
	duration: float = 0.28,
	width: float = 0.04
) -> void:
	if not particles_allowed() or parent == null:
		return
	var effect: ParticleCastBeamVfx = PARTICLE_CAST_BEAM_SCENE.instantiate() as ParticleCastBeamVfx
	parent.add_child(effect)
	effect.play(from_position, to_position, color, duration, width)


static func spawn_smoke(
	parent: Node,
	world_position: Vector3,
	color: Color = SpellPalette.SMOKE_OUT,
	duration: float = 0.9,
	scale: float = 1.0,
	amount: int = 10
) -> void:
	if not particles_allowed() or parent == null:
		return
	var effect: ParticleSmokeVfx = PARTICLE_SMOKE_SCENE.instantiate() as ParticleSmokeVfx
	parent.add_child(effect)
	effect.play(world_position, color, duration, scale, amount)


static func spawn_streak(
	parent: Node,
	from_position: Vector3,
	to_position: Vector3,
	color: Color,
	duration: float = 0.28,
	scale: float = 1.0
) -> void:
	if not particles_allowed() or parent == null:
		return
	var effect: SpatialStreakVfx = SPATIAL_STREAK_SCENE.instantiate() as SpatialStreakVfx
	parent.add_child(effect)
	effect.play(from_position, to_position, color, duration, scale)


static func spawn_heavy_impact(
	parent: Node,
	world_position: Vector3,
	color: Color,
	duration: float = 0.85,
	scale: float = 1.6,
	amount: int = 16
) -> void:
	if not particles_allowed() or parent == null:
		return
	var effect: HeavyImpactVfx = HEAVY_IMPACT_SCENE.instantiate() as HeavyImpactVfx
	parent.add_child(effect)
	effect.play(world_position, color, duration, scale, amount)


static func attach_frozen_status(parent: Node3D, local_offset: Vector3, duration: float) -> ParticleStatusVfx:
	var effect: ParticleStatusVfx = PARTICLE_STATUS_SCENE.instantiate() as ParticleStatusVfx
	effect.attach_to(parent, local_offset, SpellPalette.FROST_STATUS, duration, ParticleStatusVfx.Profile.FROZEN)
	return effect


static func attach_shimmer_status(parent: Node3D, local_offset: Vector3, duration: float) -> ParticleStatusVfx:
	var effect: ParticleStatusVfx = PARTICLE_STATUS_SCENE.instantiate() as ParticleStatusVfx
	effect.attach_to(parent, local_offset, SpellPalette.ILLUSION_SOFT, duration, ParticleStatusVfx.Profile.SHIMMER)
	return effect


# --- Spell bundles: one clear read each, fantasy tone ---

static func paralyse_hit(parent: Node, center: Vector3, _color: Color) -> void:
	_spawn_burst(parent, center, SpellPalette.FROST_HIT, 0.4, 1.0, 10, ParticleBurstVfx.Profile.ICE)


static func disarm_hit(parent: Node, hand_pos: Vector3, _color: Color) -> void:
	_spawn_burst(parent, hand_pos, SpellPalette.FORCE_SPARK, 0.25, 0.75, 8, ParticleBurstVfx.Profile.SPARK)


static func decoy_spawn(parent: Node, pos: Vector3, color: Color) -> void:
	_spawn_burst(parent, pos + Vector3.UP * 0.9, color, 0.65, 1.0, 12, ParticleBurstVfx.Profile.GHOST)


static func decoy_despawn(parent: Node, pos: Vector3, color: Color) -> void:
	_spawn_burst(parent, pos, color, 0.45, 0.75, 8, ParticleBurstVfx.Profile.GHOST)


static func concealment_cast(parent: Node, pos: Vector3, _color: Color) -> void:
	_spawn_burst(parent, pos + Vector3.UP, SpellPalette.ILLUSION_SOFT, 0.55, 1.1, 10, ParticleBurstVfx.Profile.SHIMMER)


static func blink_travel(parent: Node, from_pos: Vector3, to_pos: Vector3, color: Color) -> void:
	spawn_streak(parent, from_pos, to_pos, color, 0.28, 0.95)
	_spawn_burst(parent, from_pos, SpellPalette.APPARITION, 0.25, 0.85, 8, ParticleBurstVfx.Profile.BLINK)
	_spawn_burst(parent, to_pos, SpellPalette.APPARITION, 0.25, 0.85, 8, ParticleBurstVfx.Profile.BLINK)


static func killing_hit(parent: Node, center: Vector3, color: Color) -> void:
	spawn_heavy_impact(parent, center, color, 0.85, 1.6, 16)


static func light_on(parent: Node, tip: Vector3, _color: Color) -> void:
	_spawn_burst(parent, tip, SpellPalette.LUMOS_WARM, 0.55, 0.9, 8, ParticleBurstVfx.Profile.WARM)


static func light_off(parent: Node, tip: Vector3, _color: Color) -> void:
	_spawn_burst(parent, tip, SpellPalette.NOX_COOL, 0.3, 0.6, 6, ParticleBurstVfx.Profile.GENERIC)


static func phase_swap(parent: Node, pos_a: Vector3, pos_b: Vector3, color: Color) -> void:
	_spawn_burst(parent, pos_a, color, 0.35, 1.0, 12, ParticleBurstVfx.Profile.SWAP)
	_spawn_burst(parent, pos_b, color, 0.35, 1.0, 12, ParticleBurstVfx.Profile.SWAP)
	spawn_beam(parent, pos_a, pos_b, SpellPalette.GRAVITY_SWAP, 0.3, 0.05)


static func extinguish_hit(parent: Node, flame_pos: Vector3, _color: Color) -> void:
	spawn_smoke(parent, flame_pos, SpellPalette.SMOKE_OUT, 0.85, 0.85, 8)
	_spawn_burst(parent, flame_pos, SpellPalette.EMBER_DIE, 0.22, 0.65, 6, ParticleBurstVfx.Profile.SPARK)
