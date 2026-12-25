shader_type spatial;
// Vegetation et rochers en MultiMesh : meme codage que voxel.gdshader (COLOR, UV.y code), teinte par INSTANCE_CUSTOM, vent, neige, contre-jour.
render_mode specular_disabled, cull_back;
uniform float vent = 0.0; uniform float brillance = 2.4;
global uniform vec4 w_centre; global uniform vec4 w_meteo; global uniform vec4 w_soleil;
varying flat vec4 inst; varying float haut; varying float feuille; varying float loin;
#include "res://shaders/toon.gdshaderinc"
void vertex(){
	inst = INSTANCE_CUSTOM; vec3 w = MODEL_MATRIX[3].xyz; haut = normalize(mat3(MODEL_MATRIX) * NORMAL).y; loin = length(w - w_centre.xyz);
	feuille = UV.y > .25 && UV.y < .75 ? 1.0 : 0.0;
	if (vent > 0.0) {
		float t = TIME, f = .5 + w_meteo.z * 1.8, a = max(VERTEX.y, 0.0) * vent * f;
		VERTEX.x += (sin(t * 1.1 + w.x * .05 + w.z * .03) * .8 + sin(t * 1.9 + w.x * .35 + VERTEX.y * .5) * .5) * a;
		VERTEX.z += cos(t * 1.3 + w.z * .31 + VERTEX.y * .45) * a * .7;
		VERTEX += vec3(sin(t * 3.1 + VERTEX.y * 3.0 + VERTEX.z * 2.0), cos(t * 2.7 + VERTEX.x * 3.0), sin(t * 2.9 + VERTEX.x * 2.0)) * feuille * .022 * f;
	}
}
void fragment(){
	vec3 c = COLOR.rgb * (.94 + .12 * fract(inst.r * 17.0));
	if (feuille > .5) c *= inst.rgb;
	if (w_meteo.y > .02 && UV.y < .75) c = mix(c, vec3(.88, .93, 1.0), smoothstep(1.0 - w_meteo.y * .95, 1.06 - w_meteo.y * .95, haut * .9)); // neige posee sur les dessus
	ALBEDO = c * (1.0 - w_meteo.x * .22); ROUGHNESS = 1.0; EMISSION = UV.y > .75 ? c * brillance : vec3(0.0);
}
