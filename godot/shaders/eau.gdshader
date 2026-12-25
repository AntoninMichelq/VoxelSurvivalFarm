shader_type spatial;
// Mer, lacs et rivieres : dalles de 25 cm, ecume au rivage, refraction, reflets en espace ecran.
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled;
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D prof : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D bruit : filter_linear, repeat_enable;
uniform int reflets = 16;
uniform vec3 couleur : source_color = vec3(.10, .48, .56);
global uniform vec4 w_centre; global uniform vec4 w_soleil; global uniform vec4 w_meteo; global uniform vec4 w_hor; global uniform vec4 w_zen; global uniform vec4 w_lum;
varying vec3 wp;
float h2(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vague(vec2 p, float t){ return texture(bruit, p / 17.0 + vec2(t * .019, t * .011)).x + texture(bruit, p / 9.0 - vec2(t * .015, -t * .021)).y * .8 + texture(bruit, p / 3.7 + vec2(-t * .03, t * .026)).z * .4; }
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 vue(vec2 uv, mat4 ip){ float z = texture(prof, uv).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = ip * vec4(vec3(uv, z) * 2.0 - 1.0, 1.0);
#else
	vec4 v = ip * vec4(uv * 2.0 - 1.0, z, 1.0);
#endif
	return v.xyz / v.w; }
vec3 ciel(vec3 d){ return mix(w_zen.rgb, w_hor.rgb, pow(1.0 - clamp(d.y, 0.0, 1.0), 4.0)); }
void fragment(){
	float t = floor(TIME * 7.0) / 7.0;
	float dist = length(wp - w_centre.xyz);
	float cs = .25 * exp2(max(0.0, floor(log2(max(dist, 1.0) / 26.0))));
	vec2 c = (floor(wp.xz / cs) + .5) * cs;
	float w0 = vague(c, t), wx = vague(c + vec2(cs, 0.0), t), wz = vague(c + vec2(0.0, cs), t);
	float am = (.10 + .22 * w_meteo.z) * smoothstep(420.0, 20.0, dist);
	vec3 n = normalize(vec3((w0 - wx) * am / max(cs, .3) , 1.0, (w0 - wz) * am / max(cs, .3)));
	vec3 V = normalize(CAMERA_POSITION_WORLD - wp);
	vec2 off = n.xz * .06 / (1.0 + dist * .05);
	vec3 fond = vue(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 f2 = vue(SCREEN_UV + off, INV_PROJECTION_MATRIX);
	if (f2.z > VERTEX.z) { off = vec2(0.0); f2 = fond; }
	float ep = max(0.0, length(f2) - length(VERTEX));      // epaisseur d'eau traversee
	vec3 sw = (INV_VIEW_MATRIX * vec4(fond, 1.0)).xyz; float bas = max(-sw.y, 0.0); // profondeur verticale
	vec3 lum = w_lum.rgb;
	vec3 vu = texture(ecran, SCREEN_UV + off).rgb;
	if (!FRONT_FACING) { // vu de dessous : fenetre de Snell
		float k = smoothstep(.45, .8, -V.y); vec3 s = ciel(vec3(0.0, .7, 0.0)) * 1.25;
		vec3 pro = couleur * lum * .75;
		ALBEDO = mix(pro + step(1.32, w0) * .10 * lum, mix(vu, s, .15) + step(1.30, w0) * .25 * lum, k); ALPHA = 1.0;
	} else {
		vec3 ab = exp(-ep * vec3(.34, .115, .085));
		vec3 dif = couleur * lum * mix(1.0, .62, smoothstep(1.0, 14.0, bas));
		vec3 col = vu * ab + dif * (1.0 - exp(-ep * .20));
		col *= .97 + .06 * h2(floor(wp.xz / cs));
		col += couleur * lum * (.13 * smoothstep(1.10, 1.16, w0) + .16 * smoothstep(1.24, 1.28, w0)) * (1.0 - smoothstep(80.0, 260.0, dist)); // dalles claires
		float fr = .03 + .97 * pow(1.0 - max(dot(n, V), 0.0), 5.0); fr = min(fr, .82);
		vec3 R = reflect(-V, n); R.y = abs(R.y); vec3 re = ciel(R);
		if (reflets > 0 && dist < 260.0) {
			vec3 rv = normalize((VIEW_MATRIX * vec4(R, 0.0)).xyz); vec3 p = VERTEX; float pas = .5 + dist * .03;
			for (int i = 0; i < reflets; i++) {
				p += rv * pas; pas *= 1.22; vec4 q = PROJECTION_MATRIX * vec4(p, 1.0); vec2 uv = q.xy / q.w * .5 + .5;
				if (q.w <= 0.0 || uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) break;
				float dz = vue(uv, INV_PROJECTION_MATRIX).z - p.z;
				if (dz > 0.0 && dz < pas * 2.2) { vec2 b = smoothstep(vec2(0.0), vec2(.12), uv) * smoothstep(vec2(0.0), vec2(.12), 1.0 - uv); re = mix(re, texture(ecran, uv).rgb, b.x * b.y); break; }
			}
		}
		col = mix(col, re, fr);
		// eclats de soleil en carres
		float sp = pow(max(dot(reflect(-V, normalize(n + vec3(h2(c) - .5, 0.0, h2(c + 7.0) - .5) * .10)), w_soleil.xyz), 0.0), 420.0);
		col += w_lum.rgb * step(.4, sp) * .9 * step(-.02, w_soleil.y) * (1.0 - w_meteo.x);
		// ecume : liseres qui avancent vers la rive
		float fo = bas + (texture(bruit, c / 6.0 + t * .012).y - .5) * .55;
		float l1 = step(fo, .16), l2 = step(abs(fo - .34 - .16 * sin(t * .9 + texture(bruit, c / 40.0).x * 20.0)), .055);
		float cr = step(1.66 - w_meteo.z * .14, w0) * smoothstep(1.5, 5.0, bas);
		float ec = clamp(l1 * .85 + l2 * .75 + cr * .8, 0.0, 1.0) * step(.18, h2(floor(wp.xz / cs * 2.0)) + l1 * .4) * step(sw.y, .3) * smoothstep(.9, 1.3, length(fond)); // pas d'ecume sur l'objet tenu en main
		col = mix(col, vec3(.93, .97, 1.0) * lum * 1.02, ec * (1.0 - smoothstep(90.0, 300.0, dist)));
		ALBEDO = col; ALPHA = 1.0;
	}
}
