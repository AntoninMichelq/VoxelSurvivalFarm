// Lumiere de dessin anime : ombre franche, plein jour, touche claire. A inclure apres les varyings ; le shader hote ne definit pas light().
float palier(float l){ return .56 * smoothstep(.06, .13, l) + .26 * smoothstep(.40, .50, l) + .16 * smoothstep(.80, .87, l); }
void light(){
	float l = dot(NORMAL, LIGHT);
	float a = LIGHT_IS_DIRECTIONAL ? smoothstep(.25, .75, ATTENUATION) : ATTENUATION; // bord d'ombre net
	DIFFUSE_LIGHT += palier(l) * a * LIGHT_COLOR / PI;
}
