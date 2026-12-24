"""More vehicles of the Indian road, with invented names. Some reshape the car, bike and scooter of build_vehicles.py, the others are built here.
usage: python build_fleet.py <out dir> [names...]"""
import sys, math
import build_vehicles as B
from build_vehicles import *
W = (1, 1, 1); K = (.05, .05, .055); PL = (1552, 1920, 2048, 2048); GR = (.32, .33, .35)
def reshape(base, name, f=None, extra=None):
    """Runs an existing builder, moves every point with f(p) (p in Blender axes: x, y back, z up), adds parts and saves under another name."""
    old = B.Veh.save
    def save(v):
        v.name = name
        if f:
            g = lambda P, o: (lambda Q: np.stack([Q[:, 0], Q[:, 2], -Q[:, 1]], 1))(np.array([f(*q) for q in np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1) + o]))
            for n, ms in v.parts.items():
                o = np.array(v.nodes[n]); no = o if n == "body" else np.array(f(*o))
                if n.startswith("wheel"): v.nodes[n] = Vector(f(*o, wheel=True)); continue
                v.nodes[n] = Vector(no)
                for m, l in ms.items(): ms[m] = [(g(a, o) - np.array([no[0], no[2], -no[1]]), b, c, d) for a, b, c, d in l]
        if extra: extra(v)
        old(v)
    B.Veh.save = save
    try: base()
    finally: B.Veh.save = old
def bar(v, y, z, w=.52): v.box((0, y, z), (w * 2, .26, .05), "matte", K, .015)
def stripe(v, x, y0, y1, z, h, c):
    for s in (-1, 1): v.box((s * x, (y0 + y1) / 2, z), (.012, y1 - y0, h), "matte", c, .003)
def plates(v, y0, z0, y1, z1, w=.24):
    v.quad([(-w, y0, z0), (w, y0, z0), (w, y0, z0 + w * .44), (-w, y0, z0 + w * .44)], "signs", W, PL); v.quad([(w, y1, z1), (-w, y1, z1), (-w, y1, z1 + w * .44), (w, y1, z1 + w * .44)], "signs", W, PL)
def hatch():      # short, round and high: the small car of every street
    def f(x, y, z, wheel=False): return (x * .985, y * (.955 if y < 0 else .965), z if wheel else z * (1 + .035 * max(0, min(1, (z - .5) / .8))))
    reshape(B.car, "hatch", f, lambda v: [v.box((s * .47, .30, 1.555), (.03, 1.0, .02), "trim", K, .008) for s in (-1, 1)])
def suv():
    def f(x, y, z, wheel=False): return (x * 1.08, y * 1.06, z if wheel else z * 1.02 + .10 + .13 * max(0, min(1, (z - .8) / .6)))
    def e(v):
        for s in (-1, 1): v.rod((s * .56, -.25, 1.80), (s * .56, 1.35, 1.78), .022, "metal", CH); v.box((s * .90, 0, .36), (.10, 2.0, .05), "matte", K, .015)
        v.box((0, -2.08, .46), (1.5, .10, .16), "matte", K, .04); v.box((0, 2.04, .50), (1.5, .10, .16), "matte", K, .04); v.cyl((0, 2.10, .98), .33, .17, "Y", "matte", K, 24, bevel=.04); v.cyl((0, 2.19, .98), .20, .02, "Y", "metal", GR, 20)
    reshape(B.car, "suv", f, e)
def taxi():
    def e(v): v.box((0, .35, 1.555), (.62, .20, .13), "lamp", (1, .85, .15), .03); stripe(v, .845, -1.0, 1.4, .70, .07, (.05, .05, .05))
    reshape(B.car, "taxi", None, e)
def police():
    def f(x, y, z, wheel=False): return (x * 1.06, y * 1.05, z if wheel else z * 1.02 + .08 + .10 * max(0, min(1, (z - .8) / .6)))
    def e(v): bar(v, .05, 1.70); stripe(v, .905, -1.25, 1.5, .78, .14, (.03, .10, .42)); stripe(v, .906, -1.25, 1.5, .66, .04, (.75, .05, .05)); v.box((0, -2.07, .46), (1.45, .10, .15), "matte", K, .04); v.rod((-.55, -2.12, .72), (.55, -2.12, .72), .025, "metal", K); [v.rod((s * .55, -2.12, .72), (s * .55, -2.05, .42), .025, "metal", K) for s in (-1, 1)]
    reshape(B.car, "police", f, e)
def police_bike():
    def e(v):
        for s in (-1, 1): v.box((s * .27, .72, .66), (.20, .46, .32), "paint", W, .05); v.box((s * .375, .72, .66), (.01, .40, .08), "matte", (.03, .10, .42), .002)
        v.quad([(-.24, -.62, 1.10), (.24, -.62, 1.10), (.18, -.50, 1.42), (-.18, -.50, 1.42)], "glass", GL)
    reshape(B.bike, "police_bike", None, e)
def moped():      # the family scooter with a flat front and a big seat
    def f(x, y, z, wheel=False): return (x * 1.02, y * 1.0, z if wheel else z * (1.0 + .02 * (z > .6)))
    def e(v): v.box((0, -.52, .80), (.30, .03, .22), "matte", (.88, .88, .86), .02); v.box((0, .66, .96), (.30, .22, .03), "metal", CH, .01); [v.rod((s * .15, .56, .84), (s * .15, .78, .97), .010, "metal", CH, 6) for s in (-1, 1)]; v.box((0, .28, .885), (.27, .72, .05), "cloth", (.10, .06, .05), .02)
    reshape(B.scooter, "moped", f, e)
def van_body(v, paint, L0, L1, w, top, lo=.42, nose_h=1.0):
    """A cab-forward box: (y, z) outline from the bumper over the screen to the tail."""
    v.prism([(L0, lo), (L1, lo), (L1, top - .12), (L1 - .12, top), (L0 + .72, top), (L0 + .50, top - .08), (L0 + .10, nose_h + .16), (L0, nose_h)], w, "paint", paint, wtop=w * .93, bevel=.05, seg=3)
    a, b = (L0 + .115, nose_h + .20), (L0 + .47, top - .13); v.quad([(-w * .44, a[0] - .03, a[1]), (w * .44, a[0] - .03, a[1]), (w * .42, b[0] - .03, b[1]), (-w * .42, b[0] - .03, b[1])], "glass", GL)
def sidewin(v, w, y0, y1, z0, z1, k=.94):
    for s in (-1, 1): p = [(s * (w / 2 + .012), y0, z0), (s * (w / 2 + .012), y1, z0), (s * (w / 2 * k + .012), y1, z1), (s * (w / 2 * k + .012), y0 + .22, z1)]; v.quad(p if s > 0 else p[::-1], "glass", GL)
def lights(v, w, y0, y1, z, zt=None):
    for s in (-1, 1): v.box((s * w * .38, y0 - .01, z), (.26, .04, .15), "lamp", (1, .96, .86), .02); v.box((s * w * .43, y1 + .01, zt or z), (.13, .04, .24), "tail", (.75, .02, .02), .01); v.box((s * w * .47, y0 - .005, z - .13), (.10, .04, .06), "lamp", (1, .5, .08), .01)
def six(v, w, ax, r=.34, t=.22, hub=(.45, .46, .48)):
    v.wheel("wheel_fl", (-w, ax[0], r), r, t, hub); v.wheel("wheel_fr", (w, ax[0], r), r, t, hub); v.wheel("wheel_rl", (-w, ax[1], r), r, t * 1.35, hub); v.wheel("wheel_rr", (w, ax[1], r), r, t * 1.35, hub)
def ambulance():
    v = Veh("ambulance"); w = 1.80; van_body(v, W, -2.45, 2.40, w, 2.12, .36, .98); sidewin(v, w, -2.02, -1.10, 1.16, 1.86); lights(v, w, -2.45, 2.40, .72, 1.1); stripe(v, .905, -2.3, 2.38, .86, .15, (.72, .04, .04)); bar(v, -1.35, 2.16, .56); plates(v, -2.465, .44, 2.415, .55)
    for s in (-1, 1): v.box((s * .885, .8, 1.52), (.012, .42, .13), "matte", (.75, .04, .04), .002, (0, 0, 0)); v.box((s * .885, .8, 1.52), (.012, .13, .42), "matte", (.75, .04, .04), .002); v.box((s * .99, -1.86, 1.28), (.14, .06, .22), "matte", K, .02); v.box((s * .44, 2.408, 1.5), (.62, .01, .55), "glass", GL, .003)
    v.box((0, -2.47, .46), (1.7, .10, .18), "matte", K, .04); v.box((0, -2.2, .30), (1.5, .3, .1), "matte", K); six(v, .76, (-1.55, 1.45), .32, .20); v.save()
def lorry():      # the painted goods lorry
    v = Veh("lorry"); w = 2.2; Or = (.82, .30, .04); G = (.03, .30, .20); Y = (.95, .68, .06)
    v.prism([(-3.55, .62), (-1.95, .62), (-1.95, 2.55), (-3.25, 2.55), (-3.42, 2.35), (-3.60, 1.42), (-3.62, 1.0)], w, "paint", Or, wtop=2.10, bevel=.06, seg=3); v.quad([(-.95, -3.605, 1.50), (.95, -3.605, 1.50), (.92, -3.445, 2.22), (-.92, -3.445, 2.22)], "glass", GL); sidewin(v, 2.17, -3.42, -2.45, 1.55, 2.22, .975)
    v.prism([(-3.72, 2.50), (-2.0, 2.62), (-2.0, 2.78), (-3.50, 2.98)], 2.0, "matte", Y, bevel=.03); v.box((0, -3.64, 2.72), (1.7, .03, .24), "matte", G, .01, (.35, 0, 0)); v.box((0, -3.66, 1.18), (1.7, .05, .42), "metal", (.18, .18, .19), .02); [v.box((0, -3.695, 1.02 + i * .11), (1.6, .02, .03), "metal", CH, .005) for i in range(4)]
    v.box((0, .75, .84), (2.05, 5.4, .16), "matte", K); v.box((0, .80, 1.02), (2.34, 5.3, .10), "matte", (.35, .20, .10), .02)
    for s in (-1, 1):
        v.box((s * 1.15, .80, 1.62), (.07, 5.3, 1.15), "matte", Or, .01)
        for i in range(6): v.box((s * 1.19, -1.5 + i * .92, 1.62), (.05, .10, 1.22), "matte", G, .01); v.box((s * 1.192, -1.04 + i * .92, 1.62), (.02, .50, .30), "matte", Y if i % 2 else (.75, .05, .10), .01) if i < 5 else None
        v.box((s * 1.16, .80, 2.23), (.10, 5.35, .08), "matte", Y, .02); v.box((s * 1.24, -3.35, 1.85), (.16, .05, .36), "matte", K, .02); v.box((s * 1.0, 1.05, .60), (.06, 1.3, .30), "matte", K, .02)
    v.box((0, 3.46, 1.62), (2.30, .07, 1.15), "matte", Or, .01); v.box((0, 3.50, 1.62), (1.6, .02, .5), "matte", Y, .01); v.box((0, -1.86, 1.72), (2.30, .07, 1.35), "matte", Or, .01); v.prism([(-1.7, 1.08), (3.3, 1.08), (3.0, 1.95), (1.0, 2.25), (-1.4, 1.98)], 2.1, "cloth", (.55, .44, .28), wtop=1.5, bevel=.12, seg=3); lights(v, w, -3.66, 3.50, .92, .92)
    v.box((0, -3.70, .68), (2.2, .14, .22), "matte", Y, .03); plates(v, -3.78, .62, 3.515, .72); six(v, .90, (-2.75, 2.10), .47, .25, (.70, .20, .05)); v.save()
def fire_engine():
    v = Veh("fire_engine"); R = (.66, .02, .02); w = 2.25
    v.prism([(-3.4, .55), (-1.35, .55), (-1.35, 2.45), (-3.05, 2.45), (-3.28, 2.25), (-3.44, 1.35)], w, "paint", R, wtop=2.12, bevel=.06, seg=3); v.quad([(-.96, -3.44, 1.42), (.96, -3.44, 1.42), (.92, -3.30, 2.16), (-.92, -3.30, 2.16)], "glass", GL); sidewin(v, 2.21, -3.2, -1.55, 1.45, 2.15, .97)
    v.box((0, 1.0, 1.42), (2.25, 4.6, 1.55), "paint", R, .05); v.box((0, 1.0, .58), (2.0, 4.6, .2), "matte", K); stripe(v, 1.13, -3.2, 3.28, .95, .13, (.92, .92, .90)); bar(v, -2.3, 2.49, .7)
    for s in (-1, 1):
        for i in range(3): v.box((s * 1.125, -.55 + i * 1.45, 1.62), (.02, 1.25, .92), "metal", (.62, .63, .65), .01); [v.box((s * 1.14, -.55 + i * 1.45, 1.24 + j * .13), (.012, 1.2, .012), "metal", GR, .003) for j in range(7)]
        v.rod((s * .33, -.9, 2.42), (s * .33, 3.3, 2.42), .035, "metal", CH); v.box((s * 1.24, -3.05, 1.8), (.14, .05, .34), "matte", K, .02)
    for i in range(12): v.rod((-.33, -.7 + i * .35, 2.42), (.33, -.7 + i * .35, 2.42), .02, "metal", CH, 6)
    v.cyl((0, 3.32, 1.55), .38, .16, "Y", "metal", (.75, .55, .15), 24, bevel=.03); lights(v, w, -3.44, 3.30, .88, .9); v.box((0, -3.46, .60), (2.2, .14, .24), "matte", (.9, .9, .9), .03); plates(v, -3.54, .55, 3.31, .62); six(v, .92, (-2.55, 1.95), .47, .25, (.75, .1, .08)); v.save()
def digger():     # a backhoe loader
    v = Veh("digger"); Y = (.93, .60, .03); r1, r2 = .42, .68
    v.box((0, -1.0, 1.06), (.78, 1.7, .62), "paint", Y, .06, seg=3); v.box((0, .3, .72), (.95, 3.1, .34), "matte", K); v.box((0, -1.86, 1.05), (.62, .05, .46), "matte", K, .01)
    for i in range(5): v.box((0, -1.89, .88 + i * .085), (.58, .02, .02), "metal", GR, .004)
    v.box((0, .62, 1.02), (1.34, 1.42, .34), "paint", Y, .04)
    for x in (-.64, .64):
        for y in (-.02, 1.28): v.box((x, y, 1.85), (.07, .07, 1.45), "matte", K, .015)
    v.box((0, .63, 2.62), (1.50, 1.56, .10), "paint", Y, .04); v.quad([(-.62, -.05, 1.22), (.62, -.05, 1.22), (.62, -.05, 2.54), (-.62, -.05, 2.54)], "glass", GL); sidewin(v, 1.30, -.22, 1.26, 1.24, 2.54, 1.0); v.quad([(.62, 1.31, 1.4), (-.62, 1.31, 1.4), (-.62, 1.31, 2.54), (.62, 1.31, 2.54)], "glass", GL)
    v.box((0, .55, 1.28), (.52, .50, .16), "cloth", K, .05); v.box((0, .82, 1.62), (.50, .12, .60), "cloth", K, .05); wheel_in(v, (0, .12, 1.62), .19)
    for s in (-1, 1): v.prism([(-.55, 1.28), (-.35, 1.42), (-1.95, 1.02), (-2.35, .52), (-2.52, .56), (-2.12, 1.10)][:6], .11, "paint", Y, x=s * .62, bevel=.02); v.rod((s * .62, -.6, .92), (s * .62, -1.9, .85), .045, "metal", CH); v.box((s * .74, 1.1, 1.24), (.34, 1.3, .06), "paint", Y, .02)
    v.prism([(-2.42, .25), (-3.02, .22), (-3.05, .28), (-2.62, .46), (-2.46, .98), (-2.36, .96)], 2.15, "metal", (.45, .44, .42), bevel=.02); [v.prism([(-2.44, .24), (-3.0, .24), (-2.44, .92)], .04, "metal", (.45, .44, .42), x=s * 1.06, bevel=.005) for s in (-1, 1)]; [v.box((-.9 + i * .36, -3.10, .24), (.07, .20, .04), "metal", GR, .01) for i in range(6)]
    v.box((0, 1.98, .92), (.42, .34, .70), "matte", K, .04); v.prism([(2.05, 1.05), (2.32, 1.0), (2.95, 2.75), (2.75, 2.90)], .22, "paint", Y, bevel=.03); v.prism([(2.72, 2.90), (2.98, 2.78), (3.35, 1.45), (3.15, 1.38)], .18, "paint", Y, bevel=.03); v.prism([(3.10, 1.45), (3.42, 1.50), (3.52, 1.10), (3.10, .85), (2.88, 1.02)], .52, "metal", (.40, .39, .37), bevel=.02); v.rod((0, 2.28, 1.55), (0, 2.85, 2.35), .05, "metal", CH)
    for s in (-1, 1): v.box((s * .75, 2.0, .62), (.14, .16, .95), "paint", Y, .02); v.box((s * .75, 2.0, .16), (.34, .34, .06), "metal", GR, .01); v.cyl((s * .48, -.06, 2.46), .07, .05, "Y", "lamp", (1, .96, .86), 14); v.box((s * .60, 1.42, 1.2), (.10, .03, .14), "tail", (.75, .02, .02), .01)
    v.rod((.30, -1.45, 1.35), (.30, -1.45, 2.05), .035, "matte", K); plates(v, -1.90, .62, 1.33, 1.05, .20); v.wheel("wheel_fl", (-.86, -1.25, r1), r1, .28, Y); v.wheel("wheel_fr", (.86, -1.25, r1), r1, .28, Y); v.wheel("wheel_rl", (-.92, 1.05, r2), r2, .38, Y); v.wheel("wheel_rr", (.92, 1.05, r2), r2, .38, Y); v.save()
def tractor():
    v = Veh("tractor"); R = (.68, .06, .04); r1, r2 = .36, .70
    v.prism([(-1.62, .72), (-.20, .72), (-.20, 1.28), (-1.35, 1.24), (-1.62, 1.12)], .52, "paint", R, wtop=.44, bevel=.05, seg=3); v.box((0, -.55, .62), (.34, 2.0, .26), "matte", K, .03); v.box((0, .62, .72), (.46, 1.0, .42), "matte", K, .04); v.box((0, -1.64, .94), (.42, .03, .36), "matte", K, .01)
    for i in range(4): v.box((0, -1.66, .82 + i * .08), (.38, .015, .02), "metal", CH, .004)
    for s in (-1, 1): B.fender(v, (s * .66, .62, r2), r2 + .05, .36, .15, 2.7, "paint", R); v.cyl((s * .15, -1.665, 1.17), .05, .03, "Y", "lamp", (1, .96, .86), 14); v.box((s * .66, 1.18, 1.30), (.12, .03, .10), "tail", (.75, .02, .02), .01); v.box((s * .36, .10, .52), (.30, .42, .04), "metal", GR, .01)
    v.box((0, .62, 1.06), (.48, .42, .10), "cloth", K, .04); v.box((0, .84, 1.24), (.46, .08, .32), "cloth", K, .04); wheel_in(v, (0, .12, 1.30), .19, .9); v.rod((-.18, -.75, 1.25), (-.18, -.75, 1.95), .03, "matte", K); v.box((0, 1.25, .62), (.30, .30, .10), "metal", GR, .02); plates(v, -1.67, .62, 1.20, .85, .16)
    for s in (-1, 1): v.rod((s * .60, .95, 1.35), (s * .56, .95, 2.05), .025, "matte", K); v.rod((s * .50, -.12, 1.25), (s * .52, -.05, 2.05), .022, "matte", K)
    v.box((0, .45, 2.09), (1.25, 1.35, .05), "paint", R, .02); v.wheel("wheel_fl", (-.55, -1.18, r1), r1, .20, (.85, .80, .25)); v.wheel("wheel_fr", (.55, -1.18, r1), r1, .20, (.85, .80, .25)); v.wheel("wheel_rl", (-.68, .62, r2), r2, .34, (.85, .80, .25)); v.wheel("wheel_rr", (.68, .62, r2), r2, .34, (.85, .80, .25)); v.save()
def pickup():     # the small goods carrier
    v = Veh("pickup"); w = 1.48
    v.prism([(-1.85, .42), (-.70, .42), (-.70, 1.78), (-1.35, 1.78), (-1.52, 1.68), (-1.83, 1.05)], w, "paint", W, wtop=1.38, bevel=.05, seg=3); v.quad([(-.62, -1.845, 1.10), (.62, -1.845, 1.10), (.58, -1.565, 1.64), (-.58, -1.565, 1.64)], "glass", GL); sidewin(v, 1.46, -1.62, -.82, 1.12, 1.62, .95)
    v.box((0, .55, .58), (1.1, 2.5, .14), "matte", K); v.box((0, .58, .72), (1.52, 2.45, .06), "matte", GR, .01)
    for s in (-1, 1): v.box((s * .75, .58, .92), (.04, 2.45, .36), "paint", W, .01); v.box((s * .84, -1.42, 1.22), (.12, .05, .18), "matte", K, .02)
    v.box((0, 1.79, .92), (1.52, .04, .36), "paint", W, .01); v.box((0, -.60, 1.15), (1.50, .04, .75), "metal", GR, .01); lights(v, w, -1.85, 1.81, .74, .66); [v.box((-.38 + (i % 3) * .38, .1 + (i // 3) * .55, .95), (.34, .48, .38), "cloth", ((.62, .50, .32), (.55, .60, .30), (.70, .42, .20))[i % 3], .05) for i in range(8)]
    v.box((0, -1.88, .50), (1.4, .08, .16), "matte", K, .03); plates(v, -1.93, .44, 1.82, .50, .20); six(v, .62, (-1.10, 1.05), .27, .15); v.save()
def heli():
    v = Veh("heli", ground=None); Bl = (.03, .10, .36)
    s = Shell([(-2.6, [(.05, .95), (.18, .97), (.24, 1.05), (.22, 1.12), (.20, 1.18), (.15, 1.24), (.10, 1.27), (0, 1.28)]), (-2.0, [(.35, .60), (.62, .68), (.72, .95), (.70, 1.15), (.66, 1.35), (.50, 1.65), (.30, 1.78), (0, 1.82)]), (-.9, [(.55, .48), (.88, .55), (.98, .95), (.98, 1.25), (.94, 1.50), (.78, 2.02), (.48, 2.20), (0, 2.25)]), (.6, [(.55, .48), (.88, .55), (.98, .95), (.98, 1.25), (.94, 1.50), (.78, 2.05), (.48, 2.25), (0, 2.30)]), (1.7, [(.35, .85), (.55, .92), (.62, 1.15), (.62, 1.35), (.58, 1.55), (.48, 1.92), (.30, 2.08), (0, 2.12)]), (2.6, [(.10, 1.45), (.18, 1.48), (.22, 1.55), (.22, 1.62), (.20, 1.70), (.17, 1.80), (.10, 1.86), (0, 1.87)]), (6.4, [(.04, 1.72), (.08, 1.73), (.10, 1.76), (.10, 1.79), (.09, 1.82), (.07, 1.86), (.04, 1.89), (0, 1.90)])])
    s.build(v, [(.35, 1.75, 2.2, 7.01), (2.05, 2.9, 3.2, 5.2)], W, [cutter((0, 60, 0), .1, .1)]); stripe(v, .985, -.9, 1.0, .85, .14, Bl); v.prism([(5.9, 1.8), (6.6, 1.8), (7.0, 2.9), (6.65, 2.9)], .10, "paint", Bl, bevel=.02); v.box((0, 5.6, 1.82), (1.9, .34, .05), "paint", W, .02); v.box((0, .3, 2.40), (.55, 1.3, .28), "paint", W, .10, seg=3)
    for x in (-1, 1): v.rod((x * .95, -1.9, .12), (x * .95, 1.6, .12), .045, "metal", K); [v.rod((x * .95, y, .12), (x * .55, y, .62), .035, "metal", K) for y in (-1.1, .8)]
    v.cyl((0, .3, 2.62), .07, .35, "Z", "metal", GR); v.nodes["rotor"] = Vector((0, .3, 2.82)); v.cyl((0, .3, 2.82), .16, .10, "Z", "metal", K, node="rotor"); [v.box((math.cos(a) * 2.6, .3 + math.sin(a) * 2.6, 2.84), (4.9, .24, .03), "matte", K, .006, (0, 0, a), node="rotor") for a in (0, math.pi / 2, math.pi, math.pi * 1.5)]
    v.nodes["tailrotor"] = Vector((.16, 6.75, 2.45)); v.box((.16, 6.75, 2.45), (.03, .10, 1.5), "matte", K, .004, node="tailrotor"); v.box((.16, 6.75, 2.45), (.03, 1.5, .10), "matte", K, .004, node="tailrotor"); v.save()
FLEET = [hatch, suv, taxi, police, police_bike, moped, ambulance, lorry, fire_engine, digger, tractor, pickup, heli]
if __name__ == "__main__":
    for f in FLEET:
        if len(sys.argv) < 3 or f.__name__ in sys.argv[2:]: f()
