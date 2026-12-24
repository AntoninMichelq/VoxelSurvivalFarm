extends RefCounted
## Ecran de chargement Sobre : le paysage du menu tres assombri, une ligne, une jauge, un conseil. Dessine par chargement.gd.
const So := preload("res://scripts/ui/sobre.gd")
const Aide := preload("res://scripts/ui/sobre_aide.gd")
const FOND := preload("res://ui_assets/fond_menu.jpg")
const CONSEILS := [
	"Avance accroupi ({accroupir}) dans les hautes herbes : les dinosaures te voient de bien moins loin.",
	"Quand une bête gratte le sol, elle va charger. Écarte-toi au dernier moment, un arbre fera le reste.",
	"Pris dans une gueule ? Frappe et saute sans t'arrêter : elle finira par te lâcher.",
	"Une gueule grande ouverte annonce une prise. Un pas de côté suffit.",
	"Tu saignes ? Mange quelque chose, la plaie se referme.",
	"Tu brûles ? Saute à l'eau.",
	"Pose un feu de camp avant la première nuit, et garde de la viande à griller.",
	"Une torche éclaire, mais elle se voit de très loin.",
	"Dors dans un lit : la nuit passe, et tu y réapparais si tu meurs.",
	"Les constructions prennent leurs matériaux dans ton sac et dans les coffres à moins de 15 m.",
	"Le marteau ({marteau}) répare, déplace, peint et améliore tes murs, jusqu'au fer.",
	"Un piège à mâchoires devant la porte retient un raptor le temps de le finir à la lance.",
	"La cloche d'alarme sonne avant que tu ne voies le danger.",
	"Ton sac reste là où tu meurs. La carte ({carte}) montre où.",
	"Arrose tes champs chaque jour, ou laisse un arroseur le faire.",
	"Un point de compétence attend souvent dans l'arbre ({competences}).",
	"Garde des flèches dans la baliste : elle tire toute seule.",
	"Toutes les bêtes s'apprivoisent. Le bestiaire ({journal}) dit comment les approcher et ce qu'elles aiment.",
	"Une flèche soporifique n'endort pas d'un coup : plus la bête est grande, plus il en faut.",
	"Ne laisse pas une bête endormie se réveiller à moitié apprivoisée : elle t'attaquera.",
	"Un compagnon à terre se relève avec un bandage ou un repas. Tu as trois minutes.",
	"Garde un sifflet dans ton sac : tes compagnons t'obéissent même de loin.",
	"Une mangeoire bien remplie nourrit tes compagnons pendant ton absence.",
	"Une même graine donne toujours le même monde. Partage la tienne avec un ami."]
static func dessine(c: Control, p: float, n: int) -> void:
	var ci := c.get_canvas_item()
	var z := c.size
	var t := FOND.get_size()
	var k := maxf(z.x / t.x, z.y / t.y)
	c.draw_texture_rect(FOND, Rect2((z - t * k) * .5, t * k), false)
	c.draw_rect(Rect2(Vector2.ZERO, z), Color(.067, .075, .07, .88))
	var e := minf(z.x / 1600, z.y / 900)
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * e)
	var bas := z.y / e
	var w := minf(z.x / e - 192, 640.0)
	So.ecrit(ci, Vector2(96, bas - 216), "Le monde prend forme", 34, So.ENCRE, 0, 600)
	So.jauge(ci, Rect2(96, bas - 158, w, 5), p)
	var l := ""
	var y := bas - 130
	for m in Aide.touches(CONSEILS[n % CONSEILS.size()]).split(" "):
		if So.larg(l + " " + m, 20) > w:
			So.ecrit(ci, Vector2(96, y), l, 20, So.DOUX)
			y += 28
			l = m
		else:
			l = (l + " " + m).strip_edges()
	So.ecrit(ci, Vector2(96, y), l, 20, So.DOUX)
	c.draw_set_transform(Vector2.ZERO)
