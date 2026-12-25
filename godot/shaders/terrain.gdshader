shader_type spatial;
// Sol lisse de dessin anime : nappe de 40x40 carreaux posee sur la texture de hauteur, couleurs en grandes taches nettes. Aucune geometrie sur le processeur.
render_mode specular_disabled, cull_back;
uniform sampler2D haut : filter_nearest, repeat_disable; // RG32F : hauteur, profondeur creusee (marge de 2 cellules)
uniform sampler2D bio : filter_nearest, repeat_disable;  // treillis 8 m : biome A, biome B, poids, riviere
uniform sampler2D pal : filter_nearest, repeat_disable;  // palettes lineaires
uniform sampler2D bruit : filter_linear, repeat_enable;  // 4 bruits raccordables
uniform float cs = .2;        // taille de cellule
uniform vec2 org = vec2(0.0); // origine mondiale de la tuile
uniform float bn = 3.0;       // cote de la texture bio
uniform vec2 fondu = vec2(1e6, 2e6); // debut et fin de fusion vers le niveau superieur
global uniform vec4 w_centre; // position d'observation, w = echelle de temps
global uniform vec4 w_soleil; // direction de l'astre, w = jour 0..1
global uniform vec4 w_meteo;  // pluie, neige au sol, vent, qualite
varying vec3 wp; varying float v_ao;
#include "res://shaders/toon.gdshaderinc"
float raw(ivec2 c){ return texelFetch(haut, clamp(c, ivec2(-2), ivec2(41)) + 2, 0).r; }
// hauteur d'un coin : moyenne des quatre cellules qui le touchent
float coin(ivec2 c){ return (raw(c) + raw(c - ivec2(1,0)) + raw(c - ivec2(0,1)) + raw(c - 1)) * .25; }
float coin2(ivec2 c){ float s = 0.0; for (int j = -2; j < 2; j++) for (int i = -2; i < 2; i++) s += raw(c + ivec2(i, j)); return s / 16.0; } // meme coin, vu par le niveau superieur
float H(ivec2 c){
	vec2 w = org + vec2(c) * cs;
	float m = clamp((max(abs(w.x - w_centre.x), abs(w.y - w_centre.z)) - fondu.x) / (fondu.y - fondu.x), 0.0, 1.0), f = coin(c);
	if (m <= 0.0) return f;
	ivec2 o = c & ivec2(1), a = c - o, b = c + o;
	return mix(f, (coin2(a) + coin2(ivec2(b.x, a.y)) + coin2(ivec2(a.x, b.y)) + coin2(b)) * .25, m);
}
void vertex(){
	ivec2 c = ivec2(VERTEX.xz + .5); float y = H(c);
	vec2 g = vec2(raw(c + ivec2(1,0)) + raw(c + ivec2(1,-1)) + raw(c) + raw(c - ivec2(0,1)) - raw(c - ivec2(1,0)) - raw(c - 1) - raw(c - ivec2(2,0)) - raw(c - ivec2(2,1)),
		raw(c + ivec2(0,1)) + raw(c + ivec2(-1,1)) + raw(c) + raw(c - ivec2(1,0)) - raw(c - ivec2(0,1)) - raw(c - 1) - raw(c - ivec2(0,2)) - raw(c - ivec2(1,2))) / (8.0 * cs);
	NORMAL = normalize(vec3(-g.x, 1.0, -g.y));
	float mo = raw(c + ivec2(5,0)) + raw(c - ivec2(5,0)) + raw(c + ivec2(0,5)) + raw(c - ivec2(0,5)); // creux et cretes
	v_ao = clamp(1.0 + (y * 4.0 - mo) / (20.0 * cs) * .55, .66, 1.10);
	VERTEX = vec3(VERTEX.x * cs, y - VERTEX.y * cs * 5.0, VERTEX.z * cs); // VERTEX.y = 1 : bas de la jupe
	wp = VERTEX + vec3(org.x, 0.0, org.y);
}
float creuse(vec2 p){ p = p / cs - .5; ivec2 i = ivec2(floor(p)); vec2 f = fract(p);
	return mix(mix(texelFetch(haut, i + 2, 0).g, texelFetch(haut, i + ivec2(3,2), 0).g, f.x), mix(texelFetch(haut, i + ivec2(2,3), 0).g, texelFetch(haut, i + 3, 0).g, f.x), f.y); }
vec3 P(int b, int i){ return texelFetch(pal, ivec2(i, b), 0).rgb; }
float bd_(float s, float x, float l){ return smoothstep(s - l, s + l, x); } // bord net, adouci au loin
void fragment(){
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float pente = sqrt(max(1.0 - nw.y * nw.y, 0.0)) / max(nw.y, .05);
	float d = length(wp - w_centre.xyz), l = .012 + min(d * .0009, .10);
	vec4 na = texture(bruit, wp.xz / 46.0), nb = texture(bruit, wp.xz / 13.0 + .37), nl = texture(bruit, wp.xz / 19.0), nm = texture(bruit, wp.xz / 47.0 + .5), nc = texture(bruit, wp.xz / 5.3 + .11);
	// biome : le noeud le plus proche du treillis, sur un trace ondule
	vec2 lp = (wp.xz - org) / 8.0 + (nl.xy - .5) * 2.2 + (nm.yz - .5) * 1.6;
	vec4 bi = texelFetch(bio, clamp(ivec2(floor(lp + .5)), ivec2(0), ivec2(int(bn) - 1)), 0);
	int b = int((clamp((nm.x - .5) * 1.5 + (nl.z - .5) * .3 + .5, .01, .99) < bi.z ? bi.y : bi.x) + .5);
	vec4 p10 = texelFetch(pal, ivec2(10, b), 0), p11 = texelFetch(pal, ivec2(11, b), 0);
	float cr = creuse(wp.xz - org), rough = 1.0; vec3 em = vec3(0.0);
	// couche vegetale : trois teintes en grandes taches
	vec3 c = mix(P(b, 0), P(b, 1), .15 + .6 * bd_(.51, na.x * .65 + nb.y * .35, l));
	c = mix(c, P(b, 2), bd_(.61, na.z * .6 + nb.w * .4, l) * .45);
	// roche en strates larges, terre a mi-pente
	float st = wp.y + (na.y - .5) * 5.0 * (1.0 - p11.z * .75) + (nb.x - .5) * .9;
	float bd = fract(st * mix(.23, .31, p11.z)), bl = l + .02;
	vec3 roc = mix(P(b, 4), P(b, 5), bd_(.33, bd, bl) * (1.0 - bd_(.65, bd, bl))); roc *= 1.0 + .16 * bd_(.5, fract(st * .83 + .3), bl);
	vec3 ter = P(b, 3) * (1.0 + .16 * bd_(.55, nc.z, l));
	float seuil = p11.y + (nb.w - .5) * .7, herbe = 1.0, k;
	k = bd_(seuil * .72, pente + (nc.x - .5) * .3, .03); c = mix(c, ter, k); herbe *= 1.0 - k;
	k = bd_(seuil, pente, .04); c = mix(c, roc, k); herbe *= 1.0 - k;
	if (cr > .012) { k = smoothstep(.012, .05, cr); c = mix(c, cr > .9 + na.w * 1.3 && cr < 90.0 ? roc : ter, k); herbe *= 1.0 - k; }
	// accents : petales, fissures lumineuses, plaques
	if (p10.y > .5) {
		vec3 ac = P(b, 9); float on;
		if (p10.y < 1.5) { vec2 q = wp.xz / .55, i = floor(q); vec4 a = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i, vec2(269.5, 183.3)), dot(i, vec2(419.2, 371.9)), dot(i, vec2(73.7, 157.3)))) * 43758.5453);
			on = step(1.0 - p10.z * smoothstep(.35, .62, nb.y) * .8, a.x) * (1.0 - bd_(.16 + .1 * a.w, length(fract(q) - .3 - .4 * a.yz), .02 + l)) * (1.0 - smoothstep(35.0, 70.0, d)); } // pastilles rondes
		else if (p10.y < 2.5) { float f = abs(texture(bruit, wp.xz / 31.0).x - .5) + abs(nb.x - .5) * .35; on = 1.0 - smoothstep(.010 + .03 * p10.z, .016 + .04 * p10.z + l * .3, f); }
		else on = bd_(.64 - p10.z * .28, nb.w * .6 + na.x * .4, l);
		on *= herbe; c = mix(c, ac, on); em += ac * on * p10.w * (.75 + .25 * sin(TIME * 1.3 + na.x * 40.0));
	}
	// plage, fond, neige
	float bord = (.75 + na.y * 1.5) * (p11.x < .06 ? .5 : 1.0);
	k = (1.0 - bd_(bord, wp.y, .03 + l)) * (1.0 - bd_(seuil * 1.15, pente, .05));
	vec3 sb = mix(P(b, 6), P(b, 6) * .92, bd_(.55, nb.x, l)); sb = mix(sb, P(b, 7) * (.85 + .3 * bd_(.5, nb.y, l)), smoothstep(-.4, -3.2, wp.y));
	c = mix(c, cr > 1.6 ? mix(ter, roc, .5) : sb, k); em *= 1.0 - k;
	float ng = p10.x + (na.x - .5) * 12.0;
	k = max(bd_(ng, wp.y, .25), bd_(1.0 - w_meteo.y * 1.1, nb.y * .5 + nc.w * .6, .03)) * step(.4, wp.y) * (1.0 - bd_(1.5, pente, .08)) * (1.0 - step(.5, cr));
	c = mix(c, mix(P(b, 8), P(b, 8) * vec3(.84, .91, 1.0), bd_(.55, nb.y, l)), k); em *= 1.0 - .8 * k;
	c *= mix(.62, 1.0, v_ao);
	float mou = smoothstep(.35, .0, wp.y) * mix(.30, .08, smoothstep(0.0, -1.2, wp.y)) + w_meteo.x * .28; c *= 1.0 - mou;
	if (wp.y < 0.0 && nw.y > .5) { // caustiques
		float n1 = texture(bruit, wp.xz / 9.0 + TIME * vec2(.021, .013)).x, n2 = texture(bruit, wp.xz / 7.3 - TIME * vec2(.017, .022)).y; float ca = 1.0 - smoothstep(.02, .035, abs(n1 - n2));
		em += c * vec3(.7, 1.0, .95) * ca * .6 * w_soleil.w * exp(wp.y * .10) * smoothstep(0.0, -.5, wp.y);
	}
	float g = dot(c, vec3(.3, .59, .11)); ALBEDO = max(mix(vec3(g), c, 1.04), 0.0) * 1.06; ROUGHNESS = rough; EMISSION = em;
}
