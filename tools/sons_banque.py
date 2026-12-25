#!/usr/bin/env python3
"""Fabrique les sons du jeu a partir d'enregistrements de la bibliotheque Soundza (liste : LICENCES/SOUNDZA-LICENSE.txt).
Les prises brutes restent hors du depot : un dossier BRUT/<identifiant>/son.wav par prise.
usage : sons_banque.py BRUT [motif...]        ex. sons_banque.py /tmp/brut cri_ pas_
        sons_banque.py --controle             mesure les fichiers du jeu (niveau, crete, attaque, raccord)
        sons_banque.py --note MANIFESTE       ecrit la note de licence ({id: {titre, fichier, page}} en json)
Une prise est nommee par la fin de son identifiant. Rien n'est tire au hasard : meme entree, meme sortie."""
import sys, os, re, json, glob, subprocess
import numpy as np
from scipy import signal
from scipy.io import wavfile
from scipy.ndimage import minimum_filter1d, uniform_filter1d
SR = 44100
ICI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ICI, '..', 'godot', 'sounds'); LIC = os.path.join(ICI, '..', 'LICENCES', 'SOUNDZA-LICENSE.txt')
BRUT = ''; SONS = {}; _lu = {}; VUS = set()

# ---------------------------------------------------------------- lecture et outils
def lit(ref, mono=True):
    if (ref, mono) in _lu: return _lu[ref, mono]
    l = [d for d in os.listdir(BRUT) if d.endswith(ref)]
    if len(l) != 1: raise SystemExit('prise introuvable ou ambigue : ' + ref)
    VUS.add(l[0]); x = ffmpeg(os.path.join(BRUT, l[0], 'son.wav'), 1 if mono else 2)
    if len(x) < SR * 90: _lu[ref, mono] = x
    return x
def ffmpeg(p, canaux):
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-ac', str(canaux), '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True).stdout
    x = np.frombuffer(b, np.float32).astype(np.float64); return x if canaux == 1 else x.reshape(-1, 2)
def filt(x, lo=None, hi=None, ordre=2):
    if lo: x = signal.sosfiltfilt(signal.butter(ordre, lo, 'high', fs=SR, output='sos'), x, axis=0)
    if hi: x = signal.sosfiltfilt(signal.butter(ordre, min(hi, 20000), 'low', fs=SR, output='sos'), x, axis=0)
    return x
def cloche(x, f, db, q=.9):
    """egaliseur parametrique (creuse ou souleve autour de f)"""
    a = 10 ** (db / 40); w = 2 * np.pi * f / SR; k = np.sin(w) / (2 * q); c = np.cos(w)
    b = np.array([1 + k * a, -2 * c, 1 - k * a]); d = np.array([1 + k / a, -2 * c, 1 - k / a]); return signal.lfilter(b / d[0], d / d[0], x, axis=0)
def vite(x, v):
    """vitesse et hauteur ensemble, comme une bande"""
    if abs(v - 1) < 1e-3: return x
    n = int(len(x) / v); t = np.arange(n) * v
    if v > 1: x = filt(x, None, SR * .45 / v)
    if x.ndim == 1: return np.interp(t, np.arange(len(x)), x)
    return np.stack([np.interp(t, np.arange(len(x)), x[:, c]) for c in range(x.shape[1])], 1)
def fondu(x, a, b):
    x = x.copy(); a = min(int(a * SR), len(x) // 2); b = min(int(b * SR), len(x) // 2); s = (slice(None),) + (None,) * (x.ndim - 1)
    if a: x[:a] *= (np.sin(np.linspace(0, np.pi / 2, a)) ** 2)[s]
    if b: x[-b:] *= (np.cos(np.linspace(0, np.pi / 2, b)) ** 2)[s]
    return x
def env(x, w=.02):
    m = x if x.ndim == 1 else x.mean(1); return np.sqrt(np.maximum(uniform_filter1d(m ** 2, max(1, int(w * SR))), 0) + 1e-14)
_K = signal.butter(1, 150, 'high', fs=SR, output='sos')
def niveau(x, w=.1):
    """plus fort passage de 100 ms, en dB, graves allegees comme l'oreille"""
    m = signal.sosfilt(_K, x if x.ndim == 1 else x.mean(1)); n = int(w * SR); m = np.pad(m, (0, max(0, n - len(m))))
    c = np.cumsum(np.r_[0, m ** 2]); return 10 * np.log10((c[n:] - c[:-n]).max() / n + 1e-14)
def moyen(x): m = signal.sosfilt(_K, x if x.ndim == 1 else x.mean(1)); return 10 * np.log10((m ** 2).mean() + 1e-14)
def limite(x, plafond=-1.0):
    """limiteur doux a anticipation : aucune crete ne depasse le plafond"""
    p = 10 ** (plafond / 20); a = np.abs(x) if x.ndim == 1 else np.abs(x).max(1)
    if a.max() <= p: return x
    g = np.minimum(1, p / np.maximum(a, 1e-9)); n = int(.004 * SR)
    g = uniform_filter1d(minimum_filter1d(g, 2 * n + 1), n)
    y = x * (g if x.ndim == 1 else g[:, None]); return np.clip(y, -p, p)
def cale(x, db, serre=7.0):
    """met au niveau voulu ; au dela de `serre` dB de cretes rabotees on renonce au niveau"""
    g = db - niveau(x); c = 20 * np.log10(np.abs(x).max() + 1e-9) + g + 1.0
    return limite(x * 10 ** ((g - max(0, c - serre)) / 20))
def boucle(x, d, croise=3.0):
    """boucle sans couture : la fin se fond dans le debut a puissance egale"""
    n = int(d * SR); c = int(croise * SR); x = x[:n + c]
    if len(x) < n + c: n = len(x) - c
    y = x[:n].copy(); t = np.linspace(0, np.pi / 2, c); s = (slice(None),) + (None,) * (x.ndim - 1)
    y[:c] = x[:c] * np.sin(t)[s] + x[n:n + c] * np.cos(t)[s]; return y

# ---------------------------------------------------------------- decoupe
def bouts(ref, *l, a=.004, b=.06):
    """passages choisis [(debut, fin[, vitesse])]"""
    r = []
    for q in l: x = lit(ref); x = x[int(q[0] * SR):int(q[1] * SR)]; r.append(vite(fondu(x, a, b), q[2] if len(q) > 2 else 1))
    return r
def frappes(ref, n, duree=.35, ecart=.25, avant=.012, de=0.0, jusque=1e9, queue=.08):
    """n chocs isoles (pas, coups) : ceux dont le niveau est le plus proche de la mediane haute"""
    x = lit(ref); x = x[int(de * SR):int(min(jusque * SR, len(x)))]; e = env(filt(x, 90), .015)[::44]
    pic, _ = signal.find_peaks(e, distance=max(1, int(ecart * 1000)), prominence=e.max() * .06)
    v = e[pic]; cible = np.percentile(v, 72); pic = pic[np.argsort(np.abs(np.log(v / cible)))]; r = []
    for p in pic:
        if len(r) == n: break
        i = p
        while i > max(0, p - 160) and e[i] > e[p] * .09: i -= 1 # remonte jusqu'au silence d'avant
        j = p; m = e[p:p + int(duree * 1000)]
        if len(m) > 60: # s'arrete avant le choc suivant
            s = np.where(m[60:] > .8 * m[0])[0]; j = p + (len(m) if not len(s) else 60 + int(np.argmin(m[60:60 + s[0] + 1])))
        if j - i > 110 or j - i > duree * 500: r.append(fondu(x[max(0, i * 44 - int(avant * SR)):j * 44], .003, queue)) # sinon choc double, inutilisable
    return r
def melange(*l):
    """couches [(son, gain dB, retard s)]"""
    n = max(len(x) + int(t * SR) for x, _, t in l); y = np.zeros(n)
    for x, g, t in l: i = int(t * SR); y[i:i + len(x)] += x * 10 ** (g / 20) / (10 ** (niveau(x) / 20) + 1e-9)
    return y
def silence(x, seuil=-46):
    """retire le silence de tete et de queue"""
    e = env(x, .005); s = np.where(e > e.max() * 10 ** (seuil / 20))[0]; return x[max(0, s[0] - 60):s[-1] + 200]

def son(nom, db, **o):
    """declare un son : la fonction rend la liste des variantes"""
    def f(g): SONS[nom] = (g, db, o); return g
    return f
def S(nom, db, g, **o): SONS[nom] = (g, db, o)
def ecrit(nom, x, long):
    q = os.path.join(OUT, nom)
    for e in ('.wav', '.ogg'):
        if os.path.exists(q + e): os.remove(q + e)
    i = np.round(np.clip(x, -1, 1) * 32767).astype(np.int16)
    if not long: wavfile.write(q + '.wav', SR, i); return
    c = 1 if x.ndim == 1 else 2
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(SR), '-ac', str(c), '-i', '-', '-c:a', 'libvorbis', '-q:a', '5' if c == 1 else '3', '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', q + '.ogg'], input=i.tobytes(), check=True)

# ================================================================ pas et mouvements
S('pas_herbe', -22, lambda: frappes('ianoli5e', 6, .32, .3), lo=110, hi=11000)
S('pas_terre', -21, lambda: frappes('1bal9p7p', 6, .28, .4, de=6), lo=70, hi=9000)
S('pas_feuilles', -23, lambda: frappes('n6s30pqk', 5, .34, .3, de=4), lo=140, hi=11000)
S('pas_bois', -20, lambda: frappes('7mck2ta3', 6, .3, .6, de=12.5), lo=60, hi=9000)
S('pas_plancher', -20, lambda: frappes('zfxwc3qx', 6, .36, .35), lo=55, hi=8000)
S('pas_pierre', -21, lambda: frappes('4udpwscx', 4, .24, .4, de=6.3) + frappes('4udpwscx', 2, .24, .4, jusque=6.3), lo=90, hi=12000)
S('pas_sable', -23, lambda: frappes('td2asqre', 5, .32, .35, jusque=5.1), lo=100, hi=8000)
S('pas_neige', -21, lambda: frappes('yvnqanwk', 6, .42, .45), lo=80, hi=9000)
S('pas_eau', -20, lambda: frappes('yirx70jv', 6, .55, .5, queue=.2), lo=90, hi=11000)
S('pas_armure', -26, lambda: frappes('ooy5z8fl', 5, .28, .5), lo=350, hi=9000)
S('pas_geant', -14, lambda: [melange((x, 0, 0), (vite(y, .72), -11, .02)) for x, y in zip(bouts('3t20t613', (.10, 1.4), (1.42, 2.6), b=.4) + bouts('vba9pa3j', (0, 1.2), b=.4), frappes('9mhqk6ga', 3, .5, .8))], hi=5000, sub=1)
S('galop', -19, lambda: frappes('nwfe9yp9', 5, .3, .22, queue=.1), lo=45, hi=6500)
S('nage', -23, lambda: frappes('h2rn47up', 5, .8, 1.0, avant=.09, de=6, jusque=17, queue=.35), lo=120, hi=9000)
S('esquive', -22, lambda: [melange((x, 0, 0), (y, -5, .03)) for x, y in zip(frappes('97i9q7be', 3, .4, .7, de=4, jusque=7), bouts('uj2vtnzm', (0, .5, 1.15), (0, .5, 1.3), (0, .5, 1.45)))], lo=150)
S('grimpe', -23, lambda: frappes('7mck2ta3', 4, .2, .6, de=2, jusque=12), lo=200, hi=5000)
S('ailes', -17, lambda: [melange((vite(x, v), 0, 0), (vite(y, v * .8), -13, .04)) for (x, y), v in zip([(bouts('89il54vi', (0, .8), b=.3)[0], z) for z in frappes('usjea75z', 3, .3, .12)], (.8, .92, 1.06))], lo=45, hi=7000, sub=1)

# ================================================================ armes et outils
S('balayage', -23, lambda: bouts('fz9ipo5a', (0, .36, 1), (0, .36, .86), (0, .36, 1.14)) + bouts('uj2vtnzm', (0, .5, 1.1)), lo=130, tete=-26)
S('balayage_epee', -21, lambda: bouts('0xbwiqxz', (.48, .84), (1.62, 1.95), (4.22, 4.6), (5.46, 5.86), (9.2, 9.5), a=.02, b=.1), lo=260)
S('balayage_lourd', -20, lambda: bouts('uj2vtnzm', (0, .7, .9), (0, .7, .78), (0, .7, 1.0), a=.02, b=.15), lo=90, hi=7000)
S('balayage_lance', -23, lambda: bouts('pyt14exu', (1.92, 2.16), (2.2, 2.44), (2.44, 2.68), (3.22, 3.46), a=.02), lo=250)
S('coup_bois', -17, lambda: [melange((x, 0, 0), (y, -7, .004)) for x, y in zip(bouts('sic6898l', (0, .36), (.36, .72), (1.08, 1.4)) + bouts('sic6898l', (0, .36, .88)), frappes('s6jjrkeo', 4, .3, .5))], lo=70)
S('coup_pierre', -17, lambda: bouts('1ofan4nz', (0, .4), (1.36, 1.8), (2.67, 3.1), (3.97, 4.4), (5.31, 5.75), b=.15), lo=140)
S('coup_metal', -17, lambda: bouts('qjbthh8e', (.1, .9), (1.1, 1.95), (2.08, 3.0), (3.13, 4.1), b=.3), lo=180, creux=(3500, -4))
S('coup_chair', -15, lambda: [melange((x, 0, 0), (y, g, .003)) for x, y, g in zip(bouts('zzxxee4g', (0, .5), (0, .5, .86), (0, .5, 1.12), (0, .5, .95)), bouts('d226ax98', (0, .5, 1.1), (0, .5, .95), (0, .5, 1.25), (0, .5, 1.4)), (-4, -1, -5, -2))], lo=60)
S('fleche_plantee', -18, lambda: bouts('jb8axjqp', (0, .5), (0, .5, .9), (0, .5, 1.1)) + bouts('f76ejtey', (0, .5, 1)), lo=90)
S('coup_corne', -15, lambda: [melange((x, 0, 0), (y, -2, 0)) for x, y in zip(bouts('d226ax98', (0, .9), (0, .9, .85)), bouts('sic6898l', (0, .36, .7), (1.08, 1.4, .62)))], lo=50, hi=9000)
S('parade', -16, lambda: [melange((x, 0, 0), (y, -6, .01)) for x, y in zip(bouts('sic6898l', (.36, .72, .8), (0, .36, .75), (1.08, 1.4, .8)), bouts('msnps05r', (.36, .75, 1.2), (.7, 1.1, 1.2), (1.1, 1.6, 1.2)))], lo=70, hi=8000)
S('arbre_tombe', -13, lambda: [melange((x, 0, 0), (y, -7, .2), (z, -3, 1.9)) for x, y, z in zip(bouts('yalh3gnn', (0, 4.4), (0, 4.4, .86), b=.8), bouts('b9ukgfob', (.1, 2.3), (17.3, 19.9), b=.3), bouts('3t20t613', (.1, 1.4, .8), (1.42, 2.6, .7), b=.4))], lo=35)
S('creuser', -18, lambda: frappes('9mhqk6ga', 5, .5, .8, avant=.03, queue=.15), lo=60)
S('labourer', -18, lambda: bouts('05aqavyg', *[(t, t + .5) for t in (.3, 1.7, 3.2, 5.0)], a=.03, b=.2), lo=60, hi=9000)
S('planter', -21, lambda: [melange((x, 0, 0), (y, -8, .05)) for x, y in zip(bouts('05aqavyg', (1.0, 1.3, 1.3), (2.5, 2.8, 1.35), (4.2, 4.5, 1.3), a=.03, b=.15), frappes('n6s30pqk', 3, .3, .3, de=20))], lo=90)
S('recolter', -20, lambda: [melange((x, 0, 0), (y, -6, .1)) for x, y in zip(bouts('5sg1zhw9', (1, 1.5), (4.2, 4.7), (8.1, 8.6), (12.3, 12.8), a=.05, b=.25), frappes('b9ukgfob', 4, .2, .25, de=20))], lo=130, hi=12000)
S('bruisse', -19, lambda: bouts('n6s30pqk', (6, 7.1), (17, 18.1), (33, 34.1), (45, 46.1), a=.12, b=.4), lo=150)
S('casser', -15, lambda: bouts('jetm5x1n', (0, 1.1), (0, 1.1, .85), b=.3) + bouts('t4vrav3x', (0, .9), (0, .9, .87), b=.3), lo=60)
S('casser_pierre', -15, lambda: bouts('0jjb6czm', (.9, 2.6), (2.7, 4.2), (1.3, 3, 1.2), b=.5), lo=60)
S('degaine', -24, lambda: bouts('81oxasng', (.02, .7), (.02, .7, .92), b=.25), lo=300, hi=9000)

# ================================================================ arc, pieges, sifflets
S('arc', -18, lambda: bouts('q42jz5ru', (0, .4)) + bouts('t0zhjth7', (0, .48)) + bouts('79lai429', (0, .45)), lo=70)
S('arc_tend', -25, lambda: bouts('8vp576iu', (0, 1.25), (0, 1.25, 1.1), a=.02, b=.2), lo=120)
S('arbalete', -16, lambda: bouts('8e0j3pxu', (0, .55), (0, .55, 1.08), b=.2), lo=60)
S('arbalete_arme', -23, lambda: bouts('eaii4xrh', (0, .5), (0, .5, .92)), lo=120, tete=-26)
S('bola', -23, lambda: bouts('cgmgipzp', (4.55, 4.95), (5.75, 6.15), (7.15, 7.55), a=.09, b=.16), lo=110)
S('bola_prise', -16, lambda: [melange((x, 0, 0), (y, -4, .05)) for x, y in zip(bouts('msnps05r', (.36, 1.3), (.7, 1.7, 1.1), b=.3), bouts('d226ax98', (0, .7), (0, .7, 1.15)))], lo=60)
S('piege', -15, lambda: [melange((x, 0, 0), (y, -4, .01)) for x, y in zip(bouts('c4ijs17y', (14.75, 15.5), (3.7, 4.2), b=.25), bouts('qjbthh8e', (4.2, 4.9, 1.25), (2.08, 2.7, 1.3), b=.3))], lo=120)
S('cloche', -14, lambda: bouts('m2u5ndg7', (0, 2.2, .5), (0, 2.2, .53), b=1.2), lo=120, creux=(4200, -5))
S('sifflet_long', -20, lambda: bouts('t1yizl8a', (0, 2.3, 1.18), (0, 2.3, 1.05), a=.03, b=.6), lo=150, hi=7000)
S('selle', -20, lambda: bouts('msnps05r', (.36, 1.75), (.36, 1.75, .88), b=.3), lo=80)
S('monter', -20, lambda: [melange((x, 0, 0), (y, -8, .35)) for x, y in zip(bouts('msnps05r', (.6, 1.6, 1.1), (.8, 1.75, 1.0), b=.3), bouts('l8m66bkx', (0, .3), (0, .3, .9)))], lo=80)

# ================================================================ eau, repas, corps
S('plouf', -15, lambda: bouts('3aiun1qz', (0, 1.9), (0, 1.9, .86), b=.5) + bouts('twas4ljt', (0, 1.8), b=.5), lo=70)
S('ploc', -22, lambda: bouts('6qol71at', (0, .5, 1.35), (0, .5, 1.6), (0, .5, 1.15), b=.2), lo=200)
S('poisson', -18, lambda: bouts('6qol71at', (0, .9), (0, .9, .85), b=.3), lo=90)
S('moulinet', -24, lambda: bouts('l5o7hv0s', (.3, .78), (1.0, 1.48), (1.8, 2.28), a=.06, b=.12), lo=200, hi=9000)
S('remplir', -20, lambda: bouts('vy6jr9qp', (0, 2), (0, 2, 1.12), b=.3), lo=110)
S('arroser', -22, lambda: [melange((x, 0, 0), (y, -4, 0)) for x, y in zip(bouts('sqr4kx21', (0, 1.4), (0, 1.4, 1.12), a=.05, b=.4), bouts('s5nge7il', (30, 31.2), (44, 45.1), a=.1, b=.5))], lo=350)
S('boire', -21, lambda: bouts('qeo6ynv0', (0, 2.2), (0, 2.2, 1.08), b=.2), lo=90, tete=-26)
S('manger', -20, lambda: bouts('vc4zdwm3', (.4, 1.1)) + bouts('0gzo5vym', (0, .6)) + bouts('4ddv2fay', (0, .5), (0, .5, .88)), lo=130, hi=11000)
S('mache_petit', -24, lambda: frappes('cnep9bmu', 5, .3, .3, queue=.12), lo=200)
S('mache', -20, lambda: bouts('x1l80dld', (.3, .85), (1.3, 1.95), (2.8, 3.35), (3.9, 4.6)), lo=100)
S('mache_geant', -17, lambda: [melange((x, 0, 0), (y, -6, .1)) for x, y in zip(bouts('fj5rsknl', (0, 1.1, .85), (0, 1.1, .72), b=.25), bouts('x1l80dld', (.3, .85, .7), (3.9, 4.6, .7)))] + bouts('x1l80dld', (1.3, 1.95, .62)), lo=50, tete=-26)
S('blesse', -17, lambda: bouts('s6fshzke', (0, .45), (0, .45, .94)) + bouts('gdnm5myb', (0, .26), (0, .26, .93)), lo=110)
S('effort', -25, lambda: bouts('pdbu3kra', (0, .75), (0, .75, 1.06)), lo=130)
S('mort_joueur', -15, lambda: [melange((bouts('d226ax98', (0, 1.6), b=.5)[0], 0, .25), (bouts('ozw9gexc', (0, 1.4), b=.6)[0], -7, .75), (bouts('m2u5ndg7', (0, 2.2, .25), a=.05, b=2)[0], -7, .5))], lo=50, hi=9000)
S('coeur', -18, lambda: bouts('h8wl6iub', (0, .8), b=.2), hi=900)
S('faim', -21, lambda: bouts('uz0nn7ga', (0, 2.7), b=.4) + bouts('7ec90guc', (0, 2.0), b=.3), lo=60)
S('froid', -24, lambda: bouts('mhiddqqa', (.02, 1.5), (2.2, 3.3), (6.8, 7.9), a=.03, b=.2), lo=170)
S('souffle_court', -23, lambda: bouts('ozw9gexc', (0, 1.5, 1.1), (0, 1.5, 1.22), b=.4), lo=170)
S('dormir', -23, lambda: [melange((bouts('97i9q7be', (4.0, 6.6), a=.1, b=.5)[0], 0, 0), (bouts('ozw9gexc', (0, 1.5, .9), a=.05, b=.5)[0], -7, 1.6))], lo=130)

# ================================================================ meubles, ateliers, objets
S('poser', -19, lambda: frappes('s6jjrkeo', 4, .35, .5) + bouts('sic6898l', (0, .36, .9)), lo=60)
S('poser_pierre', -20, lambda: frappes('ek9v03mn', 5, .55, 1.5, queue=.2), lo=60, serre=12)
S('poser_fer', -20, lambda: bouts('qjbthh8e', (.1, .6, .8), (1.1, 1.6, .85), b=.25), lo=120, hi=8000, creux=(3000, -5))
S('ramasser', -25, lambda: [melange((x, 0, 0), (y, -6, .03)) for x, y in zip(bouts('ot7xhggc', (0, .4), (0, .4, 1.15), (0, .4, .9), (0, .4, 1.3)), bouts('t0tj3q7f', (0, .25, .8), (0, .25, .9), (0, .25, .7), (0, .25, 1)))], lo=150, hi=9000)
S('porte', -20, lambda: bouts('224sn9lf', (2.75, 4.2), (11.0, 12.45), a=.05, b=.3) + bouts('9ktyml2n', (0, 1.8), b=.3), lo=80, hi=9000, tete=-26)
S('porte_ferme', -19, lambda: bouts('224sn9lf', (12.55, 13.8), (12.55, 13.8, .92), a=.02, b=.4), lo=60, hi=9000, tete=-26)
S('coffre_ouvre', -21, lambda: bouts('69kndo2d', (0, 1.9), (0, 1.9, .93), b=.5), lo=80)
S('coffre_ferme', -22, lambda: [melange((x, 0, 0), (y, -9, .16)) for x, y in zip(bouts('69kndo2d', (3.1, 4.4), (3.1, 4.4, .93), b=.3), bouts('ngeqn8sm', (.55, .95), (1.65, 2.1)))], lo=80)
S('argent', -21, lambda: bouts('dlrbxocf', (0, 1.4), (0, 1.4, 1.07), b=.4) + bouts('7rp2tygk', (0, .48)), lo=250, hi=13000)
S('comptoir', -22, lambda: [melange((bouts('b34j451r', (0, .23, .8))[0], 0, 0), (bouts('3ogfgnoq', (23.0, 23.9))[0], -4, .1), (bouts('7rp2tygk', (0, .48))[0], -5, .55))], lo=130)
S('equipe_cuir', -20, lambda: bouts('msnps05r', (.36, 1.2, 1.1), (.9, 1.75, 1.05), b=.25), lo=100)
S('equipe_fer', -20, lambda: [melange((x, 0, 0), (y, -7, 0)) for x, y in zip(bouts('ooy5z8fl', (8.1, 8.75), (19.5, 20.1), a=.02, b=.15), bouts('msnps05r', (.36, .9), (.9, 1.4)))], lo=160, hi=11000)
S('fabriquer', -20, lambda: [melange((bouts('ze6ybc4u', q, a=.05, b=.15)[0], -5, 0), (h, 0, .75), (h, -3, 1.05)) for q, h in zip([(1.9, 2.75), (3.6, 4.4)], frappes('s6jjrkeo', 2, .3, .5))], lo=80)
S('fait_forge', -19, lambda: [melange((bouts('qjbthh8e', (.1, .9), b=.3)[0], -4, 0), (bouts('qjbthh8e', (2.08, 3.0), b=.3)[0], 0, .42), (bouts('9rprqmj4', (2.3, 3.4, .8), a=.05, b=.6)[0], -13, .9))], lo=150, creux=(3500, -5))
S('fait_cuisine', -21, lambda: [melange((bouts('t9kuvngl', q, a=.05, b=.5)[0], 0, 0), (bouts('sqr4kx21', (0, .7), b=.3)[0], -9, .1)) for q in [(36.4, 38.2), (37.4, 39.3)]], lo=250)
S('fait_main', -22, lambda: [melange((x, 0, 0), (y, -3, .3)) for x, y in zip(bouts('msnps05r', (.36, .9, 1.25), (1.0, 1.6, 1.25)), frappes('b9ukgfob', 2, .25, .4, de=30))], lo=120)
S('poste_etabli', -22, lambda: bouts('ze6ybc4u', (1.9, 3.1), (3.6, 4.8), a=.05, b=.25), lo=100)
S('poste_forge', -20, lambda: bouts('qjbthh8e', (1.1, 2.0), (3.13, 4.1), b=.4), lo=150, creux=(3500, -5))
S('poste_fourneau', -21, lambda: [melange((bouts('wji4hw0h', (4, 5.6), a=.25, b=.7)[0], 0, .1), (bouts('qjbthh8e', (.1, .6, .55), b=.3)[0], -9, 0))], lo=60)
S('poste_cuisine', -22, lambda: bouts('t9kuvngl', (3.0, 4.5), (6.2, 7.7), a=.04, b=.6), lo=250)

# ================================================================ interface : bois, cuir et papier, jamais de bip
S('survol', -35, lambda: bouts('t0tj3q7f', (0, .12, .75), (0, .12, .85), b=.05), lo=300, hi=4500)
S('clic', -27, lambda: bouts('fj36ultk', (0, .14, .85), (0, .14, .9), b=.05), lo=150, hi=7000)
S('valider', -25, lambda: [melange((bouts('fj36ultk', (0, .14, .8), b=.05)[0], 0, 0), (bouts('fj36ultk', (0, .2, 1.2), b=.08)[0], -1, .075))], lo=150, hi=8000)
S('refuser', -25, lambda: [melange((bouts('p0z1jso5', (0, .2, .75), b=.08)[0], 0, 0), (bouts('p0z1jso5', (0, .2, .62), b=.08)[0], -2, .11))], lo=90, hi=2500)
S('onglet', -28, lambda: frappes('3ogfgnoq', 4, .3, .9, avant=.04, de=11, queue=.12), lo=250, hi=9000)
S('glisser', -29, lambda: bouts('l8m66bkx', (0, .3, 1.1), (0, .3, 1.25)), lo=250, hi=8000)
S('deposer', -27, lambda: [melange((x, 0, 0), (y, -6, .01)) for x, y in zip(bouts('p0z1jso5', (0, .2, 1.2), (0, .2, 1.32), b=.06), bouts('ot7xhggc', (0, .3), (0, .3, 1.1)))], lo=130, hi=7000)
S('ouvrir', -24, lambda: [melange((bouts('msnps05r', (.36, .8, 1.3), b=.15)[0], -3, 0), (bouts('3ogfgnoq', (18.2, 18.8, 1.05), a=.04, b=.25)[0], 0, .04))], lo=180, hi=9000)
S('fermer', -25, lambda: [melange((bouts('b34j451r', (0, .23, .9))[0], 0, .09), (bouts('3ogfgnoq', (23.3, 23.7, 1.1), a=.04, b=.15)[0], -3, 0))], lo=130, hi=8000)
S('alerte', -15, lambda: [melange((bouts('m2u5ndg7', (0, 2.2, .3), b=2)[0], -3, 0), (vite(bouts('cgmgipzp', (0, 5.0), a=3.0, b=.3)[0], 3.0)[::-1], -9, 0), (bouts('3t20t613', (.1, 1.4, v), b=.5)[0], 0, .02)) for v in (.9, .75)], hi=6000)

# ================================================================ betes : cris
S('cri_trex', -10, lambda: bouts('yq18nv5b', (3.98, 8.9), (10.2, 15.1), (26.0, 30.6), (36.4, 41.2), a=.01, b=.7), lo=35)
S('cri_grand', -11.5, lambda: bouts('yp3g86l8', (.6, 4.9), b=.6) + bouts('lpdaeksu', (.38, 3.5), b=.4) + bouts('hwcjeu7p', (.55, 3.3), b=.4) + bouts('xvebekgq', (0, 3.0, .85), b=.4) + bouts('jjwiw7wu', (4.15, 8.0, 1.12), b=.7), lo=45)
S('cri_raptor', -13, lambda: bouts('v9tpuz7u', (.1, 2.1), b=.25) + bouts('uuhflwue', (0, 2.0), b=.25) + bouts('cuyrus5z', (.4, 1.7), (1.95, 2.85), b=.2), lo=150)
S('cri_petit', -18, lambda: bouts('cuyrus5z', (.4, 1.3, 1.6), (1.95, 2.8, 1.75), b=.12) + bouts('d4rtvyb4', (0, .6, 1.25), b=.15) + bouts('v9tpuz7u', (.1, 1.0, 1.9), b=.15), lo=350)
S('cri_hadro', -14, lambda: bouts('t1yizl8a', (0, 2.4, .82), (1.2, 4.6, .92), a=.05, b=.7) + [melange((bouts('t1yizl8a', (.2, 2.6, .7), a=.08, b=.8)[0], 0, 0), (bouts('0stafkpv', (2.2, 4.0, .75), a=.1, b=.6)[0], -5, .2))] + bouts('0stafkpv', (2.2, 4.6, .7), a=.05, b=.6), lo=70, hi=8000)
S('cri_corne', -14, lambda: [melange((x, 0, 0), (y, -5, .1)) for x, y in zip(bouts('u08qax5e', (.2, 2.3, .62), (.2, 2.3, .72), b=.5) + bouts('gqgp0pkz', (0, 1.65, .7), b=.3), bouts('v1vz27m3', (2.9, 5.0, .8), (1.3, 3.3, .85), (3.2, 4.8, .7), a=.1, b=.4))] + bouts('hqv27mtg', (.6, 1.7, .55), b=.25), lo=55, hi=8500)
S('cri_cuirasse', -15, lambda: bouts('37q1u4sh', (1.0, 3.6, .8), (5.1, 6.9, .72), (7.4, 9.7, .78), a=.06, b=.5) + bouts('gqgp0pkz', (0, 1.65, .5), b=.4), lo=45, hi=6500)
S('cri_sauropode', -14, lambda: [melange((x, 0, 0), (y, -4, .25)) for x, y in zip(bouts('vrlmtzoj', (5.8, 9.0, .62), (15.6, 18.6, .6), (47.2, 50.2, .58), a=.3, b=1.2), bouts('u08qax5e', (.2, 2.2, .42), (.2, 2.2, .38), (.2, 2.2, .46), a=.3, b=1))], lo=38, hi=5000)
S('cri_vol', -14, lambda: bouts('d4rtvyb4', (0, .68, .7), (0, .68, .58), b=.2) + [melange((bouts('27teoep3', (6.0, 7.3, .55), a=.03, b=.4)[0], 0, 0), (bouts('v9tpuz7u', (.1, 1.4, .95), b=.3)[0], -4, .05))] + bouts('v9tpuz7u', (.1, 2.0, 1.25), b=.3), lo=170)
S('cri_mer', -15, lambda: bouts('w35co7bn', (.02, 3.7), (4.0, 7.4), (10.1, 14.0), (15.4, 19.4), a=.08, b=.8), lo=40, hi=5500)
S('cri_baleine', -17, lambda: bouts('vrlmtzoj', (5.8, 9.4), (15.6, 18.9), (27.7, 31), (53.8, 56.8), a=.3, b=1), lo=60, hi=7000)
S('cri_croco', -14, lambda: bouts('37q1u4sh', (1.0, 3.6), (4.8, 7.0), (7.3, 9.7), a=.05, b=.4), lo=55)
S('cri_serpent', -18, lambda: bouts('v51b527s', (2.6, 4.4), (4.0, 5.8), a=.12, b=.4) + bouts('rzzpdl54', (11.7, 13.9), a=.05, b=.4), lo=700, hi=12000)
S('cri_grenouille', -20, lambda: bouts('glp6bsuw', (0, .45), (0, .45, .9)) + bouts('xofqheji', (0, .55), (0, .55, 1.1)), lo=120)
S('cri_insecte', -19, lambda: bouts('13nsna6v', (1.25, 2.15), (2.2, 3.4), (5.3, 6.6), (9.0, 10.2), a=.03, b=.25), lo=500, hi=12000)
S('cri_libellule', -21, lambda: bouts('ocrorepv', (3, 4.6, .55), (12, 13.6, .55), a=.3, b=.6), lo=60, hi=6000)
S('cri_fauve', -12, lambda: bouts('68s7virs', (.25, 4.2), (8.7, 12.4), (24.0, 27.6), b=.7) + bouts('m45p58q6', (.9, 3.8), b=.6), lo=50)
S('cri_loup', -14, lambda: bouts('evi8ootn', (.95, 6.4), b=1.2) + bouts('krqh1tzr', (8.7, 10.7), (6.0, 6.7), b=.3), lo=110)
S('cri_ours', -13, lambda: bouts('v1vz27m3', (1.2, 3.4), (3.2, 5.8), a=.05, b=.4) + bouts('68s7virs', (33.6, 36.4, .85), a=.05, b=.5), lo=55)
S('cri_mammouth', -13, lambda: bouts('ikjqoexr', (0, 1.5, .85), (0, 1.5, .74), b=.4) + [melange((bouts('ikjqoexr', (0, 1.5, .62), b=.5)[0], 0, 0), (bouts('68s7virs', (5.6, 7.6, .7), a=.1, b=.6)[0], -6, .4))], lo=60)
S('cri_mouette', -19, lambda: bouts('27teoep3', (5.0, 6.3), (6.9, 8.2), (8.8, 9.8), a=.04, b=.3), lo=400)
S('cri_corbeau', -19, lambda: bouts('7vzxyie7', (4.65, 5.3), (5.2, 5.75), (8.2, 8.9), a=.03, b=.15), lo=300)
S('cri_chouette', -22, lambda: bouts('hmp9ethf', (2.2, 3.4), (8.6, 10.2), a=.05, b=.35), lo=300, hi=4000)
S('cri_canard', -19, lambda: bouts('zux6jv1b', (0, .3), (.32, .62), (2.0, 2.33), (2.35, 3.0)), lo=250)
S('dodo', -20, lambda: bouts('5grztjqe', (1.15, 1.8, .72), (4.4, 5.35, .75), (6.9, 7.9, .72), (12.3, 12.75, .75), b=.15), lo=200, tete=-26)
S('chevrote', -18, lambda: bouts('o4p96rii', (1.15, 1.9, .8), (4.7, 5.25, .8), (2.7, 3.6, .75), b=.15), lo=200)

# ================================================================ betes : attaques et presence
S('grogne', -20, lambda: bouts('krqh1tzr', (7.2, 8.4), (3.2, 3.85), a=.05, b=.25) + bouts('uuhflwue', (.2, 1.4, .72), a=.1, b=.4), lo=90)
S('grogne_geant', -17, lambda: bouts('yq18nv5b', (15.6, 18.5), (19.3, 21.7), (22.9, 25.3), a=.1, b=.6) + bouts('68s7virs', (52.6, 55.1, .75), a=.1, b=.6), lo=40)
S('assaut', -13, lambda: bouts('uuhflwue', (0, .75, 1.1), (.9, 1.8, 1.1), b=.15) + bouts('v9tpuz7u', (.1, .8, 1.15), b=.15), lo=150)
S('assaut_geant', -11, lambda: [melange((x, 0, 0), (y, -8, 0)) for x, y in zip(bouts('xvebekgq', (0, 1.1), b=.3) + bouts('ggzw7dq', (.17, 1.3, .8), b=.35) + bouts('yq18nv5b', (2.2, 3.2), b=.3), bouts('fj5rsknl', (0, .9, .8), (0, .9, .7), (0, .9, .9)))], lo=50)
S('morsure', -15, lambda: bouts('fj5rsknl', (0, .95), (0, .95, .85), (0, .95, 1.15), b=.2), lo=70)
S('griffe', -17, lambda: [melange((x, 0, 0), (y, -3, .05)) for x, y in zip(bouts('uj2vtnzm', (0, .5, 1.0), (0, .5, 1.15), a=.02), bouts('zzxxee4g', (0, .5, 1.2), (0, .5, 1.05)))], lo=100)
S('queue', -15, lambda: bouts('uj2vtnzm', (0, .76, .5), (0, .76, .58), a=.03, b=.4), lo=45, hi=5000)
S('crachat', -18, lambda: [melange((bouts('9rprqmj4', (2.3, 3.0, v), a=.02, b=.3)[0], -3, .02), (bouts('zzxxee4g', (0, .5, v), b=.2)[0], 0, 0)) for v in (.8, .7)], lo=120, hi=9000)
S('decharge', -16, lambda: bouts('jivkh6rk', (0, .5), (0, .5, .85), (0, .5, 1.15)), lo=90, serre=13)
S('souffle', -13, lambda: [melange((bouts('s5nge7il', q, a=.15, b=1.0)[0], -6, 0), (bouts('wji4hw0h', (3, 5.6, .9), a=.1, b=1.0)[0], 0, 0), (bouts('jjwiw7wu', (4.3, 6.4, .8), a=.1, b=.8)[0], -3, 0)) for q in [(90, 92.4), (120, 122.4)]], lo=60, hi=9000)
S('bete_terre', -15, lambda: [melange((x, 0, 0), (y, -7, 0)) for x, y in zip(bouts('d226ax98', (0, 1.6, .7), (0, 1.6, .6), b=.5), bouts('3t20t613', (.1, 1.4, .8), (1.42, 2.6, .8), b=.4))], lo=35)
S('tonnerre', -13, lambda: bouts('kjcep0jn', (.1, 3.5), b=1) + bouts('dqsjre70', (.6, 5.2), b=1) + bouts('i7ar8x9u', (0, 5.5), b=1) + bouts('i7ar8x9u', (0, 5.5, .75), b=1.5), lo=28)

# ================================================================ ambiances en boucle (stereo)
AMB, MUS = {}, {}
def st(ref, a, b, v=1.0): return vite(lit(ref, False)[int(a * SR):int(b * SR)], v)
def nappe(*l):
    """superpose des couches [(son, dB)] ramenees au meme niveau moyen, coupees a la plus courte"""
    n = min(len(x) for x, _ in l); return sum(x[:n] * 10 ** (g / 20) / (10 ** (moyen(x) / 20) + 1e-9) for x, g in l)
def tinte(d):
    """cristaux : cloche ralentie, posee sur une gamme douce, dans un grand espace"""
    b = lit('m2u5ndg7'); n = int(d * SR); y = np.zeros((n, 2)); r = np.random.default_rng(7); t = 1.0
    while t < d - 9:
        x = fondu(vite(b[:int(2.2 * SR)], .25 * 2 ** (r.choice([0, 2, 5, 7, 9, 12, 14]) / 12)), .9, 5); p = r.uniform(.2, .8); i = int(t * SR); m = min(len(x), n - i)
        for k, g in ((0, 1), (1, .5), (2, .28), (3, .15)): # echos larges
            j = i + int(k * .47 * SR); q = min(len(x), n - j)
            if q > 0: y[j:j + q, k % 2] += x[:q] * g * p; y[j:j + q, 1 - k % 2] += x[:q] * g * (1 - p)
        t += r.uniform(2.2, 5.5)
    return filt(y, 120, 5000)
AMB.update({
    'foret': (-27, lambda: boucle(filt(st('oej6qezh', 40, 110), 180), 64)),
    'nuit': (-29, lambda: boucle(filt(st('6cggj6cn', 10, 72), 180), 58)),
    'jungle': (-28, lambda: boucle(nappe((filt(st('88c2den0', 8, 66), 120), 0), (filt(st('1c4iz9wi', 2, 56, .8), 300), -2), (filt(st('oej6qezh', 130, 190, .72), 250), -5)), 54)),
    'vent': (-26, lambda: boucle(nappe((filt(st('a5co7lzu', 11, 36.5, .6), 60), 0), (filt(st('a5co7lzu', 16, 36.5, .48), 60), -3)), 38, 4)),
    'neige': (-28, lambda: boucle(nappe((filt(st('5f9ntv2d', 1, 56), 60), 0), (filt(st('a5co7lzu', 11, 36.5, .52), 200), -5)), 45, 4)),
    'mer': (-23, lambda: boucle(filt(st('0kisdpk3', 20, 90), 50), 64, 5)),
    'sous_eau': (-27, lambda: boucle(nappe((filt(st('vhgou0ll', 30, 90), 50, 1500), 0), (filt(st('vrlmtzoj', 2, 56, .9), 60, 1200), -9)), 54)),
    'volcan': (-26, lambda: boucle(nappe((filt(st('10t4vnw2', .2, 19.8, .5), 28), 0), (filt(st('wji4hw0h', .5, 27.3, .7), 40), -5)), 34, 4)),
    'pluie': (-25, lambda: boucle(filt(st('s5nge7il', 100, 160), 120, 12000), 54)),
    'pluie_toit': (-27, lambda: boucle(filt(st('bw4yj201', 14, 66), 90, 2600), 47)),
    'cristal': (-30, lambda: boucle(nappe((tinte(60), 0), (filt(st('k0naldjq', 0, 60), 200), -8)), 52, 5)),
    'ferme': (-29, lambda: boucle(filt(st('1c4iz9wi', 2, 56), 300), 50)),
    'chute': (-23, lambda: boucle(nappe((filt(st('a5co7lzu', 19, 36, 1.0), 180), 0), (filt(st('5f9ntv2d', 2, 26, 1.4), 150), -2)), 13, 3)),
    'feu': (-25, lambda: boucle(filt(lit('vs79wrui')[int(.2 * SR):int(26 * SR)], 60), 23, 2)),
    'arroseur': (-28, lambda: (lambda x: x * (.3 + .7 * np.maximum(0, np.sin(2 * np.pi * 1.5 * np.arange(len(x)) / SR)) ** .6))(boucle(filt(lit('s5nge7il')[60 * SR:73 * SR], 1400, 9000), 8))), # 12 tours juste
    'forge': (-24, lambda: boucle(filt(lit('wji4hw0h')[int(.3 * SR):int(27.3 * SR)], 45), 24, 2)),
})
# ================================================================ musiques
MUS.update({
    'menu': (-19, lambda: fondu(st('6atjvkwx', 0, 185), .05, 5)),
    'exploration_1': (-20, lambda: fondu(st('u12y13i5', 2.6, 176), .3, 9)),
    'exploration_2': (-20, lambda: fondu(st('5gm6qffx', 14.8, 137), .5, 7)),
    'ferme': (-19, lambda: fondu(st('s18c2fe1', .6, 146), .05, 4)),
    'nuit': (-21, lambda: st('xr85amq5', 0, 120)),
    'combat': (-18, lambda: st('4pnrfrjy', 0, 123.43)),
})
def ambiance(nom, db, g, musique):
    x = g(); x = x * 10 ** ((db - moyen(x)) / 20); c = 20 * np.log10(np.abs(x).max()) + 1
    if c > 10: x *= 10 ** ((10 - c) / 20)
    ecrit(nom, limite(x, -4 if musique else -1.5), True)

def traite(nom):
    g, db, o = SONS[nom]; l = g()
    for p in glob.glob(os.path.join(OUT, nom + '*')):
        if re.fullmatch(re.escape(nom) + r'(_\d+)?\.(wav|ogg)(\.import)?', os.path.basename(p)): os.remove(p)
    for i, x in enumerate(l):
        x = filt(x - x.mean(), o.get('lo', 35), o.get('hi')); x = cloche(x, *o['creux']) if 'creux' in o else x
        x = silence(x, o.get('tete', -46)); x = fondu(x, .002, min(.05, len(x) / SR * .2)); x = cale(x, db, o.get('serre', 7))
        ecrit('%s_%d' % (nom, i + 1) if len(l) > 1 else nom, x, len(x) > 1.2 * SR)

# ================================================================ controle et note
def controle():
    pb = 0; tot = 0
    for p in sorted(glob.glob(os.path.join(OUT, '*.[wo][ag][vg]'))):
        n = os.path.basename(p); bo = n.startswith('amb_'); x = ffmpeg(p, 2 if bo or n.startswith('mus_') else 1); tot += os.path.getsize(p); m = x if x.ndim == 1 else x.mean(1)
        crete = 20 * np.log10(np.abs(x).max() + 1e-9); e = env(m, .005); tete = np.argmax(e > e.max() * .03) / SR * 1000
        f = np.abs(np.fft.rfft(m[:SR * 20])) ** 2; c = (f * np.fft.rfftfreq(min(len(m), SR * 20), 1 / SR)).sum() / f.sum(); d = []
        if crete > -.2: d.append('CRETE')
        if not bo and not n.startswith('mus_') and tete > 60 and n[:4] != 'cri_': d.append('TETE')
        if bo: # raccord : saut d'echantillon et ecart de niveau de part et d'autre
            s = abs(m[0] - m[-1]) / (np.abs(np.diff(m)).max() + 1e-9); a, b = moyen(m[:SR]), moyen(m[-SR:])
            d.append('raccord %.2f, %+.1f dB' % (s, a - b)); d += ['SAUT'] if s > 1 else []; d += ['MARCHE'] if abs(a - b) > 6 else []
        elif not n.startswith('mus_') and np.abs(m[-20:]).max() > .02: d.append('FIN')
        if abs(m.mean()) > .01: d.append('CONTINU')
        pb += any(q.isupper() for q in d); print('%-22s %6.2fs niv %4d moy %4d crete %5.1f tete %3dms centre %5dHz %s' % (n, len(m) / SR, niveau(x), moyen(x), crete, tete, c, ' '.join(d)))
    print('%d fichiers, %.1f Mo, %d anomalies' % (len(os.listdir(OUT)), tot / 1e6, pb))
def note(man):
    m = json.load(open(man)); t = open(os.path.abspath(__file__), encoding='utf8').read(); l = []
    for i, v in m.items():
        if any(i.endswith(r) for r in set(re.findall(r"'([0-9a-z]{7,9})'", t))): l.append('- %s — "%s" — %s' % (v['fichier'], v['titre'], v['page']))
        else: print('non utilise :', i, v['titre'])
    open(LIC, 'w', encoding='utf8').write('Free for commercial use, no attribution needed: https://soundza.com/license\n'
        "If this project is shared publicly, a link to soundza.com is appreciated, e.g. 'Sound effects: soundza.com'.\n\n" + '\n'.join(sorted(l)) + '\n'); print(len(l), 'prises notees')

if __name__ == '__main__':
    a = sys.argv[1:]
    if a[:1] == ['--controle']: controle(); sys.exit()
    if a[:1] == ['--note']: note(a[1]); sys.exit()
    if not a: sys.exit(__doc__)
    BRUT = a[0]; mo = a[1:]
    for n in SONS:
        if not mo or any(n.startswith(q) for q in mo): print(n, end=' ', flush=True); traite(n)
    for pre, t in (('amb_', AMB), ('mus_', MUS)):
        for n, (db, g) in t.items():
            if not mo or any((pre + n).startswith(q) for q in mo): print(pre + n, end=' ', flush=True); ambiance(pre + n, db, g, pre == 'mus_')
    print()
