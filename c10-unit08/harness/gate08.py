#!/usr/bin/env python3
"""c10-unit08/harness/gate08.py — the course's harness, never TiffinBox's. Wraps the secrets gate v4 (S10.37 / S10.46 / R.615 / R.624):
spring-security-complete/_builders/secrets10v4.py (md5-pinned below) and its fixture c10-demo-values.txt (md5-pinned), loaded from the
builders' folder as c10-unit07's gate07.py does. Unit 08 has NO demo value: nothing hash-shaped is shown in full, ever.
  gate08.py mask RUNROOT < in > out   v4's masks (mask4) + every per-run value found under RUNROOT/*/secrets/ -> <secret>
  gate08.py scan RUNROOT FILE...      problems4(text, the run's own values, unit="08") over each file; CLEAN or the hit names; exit 1 on any hit
  gate08.py plant RUNROOT             proves the gate can refuse: a run-shaped bcrypt hash (labelled as a demo value, and bare), unit 07's demo
                                       hash on unit 08, a run value, an environment value — each refused; the masked shapes unit 08 prints
                                       ('{bcrypt}$2a$10$<53> (68)', '{bcrypt}$2a$04$<53> (68)') and a lower-case md5 pass; a mask control"""
import hashlib, importlib.util, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
BUILDERS = os.environ.get("C10_BUILDERS") or os.path.normpath(os.path.join(HERE, "../../../../spring-security-complete/_builders"))
PIN, FIXPIN = "611b9e48bc2421382bd436ee3d8ba4d0", "d448454018be05c71f83e4ce694ab832"
src, fix = os.path.join(BUILDERS, "secrets10v4.py"), os.path.join(BUILDERS, "c10-demo-values.txt")
for p, pin in ((src, PIN), (fix, FIXPIN)):
    if not os.path.exists(p) or hashlib.md5(open(p, "rb").read()).hexdigest() != pin:
        sys.exit(f"gate08: {p} is absent or not the pinned copy ({pin[:8]}…)")
spec = importlib.util.spec_from_file_location("secrets10v4", src); g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)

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
                    m = re.match(r'POSTGRES_PASSWORD=(.+)', line)
                    if m: vals.add(m.group(1))
    return sorted(vals, key=len, reverse=True)

def mask(text, root):
    t = text
    for v in run_values(root): t = t.replace(v, "<secret>")
    sid = os.environ.get("CLAUDE_CODE_SESSION_ID", "")
    if sid: t = t.replace(sid, "<session-uuid>")
    return g.mask4(t)

def scan(root, paths):
    vals = run_values(root); bad = 0
    for p in paths:
        pr = g.problems4(open(p, encoding="utf-8", errors="replace").read(), vals, unit="08")
        bad |= bool(pr)
        print(f"  gate v4 (unit 08) {os.path.basename(p)}: {'CLEAN' if not pr else 'HIT ' + ' '.join(pr)}")
    print(f"  gate v4 over {len(paths)} file(s), the run's own values {len(vals)}: {'CLEAN' if not bad else 'REFUSED'}")
    return bad

def demo_hash():
    for l in open(fix, encoding="utf-8"):
        if l.startswith("U07 hash: "): return l[10:].strip()

def plant(root):
    import secrets as s
    L = g.DEMO_LABEL; demo = demo_hash(); body = demo[demo.index("$"):]
    real = "$2a$10$" + "".join(s.choice("./ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") for _ in range(53))
    rv = "c10u08plant" + s.token_hex(8)
    os.environ["C10U08_GATE_PLANT"] = "envplant" + s.token_hex(8)
    cases = [("a run-shaped hash, bare (a row's password column)", f"Asha OWNER enabled=true customer=- {{bcrypt}}{real}", None),
             ("a run-shaped hash labelled as a demo value", f"{{bcrypt}}{real} ({L})", None),
             ("unit 07's demo hash, labelled, on unit 08", f"U07 {{bcrypt}}{body} ({L})", None),
             ("the run's own value", "password " + rv, [rv]),
             ("an environment value", "echo " + os.environ["C10U08_GATE_PLANT"], None)]
    ok = True
    for name, line, vals in cases:
        hit = g.problems4(line, vals or run_values(root), unit="08")
        print(f"  plant {name}: {'refused (' + ' '.join(hit) + ')' if hit else 'PASSED - the gate cannot refuse it'}")
        ok = ok and bool(hit)
    del os.environ["C10U08_GATE_PLANT"]
    near = f"Asha OWNER enabled=true customer=- {{bcrypt}}$2a$10$<53> (68) · Asha {{bcrypt}}$2a$04$<53> (68) · Meera NULL · {hashlib.md5(b'x').hexdigest()}"
    nh = g.problems4(near, [], unit="08")
    print(f"  near miss (unit 08's row shapes, a lower-case md5): {'passed' if not nh else 'REFUSED ' + str(nh)}")
    m = mask(f"x {{bcrypt}}{real} y", root)
    held = real not in m and "<53>" in m
    print(f"  mask control: a run-shaped hash masked to its shape (<53>): {'yes' if held else 'NO'}")
    return 0 if ok and not nh and held else 1

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "mask": sys.stdout.write(mask(sys.stdin.read(), a[1]))
    elif a[0] == "scan": sys.exit(scan(a[1], a[2:]))
    elif a[0] == "plant": sys.exit(plant(a[1]))
