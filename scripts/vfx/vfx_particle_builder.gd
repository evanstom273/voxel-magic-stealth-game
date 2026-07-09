extends RefCounted
class_name VfxParticleBuilder

const ENERGY_SUBTLE := 1.6
const ENERGY_NORMAL := 2.4
const ENERGY_IMPACT := 3.8
const ENERGY_CURSE := 4.5


static func make_particle_material(color: Color, emission_energy: float = ENERGY_NORMAL) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, color.a * 0.85)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = emission_energy
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	return mat


static func make_quad_pass(size: float) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	return quad


static func apply_common(particles: GPUParticles3D, amount: int, lifetime: float, one_shot: bool, explosiveness: float) -> void:
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = one_shot
	particles.explosiveness = explosiveness
	particles.randomness = 0.15
	particles.local_coords = false
	particles.visibility_aabb = AABB(Vector3(-12, -12, -12), Vector3(24, 24, 24))
	particles.fixed_fps = 0
	particles.interpolate = true
