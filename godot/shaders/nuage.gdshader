shader_type spatial;
// Nuages rebondis : deux tons nets par la normale et la hauteur, bords fondus au loin, defilement infini.
render_mode unshaded, shadows_disabled, fog_disabled;
uniform vec3 clair : source_color = vec3(1.0); uniform vec3 ombre : source_color = vec3(.6, .7, .85); uniform vec3 horizon : source_color = vec3(.7, .8, .9);
uniform vec2 centre; uniform float couvert = 0.0;
varying vec3 n; varying float d; varying float ao;
void vertex(){
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; vec2 e = w.xz - centre; vec2 r = mod(e + 900.0, 1800.0) - 900.0;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; p.xz += r - e; p.y -= dot(r, r) * .00006; d = length(r);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); ao = COLOR.r;
}
void fragment(){
	float l = smoothstep(-.12, .02, normalize(n).y) * .75 + .25 * smoothstep(.55, .65, normalize(n).y);
	vec3 c = mix(ombre, clair, l) * mix(.82, 1.0, ao);
	ALBEDO = mix(c, horizon, clamp(smoothstep(250.0, 860.0, d), 0.0, 1.0));
	if (d > 860.0) discard;
}
