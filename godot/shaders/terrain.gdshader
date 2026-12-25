shader_type spatial;
// Sol voxel : gabarit 40x40 cellules etire par la texture de hauteur. Aucune geometrie sur le processeur.
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
uniform sampler2D haut : filter_nearest, repeat_disable; // RG32F : hauteur, profondeur creusee (marge de 2 cellules)
uniform sampler2D bio : filter_nearest, repeat_disable;  // treillis 8 m : biome A, biome B, poids, riviere
uniform sampler2D pal : filter_nearest, repeat_disable;  // palettes lineaires
uniform sampler2D bruit : filter_linear, repeat_enable;  // 4 bruits raccordables
uniform float cs = .2;        // taille de cellule
uniform vec2 org = vec2(0.0); // origine mondiale de la tuile
uniform float bn = 3.0;       // cote de la texture bio
uniform vec2 fondu = vec2(1e6, 2e6); // debut et fin de fusion vers le niveau superieur
uniform bool fin = false;     // aretes et sous-voxels (tuiles proches)
global uniform vec4 w_centre; // position d'observation, w = echelle de temps
global uniform vec4 w_soleil; // direction de l'astre, w = jour 0..1
global uniform vec4 w_meteo;  // pluie, neige au sol, vent, qualite
varying flat ivec4 v_id;      // cellule monde xz, biome, type de face (0 dessus, 1 x, 2 z)
varying flat vec4 v_p;        // sommet du bloc, pente, profondeur creusee, bas de la face
varying float v_ao;
varying vec3 wp; varying flat vec3 v_n;
uint hu(ivec3 p){ uvec3 q = uvec3(p); uint n = q.x * 374761393u + q.y * 668265263u + q.z * 1274126177u; n = (n ^ (n >> 13u)) * 1274126177u; n = (n ^ (n >> 15u)) * 2246822519u; return n ^ (n >> 16u); }
float h1(ivec3 p){ return float(hu(p) & 0xffffu) / 65536.0; }
float raw(ivec2 c){ return texelFetch(haut, c + 2, 0).r; }
float q(float h, float s){ return floor(h / s + .5) * s; }
float H(ivec2 c){
	vec2 hc = texelFetch(haut, c + 2, 0).rg; float h = hc.r, f = hc.g != 0.0 ? h : q(h, .2); // un sol creuse ou aplani garde sa hauteur exacte
	vec2 w = org + (vec2(c) + .5) * cs;
	float m = clamp((max(abs(w.x - w_centre.x), abs(w.y - w_centre.z)) - fondu.x) / (fondu.y - fondu.x), 0.0, 1.0);
	if (m <= 0.0) return f;
	ivec2 b = ((c + 2) >> 1 << 1) - 2;
	float g = q((raw(b) + raw(b + ivec2(1,0)) + raw(b + ivec2(0,1)) + raw(b + ivec2(1,1))) * .25, .2);
	return mix(f, g, m);
}
void vertex(){
	ivec2 c = ivec2(UV + .5); int k = int(UV2.x + .5); bool bas = UV2.y > .5;
	float y0 = H(c), y = y0, haut_ = y0, b_ = y0; ivec2 own = c; v_n = vec3(0.0, 1.0, 0.0); v_ao = 1.0;
	if (k == 0) {
		ivec2 s = ivec2(int(VERTEX.x + .5) > c.x ? 1 : -1, int(VERTEX.z + .5) > c.y ? 1 : -1);
		float e = y0 + min(cs, .2) * .4;
		float a1 = step(e, H(c + ivec2(s.x, 0))), a2 = step(e, H(c + ivec2(0, s.y))), a3 = step(e, H(c + s));
		v_ao = 1.0 - (a1 + a2 > 1.5 ? 3.0 : a1 + a2 + a3) * .17;
	} else {
		ivec2 d = k == 1 ? ivec2(1, 0) : ivec2(0, 1);
		if (k >= 3) d = k == 3 ? ivec2(-1, 0) : (k == 4 ? ivec2(1, 0) : (k == 5 ? ivec2(0, -1) : ivec2(0, 1)));
		float y1 = H(c + d);
		if (k >= 3) { b_ = min(y0, y1) - cs * 5.0; y = bas ? b_ : y0; v_n = vec3(float(d.x), 0.0, float(d.y)); }
		else {
			y = bas ? y1 : y0; haut_ = max(y0, y1); b_ = min(y0, y1);
			if (y1 > y0) { own = c + d; d = -d; }
			v_n = vec3(float(d.x), 0.0, float(d.y));
			v_ao = (bas == (y1 <= y0)) ? .72 : 1.0;
		}
	}
	VERTEX = vec3(VERTEX.x * cs, y, VERTEX.z * cs);
	wp = VERTEX + vec3(org.x, 0.0, org.y);
	NORMAL = v_n; TANGENT = vec3(v_n.y, v_n.z, v_n.x); BINORMAL = cross(NORMAL, TANGENT);
	ivec2 g = ivec2(floor(org / cs + .5)) + own;
	vec2 gr = vec2(raw(own + ivec2(1,0)) - raw(own - ivec2(1,0)), raw(own + ivec2(0,1)) - raw(own - ivec2(0,1))) / (2.0 * cs);
	// creux et cretes : adoucit les vallees, eclaire les aretes
	float mo = raw(clamp(own + ivec2(5,0), ivec2(-2), ivec2(41))) + raw(clamp(own - ivec2(5,0), ivec2(-2), ivec2(41))) + raw(clamp(own + ivec2(0,5), ivec2(-2), ivec2(41))) + raw(clamp(own - ivec2(0,5), ivec2(-2), ivec2(41)));
	v_ao *= clamp(1.0 + (raw(own) * 4.0 - mo) / (4.0 * 5.0 * cs) * .55, .62, 1.12);
	// biome : tirage pondere d'un noeud du treillis, ce qui fond les bordures voxel par voxel
	vec2 lp = ((vec2(own) + .5) * cs) / 8.0; ivec3 hs = ivec3(g, 7);
	vec2 wl = (vec2(g) + .5) * cs; vec4 nl = textureLod(bruit, wl / 19.0, 0.0), nm = textureLod(bruit, wl / 47.0 + .5, 0.0);
	lp += (nl.xy - .5) * 2.2 + (nm.yz - .5) * 1.6 + (vec2(h1(hs), h1(hs + ivec3(0,0,1))) - .5) * .34;
	ivec2 ln = clamp(ivec2(floor(lp + .5)), ivec2(0), ivec2(int(bn) - 1));
	vec4 bi = texelFetch(bio, ln, 0);
	v_id = ivec4(g, int((clamp((nm.x - .5) * 2.4 + (nl.z - .5) * 1.2 + .5 + (h1(hs + ivec3(0,0,2)) - .5) * .16, .01, .99) < bi.z ? bi.y : bi.x) + .5), k);
	v_p = vec4(haut_, length(gr), texelFetch(haut, own + 2, 0).g, b_);
}
vec3 P(int i){ return texelFetch(pal, ivec2(i, v_id.z), 0).rgb; }
void fragment(){
	int k = v_id.w; bool top = k == 0;
	vec3 n = v_n;
	ivec3 vc = ivec3(floor((wp - n * cs * .5) / cs + .001)); // voxel
	if (top) vc = ivec3(v_id.x, int(floor(v_p.x / cs + .01)) - 1, v_id.y);
	vec3 vw = (vec3(vc) + .5) * cs;
	float r = h1(vc), r2 = h1(vc + 31);
	vec4 na = texture(bruit, vw.xz / 46.0), nb = texture(bruit, vw.xz / 13.0 + .37);
	vec4 p10 = texelFetch(pal, ivec2(10, v_id.z), 0), p11 = texelFetch(pal, ivec2(11, v_id.z), 0);
	float pente = v_p.y, prof = (top ? 0.0 : max(v_p.x - vw.y - cs * .5, 0.0)) + max(v_p.z, 0.0);
	float rough = .95; vec3 em = vec3(0.0);
	// couche vegetale : trois teintes en nappes + semis
	float t1 = na.x * .65 + nb.y * .35 + (r - .5) * .22, t2 = na.z * .6 + nb.w * .4 + (r2 - .5) * .25;
	vec3 c = mix(P(0), P(1), smoothstep(.42, .60, t1));
	c = mix(c, P(2), smoothstep(.57, .66, t2) * .85);
	// roche en strates horizontales
	float st = vw.y + (na.y - .5) * 5.0 * (1.0 - p11.z * .75) + (nb.x - .5) * .6;
	float bd = fract(st * mix(.23, .31, p11.z)), b2 = fract(st * .83 + .3);
	vec3 roc = mix(P(4), P(5), smoothstep(.30, .36, bd) * (1.0 - smoothstep(.62, .68, bd)));
	roc *= 1.04 + .24 * step(.5, b2) + (nb.z - .5) * .5;
	roc *= .92 + .16 * step(.86, r2);
	vec3 ter = P(3) * (.86 + .3 * nb.z) * (r2 > .93 ? 1.35 : 1.0);
	float seuil = p11.y + (nb.w - .5) * .7 + (r - .5) * .25;
	float couche = max(.14 + .14 * r, cs * 1.02);
	float sol_ = .9 + na.w * 1.3;
	bool herbe = false;
	if (prof > couche || v_p.z > .012) c = prof > sol_ && v_p.z < 90.0 ? roc : ter; else herbe = true;
	if (pente > seuil && v_p.z < .5) { c = roc; herbe = false; }
	else if (pente > seuil * .72 && r > .45) { c = ter; herbe = false; }
	// accents : petales, fissures lumineuses, plaques
	if (p10.y > .5 && top && herbe) {
		vec3 ac = P(9); float on = 0.0;
		if (p10.y < 1.5) on = step(1.0 - p10.z * smoothstep(.35, .62, nb.y) * .55, r2);
		else if (p10.y < 2.5) { float f = abs(texture(bruit, vw.xz / 31.0).x - .5) + abs(nb.x - .5) * .35; on = 1.0 - smoothstep(.012, .02 + .055 * p10.z, f + r * .012); }
		else on = smoothstep(.62 - p10.z * .28, .66 - p10.z * .28, nb.w * .6 + na.x * .4);
		c = mix(c, ac, on); em += ac * on * p10.w * (.75 + .25 * sin(TIME * 1.3 + na.x * 40.0));
	} else if (p10.y > 1.5 && p10.y < 2.5 && p10.w > 1.0 && !top) { float f = abs(texture(bruit, (vw.xz + vw.y * .7) / 31.0).x - .5); float on = (1.0 - smoothstep(.01, .03, f)) * .8; c = mix(c, P(9), on); em += P(9) * on * p10.w * .6; }
	// plage, fond, neige
	float bord = .75 + na.y * 1.5 + (r - .5) * .3;
	if (p11.x < .06) bord *= .5;
	if (vw.y < bord && pente < seuil * 1.15) {
		vec3 sb = mix(P(6), P(6) * .88, step(.55, fract(nb.x * 3.0)));
		sb = mix(sb, P(7) * (.8 + .4 * nb.y), smoothstep(-.4, -3.2, vw.y + (r - .5) * .8));
		c = prof > 1.6 ? mix(ter, roc, .5) : sb; em *= .0; herbe = false; if (r2 > .985) c *= .72;
	}
	float ng = p10.x + (na.x - .5) * 12.0 + (r - .5) * 2.0;
	float nei = max(step(ng, vw.y), step(1.0 - w_meteo.y * 1.1, r * .6 + nb.y * .5));
	if (nei > .5 && vw.y > .4 && pente < 1.5 + (r - .5) && prof < .5 && v_p.z < .5) { c = mix(P(8), P(8) * vec3(.80, .87, .97), smoothstep(.45, .65, nb.y)); em *= .2; rough = .8; }
	// micro variation : voxel puis sous-voxels et aretes en vue proche
	c *= .88 + .24 * r;
	float d = length(wp - w_centre.xyz);
	if (fin && d < 26.0) {
		float f = 1.0 - smoothstep(12.0, 26.0, d);
		vec3 u = fract((wp - n * cs * .5) / cs + .0005);
		vec2 e = top ? u.xz : (abs(n.x) > .5 ? u.zy : u.xy); vec2 m = min(e, 1.0 - e);
		c *= 1.0 - .20 * f * (1.0 - smoothstep(.0, .09, min(m.x, m.y)));
		ivec3 sv = ivec3(floor((wp - n * cs * .25) / (cs * .5) + .001));
		c *= 1.0 + (h1(sv) - .5) * .07 * f;
	}
	float ao = v_ao;
	if (top) ao *= mix(1.0, .55, smoothstep(1.4, 3.5, pente)); // les corniches d'une falaise restent discretes
	if (!top) ao *= mix(.80, 1.0, smoothstep(0.0, cs * 3.0, wp.y - v_p.w));
	c *= mix(.62, 1.0, ao);
	// humidite et caustiques
	float mou = smoothstep(.35, .0, wp.y) * mix(.30, .08, smoothstep(0.0, -1.2, wp.y)) + w_meteo.x * .28 * (top ? 1.0 : .5);
	c *= 1.0 - mou; rough -= mou * 1.1;
	if (wp.y < 0.0 && n.y > .5) {
		float n1 = texture(bruit, vw.xz / 9.0 + TIME * vec2(.021, .013)).x, n2 = texture(bruit, vw.xz / 7.3 - TIME * vec2(.017, .022)).y; float ca = 1.0 - smoothstep(.0, .055, abs(n1 - n2));
		em += c * vec3(.7, 1.0, .95) * ca * .75 * w_soleil.w * exp(wp.y * .10) * smoothstep(0.0, -.5, wp.y);
	}
	ALBEDO = c; ROUGHNESS = clamp(rough, .3, 1.0); SPECULAR = .25; EMISSION = em; AO = ao; AO_LIGHT_AFFECT = .25;
}
