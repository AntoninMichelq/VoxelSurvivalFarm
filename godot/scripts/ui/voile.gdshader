shader_type canvas_item;
// Assombrit et floute le jeu derriere un panneau, avec un vignettage teinte par l'habillage.
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 teinte : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float force = 0.55;
void fragment(){
	vec3 c = textureLod(ecran, SCREEN_UV, 2.2).rgb;
	float v = smoothstep(0.2, 0.85, distance(UV, vec2(0.5)));
	COLOR = vec4(mix(c, teinte.rgb, clamp(force + v * 0.3, 0.0, 1.0)), 1.0);
}
