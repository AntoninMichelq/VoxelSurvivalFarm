class_name SkyRig extends Node3D
## Ciel, astre, ambiance, brouillard, nuages dodus, eau, meteo visible.
var world: Node3D; var gen: WorldGen
var sun := DirectionalLight3D.new(); var fill := DirectionalLight3D.new(); var env := Environment.new(); var we := WorldEnvironment.new(); var sky_mat := ShaderMaterial.new()
var water := MeshInstance3D.new(); var water_mat := ShaderMaterial.new(); var bruit: Texture2D
var rain: GPUParticles3D; var snow: GPUParticles3D; var dust: GPUParticles3D; var ash: GPUParticles3D; var bubbles: GPUParticles3D; var flies: GPUParticles3D; var leaves: GPUParticles3D
var toits := GPUParticlesCollisionHeightField3D.new(); var _tt := 0.0 ## arrete pluie, neige, sable et cendres sur les toits
var clouds := Node3D.new(); var _cm: Array[MultiMeshInstance3D] = []; var _drift := 0.0
var view_dist := 700.0; var q := 2; var compat := false
var fog_c := Color("bcd3e2"); var fog_d := 1.0; var water_c := Color("23808c"); var aurora := 0.0
var wet := 0.0; var snowy := 0.0; var cover := 0.0; var sandy := 0.0; var ashy := 0.0; var misty := 0.0; var flash := 0.0; var _bolt := 8.0; var underwater := false; var day := 1.0; var wind := .3
var _g := RandomNumberGenerator.new()
const G := {"w_centre": Vector4.ZERO, "w_soleil": Vector4(0, 1, 0, 1), "w_meteo": Vector4.ZERO, "w_hor": Vector4(.6, .75, .9, 1), "w_zen": Vector4(.2, .4, .8, 1), "w_lum": Vector4(1, 1, 1, 1)}
static var _globals := false
static func declare() -> void: ## parametres globaux des shaders du monde
	if _globals: return
	_globals = true
	for k in G: RenderingServer.global_shader_parameter_add(k, RenderingServer.GLOBAL_VAR_TYPE_VEC4, G[k])
static func gset(k: String, v: Vector4) -> void: RenderingServer.global_shader_parameter_set(k, v)
func setup(w: Node3D, noise: Texture2D) -> void:
	world = w; gen = w.gen; bruit = noise; compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var sky := Sky.new(); sky_mat.shader = load("res://shaders/ciel.gdshader"); sky_mat.set_shader_parameter("bruit", bruit); sky.sky_material = sky_mat; sky.radiance_size = Sky.RADIANCE_SIZE_32; sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_sky_contribution = 0.0; env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 6.0
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_density = 1.0
	we.environment = env; add_child(we)
	sun.shadow_enabled = true; sun.light_angular_distance = 0.0; sun.shadow_bias = .07; sun.shadow_normal_bias = 2.4; sun.shadow_blur = .7; sun.directional_shadow_blend_splits = true; add_child(sun)
	fill.shadow_enabled = false; fill.light_specular = 0.0; fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(fill)
	var pm := PlaneMesh.new(); pm.size = Vector2(2400, 2400); pm.subdivide_depth = 24; pm.subdivide_width = 24; water.mesh = pm; water_mat.shader = load("res://shaders/eau.gdshader"); water_mat.set_shader_parameter("bruit", bruit)
	water.material_override = water_mat; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; water.extra_cull_margin = 100; add_child(water)
	_particles(); _clouds()
func configure(quality: int, dist: float, shadows: bool) -> void:
	q = quality; view_dist = dist; (water.mesh as PlaneMesh).size = Vector2.ONE * maxf(2400.0, dist * 2.0 + 200.0)
	sun.shadow_enabled = shadows and q > 0; sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][q]
	sun.directional_shadow_max_distance = [40.0, 60.0, 100.0, 180.0][q]; sun.directional_shadow_split_1 = .08 if q == 3 else .2; sun.directional_shadow_split_2 = .22; sun.directional_shadow_split_3 = .5
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][q], q < 3)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	env.ssao_enabled = q >= 2 and not compat; env.ssao_radius = 1.4; env.ssao_intensity = 2.0; env.ssao_power = 1.4; env.ssao_light_affect = .08; env.ssao_detail = .6
	env.glow_enabled = q >= 1; env.glow_intensity = .55; env.glow_bloom = .03; env.glow_hdr_threshold = 1.15; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.volumetric_fog_enabled = q >= 3 and not compat; env.volumetric_fog_length = 90.0; env.volumetric_fog_gi_inject = 0.0; env.volumetric_fog_ambient_inject = .5; env.volumetric_fog_anisotropy = .55
	water_mat.set_shader_parameter("reflets", [0, 0, 14, 22][q])
	var vp := get_viewport(); if vp: vp.msaa_3d = Viewport.MSAA_2X if q >= 3 else Viewport.MSAA_DISABLED
	for m in _cm: m.multimesh.visible_instance_count = int(m.multimesh.instance_count * [.35, .6, 1.0, 1.0][q])
	for e in [rain, snow, dust, ash]: e.amount_ratio = [.25, .5, .8, 1.0][q]
func _emit(n: int, life: float, box: Vector3, forme: Mesh, size: Vector3, col: Color, dir: Vector3, spd: Vector2, grav: Vector3, lum := 0.0, turb := 0.0) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.preprocess = life; p.local_coords = false; p.emitting = false; p.visibility_aabb = AABB(-box * 2.5 - Vector3(0, 20, 0), box * 5.0 + Vector3(0, 24, 0)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = box; m.direction = dir; m.spread = 8; m.initial_velocity_min = spd.x; m.initial_velocity_max = spd.y; m.gravity = grav; m.scale_min = .6; m.scale_max = 1.3
	if turb > 0.0: m.turbulence_enabled = true; m.turbulence_noise_strength = turb; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = .1; m.turbulence_influence_max = .3
	p.process_material = m; var b := Formes.etire(forme, size); m.particle_flag_align_y = size.y > size.x * 1.5; var s := StandardMaterial3D.new(); s.albedo_color = col; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.vertex_color_use_as_albedo = true; s.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER; s.distance_fade_min_distance = maxf(.5, minf(size.x, size.y) * 24.0); s.distance_fade_max_distance = s.distance_fade_min_distance + 1.3 # une bulle ou un flocon colle a l'oeil fait un gros disque blanc
	if col.a < 1.0: s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if lum > 0.0: s.emission_enabled = true; s.emission = col; s.emission_energy_multiplier = lum
	s.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM; s.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE; s.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS; s.stencil_reference = 1 # ni trait noir autour des flocons
	b.surface_set_material(0, s); p.draw_pass_1 = b; add_child(p); return p
func _particles() -> void:
	rain = _emit(2600, .75, Vector3(17, 1, 17), Formes.larme(), Vector3(.034, .42, .034), Color(.68, .80, .95, .42), Vector3(.12, -1, .05), Vector2(23, 28), Vector3.ZERO)
	snow = _emit(2600, 6.0, Vector3(20, 1, 20), Formes.grain(), Vector3.ONE * .10, Color(1.0, 1.0, 1.0), Vector3(.25, -1, .1), Vector2(1.8, 3.2), Vector3.ZERO, 0.0, 1.2)
	dust = _emit(1700, 1.6, Vector3(18, 7, 18), Formes.trait_(), Vector3(.035, .5, .035), Color(.88, .70, .44, .75), Vector3(1, .05, .3), Vector2(16, 24), Vector3.ZERO, 0.0, 2.0)
	ash = _emit(1300, 7.0, Vector3(20, 2, 20), Formes.grain(), Vector3(.08, .05, .07), Color(.36, .33, .32), Vector3(.4, -1, .1), Vector2(1.0, 2.2), Vector3.ZERO, 0.0, 1.5)
	bubbles = _emit(160, 4.0, Vector3(8, 4, 8), Formes.boule(), Vector3.ONE * .075, Color(.75, .93, 1.0, .6), Vector3.UP, Vector2(.4, 1.1), Vector3.ZERO, 0.0, .5)
	flies = _emit(110, 7.0, Vector3(16, 1.6, 16), Formes.grain(), Vector3.ONE * .05, Color(.85, 1.0, .35), Vector3(1, .2, 0), Vector2(.1, .5), Vector3.ZERO, 5.0, 1.4)
	leaves = _emit(130, 8.0, Vector3(18, 2, 18), Formes.feuille(), Vector3(.13, .15, .13), Color.WHITE, Vector3(.6, -1, .3), Vector2(.7, 1.3), Vector3.ZERO, 0.0, 1.6)
	var bm := ShaderMaterial.new(); bm.shader = Formes.shader(Formes.BULLE); bubbles.material_override = bm; leaves.process_material.angle_max = 360.0; leaves.process_material.angular_velocity_max = 140.0; leaves.draw_pass_1.surface_get_material(0).cull_mode = BaseMaterial3D.CULL_DISABLED
	for e in [rain, snow, dust, ash, leaves]: e.process_material.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	rain.fixed_fps = 60; rain.collision_base_size = .4 # une goutte avance de 40 cm par pas de calcul
	toits.size = Vector3(48, 40, 48); toits.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_256; toits.visible = false; add_child(toits)
func _clouds() -> void:
	add_child(clouds); _g.seed = Game.seed_ + 77
	for g in 3:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Formes.nuage(g); mm.instance_count = 18
		for i in 18: var s := _g.randf_range(48, 130); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _g.randf_range(-.6, .6) + (PI if i % 2 else 0.0)).scaled(Vector3(s, s * _g.randf_range(.75, 1.0), s)), Vector3(_g.randf_range(-900, 900), _g.randf_range(105, 165), _g.randf_range(-900, 900))))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(-1100, 80, -1100), Vector3(2200, 160, 2200))
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/nuage.gdshader"); mi.material_override = m; clouds.add_child(mi); _cm.append(mi)
static func ramp(x: float, keys: Array) -> Color:
	for i in range(1, keys.size()):
		if x <= keys[i][0]: return Color(keys[i - 1][1]).lerp(Color(keys[i][1]), clampf((x - keys[i - 1][0]) / (keys[i][0] - keys[i - 1][0]), 0, 1))
	return Color(keys[-1][1])
const ZEN := [[-.34, "0a1130"], [-.14, "1a2352"], [0.0, "3a4488"], [.16, "4a6fb4"], [.36, "3a74c4"], [.6, "2c69c0"]]
const HOR := [[-.34, "1a2750"], [-.16, "3a3866"], [-.04, "c4606a"], [.06, "ff9a62"], [.20, "ffcf98"], [.40, "c4dce8"], [.7, "b4daf0"]]
const LUE := [[-.24, "000000"], [-.12, "5a2350"], [-.02, "e8503c"], [.10, "ff7a34"], [.24, "a85e2c"], [.42, "000000"]]
const SOL := [[-.06, "ff4a24"], [.08, "ff8040"], [.24, "ffb878"], [.42, "ffe0b4"], [.65, "fff2de"]]
func step(dt: float, focus: Vector3, cam: Vector3, b: Dictionary, meteo: String) -> void:
	var bi: Biomes.Biome = gen.bio.list[b.id]; var k := 1.0 - exp(-dt * .6)
	# --- meteo locale
	var tgt := {"clair": [.12, 0, 0, 0, 0, .3], "pluie": [.85, 1, 0, 0, 0, .55], "orage": [1, 1, 0, 0, 0, 1], "neige": [.8, 0, 0, 0, .25, .4], "brume": [.6, 0, 0, 0, 1, .1], "tempete_sable": [.7, 0, 1, 0, .3, 1], "cendres": [.9, 0, 0, 1, .3, .35]}
	var t: Array = tgt.get(meteo, tgt.clair); cover = lerpf(cover, t[0], k); wet = lerpf(wet, t[1], k); sandy = lerpf(sandy, t[2], k); ashy = lerpf(ashy, t[3], k); misty = lerpf(misty, t[4], k); wind = lerpf(wind, t[5], k)
	snowy = lerpf(snowy, 1.0 if meteo == "neige" else 0.0, 1.0 - exp(-dt * (.05 if meteo == "neige" else .025)))
	fog_c = fog_c.lerp(bi.fog, k); fog_d = lerpf(fog_d, bi.fog_d, k); water_c = water_c.lerp(bi.water, k); aurora = lerpf(aurora, 1.0 if b.clim in ["froid", "cristal"] and cover < .5 else 0.0, k)
	# --- astres
	var tj := fposmod(Game.time - 5.5, 24.0); var a := tj / 15.0 * PI if tj < 15.0 else PI + (tj - 15.0) / 9.0 * PI; var sd := Vector3(cos(a), sin(a) * .92 + .05, -.42 * sin(a) - .18).normalized(); var md := Vector3(-cos(a) * .9, -sin(a) * .85 + .12, .38).normalized(); var s := sd.y
	day = smoothstep(-.12, .22, s); var night := 1.0 - smoothstep(-.18, .02, s); var gris := cover * .8; var noir := lerpf(1.0, .42, clampf(cover * 5.0 - 4.2, 0, 1) * wet)
	var zen := ramp(s, ZEN); var hor := ramp(s, HOR); var lue := ramp(s, LUE); var sol := ramp(s, SOL)
	var tint := Color(fog_c.r / maxf(fog_c.get_luminance(), .2), fog_c.g / maxf(fog_c.get_luminance(), .2), fog_c.b / maxf(fog_c.get_luminance(), .2)) * lerpf(.78, 1.0, fog_c.get_luminance())
	hor = hor.lerp(hor * tint, .55); var gl := hor.get_luminance(); var gz := zen.get_luminance()
	hor = hor.lerp(Color(gl, gl * 1.02, gl * 1.06) * .82, gris); zen = zen.lerp(Color(gz * 1.3, gz * 1.35, gz * 1.45), gris); hor = Color(hor.r * noir, hor.g * noir, hor.b * noir * 1.06); zen = Color(zen.r * noir, zen.g * noir, zen.b * noir * 1.06); lue *= 1.0 - gris * .85
	if sandy > .01: hor = hor.lerp(Color(.80, .58, .34) * (.12 + .88 * day), sandy); zen = zen.lerp(Color(.58, .42, .27) * (.1 + .9 * day), sandy * .9)
	if ashy > .01: hor = hor.lerp(Color(.36, .29, .27) * (.15 + .85 * day), ashy * .85); zen = zen.lerp(Color(.20, .17, .17) * (.1 + .9 * day), ashy * .85)
	flash = maxf(0.0, flash - dt * 4.5)
	# --- lumieres : un seul astre porte les ombres, bascule quand il est eteint
	var su := smoothstep(-.03, .16, s); var mo := smoothstep(.02, .25, md.y) * night
	var dir := sd if su > 0.0 else md; var up := Vector3.UP if absf(dir.y) < .98 else Vector3.RIGHT
	sun.look_at_from_position(Vector3.ZERO, -Vector3(dir.x, maxf(dir.y, .07), dir.z), up)
	sun.light_color = sol if su > 0.0 else Color(.42, .60, 1.0); sun.light_energy = (su * 1.5 if su > 0.0 else mo * .62) * (1.0 - gris * .72) * (1.0 - ashy * .4); sun.visible = sun.light_energy > .003
	fill.look_at_from_position(Vector3.ZERO, -Vector3(-dir.x * .7, .75, -dir.z * .7 + .2), Vector3.RIGHT); fill.light_color = zen.lerp(Color(.85, .9, 1.0), .65); fill.light_energy = lerpf(.24, .30, day) + flash * 2.5
	var amb := zen.lerp(hor, .5).lerp(Color(.70, .73, .78), .55 * day); env.ambient_light_color = amb.lerp(Color(.30, .40, .72), night * .75); env.ambient_light_energy = lerpf(1.25, .92, day) * lerpf(.8, 1.0, noir) * (1.0 - ashy * .3) + flash * .8
	env.tonemap_exposure = lerpf(1.2, 1.0, day); env.adjustment_enabled = true; env.adjustment_saturation = lerpf(.72, 1.04, day)
	if compat: env.ambient_light_energy *= 2.5; fill.light_energy *= 1.8; sun.light_energy *= .8 # ce rendu eclaire moins les ombres
	# --- brouillard
	underwater = cam.y < -.03
	if underwater:
		var dep := exp(cam.y * .045); var wc := water_c.lightened(.12) * (.14 + .86 * day) * (.35 + .65 * dep); env.fog_light_color = wc; env.fog_light_energy = 1.0; env.fog_depth_begin = 0.0; env.fog_depth_end = lerpf(34.0, 78.0, dep * (.35 + .65 * day)); env.fog_depth_curve = .62; env.fog_sky_affect = 1.0; env.fog_height_density = 0.0; env.fog_sun_scatter = 0.0
		env.ambient_light_color = amb.lerp(water_c, .7); env.ambient_light_energy *= 1.2 + .9 * dep; sun.light_energy *= dep; sun.light_color = sun.light_color.lerp(Color(.45, .9, 1.0), .6)
		if env.volumetric_fog_enabled: env.volumetric_fog_density = .02; env.volumetric_fog_albedo = water_c
	else:
		var den := 1.0 + maxf(fog_d - 1.0, 0.0) * .32 + misty * 7.0 + sandy * 15.0 + ashy * 4.0 + wet * .9 + night * .25
		env.fog_depth_begin = 2.0; env.fog_depth_end = view_dist * .96 / den; env.fog_depth_curve = lerpf(1.75, .85, clampf((den - 1.0) / 5.0, 0, 1))
		env.fog_light_color = hor; env.fog_light_energy = 1.0; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = 0.0; env.fog_sun_scatter = .14 * su * (1.0 - gris)
		env.fog_height = 3.0; env.fog_height_density = clampf((fog_d - 1.6) * .012, 0, .06) + misty * .03
		if env.volumetric_fog_enabled: env.volumetric_fog_density = .0022 * fog_d + misty * .012 + wet * .003; env.volumetric_fog_albedo = Color(.9, .93, 1.0); env.volumetric_fog_emission = hor * .02
	Models.brume(env.fog_depth_end, env.fog_depth_curve)
	# --- parametres partages
	var bsky := clampf(misty * .75 + sandy * .95 + ashy * .55 + clampf((fog_d - 3.0) * .14, 0, .4), 0, 1)
	for e in [["soleil", sd], ["lune", md], ["zenith", zen], ["horizon", hor], ["lueur", lue], ["teinte_soleil", sol], ["etoiles", night * (1.0 - cover)], ["aurore", aurora * night * (1.0 - cover)], ["voile", cover], ["eclair", flash], ["brume", bsky], ["nuit", night], ["phase", fposmod((Game.day + int(Game.time > 12.0)) * .125, 1.0) * 2.0 - 1.0]]: sky_mat.set_shader_parameter(e[0], e[1])
	var hl := hor.srgb_to_linear(); var zl := zen.srgb_to_linear(); var lum := (sun.light_color.srgb_to_linear() * sun.light_energy * .42 + env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy * .75)
	gset("w_centre", Vector4(focus.x, focus.y, focus.z, focus.y)); gset("w_soleil", Vector4(dir.x, dir.y, dir.z, day * (1.0 - gris * .6))); gset("w_meteo", Vector4(wet, snowy, wind, q))
	gset("w_hor", Vector4(hl.r, hl.g, hl.b, 1)); gset("w_zen", Vector4(zl.r, zl.g, zl.b, 1)); gset("w_lum", Vector4(lum.r + flash, lum.g + flash, lum.b + flash * 1.2, 1)); water_mat.set_shader_parameter("couleur", water_c)
	water.position = Vector3(snappedf(cam.x, 8), 0, snappedf(cam.z, 8))
	# --- nuages
	_drift += dt * (1.2 + wind * 3.0); clouds.position = Vector3(fposmod(_drift, 1800.0) - 900.0, 0, 0); clouds.visible = not underwater and sandy < .5 and misty < .6 and ashy < .5
	for i in _cm.size():
		var m: ShaderMaterial = _cm[i].material_override; m.set_shader_parameter("clair", hor.lerp(Color.WHITE, .55 * day) * (.35 + .75 * day) * lerpf(.6, 1.0, noir) + lue * .3 + Color(.13, .16, .26) * night); m.set_shader_parameter("ombre", hor.lerp(zen, .55) * (.75 - .25 * cover) + Color(.035, .045, .10) * night); m.set_shader_parameter("centre", Vector2(cam.x, cam.z)); m.set_shader_parameter("horizon", hor); m.set_shader_parameter("couvert", cover)
	# --- particules
	var ab := cam.y > -.1; _on(rain, wet > .15 and ab, cam + Vector3(-1, 11, 0)); _on(snow, meteo == "neige" and ab, cam + Vector3(-3, 9, 0)); _on(dust, sandy > .2 and ab, cam + Vector3(-12, 2, 0)); _on(ash, ashy > .15 and ab, cam + Vector3(-2, 8, 0)); _on(bubbles, underwater, cam)
	_on(flies, night > .6 and ab and wet < .2 and b.clim in ["tempere", "humide", "chaud"] and q > 0, focus + Vector3(0, 1.4, 0))
	var pet: bool = b.fam in ["cerisiers", "automne", "sequoias"] and ab and q > 0; if pet: leaves.draw_pass_1.surface_get_material(0).albedo_color = Color(bi.acc[1] if bi.acc[0] == 1 else "f4b0c8") * (.25 + .75 * day)
	_on(leaves, pet, cam + Vector3(-2, 6, 0))
	_tt -= dt
	if _tt <= 0.0: # refaite seulement si l'on bouge ou si l'on batit
		_tt = .5; toits.visible = ab and [rain, snow, dust, ash, leaves].any(func(e): return e.emitting) and Game.structures != null and Game.structures.near(cam, 16.0).size() > 0
		var tp := Vector3(snappedf(cam.x, 4.0), snappedf(cam.y, 4.0) + (Game.structures.structures.size() % 50) * .01, snappedf(cam.z, 4.0)) if toits.visible else toits.position
		if tp != toits.position: toits.position = tp
	# --- orage
	if meteo == "orage":
		_bolt -= dt
		if _bolt <= 0: _bolt = _g.randf_range(4, 14); _strike(cam)
func _on(p: GPUParticles3D, on: bool, at: Vector3) -> void:
	if p.emitting != on: p.emitting = on
	p.visible = on
	if on: p.global_position = at
func _strike(cam: Vector3) -> void: ## eclair de dessin anime : zigzag effile, coeur blanc borde de bleu, une fourche
	flash = 1.0; var a := _g.randf() * TAU; var r := _g.randf_range(60, 260); var p := Vector3(cam.x + cos(a) * r, 120, cam.z + sin(a) * r); var y1: float = gen.height(p.x, p.z)
	var x := Vector3(-sin(a), 0, cos(a)); var av := Vector3(-cos(a), 0, -sin(a)); var l := [p]; var sg := 1.0
	while p.y > y1: p += x * sg * _g.randf_range(5, 13) + Vector3(0, -_g.randf_range(8, 17) if sg > 0 else -_g.randf_range(1, 5), 0); sg = -sg; l.append(Vector3(p.x, maxf(p.y, y1), p.z))
	var k := l.size() / 2; var f := [l[k]]
	for i in 4: f.append(f[-1] + x * (9.0 if i % 2 == 0 else -4.0) * (1.0 if k % 2 else -1.0) + Vector3(0, -9 if i % 2 == 0 else -4, 0))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in [[l, 2.6, Color(.45, .62, 1.0), 0.0], [f, 1.7, Color(.45, .62, 1.0), 0.0], [l, 1.3, Color.WHITE, 1.0], [f, .8, Color.WHITE, 1.0]]:
		var q: Array = e[0]
		for i in q.size() - 1:
			var w0: float = e[1] * (1.0 - .8 * i / (q.size() - 1)); var w1: float = e[1] * (1.0 - .8 * (i + 1) / (q.size() - 1)); var d: Vector3 = (q[i + 1] - q[i] as Vector3).normalized(); var c := d.cross(av); var o: Vector3 = av * e[3]; var u: Vector3 = d * w0 * .6
			for v in [q[i] - u - c * w0, q[i + 1] - c * w1, q[i + 1] + c * w1, q[i] - u - c * w0, q[i + 1] + c * w1, q[i] - u + c * w0]: st.set_color(e[2]); st.add_vertex(v + o)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = Color(2.2, 2.2, 2.4); m.disable_fog = true; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	var tw := create_tween(); tw.tween_interval(.09); tw.tween_callback(func(): mi.visible = false); tw.tween_interval(.06); tw.tween_callback(func(): mi.visible = true; flash = .8); tw.tween_interval(.10); tw.tween_callback(mi.queue_free)
	get_tree().create_timer(r / 340.0 + .1).timeout.connect(func(): if is_inside_tree(): Sfx.at("tonnerre", Vector3(p.x, 30, p.z), 4.0, _g.randf_range(.85, 1.1)))
