shader_type canvas_item;
// Jeu tres flou et assombri derriere un ecran de l'habillage sobre.
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 teinte : source_color = vec4(0.067, 0.075, 0.07, 1.0);
uniform float force = 0.86;
void fragment(){
	vec3 c = vec3(0.0);
	float s = 0.0;
	vec2 k = vec2(0.030, 0.030 * SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x);
	for (int i = 0; i < 16; i++) {
		float r = sqrt((float(i) + 0.5) / 16.0);
		float a = float(i) * 2.39996;
		float w = 1.0 - r * 0.6;
		c += textureLod(ecran, clamp(SCREEN_UV + vec2(cos(a), sin(a)) * r * k, vec2(0.002), vec2(0.998)), 4.0).rgb * w;
		s += w;
	}
	COLOR = vec4(mix(c / s, teinte.rgb, force), 1.0);
}
