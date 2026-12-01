#!/usr/bin/env python3
"""c10-unit07/harness/gate07.py — the course's harness, never TiffinBox's. Wraps the secrets gate v4 (S10.37 / S10.46 / R.615 / R.624):
spring-security-complete/_builders/secrets10v4.py (md5-pinned below) and its fixture c10-demo-values.txt (md5-pinned), loaded from the
builders' folder (no copy in this repository: the fixture holds unit 10's demo lines, which only unit 10 may show).
  gate07.py mask RUNROOT < in > out   v4's masks (mask4: v3's 11 + Section 2's 9) + every per-run value found under RUNROOT/*/secrets/ -> <secret>;
                                       the ONE pinned literal unit 07 may show (the fixture's demo hash) is held through the masks unchanged
  gate07.py scan RUNROOT FILE...      problems4(text, the run's own values, unit="07") over each file; CLEAN or the hit names; exit 1 on any hit
  gate07.py plant RUNROOT             proves the gate can refuse: a run's REAL hash labelled as a demo value, the demo hash unlabelled, the demo
                                       hash one character off, the demo hash on unit 10, a run value, an environment value — each refused; the
                                       demo hash labelled on unit 07 and the masked shapes pass (near misses)
  gate07.py fixture                   the fixture's path (after both pins are checked)"""
import hashlib, importlib.util, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
BUILDERS = os.environ.get("C10_BUILDERS") or os.path.normpath(os.path.join(HERE, "../../../../spring-security-complete/_builders"))
PIN, FIXPIN = "611b9e48bc2421382bd436ee3d8ba4d0", "d448454018be05c71f83e4ce694ab832"
src, fix = os.path.join(BUILDERS, "secrets10v4.py"), os.path.join(BUILDERS, "c10-demo-values.txt")
for p, pin in ((src, PIN), (fix, FIXPIN)):
    if not os.path.exists(p) or hashlib.md5(open(p, "rb").read()).hexdigest() != pin:
        sys.exit(f"gate07: {p} is absent or not the pinned copy ({pin[:8]}…)")
spec = importlib.util.spec_from_file_location("secrets10v4", src); g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
BC = re.compile(r"\$2[aby]\$\d\d\$[./A-Za-z0-9]{53}")
ALLOWED07 = {m for (k, m) in g.SHOW10["07"]}

def run_values(root):
    vals = set()
    if root and os.path.isdir(root):
        for dp, dn, fn in os.walk(root):
            if "/secrets/" not in dp + "/": continue
            for f in fn:
                try: t = open(os.path.join(dp, f), encoding="utf-8", errors="replace").read()
                except OSError: continue
                for line in t.splitlines():
                    for v in re.findall(r"[A-Za-z0-9_-]{16,}", line):
                        if re.search(r"[0-9]", v): vals.add(v)
                    m = re.match(r'user = "[A-Za-z]+:(.+)"', line)
                    if m: vals.add(m.group(1))
    return sorted(vals, key=len, reverse=True)

def mask(text, root):
    keep = {}
    def hold(m):
        if hashlib.md5(m.group(0).encode()).hexdigest() in ALLOWED07:
            k = f"\x00{len(keep)}\x00"; keep[k] = m.group(0); return k
        return m.group(0)
    t = BC.sub(hold, text)
    for v in run_values(root): t = t.replace(v, "<secret>")
    sid = os.environ.get("CLAUDE_CODE_SESSION_ID", "")
    if sid: t = t.replace(sid, "<session-uuid>")
    t = g.mask4(t)
    for k, v in keep.items(): t = t.replace(k, v)
    return t

def scan(root, paths):
    vals = run_values(root); bad = 0
    for p in paths:
        pr = g.problems4(open(p, encoding="utf-8", errors="replace").read(), vals, unit="07")
        bad |= bool(pr)
        print(f"  gate v4 (unit 07) {os.path.basename(p)}: {'CLEAN' if not pr else 'HIT ' + ' '.join(pr)}")
    print(f"  gate v4 over {len(paths)} file(s), the run's own values {len(vals)}: {'CLEAN' if not bad else 'REFUSED'}")
    return bad

def demo_hash():
    for l in open(fix, encoding="utf-8"):
        if l.startswith("U07 hash: "): return l[10:].strip()

def plant(root):
    import secrets as s
    L = g.DEMO_LABEL; demo = demo_hash(); body = demo[demo.index("$"):]
    real = "$2a$10$" + "".join(s.choice("./ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") for _ in range(53))
    off = body[:-1] + ("a" if body[-1] != "a" else "b")
    rv = "c10u07plant" + s.token_hex(8)
    os.environ["C10U07_GATE_PLANT"] = "envplant" + s.token_hex(8)
    cases = [("a run's real hash labelled as a demo value", f"U07 {{bcrypt}}{real} ({L})", "07", None),
             ("the demo hash with no label on its line", f"U07 {{bcrypt}}{body}\n({L})", "07", None),
             ("the demo hash one character off, labelled", f"U07 {{bcrypt}}{off} ({L})", "07", None),
             ("the demo hash labelled, on unit 10", f"U07 {{bcrypt}}{body} ({L})", "10", None),
             ("the run's own value", "password " + rv, "07", [rv]),
             ("an environment value", "echo " + os.environ["C10U07_GATE_PLANT"], "07", None)]
    ok = True
    for name, line, unit, vals in cases:
        hit = g.problems4(line, vals or run_values(root), unit=unit)
        print(f"  plant {name}: {'refused (' + ' '.join(hit) + ')' if hit else 'PASSED - the gate cannot refuse it'}")
        ok = ok and bool(hit)
    del os.environ["C10U07_GATE_PLANT"]
    near = f"U07 {{bcrypt}}{body} ({L})\n{{bcrypt}}$2a$10$<53> · $argon2id$v=19$m=16384,t=2,p=1$<salt>$<digest> · {hashlib.md5(b'x').hexdigest()}"
    nh = g.problems4(near, [], unit="07")
    print(f"  near miss (the demo hash labelled on unit 07, the masked shapes, a lower-case md5): {'passed' if not nh else 'REFUSED ' + str(nh)}")
    m = mask(f"x {{bcrypt}}{body} y {{bcrypt}}{real}", root)
    held = body in m and real not in m and "<53>" in m
    print(f"  mask control: the pinned demo hash kept, a run's real hash masked to <53>: {'yes' if held else 'NO'}")
    return 0 if ok and not nh and held else 1

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "mask": sys.stdout.write(mask(sys.stdin.read(), a[1]))
    elif a[0] == "scan": sys.exit(scan(a[1], a[2:]))
    elif a[0] == "plant": sys.exit(plant(a[1]))
    elif a[0] == "fixture": print(fix)
