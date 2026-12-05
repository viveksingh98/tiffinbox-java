"""c10-unit24/harness/scan24.py — S4-a v2 (S10.104 / R.691) + s4b-show (⚑S4B-1) BY HAND over every file the unit files or commits, PLANTS FIRST.
  python3 -I -B scan24.py S4A_V2_PY S4B_SHOW_PY SECRETS_DIR|- LISTFILE SHOWFILE
1. BLUE's s4a_v2.py (cmp-equal copy of c10-unit23's) executed in a module: v2 must refuse its 23 plants and flag none of its 23 near misses.
2. With this run's values on disk (SECRETS_DIR; '-' for the filing scan): REAL lines built from them — Bearer + this run's other-address
   token, its access_token field, the admin token, the client secret as yaml, this run's genuine token on a unit-25 path — each refused by
   S4-a v2 or s4b-show.
3. Every file in LISTFILE: s4b-show (all five conditions; refusals print file:line:condition), then S4-a v2's patterns on each line AFTER
   every whole listed token is replaced (allowed BY md5 — the count printed per file, never a blanket skip), and every run value
   (>= 8 chars) as a plain substring — except the values OF the listed genuine token (its sub, jti, kid, address claims), which are
   allowed in `24-show.txt` only (that file's decoded header / payload — s4b-show's condition 5 checks every value). Hits print
   file:line:pattern, never the value. Exit 0 only when 1 and 2 hold and 3 finds nothing."""
import sys, os, io, re, json, base64, hashlib, contextlib, importlib.util

def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path); mod = importlib.util.module_from_spec(spec)
    buf = io.StringIO(); code = 0
    with contextlib.redirect_stdout(buf):
        try: spec.loader.exec_module(mod)
        except SystemExit as e: code = e.code
    return mod, buf.getvalue(), code

s4a, out, blue_exit = load("s4a_v2", sys.argv[1])
sb, _, _ = load("s4b_show", sys.argv[2])
V2, PLANTS, NEAR = s4a.V2, s4a.PLANTS, s4a.NEAR
hits = lambda t: sorted(k for k, r in V2.items() if r.search(t))
pm = [k for k, v in PLANTS.items() if not hits(v)]; nf = [k for k, v in NEAR.items() if hits(v)]
summ = [l for l in out.splitlines() if l.startswith("SUMMARY")]
print(f"S4-a v2 ({os.path.basename(sys.argv[1])}): {summ[0] if summ else 'no SUMMARY'} · its exit {blue_exit}")
print(f"plants first: {len(PLANTS)} — refused {len(PLANTS)-len(pm)}; near misses {len(NEAR)} — flagged {len(nf)} (s4b-show's own plants: the s4bshow capture)")
ok = blue_exit == 0 and not pm and not nf

show = sb.load_show(sys.argv[5]) if os.path.isfile(sys.argv[5]) else sb.Show([], None, [])
md5 = lambda s: hashlib.md5(s.encode()).hexdigest()
def b64d(s): return base64.urlsafe_b64decode(s + "=" * (-len(s) % 4))
vals = set(); real = {}
sd = sys.argv[3]
if sd != "-" and os.path.isdir(sd):
    for root, _, files in os.walk(sd):
        for f in files:
            p = os.path.join(root, f)
            if "/cp" in p[len(sd):]: continue   # the jar copies
            try: s = open(p, errors="replace").read().strip()
            except Exception: continue
            if f in ("admin-pw", "sec-batch"):
                vals.add(s); real.setdefault("secret" if f == "sec-batch" else "password", s)
            elif f.endswith(".json"):
                try: d = json.loads(s)
                except Exception: continue
                if isinstance(d, dict) and isinstance(d.get("access_token"), str):
                    vals.add(d["access_token"]); real.setdefault(f, d["access_token"])
            elif f.endswith(".hdr"): vals.add(s.split()[-1])
            elif s.startswith("eyJ") and s.count(".") == 2: vals.add(s)
    listed = {v for v in vals if md5(v) in show.md5s}
    gen = next((v for v in listed if show.md5s[md5(v)] == "1-genuine"), None)
    genvals = set()
    if gen:
        P = json.loads(b64d(gen.split(".")[1])); Hh = json.loads(b64d(gen.split(".")[0]))
        genvals = {str(P[k]) for k in ("sub", "jti", "clientAddress", "clientHost") if k in P} | {Hh.get("kid", "")}
        vals |= {v for v in genvals if len(v) >= 8}
    vals -= listed
    other = real.get("batchl.json", ""); g = real.get("batch.json", "")
    lines = {"real-bearer-other-iss": ("x.txt", "Authorization: Bearer " + other), "real-access-token-field": ("x.txt", '"access_token":"' + other + '"'),
             "real-admin-token": ("x.txt", "Authorization: Bearer " + real.get("token.json", "")), "real-client-secret-yaml": ("x.txt", "client-secret: " + real.get("secret", "")),
             "real-genuine-on-unit25": ("c10-unit25/README.md", g), "real-admin-password": ("x.txt", "username=c10admin&password=" + real.get("password", ""))}
    miss = []
    for k, (path, line) in lines.items():
        t, _ = sb.strip_listed(line, show)
        if not (hits(t) or sb.check([(path, line)], show)): miss.append(k)
    absent = [k for k in ("batch.json", "batchl.json", "token.json", "secret", "password") if k not in real]
    print(f"real lines from this run's values: {len(lines)} — refused {len(lines)-len(miss)}{(' MISSED: '+str(miss)) if miss else ''}"
          f"{(' · values absent: '+str(absent)) if absent else ''} · run values known to the substring scan: {len(vals)}"
          f" · listed tokens among this run's values (allowed by md5): {len(listed)} · the genuine token's own values allowed in 24-show.txt only: {len(genvals)}")
    ok = ok and not miss and not absent
else:
    genvals = set()
    print("real lines: none (no run values on disk — the filing scan); patterns + s4b-show only")

fs = []
for p in open(sys.argv[4]).read().splitlines():
    if p.strip() and os.path.isfile(p): fs.append((p, open(p, errors="replace").read()))
sb.remember(show, [x for _, t in fs for x in re.findall(r"eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]*", t)])
h = 0; allowed = 0
for p, l, c, why in sb.check(fs, show):
    h += 1; print(f"  HIT {p}:{l}: s4b-show condition {c} — {why}")
for p, t in fs:
    st, n = sb.strip_listed(t, show); allowed += n
    if n: print(f"  allowed by md5 (.r-24.show): {n} listed token occurrence(s) in {os.path.basename(p)}")
    is_show = os.path.basename(p) == "24-show.txt"
    for i, line in enumerate(st.splitlines(), 1):
        k = hits(line)
        sub = [1 for v in vals if v in line and not (is_show and v in genvals)]
        if k or sub:
            h += 1; print(f"  HIT {p}:{i}: {','.join(k)}{' run-value' if sub else ''}")
    for k in ("s4-jwt", "s4-secret-block"):
        for m in V2[k].finditer(st):
            if "\n" in m.group(0): h += 1; print(f"  HIT {p}:{st[:m.start()].count(chr(10))+1}: {k} (across lines)")
print(f"files scanned: {len(fs)} · listed-token occurrences allowed by md5: {allowed} · hits: {h}")
sys.exit(0 if (ok and h == 0) else 1)
