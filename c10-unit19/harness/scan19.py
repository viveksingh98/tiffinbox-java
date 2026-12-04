"""c10-unit19/harness/scan19.py — unit 19's secrets scan (the factory's venv python, -I -B). Never prints a value, only counts and pattern names.
Usage: scan19.py SECRETS10V4 TOOLS RUNDIR LISTFILE
  SECRETS10V4 the gate v4 (spring-security-complete/_builders/secrets10v4.py): problems4(text, run_values, unit="19")
  TOOLS       the folder holding check_unit10.py: s3_problems(text) = S10.78 (an unmasked UUID, base64 of one, a JSESSIONID / SESSION /
              remember-me value in any notation)
  RUNDIR      this run's .harness/run: every file under a secrets/ folder is read for run values (passwords, the remember-me key, the shutdown
              token, every session id, SESSION, JSESSIONID and remember-me value the harness saw — ids/secrets/ids — curl jars' cookie values,
              and the Basic client's netrc line)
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
VALUE_FILES = {"asha", "ravi", "remember-me-key", "shutdown-token", "ids"}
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
    out += [p for p in g.problems4(text, list(vals), unit="19") if p != "run-value"]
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
sv = next((v for v in vals if re.fullmatch(r"[A-Za-z0-9+/=]{48}", v)), "")
def _dec(v):
    import base64
    try:
        return base64.b64decode(v + "=" * (-len(v) % 4))
    except Exception:
        return b""
rmv = next((v for v in vals if _dec(v).startswith(b"Ravi:")), "")
uid = next((v for v in vals if re.fullmatch(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", v)), "")
plants = [
    ("a run value (this run's password / key / token / id)", f"x {some} y"),
    ("this run's SESSION value in a Cookie header", f"Cookie: SESSION={sv}" if sv else ""),
    ("this run's decoded session id, bare", f"the id {uid} here" if uid else ""),
    ("a bare UUID (a Spring Session id) as redis-cli prints a member", '1) "3f2b8c1e-9a4d-4e2b-8f6a-1c2d3e4f5a6b"'),
    ("a Redis key with its id", "spring:session:sessions:3f2b8c1e-9a4d-4e2b-8f6a-1c2d3e4f5a6b"),
    ("a curl jar line", "127.0.0.1\tFALSE\t/\tFALSE\t0\tSESSION\tM2YyYjhjMWUtOWE0ZC00ZTJiLThmNmEtMWMyZDNlNGY1YTZi"),
    ("this run's remember-me value in a Cookie header", f"Cookie: remember-me={rmv}" if rmv else ""),
    ("a redis-cli SMEMBERS line with a bare id", '1) "' + "-".join(("9c1e2f3a", "4b5c", "4d6e", "8f70", "a1b2c3d4e5f6")) + '"'),
]
hit = 0
for name, text in plants:
    ok = bool(text) and bool(problems(text))
    hit += ok
    print(f"  plant {'HIT ' if ok else 'MISS'} {name}")
near = ["md5:9f86d081884c", "spring:session:sessions:<session>", "Set-Cookie: SESSION=<value>; Path=/; HttpOnly; SameSite=Lax", "session-md5=<m>", '     1) "<session>"', "Set-Cookie: SESSION,remember-me", "tag:tiffinbox.example,2026:session-store-not-indexed"]
nm = sum(1 for t in near if not problems(t))
print(f"plants {hit} / {len(plants)} HIT · near misses passing {nm} / {len(near)}")
sys.exit(0 if bad == 0 and hit == len(plants) and nm == len(near) and vals else 1)
