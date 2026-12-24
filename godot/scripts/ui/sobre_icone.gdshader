shader_type canvas_item;
// Icone d'un ecran sobre : grisee (competence verrouillee) ou en silhouette (espece jamais prise).
uniform bool silhouette = false;
uniform vec4 teinte : source_color = vec4(0.949, 0.941, 0.918, 0.15);
void fragment(){
	vec4 t = texture(TEXTURE, UV);
	COLOR = silhouette ? vec4(teinte.rgb, t.a * teinte.a) : vec4(vec3(dot(t.rgb, vec3(0.2126, 0.7152, 0.0722))), t.a * 0.4);
}
