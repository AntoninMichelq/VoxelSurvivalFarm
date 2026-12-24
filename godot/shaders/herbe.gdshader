shader_type spatial;
// Touffes d'herbe voxel : meme teinte que le sol sous elles. INSTANCE_CUSTOM = biome, alea, hauteur, type (0 herbe, 1 sec)
render_mode diffuse_burley, specular_disabled, cull_back;
uniform sampler2D pal : filter_nearest, repeat_disable; uniform sampler2D bruit : filter_linear, repeat_enable;
uniform float portee = 40.0;
global uniform vec4 w_centre; global uniform vec4 w_meteo;
varying vec3 col;
void vertex(){
	vec3 w = MODEL_MATRIX[3].xyz; ivec2 id = ivec2(0, int(INSTANCE_CUSTOM.x + .5)); float al = INSTANCE_CUSTOM.y;
	float d = length(w.xz - w_centre.xz); float k = 1.0 - smoothstep(portee * (.55 + .4 * al), portee * (.62 + .38 * al), d);
	float haut = VERTEX.y; VERTEX.y *= INSTANCE_CUSTOM.z * k; if (k <= 0.0) VERTEX = vec3(0.0);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float raf = texture(bruit, p.xz / 60.0 - TIME * vec2(.05, .03) * (1.0 + w_meteo.z)).x;
	float a = haut * haut * (.25 + 1.4 * w_meteo.z + .5) * INSTANCE_CUSTOM.z;
	vec2 dep = vec2(1.0, .6) * ((raf - .45) * .9 + sin(TIME * 2.3 + w.x * .9 + w.z * .7) * .09) * a;
	vec2 e = p.xz - w_centre.xz; float r = length(e); // l'herbe s'ecarte sous les pas
	if (r < .95 && abs(p.y - w_centre.w) < 1.4) dep += normalize(e + 1e-4) * (.95 - r) * .75 * min(haut * 2.5, 1.0);
	p.xz += dep; p.y -= dot(dep, dep) * .5;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	vec2 vx = (floor(w.xz / .125) + .5) * .125; vec4 na = texture(bruit, vx / 46.0), nb = texture(bruit, vx / 13.0 + .37);
	vec3 c = mix(texelFetch(pal, id, 0).rgb, texelFetch(pal, id + ivec2(1, 0), 0).rgb, smoothstep(.42, .60, na.x * .65 + nb.y * .35));
	c = mix(c, texelFetch(pal, id + ivec2(2, 0), 0).rgb, smoothstep(.57, .66, na.z * .6 + nb.w * .4) * .85);
	vec4 p10 = texelFetch(pal, id + ivec2(10, 0), 0);
	c *= mix(.62, 1.2, smoothstep(0.0, .42, haut)) * (.86 + .28 * COLOR.r) * (.92 + .16 * al);
	if (w_meteo.y > .1) c = mix(c, vec3(.86, .91, .97), w_meteo.y * step(.2, haut) * .8);
	col = c; NORMAL = normalize(mix(NORMAL, (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz, .72));
}
void fragment(){ ALBEDO = col; ROUGHNESS = 1.0; AO = 1.0; }
void light(){ float l = clamp(dot(NORMAL, LIGHT) * .75 + .25, 0.0, 1.0); float tr = pow(max(dot(-VIEW, LIGHT), 0.0), 4.0) * .35; DIFFUSE_LIGHT += (l + tr) * ATTENUATION * LIGHT_COLOR / PI; }
