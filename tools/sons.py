#!/usr/bin/env python3
"""Synthese (numpy/scipy, aucun echantillon externe). Depuis la 0.4 le jeu ne garde d'ici que les sons de GARDES ;
les autres viennent d'enregistrements (sons_banque.py). Nommer un son le fabrique quand meme.
usage : sons.py [motif...]   ex. sons.py cri_ mus_   ; sons.py --controle analyse les fichiers produits."""
import sys, os, zlib, subprocess, tempfile, multiprocessing as mp
import numpy as np
from scipy import signal
from scipy.interpolate import PchipInterpolator
from scipy.io import wavfile
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'sounds')
TAU = 2 * np.pi
GARDES = ('niveau', 'competence', 'objectif', 'apprivoise', 'oiseau', 'sifflet')
R = np.random.default_rng(1)
def rs(a, b): return R.uniform(a, b)

# ---------------------------------------------------------------- outils
def n_(d): return max(1, int(d * SR))
def T(d): return np.arange(n_(d)) / SR
def curve(pts, n):
    """points [(t 0..1, v)...] -> courbe lisse de n valeurs ; un nombre -> constante"""
    if np.isscalar(pts): return np.full(n, float(pts))
    x, y = zip(*pts); return PchipInterpolator(x, y)(np.linspace(0, 1, n)) if len(x) > 1 else np.full(n, y[0])
def noise(n): return R.standard_normal(n)
def slow(n, hz):
    """bruit lent centre reduit, bande < hz"""
    m = max(8, int(n / SR * hz * 2) + 4)
    y = np.interp(np.linspace(0, m - 1, n), np.arange(m), R.standard_normal(m)); return y / (y.std() + 1e-9)
def filt(x, lo=None, hi=None, order=2):
    if lo and hi: s = signal.butter(order, [lo, min(hi, 21000)], 'band', fs=SR, output='sos')
    elif lo: s = signal.butter(order, lo, 'high', fs=SR, output='sos')
    else: s = signal.butter(order, min(hi, 21000), 'low', fs=SR, output='sos')
    return signal.sosfilt(s, x)
def ad(n, a=.002, d=.1, p=1.0):
    t = np.arange(n) / SR; return np.minimum(1, t / max(a, 1e-4)) * np.exp(-np.maximum(0, t - a) / d) ** p
def add(buf, x, t, g=1.0):
    i = int(t * SR)
    if i >= len(buf): return
    e = min(len(buf), i + len(x)); buf[i:e] += g * x[:e - i]
def osc(f, n=None):
    f = np.full(n, float(f)) if np.isscalar(f) else f
    return np.sin(TAU * np.cumsum(f) / SR + rs(0, TAU))
def burst(d, lo, hi, dec, a=.001): n = n_(d); return filt(noise(n), lo, hi) * ad(n, a, dec)
def modes(d, freqs, decs, amps, bend=0.0):
    """corps resonant : somme de modes amortis"""
    t = T(d); y = np.zeros(len(t))
    for f, k, a in zip(freqs, decs, amps):
        ph = TAU * f * (t + bend * k * (1 - np.exp(-t / (k + 1e-6)))); y += a * np.sin(ph + rs(0, 6)) * np.exp(-t / k)
    return y * np.minimum(1, t / .0008)
def grains(d, count, lo, hi, dec=(.001, .006), env=((0, 1), (1, 0)), q=.5):
    """multitude de micro-chocs : gravier, feuilles, neige"""
    n = n_(d); y = np.zeros(n + n_(.08)); xs = np.linspace(0, 1, 400); p = np.maximum(1e-6, curve(env, 400)); c = np.cumsum(p); c /= c[-1]
    for u in R.random(count):
        t = np.interp(u, c, xs) * d; f = np.exp(rs(np.log(lo), np.log(hi))); k = rs(*dec); m = n_(k * 6); tt = np.arange(m) / SR
        g = np.sin(TAU * f * tt + rs(0, 6)) * (1 - q) + noise(m) * q
        add(y, g * np.exp(-tt / k) * (1 + rs(-.8, 1.2)), t)
    return filt(y, lo * .5, min(hi * 1.6, 18000), 1)
def formants(x, F, floor=.02):
    """filtre a formants variables dans le temps ; F = [(courbe_hz, largeur, gain)...]"""
    w = 1024; f, t, Z = signal.stft(x, SR, 'hann', w, w * 3 // 4); H = np.full(Z.shape, floor)
    for c, bw, g in F:
        fc = curve(c, Z.shape[1])[None, :]; bw = np.asarray(bw, float)
        H = H + g / (1 + ((f[:, None] - fc) / (bw / 2)) ** 2)
    y = signal.istft(Z * H, SR, 'hann', w, w * 3 // 4)[1]; return y[:len(x)] if len(y) >= len(x) else np.pad(y, (0, len(x) - len(y)))
def pulses(f, k):
    """impulsions glottiques douces, brillance k"""
    return (np.exp(k * (np.cos(TAU * np.cumsum(f) / SR) - 1)) - .3) 
def voice(d, f0, F, env, k=8., sub=.5, noi=.4, rough=(0, 0), jit=.02, drive=2., floor=.02, chaos=0.):
    """cri d'animal : source glottique + sous-harmoniques + souffle module + rugosite -> formants -> saturation"""
    n = n_(d); f = curve(f0, n) * (1 + jit * slow(n, 14) + jit * .8 * slow(n, 90) + chaos * slow(n, 45)); f = np.maximum(8, f)
    kk = curve(k, n); s = pulses(f, kk); sb = curve(sub, n)
    s = s + sb * pulses(f / 2, kk * 1.5) + sb * .6 * pulses(f / 3, kk * 1.8)
    gate = np.clip(s, 0, None); s = s - np.mean(s)
    s = s + curve(noi, n) * noise(n) * (.35 + gate)
    if rough[1]:
        am = pulses(rough[0] * (1 + .18 * slow(n, 12)), 2.5); am = (am - am.min()) / np.ptp(am); s = s * (1 - rough[1] + rough[1] * am)
    y = formants(s, F, floor) * curve(env, n); y /= np.abs(y).max() + 1e-9
    return np.tanh(y * drive) / np.tanh(drive)
def space(x, wet=.25, dec=.5, tail=1.0, lp=3500, pre=.02, echo=()):
    """espace : queue diffuse qui s'assombrit + echos lointains"""
    m = n_(tail); t = np.arange(m) / SR; ir = filt(noise(m), 90, lp, 1) * np.exp(-t / (dec / 2.2)) * np.minimum(1, t / .008)
    ir /= np.sqrt((ir ** 2).sum()); L = len(x) + m + n_(pre) - 1; y = np.zeros(L); y[:len(x)] = x
    y[n_(pre):] += wet * signal.fftconvolve(x, ir)[:L - n_(pre)]
    for tt, g in echo:
        z = np.zeros(L); add(z, filt(x, None, lp * .6, 1), tt, g); y += z
    return y
def loud(x):
    """niveau percu : RMS pondere, maximum glissant sur 60 ms"""
    b = filt(x, 180, 9000, 1); w = n_(.06); e = np.convolve(b * b, np.ones(w) / w, 'same') if len(b) > w else np.array([np.mean(b * b)]); return np.sqrt(e.max())
def limit(x, c=.89):
    a = np.abs(x); m = a.max()
    if m <= c: return x
    w = n_(.004) | 1; g = np.minimum(1, c / np.maximum(1e-9, np.pad(a, w)))
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    g = uniform_filter1d(minimum_filter1d(g, 2 * w), w)[w:-w]; return np.clip(x * g, -c, c)
def finish(x, db, tail=.02):
    x = filt(np.asarray(x, float), 25, None, 1); a = np.abs(x); th = a.max() * 10 ** (-58 / 20); ix = np.nonzero(a > th)[0]; x = x[max(0, ix[0] - 40):ix[-1] + n_(tail)].copy()
    x = limit(x * 10 ** (db / 20) / loud(x)); m = min(len(x) // 3, n_(.03)); x[-m:] *= np.linspace(1, 0, m) ** 2; q = min(24, len(x) // 4); x[:q] *= np.linspace(0, 1, q); return x

# ---------------------------------------------------------------- bruitages
S = {}  # nom -> (variantes, niveau dB, fonction(i))
def son(nom, n, db):
    def deco(f): S[nom] = (n, db, f); return f
    return deco
def thump(f, dec, d=None, bend=1.5): d = d or dec * 6; t = T(d); return np.sin(TAU * f * (t + bend * dec * .3 * (1 - np.exp(-t / (dec * .3))))) * np.exp(-t / dec) * np.minimum(1, t / .002)

@son('pas_herbe', 4, -22)
def _(i):
    y = np.zeros(n_(.32)); add(y, thump(rs(75, 95), .022), 0, .5); add(y, grains(.13, 90, 1800, 7500, (.0006, .003), ((0, .3), (.2, 1), (1, 0))), 0, .35); add(y, grains(.1, 45, 1500, 6000, (.0006, .003)), rs(.08, .11), .22); return y
@son('pas_sable', 4, -23)
def _(i):
    n = n_(.26); y = filt(noise(n), 500, 3800, 1) * curve([(0, 0), (.12, 1), (.35, .35), (.5, .55), (1, 0)], n) * .5 + 0; add(y, thump(70, .02), 0, .35); add(y, grains(.2, 80, 2500, 8000, (.0004, .0015)), 0, .12); return y
@son('pas_pierre', 4, -20)
def _(i):
    y = np.zeros(n_(.25)); f = rs(.9, 1.1); add(y, modes(.1, [310 * f, 720 * f, 1650 * f, 2900 * f], [.016, .011, .006, .004], [1, .7, .5, .3]), 0, .8); add(y, burst(.03, 1500, 8000, .004), 0, .35)
    add(y, modes(.08, [420 * f, 980 * f, 2100 * f], [.01, .007, .004], [1, .6, .4]), rs(.055, .075), .35); add(y, grains(.12, 22, 3000, 9000, (.0004, .002)), .01, .18); return y
@son('pas_neige', 4, -22)
def _(i):  # crissement : grains tres denses, hauteur qui monte
    d = rs(.2, .25); y = np.zeros(n_(.36)); n = n_(d); f = curve([(0, rs(420, 520)), (1, rs(700, 850))], n)
    sq = np.sign(np.sin(TAU * np.cumsum(f * (1 + .1 * slow(n, 160))) / SR)) * noise(n); add(y, filt(sq, 600, 5000, 1) * curve([(0, 0), (.25, 1), (.6, .8), (1, 0)], n), 0, .3)
    add(y, grains(d, 150, 1200, 6500, (.0005, .002), ((0, .2), (.4, 1), (1, .1))), 0, .3); add(y, thump(62, .025), .01, .4); return y
def bubble(f, d, up=.6): t = T(d); return np.sin(TAU * f * (t + up * t * t / d)) * np.exp(-t / (d * .3)) * np.minimum(1, t / .002)
def drops(d, c, lo, hi, env=((0, 1), (1, 0))):
    y = np.zeros(n_(d) + n_(.1)); xs = np.linspace(0, 1, 200); p = np.cumsum(np.maximum(1e-6, curve(env, 200))); p /= p[-1]
    for u in R.random(c): add(y, bubble(np.exp(rs(np.log(lo), np.log(hi))), rs(.012, .07), rs(.2, 1.2)), np.interp(u, p, xs) * d, rs(.1, 1) ** 2)
    return y
@son('pas_eau', 4, -19)
def _(i):
    y = np.zeros(n_(.5)); n = n_(.3); add(y, filt(noise(n), 350, 4200, 1) * curve([(0, 0), (.08, 1), (.35, .4), (1, 0)], n), 0, .5); add(y, drops(.32, 26, 400, 2400), .02, .55); add(y, thump(110, .03), 0, .5); return y
@son('coup_bois', 4, -15)
def _(i):
    f = rs(.88, 1.12); y = np.zeros(n_(.6)); add(y, modes(.35, [175 * f, 392 * f, 655 * f, 1130 * f, 1850 * f], [.055, .035, .022, .013, .007], [1, .8, .6, .45, .3], .06), 0, .9)
    add(y, burst(.05, 900, 7500, .006), 0, .9); add(y, thump(85, .04), 0, .7); add(y, grains(.22, 26, 1500, 6000, (.0008, .004)), .03, .25); return space(y, .1, .25, .3)
@son('coup_pierre', 4, -15)
def _(i):
    f = rs(.9, 1.12); y = np.zeros(n_(.7)); add(y, modes(.4, [980 * f, 2150 * f, 3370 * f, 4950 * f, 6900 * f], [.045, .035, .022, .015, .008], [.7, 1, .7, .5, .3]), 0, .5)
    add(y, burst(.04, 1200, 12000, .004), 0, 1.1); add(y, thump(120, .03), 0, .9); add(y, grains(.35, 34, 1400, 8000, (.001, .005)), .035, .28); return space(y, .14, .3, .4)
@son('coup_chair', 4, -14)
def _(i):
    y = np.zeros(n_(.4)); n = n_(.16); add(y, thump(rs(80, 105), .05, bend=2.5), 0, 1.2); add(y, filt(noise(n), 180, 1300, 1) * ad(n, .002, .03), 0, 1.3); add(y, burst(.06, 1500, 5000, .008), 0, .35); add(y, drops(.12, 9, 350, 1200), .015, .4); return np.tanh(y * 1.4)
@son('coup_metal', 4, -15)
def _(i):
    f = rs(520, 640); r = [1, 1.51, 2.76, 3.9, 5.4, 6.95, 8.93]; y = np.zeros(n_(1.3)); add(y, modes(1.2, [f * x * rs(.99, 1.01) for x in r], [.32, .25, .28, .16, .12, .07, .05], [.4, .5, 1, .7, .7, .5, .4]), 0, .4)
    add(y, burst(.03, 2500, 14000, .004), 0, .9); add(y, thump(150, .025), 0, .8); return space(y, .12, .4, .5)
@son('arbre_tombe', 2, -13)
def _(i):
    d = 4.2; n = n_(d); y = np.zeros(n)
    m = n_(1.7); rate = curve([(0, 14), (.6, 42), (1, 120)], m) * (1 + .5 * slow(m, 9)); ph = np.cumsum(np.maximum(3, rate)) / SR; tick = np.diff(np.floor(ph), prepend=0) > 0  # grincement stick-slip
    cr = signal.fftconvolve(tick * R.uniform(.3, 1, m), modes(.09, [230, 510, 870, 1480, 2300], [.02, .016, .011, .007, .004], [1, 1, .9, .6, .4]))[:m]; add(y, cr * curve([(0, .15), (.7, .8), (1, 1)], m), 0, .5)
    for t in [.55, 1.0, 1.3, 1.52, 1.62, 1.7]: add(y, burst(.12, 500, 9000, .012), t, rs(.6, 1.3)); add(y, modes(.2, [260, 610, 1250], [.03, .02, .01], [1, .8, .6]), t, .8)
    w = n_(1.1); add(y, filt(noise(w), 400, 4500, 1) * curve([(0, 0), (.8, 1), (1, .3)], w), 1.6, .45)  # feuillage dans l'air
    add(y, thump(42, .22, bend=2), 2.62, 2.6); add(y, thump(68, .12), 2.66, 1.8); add(y, burst(.7, 120, 1500, .13, .004), 2.62, 1.6); add(y, grains(1.3, 420, 900, 7000, (.001, .006), ((0, 1), (.25, .5), (1, 0))), 2.6, .5); add(y, thump(55, .1), 2.98, .9); return space(np.tanh(y), .22, .8, 1.0, 2800)
@son('creuser', 3, -18)
def _(i):
    y = np.zeros(n_(.62)); n = n_(.17); add(y, filt(noise(n), 700, 5200, 1) * curve([(0, 0), (.2, 1), (1, 0)], n), 0, .55); add(y, thump(80, .035), .02, .9); add(y, modes(.15, [1650, 2900], [.03, .02], [1, .6]), .01, .06); add(y, grains(.35, 130, 500, 4200, (.001, .005), ((0, .4), (.3, 1), (1, 0))), .15, .33); return y
@son('labourer', 3, -18)
def _(i):
    y = np.zeros(n_(.6)); n = n_(.3); add(y, thump(72, .04), 0, 1); add(y, filt(noise(n), 250, 2600, 1) * curve([(0, .4), (.3, 1), (1, 0)], n) * (1 + .5 * slow(n, 50)), .02, .5); add(y, grains(.4, 170, 400, 3000, (.001, .006)), .03, .35); return y
@son('planter', 3, -21)
def _(i):
    y = np.zeros(n_(.5)); add(y, thump(100, .03), 0, .8); add(y, grains(.2, 60, 600, 3500, (.001, .005)), .02, .3); add(y, thump(130, .02), .17, .5); add(y, grains(.16, 45, 900, 5000, (.001, .003)), .17, .25); return y
@son('arroser', 2, -21)
def _(i):
    d = 1.15; n = n_(d); e = [(0, 0), (.12, 1), (.7, .9), (1, 0)]; y = filt(noise(n), 1500, 8500, 1) * curve(e, n) * .16 * (1 + .3 * slow(n, 25)); y = np.concatenate([y, np.zeros(n_(.1))]); z = drops(d, 190, 700, 4200, e); add(y, z, 0, .3); return y
@son('recolter', 3, -19)
def _(i):
    y = np.zeros(n_(.5)); add(y, grains(.13, 80, 1500, 8000, (.0006, .003), ((0, .2), (.7, 1), (1, .2))), 0, .35); add(y, modes(.12, [420, 900, 1700], [.02, .012, .006], [1, .7, .4]), .11, .9); add(y, burst(.05, 1200, 7000, .006), .11, .5)
    for k, f in enumerate([784, 1175]): add(y, modes(.3, [f, f * 3.9], [.09, .02], [1, .15]), .14 + k * .06, .28)
    return y
@son('ramasser', 3, -22)
def _(i):
    y = np.zeros(n_(.35)); f = [620, 700, 660][i]; n = n_(.12); add(y, osc(curve([(0, f), (1, f * 1.9)], n)) * ad(n, .004, .035), 0, .7); add(y, modes(.2, [f * 2.25, f * 6], [.05, .01], [1, .1]), .05, .35); add(y, burst(.05, 1500, 6000, .01), 0, .16); return y
@son('manger', 3, -20)
def _(i):
    y = np.zeros(n_(.95))
    for k in range(3):
        t = k * .27 + rs(0, .03); add(y, grains(.11, 75, 700, 5500, (.001, .005), ((0, .5), (.2, 1), (1, 0))), t, .5 - k * .08); add(y, thump(140, .015), t, .4); add(y, drops(.09, 6, 300, 900), t + .08, .25)
    return y
@son('boire', 2, -20)
def _(i):
    y = np.zeros(n_(1.25))
    for k in range(3):
        t = .05 + k * .36 + rs(-.02, .02); n = n_(.15); f = curve([(0, 190), (.4, 330), (1, 240 + 40 * k)], n); g = formants(pulses(f, 3.) - .1, [([(0, 380), (1, 650)], 160, 1), (1400, 300, .25)]); add(y, g * curve([(0, 0), (.3, 1), (1, 0)], n), t, 1.0); add(y, bubble(rs(420, 560), .09, 1), t + .1, .5); add(y, burst(.12, 900, 3500, .03, .02), t - .05, .08)
    return y
@son('fabriquer', 2, -17)
def _(i):
    y = np.zeros(n_(1.35))
    for t, g in [(0, .8), (.21, .7), (.42, 1)]: add(y, modes(.3, [240, 540, 980, 1700], [.04, .025, .015, .008], [1, .8, .5, .4]), t, g); add(y, burst(.04, 1200, 9000, .005), t, g * .7)
    if i: add(y, modes(.7, [1240, 1870, 3420, 4830], [.15, .12, .12, .07], [.5, .5, 1, .5]), .42, .3)
    for k, f in enumerate([659, 988, 1319]): add(y, modes(.6, [f, f * 2, f * 4.1], [.16, .08, .03], [1, .25, .1]), .62 + k * .055, .3)
    return space(y, .12, .3, .4)
@son('poser', 3, -17)
def _(i):
    f = rs(.9, 1.1); y = np.zeros(n_(.5)); add(y, thump(88 * f, .055), 0, 1.2); add(y, modes(.25, [210 * f, 470 * f, 810 * f], [.035, .022, .012], [1, .7, .4]), 0, .8); add(y, burst(.04, 700, 5000, .007), 0, .5); add(y, modes(.15, [260 * f, 590 * f], [.02, .01], [1, .5]), .07, .3); return space(y, .1, .25, .3)
@son('casser', 3, -14)
def _(i):
    y = np.zeros(n_(1.0)); add(y, thump(75, .07), 0, 1.3)
    for k in range(9): t = rs(0, .3) * (k > 1); f = rs(.7, 1.6); add(y, modes(.2, [240 * f, 560 * f, 1120 * f, 2050 * f], [.035, .02, .012, .007], [1, .9, .7, .5]), t, rs(.3, .9)); add(y, burst(.05, 900, 9000, .007), t, rs(.3, .8))
    add(y, grains(.65, 130, 900, 7000, (.001, .006)), .03, .35); return space(np.tanh(y), .15, .35, .4)
@son('porte', 2, -20)
def _(i):
    y = np.zeros(n_(1.1)); m = n_(.6); r = curve([(0, 55), (.5, 95 + 30 * i), (1, 45)], m) * (1 + .12 * slow(m, 10)); ph = np.cumsum(r) / SR; tk = np.diff(np.floor(ph), prepend=0) > 0
    add(y, signal.fftconvolve(tk * 1., modes(.05, [640, 1130, 1890, 2650], [.010, .008, .006, .004], [1, .9, .6, .4]))[:m] * curve([(0, .2), (.4, 1), (1, .2)], m), .08, .3); add(y, burst(.03, 1500, 8000, .004), 0, .5); add(y, modes(.1, [900, 1900], [.012, .007], [1, .6]), .015, .4)
    add(y, thump(95, .05), .68, 1.1); add(y, modes(.2, [230, 510, 900], [.03, .02, .01], [1, .7, .4]), .68, .7); return space(y, .12, .3, .3)
@son('arc', 3, -17)
def _(i):
    y = np.zeros(n_(.65)); f = rs(130, 150); add(y, modes(.4, [f, f * 2.02, f * 3.05, f * 4.1], [.07, .05, .03, .02], [1, .7, .5, .3], .25), 0, .9); add(y, burst(.04, 800, 6000, .006), 0, .7); n = n_(.3)
    add(y, formants(noise(n), [([(0, 2600), (1, 900)], 900, 1)], .01) * curve([(0, 0), (.1, 1), (1, 0)], n), .01, 1.6); return y
@son('balayage', 4, -21)
def _(i):
    d = rs(.24, .32); n = n_(d); c = rs(.85, 1.2); return formants(noise(n), [([(0, 400 * c), (.45, 1500 * c), (1, 500 * c)], 700, 1), ([(0, 900), (.45, 3300 * c), (1, 1000)], 1200, .35)], .004) * curve([(0, 0), (.42, 1), (.6, .7), (1, 0)], n)
def human(d, f0, F1, F2, env, noi=.25, k=6): return voice(d, f0, [(F1, 130, 1), (F2, 170, .7), (2500, 260, .35), (3400, 350, .2)], env, k=k, sub=.12, noi=noi, jit=.018, drive=1.6, floor=.004, rough=(55, .25))
@son('blesse', 3, -15)
def _(i):
    f = [150, 165, 138][i]; d = [.34, .28, .42][i]; y = np.zeros(n_(.6)); add(y, human(d, [(0, f * 1.05), (.25, f * 1.45), (1, f * .8)], [(0, 480), (.3, 720), (1, 450)], [(0, 1050), (.3, 1250), (1, 950)], [(0, 0), (.08, 1), (.5, .6), (1, 0)]), .02); add(y, thump(85, .05), 0, .9); add(y, burst(.08, 200, 2000, .02), 0, .7); return y
@son('mort_joueur', 1, -14)
def _(i):
    y = np.zeros(n_(4.6)); add(y, human(1.0, [(0, 165), (.2, 215), (1, 82)], [(0, 520), (.2, 760), (1, 360)], [(0, 1100), (.2, 1250), (1, 800)], [(0, 0), (.06, 1), (.5, .55), (1, 0)], .4), 0, .8); add(y, thump(48, .3), .95, 2.2); add(y, burst(.3, 80, 900, .07), .95, 1.2)
    for k, (f, t) in enumerate([(220, 1.1), (207.65, 1.6), (174.61, 2.1), (146.83, 2.6)]): add(y, pad_note(f, 1.9, .03, 900), t, .55); add(y, pad_note(f / 2, 1.9, .03, 600), t, .5)
    add(y, thump(40, .5), 2.6, 1.6); return space(y, .3, 1.4, 1.6, 2500)

# --- interface : lames de bois et cristal, coherentes entre elles
def lame(f, d=.5, b=.12): return modes(d, [f, f * 2.0, f * 3.93, f * 9.2], [b, b * .5, b * .22, .008], [1, .18, .22, .06])
def cristal(f, d=1.6): return modes(d, [f, f * 1.003, f * 2.76, f * 5.4], [.5, .45, .18, .06], [.6, .5, .25, .12])
@son('clic', 2, -25)
def _(i): y = lame([660, 740][i], .12, .02); add(y, burst(.02, 1800, 7000, .003), 0, .25); return y
@son('ouvrir', 1, -22)
def _(i):
    y = np.zeros(n_(.7)); [add(y, lame(f), t, .5) for f, t in [(392, 0), (587, .05), (784, .1)]]; n = n_(.2); add(y, filt(noise(n), 800, 4000, 1) * curve([(0, 0), (.4, 1), (1, 0)], n), 0, .1); return y
@son('fermer', 1, -23)
def _(i): y = np.zeros(n_(.6)); [add(y, lame(f, .4, .08), t, .5) for f, t in [(587, 0), (392, .06)]]; add(y, thump(110, .03), .06, .3); return y
@son('cloche', 2, -13)
def _(i): # bronze : battant sec, partiels d'une vraie cloche, bourdon qui reste
    f = [523, 517][i]; y = np.zeros(n_(2.2)); add(y, modes(2.2, [f * .5, f, f * 1.19, f * 1.5, f * 2, f * 2.74, f * 4.07, f * 5.2], [.75, .55, .42, .3, .34, .16, .07, .04], [.35, .8, .5, .22, .6, .3, .18, .1]), 0); add(y, burst(.03, 2500, 9000, .004), 0, .5); add(y, thump(150, .02), 0, .4); return space(y, .12, .5, .5)
@son('piege', 2, -13)
def _(i): # machoires : ressort, claquement de fer, dents qui vibrent
    y = np.zeros(n_(.75)); f = rs(.93, 1.07); add(y, grains(.06, 14, 1500, 6000, (.001, .004), ((0, .2), (1, 1))), 0, .3); add(y, modes(.6, [310 * f, 742 * f, 1330 * f, 2210 * f, 3480 * f, 5200 * f], [.09, .07, .06, .045, .03, .02], [.8, 1, .8, .7, .5, .35]), .06, 1); add(y, burst(.03, 1200, 9000, .005), .06, 1); add(y, thump(85, .035), .06, 1.1); add(y, modes(.4, [980 * f, 2650 * f], [.06, .04], [.5, .4]), .13, .35); return y
@son('argent', 3, -20)
def _(i):
    y = np.zeros(n_(.8))
    for t in [0, .06, .13, .19][:3 + i % 2]: f = rs(2500, 3300); add(y, modes(.45, [f, f * 1.47, f * 2.09, f * 2.9], [.09, .07, .05, .03], [1, .8, .6, .4]), t + rs(0, .015), rs(.5, 1)); add(y, burst(.015, 4000, 14000, .002), t, .4)
    return y
@son('niveau', 1, -16)
def _(i):
    y = np.zeros(n_(3.2)); 
    for k, f in enumerate([293.66, 440, 587.33, 739.99, 880]): add(y, lame(f, .9, .25), k * .085, .55); add(y, cristal(f * 2), k * .085, .16)
    for f in [146.83, 293.66, 369.99, 440, 587.33]: add(y, pad_note(f, 1.7, .08, 2600), .42, .24)
    add(y, thump(62, .25), .42, 1.0); add(y, burst(1.2, 4000, 12000, .3, .01), .42, .06); return space(y, .25, 1.0, 1.2, 6000)
@son('competence', 1, -18)
def _(i):
    y = np.zeros(n_(2.2)); [add(y, cristal(f), t, .5) for f, t in [(587.33, 0), (880, .09), (1108.73, .18), (1318.5, .27)]]; [add(y, pad_note(f, 1.0, .12, 2200), .15, .25) for f in (293.66, 440, 554.37)]; return space(y, .28, .9, 1.0, 7000)
@son('objectif', 1, -17)
def _(i):
    y = np.zeros(n_(2.4)); [add(y, lame(f, .8, .22), t, .6) for f, t in [(392, 0), (523.25, .14), (659.25, .28), (783.99, .42)]]; [add(y, pad_note(f, 1.1, .05, 2400), .42, .22) for f in (261.63, 392, 659.25)]; add(y, thump(70, .15), .42, .7); return space(y, .22, .8, .9, 6000)
@son('alerte', 2, -14)
def _(i):  # coup de cuivres dissonant : un dinosaure t'a vu
    y = np.zeros(n_(2.6)); add(y, thump(44, .4, bend=2.5), 0, 2.4); add(y, burst(.3, 60, 700, .08), 0, 1.3)
    for f in [[73.42, 110, 155.56, 207.65, 311.13], [65.41, 98, 138.59, 196, 277.18]][i]: add(y, brass(f, 1.3), 0, .5)
    n = n_(1.1); add(y, sum(osc(curve([(0, f), (1, f * .94)], n)) for f in (1244, 1318, 1397)) * curve([(0, 0), (.05, 1), (1, 0)], n) * (1 + .5 * osc(17., n)), 0, .10); return space(np.tanh(y), .3, 1.2, 1.4, 3000)
@son('coeur', 1, -17)
def _(i): y = np.zeros(n_(.98)); [(add(y, thump(f, .06, bend=2.2), t, g), add(y, filt(burst(.1, 60, 420, .025), None, 500), t, g * .35)) for f, t, g in [(52, 0, 1.4), (62, .27, 1)]]; y[-1] = 1e-4; return np.tanh(y * 1.5)
@son('plouf', 3, -14)
def _(i):
    y = np.zeros(n_(1.7)); add(y, thump(65, .09, bend=2), 0, 1.3); n = n_(.9); add(y, filt(noise(n), 250, 5000, 1) * curve([(0, 0), (.03, 1), (.18, .45), (.4, .25), (1, 0)], n), 0, .9); add(y, drops(1.2, 150, 250, 3200, ((0, .5), (.25, 1), (1, .05))), .06, .5); add(y, bubble(130, .28, 1.3), .1, 1.0); return y
@son('nage', 4, -23)
def _(i):
    d = rs(.65, .8); n = n_(d); y = formants(noise(n), [([(0, 500), (.4, 1300), (1, 450)], 700, 1), (2600, 1500, .2)], .01) * curve([(0, 0), (.3, 1), (.55, .45), (1, 0)], n) * .9; y = np.concatenate([y, np.zeros(n_(.2))]); add(y, drops(d, 40, 300, 1900, ((0, .1), (.4, 1), (1, .1))), .05, 1.0 * np.abs(y).max()); return y
@son('tonnerre', 3, -13)
def _(i):
    d = [6.0, 5.0, 7.0][i]; n = n_(d); y = np.zeros(n)
    if i < 2:
        for k in range(26): t = rs(0, .55) ** 1.4; add(y, burst(.12, 250, 9000, .012), t, rs(.4, 1.2) * (1 - t))
        add(y, burst(.6, 90, 2500, .16, .002), .02, 1.6)
    e = np.zeros(n)
    for k in range(9): t = rs(0, d * .55); add(e, ad(n_(2.2), rs(.03, .2), rs(.35, .8)), t, rs(.35, 1) * (1 - t / d))
    rum = filt(noise(n), 28, 150, 1) * 2.4 + filt(noise(n), 100, 480, 1) * .7; y += rum * e * np.minimum(1, np.arange(n) / SR / .04) * curve([(0, 1), (.7, .6), (1, 0)], n); return space(np.tanh(y * .9), .4, 2.4, 2.0, 900)
@son('pas_geant', 3, -13)
def _(i):
    y = np.zeros(n_(1.5)); f = rs(.92, 1.08); add(y, thump(38 * f, .2, bend=2.4), 0, 2.4); add(y, thump(71 * f, .09, bend=2), .004, 1.5); add(y, burst(.4, 70, 800, .06, .003), 0, 1.4); add(y, grains(.7, 170, 300, 3200, (.001, .007), ((0, 1), (.3, .4), (1, 0))), .04, .35); return space(np.tanh(y * 1.2), .25, .9, .9, 900)

# --- dressage et montures
def os_(f, d, br=.12): # sifflet d'os : flute courte et nasale, souffle present, attaque qui decroche un peu
    n = n_(d); f = curve(f, n); t = np.arange(n) / SR; p = np.cumsum(f * (1 + .006 * np.sin(TAU * 6.2 * t) * np.clip((t - .12) / .2, 0, 1) - .05 * np.exp(-t / .012))) * TAU / SR
    y = np.sin(p) + .16 * np.sin(2 * p) + .10 * np.sin(3 * p); return (y * (1 + .05 * slow(n, 9)) + br * 4 * filt(noise(n), 1100, 6500, 1) * (.35 + .9 * np.exp(-t / .03))) * env(n, .012, min(.07, d * .35), .9, .2)
@son('sifflet', 2, -20)
def _(i): # rappel bref : deux notes, la seconde grimpe
    f = [1175, 1245][i]; y = np.zeros(n_(.55)); add(y, os_([(0, f * .97), (1, f)], .10), 0, .8); add(y, os_([(0, f * 1.18), (.35, f * 1.5), (1, f * 1.46)], .24), .135, 1.); return space(y, .16, .7, .8, 5200, .03, [(.21, .10)])
@son('sifflet_long', 2, -20)
def _(i): # ordre tenu : une longue note qui monte, retombe et se perd au loin
    f = [1046, 1110][i]; y = np.zeros(n_(1.15)); add(y, os_([(0, f), (.18, f * 1.32), (.62, f * 1.34), (.8, f * 1.6), (1, f * 1.12)], .92), 0, 1.); return space(y, .24, 1.1, 1.3, 4600, .04, [(.27, .16), (.52, .08)])
@son('bola', 3, -22)
def _(i): # un tour : trois pierres qui fendent l'air l'une apres l'autre, la corde ronfle
    d = .42; n = n_(d); y = np.zeros(n); f = [1., 1.09, .93][i]
    for k in range(3): m = n_(.17); add(y, formants(noise(m), [([(0, 330 * f), (.5, 820 * f), (1, 300 * f)], 360, 1), ([(0, 900), (.5, 1900 * f), (1, 800)], 900, .3)], .004) * curve([(0, 0), (.45, 1), (1, 0)], m), .02 + k * .115, .75 + .25 * (k == 1))
    return y + .035 * osc(curve([(0, 92 * f), (.5, 118 * f), (1, 95 * f)], n)) * curve([(0, 0), (.4, 1), (1, 0)], n)
@son('bola_prise', 2, -15)
def _(i): # la corde s'enroule de plus en plus vite, les pierres claquent, le noeud se serre
    y = np.zeros(n_(1.15)); t = 0.
    for k in range(6): m = n_(.12); add(y, formants(noise(m), [([(0, 500), (.5, 1500 + k * 180), (1, 600)], 600, 1)], .004) * curve([(0, 0), (.5, 1), (1, 0)], m), t, .34); t += .115 * .78 ** k
    for k, u in enumerate([.30, .37, .43]): f = rs(.9, 1.15); add(y, modes(.12, [780 * f, 1630 * f, 2950 * f], [.016, .010, .005], [1, .7, .4]), u, .75); add(y, thump(115 * f, .035), u, .7); add(y, burst(.03, 1500, 7500, .004), u, .4)
    m = n_(.34); add(y, filt(np.sign(np.sin(np.cumsum(curve([(0, 48), (1, 21)], m) * (1 + .2 * slow(m, 14))) * TAU / SR)) * .5 + .4 * noise(m), 260, 1500, 2) * curve([(0, 0), (.2, 1), (1, 0)], m), .50, .30); return space(y, .10, .3, .35)
@son('apprivoise', 1, -17)
def _(i): # petit motif : trois notes de bois, reponse tendre, une nappe chaude dessous
    y = np.zeros(n_(3.0))
    for f, t, g in [(293.66, 0, .55), (369.99, .15, .55), (440, .30, .6), (587.33, .52, .75), (493.88, .80, .5), (587.33, .95, .8)]: add(y, kalimba(f, 1.4), t, g); add(y, marimba(f / 2, .8), t, g * .35)
    add(y, flute(587.33, .85, .04), .95, .16); add(y, flute(739.99, .75, .04), 1.08, .10)
    for f in (146.83, 220, 293.66, 369.99): add(y, pad_note(f, 1.9, .25, 1700), .50, .20)
    return space(y, .24, 1.0, 1.1, 5000)
@son('selle', 2, -18)
def _(i): # le cuir tombe sur le dos, grince, la sangle file, la boucle se ferme
    y = np.zeros(n_(1.25)); f = [1, .94][i]; add(y, thump(82 * f, .07), 0, 1.3); add(y, burst(.14, 180, 1700, .035), 0, .9); add(y, thump(120 * f, .03), .09, .4); m = n_(.30)
    add(y, filt(np.sin(np.cumsum(curve([(0, 95), (.4, 150), (1, 70)], m) * (1 + .12 * slow(m, 22))) * TAU / SR) ** 7, 350, 2600, 2) * curve([(0, 0), (.25, 1), (1, 0)], m), .20, .8)
    m = n_(.20); add(y, filt(noise(m), 900, 4800, 1) * curve([(0, 0), (.3, .6), (.9, 1), (1, 0)], m), .52, .20); add(y, lame(1480 * f, .25, .05), .74, .30); add(y, lame(2210 * f, .2, .03), .77, .22); add(y, thump(150, .02), .74, .4); return space(y, .10, .3, .35)
@son('monter', 2, -19)
def _(i): # etrier, elan, poids qui s'assoit dans le cuir
    y = np.zeros(n_(.85)); f = [1, 1.07][i]; add(y, lame(1850 * f, .16, .03), 0, .22); m = n_(.24); add(y, filt(noise(m), 350, 2400, 1) * curve([(0, 0), (.6, 1), (1, 0)], m), .05, .24); add(y, thump(94 * f, .05), .31, 1.1); add(y, burst(.09, 250, 2100, .02), .31, .6); m = n_(.24)
    add(y, filt(np.sin(np.cumsum(curve([(0, 130), (1, 78)], m) * (1 + .12 * slow(m, 25))) * TAU / SR) ** 7, 380, 2600, 2) * curve([(0, 0), (.2, 1), (1, 0)], m), .36, .6); return space(y, .08, .25, .3)
def mache(d, pas_, k, f, lo, hi, os=0.): # bouchees : machoire sourde, matiere ecrasee, salive ; os : craquements
    y = np.zeros(n_(d))
    for j in range(k):
        t = j * pas_ + rs(0, pas_ * .12); g = 1 - j * .16; add(y, thump(f, .03 * (150 / f) ** .6), t, .8 * g); add(y, grains(pas_ * .5, 70, lo, hi, (.001, .006), ((0, .5), (.25, 1), (1, 0))), t, .5 * g); add(y, drops(pas_ * .35, 5, lo * .4, lo * 1.3), t + pas_ * .35, .22 * g)
        if os and j < 2: add(y, modes(.12, [f * 4.1, f * 9.3, f * 17], [.016, .009, .004], [1, .7, .5]), t + .02, os * g); add(y, burst(.03, 900, 5200, .005), t + .02, os * .6)
    return y
@son('mache_petit', 3, -23)
def _(i): return mache(.75, .15, 4, 260, 1500, 8000)
@son('mache', 3, -20)
def _(i): return mache(1.15, .31, 3, 120, 650, 4800, .35)
@son('mache_geant', 3, -16)
def _(i): return space(mache(1.7, .50, 3, 58, 300, 2900, .8), .15, .5, .5, 2200)
@son('bete_terre', 2, -14)
def _(i): # elle s'ecroule : souffle qui s'eteint, flanc qui tombe, poussiere
    y = np.zeros(n_(1.9)); f = [1, .9][i]; m = n_(.6); add(y, formants(noise(m), [([(0, 520 * f), (1, 260 * f)], 260, 1), ([(0, 1250), (1, 800)], 500, .3)], .01) * curve([(0, 0), (.15, 1), (1, 0)], m), 0, .55)
    add(y, thump(74 * f, .08), .34, .8); add(y, thump(46 * f, .17, bend=2.2), .52, 2.2); add(y, burst(.3, 80, 900, .05, .003), .52, 1.2); add(y, grains(.8, 150, 350, 3600, (.001, .007), ((0, 1), (.3, .4), (1, 0))), .55, .35); return space(np.tanh(y), .16, .6, .6, 2600)
@son('galop', 4, -17)
def _(i): # deux appuis rapproches dans la terre meuble
    y = np.zeros(n_(.42)); f = rs(.9, 1.12)
    for t, g in ((0, 1.), (.095 + rs(-.008, .008), .72)): add(y, thump(78 * f, .045, bend=2), t, 1.5 * g); add(y, burst(.09, 160, 1500, .018), t, .8 * g); add(y, grains(.16, 45, 700, 4200, (.001, .005)), t + .008, .28 * g)
    return y

# --- cris de dinosaures
def seqv(L, parts):
    y = np.zeros(n_(L)); [add(y, x, t, g) for x, t, g in parts]; return y
def clicks(d, r0, r1, f=1500):
    m = n_(d); ph = np.cumsum(curve([(0, r0), (1, r1)], m) * (1 + .15 * slow(m, 12))) / SR; tk = np.diff(np.floor(ph), prepend=0) > 0
    return signal.fftconvolve(tk * R.uniform(.6, 1, m), modes(.03, [f * .6, f, f * 1.9, f * 3.1], [.006, .005, .003, .002], [1, 1, .6, .4]))[:m] * curve([(0, .2), (.4, 1), (1, .5)], m)
@son('cri_petit', 4, -17)
def _(i):  # piaillements rauques et saccades (compsognathe)
    parts = []; t = 0.
    for k in range([3, 5, 2, 4][i]):
        d = rs(.07, .13) * (2.2 if i == 2 and k == 1 else 1); f = rs(1050, 1450); v = voice(d, [(0, f * .7), (.3, f * 1.35), (1, f * .75)], [([(0, 1700), (.4, 2900), (1, 1900)], 700, 1), (4600, 900, .6), (900, 400, .25)], [(0, 0), (.12, 1), (.6, .7), (1, 0)], k=3, sub=.35, noi=.5, rough=(95, .55), jit=.03, chaos=.03, drive=2.5); parts.append((v, t, rs(.7, 1))); t += d + rs(.03, .09)
    return space(seqv(t + .1, parts), .12, .3, .35, 5000)
@son('cri_raptor', 4, -12)
def _(i):  # claquements de gorge puis aboiements stridents qui se cassent
    parts = [(clicks([.38, .22, .5, .18][i], 22, 55, 1500), 0, .75)]; t = [.36, .2, .46, .16][i]
    for k in range([3, 2, 1, 4][i]):
        last = k == [2, 1, 0, 3][i]; d = rs(.13, .19) if not last else [.55, .8, 1.05, .34][i]; f = [430, 520, 610, 390][i] * rs(.93, 1.08); pk = 1.5 if not last else 1.95
        F = [([(0, 700), (.25, 1250), (1, 750)], 330, 1), ([(0, 1700), (.25, 2700), (1, 1900)], 600, .9), (3900, 800, .55), (330, 200, .3)]
        e = [(0, 0), (.06, 1), (.55, .8), (1, 0)]; v = voice(d, [(0, f * .8), (.18, f * pk), (.6, f * pk * .82), (1, f * .55)], F, e, k=7, sub=[(0, .2), (.5, .7), (1, 1.3)], noi=.55, rough=(68 + 9 * i, .6), jit=.03, chaos=.05, drive=3.4)
        g = voice(d, [(0, 105), (.3, 150), (1, 80)], [(420, 260, 1), (1100, 420, .7), (2300, 700, .35)], e, k=10, sub=.9, noi=.7, rough=(33, .5), jit=.05, drive=3); parts += [(v, t, 1.0), (g, t, .55)]; t += d * (1.02 if last else 1) + rs(.05, .09)
    if i in (0, 2): parts.append((clicks(.3, 48, 16, 1250), t - .05, .4))
    return space(seqv(t + .35, parts), .2, .7, .9, 4200, .03, ((.23, .1), (.41, .05)))
@son('cri_grand', 4, -11)
def _(i):  # carnotaure, allosaure : grondement qui eclate en hurlement rauque
    d = [1.7, 1.35, 2.0, 1.1][i]; f = [118, 138, 96, 155][i]; e = [(0, 0), (.1, .35), (.24, 1), (.6, .85), (.82, .35), (1, 0)]
    F = [([(0, 260), (.28, 640), (.7, 520), (1, 270)], 210, 1), ([(0, 800), (.28, 1350), (.7, 1080), (1, 760)], 330, .85), ([(0, 1900), (.3, 2500), (1, 1900)], 600, .5), (3600, 900, .3)]
    a = voice(d, [(0, f * .55), (.24, f * 1.5), (.5, f * 1.3), (1, f * .45)], F, e, k=9, sub=[(0, .9), (.3, .5), (1, 1.5)], noi=.55, rough=(29 + 4 * i, .6), jit=.035, chaos=.07, drive=3.6)
    b = voice(d, [(0, f * 2.4), (.25, f * 4.6), (.55, f * 3.9), (1, f * 2)], [([(0, 900), (.3, 1700), (1, 900)], 420, 1), (2900, 700, .7)], [(0, 0), (.2, .2), (.33, 1), (.6, .5), (.8, 0), (1, 0)], k=4, sub=.8, noi=.4, rough=(74, .7), jit=.03, chaos=.06, drive=3)
    n = n_(d); c = filt(noise(n), 60, 240, 1) * curve(e, n) * (1 + .7 * osc(23., n)); y = seqv(d + .1, [(a, 0, 1), (b, 0, [.42, .55, .25, .6][i]), (c / np.abs(c).max(), 0, .5)]); return space(np.tanh(y * 1.3), .3, 1.3, 1.5, 3200, .04, ((.31, .15), (.62, .08)))
@son('cri_trex', 3, -9.5)
def _(i):  # inspiration, grave enorme, barrissement dechire par-dessus, queue de grondements
    d = [2.5, 2.8, 2.2][i]; f = [62, 54, 70][i]; e = [(0, 0), (.05, .5), (.16, 1), (.55, .92), (.75, .5), (.9, .28), (1, 0)]
    a = voice(d, [(0, f * .6), (.16, f * 1.55), (.5, f * 1.3), (.75, f * .85), (1, f * .5)], [([(0, 170), (.18, 470), (.6, 390), (1, 180)], 170, 1), ([(0, 520), (.18, 980), (.6, 800), (1, 480)], 260, .95), ([(0, 1300), (.2, 1950), (1, 1200)], 480, .6), (2900, 900, .35)], e, k=[(0, 10), (.2, 16), (1, 8)], sub=[(0, 1.1), (.25, .7), (.7, 1.2), (1, 1.8)], noi=.6, rough=(24 + 3 * i, .5), jit=.04, chaos=.09, drive=4.2)
    p = [(0, 0), (.12, .15), (.2, 1), (.45, .75), (.62, .15), (.75, 0), (1, 0)]; g = [330, 285, 390][i]
    b = voice(d, [(0, g * .7), (.2, g * 1.7), (.35, g * 1.45), (.5, g * 1.6), (.7, g), (1, g * .7)], [([(0, 700), (.22, 1300), (.6, 950), (1, 600)], 300, 1), (2350, 560, .8), (3700, 800, .4)], p, k=5, sub=[(0, .3), (.4, .9), (1, 1.2)], noi=.45, rough=(61, .75), jit=.03, chaos=.08, drive=3.5)
    n = n_(d); r = filt(noise(n), 700, 5200, 1) * curve(e, n) * np.clip(pulses(np.maximum(6, curve([(0, 20), (.2, 46), (1, 17)], n) * (1 + .3 * slow(n, 14))), 3) + .35, 0, None)
    q = thump(36, .7, 2.4, .6); w = n_(.28); br = formants(noise(w), [([(0, 500), (1, 1100)], 500, 1)], .02) * curve([(0, 0), (.8, 1), (1, 0)], w); t = [.26, 0, 0][i]
    m = n_(1.3); tail = voice(1.3, [(0, 34), (1, 19)], [(210, 140, 1), (560, 260, .6), (1300, 500, .3)], [(0, 0), (.2, 1), (1, 0)], k=20, sub=1, noi=.6, jit=.08, chaos=.1, drive=3)
    y = seqv(t + d + 1.0, [(a, t, 1), (b, t, [.6, .45, .7][i]), (r / np.abs(r).max(), t, .42), (q, t + .1 * d, .8), (tail, t + d * .8, .33)]); br /= np.abs(br).max()
    if i == 0: add(y, br, 0, .16)
    return space(np.tanh(y * 1.6), .34, 1.9, 2.2, 2600, .05, ((.42, .2), (.87, .11), (1.4, .06)))
@son('cri_quad', 4, -13)
def _(i):  # mugissements : tube resonant cuivre (parasaurolophus) ou beuglement profond (triceratops)
    d = [1.9, 1.5, 2.3, 1.2][i]; f = [98, 128, 66, 150][i]; horn = i in (0, 1)
    c = [(0, f * .82), (.15, f), (.5, f * 1.12), (.75, f * 1.02), (1, f * .7)] if i != 1 else [(0, f), (.3, f * .95), (.42, f * 1.5), (.8, f * 1.42), (1, f * 1.0)]
    F = [([(0, 250), (.4, 420), (1, 260)], 130, 1), ([(0, 700), (.4, 960), (1, 640)], 210, .75), (1650, 380, .4), (2600, 600, .2)]; e = [(0, 0), (.12, .8), (.4, 1), (.75, .75), (1, 0)]
    a = voice(d, c, F, e, k=7 if horn else 10, sub=.18 if horn else .8, noi=.14 if horn else .4, rough=(21 + 5 * i, .2 if horn else .5), jit=.012 if horn else .03, chaos=0 if horn else .04, drive=2.4 if horn else 3.2)
    b = voice(d, [(t, v * 1.5) for t, v in c], [(620, 200, 1), (1250, 260, .6)], e, k=5, sub=.1, noi=.1, jit=.015, drive=1.6); w = n_(.4); s = filt(noise(w), 300, 2400, 1) * curve([(0, 1), (1, 0)], w); s /= np.abs(s).max()
    return space(seqv(d + .3, [(a, 0, 1), (b, 0, .3 if horn else .1), (s, d * .86, .16)]), .32, 1.6, 1.8, 2400, .04, ((.36, .13), (.75, .07)))
@son('cri_vol', 4, -13)
def _(i):  # strident, dechire, plonge a la fin
    d = [1.0, .75, 1.3, .55][i]; f = [1500, 1750, 1300, 1950][i]; e = [(0, 0), (.05, 1), (.5, .85), (.8, .45), (1, 0)]
    a = voice(d, [(0, f * .75), (.1, f * 1.4), (.5, f * 1.25), (1, f * .62)], [([(0, 2200), (.15, 3300), (1, 1900)], 800, 1), ([(0, 4200), (.2, 5400), (1, 3800)], 1200, .7), (1250, 500, .4)], e, k=2.6, sub=[(0, .3), (.5, .8), (1, 1.4)], noi=.6, rough=(82 + 11 * i, .7), jit=.022, chaos=.035, drive=3)
    b = voice(d, [(0, f * .3), (.12, f * .5), (1, f * .24)], [(1100, 500, 1), (2400, 700, .6)], e, k=6, sub=.8, noi=.6, rough=(46, .6), jit=.03, chaos=.06, drive=3); y = seqv(d + .45, [(a, 0, 1), (b, 0, .5)])
    if i in (1, 3): add(y, a[:n_(.24)] * np.linspace(1, 0, n_(.24)), d + .06, .7)
    return space(y, .28, 1.3, 1.5, 4200, .05, ((.29, .16), (.58, .09)))
@son('cri_mer', 4, -14)
def _(i):  # chant grave etouffe par l'eau, claquements lointains, bulles
    d = [2.6, 2.0, 3.0, 1.6][i]; f = [58, 74, 48, 88][i]; e = [(0, 0), (.2, .8), (.45, 1), (.75, .6), (1, 0)]; c = [[(0, f), (.4, f * 1.9), (1, f * .8)], [(0, f * 1.7), (.6, f * .9), (1, f * 1.2)], [(0, f), (.3, f * 1.2), (.6, f * 2.1), (1, f * .9)], [(0, f * 1.3), (1, f * .65)]][i]
    a = voice(d, c, [([(0, 190), (.45, 400), (1, 170)], 140, 1), ([(0, 480), (.45, 780), (1, 450)], 200, .6), (1300, 400, .16)], e, k=11, sub=.9, noi=.3, rough=(17 + 3 * i, .5), jit=.025, chaos=.03, drive=3)
    n = n_(d); b = osc(curve([(t, v * 4) for t, v in c], n)) * curve(e, n); y = seqv(d + .5, [(a, 0, 1), (b, 0, .2), (clicks(.7, 13, 30, 700), d * .35, .3), (drops(d, 26, 160, 700), .1, .3)]); return space(filt(y, 35, 1500, 2), .55, 2.2, 2.2, 800, .05, ((.5, .2),))
@son('cri_siffle', 3, -15)
def _(i):  # serpents, crocodiles, varans : sifflement gras qui monte, gonfle, puis se vide avec un raclement de gorge
    d = [1.3, .8, 1.7][i]; n = n_(d); e = curve([(0, 0), (.12, .55), (.35, 1), (.7, .75), (1, 0)], n)
    h = formants(noise(n), [([(0, 2600), (.35, 4300), (1, 3000)], 1500, 1), ([(0, 6200), (.4, 8200), (1, 6400)], 2200, .55), (1300, 700, .3)], .03) * e * (1 + .35 * np.clip(slow(n, 26), -1, 2))
    g = voice(d, [(0, 62), (.3, 88), (1, 48)], [(300, 200, 1), (820, 300, .6), (1900, 600, .3)], [(0, 0), (.25, 1), (.7, .6), (1, 0)], k=16, sub=1, noi=.7, rough=(27, .6), jit=.06, chaos=.08, drive=3)
    return space(seqv(d + .1, [(h / np.abs(h).max(), 0, 1), (g, 0, [.35, .2, .6][i])]), .16, .6, .7, 5200)
@son('cri_insecte', 3, -16)
def _(i):  # insectes, araignees, crabes : stridulation seche et claquements de chitine
    d = [.9, .5, 1.3][i]; n = n_(d); f = [2900, 3500, 2300][i]; r = curve([(0, 38), (.4, 74), (1, 46)], n) * (1 + .1 * slow(n, 9)); am = pulses(r, 3); am = (am - am.min()) / np.ptp(am)
    c = (osc(f * (1 + .02 * slow(n, 30)), n) + .6 * osc(f * 1.52, n) + .5 * filt(noise(n), 2500, 9000, 1)) * am * curve([(0, 0), (.1, 1), (.75, .7), (1, 0)], n)
    k = clicks(d, 14, 36, 2600); return space(seqv(d + .2, [(c / np.abs(c).max(), 0, .8), (k / np.abs(k).max(), 0, .7), (clicks(.12, 60, 90, 1900), d * .8, .5)]), .14, .4, .5, 7000)
@son('cri_fauve', 3, -11.5)
def _(i):  # mammiferes et synapsides : feulement grave qui s'ouvre en rugissement rauque
    d = [1.5, 1.1, 2.0][i]; f = [88, 112, 70][i]; e = [(0, 0), (.14, .5), (.32, 1), (.65, .8), (.85, .3), (1, 0)]
    a = voice(d, [(0, f * .7), (.3, f * 1.7), (.6, f * 1.4), (1, f * .6)], [([(0, 380), (.32, 760), (1, 360)], 240, 1), ([(0, 1050), (.32, 1500), (1, 950)], 340, .8), (2700, 700, .45)], e, k=11, sub=[(0, 1), (.3, .5), (1, 1.4)], noi=.75, rough=(35 + 4 * i, .65), jit=.04, chaos=.08, drive=3.6)
    n = n_(d); h = filt(noise(n), 1500, 6500, 1) * curve([(0, 0), (.25, .8), (.4, 1), (.8, .3), (1, 0)], n)
    return space(seqv(d + .1, [(a, 0, 1), (h / np.abs(h).max(), 0, .22)]), .26, 1.1, 1.2, 3400, .03, ((.27, .1),))
@son('souffle', 2, -12)
def _(i):  # jet de givre ou de braise : rafale large, grondante, qui crepite
    d = 1.6; n = n_(d); e = curve([(0, 0), (.05, 1), (.6, .85), (1, 0)], n); a = filt(noise(n), 180, 2600, 1) * (1 + .4 * slow(n, 18)); b = filt(noise(n), 2500, 11000, 1) * (.6 + .4 * np.clip(slow(n, 40), -1, 2))
    y = (a / a.std() + b / b.std() * [.55, .8][i]) * e; add(y, grains(1.4, 220, 900, 6000, (.001, .005), ((0, 1), (.7, 1), (1, 0))), .05, 1.6); return space(y / np.abs(y).max(), .2, .7, .8, 4000)
@son('bruisse', 3, -19)
def _(i):  # froissement d'herbes ou de feuilles : une bete bouge, tout pres
    d = [.8, .5, 1.1][i]; y = grains(d, int(520 * d), 1800, 9000, (.001, .004), [((0, .2), (.3, 1), (.5, .3), (.75, .9), (1, 0)), ((0, 1), (.4, .6), (1, 0)), ((0, .1), (.5, 1), (1, 0))][i], .8); m = n_(d)
    z = filt(noise(m), 1200, 6000, 1) * np.clip(slow(m, 7), 0, 2) * curve([(0, 0), (.3, 1), (1, 0)], m); add(y, z / (np.abs(z).max() + 1e-9), 0, .5 * np.abs(y).max()); return space(y, .1, .3, .3, 6000)
# --- oiseaux
def chirp(d, f0, a=.15, tr=0, trd=0, h=.12):
    n = n_(d); f = curve(f0, n); 
    if tr: f = f * (1 + trd * osc(float(tr), n))
    p = np.cumsum(f) * TAU / SR; return (np.sin(p) + h * np.sin(2 * p)) * curve([(0, 0), (a, 1), (.7, .8), (1, 0)], n)
@son('oiseau_2', 1, -21)
def _(i): return space(seqv(1.5, [(chirp(.09, [(0, 4200), (1, 3300)]), 0, .8), (chirp(.09, [(0, 4300), (1, 3400)]), .14, .9), (chirp(.42, 3900, .1, 27, .13), .3, .8), (chirp(.16, [(0, 3000), (.5, 5000), (1, 4300)]), .82, 1), (chirp(.14, [(0, 5000), (1, 2900)]), 1.02, .7)]), .15, .6, .6, 7000)
@son('oiseau_1', 1, -20)
def _(i):  # mouette, rapace
    v = lambda d, f: voice(d, [(0, f * .8), (.2, f * 1.3), (.6, f * 1.15), (1, f * .7)], [([(0, 1500), (.3, 2500), (1, 1500)], 700, 1), (3900, 900, .5)], [(0, 0), (.15, 1), (.7, .7), (1, 0)], k=3.5, sub=.12, noi=.15, rough=(60, .2), jit=.012, drive=1.8); return space(seqv(2.1, [(v(.55, 900), 0, 1), (v(.3, 980), .72, .85), (v(.28, 960), 1.1, .8), (v(.26, 930), 1.45, .65)]), .2, .9, .9, 5000)
@son('oiseau_3', 1, -20)
def _(i):  # corbeau, perroquet
    v = lambda d, f: voice(d, [(0, f), (.3, f * 1.12), (1, f * .85)], [([(0, 1000), (.4, 1450), (1, 1050)], 380, 1), (2500, 600, .7), (650, 250, .3)], [(0, 0), (.1, 1), (.65, .8), (1, 0)], k=9, sub=.6, noi=.5, rough=(72, .55), jit=.03, chaos=.04, drive=2.6); return space(seqv(1.7, [(v(.3, 390), 0, 1), (v(.28, 380), .48, .9), (v(.4, 370), .92, .95)]), .2, .8, .8, 4000)
@son('oiseau_4', 1, -20)
def _(i):  # chouette
    h = lambda d, f: chirp(d, [(0, f * .94), (.3, f), (1, f * .93)], .25, 6, .008, .18); return space(seqv(3.0, [(h(.42, 392), 0, 1), (h(.13, 385), .85, .6), (h(.13, 385), 1.08, .6), (h(.85, 390), 1.32, 1)]), .4, 1.5, 1.5, 2500)
@son('dodo', 3, -19)
def _(i):  # gloussement nasillard un peu ridicule
    parts = []; t = 0
    for k in range([2, 3, 1][i]): d = [.16, .12, .42][i]; f = rs(260, 320); parts.append((voice(d, [(0, f * .85), (.3, f * 1.35), (1, f * .8)], [([(0, 450), (.4, 850), (1, 500)], 180, 1), ([(0, 1100), (.4, 1500), (1, 1000)], 230, .8), (2600, 400, .3)], [(0, 0), (.15, 1), (.6, .7), (1, 0)], k=7, sub=.15, noi=.12, rough=(38, .3), jit=.02, drive=1.8), t, 1)); t += d + .07
    return space(seqv(t + .1, parts), .1, .3, .35, 4500)

# ---------------------------------------------------------------- ambiances (stereo, periodiques par construction)
def cshape(x, g):
    """filtre circulaire : g(f) -> gain"""
    f = np.fft.rfftfreq(x.shape[-1], 1 / SR); return np.fft.irfft(np.fft.rfft(x) * g(np.maximum(f, 1.)), x.shape[-1])
def band(lo, hi, o=2): return lambda f: 1 / np.sqrt(1 + (lo / f) ** (2 * o)) / np.sqrt(1 + (f / hi) ** (2 * o))
def cn(N, lo, hi, tilt=0., o=2):
    y = cshape(R.standard_normal((2, N)), lambda f: band(lo, hi, o)(f) * (f / 1000) ** (-tilt)); return y / y.std()
def cslow(N, cyc, p=1.0):
    """gain aleatoire lent periodique 0..1 (cyc = nombre d'ondulations)"""
    t = np.arange(N) / N; y = sum(np.cos(TAU * (k * t + rs(0, 1))) * rs(.3, 1) for k in range(1, cyc + 1)); y = (y - y.min()) / np.ptp(y); return y ** p
def cadd(buf, x, t, g=1., pan=0.):
    N = buf.shape[1]; i = int(t * SR) % N; a = (pan + 1) * np.pi / 4
    if len(x) > N: x = x[:N]
    e = min(N - i, len(x)); 
    for c, k in ((0, np.cos(a)), (1, np.sin(a))): buf[c, i:i + e] += g * k * x[:e]; buf[c, :len(x) - e] += g * k * x[e:]
def crev(buf, dec=1.5, lp=3500, pre=.02, hp=150):
    N = buf.shape[1]; m = min(N, n_(dec * 1.6)); t = np.arange(m) / SR; ir = np.zeros((2, N)); ir[:, :m] = R.standard_normal((2, m)) * np.exp(-t * 6.9 / dec) * np.minimum(1, t / .012); ir = np.roll(ir, n_(pre), 1); ir = cshape(ir, band(hp, lp, 1)); ir /= np.sqrt((ir ** 2).sum(1, keepdims=True)); return np.fft.irfft(np.fft.rfft(buf) * np.fft.rfft(ir), N)
A = {}
def amb(nom, d, db):
    def deco(f): A['amb_' + nom] = (d, db, f); return f
    return deco
def birds(buf, d, count, kinds, g=(.05, .3)):
    for _ in range(count):
        t = rs(0, d); p = rs(-.9, .9); v = rs(*g); k = kinds[R.integers(len(kinds))]; f = rs(2600, 4600)
        if k == 'trille': x = chirp(rs(.4, .9), f, .1, rs(16, 30), rs(.06, .14)); cadd(buf, x, t, v, p)
        elif k == 'pip':
            for j in range(R.integers(2, 6)): cadd(buf, chirp(rs(.06, .1), [(0, f * 1.2), (1, f * .85)]), t + j * rs(.13, .16), v, p)
        elif k == 'phrase':
            tt = t
            for j in range(R.integers(3, 7)): dd = rs(.08, .28); a, b, c = f * rs(.7, 1.3), f * rs(.7, 1.4), f * rs(.7, 1.3); cadd(buf, chirp(dd, [(0, a), (.5, b), (1, c)]), tt, v, p); tt += dd + rs(.02, .1)
        elif k == 'coucou': [cadd(buf, chirp(.26, q, .2, 0, 0, .1), t + s, v, p) for q, s in ((660, 0), (523, .38))]
        elif k == 'singe':
            for j in range(R.integers(4, 9)): q = rs(420, 520); cadd(buf, voice(.17, [(0, q), (.5, q * 1.7), (1, q)], [(900, 350, 1), (1800, 500, .5)], [(0, 0), (.3, 1), (1, 0)], k=5, sub=.1, noi=.2, drive=1.6), t + j * .24, v, p)
        elif k == 'grenouille':
            q = rs(170, 420)
            for j in range(R.integers(2, 6)): cadd(buf, voice(.2, q, [(q * 3, 250, 1), (1900, 400, .5)], [(0, 0), (.2, 1), (.8, .8), (1, 0)], k=8, sub=.2, noi=.1, rough=(48, .8), drive=1.8), t + j * .32, v, p)
def crick(buf, d, f, rate, n3, g, pan, ph=0):
    """grillon : salves de n3 impulsions, un nombre entier de salves par boucle"""
    c = round(d * rate); y = np.zeros(n_(n3 * .022 + .02))
    for j in range(n3): t = T(.017); add(y, np.sin(TAU * f * t) * np.sin(np.pi * t / .017) ** 1.5, j * .022, .6 + .4 * j / n3)
    e = cslow(1000, 5); 
    for k in range(c):
        l = e[int(k / c * 1000)]
        if l > .18: cadd(buf, y, (k + ph + rs(-.03, .03)) * d / c, g * l, pan)
@amb('foret', 42, -29)
def _(d, N):
    y = cn(N, 250, 2200, .5) * (.06 + .16 * cslow(N, 9, 1.6)) + cn(N, 2500, 8000) * (.008 + .035 * cslow(N, 11, 2)); b = np.zeros((2, N)); birds(b, d, 34, ['trille', 'pip', 'phrase', 'phrase', 'pip', 'coucou'], (.03, .26)); crick(b, d, 5200, .9, 9, .015, .5); return y * .6 + b * .55 + crev(b, 1.6, 5000) * .4
@amb('nuit', 40, -30)
def _(d, N):
    y = cn(N, 120, 900, .5) * (.05 + .08 * cslow(N, 6, 1.5)); b = np.zeros((2, N))
    for f, r, n3, g, p in [(4150, 1.9, 3, .16, -.7), (4420, 2.3, 3, .12, .6), (4800, 1.45, 4, .09, .15), (3850, 2.7, 2, .06, -.2), (6100, 5.5, 2, .025, .85)]: crick(b, d, f, r, n3, g, p, rs(0, 1))
    birds(b, d, 3, ['grenouille'], (.03, .07)); owl = lambda q: chirp(.5, [(0, q * .94), (.3, q), (1, q * .92)], .25, 6, .008, .15); [cadd(b, owl(370), t, .12, -.5) for t in (9, 9.9)]; [cadd(b, owl(340), t, .07, .7) for t in (27, 27.9, 28.3)]; return y + b * .8 + crev(b, 2.2, 5000) * .35
@amb('jungle', 44, -28)
def _(d, N):
    y = cn(N, 200, 1500, .5) * (.07 + .08 * cslow(N, 7)); ins = cn(N, 5200, 7600, 0, 4) * (.02 + .07 * cslow(N, 6, 1.5)) * (1 + .6 * np.sin(TAU * round(d * 31) * np.arange(N) / N)); b = np.zeros((2, N))
    birds(b, d, 26, ['phrase', 'trille', 'pip', 'singe', 'grenouille', 'phrase'], (.03, .2)); crick(b, d, 4700, 3.1, 3, .05, -.8); [cadd(b, bubble(rs(700, 1600), .08, .5), rs(0, d), rs(.03, .12), rs(-1, 1)) for _ in range(70)]; return y + ins + b * .65 + crev(b, 2.0, 4000) * .5
def wind(N, d, f0, f1, cyc, whistle):
    """vent : bandes de bruit fondues entre elles par des rafales"""
    g = cslow(N, cyc, 1.4); y = np.zeros((2, N)); fs = np.geomspace(f0, f1, 7)
    for j, f in enumerate(fs): w = np.exp(-((g * 6 - j) / 1.6) ** 2); y += cn(N, f * .72, f * 1.38, 0, 2) * w * (.25 + g) * .3
    if whistle:
        for f in (f1 * 1.25, f1 * 1.9): y += cn(N, f * .985, f * 1.015, 0, 4) * cslow(N, cyc + 3, 4) * whistle
    return y + cn(N, 40, 160) * (.1 + .25 * g)
@amb('vent', 40, -28)
def _(d, N): return wind(N, d, 170, 900, 9, .05) + cn(N, 4000, 11000) * .05 * cslow(N, 13, 3)
@amb('neige', 40, -29)
def _(d, N): return wind(N, d, 260, 1500, 8, .10)
@amb('mer', 48, -26)
def _(d, N):
    y = cn(N, 60, 500, .4) * .16; t = np.arange(N) / N
    for k in range(6):  # une vague : montee sourde, deferlement, retrait sur le sable
        u = ((t - (k + rs(-.12, .12)) / 6) % 1) * d; a = rs(.7, 1); p = rs(-.5, .5); pan = np.array([[np.cos((p + 1) * np.pi / 4)], [np.sin((p + 1) * np.pi / 4)]]) * 1.3
        sw = np.exp(-((u - 2.6) / 1.1) ** 2); cr = np.where(u < 3, np.exp(-((u - 3) / .45) ** 2), np.exp(-(u - 3) / 1.3)); wa = np.where(u < 4, np.exp(-((u - 4) / .8) ** 2), np.exp(-(u - 4) / 2.0)); y += a * pan * (cn(N, 60, 350) * sw * .45 + cn(N, 250, 3200, .4) * cr * .5 + cn(N, 2500, 9000) * wa * .12)
    b = np.zeros((2, N)); [cadd(b, voice(.5, [(0, 820), (.25, 1200), (1, 680)], [(2000, 800, 1), (3700, 900, .4)], [(0, 0), (.2, 1), (1, 0)], k=3, sub=.1, noi=.1, drive=1.5), t0, .05, p) for t0, p in ((11, -.6), (11.8, -.6), (31, .7))]; return y + b + crev(b, 2, 4000) * .6
@amb('sous_eau', 40, -25)
def _(d, N):
    y = cn(N, 45, 240, .6) * (.3 + .2 * cslow(N, 7)) + cn(N, 250, 700, .5) * .07 * cslow(N, 10, 1.5); b = np.zeros((2, N))
    for _ in range(26):
        t = rs(0, d); p = rs(-.8, .8); f = rs(220, 800)
        for j in range(R.integers(3, 14)): cadd(b, bubble(f * rs(.8, 1.4), rs(.04, .11), .7), t + j * rs(.05, .1), rs(.03, .16), p)
    t = np.arange(N) / N; dr = sum(np.sin(TAU * round(f * d) * t + rs(0, 6)) * cslow(N, 5) * .06 for f in (55, 82.4, 110, 164.8)); return y + b * .7 + crev(b, 2.5, 900) * .8 + dr
@amb('volcan', 42, -26)
def _(d, N):
    y = cn(N, 28, 120, .3) * (.3 + .35 * cslow(N, 8, 1.4)) + cn(N, 120, 600, .6) * (.05 + .1 * cslow(N, 9, 2)) + cn(N, 2500, 9000) * .06 * cslow(N, 7, 4); b = np.zeros((2, N))
    for _ in range(60): cadd(b, thump(rs(70, 190), rs(.03, .08), bend=-1.2) + 0, rs(0, d), rs(.08, .4), rs(-.8, .8))
    for t in (7, 19.5, 33): cadd(b, filt(noise(n_(3)), 35, 300, 1) * ad(n_(3), .08, .7), t, 1.1, rs(-.5, .5))
    g = grains(d - .1, 420, 900, 6000, (.0006, .003), ((0, 1), (1, 1))); cadd(b, g, 0, .12, .2); return y + b + crev(b, 2, 900) * .4
@amb('pluie', 36, -25)
def _(d, N):
    y = cn(N, 900, 11000, .25) * (.2 + .05 * cslow(N, 8)) + cn(N, 150, 900, .3) * .06; b = np.zeros((2, N))
    for _ in range(1500): k = rs(.0006, .003); m = n_(k * 6); tt = np.arange(m) / SR; cadd(b, np.sin(TAU * np.exp(rs(np.log(900), np.log(6500))) * tt) * np.exp(-tt / k), rs(0, d), rs(.05, .5) ** 1.5, rs(-1, 1))
    for _ in range(170): cadd(b, bubble(rs(500, 1900), rs(.02, .06), .7), rs(0, d), rs(.04, .16), rs(-1, 1))
    return y + b * .7
@amb('feu', 24, -24)
def _(d, N):
    y = cn(N, 70, 420, .5) * (.12 + .14 * cslow(N, 40, 1.3)) + cn(N, 500, 3500, .4) * (.03 + .05 * cslow(N, 60, 2)); b = np.zeros((2, N))
    for _ in range(330): cadd(b, burst(.02, rs(900, 2500), rs(4500, 12000), rs(.0006, .003)), rs(0, d), rs(.1, .9) ** 2.2, 0)
    for _ in range(9):
        t = rs(0, d); cadd(b, burst(.09, 500, 7000, .008), t, .8, 0); [cadd(b, burst(.02, 2000, 9000, .002), t + rs(.02, .4), rs(.1, .4), 0) for _ in range(9)]
    return y + b * .55
@amb('cristal', 40, -30)
def _(d, N):
    t = np.arange(N) / N; y = cn(N, 200, 900, .5) * .04 + cn(N, 5000, 9000) * .012 * cslow(N, 9, 2)
    for f in (146.83, 220, 293.66, 440, 554.37, 659.25, 880, 1108.73): 
        for c in (0, 1): y[c] += np.sin(TAU * round((f + rs(-.6, .6)) * d) * t + rs(0, 6)) * cslow(N, 5, 1.8) * .07 * (300 / (f + 200)) ** .5
    b = np.zeros((2, N)); [cadd(b, cristal([1174.66, 1318.5, 1479.98, 1760, 2217.5, 2637][R.integers(6)]), rs(0, d), rs(.02, .1), rs(-.9, .9)) for _ in range(38)]; return y + b * .6 + crev(b, 3.5, 7000) * .7

# ---------------------------------------------------------------- instruments
NOM = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
def hz(s):
    k = NOM[s[0]] + s.count('#') - s[1:].count('b'); return 440 * 2 ** ((k + 12 * (int(s[-1]) + 1) - 69) / 12)
def additive(f, d, amps, det=0.0):
    t = T(d); y = np.zeros(len(t))
    for k, a in enumerate(amps, 1):
        if f * k > 15000: break
        y += a * np.sin(TAU * f * k * (1 + det * k * k) * t + rs(0, 6))
    return y
def env(n, a, r, s=1.0, dec=.3):
    t = np.arange(n) / SR; e = np.minimum(1, t / a) * (s + (1 - s) * np.exp(-t / dec)); m = min(n, n_(r)); e[-m:] *= .5 + .5 * np.cos(np.linspace(0, np.pi, m)); return e
def pad_note(f, d, a=.6, cut=1400):
    """nappe : trois voix de cordes desaccordees, harmoniques en 1/k filtrees"""
    y = 0; n = n_(d); 
    for c in (-.0035, .0004, .0041): am = [1 / k / (1 + (f * k / cut) ** 2) for k in range(1, 25)]; y = y + additive(f * (1 + c), d, am)
    return y * env(n, a, min(d * .45, max(.25, a)), .85) * .35
def brass(f, d):
    n = n_(d); t = np.arange(n) / SR; b = 1.2 + 5.5 * np.exp(-t / (d * .45)) * np.minimum(1, t / .05); y = 0
    for c in (-.003, .003): y = y + pulses(np.full(n, f * (1 + c)) * (1 + .003 * np.sin(TAU * 5 * t)), b) - .2
    y = filt(y, max(60, f * .8), 3200, 1); return y * env(n, .025, d * .4, .6, .4) / (np.abs(y).max() + 1e-9)
def harp(f, d=2.2):
    n = n_(d); t = np.arange(n) / SR; y = sum(np.sin(np.pi * k * .22) / k ** 1.15 * np.sin(TAU * f * k * (1 + .00008 * k * k) * t) * np.exp(-t * (1.6 + .55 * k * (f / 300) ** .5)) for k in range(1, 18) if f * k < 15000)
    return y * np.minimum(1, t / .0015) * env(n, .001, .2)
def guitar(f, d=1.6): y = harp(f, d); add(y, burst(.03, 1200, 5000, .005), 0, .10); return y + .35 * filt(y, 90, 280, 1)
def kalimba(f, d=1.6): return modes(d, [f, f * 2.0, f * 5.4, f * 9.1], [.55, .18, .05, .015], [1, .12, .16, .08]) * env(n_(d), .001, .15)
def marimba(f, d=.9): return modes(d, [f, f * 3.95, f * 9.6], [.24, .06, .015], [1, .2, .1]) * env(n_(d), .001, .1)
def flute(f, d, br=.05):
    n = n_(d); t = np.arange(n) / SR; vib = 1 + .0055 * np.sin(TAU * 5.1 * t + rs(0, 6)) * np.clip((t - .22) / .4, 0, 1) - .012 * np.exp(-t / .03); p = np.cumsum(f * vib) * TAU / SR
    y = np.sin(p) + .3 * np.sin(2 * p) + .12 * np.sin(3 * p) + .04 * np.sin(4 * p); return (y * (1 + .06 * slow(n, 6)) + br * 6 * filt(noise(n), f * .9, min(f * 3, 9000), 1) * (.5 + np.exp(-t / .05))) * env(n, .055, min(.16, d * .4), .82, .25)
def whistle(f, d): n = n_(d); t = np.arange(n) / SR; p = np.cumsum(f * (1 + .008 * np.sin(TAU * 5.6 * t) * np.clip((t - .15) / .3, 0, 1) - .03 * np.exp(-t / .025))) * TAU / SR; return (np.sin(p) + .06 * np.sin(2 * p) + .25 * filt(noise(n), f * .85, f * 1.2, 1)) * env(n, .03, min(.1, d * .4), .85)
def cello(f, d, a=.12): n = n_(d); t = np.arange(n) / SR; y = pulses(f * (1 + .004 * np.sin(TAU * 5.3 * t) * np.clip(t / .5, 0, 1)), 5.) - .2; return formants(y, [(260, 200, .8), (550, 300, .7), (1100, 500, .5), (2300, 800, .25)], .08) * env(n, a, min(.3, d * .4), .9)
def spic(f, d=.13): n = n_(d + .08); y = additive(f, d + .08, [1 / k ** .9 / (1 + (f * k / 2600) ** 2) for k in range(1, 30)]) + additive(f * 1.004, d + .08, [1 / k / (1 + (f * k / 2200) ** 2) for k in range(1, 30)]); y *= ad(n, .005, d * .55); add(y, burst(.02, 900, 5000, .004), 0, .5); return y * .5
def bass(f, d): n = n_(d); return np.tanh(1.3 * additive(f, d, [1, .45, .2, .08])) * env(n, .008, min(.12, d * .3), .55, .3)
def taiko(f=62, d=.22, g=1.): y = thump(f, d, 1.3, 1.8) * 1.6; add(y, burst(.12, 150, 1400, .022), 0, .9); add(y, thump(f * 2.3, d * .3), 0, .5); return np.tanh(y * g)
def tom(f): y = thump(f, .13, .7, 1.4); add(y, burst(.05, 400, 3500, .009), 0, .5); return y
def rim(): return modes(.12, [820, 1720, 2650], [.014, .009, .005], [1, .8, .4]) + np.pad(burst(.03, 1500, 8000, .004), (0, n_(.12) - n_(.03)))
def shaker(g=.03): n = n_(.1); return filt(noise(n), 4500, 12000, 1) * curve([(0, 0), (.25, 1), (1, 0)], n) * 1.0
def cymb(d=2.0, rev=False): n = n_(d); y = filt(noise(n), 3000, 14000, 1) * np.exp(-np.arange(n) / SR / (d * .28)); return y[::-1] * np.linspace(0, 1, n) if rev else y
def skin(): y = thump(98, .09, .5, 1.5); add(y, burst(.05, 600, 5000, .012), 0, .35); return y

class Mix:
    """tampon stereo circulaire : ce qui deborde de la fin revient au debut"""
    def __init__(s, bpm, bars, beats=4): s.b = 60 / bpm; s.bt = beats; s.d = bars * beats * s.b; s.N = n_(s.d); s.dry = np.zeros((2, s.N)); s.wet = np.zeros((2, s.N)); s.c = {}
    def put(s, x, beat, g=1., pan=0., rev=.25): cadd(s.dry, x, beat * s.b, g, pan); cadd(s.wet, x, beat * s.b, g * rev, pan * .6)
    def note(s, ins, f, beat, d, g=1., pan=0., rev=.25, hum=.008):
        k = (ins.__name__, round(f, 2), round(d, 3))
        if k not in s.c: x = ins(f, d); s.c[k] = x / (np.abs(x).max() + 1e-9)
        s.put(s.c[k], max(0, beat + rs(-hum, hum) / s.b), g * rs(.9, 1.05), pan, rev)
    def line(s, txt, ins, bar=0, g=.2, pan=0., rev=.3, leg=1.05, tr=1.):
        """"D5:1 E5:.5 | ..." : notes et durees en temps, barres verifiees"""
        for k, m in enumerate(txt.split('|')):
            t = 0.
            for w in m.split():
                n, d = w.split(':'); d = float(d)
                if n != '-': s.note(ins, hz(n) * tr, (bar + k) * s.bt + t, d * s.b * leg + .06, g * (1.08 if t == 0 else 1), pan, rev)
                t += d
            assert abs(t - s.bt) < 1e-6, (k, m, t)
    def out(s, dec=2.2, lp=4200, wet=1.): return s.dry + crev(s.wet, dec, lp) * wet
AC = {'': (0, 4, 7), 'm': (0, 3, 7), 'maj7': (0, 4, 7, 11), 'm7': (0, 3, 7, 10), '7': (0, 4, 7, 10), 'add9': (0, 4, 7, 14), 'm9': (0, 3, 7, 14), 'lyd': (0, 4, 7, 11, 18), 'sus': (0, 5, 7), 'b9': (0, 4, 7, 13)}
def chord(c):
    r = c[:2] if len(c) > 1 and c[1] in '#b' else c[0]; return NOM[r[0]] + (r[1:] == '#') - (r[1:] == 'b'), AC[c[len(r):]]
def voicing(c, lo=48, prev=None):
    """notes midi de l'accord, resserrees autour de l'accord precedent (conduite des voix)"""
    r, iv = chord(c); pcs = [(r + i) % 12 for i in iv]
    if not prev: return sorted(lo + (p - lo) % 12 for p in pcs)
    m = sum(prev) / len(prev); return sorted(min((p + 12 * o for o in range(2, 8)), key=lambda x: abs(x - (m + (j - len(pcs) / 2) * 3))) for j, p in enumerate(sorted(pcs)))
def mh(m): return 440 * 2 ** ((m - 69) / 12)
def pads(M, ch, bars=1, g=.10, a=.5, cut=1400, start=0, rev=.5, lo=50):
    pv = None
    for k, c in enumerate(ch):
        pv = voicing(c, lo, pv)
        for j, m in enumerate(pv): x = pad_note(mh(m), bars * M.bt * M.b + a * .9, a, cut); M.put(x / np.abs(x).max(), (start + k * bars) * M.bt, g, (j / (len(pv) - 1) - .5) * 1.1, rev)
def root(c, o): return mh(12 * (o + 1) + chord(c)[0])
def arpnotes(c, lo, hi): r, iv = chord(c); return sorted({12 * o + r + i for o in range(1, 9) for i in iv if lo <= 12 * o + r + i <= hi})

M_ = {}
def mus(nom, db):
    def deco(f): M_['mus_' + nom] = (db, f); return f
    return deco
MEN_C = 'Dm Bb F C Dm Bb Gm A F C Dm Bb F C Gm A Dm Bb F C Bb C Gm A'.split()
MEN_1 = 'D5:1.5 E5:.5 F5:1 A5:1 | F5:3 D5:1 | C5:1.5 F5:.5 A5:1 G5:1 | G5:3 -:1 | A5:1.5 G5:.5 F5:1 E5:1 | D5:2 F5:2 | G5:1 Bb5:1 A5:1 G5:1 | A5:3 -:1'
MEN_2 = 'C6:2 A5:1 F5:1 | G5:2 E5:1 C5:1 | D5:1 F5:1 A5:1 D6:1 | D6:2 Bb5:2 | C6:1.5 A5:.5 F5:1 A5:1 | G5:2 C6:1 G5:1 | Bb5:1 A5:1 G5:1 D5:1 | E5:2 C#5:2'
MEN_3 = 'D5:1.5 E5:.5 F5:1 A5:1 | F5:3 D5:1 | C5:1.5 F5:.5 A5:1 G5:1 | G5:3 -:1 | D5:1 F5:1 Bb5:2 | C6:1 G5:1 E5:2 | D5:1 G5:1 Bb5:1 A5:1 | A5:2 E5:1 -:1'
@mus('menu', -19)
def _():
    M = Mix(72, 24); pads(M, MEN_C, g=.085, a=.7, cut=1100); 
    for k, c in enumerate(MEN_C):
        a = arpnotes(c, 50, 79); s = [0, 2, 3, 4, 5, 4, 3, 2]; full = 8 <= k < 24
        for j, i in enumerate(s): M.note(harp, mh(a[min(i, len(a) - 1)]), k * 4 + j * .5, 2.0, .15 if j % 4 else .19, -.35 + .1 * i, .35)
        M.note(cello, root(c, 2), k * 4, 4 * M.b, .16, .15, .3)
        if full: M.put(taiko(52, .3), k * 4, .28, 0, .4); M.put(taiko(58, .2), k * 4 + 2.5, .13, .2, .4); M.put(taiko(70, .14), k * 4 + 3.5, .10, -.2, .4)
    M.line(MEN_1, flute, 0, .17, .1, .5); M.line(MEN_2, flute, 8, .14, .15, .5); M.line(MEN_2, cello, 8, .13, -.25, .4, tr=.5); M.line(MEN_3, flute, 16, .16, .1, .5); M.line(MEN_3, brass, 16, .05, -.2, .5, tr=.5)
    for b in (7, 15): M.put(cymb(2.6, True), b * 4 + 4 - 2.6 / M.b, .07, 0, .4)
    return M.out(2.8, 4500)
EXP_C = 'Gadd9 Em7 Cmaj7 D G Bm7 C D Em C G D Em C Am7 D Cmaj7 D Bm7 Em Am7 C D Dsus'.split()
EXP_1 = '-:2 B4:1 D5:1 | E5:2 D5:1 B4:1 | G4:1 B4:1 E5:2 | D5:3 -:1 | -:1 D5:1 G5:1 B5:1 | A5:1.5 F#5:.5 D5:2 | E5:1 G5:1 E5:1 C5:1 | D5:3 -:1'
EXP_2 = 'G5:1.5 F#5:.5 E5:2 | E5:1 D5:1 C5:2 | B4:1 D5:1 G5:2 | F#5:2 A5:2 | G5:1 B5:1 E5:2 | G5:1 E5:1 C5:2 | C5:1 E5:1 A5:1 G5:1 | F#5:3 -:1'
EXP_3 = 'E5:3 G5:1 | F#5:2 D5:2 | D5:1 F#5:1 B5:2 | G5:3 E5:1 | C5:1 E5:1 G5:2 | E5:2 C5:2 | D5:1 E5:1 F#5:1 A5:1 | D5:2 -:2'
@mus('exploration', -21)
def _():
    M = Mix(84, 24); pads(M, EXP_C, g=.075, a=.8, cut=950)
    for k, c in enumerate(EXP_C):
        a = arpnotes(c, 62, 88)
        for j, i in enumerate([0, 2, 4, 1, 3, 5, 4, 2]):
            if (k * 8 + j) % 11 != 7: M.note(kalimba, mh(a[min(i, len(a) - 1)]), k * 4 + j * .5, 1.4, .13 if j % 3 else .18, .45 * np.sin(j * 1.7), .4)
        M.note(harp, root(c, 2), k * 4, 2.4, .26, 0, .3); M.note(harp, root(c, 3) * 1.5 if 'sus' not in c else root(c, 3), k * 4 + 2.5, 1.6, .13, .1, .3)
        if k >= 8: M.put(skin(), k * 4, .16, .1, .35); M.put(skin(), k * 4 + 2.5, .09, .15, .35); [M.put(shaker(), k * 4 + j, .025, -.4, .2) for j in (1, 1.5, 3, 3.5)]
    M.line(EXP_1, flute, 0, .14, -.1, .6); M.line(EXP_2, flute, 8, .15, -.1, .6); M.line(EXP_3, cello, 16, .15, .2, .5, tr=.5); M.line(EXP_3, flute, 16, .08, -.2, .6); return M.out(3.0, 4500)
FER_C = 'C G Am F C F Dm G C G Am F C F G C F C G Am F C D7 G C G Am F Dm G C G'.split()
FER_1 = 'E5:1 G5:1 C6:1 G5:1 | D5:1 G5:1 B4:1 D5:1 | C5:1 E5:1 A5:1 E5:1 | F5:1 A5:.5 G5:.5 F5:2 | E5:.5 F5:.5 G5:1 E5:1 C5:1 | A4:1 C5:1 F5:2 | F5:1 E5:1 D5:1 A4:1 | B4:1 D5:1 G5:2'
FER_2 = 'E5:1 G5:1 C6:1 G5:1 | D5:1 G5:1 B5:1 G5:1 | A5:1 E5:1 C5:1 E5:1 | F5:1 A5:1 C6:2 | G5:.5 A5:.5 G5:1 E5:1 C5:1 | F5:1 A5:1 G5:.5 F5:.5 E5:.5 D5:.5 | D5:1 B4:1 G4:1 B4:1 | C5:3 -:1'
FER_3 = 'A5:1.5 C6:.5 A5:1 F5:1 | G5:1.5 E5:.5 C5:2 | B4:.5 C5:.5 D5:1 G5:1 B5:1 | A5:2 E5:2 | F5:1 A5:1 C6:1 A5:1 | G5:1 E5:1 C5:2 | D5:1 F#5:1 A5:1 F#5:1 | G5:3 -:1'
FER_4 = 'E5:1 G5:1 C6:1 G5:1 | D5:1 G5:1 B4:1 D5:1 | C5:1 E5:1 A5:1 E5:1 | F5:1 A5:1 C6:2 | D6:1 C6:1 A5:1 F5:1 | G5:1 B5:1 D6:1 B5:1 | C6:2 G5:1 E5:1 | D5:2 -:2'
@mus('ferme', -20)
def _():
    M = Mix(104, 32); pads(M, FER_C, g=.03, a=.5, cut=900)
    for k, c in enumerate(FER_C):
        a = arpnotes(c, 52, 74); r, iv = chord(c)
        for j, i in enumerate([0, 3, 2, 4, 1, 3, 2, 4]): M.note(guitar, mh(a[min(i, len(a) - 1)]), k * 4 + j * .5 + (.06 if j % 2 else 0), 1.3, .14 if j % 2 else .18, -.3, .2)
        M.note(bass, root(c, 2), k * 4, 1.6 * M.b, .24, 0, .08); M.note(bass, mh(36 + r + 7 if r < 5 else 24 + r + 7), k * 4 + 2, 1.4 * M.b, .18, 0, .08)
        for j in range(8): M.put(shaker(), k * 4 + j * .5 + (.06 if j % 2 else 0), .035 if j % 2 else .018, .45, .12)
        if k >= 8: M.put(skin(), k * 4, .15, 0, .2); [M.put(rim(), k * 4 + q, .05, .25, .25) for q in (1, 3)]
    M.line(FER_1, marimba, 0, .19, .2, .25); M.line(FER_2, whistle, 8, .11, .05, .45); M.line(FER_2, marimba, 8, .10, .3, .25); M.line(FER_3, flute, 16, .12, .1, .4); M.line(FER_3, kalimba, 16, .10, -.4, .3); M.line(FER_4, whistle, 24, .11, .05, .45); M.line(FER_4, marimba, 24, .13, .25, .25); return M.out(1.5, 5000, .9)
@mus('nuit', -22)
def _():
    M = Mix(60, 18); N = M.N; t = np.arange(N) / N
    pv = None
    ch = 'Em9 Cm Em Flyd Dm Bb Em9 Cm Bsus'.split()
    for k, c in enumerate(ch):
        pv = voicing(c, 47, pv)
        for j, m in enumerate(pv): x = pad_note(mh(m), 10.2, 2.4, 620); M.put(x / np.abs(x).max(), k * 8, .085, (j / (len(pv) - 1) - .5) * 1.4, .6)
        x = cello(root(c, 1) * 2, 8.6, 1.5); M.put(x / np.abs(x).max(), k * 8, .10, 0, .4)
    dr = sum(np.sin(TAU * round(f * M.d) * t + rs(0, 6)) * a * (.4 + .6 * cslow(N, 5)) for f, a in ((41.2, .10), (82.41, .07), (123.47, .035))); M.dry += dr
    for b, n, g in [(3, 'B5', .1), (4.5, 'C6', .1), (6, 'F#5', .08), (11, 'G5', .1), (12.5, 'Eb5', .1), (19, 'B5', .1), (20.5, 'C6', .1), (22, 'G5', .08), (23.5, 'E5', .07), (27, 'E6', .07), (28.5, 'B5', .09), (30, 'A5', .08), (35, 'F5', .1), (36.5, 'A5', .1), (38, 'D6', .07), (43, 'F5', .1), (44.5, 'D5', .09), (51, 'B5', .1), (52.5, 'C6', .1), (54, 'F#5', .08), (55.5, 'G5', .07), (59, 'Eb6', .07), (60.5, 'C6', .09), (62, 'G5', .08), (67, 'F#5', .1), (68.5, 'E5', .1), (70, 'B4', .08)]:
        x = cristal(hz(n), 3.) + .5 * kalimba(hz(n), 3.); M.put(x / np.abs(x).max(), b, g, rs(-.6, .6), 1.0)
    for b in range(0, 72, 4): M.put(taiko(46, .25), b, .16, 0, .5); M.put(taiko(46, .2), b + .42, .09, 0, .5)
    for b, a in ((14, 1), (31, .8), (46, 1), (63, 1.1)):  # souffles et grincements de cordes aigues
        n = n_(4); x = sum(osc(hz(q) * (1 + .004 * slow(n, 7)) * curve([(0, 1), (1, 1.03)], n)) for q in ('B6', 'C7', 'F#6')) * curve([(0, 0), (.7, 1), (1, 0)], n) * (1 + .5 * osc(11., n)); M.put(x / np.abs(x).max(), b, .022 * a, rs(-.7, .7), 1.2)
        w = formants(noise(n), [([(0, 400), (.6, 1100), (1, 500)], 350, 1)], .01) * curve([(0, 0), (.6, 1), (1, 0)], n); M.put(w / np.abs(w).max(), b - 2, .09, rs(-.7, .7), .8)
    return M.out(4.5, 3000, 1.1)
COM_B = 'F5:1.5 E5:.5 D5:2 | D5:1.5 Eb5:.5 D5:1 A4:1 | F5:1 D5:1 Bb5:2 | Bb5:1 A5:1 F5:2 | G5:1.5 E5:.5 C5:1 E5:1 | G5:2 C6:2 | Bb5:1.5 G5:.5 Eb5:2 | A5:1 G5:1 E5:1 C#5:1'
@mus('combat', -17.5)
def _():
    M = Mix(144, 40); D = ['Dm'] * 8 + 'Dm Dm Eb Eb Dm Dm Bb A'.split(); Bc = 'Dm Dm Bb Bb C C Eb A'.split(); ch = D + Bc + ['Dm'] * 8 + Bc
    pat = [0, 0, 12, 0, 1, 0, 0, 12, 0, 0, 3, 0, 1, 0, -2, 0]  # ostinato phrygien en doubles croches
    for k, c in enumerate(ch):
        r = chord(c)[0]; brk = 24 <= k < 32; tut = k >= 32; base = 36 + (r - 2) % 12 + 2 - (12 if (r - 2) % 12 > 7 else 0)
        for j, o in enumerate(pat):
            if o == 1 and c != 'Dm': o = 7
            if o == 3 and c not in ('Dm',): o = 4
            if o == -2 and c != 'Dm': o = 0
            if brk and k < 28 and j % 4: continue
            M.note(spic, mh(base + o + (12 if k % 2 and k >= 8 and j > 11 else 0)), k * 4 + j * .25, .13, .30 if j % 4 == 0 else (.25 if j in (3, 6, 11, 14) else .17), -.2, .15, .003)
        for q in (0, .75, 1.5, 2.5, 3.25): M.note(bass, mh(base - 12 if base > 40 else base), k * 4 + q, .3, .13, 0, .05, .002)
        # percussions
        for q, g, f in [(0, .55, 55), (.75, .3, 62), (1.5, .42, 55), (2.5, .5, 55), (3.25, .28, 66), (3.5, .3, 62)]: M.put(filt(taiko(f * 1.25, .13, 1.2), 70, None, 1), k * 4 + q, g * .8, 0, .3)
        if k >= 4: [M.put(tom(f), k * 4 + q, g, p, .3) for q, g, f, p in [(.5, .13, 150, -.5), (1.25, .15, 128, .4), (2, .17, 170, -.4), (2.75, .13, 140, .5), (3, .15, 112, .1)]]
        if k >= 8 and not brk: [M.put(rim(), k * 4 + q, .12, .3, .3) for q in (1, 3)]; [M.put(shaker(), k * 4 + j * .25, .05 if j % 4 == 2 else .025, -.45, .1) for j in range(16)]
        if brk: [M.put(tom(110 + 14 * ((j * 5 + k) % 7)), k * 4 + j * .25, .06 + .11 * ((j * 7 + k) % 5 == 0) + .012 * (k - 24), np.sin(j) * .6, .3) for j in range(16)]
        if k % 8 == 7: [M.put(tom(190 - 16 * j), k * 4 + 2 + j * .25, .16 + .02 * j, .6 - j * .17, .3) for j in range(8)]
        if k in (8, 16, 32, 0): M.put(cymb(2.4), k * 4, .12, .2, .3)
        if 8 <= k < 16 or tut:
            for q, l in ((0, .5), (1.5, .35), (2.5, .8)):
                for m in voicing(c, 50): M.note(brass, mh(m), k * 4 + q, l * M.b * 1.5, .075, .25, .35, .004)
    pads(M, Bc, g=.05, a=.12, cut=1800, start=16); pads(M, Bc, g=.05, a=.12, cut=2200, start=32)
    M.line(COM_B, cello, 16, .19, .1, .35); M.line(COM_B, cello, 32, .13, .1, .35); M.line(COM_B, brass, 32, .16, -.1, .4, tr=.5); M.line(COM_B, brass, 16, .08, -.1, .4, tr=.5)
    M.put(cymb(3.2, True), 32 * 4 - 3.2 / M.b, .16, 0, .3); M.put(cymb(1.6, True), 16 * 4 - 1.6 / M.b, .11, 0, .3)
    n = n_(6); M.put(osc(curve([(0, 73.4), (1, 146.8)], n)) * curve([(0, 0), (.95, 1), (1, 0)], n) * (1 + .4 * osc(9., n)), 32 * 4 - 6 / M.b, .10, 0, .3); return M.out(1.6, 4000, .9)

# ---------------------------------------------------------------- production
def seed(nom):
    global R; R = np.random.default_rng(zlib.crc32(nom.encode()))
def lufs(p):
    o = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', p, '-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr; return float(o.split('Integrated loudness:')[1].split('I:')[1].split('LUFS')[0])
def clim(y, c=.86):
    """limiteur circulaire doux, commun aux deux canaux"""
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    w = n_(.005); g = np.minimum(1, c / np.maximum(1e-9, np.abs(y).max(0))); return y * uniform_filter1d(minimum_filter1d(g, 2 * w, mode='wrap'), w, mode='wrap')
def ogg(nom, y, db, q):
    y = cshape(y, lambda f: 1 / np.sqrt(1 + (28 / f) ** 4)); y /= np.abs(y).max(); p = tempfile.mktemp('.wav'); e = lambda z: wavfile.write(p, SR, (np.clip(z, -1, 1).T * 32767).astype(np.int16))
    e(y * .5); g = .5 * 10 ** ((db - lufs(p)) / 20); y = y * g
    if nom[:3] == 'mus': y = clim(y, .80)
    else: y = clim(y, .7)
    e(y); subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', p, '-c:a', 'libvorbis', '-q:a', str(q), '-map_metadata', '-1', f'{OUT}/{nom}.ogg'], check=True); os.remove(p)
def job(nom):
    seed(nom)
    if nom in A: d, db, f = A[nom]; ogg(nom, f(d, n_(d)), db, 3)
    elif nom in M_: db, f = M_[nom]; ogg(nom, f(), db, 4)
    else:
        n, db, f = S[nom]
        for i in range(n): wavfile.write(f'{OUT}/{nom}{"_%d" % (i + 1) if n > 1 else ""}.wav', SR, (finish(f(i), db) * 32767).astype(np.int16))
    return nom

def controle():
    """mesure chaque fichier et signale les anomalies"""
    bad = 0; tot = 0
    for f in sorted(os.listdir(OUT)):
        if not f.endswith(('.wav', '.ogg')): continue
        p = f'{OUT}/{f}'; tot += os.path.getsize(p); raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', p, '-f', 'f32le', '-ac', '2' if f.endswith('ogg') else '1', '-ar', str(SR), '-'], capture_output=True).stdout; x = np.frombuffer(raw, np.float32).astype(float)
        x = x.reshape(-1, 2).T if f.endswith('ogg') else x[None]; pk = np.abs(x).max(); m = x.mean(0); rms = np.sqrt((m ** 2).mean()); P = np.abs(np.fft.rfft(m)) ** 2; fr = np.fft.rfftfreq(len(m), 1 / SR); cen = (P * fr).sum() / P.sum(); lowp = P[fr < 120].sum() / P.sum(); clip = int((np.abs(x) > .985).sum()); w = []
        if not np.isfinite(x).all() or rms < 1e-3: w.append('SILENCE')
        if clip: w.append(f'ECRETE {clip}')
        if abs(m.mean()) > .01: w.append('CONTINU')
        ex = ''
        if f.endswith('ogg'):
            D = np.abs(np.diff(x, axis=1)); j = np.abs(x[:, 0] - x[:, -1]).max(); r = j / np.percentile(D, 99.9); h = n_(.05); a, b = np.sqrt((x[:, -h:] ** 2).mean()), np.sqrt((x[:, :h] ** 2).mean()); s = np.concatenate([x[:, -2048:], x[:, :2048]], 1).mean(0); hf = np.abs(np.diff(s, 2)); k = hf[2030:2066].max() / (np.median(hf) + 1e-9)
            seg = [np.sqrt((x[:, i:i + SR] ** 2).mean()) for i in range(0, x.shape[1] - SR, SR)]; ex = f' LUFS {lufs(p):6.1f} saut {r:.2f} pic {k:4.1f} bord {20*np.log10((a+1e-9)/(b+1e-9)):+.1f}dB seg {20*np.log10(min(seg)):.0f}/{20*np.log10(max(seg)):.0f}'
            if r > 1.5: w.append('CLIC BOUCLE')
        elif abs(x[0, 0]) > .02 or abs(x[0, -1]) > .02: w.append('BORD')
        bad += bool(w); print(f'{f:24s} {x.shape[1]/SR:6.2f}s crete {20*np.log10(pk):6.1f} rms {20*np.log10(rms):6.1f} centre {cen:6.0f}Hz grave {lowp:4.0%}{ex} {" ".join(w)}')
    print(f'total {tot/1e6:.1f} Mo, anomalies : {bad}'); return bad
if __name__ == '__main__':
    a = sys.argv[1:]; os.makedirs(OUT, exist_ok=True)
    if a == ['--controle']: sys.exit(controle() > 0)
    L = [k for k in [*M_, *A, *S] if any(k.startswith(q) for q in a or GARDES)]
    with mp.Pool(3) as p:
        for k in p.imap_unordered(job, L): print(k, flush=True)
