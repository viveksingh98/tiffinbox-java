#!/usr/bin/env python3
"""c10-unit12/harness/tree12.py — the course's harness, never TiffinBox's (c10-unit11's tree11.py with this unit's trees).
  tree12.py hash DIR              files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out)
  tree12.py make BEFORE AFTER OUT the build trees of the `tests` beat, each asserted to differ from after/ in exactly the file it names -
                                  BLUE S2B's twelve plants (_research/s2b-blue-2026-12-02/scripts/mkplants.py, the same replacements):
                                  fA the Actuator on OWNER alone (the exercise's broken state) · fB no entry point for the missing factor
                                  · fC the password factor dropped at the code step · fD no once rule · fG the GLOBAL
                                  @EnableMultiFactorAuthentication · fV a non-RFC truncation · pS no session-id change · fR no CSRF
                                  rotation · fT no limit · fW a 10-step window · fX get/put instead of one compute · fH POST /shutdown on
                                  OWNER alone · fGx = fA + fG (the exercise's global answer) · before, after = copies
  tree12.py sec KIND AFTER        TiffinBoxSecurity.java of after/ (after, solution), fA (broken), fB (noentry) or fGx (global) to stdout
  tree12.py diffstat BEFORE AFTER files new / changed and lines + / - (blank lines counted apart) of the anchor change
  tree12.py csrfgrep DIR          R.605's grep: test sources holding csrf( with disable or ignoringRequestMatchers (self-tested first)
  tree12.py hashgrep DIR          ev08's check re-run: {bcrypt} / $2a$ / {noop} followed by a value in the tree (self-tested)
  tree12.py totpgrep DIR          S10.56: a base32 secret (32 of A-Z2-7) or an otpauth URI with a value in the tree (self-tested on plants)
  tree12.py derive AFTER          the limit's arithmetic from TiffinBoxTotp.java's own constants (never typed): codes, valid per guess,
                                  expected guesses without a limit, guesses before the lock"""
import hashlib, os, re, shutil, subprocess, sys

SKIP = {"target", ".m2-demo", "secrets", ".harness"}
W = "tiffinbox-web/src/main/java/com/tiffinbox/web/"
SEC, TOT = W + "TiffinBoxSecurity.java", W + "TiffinBoxTotp.java"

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

ENTRY = '''            .exceptionHandling(e -> e.defaultDeniedHandlerForMissingAuthority(
                    new org.springframework.security.web.authentication.LoginUrlAuthenticationEntryPoint("/login/totp"), TiffinBoxTotp.FACTOR_TOTP))
'''
PLANTS = {
 'fA': [(SEC, '.requestMatchers("/actuator/**").access(ownerWithTwoFactors())', '.requestMatchers("/actuator/**").hasAuthority("OWNER")')],
 'fB': [(SEC, ENTRY, '')],
 'fC': [(TOT, 'var authorities = new ArrayList<GrantedAuthority>(t.signedIn.getAuthorities());', 'var authorities = new ArrayList<GrantedAuthority>(t.signedIn.getAuthorities().stream().filter(x -> !(x instanceof FactorGrantedAuthority)).toList());')],
 'fD': [(TOT, 'if (matched != Long.MIN_VALUE && matched > st.lastStep())', 'if (matched != Long.MIN_VALUE)')],
 'fG': [(SEC, '@Configuration(proxyBeanMethods = false)\nclass TiffinBoxSecurity', '@org.springframework.security.config.annotation.authorization.EnableMultiFactorAuthentication(authorities = {org.springframework.security.core.authority.FactorGrantedAuthority.PASSWORD_AUTHORITY, TiffinBoxTotp.FACTOR_TOTP})\n@Configuration(proxyBeanMethods = false)\nclass TiffinBoxSecurity')],
 'fV': [(TOT, 'return bin % 1_000_000;', 'return bin % 100_000;')],
 'pS': [(TOT, 'List.of(new ChangeSessionIdAuthenticationStrategy(),\n                    new CsrfAuthenticationStrategy', 'List.of(\n                    new CsrfAuthenticationStrategy')],
 'fR': [(TOT, 'List.of(new ChangeSessionIdAuthenticationStrategy(),\n                    new CsrfAuthenticationStrategy(new HttpSessionCsrfTokenRepository()))', 'List.of(new ChangeSessionIdAuthenticationStrategy())')],
 'fT': [(TOT, 'static final int MAX_WRONG_CODES = 5;', 'static final int MAX_WRONG_CODES = Integer.MAX_VALUE;')],
 'fW': [(TOT, 'static final int STEPS_BACK = 1;', 'static final int STEPS_BACK = 10;')],
 'fX': [(TOT, '''            String[] verdict = {"wrong code"};
            users.compute(t.getName(), (name, s) -> {''', '''            String[] verdict = {"wrong code"};
            java.util.function.BiFunction<String, State, State> decide = (name, s) -> {'''),
        (TOT, '''                return new State(st.lastStep(), wrong);
            });''', '''                return new State(st.lastStep(), wrong);
            };
            users.put(t.getName(), decide.apply(t.getName(), users.get(t.getName())));''')],
 'fH': [(SEC, '.requestMatchers(HttpMethod.POST, "/shutdown").access(ownerWithTwoFactors())', '.requestMatchers(HttpMethod.POST, "/shutdown").hasAuthority("OWNER")')],
}
PLANTS['fGx'] = PLANTS['fA'] + PLANTS['fG']
ORDER = ['fA', 'fB', 'fC', 'fD', 'fG', 'fV', 'pS', 'fR', 'fT', 'fW', 'fX', 'fH', 'fGx']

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
    print("trees: the twelve plants + fGx built from after/, each asserted; before, after copied")

def sec_text(after, kind):
    return {"after": lambda: text(after, SEC), "solution": lambda: text(after, SEC), "broken": lambda: planted(after, "fA")[SEC],
            "noentry": lambda: planted(after, "fB")[SEC], "global": lambda: planted(after, "fGx")[SEC]}[kind]()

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

SX = re.compile(r"(?<![A-Za-z0-9])(?!ABCDEFGHIJKLMNOPQRSTUVWXYZ234567(?![A-Za-z0-9]))[A-Z2-7]{32}(?![A-Za-z0-9])|otpauth://(?!<)[^\s\"'<)]+")
def totpgrep(d):
    assert SX.search("secret JBSWY3DPEHPK3PXPJBSWY3DPEHPK3PXP end") and SX.search("otpauth://totp/TiffinBox:Asha?secret=JBSWY3DP")
    assert not SX.search('String a = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";') and not SX.search("otpauth://<totp-uri>")
    print("totpgrep self-test: a planted base32 secret and an otpauth URI with a value caught; the RFC 4648 alphabet constant and the masked URI pass")
    n = nf = 0
    for p, lines in walk_lines(d, ""):
        nf += 1
        for i, l in enumerate(lines, 1):
            if SX.search(l): n += 1; print(f"   HIT {p}:{i}")
    print(f"totpgrep over {nf} files of {os.path.basename(os.path.abspath(d))}: {n} line(s) hold a base32 secret or an otpauth URI with a value")

def derive(after):
    t = text(after, TOT)
    mod = int(re.search(r"return bin % ([0-9_]+);", t).group(1).replace("_", ""))
    back = int(re.search(r"static final int STEPS_BACK = (\d+);", t).group(1)); step = int(re.search(r"static final int STEP_SECONDS = (\d+);", t).group(1))
    lim = int(re.search(r"static final int MAX_WRONG_CODES = (\d+);", t).group(1))
    valid = back + 1
    print(f"TiffinBoxTotp.java's constants: codes = bin % {mod} -> {mod} possible codes · STEP_SECONDS {step} · STEPS_BACK {back} · MAX_WRONG_CODES {lim}")
    print(f"derived: valid codes per guess = STEPS_BACK + 1 = {valid} · expected guesses without a limit = {mod} / {valid} = {mod // valid} · with the limit: at most {lim} wrong guesses, then the code step is locked")

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "hash": n, h = thash(a[1]); print(f"{n} {h}")
    elif a[0] == "make": make(*a[1:4])
    elif a[0] == "sec": sys.stdout.write(sec_text(a[2], a[1]))
    elif a[0] == "diffstat": diffstat(a[1], a[2])
    elif a[0] == "csrfgrep": csrfgrep(a[1])
    elif a[0] == "hashgrep": hashgrep(a[1])
    elif a[0] == "totpgrep": totpgrep(a[1])
    elif a[0] == "derive": derive(a[1])
