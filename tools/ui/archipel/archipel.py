#!/usr/bin/env python3
"""Images de l'habillage Archipel (design « 1 bis »).
usage : archipel.py <maquettes ui-designs> <chrome> <sortie ui_assets/archipel>
Prend les icones voxel et les symboles SVG des maquettes, calcule les iles avec vx.cpp et dessine le logo en voxels."""
import sys, os, re, json, subprocess, tempfile
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
MAQ, CHROME, OUT = sys.argv[1:4]
ICI = os.path.dirname(os.path.abspath(__file__)); JEU = os.path.join(ICI, '../../../godot')
os.makedirs(OUT + '/gris', exist_ok=True)
BRUN = (0x35, 0x19, 0x0a)
def ouvre(p): return Image.open(p).convert('RGBA')
def contour(im, ech, ep=1.5, bas=2.0, marge=4):
    """im deja a l'echelle ech (px par unite) ; ajoute le lisere brun du HUD et une marge de `marge` unites."""
    m = round(marge * ech); C = Image.new('RGBA', (im.width + 2 * m, im.height + 2 * m)); C.paste(im, (m, m))
    a = np.asarray(C)[..., 3].astype(int); r = np.zeros_like(a)
    e = round(ep * ech); b = round(bas * ech)
    for dx, dy in [(x, 0) for x in range(-e, e + 1)] + [(x, y) for y in range(1, b + 1) for x in (-e, -e // 2, 0, e // 2, e)]:
        r = np.maximum(r, np.roll(np.roll(a, dx, 1), dy, 0))
    o = np.zeros((*a.shape, 4), np.uint8); o[..., :3] = BRUN; o[..., 3] = r
    return Image.alpha_composite(Image.fromarray(o), C)
def sauve(im, n): im.save(f'{OUT}/{n}.png', optimize=True)
E = 3 # pixels par unite d'interface
# --- jauges : objet plein et le meme eteint
for n, f in {'vie': 'coeur', 'faim': 'viande', 'soif': 'eau', 'chaleur': 'feu'}.items():
    im = ouvre(f'{MAQ}/img/{f}.png').resize((64 * E, 64 * E), Image.LANCZOS)
    sauve(contour(im, E), 'jauge_' + n)
    a = np.asarray(im).astype(float).copy(); g = a[..., :3].mean(2, keepdims=True)
    a[..., :3] = (g + (a[..., :3] - g) * .4) * .25; a[..., 3] *= .75
    noir = np.zeros_like(np.asarray(im)); noir[..., :3] = BRUN; noir[..., 3] = np.asarray(im)[..., 3] # le lisere passe aussi derriere l'objet
    sauve(contour(Image.alpha_composite(Image.fromarray(noir), Image.fromarray(a.astype(np.uint8))), E), 'vide_' + n)
# --- cases, soleil, tetes
D = MAQ + '/1bis-godot/'
def net(im, w, h): return im.resize((w, h), Image.BOX if w < im.width else Image.LANCZOS)
for n, f in {'case': 'case', 'case_sel': 'case-selectionnee'}.items(): sauve(contour(net(ouvre(D + f + '.png'), 52 * 4, 166), 4, marge=3), n)
s = ouvre(D + 'soleil.png'); sauve(contour(net(s, 28 * 4, 28 * 4), 4, marge=3), 'soleil')
a = np.asarray(net(s, 112, 112)).astype(float).copy(); l = a[..., :3].max(2, keepdims=True) / 255; a[..., :3] = l * np.array([0xc3, 0xd2, 0xf4]); sauve(contour(Image.fromarray(a.astype(np.uint8)), 4, marge=3), 'lune')
sauve(contour(net(ouvre(D + 'tete-joueur-1.png'), 34 * 4, 166), 4, marge=3), 'tete_0'); sauve(contour(net(ouvre(D + 'tete-joueur-2.png'), 40 * 4, 172), 4, marge=3), 'tete_1')
sauve(net(ouvre(D + 'tete-joueur-1.png'), 144, 176), 'ami_0'); sauve(net(ouvre(D + 'tete-joueur-2.png'), 152, 163), 'ami_1')
# --- symboles SVG des maquettes
html = {k: open(f'{MAQ}/sources/01-{k}.dc.html').read() for k in ['inventaire', 'arbre', 'menu']}
def symbole(k, i):
    m = re.search(rf'<symbol id="{i}" viewBox="0 0 (\d+) (\d+)">(.*?)</symbol>', html[k], re.S); return int(m[1]), int(m[2]), m[3]
def rend(lot): # [(nom, largeur, hauteur, contenu, echelle)]
    with tempfile.TemporaryDirectory() as t:
        for n, w, h, c, e in lot:
            open(t + '/p.html', 'w').write(f'<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="{w*e}" height="{h*e}" viewBox="0 0 {w} {h}" shape-rendering="crispEdges" style="display:block">{c}</svg>')
            subprocess.run([CHROME, '--headless', '--no-sandbox', '--disable-gpu', '--disable-background-networking', '--disable-component-update', '--hide-scrollbars', '--default-background-color=00000000', f'--window-size={max(w*e,500)},{h*e+200}', f'--screenshot={t}/p.png', 'file://' + t + '/p.html'], check=True, stderr=subprocess.DEVNULL, timeout=60)
            ouvre(t + '/p.png').crop((0, 0, w * e, h * e)).save(f'{OUT}/{n}.png', optimize=True)
lot = [(n, *symbole('inventaire', i), 3) for n, i in {'ile': 'ile', 'ile_sel': 'sel', 'ile_grande': 'grand'}.items()] + [('ile_menu', *symbole('menu', 'ile'), 3)] + [(n, *symbole('arbre', n), 2) for n in ['n1', 'n2']]
svgs = re.search(r'<h1 aria-label.*?</h1>', html['menu'], re.S)[0]
t = ''.join(f'<g transform="translate({float(x)} {float(y)})">{c}</g>' for x, y, c in re.findall(r'<svg[^>]*?left:([\d.]+)px;top:([\d.]+)px[^>]*>(.*?)</svg>', svgs, re.S))
if t: lot.append(('croc', 960, 400, t, 1))
rend(lot)
for n in ['n1', 'n2']: os.replace(f'{OUT}/{n}.png', f'{OUT}/nuage_{n[1]}.png')
# --- iles de l'arbre
with tempfile.TemporaryDirectory() as t:
    subprocess.run(['g++', '-O2', '-fopenmp', '-w', '-o', t + '/vx', ICI + '/vx.cpp'], check=True); subprocess.run([t + '/vx'], cwd=t, check=True)
    for f in sorted(os.listdir(t)):
        if f.endswith('.rgba'): Image.frombytes('RGBA', (480, 640) if f == 'moyeu.rgba' else (312, 220), open(f'{t}/{f}', 'rb').read()).save(f'{OUT}/ile_{f[:-5]}.png', optimize=True)
# --- objets gris des competences verrouillees
for i in sorted(set(re.findall(r'"[scfbd]_\w+": "(\w+)"', open(JEU + '/scripts/ui/arbre_archipel.gd').read()))) if os.path.exists(JEU + '/scripts/ui/arbre_archipel.gd') else []:
    p = f'{JEU}/icons/{i}.png'; p = p if os.path.exists(p) else f'{OUT}/jauge_vie.png'
    a = np.asarray(ouvre(p)).astype(float).copy(); l = a[..., :3] @ np.array([.3, .59, .11]) / 255; l = np.clip(.42 + l * .62, 0, 1)[..., None]
    a[..., :3] = l * np.array([205, 214, 230]); Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(f'{OUT}/gris/{i}.png', optimize=True)
# --- logo : lettres Jersey 25 agrandies en voxels, epaisseur vers le haut a droite
def lettres(t):
    from fontTools.ttLib import TTFont
    p = tempfile.gettempdir() + '/jersey25.ttf'; f = TTFont(JEU + '/fonts/archipel_titre.woff2'); f.flavor = None; f.save(p)
    F = ImageFont.truetype(p, 25); out = []; x = 0
    for c in t:
        b = F.getbbox(c); im = Image.new('L', (40, 40)); ImageDraw.Draw(im).text((4, 4), c, 255, F); a = np.asarray(im) > 127
        ys, xs = np.where(a); a = a[:, xs.min():xs.max() + 1]; out.append(a)
    h = [np.where(a.any(1))[0] for a in out]; y0 = min(k.min() for k in h); y1 = max(k.max() for k in h)
    r = []
    for a in out:
        a = np.kron(a[y0:y1 + 1], np.ones((2, 2), bool)); a = np.pad(a, ((0, 0), (2, 2))); r.append(a | np.roll(a, 1, 1) | np.roll(a, -1, 1)) # plus gras
    return r
PAL = {'rouge': [(0xff, 0x5b, 0x45), (0xe8, 0x43, 0x2f), (0xff, 0x9d, 0x8c), (0x8f, 0x24, 0x19)], 'jaune': [(0xff, 0xd6, 0x3a), (0xf2, 0xc3, 0x23), (0xff, 0xf0, 0x9a), (0xc1, 0x8a, 0x10)],
       'herbe': [(0x7c, 0xc9, 0x30), (0x5f, 0xa9, 0x26), (0xb4, 0xf0, 0x60), (0x43, 0x7d, 0x1c)], 'terre': [(0xa5, 0x67, 0x3a), (0x8a, 0x52, 0x2b), (0xc9, 0x8a, 0x47), (0x54, 0x30, 0x1a)]}
def mot(t, pal, c=5): # c pixels par voxel, extrusion de 8 unites
    G = lettres(t); H = G[0].shape[0]; W = sum(g.shape[1] + 1 for g in G); K = 2; e = 8 * K; c *= K
    im = np.zeros((H * c + e + 70 * K, W * c + e + 20, 4), np.uint8); oy = e + 34 * K; rng = np.random.default_rng(len(t) * 7 + 3); X = 4 * K; pousses = []
    for g in G:
        h, w = g.shape
        def coul(y, x, face):
            if pal != 'herbe': return PAL[pal][face]
            lim = h * .47 + [0, 2, 1, 3, 1, 4, 2, 0, 3, 1][(x + X // c) % 10]; return PAL['herbe' if y < lim else 'terre'][face]
        for k in range(e, 0, -1): # du fond vers l'avant
            for y, x in zip(*np.where(g)):
                haut = y == 0 or not g[y - 1, x]; dr = x == w - 1 or not g[y, x + 1]
                if haut: im[oy + y * c - k, X + x * c + k:X + x * c + c + k] = (*coul(y, x, 2), 255)
                if dr: im[oy + y * c - k:oy + y * c + c - k, X + x * c + c + k - 1] = (*coul(y, x, 3), 255)
        for y, x in zip(*np.where(g)):
            r = rng.random(); col = coul(y, x, 0)
            if r < .07: col = coul(y, x, 1)
            elif pal == "herbe" and r > .975 and y > h * .62: col = (0x8f, 0x88, 0x80)
            im[oy + y * c:oy + y * c + c, X + x * c:X + x * c + c] = (*col, 255)
        # une feve sur le bord haut
        if pal == 'herbe':
            xs = np.where(g[0])[0]; pousses.append(X + int((xs[len(xs) // 2 - (len(xs) > 14) * 4]) * c))
        X += (w + 1) * c
    I = Image.fromarray(im); d = ImageDraw.Draw(I)
    for x in pousses:
        y = oy - e - 28 * K + 6 * K
        for a, b, w, h, q in [(14, 10, 6, 24, '#3f7f1b'), (0, 6, 14, 7, '#8edb3a'), (20, 0, 14, 7, '#8edb3a'), (7, 13, 7, 7, '#5fa926'), (20, 7, 7, 7, '#5fa926')]: d.rectangle([x + a * K, y + b * K, x + (a + w) * K - 1, y + (b + h) * K - 1], q)
    return I.crop(I.getbbox())
def cerne(im): return contour(im, 2, 3, 5, marge=6)
L1 = [mot('VOXEL', 'rouge'), mot('SURVIVAL', 'jaune', 3)]; L2 = mot('FARM', 'herbe', 6)
w = max(L1[0].width + 30 + L1[1].width, L2.width) + 20; ha = L1[0].height; I = Image.new('RGBA', (w, ha + 30 + L2.height))
I.alpha_composite(L1[0], (0, 0)); I.alpha_composite(L1[1], (L1[0].width + 30, ha - L1[1].height)); I.alpha_composite(L2, (0, ha + 24)); sauve(cerne(I), 'logo_voxel_survival_farm')
if t: sauve(cerne(ouvre(OUT + '/croc.png').resize((1920, 800), Image.NEAREST).crop((0, 0, 1920, 800))), 'logo_croc_semence'); os.remove(OUT + '/croc.png')
