shader_type spatial;
// Trait noir de dessin anime : sur les pixels d'un objet dont le voisin est nettement plus loin. L'herbe (pochoir 1) n'en recoit pas.
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 1;
uniform sampler2D prof : hint_depth_texture, repeat_disable, filter_nearest;
uniform float epais = 1.5; uniform vec3 encre : source_color = vec3(.09, .06, .08);
uniform float brume = 0.0; uniform float courbe = 1.75; // fin et courbe du brouillard : le trait s'y perd avec le reste
void vertex(){ POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
float z(vec2 uv, mat4 ip){ float p = texture(prof, uv).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	p = p * 2.0 - 1.0;
#endif
	vec4 v = ip * vec4(uv * 2.0 - 1.0, p, 1.0); return -v.z / v.w; }
void fragment(){
	float c = z(SCREEN_UV, INV_PROJECTION_MATRIX); if (c > 160.0) discard;
	vec2 e = epais * max(VIEWPORT_SIZE.y / 1080.0, .75) * mix(1.0, .6, smoothstep(12.0, 90.0, c)) / VIEWPORT_SIZE;
	float a = z(SCREEN_UV + vec2(e.x, 0.0), INV_PROJECTION_MATRIX), b = z(SCREEN_UV - vec2(e.x, 0.0), INV_PROJECTION_MATRIX), f = z(SCREEN_UV + vec2(0.0, e.y), INV_PROJECTION_MATRIX), g = z(SCREEN_UV - vec2(0.0, e.y), INV_PROJECTION_MATRIX);
	float s = max(a + b, f + g) - 2.0 * c; // courbure : une pente reguliere ne trace rien
	float seuil = .035 + c * .035;
	ALBEDO = encre; ALPHA = smoothstep(seuil, seuil * 1.8, s) * .85 * (1.0 - smoothstep(70.0, 160.0, c)) * (brume > 0.0 ? 1.0 - pow(clamp(c / brume, 0.0, 1.0), courbe) : 1.0);
}
