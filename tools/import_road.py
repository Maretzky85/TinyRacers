#!/usr/bin/env python3
"""Turn a real road into a Tiny Racers track. Data (c) OpenStreetMap contributors, ODbL.

  import_road.py "Name" "https://www.openstreetmap.org/directions?...route=52.1,21.0;52.2,21.1;..."
  import_road.py "Name" circuit:"Circuit de Monaco"
The points of a route are joined into a closed loop. Writes roads/<name>.json."""
import hashlib, json, math, re, sys, time, unicodedata, urllib.parse, urllib.request
from pathlib import Path
import numpy as np
OUT = Path(__file__).resolve().parent.parent / "roads"
UA = {"User-Agent": "road-track-importer/1.0"}
WIDTH, MARGIN = 240, 330
SEP, RADIUS, STEP = 400, 215, 40.0        # targets (px); the game needs 320 and 170

CACHE = OUT.parent/".mapcache"
OVERPASS = ["https://overpass-api.de/api/interpreter", "https://overpass.private.coffee/api/interpreter", "https://maps.mail.ru/osm/tools/overpass/api/interpreter"]

def get(url, data=None, must=True):
    """Free public servers: cache everything, retry gently, use mirrors for map data."""
    f = CACHE/(hashlib.sha1((url+repr(data)).encode()).hexdigest()+".json")
    if f.exists(): return json.loads(f.read_text())
    urls = OVERPASS[:2]*2 if url == OVERPASS[0] else [url]*3
    for k, u in enumerate(urls):
        try:
            with urllib.request.urlopen(urllib.request.Request(u, data, UA), timeout=45) as r: d = json.load(r)
            if "remark" in d and "error" in d["remark"]: raise OSError(d["remark"])
            CACHE.mkdir(exist_ok=True); f.write_text(json.dumps(d)); return d
        except (OSError, ValueError) as e:
            err = e; time.sleep(3+4*k)
    if must: sys.exit(f"The map server isn't answering ({err}). Try again in a few minutes.")
    print(f"  (no map details this time: {err})"); return {"elements": []}

def overpass(q, must=True): return get(OVERPASS[0], urllib.parse.urlencode({"data": q}).encode(), must)["elements"]

def project(ll):                           # [(lon, lat)] -> metres, y down
    a = np.array(ll, float); la0 = math.radians(a[:, 1].mean())
    return np.c_[(a[:, 0]-a[0, 0])*111320*math.cos(la0), -(a[:, 1]-a[0, 1])*110540]

def from_route(link):
    q = urllib.parse.unquote(link)
    m = re.search(r"route=([-\d.,;]+)", q)
    pts = [tuple(map(float, p.split(","))) for p in (m.group(1) if m else q).strip(";").split(";")]
    if len(pts) < 3: sys.exit("I need at least 3 points, so the road out and the road back are different.")
    pts.append(pts[0])
    c = ";".join(f"{lo:.6f},{la:.6f}" for la, lo in pts)
    d = get(f"https://router.project-osrm.org/route/v1/driving/{c}?overview=full&geometries=geojson&continue_straight=true")
    if d.get("code") != "Ok": sys.exit("No road route found between those points.")
    return tidy(d["routes"][0]["geometry"]["coordinates"][:-1])

def from_circuit(name):
    n = name.replace('"', "")
    q = f'[out:json][timeout:50];(relation["type"="circuit"]["name"="{n}"];way["highway"="raceway"]["name"="{n}"];);out geom;'
    ways = []
    for e in overpass(q):
        if e["type"] == "way": ways.append(e["geometry"])
        for m in e.get("members", []):
            if m["type"] == "way" and "pit" not in m.get("role", "") and m.get("geometry"): ways.append(m["geometry"])
    if not ways: sys.exit(f"OpenStreetMap has no circuit called exactly '{name}'.")
    adj = {}
    for w in ways:
        ks = [(p["lon"], p["lat"]) for p in w if p]
        for a, b in zip(ks, ks[1:]):
            if a != b: adj.setdefault(a, set()).add(b); adj.setdefault(b, set()).add(a)
    # contract to junctions, then take the longest simple cycle
    dist = lambda a, b: math.hypot((a[0]-b[0])*math.cos(math.radians(a[1])), a[1]-b[1])
    nodes = [k for k in adj if len(adj[k]) != 2] or [next(iter(adj))]
    edges = {k: [] for k in nodes}
    ns = set(nodes)
    for k in nodes:
        for nb in adj[k]:
            path = [k, nb]
            while path[-1] not in ns: path.append(next(x for x in adj[path[-1]] if x != path[-2]))
            edges[k].append((path[-1], path, sum(dist(a, b) for a, b in zip(path, path[1:]))))
    found = {}; steps = [0]
    def walk(start, at, seen, path, ln):
        steps[0] += 1
        if steps[0] > 400000: return
        for to, p, l in edges[at]:
            if to == start and len(path)+len(p) > 4: found.setdefault(round(ln+l, 9), path+p[:-1])
            elif to not in seen: walk(start, to, seen | {to}, path+p[:-1], ln+l)
    for k in nodes: walk(k, k, {k}, [], 0)
    for ln in sorted(found, reverse=True)[:60]:      # longest layout that doesn't cross itself
        if len(found[ln]) > 8 and not crossings(resample(project(found[ln]), n=400)): return found[ln]
    sys.exit("I couldn't find a simple closed loop in that circuit.")

def tidy(ll):
    """Cut the little detours a router makes: roundabout loops, U-turns, there-and-back spurs."""
    ll = np.array(ll, float)
    for _ in range(40):
        g = resample(ll, n=700); m = project(g); L = length(m); st = L/700
        D = np.hypot(*(m[:, None]-m[None]).transpose(2, 0, 1)); k = np.abs(np.arange(700)[:, None]-np.arange(700))
        arc = np.minimum(k, 700-k)*st
        bad = np.triu((D < max(16, st*1.2)) & (arc > max(60, 4*D.clip(1).min(), 5*st)) & (arc < .3*L))
        if not bad.any(): return g.tolist()
        i, j = np.unravel_index(np.argmax(np.where(bad, arc, -1)), bad.shape)
        ll = np.r_[g[:i+1], g[j:]] if j-i <= 350 else g[i:j+1]
    return ll.tolist()

def resample(p, step=None, n=None):
    q = np.vstack([p, p[:1]]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(q[:, :2], axis=0).T))]
    n = n or max(12, round(s[-1]/step)); t = np.arange(n)*s[-1]/n
    return np.column_stack([np.interp(t, s, q[:, c]) for c in range(q.shape[1])])

def length(p): return np.hypot(*(np.roll(p, -1, 0)-p)[:, :2].T).sum()

def crossings(p):
    p = p[:, :2]; a, b = p, np.roll(p, -1, 0); n = len(p); d = b-a
    cr = lambda u, v: u[..., 0]*v[..., 1]-u[..., 1]*v[..., 0]
    r = a[None]-a[:, None]; den = cr(d[:, None], d[None])
    with np.errstate(all="ignore"): t = cr(r, d[None])/den; u = cr(r, d[:, None])/den
    hit = (t > 0) & (t < 1) & (u > 0) & (u < 1)
    i, j = np.nonzero(hit); g = np.abs(i-j); return int(((np.minimum(g, n-g) > 1) & (i < j)).sum())

def radii(p, k=2):
    p = p[:, :2]
    u = p-np.roll(p, k, 0); v = np.roll(p, -k, 0)-p
    ang = np.abs(np.arctan2(u[:, 0]*v[:, 1]-u[:, 1]*v[:, 0], (u*v).sum(1)))
    return (np.hypot(*u.T)+np.hypot(*v.T))/2/np.maximum(ang, 1e-4)

def separation(p, step):
    p = p[:, :2]; n = len(p); g = np.abs(np.arange(n)[:, None]-np.arange(n)); g = np.minimum(g, n-g)
    D = np.hypot(*(p[:, None]-p[None]).transpose(2, 0, 1)); D[g*step < 900] = 1e9
    return D

def relax(p, iters=900):
    """Widen corners and push neighbouring roads apart until toy cars fit."""
    for it in range(iters):
        P = resample(p, STEP); n = len(P); p = P[:, :2]; o = P[:, 2:]      # o = where this point really is
        D = separation(p, STEP); near = D < SEP
        rad = radii(p); tight = rad < RADIUS
        if not near.any() and not tight.any(): return P, True
        if near.any():
            i, j = np.nonzero(near); d = p[i]-p[j]; L = np.maximum(D[i, j], 1)
            f = np.zeros_like(p); np.add.at(f, i, d/L[:, None]*((SEP-L)*.10)[:, None])
            c = np.maximum(np.bincount(i, minlength=n), 1); f /= c[:, None]**.5
            for _ in range(3): f = (f*2+np.roll(f, 1, 0)+np.roll(f, -1, 0))/4
            p = p+np.clip(f, -14, 14)
        w = tight.astype(float)
        for _ in range(4): w = np.maximum(w, .8*np.maximum(np.roll(w, 1), np.roll(w, -1)))
        w = np.maximum(w*.5, .006)[:, None]
        p = np.c_[p*(1-w)+w*(np.roll(p, 1, 0)+np.roll(p, -1, 0))/2, o]
    return p, False

# ------------------------------------------------------------ real map details
class Warp:
    """Real metres -> game px: uniform scale plus the bending the road went through nearby."""
    def __init__(self, q, k, ll0): self.g, self.o, self.k, self.ll0 = q[:, :2], q[:, 2:], k, ll0
    def ll(self, lon, lat): return ((lon-self.ll0[0])*111320*math.cos(self.ll0[2]), -(lat-self.ll0[1])*110540)
    def __call__(self, m):
        m = np.atleast_2d(np.array(m, float)); out = []
        for c in range(0, len(m), 400):
            x = m[c:c+400]; d2 = ((x[:, None]-self.o[None])**2).sum(2)*self.k**2
            w = 1/(d2+60**2)**1.5; w /= w.sum(1, keepdims=True)
            out.append(x*self.k+w@(self.g-self.o*self.k))
        return np.vstack(out)
    def bbox(self, size):
        t = (self.g-self.o*self.k).mean(0); c = [(np.array(v)-t)/self.k for v in ([-300, -300], size+300)]
        lon = lambda x: self.ll0[0]+x/(111320*math.cos(self.ll0[2])); lat = lambda y: self.ll0[1]-y/110540
        return lat(c[1][1]), lon(c[0][0]), lat(c[0][1]), lon(c[1][0])

def clip(poly, w, h):
    for ax, lim, sg in ((0, 0, 1), (0, w, -1), (1, 0, 1), (1, h, -1)):
        out = []
        for a, b in zip(poly, poly[1:]+poly[:1]):
            ia, ib = (a[ax]-lim)*sg >= 0, (b[ax]-lim)*sg >= 0
            if ia: out.append(a)
            if ia != ib:
                t = (lim-a[ax])/(b[ax]-a[ax]); out.append((a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t))
        poly = out
        if len(poly) < 3: return []
    return poly

def simplify(p, tol):
    p = np.array(p)
    if len(p) < 3: return p
    d = p[-1]-p[0]; L = math.hypot(*d)
    e = np.abs(d[0]*(p[:, 1]-p[0, 1])-d[1]*(p[:, 0]-p[0, 0]))/L if L > 1e-6 else np.hypot(*(p-p[0]).T)
    i = int(e.argmax())
    return np.vstack([simplify(p[:i+1], tol)[:-1], simplify(p[i:], tol)]) if e[i] > tol else p[[0, -1]]

def rings(e):
    if e["type"] == "way": return [[(p["lon"], p["lat"]) for p in e.get("geometry", []) if p]]
    parts = [[(p["lon"], p["lat"]) for p in m["geometry"] if p] for m in e.get("members", []) if m.get("role") in ("outer", "") and m.get("geometry")]
    done = []
    while parts:
        r = parts.pop()
        while r[0] != r[-1]:
            k = next((i for i, x in enumerate(parts) if r[-1] in (x[0], x[-1])), None)
            if k is None: break
            x = parts.pop(k); r += x[1:] if x[0] == r[-1] else x[-2::-1]
        done.append(r)
    return done

def rnd(p): return [[round(float(x)), round(float(y))] for x, y in p]
def area(p): p = np.array(p); q = np.roll(p, -1, 0); return abs((p[:, 0]*q[:, 1]-q[:, 0]*p[:, 1]).sum())/2

def details(W, size, circuit):
    w, h = map(float, size); road = W.g; bb = ",".join(f"{v:.5f}" for v in W.bbox(size)); H = f"[out:json][timeout:40][bbox:{bb}];"
    dist = lambda p: float(np.hypot(*(road-np.array(p)).T).min())
    out = {"style": "circuit" if circuit else "city", "water": [], "green": [], "streets": [], "labels": [], "pois": []}
    for key, q, small in (("water", 'wr["natural"="water"];', 25000), ("green", 'wr["leisure"~"^(park|garden)$"];wr["natural"="wood"];wr["landuse"~"^(forest|cemetery)$"];', 60000)):
        for e in overpass(H+f"({q});out geom;", False):
            for r in rings(e):
                if len(r) < 4: continue
                p = clip([tuple(v) for v in W([W.ll(*v) for v in r])], w, h)
                if p and area(p) > small: p = simplify(p+p[:1], 9)[:-1]
                if len(p) > 2 and area(p) > small: out[key].append(rnd(p))
        out[key] = sorted(out[key], key=area, reverse=True)[:40]
    if not circuit:
        ways = overpass(H+'way["highway"~"^(motorway|trunk|primary|secondary|tertiary|residential|unclassified|pedestrian|living_street)$"];out geom;', False)
        named = []
        for e in ways:
            g = np.array([W.ll(p["lon"], p["lat"]) for p in e["geometry"] if p]); nm = e.get("tags", {}).get("name", "")
            if len(g) < 2: continue
            if nm: named += [(nm, *((a+b)/2)) for a, b in zip(g, g[1:])] + [(nm, *a) for a in g]
            cur = []
            for p in list(simplify(W(g), 8))+[None]:
                if p is not None and -40 < p[0] < w+40 and -40 < p[1] < h+40: cur.append(p); continue
                if len(cur) > 1 and sum(math.dist(a, b) for a, b in zip(cur, cur[1:])) > 130: out["streets"].append(rnd(np.clip(cur, 0, [w, h])))
                cur = []
        out["streets"] = sorted(out["streets"], key=lambda s: -sum(math.dist(a, b) for a, b in zip(s, s[1:])))[:900]
        if named:                                   # which street is the race on?
            xy = np.array([v[1:] for v in named]); n = len(road)
            on = [named[int(((xy-o)**2).sum(1).argmin())][0] if ((xy-o)**2).sum(1).min() < 35**2 else "" for o in W.o]
            runs = []; i = 0
            while i < n:
                j = i
                while j < n and on[j] == on[i]: j += 1
                if on[i] and j-i >= 9: runs.append((j-i, on[i], i, j))
                i = j
            seen = {}
            for L, nm, i, j in sorted(runs, reverse=True):
                if seen.get(nm, 0) >= 2: continue
                half = len(nm)*9+10
                for c in sorted(range(i+3, j-3), key=lambda c: abs(c-(i+j)/2)):
                    t = road[(c+3) % n]-road[c-3]; t = t/np.hypot(*t); nn = np.array([-t[1], t[0]]); ok = False
                    for sd in (1, -1):
                        p = road[c]+nn*sd*165
                        if all(dist(p+t*v) > 142 for v in (-half, -half/2, 0, half/2, half)) and all(half+20 < v < m-half-20 for v, m in zip(p, (w, h))) and all(math.dist(p, (l["x"], l["y"])) > 450 for l in out["labels"]): ok = True; break
                    if ok:
                        an = math.atan2(t[1], t[0]); an = an-math.pi if an > math.pi/2 else an+math.pi if an < -math.pi/2 else an
                        out["labels"].append({"text": nm, "x": round(p[0]), "y": round(p[1]), "angle": round(an, 3)}); seen[nm] = seen.get(nm, 0)+1; break
    # landmarks
    def place(kind, name, p, r, reach):
        p = np.array(p, float); p0 = np.clip(p, r+60, [w-r-60, h-r-90])
        if math.dist(p, p0) > reach: return
        best = None
        for ring in range(0, reach+1, 40):
            for a in np.arange(0, 2*math.pi, math.pi/12 if ring else 9):
                c = p0+ring*np.array([math.cos(a), math.sin(a)])
                if not (r+50 < c[0] < w-r-50 and r+70 < c[1] < h-r-80) or dist(c) < 120+r+45: continue
                if any(math.dist(c, (o["x"], o["y"])) < r+o["r"]+75 for o in out["pois"]): continue
                if any(math.dist(c, (l["x"], l["y"])) < r+130 for l in out["labels"]): continue
                best = c; break
            if best is not None: break
        if best is not None: out["pois"].append({"kind": kind, "name": name, "x": round(best[0]), "y": round(best[1]), "r": r}); return True
    if circuit:
        n = len(road); rad = radii(road)
        nrm = lambda i: (lambda t: np.array([-t[1], t[0]])/np.hypot(*t))(road[(i+2) % n]-road[(i-2) % n])
        place("pit_building", "", road[4]+nrm(4)*300, 150, 300); place("grandstand", "", road[8]-nrm(8)*300, 150, 300); place("paddock", "", road[n-8]+nrm(n-8)*420, 120, 300)
        got = 0
        for i in np.argsort(rad):
            u, v = road[i]-road[i-4], road[(i+4) % n]-road[i]; sd = 1 if u[0]*v[1]-u[1]*v[0] < 0 else -1
            c = road[i]+nrm(i)*sd*330
            if all(math.dist(c, (o["x"], o["y"])) > 1100 for o in out["pois"]) and place("grandstand", "", c, 130, 160): got += 1
            if got == 5: break
        rng = np.random.default_rng(len(road))
        for _ in range(26 if out["green"] else 12): place("forest", "", rng.uniform([0, 0], [w, h]), int(rng.integers(90, 150)), 120)
    else:
        for kind, name, la, lo, r in json.load(open(Path(__file__).with_name("landmarks.json"))):
            p = W(W.ll(lo, la))[0]
            if -800 < p[0] < w+800 and -800 < p[1] < h+800 and not any(o["name"] == name for o in out["pois"]): place(kind, name, p, r, 900)
        q = 'nwr["wikipedia"]["tourism"~"^(attraction|museum|zoo)$"];nwr["wikipedia"]["amenity"~"^(place_of_worship|theatre|university)$"];nwr["wikipedia"]["historic"~"^(castle|monument|palace)$"];nwr["wikipedia"]["leisure"="stadium"];nwr["wikipedia"]["railway"="station"];'
        for e in overpass(H+f"({q});out tags center;", False):
            if len(out["pois"]) >= 16: break
            g = e["tags"]; c = e.get("center", e); nm = g.get("name", "")
            if not nm or len(nm) > 30 or any(o["name"] == nm for o in out["pois"]): continue
            kind = "synagogue" if g.get("religion") == "jewish" else "church" if g.get("amenity") == "place_of_worship" else g.get("amenity") if g.get("amenity") in ("theatre", "university") else "station" if g.get("railway") else "stadium" if g.get("leisure") else g.get("tourism") if g.get("tourism") in ("museum", "zoo") else g.get("historic", "monument")
            if kind not in ("synagogue", "church", "theatre", "university", "station", "stadium", "museum", "zoo", "castle", "palace", "monument"): continue
            if any(o["kind"] == kind for o in out["pois"][-3:]): continue
            place(kind, nm, W(W.ll(c["lon"], c["lat"]))[0], 95, 280)
    return out

def build(ll, name, src):
    m = project(ll); ll0 = (ll[0][0], ll[0][1], math.radians(np.array(ll)[:, 1].mean()))
    if len(m) < 4: sys.exit("That road has too few points.")
    base = resample(m, n=600); real_km = length(base)/1000
    if crossings(resample(m, n=400)): sys.exit("That road crosses or doubles back on itself (bridge, roundabout or the same street twice). Pick points that make a simple loop.")
    for lap in (21000, 25000, 17000, 13000):
        k = lap/length(base); q, ok = relax(np.c_[base*k, base])
        if ok and not crossings(q):
            if length(q) < 12500: f = 12500/length(q); k *= f; q[:, :2] *= f; q = resample(q, STEP)   # smoothing shortens it
            break
    else: sys.exit("Too twisty: I couldn't fit that road without its parts touching. Try a simpler or bigger loop.")
    # start on the straightest bit
    n = len(q); r = np.minimum(radii(q), 4000)
    score = [min(r[(i+k) % n] for k in range(-12, 7)) for i in range(n)]
    q = np.roll(q, -int(np.argmax(score)), 0)
    q[:, :2] += MARGIN-q[:, :2].min(0); size = q[:, :2].max(0)+MARGIN
    more = details(Warp(q, k, ll0), size, src.startswith('circuit:'))
    D = separation(q, STEP)
    slug = re.sub(r"[^a-z0-9]+", "-", unicodedata.normalize("NFKD", name.replace("ł", "l").replace("Ł", "L")).encode("ascii", "ignore").decode().lower()).strip("-")
    OUT.mkdir(exist_ok=True)
    f = OUT/f"{slug}.json"
    f.write_text(json.dumps({"name": name, "source": "(c) OpenStreetMap contributors, ODbL", "table": [round(float(v)) for v in size], "cp": [[round(float(x), 1), round(float(y), 1)] for x, y in q[::2, :2]], "src": src, **more}, ensure_ascii=False))
    print(f"OK {f.name}: real {real_km:.1f} km -> lap {length(q):.0f} px, table {size[0]:.0f}x{size[1]:.0f}, tightest corner {radii(q).min():.0f}, closest roads {D.min():.0f}; "+", ".join(f"{len(more[c])} {c}" for c in ("water", "green", "streets", "labels", "pois")))

if __name__ == "__main__":
    if len(sys.argv) != 3: sys.exit(__doc__)
    name, src = sys.argv[1:]
    build(from_circuit(src[8:]) if src.startswith("circuit:") else from_route(src), name, src)
