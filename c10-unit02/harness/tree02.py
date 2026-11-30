#!/usr/bin/env python3
"""c10-unit02/harness/tree02.py — the course's harness, never TiffinBox's.
  tree02.py hash DIR              files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out)
  tree02.py make BEFORE AFTER OUT the build trees of the `tests` beat, each asserted: OUT/A = before + the starter alone (the after POM's first
                                  hunk, +4 lines); OUT/B = before + both starters (after's POM, +9); OUT/P = after minus SignedIn's CSRF-header
                                  line (the plant of R.605: exactly 1 line removed); OUT/before, OUT/after = copies
  tree02.py diffstat BEFORE AFTER files new / changed and lines + / - of the anchor change (difflib, every file)
  tree02.py csrfgrep DIR          R.605's grep: test sources holding csrf( with disable or ignoringRequestMatchers (self-tested on a plant first)"""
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

POM = "tiffinbox-web/pom.xml"
TEST_STARTER = ["    <dependency>", "      <groupId>org.springframework.boot</groupId>",
                "      <artifactId>spring-boot-starter-security-test</artifactId>", "      <scope>test</scope>", "    </dependency>"]
SIGNED = "tiffinbox-web/src/test/java/com/tiffinbox/web/SignedIn.java"
CSRF_LINE = 'b.header("X-CSRF-TOKEN", csrf);'

def make(before, after, out):
    if os.path.exists(out): shutil.rmtree(out)
    os.makedirs(out)
    for name, src in (("before", before), ("after", after)): copy(src, os.path.join(out, name))
    # A: before + the starter alone
    copy(before, os.path.join(out, "A"))
    ap = open(os.path.join(after, POM), encoding="utf-8").read().split("\n")
    idx = [i for i in range(len(ap) - 4) if ap[i:i + 5] == TEST_STARTER]
    assert len(idx) == 1, f"the test starter's block found {len(idx)} times in after's POM"
    a_pom = ap[:idx[0]] + ap[idx[0] + 5:]
    open(os.path.join(out, "A", POM), "w", encoding="utf-8").write("\n".join(a_pom))
    pA = plus_minus(os.path.join(before, POM), os.path.join(out, "A", POM))
    assert pA == (4, 0), f"A's POM moved {pA}"
    # B: before + after's POM
    copy(before, os.path.join(out, "B"))
    shutil.copy(os.path.join(after, POM), os.path.join(out, "B", POM))
    pB = plus_minus(os.path.join(before, POM), os.path.join(out, "B", POM))
    assert pB == (9, 0), f"B's POM moved {pB}"
    # P: after minus the CSRF-header line
    copy(after, os.path.join(out, "P"))
    f = os.path.join(out, "P", SIGNED); t = open(f, encoding="utf-8").read().split("\n")
    hit = [l for l in t if CSRF_LINE in l]
    assert len(hit) == 1, f"the CSRF-header line found {len(hit)} times"
    open(f, "w", encoding="utf-8").write("\n".join(l for l in t if CSRF_LINE not in l))
    pP = plus_minus(os.path.join(after, SIGNED), f)
    assert pP == (0, 1), f"P moved {pP}"
    print(f"trees: A = before + the starter alone (POM +{pA[0]} / -{pA[1]}) · B = before + both starters (POM +{pB[0]} / -{pB[1]}, test "
          f"sources = before's) · P = after minus SignedIn's CSRF-header line (+{pP[0]} / -{pP[1]}) · before, after copied")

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
