"""c10-unit18/harness/scan18.py — unit 18's secrets scan (the factory's venv python, -I -B). Never prints a value, only counts and pattern names.
Usage: scan18.py SECRETS10V4 TOOLS RUNDIR LISTFILE
  SECRETS10V4 the gate v4 (spring-security-complete/_builders/secrets10v4.py): problems4(text, run_values, unit="18")
  TOOLS       the folder holding check_unit10.py: s3_problems(text) = S10.78 (an unmasked UUID, base64 of one, a JSESSIONID / SESSION /
              remember-me value in any notation)
  RUNDIR      this run's .harness/run: every file under a secrets/ folder is read for run values (passwords, the remember-me key, the shutdown
              token, every session id and cookie value the harness saw — ids/secrets/ids — and curl jars' cookie values)
  LISTFILE    one path per line: the unit's files and this run's captures
Also refused: a raw ;jsessionid=<hex> (Tomcat's id is 32 hex characters, not a UUID — S10.78's own patterns do not see it).
Exit 0 only when no file hits AND every plant hits."""
import importlib.util, os, re, sys

v4path, tools, rundir, listfile = sys.argv[1:5]
spec = importlib.util.spec_from_file_location("secrets10v4", v4path)
g = importlib.util.module_from_spec(spec); sys.path.insert(0, os.path.dirname(v4path)); spec.loader.exec_module(g)
sys.path.insert(0, tools)
import check_unit10 as c  # noqa: E402

vals = set()
VALUE_FILES = {"asha", "ravi", "remember-me-key", "shutdown-token", "ids", "wrong", "attacker-id"}
for dp, _, fs in os.walk(rundir):
    if os.sep + "secrets" not in dp + os.sep:
        continue
    for f in fs:
        try:
            t = open(os.path.join(dp, f), errors="replace").read()
        except OSError:
            continue
        for line in t.splitlines():
            parts = line.split("\t")
            if len(parts) >= 7:                      # a curl jar line: the cookie's value
                vals.add(parts[6].strip())
            elif f in VALUE_FILES and 8 <= len(line.strip()) < 200:
                vals.add(line.strip())
vals = {v for v in vals if len(v) >= 8}
JSID = re.compile(r";jsessionid=(?!<)[0-9A-Fa-f]{8,}", re.I)


def problems(text):
    out = []
    if any(v in text for v in vals):
        out.append("run-value")
    out += [p for p in g.problems4(text, list(vals), unit="18") if p != "run-value"]
    out += c.s3_problems(text)
    if JSID.search(text):
        out.append("raw-jsessionid")
    return sorted(set(out))


paths = [l.rstrip("\n") for l in open(listfile) if l.strip()]
bad = 0
for p in paths:
    try:
        text = open(p, errors="replace").read()
    except OSError as e:
        print(f"HIT {os.path.basename(p)}: cannot be read ({e.__class__.__name__}) — a file that cannot be scanned is a failed scan"); bad += 1; continue
    pr = problems(text)
    if pr:
        bad += 1
        print(f"HIT {os.path.basename(p)}: {pr}")
print(f"run values collected: {len(vals)} (never printed) · files scanned: {len(paths)} · files with a hit: {bad}")

some = sorted(vals, key=len)[len(vals) // 2] if vals else ""
jid = next((v for v in vals if re.fullmatch(r"[0-9A-F]{32}", v)), "")
plants = [
    ("a run value (this run's password / key / token / id)", f"x {some} y"),
    ("this run's session id in an address", f"GET /copy18/whoami;jsessionid={jid} 200" if jid else ""),
    ("a session id in a Cookie header", "Cookie: JSESSIONID=0A1B2C3D4E5F60718293A4B5C6D7E8F9"),
    ("a bare UUID (a Spring Session id)", '1) "3f2b8c1e-9a4d-4e2b-8f6a-1c2d3e4f5a6b"'),
    ("a curl jar line", "127.0.0.1\tFALSE\t/\tFALSE\t0\tJSESSIONID\t0A1B2C3D4E5F60718293A4B5C6D7E8F9"),
    ("a remember-me cookie value in a Cookie header (TiffinBox's own token)", "Cookie: remember-me=QXNoYToxNzY0ODAwMDAwMDAwOlNIQTI1NjphYmNkZWYwMTIzNDU2Nzg5"),
    ("a made-up id in an address (not a run value)", "Location: /login;jsessionid=0A1B2C3D4E5F60718293A4B5C6D7E8F9"),
]
hit = 0
for name, text in plants:
    ok = bool(text) and bool(problems(text))
    hit += ok
    print(f"  plant {'HIT ' if ok else 'MISS'} {name}")
near = ["md5:9f86d081884c", "remember-me cookie set, 120 chars", "Cookie: remember-me=<value>", "Location: <host>/login;jsessionid=<session>", "JSESSIONID=<value>; Path=/; HttpOnly", "session-md5=<m>"]
nm = sum(1 for t in near if not problems(t))
print(f"plants {hit} / {len(plants)} HIT · near misses passing {nm} / {len(near)}")
sys.exit(0 if bad == 0 and hit == len(plants) and nm == len(near) and vals else 1)
