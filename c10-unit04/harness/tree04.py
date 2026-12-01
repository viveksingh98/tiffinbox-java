#!/usr/bin/env python3
"""c10-unit04/harness/tree04.py — the course's harness, never TiffinBox's.
  tree04.py hash DIR              files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out)
  tree04.py make BEFORE AFTER OUT the build trees of the `tests` beat, each asserted: OUT/A = before + TiffinBoxSecurity.java alone (the
                                  tests unedited); OUT/P = after minus SignedIn's CSRF-header line (the plant of R.605: exactly 1 line
                                  removed); OUT/before, OUT/after = copies
  tree04.py diffstat BEFORE AFTER files new / changed and lines + / - of the anchor change (difflib, every file)
  tree04.py csrfgrep DIR          R.605's grep: test sources holding csrf( with disable or ignoringRequestMatchers (self-tested on a plant first)"""
import difflib, hashlib, os, re, shutil, sys

SKIP = {"target", ".m2-demo", "secrets", ".harness"}

def files(d):
    out = []
    for root, dirs, fs in os.walk(d):
        dirs[:] = sorted(x for x in dirs if x not in SKIP)
        for f in sorted(fs):
            p = os.path.join(root, f)
            out.append(os.path.relpath(p, d))
    return sorted(out)

def thash(d):
    lines = [f"{p} {hashlib.md5(open(os.path.join(d, p), 'rb').read()).hexdigest()}" for p in files(d)]
    return len(lines), hashlib.md5(("\n".join(lines) + "\n").encode()).hexdigest()

def copy(a, b):
    shutil.copytree(a, b, ignore=shutil.ignore_patterns(*SKIP))

def plus_minus(a, b):
    la = open(a, encoding="utf-8").read().splitlines() if a and os.path.exists(a) else []
    lb = open(b, encoding="utf-8").read().splitlines() if b and os.path.exists(b) else []
    p = m = 0
    for l in difflib.unified_diff(la, lb, lineterm="", n=0):
        if l.startswith("+") and not l.startswith("+++"): p += 1
        elif l.startswith("-") and not l.startswith("---"): m += 1
    return p, m

SIGNED = "tiffinbox-web/src/test/java/com/tiffinbox/web/SignedIn.java"
CSRF_LINE = 'b.header("X-CSRF-TOKEN", csrf);'
CHAIN = "tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java"

def make(before, after, out):
    if os.path.exists(out): shutil.rmtree(out)
    os.makedirs(out)
    for name, src in (("before", before), ("after", after)): copy(src, os.path.join(out, name))
    # A: before + the chain alone (TiffinBoxSecurity.java, the tests unedited) - the tests the new chain breaks (S10.12)
    copy(before, os.path.join(out, "A"))
    assert not os.path.exists(os.path.join(before, CHAIN)), "before/ already holds the chain"
    shutil.copy(os.path.join(after, CHAIN), os.path.join(out, "A", CHAIN))
    nA = len(set(files(os.path.join(out, "A"))) ^ set(files(before)))
    assert nA == 1, f"A differs from before/ in {nA} paths"
    # P: after minus SignedIn's CSRF-header line (R.605's plant: exactly 1 line removed)
    copy(after, os.path.join(out, "P"))
    f = os.path.join(out, "P", SIGNED); t = open(f, encoding="utf-8").read().split("\n")
    hit = [l for l in t if CSRF_LINE in l]
    assert len(hit) == 1, f"the CSRF-header line found {len(hit)} times"
    open(f, "w", encoding="utf-8").write("\n".join(l for l in t if CSRF_LINE not in l))
    pP = plus_minus(os.path.join(after, SIGNED), f)
    assert pP == (0, 1), f"P moved {pP}"
    print(f"trees: A = before + TiffinBoxSecurity.java alone (1 path added, the tests unedited) · P = after minus SignedIn's CSRF-header line "
          f"(+{pP[0]} / -{pP[1]}) · before, after copied")

def diffstat(before, after):
    import subprocess
    fb, fa = set(files(before)), set(files(after))
    new = sorted(fa - fb); gone = sorted(fb - fa)
    r = subprocess.run(["git", "diff", "--no-index", "--numstat", before, after], capture_output=True, text=True)
    rows = []; tp = tm = 0; sp = sm = 0; nf = 0
    for l in r.stdout.splitlines():
        pl, mi, p = l.split("\t", 2)
        p = p.split(" => ")[-1].rstrip("}").replace(after.rstrip("/") + "/", "").replace("{", "")
        p = re.sub(r"^.*?/(?=(README\.md|pom\.xml|tiffinbox-|Dockerfile|compose\.yaml))", "", p, count=1)
        pl, mi = int(pl), int(mi); tp += pl; tm += mi
        rows.append(f"   {'new' if p in new else 'changed'} {p} +{pl} / -{mi}")
        if p != "README.md": sp += pl; sm += mi; nf += 1
    changed = len(rows) - len(new)
    print(f"the anchor change (git diff --no-index --numstat before after): {len(new)} new, {changed} changed, {len(gone)} removed · +{tp} / -{tm} lines")
    print("\n".join(sorted(rows)))
    print(f"without the README: {nf} files +{sp} / -{sm}")

RX = re.compile(r"csrf\(.*(disable|ignoringRequestMatchers)|(disable|ignoringRequestMatchers).*csrf\(")
def csrfgrep(d):
    plant = '        http.csrf(c -> c.disable());'
    assert RX.search(plant) and RX.search('http.csrf(c -> c.ignoringRequestMatchers("/x"));') and not RX.search('.with(csrf())')
    print("R.605 grep self-test: the two planted lines caught, `.with(csrf())` passes")
    n = 0; tests = 0
    for root, dirs, fs in os.walk(d):
        dirs[:] = [x for x in dirs if x not in SKIP]
        if "/src/test/" not in root + "/": continue
        for f in fs:
            if f.endswith(".java"):
                tests += 1
                for i, l in enumerate(open(os.path.join(root, f), encoding="utf-8"), 1):
                    if RX.search(l): n += 1; print(f"   HIT {os.path.relpath(os.path.join(root, f), d)}:{i}")
    print(f"R.605 grep over {tests} test sources: {n} line(s) disable or ignore CSRF")
    return n

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "hash": n, h = thash(a[1]); print(f"{n} {h}")
    elif a[0] == "make": make(*a[1:4])
    elif a[0] == "diffstat": diffstat(a[1], a[2])
    elif a[0] == "csrfgrep": sys.exit(1 if csrfgrep(a[1]) else 0)
