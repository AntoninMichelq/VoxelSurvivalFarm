shader_type spatial;
// Vegetation et rochers en MultiMesh : meme codage que voxel.gdshader (COLOR, UV.x taille, UV.y code), teinte par INSTANCE_CUSTOM, vent, neige, contre-jour.
render_mode diffuse_burley, specular_disabled, cull_back;
uniform float vent = 0.0; uniform float brillance = 2.4;
global uniform vec4 w_centre; global uniform vec4 w_meteo; global uniform vec4 w_soleil;
varying vec3 lp; varying flat vec3 ln; varying flat vec4 inst; varying flat float haut; varying float feuille; varying float loin;
float h(vec3 p){ p = fract(p * vec3(.1031,.1030,.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
void vertex(){
	lp = VERTEX; ln = NORMAL; inst = INSTANCE_CUSTOM; vec3 w = MODEL_MATRIX[3].xyz; haut = normalize(mat3(MODEL_MATRIX) * NORMAL).y; loin = length(w - w_centre.xyz);
	feuille = UV.y > .25 && UV.y < .75 ? 1.0 : 0.0;
	if (vent > 0.0) {
		float t = TIME, f = .5 + w_meteo.z * 1.8, a = max(VERTEX.y, 0.0) * vent * f;
		VERTEX.x += (sin(t * 1.1 + w.x * .05 + w.z * .03) * .8 + sin(t * 1.9 + w.x * .35 + VERTEX.y * .5) * .5) * a;
		VERTEX.z += cos(t * 1.3 + w.z * .31 + VERTEX.y * .45) * a * .7;
		VERTEX += vec3(sin(t * 3.1 + VERTEX.y * 3.0 + VERTEX.z * 2.0), cos(t * 2.7 + VERTEX.x * 3.0), sin(t * 2.9 + VERTEX.x * 2.0)) * feuille * .022 * f;
	}
}
void fragment(){
	float vs = max(UV.x, .001); vec3 cell = floor((lp - ln * vs * .5) / vs + .001);
	float r = h(cell + 71.0 + floor(inst.r * 50.0)); vec3 c = COLOR.rgb * (.87 + .26 * r);
	if (feuille > .5) c *= inst.rgb;
	if (loin < 24.0) { // aretes fines en vue proche
		vec3 u = fract((lp - ln * vs * .5) / vs + .0005); vec2 e = abs(ln.y) > .5 ? u.xz : (abs(ln.x) > .5 ? u.zy : u.xy); vec2 m = min(e, 1.0 - e);
		c *= 1.0 - .13 * (1.0 - smoothstep(.0, .10, min(m.x, m.y))) * (1.0 - smoothstep(10.0, 24.0, loin));
	}
	if (haut > .5 && w_meteo.y > .02 && UV.y < .75) c = mix(c, vec3(.86, .91, .98), step(1.0 - w_meteo.y * .95, r));
	ALBEDO = c * (1.0 - w_meteo.x * .22); ROUGHNESS = .95; EMISSION = UV.y > .75 ? c * brillance : vec3(0.0); BACKLIGHT = feuille * c * .45;
}
