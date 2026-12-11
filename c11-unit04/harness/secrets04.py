"""secrets04.py FILE... — Course 11's secrets gates over this unit's shipped text: v3 (`testing-spring-apps/_builders/secrets11.py`) and v4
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
# EV04b: the mask row's plant through the gates - the mask line with the profile yaml's RAW token in place of its shape. Printed for the record
# only (not counted): the gates are pattern lists and need not know this value; the scan's value list (scan.sh, plant11) is what refuses it.
tok = ""
for line in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "probe04", "application-test.yaml")):
    m = re.match(r"\s*shutdown-token:\s*(\S+)", line)
    if m: tok = m.group(1); break
for g, m in gates:
    line = "U04 MASKPLANT cooks=2 · token=" + tok + " · activeProfiles=test"
    print(f"secrets gate {g} TOKEN PLANT (the mask line with the raw profile-yaml token, not counted): {'REFUSED' if hits(m.PATS, line) else 'not refused (no pattern for this value; scan.sh plant11 refuses it)'}")
sys.exit(1 if bad else 0)
