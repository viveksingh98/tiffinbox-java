#!/usr/bin/env python3
"""c10-unit09/harness/tree09.py — the course's harness, never TiffinBox's (c10-unit08's tree08.py with this unit's trees).
  tree09.py hash DIR              files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out)
  tree09.py make BEFORE AFTER OUT the build trees of the `tests` beat, each asserted to differ from after/ in exactly the files it names:
                                  P1 = no remember-me (the .rememberMe(...) line removed - the exercise's broken state)
                                  P2 = remember-me that never checks the signature (BLUE's p09-nosig plant: SkipsSignature)
                                  P3 = P2 + the probe's old RememberMeTest (its index-5 change of the base64 text - BLUE's p09-oldtest)
                                  before, after = copies
  tree09.py sec KIND AFTER        TiffinBoxSecurity.java of after/ (KIND=after), P1 (broken) or with a literal key (refused) to stdout
  tree09.py diffstat BEFORE AFTER files new / changed and lines + / - of the anchor change (git diff --no-index --numstat)
  tree09.py csrfgrep DIR          R.605's grep: test sources holding csrf( with disable or ignoringRequestMatchers (self-tested on a plant first)
  tree09.py keygrep DIR           S10.5: src/main lines giving remember-me a literal key (.key(" ... ")), self-tested on planted lines"""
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

TEST = "tiffinbox-web/src/test/java/com/tiffinbox/web/RememberMeTest.java"
RM = "            .rememberMe(r -> r.key(rememberMeKey.strip()).userDetailsService(users));\n"
RMC = "            // Course 10, unit 09: hash-based remember-me; its key is the config tree's secrets/tiffinbox/remember-me-key, never committed\n"
HB = "            .httpBasic(Customizer.withDefaults())\n"

def no_remember(t):
    assert t.count(RMC + RM) == 1 and t.count(HB + RMC) == 1, "P1: the remember-me lines not found once"
    return t.replace(HB + RMC + RM, HB.rstrip("\n") + ";\n")

def literal_key(t):
    assert t.count("r.key(rememberMeKey.strip())") == 1, "refused: the key call not found once"
    return t.replace("r.key(rememberMeKey.strip())", 'r.key("tiffinbox")')

SKIPS = """
    /** PLANT (BLUE C10-S2, RED #92): remember-me that never checks the signature - loads the user named in the cookie. */
    static final class SkipsSignature extends org.springframework.security.web.authentication.rememberme.TokenBasedRememberMeServices {
        SkipsSignature(String key, UserDetailsService users) { super(key, users); }
        @Override
        protected org.springframework.security.core.userdetails.UserDetails processAutoLoginCookie(String[] tokens,
                jakarta.servlet.http.HttpServletRequest request, jakarta.servlet.http.HttpServletResponse response) {
            return getUserDetailsService().loadUserByUsername(tokens[0]);
        }
    }
}
"""
def skips_signature(t):
    assert t.count(RM) == 1 and t.endswith("\n}\n"), "P2: the remember-me line / the class end not found"
    t = t.replace(RM, "            .rememberMe(r -> r.key(rememberMeKey.strip()).rememberMeServices(new SkipsSignature(rememberMeKey.strip(), users)));\n")
    return t[:-2] + SKIPS

def old_test(t):
    i = t.index("        // BLUE C10-S2 (RED #92)"); j = t.index("        assertThat(forged.statusCode()).isEqualTo(401);")
    return t[:i] + """        String changed = (value.charAt(5) == 'A' ? "B" : "A");
        HttpResponse<String> forged = fresh.send(HttpRequest.newBuilder(uri("/revenue")).header("Cookie", "remember-me=" + value.substring(0, 5) + changed + value.substring(6)).build(), HttpResponse.BodyHandlers.ofString());
""" + t[j:]

def sec_text(after, kind):
    t = open(os.path.join(after, SEC), encoding="utf-8").read()
    return {"after": t, "broken": None, "refused": None}[kind] or (no_remember(t) if kind == "broken" else literal_key(t))

def make(before, after, out):
    if os.path.exists(out): shutil.rmtree(out)
    os.makedirs(out)
    for name, src in (("before", before), ("after", after)): copy(src, os.path.join(out, name))
    t = open(os.path.join(after, SEC), encoding="utf-8").read(); tt = open(os.path.join(after, TEST), encoding="utf-8").read()
    plants = {"P1": {SEC: no_remember(t)}, "P2": {SEC: skips_signature(t)}, "P3": {SEC: skips_signature(t), TEST: old_test(tt)}}
    for name, edits in plants.items():
        copy(after, os.path.join(out, name))
        for f, text in edits.items(): open(os.path.join(out, name, f), "w", encoding="utf-8").write(text)
        diff = [p for p in files(after) if open(os.path.join(after, p), "rb").read() != open(os.path.join(out, name, p), "rb").read()]
        assert sorted(diff) == sorted(edits) and set(files(after)) == set(files(os.path.join(out, name))), f"{name} differs from after/ in {diff}"
    print("trees: P1 = after, the .rememberMe(...) line removed (no remember-me) · P2 = after, remember-me that never checks the signature (SkipsSignature) · "
          "P3 = P2 + the probe's old RememberMeTest (index 5 of the base64 text changed) · P1, P2 differ from after/ in TiffinBoxSecurity.java only, "
          "P3 also in RememberMeTest.java · before, after copied")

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

KX = re.compile(r"""\.key\(\s*"[^"]*"\s*\)""")
def keygrep(d):
    planted = ['            .rememberMe(r -> r.key("tiffinbox"))', 'r.key( "s3cret" ).tokenValiditySeconds(60)']
    near = ["r.key(rememberMeKey.strip())", 'env.getProperty("tiffinbox.remember-me-key")', '.rememberMe(r -> r.key(key))']
    assert all(KX.search(p) for p in planted) and not any(KX.search(x) for x in near), "keygrep self-test"
    print(f"keygrep self-test: {len(planted)} planted literal-key lines caught, {len(near)} key-from-a-variable lines pass")
    n = nf = 0
    for root, dirs, fs in os.walk(d):
        dirs[:] = [x for x in dirs if x not in SKIP]
        if "/src/main/" not in root + "/": continue
        for f in fs:
            if not f.endswith(".java"): continue
            nf += 1
            for i, l in enumerate(open(os.path.join(root, f), encoding="utf-8"), 1):
                if KX.search(l): n += 1; print(f"   HIT {os.path.relpath(os.path.join(root, f), d)}:{i}")
    print(f"keygrep over {nf} src/main sources of {os.path.basename(os.path.abspath(d))}: {n} line(s) give remember-me a literal key")

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "hash": n, h = thash(a[1]); print(f"{n} {h}")
    elif a[0] == "make": make(*a[1:4])
    elif a[0] == "sec": sys.stdout.write(sec_text(a[2], a[1]))
    elif a[0] == "diffstat": diffstat(a[1], a[2])
    elif a[0] == "csrfgrep": csrfgrep(a[1])
    elif a[0] == "keygrep": keygrep(a[1])
