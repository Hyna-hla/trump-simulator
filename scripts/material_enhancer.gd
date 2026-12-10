class_name MaterialEnhancer
extends RefCounted

static var _cache: Dictionary = {}


static func get_asphalt_mat() -> ShaderMaterial:
	if _cache.has("asphalt"):
		return _cache["asphalt"] as ShaderMaterial
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;

varying vec3 v_wpos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grain = vnoise(v_wpos.xz * 26.0) * 0.65 + vnoise(v_wpos.xz * 75.0) * 0.35;
	float macro = vnoise(v_wpos.xz * 1.4);
	// Subtle polished tire tracks along lane centers (|x| ~ 3.7 and 7.4)
	float track1 = exp(-pow((abs(v_wpos.x) - 3.7) / 0.85, 2.0));
	float track2 = exp(-pow((abs(v_wpos.x) - 7.4) / 0.85, 2.0));
	float wear = clamp(track1 + track2, 0.0, 1.0);

	vec3 base_c = mix(vec3(0.068, 0.074, 0.088), vec3(0.115, 0.122, 0.140), grain * 0.7 + macro * 0.3);
	base_c = mix(base_c, base_c * 0.82, wear * 0.45);
	ALBEDO = base_c;
	ROUGHNESS = clamp(0.84 - wear * 0.24 - grain * 0.08, 0.42, 0.92);
	SPECULAR = 0.45;
}
"""
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = sh
	_cache["asphalt"] = sm
	return sm


static func get_lawn_mat() -> ShaderMaterial:
	if _cache.has("lawn"):
		return _cache["lawn"] as ShaderMaterial
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;

varying vec3 v_wpos;

float hash21(vec2 p) {
	p = fract(p * vec2(234.17, 567.89));
	p += dot(p, p + 33.41);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Manicured National Mall stadium-mowed grass stripes!
	float stripe = smoothstep(-0.25, 0.25, sin(v_wpos.z * 0.62));
	float patch_n = vnoise(v_wpos.xz * 0.35);
	float blade = vnoise(v_wpos.xz * 18.0);
	vec3 dark_turf = vec3(0.075, 0.265, 0.095);
	vec3 bright_turf = vec3(0.135, 0.365, 0.125);
	vec3 col = mix(dark_turf, bright_turf, stripe * 0.65 + patch_n * 0.35);
	col *= (0.86 + 0.28 * blade);
	ALBEDO = col;
	ROUGHNESS = 0.82 - blade * 0.10;
	SPECULAR = 0.25;
}
"""
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = sh
	_cache["lawn"] = sm
	return sm


static func get_paving_mat() -> ShaderMaterial:
	if _cache.has("paving"):
		return _cache["paving"] as ShaderMaterial
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;

varying vec3 v_wpos;

float hash21(vec2 p) {
	p = fract(p * vec2(317.13, 189.71));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 tile_uv = v_wpos.xz * 1.15;
	vec2 tid = floor(tile_uv);
	vec2 tf = fract(tile_uv);
	float mortar = smoothstep(0.0, 0.045, tf.x) * smoothstep(0.0, 0.045, 1.0 - tf.x)
	             * smoothstep(0.0, 0.045, tf.y) * smoothstep(0.0, 0.045, 1.0 - tf.y);
	float rnd = hash21(tid);
	vec3 stone = mix(vec3(0.58, 0.56, 0.52), vec3(0.69, 0.67, 0.62), rnd);
	vec3 grout = vec3(0.34, 0.33, 0.31);
	ALBEDO = mix(grout, stone, mortar);
	ROUGHNESS = mix(0.88, 0.54, mortar);
}
"""
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = sh
	_cache["paving"] = sm
	return sm


static func get_velvet_carpet_mat() -> ShaderMaterial:
	if _cache.has("carpet"):
		return _cache["carpet"] as ShaderMaterial
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;

varying vec3 v_wpos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 37.5);
	return fract(p.x * p.y);
}

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float weave = hash21(floor(v_wpos.xz * 60.0));
	float inner_border = smoothstep(1.56, 1.62, abs(v_wpos.x)) * (1.0 - smoothstep(1.66, 1.72, abs(v_wpos.x)));
	vec3 crimson = vec3(0.56, 0.025, 0.040) * (0.90 + 0.18 * weave);
	vec3 gold_line = vec3(0.92, 0.72, 0.16);
	ALBEDO = mix(crimson, gold_line, inner_border * 0.85);
	ROUGHNESS = mix(0.68, 0.25, inner_border);
	METALLIC = inner_border * 0.75;
	RIM = 0.38;
	RIM_TINT = 0.65;
}
"""
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = sh
	_cache["carpet"] = sm
	return sm


static func get_water_mat() -> ShaderMaterial:
	if _cache.has("water"):
		return _cache["water"] as ShaderMaterial
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;

varying vec3 v_lpos;

void vertex() {
	v_lpos = VERTEX;
}

void fragment() {
	float r = length(v_lpos.xz);
	float rings = sin(r * 11.0 - TIME * 4.8) * 0.5 + 0.5;
	float rip2 = sin(v_lpos.x * 9.0 + TIME * 3.1) * cos(v_lpos.z * 9.0 - TIME * 2.7);
	vec3 deep_c = vec3(0.05, 0.36, 0.54);
	vec3 foam_c = vec3(0.55, 0.88, 0.98);
	float foam = smoothstep(0.75, 0.98, rings) * 0.42 + smoothstep(3.4, 3.8, r) * 0.45;
	ALBEDO = mix(deep_c, foam_c, clamp(foam, 0.0, 1.0));
	ROUGHNESS = 0.05;
	SPECULAR = 0.92;
	NORMAL = normalize(NORMAL + vec3(rip2 * 0.12, 0.0, (rings - 0.5) * 0.12));
}
"""
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = sh
	_cache["water"] = sm
	return sm


static func make_fresnel_aura_mat(rim_color: Color, rim_power: float = 3.2, pulse_speed: float = 4.0) -> ShaderMaterial:
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;

uniform vec4 u_color : source_color = vec4(1.0, 0.78, 0.18, 1.0);
uniform float u_rim_power = 3.2;
uniform float u_pulse_speed = 4.0;

void fragment() {
	float ndv = abs(dot(NORMAL, VIEW));
	float fres = pow(clamp(1.0 - ndv, 0.0, 1.0), u_rim_power);
	float wave = 0.82 + 0.18 * sin(TIME * u_pulse_speed + VERTEX.y * 6.0);
	ALBEDO = u_color.rgb * (1.35 * wave);
	// Center stays transparent (0.015) so character inside is 100% razor-sharp!
	ALPHA = clamp(0.015 + fres * 0.82 * u_color.a, 0.0, 0.92);
}
"""
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("u_color", rim_color)
	sm.set_shader_parameter("u_rim_power", rim_power)
	sm.set_shader_parameter("u_pulse_speed", pulse_speed)
	return sm


static func make_energy_beam_mat(core_col: Color, outer_col: Color, scroll_spd: float = 12.0) -> ShaderMaterial:
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 u_core : source_color = vec4(1.0, 0.95, 0.80, 1.0);
uniform vec4 u_outer : source_color = vec4(1.0, 0.28, 0.05, 1.0);
uniform float u_speed = 12.0;

void fragment() {
	float ndv = abs(dot(NORMAL, VIEW));
	float core_f = pow(ndv, 2.4);
	float pulse = 0.80 + 0.20 * sin(UV.y * 28.0 - TIME * u_speed);
	vec3 col = mix(u_outer.rgb, u_core.rgb * 2.2, core_f) * pulse;
	ALBEDO = col;
	ALPHA = clamp((0.28 + 0.72 * pow(ndv, 1.1)) * u_outer.a, 0.0, 1.0);
}
"""
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("u_core", core_col)
	sm.set_shader_parameter("u_outer", outer_col)
	sm.set_shader_parameter("u_speed", scroll_spd)
	return sm


static func make_soft_particle_mat() -> ShaderMaterial:
	if _cache.has("soft_particle"):
		return _cache["soft_particle"] as ShaderMaterial
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0)
	);
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float soft_disc = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	ALBEDO = COLOR.rgb * (1.0 + soft_disc * 0.8);
	ALPHA = COLOR.a * soft_disc;
}
"""
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = sh
	_cache["soft_particle"] = sm
	return sm


static func get_city_grid_mat() -> ShaderMaterial:
	if _cache.has("city_grid"):
		return _cache["city_grid"] as ShaderMaterial
	var sh: Shader = Shader.new()
	sh.code = """
shader_type spatial;
render_mode specular_schlick_ggx;

varying vec3 v_wpos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Grid pitch = 36.0m; block centers at k*36.0; road centers at k*36.0 + 18.0!
	float pitch = 36.0;
	vec2 gp = v_wpos.xz + vec2(18.0);
	vec2 cell_f = fract(gp / pitch) * pitch - vec2(18.0);
	// Now cell_f.x == 0 is N-S avenue centerline, cell_f.y == 0 is E-W avenue centerline!
	float ax = abs(cell_f.x);
	float az = abs(cell_f.y);

	bool on_ns_road = ax < 7.1;
	bool on_ew_road = az < 7.1;
	bool in_intersection = on_ns_road && on_ew_road;
	bool in_city_bounds = abs(v_wpos.x) < 118.0 && abs(v_wpos.z) < 118.0;

	float grain = vnoise(v_wpos.xz * 24.0) * 0.65 + vnoise(v_wpos.xz * 68.0) * 0.35;
	vec3 col = vec3(0.085, 0.28, 0.11) * (0.85 + 0.30 * grain);
	float rough = 0.85;

	if (in_city_bounds) {
		col = mix(vec3(0.068, 0.075, 0.090), vec3(0.115, 0.124, 0.142), grain);
		rough = 0.78 - grain * 0.10;

		// Dashed double-yellow centerline along N-S and E-W avenues (outside intersections)
		if (on_ns_road && !on_ew_road) {
			float dash = step(0.35, fract(v_wpos.z * 0.22));
			if (abs(ax - 0.16) < 0.09 && dash > 0.5) {
				col = vec3(0.95, 0.74, 0.12);
				rough = 0.45;
			}
		}
		if (on_ew_road && !on_ns_road) {
			float dash = step(0.35, fract(v_wpos.x * 0.22));
			if (abs(az - 0.16) < 0.09 && dash > 0.5) {
				col = vec3(0.95, 0.74, 0.12);
				rough = 0.45;
			}
		}

		// Crisp white zebra crosswalk stripes right at avenue mouths (7.3m..9.5m from intersection center)
		if (on_ns_road && az > 7.25 && az < 9.35 && ax < 6.2) {
			float z_stripe = step(0.45, fract(v_wpos.x * 0.85));
			if (z_stripe > 0.5) {
				col = vec3(0.88, 0.90, 0.92);
				rough = 0.52;
			}
		}
		if (on_ew_road && ax > 7.25 && ax < 9.35 && az < 6.2) {
			float x_stripe = step(0.45, fract(v_wpos.z * 0.85));
			if (x_stripe > 0.5) {
				col = vec3(0.88, 0.90, 0.92);
				rough = 0.52;
			}
		}
	}

	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.42;
}
"""
	var sm: ShaderMaterial = ShaderMaterial.new()
	sm.shader = sh
	_cache["city_grid"] = sm
	return sm


static func enhance_hierarchy(root_node: Node) -> void:
	if root_node is MeshInstance3D:
		var mi: MeshInstance3D = root_node as MeshInstance3D
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.mesh.surface_get_material(s_idx)
				if mat != null:
					var mname: String = mat.resource_name
					if mname == "BoulevardAsphalt":
						mi.set_surface_override_material(s_idx, get_asphalt_mat())
					elif mname == "ParkEmeraldLawn":
						mi.set_surface_override_material(s_idx, get_lawn_mat())
					elif mname == "PromenadeStone":
						mi.set_surface_override_material(s_idx, get_paving_mat())
					elif mname == "RoyalCarpetRed":
						mi.set_surface_override_material(s_idx, get_velvet_carpet_mat())
					elif mname == "FountainWater":
						mi.set_surface_override_material(s_idx, get_water_mat())
	for ch: Node in root_node.get_children():
		enhance_hierarchy(ch)
