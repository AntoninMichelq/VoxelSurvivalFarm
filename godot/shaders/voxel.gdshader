shader_type spatial;
// Rendu commun de dessin anime : COLOR = teinte + ombre douce des creux, UV.y = code (0 normal, .5 teintable, 1 lumineux)
render_mode specular_disabled;
uniform float vent = 0.0;       // amplitude du balancement (vegetation)
uniform float flash = 0.0;      // degats : 0..1
uniform float brillance = 2.2;
instance uniform vec4 teinte : source_color = vec4(1.0);
instance uniform vec4 peinture = vec4(0.0); // constructions peintes : couleur lineaire, a = force
instance uniform float clarte = 0.1;       // luminance moyenne du modele
varying vec4 inst;
#include "res://shaders/toon.gdshaderinc"
void vertex(){
	inst = INSTANCE_CUSTOM;
	if (vent > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(0.0,0.0,0.0,1.0)).xyz;
		float a = max(VERTEX.y, 0.0) * vent;
		VERTEX.x += sin(TIME * 1.7 + w.x * .35 + VERTEX.y * .6) * a;
		VERTEX.z += cos(TIME * 1.3 + w.z * .31 + VERTEX.y * .5) * a * .7;
	}
}
void fragment(){
	vec3 c = COLOR.rgb;
	float code = UV.y;
	if (code > .25 && code < .75) c *= (inst.a > 0.0 ? inst.rgb : teinte.rgb) * 1.0;
	if (peinture.a > 0.0 && code < .75) c = mix(c, peinture.rgb * clamp(dot(c, vec3(.3, .59, .11)) / clarte, .35, 1.8), peinture.a);
	ALBEDO = mix(c, vec3(1.0,.25,.2), flash * .7);
	ROUGHNESS = 1.0;
	float rim = smoothstep(.62, .72, 1.0 - max(dot(NORMAL, VIEW), 0.0)); ALBEDO *= 1.0 + .22 * rim; // lisere clair
	EMISSION = (code > .75 ? c * brillance : vec3(0.0)) + vec3(.8,.1,.05) * flash * .4;
}
