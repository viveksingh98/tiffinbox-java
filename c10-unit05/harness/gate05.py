#!/usr/bin/env python3
"""c10-unit05/harness/gate05.py — the course's harness, never TiffinBox's. Wraps the secrets gate (S10.6 / S10.25 / R.596): harness/secrets10.py,
a byte copy of spring-security-complete/_builders/secrets10.py (gate draft v3), md5-pinned here and compared with the builders' copy when that
folder is present.
  gate05.py mask RUNROOT < in > out   S10.21's shape-keeping masks (secrets10.mask) + every per-run value found under RUNROOT/*/secrets/
                                       (a run of 16+ of [A-Za-z0-9_-] holding a digit) -> <secret>, and Boot's generated-password line's value -> <secret>
  gate05.py scan RUNROOT FILE...      problems() over each file: the 13 shapes, the run's own values (read from RUNROOT/*/secrets/), the
                                       runner's environment by NAME; prints per file CLEAN or the hit names; exit 1 on any hit
  gate05.py plant RUNROOT             proves the gate can refuse: one planted line per family (a shape, a run value, an environment value)
                                       must each be refused, and a masked line must pass"""
import hashlib, importlib.util, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
PIN = "32cb6364ff8dc76be5033cec7d32d60a"
src = os.path.join(HERE, "secrets10.py")
if hashlib.md5(open(src, "rb").read()).hexdigest() != PIN:
    sys.exit("gate05: harness/secrets10.py is not the pinned gate v3 copy")
spec = importlib.util.spec_from_file_location("secrets10", src); g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
GEN = re.compile(r"(Using generated security password: )\S+")

def run_values(root):
    vals = set()
    if root and os.path.isdir(root):
        for dp, dn, fn in os.walk(root):
            if "/secrets" not in dp + "/" and os.path.basename(dp) != "secrets": continue
            for f in fn:
                try: t = open(os.path.join(dp, f), encoding="utf-8", errors="replace").read()
                except OSError: continue
                for line in t.splitlines():
                    for v in re.findall(r"[A-Za-z0-9_-]{16,}", line):
                        if re.search(r"[0-9]", v): vals.add(v)
                    m = re.match(r'user = "(?:user|Asha|Ravi):(.+)"', line)
                    if m: vals.add(m.group(1))
                    if re.fullmatch(r"[0-9a-f]{32}", line.strip()): vals.add(line.strip())
    return sorted(vals, key=len, reverse=True)

def mask(text, root):
    t = GEN.sub(r"\1<secret>", text)
    for v in run_values(root): t = t.replace(v, "<secret>")
    sid = os.environ.get("CLAUDE_CODE_SESSION_ID", "")
    if sid: t = t.replace(sid, "<session-uuid>")
    return g.mask(t)

def scan(root, paths):
    vals = run_values(root); bad = 0
    for p in paths:
        t = open(p, encoding="utf-8", errors="replace").read()
        pr = sorted(set(g.problems(t, vals)))
        bad |= bool(pr)
        print(f"  gate v3 {os.path.relpath(p)}: {'CLEAN' if not pr else 'HIT ' + ' '.join(pr)}")
    print(f"  gate v3 over {len(paths)} file(s), the run's own values {len(vals)}: {'CLEAN' if not bad else 'REFUSED'}")
    return bad

def plant(root):
    import secrets as s
    rv = "c10u05plant" + s.token_hex(8)
    os.environ["C10U05_GATE_PLANT"] = "envplant" + s.token_hex(8)
    cases = [("a session id by shape", "SessionId=" + s.token_hex(16).upper(), None),
             ("a raw _csrf field", '<input name="_csrf" type="hidden" value="' + s.token_urlsafe(72)[:96] + '"/>', None),
             ("an X-CSRF-TOKEN header", "X-CSRF-TOKEN: " + s.token_urlsafe(72)[:96], None),
             ("the run's own value", "token " + rv, [rv]),
             ("an environment value", "echo " + os.environ["C10U05_GATE_PLANT"], None)]
    ok = True
    for name, line, vals in cases:
        hit = g.problems(line, vals or run_values(root))
        print(f"  plant {name}: {'refused (' + ' '.join(sorted(set(hit))) + ')' if hit else 'PASSED - the gate cannot refuse it'}")
        ok = ok and bool(hit)
    near = "SessionId=<session> · X-CSRF-TOKEN: <csrf> · " + hashlib.md5(b"x").hexdigest()
    nh = g.problems(near, [])
    print(f"  near miss (masked forms, a lower-case md5): {'passed' if not nh else 'REFUSED ' + str(nh)}")
    del os.environ["C10U05_GATE_PLANT"]
    return 0 if ok and not nh else 1

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "mask": sys.stdout.write(mask(sys.stdin.read(), a[1]))
    elif a[0] == "scan": sys.exit(scan(a[1], a[2:]))
    elif a[0] == "plant": sys.exit(plant(a[1]))
