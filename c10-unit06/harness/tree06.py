#!/usr/bin/env python3
"""c10-unit06/harness/tree06.py — the course's harness, never TiffinBox's.
  tree06.py hash DIR              files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out)
  tree06.py make BEFORE AFTER OUT the build trees of the `tests` beat, each asserted: OUT/P = after minus TiffinBoxAuditor.java (the
                                  plant: no AuditorAware bean, exactly 1 path removed); OUT/before, OUT/after = copies
  tree06.py diffstat BEFORE AFTER files new / changed and lines + / - of the anchor change (difflib, every file)
  tree06.py csrfgrep DIR          R.605's grep: test sources holding csrf( with disable or ignoringRequestMatchers (self-tested on a plant first)"""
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

AUDITOR = "tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxAuditor.java"
TEST = "tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerAuditByTest.java"

def make(before, after, out):
    if os.path.exists(out): shutil.rmtree(out)
    os.makedirs(out)
    for name, src in (("before", before), ("after", after)): copy(src, os.path.join(out, name))
    # P: after minus TiffinBoxAuditor.java (the AuditorAware bean) - the plant the auditor's test must turn red: exactly 1 path removed
    assert os.path.exists(os.path.join(after, AUDITOR)) and os.path.exists(os.path.join(after, TEST)), "after/ lacks the auditor or its test"
    copy(after, os.path.join(out, "P"))
    os.remove(os.path.join(out, "P", AUDITOR))
    nP = len(set(files(os.path.join(out, "P"))) ^ set(files(after)))
    assert nP == 1, f"P differs from after/ in {nP} paths"
    print("trees: P = after minus TiffinBoxAuditor.java (1 path removed: no AuditorAware bean; the tests unedited) · before, after copied")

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
