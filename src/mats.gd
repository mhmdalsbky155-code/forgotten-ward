class_name Mats
extends RefCounted

# Shared material library. Geometry is merged per material by Build, so each
# material is created once and reused everywhere. UV scale is baked into the
# mesh, which is why the tile size lives here.

const TEX := "res://textures/"

const TILE := {
	"floor_tile": 1.8,
	"floor_lino": 2.6,
	"floor_concrete": 3.2,
	"floor_carpet": 1.6,
	"wall_paint": 2.2,
	"wall_tile": 0.9,
	"wall_paper": 2.2,
	"wall_plaster": 2.6,
	"ceiling": 2.4,
	"metal": 1.1,
	"metal_rust": 0.9,
	"wood": 1.2,
	"fabric": 0.7,
}

const BASE := {
	"floor_tile": ["large_grey_tiles", Color(0.78, 0.8, 0.75)],
	"floor_lino": ["old_linoleum_flooring_01", Color(0.5, 0.56, 0.56)],
	"floor_concrete": ["concrete_floor_worn_001", Color(0.58, 0.62, 0.62)],
	"floor_carpet": ["dirty_carpet", Color(0.4, 0.36, 0.32)],
	"wall_paint": ["painted_plaster_wall", Color(0.62, 0.68, 0.66)],
	"wall_tile": ["long_white_tiles", Color(0.66, 0.72, 0.7)],
	"wall_paper": ["decrepit_wallpaper", Color(0.6, 0.55, 0.48)],
	"wall_plaster": ["plastered_wall_05", Color(0.8, 0.84, 0.86)],
	"ceiling": ["ceiling_interior", Color(0.58, 0.6, 0.6)],
	"metal": ["metal_plate", Color(0.78, 0.8, 0.82)],
	"metal_rust": ["rusty_metal", Color(0.75, 0.62, 0.5)],
	"wood": ["wood_planks", Color(0.66, 0.55, 0.44)],
	"fabric": ["denim_fabric", Color(0.75, 0.8, 0.85)],
}

static var _cache: Dictionary = {}
static var _tex_cache: Dictionary = {}

static func tex_of(base: String, suffix: String) -> Texture2D:
	var f := TEX + base + "_" + suffix + ".jpg"
	if not _tex_cache.has(f):
		_tex_cache[f] = load(f)
	return _tex_cache[f]

static func tile(key: String) -> float:
	return TILE.get(key, 2.0)

static func get_mat(key: String) -> Material:
	if _cache.has(key):
		return _cache[key]
	var m := _plain(key)
	_cache[key] = m
	return m

static func _std(base: String, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex_of(base, "color")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = tex_of(base, "normal")
	m.normal_scale = 0.85
	var arm := tex_of(base, "orm")
	if arm != null:
		m.ao_enabled = true
		m.ao_texture = arm
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.ao_light_affect = 0.55
		m.roughness_texture = arm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic_texture = arm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.metallic = 1.0
		m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_BACK
	return m

static func _plain(key: String) -> Material:
	if BASE.has(key):
		var m0 := _std(BASE[key][0], BASE[key][1])
		if key.begins_with("floor"):
			# the floors read as a black void under the torch: worn hospital
			# flooring is polished enough to throw the beam back at you
			m0.cull_mode = BaseMaterial3D.CULL_DISABLED
			m0.roughness = 0.55
			m0.metallic = 0.05
			m0.albedo_color = Color(
				minf(m0.albedo_color.r * 1.35, 1.0),
				minf(m0.albedo_color.g * 1.35, 1.0),
				minf(m0.albedo_color.b * 1.35, 1.0))
		return m0
	match key:
		"rubber":
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.07, 0.07, 0.075)
			m.roughness = 0.95
			return m
		"dark":
			var m2 := StandardMaterial3D.new()
			m2.albedo_color = Color(0.02, 0.02, 0.02)
			m2.roughness = 1.0
			return m2
		"paper":
			var m3 := StandardMaterial3D.new()
			m3.albedo_color = Color(0.86, 0.83, 0.74)
			m3.roughness = 0.9
			return m3
		"blood":
			var m4 := StandardMaterial3D.new()
			m4.albedo_color = Color(0.13, 0.015, 0.012)
			m4.roughness = 0.35
			m4.metallic = 0.1
			return m4
		"paint_white":
			var m5 := StandardMaterial3D.new()
			m5.albedo_color = Color(0.78, 0.78, 0.75)
			m5.roughness = 0.7
			return m5
		"paint_green":
			var m6 := StandardMaterial3D.new()
			m6.albedo_color = Color(0.16, 0.22, 0.17)
			m6.roughness = 0.6
			return m6
		"paint_red":
			var m7 := StandardMaterial3D.new()
			m7.albedo_color = Color(0.28, 0.06, 0.05)
			m7.roughness = 0.6
			return m7
		"paint_blue":
			var m8 := StandardMaterial3D.new()
			m8.albedo_color = Color(0.1, 0.16, 0.24)
			m8.roughness = 0.6
			return m8
		"chrome":
			var m9 := StandardMaterial3D.new()
			m9.albedo_color = Color(0.6, 0.62, 0.65)
			m9.metallic = 0.9
			m9.roughness = 0.35
			return m9
		"glass":
			var g := StandardMaterial3D.new()
			g.albedo_color = Color(0.5, 0.55, 0.55, 0.22)
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.roughness = 0.05
			g.metallic = 0.3
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			return g
		"lamp_warm":
			return emissive(Color(1.0, 0.82, 0.58), 2.6)
		"lamp_cold":
			return emissive(Color(0.78, 0.9, 1.0), 2.2)
		"lamp_dead":
			var d := StandardMaterial3D.new()
			d.albedo_color = Color(0.15, 0.15, 0.14)
			d.roughness = 0.5
			return d
		"exit_green":
			return emissive(Color(0.15, 0.9, 0.35), 3.0)
		"skin":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.62, 0.5, 0.44)
			s.roughness = 0.72
			return s
		"skin_pale":
			var s2 := StandardMaterial3D.new()
			s2.albedo_color = Color(0.56, 0.53, 0.52)
			s2.roughness = 0.9
			return s2
		"gown":
			var g2 := StandardMaterial3D.new()
			g2.albedo_color = Color(0.46, 0.5, 0.49)
			g2.roughness = 0.95
			return g2
		"gown_blood":
			var g3 := StandardMaterial3D.new()
			g3.albedo_color = Color(0.16, 0.028, 0.026)
			g3.roughness = 0.55
			return g3
		"hair":
			var h := StandardMaterial3D.new()
			h.albedo_color = Color(0.03, 0.025, 0.02)
			h.roughness = 0.5
			return h
		"jacket":
			var j := StandardMaterial3D.new()
			j.albedo_color = Color(0.14, 0.15, 0.15)
			j.roughness = 0.8
			return j
		"denim":
			var dj := StandardMaterial3D.new()
			dj.albedo_color = Color(0.2, 0.23, 0.3)
			dj.roughness = 0.9
			return dj
		"boot":
			var b := StandardMaterial3D.new()
			b.albedo_color = Color(0.06, 0.05, 0.05)
			b.roughness = 0.7
			return b
		_:
			var fallback := StandardMaterial3D.new()
			fallback.albedo_color = Color(0.4, 0.4, 0.4)
			return fallback

static func emissive(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.6
	return m

static func textured(path: String, tint := Color(1, 1, 1), unshaded := false) -> StandardMaterial3D:
	var key := "tex:" + path + ":" + tint.to_html() + ":" + str(unshaded)
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	var t = load(path)
	if t != null:
		m.albedo_texture = t
	m.albedo_color = tint
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.roughness = 0.85
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = m
	return m

static func decal(path: String, tint := Color(1, 1, 1)) -> StandardMaterial3D:
	var key := "decal:" + path + ":" + tint.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	var t = load(path)
	if t != null:
		m.albedo_texture = t
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.render_priority = 1
	_cache[key] = m
	return m
