#!/usr/bin/env python3
"""c10-unit11/harness/tree11.py — the course's harness, never TiffinBox's (c10-unit09's tree09.py with this unit's trees).
  tree11.py hash DIR              files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out)
  tree11.py make BEFORE AFTER OUT the build trees of the `tests` beat, each asserted to differ from after/ in exactly the files it names:
                                  P1 = TiffinBox's provider without its status check (status.check(user) removed - the exercise's broken state)
                                  P2 = the provider registered as a @Bean (the exercise's refused state - S10.39's wrong wiring)
                                  P3 = the probe's outbox FILE handler, the file named from the request (BLUE's p11-file plant, RED #84)
                                  P4 = Spring Security's own one-time-token provider (the .authenticationProvider(...) call removed from
                                       oneTimeTokenLogin - the pin's default, the `spring` beat's tree)
                                  before, after = copies
  tree11.py codes KIND AFTER      TiffinBoxCodes.java of after/ (after), P1 (broken) or P2 (refused) to stdout
  tree11.py sec KIND AFTER        TiffinBoxSecurity.java of after/ (after, broken) or P2 (refused) to stdout
  tree11.py diffstat BEFORE AFTER files new / changed and lines + / - of the anchor change (git diff --no-index --numstat)
  tree11.py csrfgrep DIR          R.605's grep: test sources holding csrf( with disable or ignoringRequestMatchers (self-tested on a plant first)
  tree11.py beangrep DIR          S10.39: src/main @Bean methods returning an AuthenticationProvider (self-tested on planted lines)
  tree11.py hashgrep DIR          ev08's check re-run: {bcrypt} / $2a$ / {noop} followed by a value in the tree (self-tested on a planted line)"""
import hashlib, os, re, shutil, subprocess, sys

SKIP = {"target", ".m2-demo", "secrets", ".harness"}
W = "tiffinbox-web/src/main/java/com/tiffinbox/web/"
SEC, CODES = W + "TiffinBoxSecurity.java", W + "TiffinBoxCodes.java"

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

CHECK = "            status.check(user);\n"
def no_status(t):
    assert t.count(CHECK) == 1, "P1: the status check not found once"
    return t.replace(CHECK, "")

BEAN = "    static final class TiffinBoxCodeProvider implements AuthenticationProvider {\n"
def bean_codes(t):
    assert t.count(BEAN) == 1, "P2: the provider class not found once"
    return t.replace(BEAN, "    @Bean\n    TiffinBoxCodeProvider codeProvider(OneTimeTokenService codes, UserDetailsService users) { return new TiffinBoxCodeProvider(codes, users); }\n\n" + BEAN)
PARAM = "            org.springframework.security.web.authentication.ott.OneTimeTokenGenerationSuccessHandler toOutbox,\n"
DSL = ".authenticationProvider(new TiffinBoxCodes.TiffinBoxCodeProvider(codes, users))"
def bean_sec(t):
    assert t.count(PARAM) == 1 and t.count(DSL) == 1, "P2: the chain's parameter / DSL call not found once"
    return t.replace(PARAM, PARAM + "            TiffinBoxCodes.TiffinBoxCodeProvider codeProvider,\n").replace(DSL, ".authenticationProvider(codeProvider)")
def spring_default(t):
    assert t.count(DSL) == 1, "P4: the DSL call not found once"
    return t.replace(DSL, "")

HANDLER = """            try {
                UserDetails user = users.loadUserByUsername(token.getUsername());
                outbox.put(user.getUsername(), token.getTokenValue());
            } catch (org.springframework.security.core.userdetails.UsernameNotFoundException unknown) {
                // nothing delivered, nothing written; the same answer as for a known name (no enumeration)
            }
"""
FILEH = """            // PLANT (BLUE C10-S2, RED #84): the probe's handler - a file named from the request's username, under target/test-outbox
            java.nio.file.Path file = java.nio.file.Path.of("target/test-outbox", token.getUsername());
            java.nio.file.Files.createDirectories(file.getParent());
            java.nio.file.Files.writeString(file, token.getTokenValue() + "\\n");
            outbox.put(token.getUsername(), token.getTokenValue());
"""
def file_handler(t):
    assert t.count(HANDLER) == 1, "P3: the outbox handler not found once"
    return t.replace(HANDLER, FILEH)

def text(after, f): return open(os.path.join(after, f), encoding="utf-8").read()
def codes_text(after, kind): t = text(after, CODES); return {"after": lambda: t, "broken": lambda: no_status(t), "refused": lambda: bean_codes(t)}[kind]()
def sec_text(after, kind): t = text(after, SEC); return {"after": lambda: t, "broken": lambda: t, "refused": lambda: bean_sec(t)}[kind]()

def make(before, after, out):
    if os.path.exists(out): shutil.rmtree(out)
    os.makedirs(out)
    for name, src in (("before", before), ("after", after)): copy(src, os.path.join(out, name))
    c, s = text(after, CODES), text(after, SEC)
    plants = {"P1": {CODES: no_status(c)}, "P2": {CODES: bean_codes(c), SEC: bean_sec(s)}, "P3": {CODES: file_handler(c)}, "P4": {SEC: spring_default(s)}}
    for name, edits in plants.items():
        copy(after, os.path.join(out, name))
        for f, t in edits.items(): open(os.path.join(out, name, f), "w", encoding="utf-8").write(t)
        diff = [p for p in files(after) if open(os.path.join(after, p), "rb").read() != open(os.path.join(out, name, p), "rb").read()]
        assert sorted(diff) == sorted(edits) and set(files(after)) == set(files(os.path.join(out, name))), f"{name} differs from after/ in {diff}"
    print("trees: P1 = after, status.check(user) removed (no account-status check) · P2 = after, the provider registered as a @Bean (TiffinBoxCodes "
          "+ TiffinBoxSecurity) · P3 = after, the probe's outbox FILE handler (a file named from the request) · P4 = after, .authenticationProvider(...) "
          "removed from oneTimeTokenLogin (Spring Security's own provider) · P1, P3 differ from after/ in TiffinBoxCodes.java only, P4 in "
          "TiffinBoxSecurity.java only, P2 in both · before, after copied")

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

BX = re.compile(r"^\s*(\w+\.)*(AuthenticationProvider|\w*Provider)\s+\w+\s*\(")
def beangrep(d):
    planted = [["    @Bean", "    TiffinBoxCodeProvider codeProvider(OneTimeTokenService codes, UserDetailsService users) { return null; }"],
               ["    @Bean", "    AuthenticationProvider codes() {"]]
    near = [["    @Bean", "    OneTimeTokenService oneTimeCodes() { return new InMemoryOneTimeTokenService(); }"],
            ["    static final class TiffinBoxCodeProvider implements AuthenticationProvider {"]]
    def hits(lines): return [i for i in range(1, len(lines)) if lines[i - 1].strip().startswith("@Bean") and BX.search(lines[i])]
    assert all(hits(p) for p in planted) and not any(hits(x) for x in near), "beangrep self-test"
    print(f"S10.39 beangrep self-test: {len(planted)} planted @Bean provider methods caught, {len(near)} near misses pass")
    n = nf = 0
    for p, lines in walk_lines(d, "/src/main/"):
        nf += 1
        for i in hits(lines): n += 1; print(f"   HIT {p}:{i + 1}")
    print(f"S10.39 beangrep over {nf} src/main sources of {os.path.basename(os.path.abspath(d))}: {n} @Bean method(s) return an AuthenticationProvider")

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

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "hash": n, h = thash(a[1]); print(f"{n} {h}")
    elif a[0] == "make": make(*a[1:4])
    elif a[0] == "codes": sys.stdout.write(codes_text(a[2], a[1]))
    elif a[0] == "sec": sys.stdout.write(sec_text(a[2], a[1]))
    elif a[0] == "diffstat": diffstat(a[1], a[2])
    elif a[0] == "csrfgrep": csrfgrep(a[1])
    elif a[0] == "beangrep": beangrep(a[1])
    elif a[0] == "hashgrep": hashgrep(a[1])
