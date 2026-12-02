#!/usr/bin/env python3
"""c10-unit13/harness/tree13.py — the course's harness, never TiffinBox's (c10-unit12's tree12.py with this unit's trees).
  tree13.py hash DIR              files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out)
  tree13.py make BEFORE AFTER OUT the build trees of the `tests` beat, each asserted to differ from after/ in exactly the file it names:
                                  pIP BLUE's plant (_research/s2-blue-2026-12-01/trees/u13-plant-ip.diff): rpId 127.0.0.1 - the
                                  exercise's broken state · pW the exercise's refused answer: the IP rpId kept AND allowedOrigins given
                                  the IP origin too · before, after = copies
  tree13.py sec KIND AFTER        TiffinBoxSecurity.java of after/ (after, solution), pIP (broken) or pW (ipallowed) to stdout
  tree13.py diffstat BEFORE AFTER files new / changed and lines + / - (blank lines counted apart) of the anchor change
  tree13.py csrfgrep DIR          R.605's grep: test sources holding csrf( with disable or ignoringRequestMatchers (self-tested first)
  tree13.py hashgrep DIR          ev08's check re-run: {bcrypt} / $2a$ / {noop} followed by a value in the tree (self-tested)
  tree13.py ddl JAR               the WebAuthn tables Spring Security ships as DDL in a jar: file, table and column names only
  tree13.py bom M2                the Jackson versions the pin manages (spring-boot-dependencies 4.1.3's own properties, read from the seed)"""
import hashlib, os, re, shutil, subprocess, sys, zipfile

SKIP = {"target", ".m2-demo", "secrets", ".harness"}
W = "tiffinbox-web/src/main/java/com/tiffinbox/web/"
SEC = W + "TiffinBoxSecurity.java"

def files(d):
    out = []
    for root, dirs, fs in os.walk(d):
        dirs[:] = sorted(x for x in dirs if x not in SKIP)
        for f in sorted(fs): out.append(os.path.relpath(os.path.join(root, f), d))
    return sorted(out)

def thash(d):
    lines = [f"{p} {hashlib.md5(open(os.path.join(d, p), 'rb').read()).hexdigest()}" for p in files(d)]
    return len(lines), hashlib.md5(("\n".join(lines) + "\n").encode()).hexdigest()

def copy(a, b): shutil.copytree(a, b, ignore=shutil.ignore_patterns(*SKIP))

RP = '.webAuthn(w -> w.rpName("TiffinBox").rpId("localhost").allowedOrigins(passkeyOrigin));'
PLANTS = {
 'pIP': [(SEC, RP, '.webAuthn(w -> w.rpName("TiffinBox").rpId("127.0.0.1").allowedOrigins(passkeyOrigin));')],
 'pW': [(SEC, RP, '.webAuthn(w -> w.rpName("TiffinBox").rpId("127.0.0.1").allowedOrigins(passkeyOrigin, passkeyOrigin.replace("localhost", "127.0.0.1")));')],
}
ORDER = ['pIP', 'pW']

def text(after, f): return open(os.path.join(after, f), encoding="utf-8").read()
def planted(after, name):
    out = {}
    for f, o, n in PLANTS[name]:
        t = out.get(f, text(after, f)); assert t.count(o) == 1, f"{name}: its line not found once in {f}"; out[f] = t.replace(o, n)
    return out

def make(before, after, out):
    if os.path.exists(out): shutil.rmtree(out)
    os.makedirs(out)
    for name, src in (("before", before), ("after", after)): copy(src, os.path.join(out, name))
    for name in ORDER:
        edits = planted(after, name); copy(after, os.path.join(out, name))
        for f, t in edits.items(): open(os.path.join(out, name, f), "w", encoding="utf-8").write(t)
        diff = [p for p in files(after) if open(os.path.join(after, p), "rb").read() != open(os.path.join(out, name, p), "rb").read()]
        assert sorted(diff) == sorted(edits) and set(files(after)) == set(files(os.path.join(out, name))), f"{name} differs from after/ in {diff}"
        print(f"   {name}: differs from after/ in {', '.join(os.path.basename(p) for p in sorted(edits))} only ({sum(1 for _ in PLANTS[name])} replacement(s))")
    print("trees: pIP and pW built from after/, each asserted; before, after copied")

def sec_text(after, kind):
    return {"after": lambda: text(after, SEC), "solution": lambda: text(after, SEC), "broken": lambda: planted(after, "pIP")[SEC],
            "ipallowed": lambda: planted(after, "pW")[SEC]}[kind]()

def diffstat(before, after):
    fb, fa = set(files(before)), set(files(after))
    new = sorted(fa - fb); gone = sorted(fb - fa); rows = []; tp = tm = tb = 0
    for p in sorted(fa | fb):
        a = open(os.path.join(before, p), encoding="utf-8").read().splitlines() if p in fb else []
        b = open(os.path.join(after, p), encoding="utf-8").read().splitlines() if p in fa else []
        if a == b: continue
        import difflib
        plus = minus = blank = 0
        for l in difflib.unified_diff(a, b, lineterm="", n=0):
            if l.startswith("+++") or l.startswith("---") or l.startswith("@@"): continue
            if l.startswith("+"): plus += 1; blank += (l[1:].strip() == "")
            elif l.startswith("-"): minus += 1
        tp += plus; tm += minus; tb += blank
        rows.append(f"   {'new' if p in new else 'changed'} {p} +{plus} ({blank} blank) / -{minus}")
    print(f"the anchor change (difflib over before/ after/): {len(new)} new, {len(rows) - len(new)} changed, {len(gone)} removed · +{tp} ({tb} blank) / -{tm} lines in {len(rows)} files")
    print("\n".join(rows))
def walk_lines(d, part):
    for root, dirs, fs in os.walk(d):
        dirs[:] = [x for x in dirs if x not in SKIP]
        if part and part not in root + "/": continue
        for f in fs:
            if f.endswith(".java") or not part:
                p = os.path.join(root, f)
                try: lines = open(p, encoding="utf-8").read().splitlines()
                except (UnicodeDecodeError, OSError): continue
                yield os.path.relpath(p, d), lines

RX = re.compile(r"csrf\(.*(disable|ignoringRequestMatchers)|(disable|ignoringRequestMatchers).*csrf\(")
def csrfgrep(d):
    assert RX.search('        http.csrf(c -> c.disable());') and RX.search('http.csrf(c -> c.ignoringRequestMatchers("/x"));') and not RX.search('.with(csrf())')
    print("R.605 grep self-test: the two planted lines caught, `.with(csrf())` passes")
    n = tests = 0
    for p, lines in walk_lines(d, "/src/test/"):
        tests += 1
        for i, l in enumerate(lines, 1):
            if RX.search(l): n += 1; print(f"   HIT {p}:{i}")
    print(f"R.605 grep over {tests} test sources: {n} line(s) disable or ignore CSRF")

HX = re.compile(r"\$2[aby]\$[0-9]{2}\$[./A-Za-z0-9]{20,}|\{noop\}[^\s\"'<]{4,}")
def hashgrep(d):
    assert HX.search("password = '{bcrypt}$2a$10$abcdefghijklmnopqrstuv'") and not HX.search("'{bcrypt}' prefix") and not HX.search("{bcrypt}$2a$10$<53>")
    print("hashgrep self-test: a planted {bcrypt}$2a$ value caught, the bare prefix and the masked shape pass")
    n = nf = 0
    for p, lines in walk_lines(d, ""):
        nf += 1
        for i, l in enumerate(lines, 1):
            if HX.search(l): n += 1; print(f"   HIT {p}:{i}")
    print(f"hashgrep over {nf} files of {os.path.basename(os.path.abspath(d))}: {n} line(s) hold a password hash or a {{noop}} value")

def ddl(jar):
    z = zipfile.ZipFile(jar); n = 0
    for name in sorted(x for x in z.namelist() if re.search(r"(user-credentials|user-entities)-schema(-postgres)?\.sql$", x)):
        t = z.read(name).decode()
        for tm in re.finditer(r"create table (\w+)\s*\((.*?)\);", t, re.S | re.I):
            cols = [c.strip().split()[0] for c in tm.group(2).split(",\n") if c.strip() and not c.strip().lower().startswith(("constraint", "primary"))]
            n += 1; print(f"   {os.path.basename(name)}: create table {tm.group(1)} ({len(cols)} columns: {', '.join(cols)})")
    print(f"   WebAuthn DDL files in {os.path.basename(jar)}: tables {n}")

def bom(m2):
    p = os.path.join(m2, "org/springframework/boot/spring-boot-dependencies/4.1.3/spring-boot-dependencies-4.1.3.pom")
    t = open(p, encoding="utf-8").read()
    for k in ("jackson-bom.version", "jackson-2-bom.version"):
        m = re.search(rf"<{re.escape(k)}>([^<]+)</", t); print(f"   spring-boot-dependencies 4.1.3 manages {k} = {m.group(1) if m else 'absent'}")

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "hash": n, h = thash(a[1]); print(f"{n} {h}")
    elif a[0] == "make": make(*a[1:4])
    elif a[0] == "sec": sys.stdout.write(sec_text(a[2], a[1]))
    elif a[0] == "diffstat": diffstat(a[1], a[2])
    elif a[0] == "csrfgrep": csrfgrep(a[1])
    elif a[0] == "hashgrep": hashgrep(a[1])
    elif a[0] == "ddl": ddl(a[1])
    elif a[0] == "bom": bom(a[1])
