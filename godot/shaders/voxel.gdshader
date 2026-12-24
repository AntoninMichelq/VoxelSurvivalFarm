shader_type spatial;
// Rendu commun : COLOR = teinte + occlusion cuite, UV.x = taille du voxel, UV.y = code (0 normal, .5 teintable, 1 lumineux)
render_mode diffuse_burley, specular_schlick_ggx;
uniform float vent = 0.0;       // amplitude du balancement (vegetation)
uniform float flash = 0.0;      // degats : 0..1
uniform float brillance = 2.2;
instance uniform vec4 teinte : source_color = vec4(1.0);
instance uniform vec4 peinture = vec4(0.0); // constructions peintes : couleur lineaire, a = force
instance uniform float clarte = 0.1;       // luminance moyenne du modele
varying vec3 lp; varying vec3 ln; varying vec4 inst;
float h(vec3 p){ p = fract(p * vec3(.1031,.1030,.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
void vertex(){
	lp = VERTEX; ln = NORMAL; inst = INSTANCE_CUSTOM;
	if (vent > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(0.0,0.0,0.0,1.0)).xyz;
		float a = max(VERTEX.y, 0.0) * vent;
		VERTEX.x += sin(TIME * 1.7 + w.x * .35 + VERTEX.y * .6) * a;
		VERTEX.z += cos(TIME * 1.3 + w.z * .31 + VERTEX.y * .5) * a * .7;
	}
}
void fragment(){
	vec3 c = COLOR.rgb;
	float vs = max(UV.x, .001);
	vec3 cell = floor((lp - ln * vs * .5) / vs + .001);
	c *= .90 + .20 * h(cell + 71.0);
	float code = UV.y;
	if (code > .25 && code < .75) c *= (inst.a > 0.0 ? inst.rgb : teinte.rgb) * 1.0;
	if (peinture.a > 0.0 && code < .75) c = mix(c, peinture.rgb * clamp(dot(c, vec3(.3, .59, .11)) / clarte, .35, 1.8), peinture.a);
	ALBEDO = mix(c, vec3(1.0,.25,.2), flash * .7);
	ROUGHNESS = .92; SPECULAR = .25;
	EMISSION = (code > .75 ? c * brillance : vec3(0.0)) + vec3(.8,.1,.05) * flash * .4;
}
