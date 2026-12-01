#!/usr/bin/env python3
"""c10-unit08/harness/tree08.py — the course's harness, never TiffinBox's.
  tree08.py hash DIR              files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out)
  tree08.py make BEFORE AFTER OUT the build trees of the `tests` beat, each asserted to differ from after/ in exactly the file it names:
                                  P1 = the in-memory store restored (before/'s TiffinBoxSecurity.java: no table store, no runner, no encoder bean)
                                  P2 = no password service (TiffinBoxUsers implements UserDetailsService only - BLUE's p08-nopwsvc plant)
                                  P3 = the config-tree runner removed (the exercise's broken state); before, after = copies
  tree08.py sec KIND OUT          writes TiffinBoxSecurity.java of after/ (KIND=after) or P3 (KIND=broken) to OUT (the exercise's files)
  tree08.py diffstat BEFORE AFTER files new / changed and lines + / - of the anchor change (git diff --no-index --numstat)
  tree08.py csrfgrep DIR          R.605's grep: test sources holding csrf( with disable or ignoringRequestMatchers (self-tested on a plant first)
  tree08.py hashgrep DIR          S10.5: lines of DIR (git-tracked text) holding {bcrypt} / {noop} / $2a$ followed by a VALUE (self-tested on planted lines)"""
import difflib, hashlib, os, re, shutil, subprocess, sys

SKIP = {"target", ".m2-demo", "secrets", ".harness"}
SEC = "tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java"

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

def no_pwsvc(t):
    a = "static final class TiffinBoxUsers implements UserDetailsService, org.springframework.security.core.userdetails.UserDetailsPasswordService {"
    b = "        @Override\n        public org.springframework.security.core.userdetails.UserDetails updatePassword("
    assert t.count(a) == 1 and t.count(b) == 1, "P2: the two lines not found once each"
    return t.replace(a, "static final class TiffinBoxUsers implements UserDetailsService {   // PLANT: no UserDetailsPasswordService").replace(b, b.replace("        @Override\n", ""))

def no_runner(t):
    rx = re.compile(r"\n    /\*\* Course 10, unit 08: a row with no hash gets one at start.*?\n    }\n(?=}\n$)", re.S)
    assert len(rx.findall(t)) == 1, "P3: the runner's method not found once"
    return rx.sub("\n", t)

def sec_text(after, kind):
    t = open(os.path.join(after, SEC), encoding="utf-8").read()
    return t if kind == "after" else no_runner(t)

def make(before, after, out):
    if os.path.exists(out): shutil.rmtree(out)
    os.makedirs(out)
    for name, src in (("before", before), ("after", after)): copy(src, os.path.join(out, name))
    t = open(os.path.join(after, SEC), encoding="utf-8").read()
    plants = {"P1": open(os.path.join(before, SEC), encoding="utf-8").read(), "P2": no_pwsvc(t), "P3": no_runner(t)}
    for name, text in plants.items():
        copy(after, os.path.join(out, name)); open(os.path.join(out, name, SEC), "w", encoding="utf-8").write(text)
        diff = [p for p in files(after) if open(os.path.join(after, p), "rb").read() != open(os.path.join(out, name, p), "rb").read()]
        assert diff == [SEC] and set(files(after)) == set(files(os.path.join(out, name))), f"{name} differs from after/ in {diff}"
    print("trees: P1 = after with before/'s TiffinBoxSecurity.java (the in-memory store back) · P2 = after, TiffinBoxUsers without UserDetailsPasswordService · "
          "P3 = after, the config-tree runner removed · each differs from after/ in TiffinBoxSecurity.java only, the tests unedited · before, after copied")

def diffstat(before, after):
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
    print(f"the anchor change (git diff --no-index --numstat before after): {len(new)} new, {len(rows) - len(new)} changed, {len(gone)} removed · +{tp} / -{tm} lines")
    print("\n".join(sorted(rows)))
    print(f"without the README: {nf} files +{sp} / -{sm}")

RX = re.compile(r"csrf\(.*(disable|ignoringRequestMatchers)|(disable|ignoringRequestMatchers).*csrf\(")
def csrfgrep(d):
    assert RX.search('        http.csrf(c -> c.disable());') and RX.search('http.csrf(c -> c.ignoringRequestMatchers("/x"));') and not RX.search('.with(csrf())')
    print("R.605 grep self-test: the two planted lines caught, `.with(csrf())` passes")
    n = tests = 0
    for root, dirs, fs in os.walk(d):
        dirs[:] = [x for x in dirs if x not in SKIP]
        if "/src/test/" not in root + "/": continue
        for f in fs:
            if f.endswith(".java"):
                tests += 1
                for i, l in enumerate(open(os.path.join(root, f), encoding="utf-8"), 1):
                    if RX.search(l): n += 1; print(f"   HIT {os.path.relpath(os.path.join(root, f), d)}:{i}")
    print(f"R.605 grep over {tests} test sources: {n} line(s) disable or ignore CSRF")

# a stored-password VALUE: {bcrypt}/{noop}/{sha256}... followed by a non-placeholder character, or a bcrypt $2x$NN$ followed by salt characters
HX = re.compile(r"\{(bcrypt|noop|sha256|pbkdf2|argon2|scrypt)\}[^\s\"'<}),;`$]|\$2[aby]\$[0-9]{2}\$[./A-Za-z0-9]{4,}")
def hashgrep(d):
    fake = "$2a$10$" + "N" * 53
    planted = ['INSERT INTO app_user VALUES (\'Asha\', \'{bcrypt}' + fake + '\');', 'password: "{noop}hunter2"']
    near = ['"{bcrypt}$2a$10$<53>"', 'startsWith("{bcrypt}$2a$10$")', 'gets {@code {bcrypt}} of', '"{bcrypt}" + new BCryptPasswordEncoder(4)']
    assert all(HX.search(p) for p in planted) and not any(HX.search(x) for x in near), "hashgrep self-test"
    print(f"hashgrep self-test: {len(planted)} planted lines caught ({{bcrypt}} + a hash, {{noop}} + a value), {len(near)} placeholder / prefix-only lines pass")
    tracked = subprocess.run(["git", "-C", d, "ls-files", "-z", "-co", "--exclude-standard", "--", "."], capture_output=True, text=True).stdout.split("\0")
    n = nf = 0
    for p in filter(None, tracked):
        fp = os.path.join(d, p)
        try: t = open(fp, encoding="utf-8").read()
        except (OSError, UnicodeDecodeError): continue
        nf += 1
        for i, l in enumerate(t.splitlines(), 1):
            if HX.search(l): n += 1; print(f"   HIT {p}:{i}")
    print(f"hashgrep over {nf} git-listed text files (tracked + untracked, not ignored) of {os.path.basename(os.path.abspath(d))}: {n} line(s) hold a stored-password value")

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "hash": n, h = thash(a[1]); print(f"{n} {h}")
    elif a[0] == "make": make(*a[1:4])
    elif a[0] == "sec": sys.stdout.write(sec_text(a[2], a[1]))
    elif a[0] == "diffstat": diffstat(a[1], a[2])
    elif a[0] == "csrfgrep": csrfgrep(a[1])
    elif a[0] == "hashgrep": hashgrep(a[1])
