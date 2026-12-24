shader_type sky;
// Ciel voxel : degrade, soleil et lune en pixels, etoiles, aurores, voile de nuages haut.
uniform vec3 soleil = vec3(0.0, 1.0, 0.0); uniform vec3 lune = vec3(0.0, -1.0, 0.0);
uniform vec3 zenith : source_color; uniform vec3 horizon : source_color; uniform vec3 lueur : source_color; // lueur du couchant
uniform vec3 teinte_soleil : source_color = vec3(1.0, .93, .78);
uniform float etoiles = 0.0; uniform float aurore = 0.0; uniform float voile = .35; uniform float eclair = 0.0; uniform float brume = 0.0; uniform float nuit = 0.0; uniform float phase = .5;
uniform sampler2D bruit : filter_linear, repeat_enable;
float h(vec3 p){ p = fract(p * vec3(.1031,.1030,.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
vec2 plan(vec3 d, vec3 a){ vec3 u = normalize(cross(a, vec3(.13, .02, 1.0))), v = cross(u, a); float k = dot(d, a); return k > .5 ? vec2(dot(d, u), dot(d, v)) / k : vec2(9.0); }
void sky(){
	vec3 d = normalize(EYEDIR); float y = max(d.y, 0.0);
	vec3 c = mix(zenith, horizon, pow(1.0 - y, 5.0));
	float az = max(dot(normalize(d.xz + 1e-5), normalize(soleil.xz + 1e-5)), 0.0);
	c += lueur * pow(1.0 - y, 7.0) * (.22 + .78 * az * az * az);
	c += lueur * .35 * pow(max(dot(d, soleil), 0.0), 10.0);
	// etoiles sur une grille cubique qui tourne avec la voute
	if (etoiles > .01 && d.y > -.05) {
		vec3 a = abs(d); vec3 r = d; float t = TIME * .002; r.xy = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * r.xy; a = abs(r);
		float m = max(a.x, max(a.y, a.z)); vec3 f = r / m; vec3 g = floor(f * 150.0); vec3 fr = abs(fract(f * 150.0) - .5);
		if (a.x == m) { g.x = r.x > 0.0 ? 900.0 : -900.0; fr.x = 0.0; } else if (a.y == m) { g.y = r.y > 0.0 ? 700.0 : -700.0; fr.y = 0.0; } else { g.z = r.z > 0.0 ? 500.0 : -500.0; fr.z = 0.0; }
		float s = h(g), dens = .9935 - .012 * texture(bruit, r.xz * .6 + r.y * .3).x * 1.0;
		if (s > dens) { float b = h(g + 9.0); float tw = .7 + .3 * sin(TIME * (1.0 + b * 3.0) + b * 60.0); float sz = mix(.16, .46, b * b); if (max(fr.x, max(fr.y, fr.z)) < sz) c += mix(vec3(.65, .78, 1.0), vec3(1.0, .86, .66), h(g + 3.0)) * (.35 + 1.5 * b * b) * tw * etoiles * smoothstep(-.02, .22, d.y); }
		vec2 vl = floor(d.xz / (d.y + .55) * 90.0) / 90.0; float bl = 1.0 - smoothstep(.0, .34, abs(vl.x * .8 + vl.y * .6 + (texture(bruit, vl * .4).x - .5) * .35)); // voie lactee
		c += mix(vec3(.16, .20, .42), vec3(.36, .22, .40), texture(bruit, vl * .8).z) * bl * smoothstep(.35, .75, texture(bruit, vl * 1.3).y * .6 + texture(bruit, vl * 3.0).w * .4) * etoiles * smoothstep(.0, .3, d.y) * .8;
	}
	// aurores : rideaux empiles
	if (aurore > .01 && d.y > .03) {
		vec3 au = vec3(0.0);
		for (int i = 0; i < 14; i++) {
			float k = float(i) / 13.0; vec2 p = d.xz / (d.y + .12) * (1.0 + k * .55); p = floor(p * 42.0) / 42.0;
			float n = texture(bruit, p * .075 + vec2(TIME * .0022, TIME * .0009)).x + (texture(bruit, p * .21 - TIME * .003).y - .5) * .25;
			float bnd = 1.0 - smoothstep(.0, .045, abs(n - .5));
			au += mix(vec3(.02, 1.0, .42), vec3(.60, .08, 1.0), k * k + .1) * bnd * pow(1.0 - k, 1.4);
		}
		c += au * .24 * aurore * smoothstep(.03, .3, d.y);
	}
	// soleil carre et halo
	vec2 q = plan(d, soleil); float px = .0125; vec2 qi = (floor(q / px) + .5) * px;
	float dis = smoothstep(-.12, .02, soleil.y) * (1.0 - brume);
	if (length(qi) < .062) c = mix(c, teinte_soleil * (length(qi) < .045 ? 4.5 : 3.2), dis);
	float cs = max(dot(d, soleil), 0.0); c += teinte_soleil * (pow(cs, 420.0) * .8 + pow(cs, 28.0) * .16) * dis;
	// lune voxel : cratere et phase
	q = plan(d, lune); px = .0095; qi = (floor(q / px) + .5) * px; float rl = length(qi);
	if (rl < .068 && lune.y > -.1) {
		float cr = h(vec3(floor(qi / px / 2.0), 4.0)), c2 = h(vec3(floor(qi / px), 8.0));
		vec3 lc = vec3(.86, .90, 1.0) * (cr > .72 ? .62 : (cr > .5 ? .82 : 1.0)) * (.92 + .12 * c2);
		float ph = qi.x + sqrt(max(.0047 - qi.y * qi.y, 0.0)) * cos(phase * PI); lc *= ph > 0.0 ? 1.0 : .06;
		c = mix(c, lc * 1.6, smoothstep(-.1, .05, lune.y) * (.25 + .75 * nuit) * (1.0 - brume));
	}
	c += vec3(.45, .55, .9) * (pow(max(dot(d, lune), 0.0), 90.0) * .22 + pow(max(dot(d, lune), 0.0), 9.0) * .035) * nuit * (1.0 - brume);
	// voile haut en dalles
	if (d.y > .02 && voile > .02) {
		vec2 p = d.xz / (d.y + .08); p = floor(p * 26.0) / 26.0 ; vec2 m = vec2(TIME * .0011, 0.0);
		float n = texture(bruit, p * .055 + m).x * .62 + texture(bruit, p * .19 + m * 2.0).y * .38;
		float k = smoothstep(.62 - voile * .3, .74 - voile * .22, n) * smoothstep(.02, .28, d.y) * .75;
		vec3 cc = mix(horizon * 1.12 + .03, vec3(dot(horizon, vec3(.34))) * 1.25, .4) + lueur * .45 * (.3 + .7 * az);
		c = mix(c, cc, k);
	}
	if (d.y < 0.0) c = mix(c, horizon * .55, smoothstep(0.0, -.25, d.y));
	c = mix(c, horizon, brume * .92);
	c += vec3(.55, .62, .9) * eclair * (.3 + texture(bruit, d.xz * .3).x);
	COLOR = c;
}
