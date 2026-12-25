shader_type spatial;
// Nuages rebondis : trois tons nets tournes vers l'astre, bords fondus au loin, defilement infini.
render_mode unshaded, shadows_disabled, fog_disabled;
uniform vec3 clair : source_color = vec3(1.0); uniform vec3 ombre : source_color = vec3(.6, .7, .85); uniform vec3 horizon : source_color = vec3(.7, .8, .9);
uniform vec2 centre; uniform float couvert = 0.0;
global uniform vec4 w_soleil;
varying vec3 n; varying float d; varying float ao;
void vertex(){
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec2 e = w.xz - centre; vec2 r = mod(e + 900.0, 1800.0) - 900.0;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; p.xz += r - e; p.y -= dot(r, r) * .00006; d = length(r);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); ao = COLOR.r;
}
void fragment(){
	float h = dot(normalize(n), normalize(vec3(w_soleil.x * .8, .9, w_soleil.z * .8))), l = .12 + .58 * smoothstep(-.10, .0, h) + .30 * smoothstep(.42, .50, h);
	vec3 c = mix(ombre, clair, l) * mix(.82, 1.0, ao);
	ALBEDO = mix(c, horizon, clamp(smoothstep(250.0, 860.0, d), 0.0, 1.0));
	if (d > 860.0) discard;
}
