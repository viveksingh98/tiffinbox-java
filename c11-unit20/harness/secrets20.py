"""secrets19.py FILE... (Course 11 unit 20, EV20b+c 2026-12-22: unit 19's secrets19.py byte for byte but this line.) secrets23.py FILE... (unit 22's secrets22.py unchanged; unit 18's secrets18.py unchanged; unit 17's secrets17.py unchanged; unit 14's secrets14.py unchanged; unit 13.s secrets13u.py unchanged; it was unit 12.s secrets12u.py unchanged, = unit 11's secrets11u.py; it was (unit 08's secrets08.py unchanged in its gates; unit 08's password-FIELD gate: any "password" key with a value, JSON or not, in a shipped line) — Course 11's secrets gates over this unit's shipped text: v3 (`testing-spring-apps/_builders/secrets11.py`) and v4
(`secrets11v4.py`), their PATS loaded from the files (the part before `if __name__`), each file scanned line by line; prints per gate the files
and lines that hit (counts and pattern names only, never the text), then a PLANT (a copy of the first file + one Basic header line) that both
gates must refuse. Exit 0 only if every shipped file is clean and the plant is refused."""
import os, re, sys, types
B = os.environ.get("C11_BUILDERS", "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders")
def load(name):
    src = open(os.path.join(B, name)).read(); src = src[:src.index('if __name__ == "__main__":')]
    m = types.ModuleType(name); m.__dict__["__file__"] = os.path.join(B, name); exec(src, m.__dict__); return m
gates = [("v3", load("secrets11.py")), ("v4", load("secrets11v4.py"))]
def hits(pats, text):
    return [n for n, rx in pats for _ in [0] if rx.search(text)]
bad = 0
for g, m in gates:
    tot = 0; names = set()
    for f in sys.argv[1:]:
        for line in open(f, encoding="utf-8", errors="replace"):
            h = hits(m.PATS, line)
            if h: tot += 1; names.update(h)
    print(f"secrets gate {g} ({len(m.PATS)} patterns): {len(sys.argv) - 1} files · lines hit {tot}" + (f" · patterns {sorted(names)}" if names else " · CLEAN"))
    bad += tot
    import base64
    plant = open(sys.argv[1], encoding="utf-8", errors="replace").read() + "\n" + "Authori" + "zation: Basic " + base64.b64encode(b"user:planted").decode() + "\n"   # built at run time: this file holds no header
    ph = sum(1 for line in plant.splitlines() if hits(m.PATS, line))
    print(f"secrets gate {g} PLANT (the first file + one Basic header line): lines hit {ph} -> {'REFUSED' if ph else 'NOT REFUSED'}")
    bad += (ph == 0)
# ---- unit 06: the PostgreSQL password gate. Testcontainers gives its PostgreSQL a password (POSTGRES_PASSWORD in the container's Config.Env;
# docker inspect prints it). A shipped line may carry the NAME only with the mask: POSTGRES_PASSWORD=<pw>. Any other value after the name, or a
# "password" key (= or : after it) or a --password option with a value, is refused. PLANT: the first file + one line carrying the name with a value built at run time.
PG = re.compile(r"(?i)(POSTGRES_PASSWORD|spring\.datasource\.password|\bpassword)\s*[=:]\s*(?!<pw>)[\"']?[A-Za-z0-9]{3,}")
def pg_hits(text): return sum(1 for line in text.splitlines() if PG.search(line))
tot = sum(pg_hits(open(f, encoding="utf-8", errors="replace").read()) for f in sys.argv[1:])
print(f"secrets gate pg-password (unit 06 + 07 + 08): {len(sys.argv) - 1} files · lines hit {tot}" + (" · CLEAN" if tot == 0 else ""))
plant = open(sys.argv[1], encoding="utf-8", errors="replace").read() + "\nPOSTGRES_" + "PASSWORD=" + "te" + "st\n"
ph = pg_hits(plant); near = pg_hits("POSTGRES_PASSWORD=<pw> (masked)\n")
print(f"secrets gate pg-password PLANT (the first file + POSTGRES_PASSWORD with a planted value): lines hit {ph} -> {'REFUSED' if ph else 'NOT REFUSED'} · the masked form POSTGRES_PASSWORD=<pw>: lines hit {near} -> {'passes' if near == 0 else 'REFUSED (wrong)'}")
bad += tot + (ph == 0) + (near != 0)
# ---- unit 08: the password-FIELD gate. A capture may print a JSON body or a properties dump (the dev app's health body, a datasource's
# settings); any key named password (any case, quoted or not, any of = : with a value) is refused unless the value is the mask <pw>.
# PLANT: the first file + one JSON line with a password field built at run time.
PF = re.compile(r"""(?i)["']?[a-z_.-]*password["']?\s*[=:]\s*(?!<pw>)["']?[^\s"',}<]{1,}""")
def pf_hits(text): return sum(1 for line in text.splitlines() if PF.search(line))
tot = sum(pf_hits(open(f, encoding="utf-8", errors="replace").read()) for f in sys.argv[1:])
print(f"secrets gate password-field (unit 08): {len(sys.argv) - 1} files · lines hit {tot}" + (" · CLEAN" if tot == 0 else ""))
plant = open(sys.argv[1], encoding="utf-8", errors="replace").read() + '\n{"status":"UP","pass' + 'word":"' + "planted" + '"}\n'
ph = pf_hits(plant); near = pf_hits('spring.datasource.password=<pw>\n')
print(f"secrets gate password-field PLANT (the first file + a JSON password field with a planted value): lines hit {ph} -> {'REFUSED' if ph else 'NOT REFUSED'} · the masked form password=<pw>: lines hit {near} -> {'passes' if near == 0 else 'REFUSED (wrong)'}")
bad += tot + (ph == 0) + (near != 0)
sys.exit(1 if bad else 0)
