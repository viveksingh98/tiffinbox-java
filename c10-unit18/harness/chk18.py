"""c10-unit18/harness/chk18.py — unit 18's capture checks (python3 -I -B; no third-party module).
  chk18.py check NAME FILE   every check of capture NAME over FILE (the masked body); exit 1 on the first red one
  chk18.py selftest DIR      each check run on a PLANTED copy of its capture (DIR/NAME.m) — each plant must turn its check red, and the
                             unplanted capture must be green; prints one line per check
  chk18.py plantself FILE    the plants capture's own check on a planted copy of FILE (it must see one GREEN)
  chk18.py numbers DIR       every number the script may say, derived from the captures (never typed)
Each check can fail AND tells its capture apart: the plant changes exactly the fact the check reads."""
import os, re, sys

M = re.M


def block(t, name):
    """the lines of row / run `=== name …` up to the next `===` or a blank line."""
    m = re.search(r"^=== " + re.escape(name) + r"\b.*?(?=^=== |\n\n|\Z)", t, re.S | M)
    return m.group(0) if m else ""


def line(b, prefix):
    m = re.search(r"^" + re.escape(prefix) + r".*$", b, M)
    return m.group(0) if m else ""


def sub_in_block(t, name, old, new):
    b = block(t, name)
    return t.replace(b, b.replace(old, new, 1), 1) if b and old in b else t + "\n#PLANT-NOT-APPLIED"


def sub_in_line(t, prefix, old, new):
    ln = line(t, prefix)
    return t.replace(ln, ln.replace(old, new, 1), 1) if ln and old in ln else t + "\n#PLANT-NOT-APPLIED"


def runs(t):
    """the exercise capture's runs: {(shell, variant): text up to the next `-- `}"""
    out = {}
    for m in re.finditer(r"^-- (bash|zsh -f) exercise/check\.sh <copy> 21578 <run> ([a-z-]+)\n(.*?)(?=^-- |\Z)", t, re.S | M):
        out[(m.group(1), m.group(2))] = m.group(3)
    return out


W3 = "[200 principal=Asha] [200 principal=Asha] [200 principal=Asha]"
L3 = "[302 → <host>/login] [302 → <host>/login] [302 → <host>/login]"


def ex_ok(t, v):
    r = runs(t)
    for sh in ("bash", "zsh -f"):
        x = r.get((sh, v), "")
        if v == "exercise":
            ok = "FAIL: the session half: 0 of 3 whoami answers are 200 principal=Asha" in x and x.rstrip().endswith("exit 1")
        elif v == "solution":
            ok = ("whoami ×3: " + W3) in x and "without the token 403 · with the page's token 302 /dashboard" in x and "\nPASS: " in x and x.rstrip().endswith("exit 0")
        else:
            ok = (("whoami ×3: " + W3) in x and "without the token 302 /dashboard" in x
                  and "FAIL: the CSRF half: the write WITHOUT the token answered 302 /dashboard, not 403" in x and x.rstrip().endswith("exit 1"))
        if not ok:
            return False
    return True


def ex_plant(t, v):
    r = runs(t); x = r.get(("zsh -f", v), "")
    if not x:
        return t + "\n#PLANT-NOT-APPLIED"
    s = x.rstrip(); k = s.rfind("   exit ")
    y = s[:k] + ("   exit 0" if v != "solution" else "   exit 1") + x[len(s):]
    return t.replace(x, y, 1)


CHECKS = {
    "build": [
        ("both builds exit 0 with 0 downloads",
         lambda t: bool(re.search(r"^anchor build .*: exit 0 · Downloading 0 · BUILD SUCCESS$", t, M)) and bool(re.search(r"^copy build .*: exit 0 · Downloading 0 · BUILD SUCCESS$", t, M)),
         lambda t: t.replace("exit 0 · Downloading 0", "exit 0 · Downloading 2", 1)),
        ("the anchor's tree = c10-unit17/after = 1a0ee19d…, no status line",
         lambda t: bool(re.search(r"HEAD:c10-tiffinbox (1a0ee19d[0-9a-f]{32}) · HEAD:c10-unit17/after \1 · equal yes · status lines under c10-tiffinbox 0$", t, M)),
         lambda t: t.replace("equal yes", "equal no", 1)),
        ("a copy's or the probe's switches: 0 in the anchor, found in copy/ (control)",
         lambda t: bool(re.search(r"-- c10-tiffinbox\): 0 · control, the same grep over copy/: [1-9][0-9]*$", t, M)),
         lambda t: t.replace("-- c10-tiffinbox): 0 ·", "-- c10-tiffinbox): 3 ·", 1)),
        ("the anchor names no session-creation policy and calls no csrf(; the copy calls no csrf( either",
         lambda t: "names a session-creation policy: 0 lines · disables CSRF: 0 lines" in t and t.rstrip("\n").count("csrf( in copy/: 0") == 1,
         lambda t: t.replace("csrf( in copy/: 0", "csrf( in copy/: 1", 1)),
        ("the anchor's jar and the copy's carry the same libraries",
         lambda t: "the same jar names: yes" in t,
         lambda t: t.replace("the same jar names: yes", "the same jar names: no", 1)),
    ],
    "cost": [
        ("Basic: 3 requests, 3 statements on app_user",
         lambda t: bool(re.search(r"^Basic: GET /customers ×3, .*: \[ 200 [^;]*; 200 [^;]*; 200 [^;]*; \] · app_user statements for the 3: 3$", t, M)),
         lambda t: sub_in_line(t, "Basic:", "for the 3: 3", "for the 3: 0")),
        ("Basic: 0 cookies (no Set-Cookie on any of the 3)",
         lambda t: line(t, "Basic:").count("+0 Set-Cookie;") == 3,
         lambda t: sub_in_line(t, "Basic:", "+0 Set-Cookie;", "+1 Set-Cookie;")),
        ("the form sign-in: 302 to /, 1 statement counted from before the sign-in page, one cookie (JSESSIONID)",
         lambda t: bool(re.search(r"^form: GET /login 200 .* · sign-in POST 302 → <host>/ · app_user statements from BEFORE the sign-in page to after the sign-in: 1 · the jar holds: JSESSIONID$", t, M)),
         lambda t: sub_in_line(t, "form: ", "after the sign-in: 1", "after the sign-in: 3")),
        ("the form session: 3 requests 200, 0 statements, no new cookie",
         lambda t: line(t, "form session:").count("200 +0 Set-Cookie;") == 3 and line(t, "form session:").endswith("for the 3: 0"),
         lambda t: sub_in_line(t, "form session:", "for the 3: 0", "for the 3: 3")),
        ("the control: no credential, 401",
         lambda t: "control: GET /customers with no credential: 401" in t,
         lambda t: t.replace("no credential: 401", "no credential: 200", 1)),
    ],
    "stateless": [
        ("the copy with no switch: the form session holds (whoami 200 principal=Asha ×3, 0 statements)",
         lambda t: line(block(t, "control"), "3 requests with the jar").endswith(W3 + " · app_user statements for the 3: 0"),
         lambda t: sub_in_block(t, "control", "[200 principal=Asha]", "[302 → <host>/login]")),
        ("STATELESS: the sign-in answers 302 to /, then each of the next 3 requests 302 to /login (the failure receipt)",
         lambda t: "sign-in POST 302 → <host>/ ·" in line(block(t, "stateless"), "form:") and (L3 + " ·") in line(block(t, "stateless"), "3 requests with the jar"),
         lambda t: sub_in_block(t, "stateless", "[302 → <host>/login]", "[200 principal=Asha]")),
        ("STATELESS: 1 statement at sign-in (counted from before the sign-in page), 0 for the 3",
         lambda t: "to after the sign-in: 1 ·" in line(block(t, "stateless"), "form:") and line(block(t, "stateless"), "3 requests with the jar").endswith("for the 3: 0"),
         lambda t: sub_in_block(t, "stateless", "for the 3: 0", "for the 3: 3")),
        ("STATELESS: the sign-in page still writes a session cookie (the CSRF token's session)",
         lambda t: "GET /login 200 (+1 Set-Cookie: JSESSIONID)" in line(block(t, "stateless"), "form:"),
         lambda t: sub_in_block(t, "stateless", "(+1 Set-Cookie: JSESSIONID) · sign-in", "(+0 Set-Cookie: JSESSIONID) · sign-in")),
        ("the copy with no switch, the real write route: 403 without the form's token, 302 /dashboard with it; only the second is stored",
         lambda t: (lambda b: "POST /customers without the form's _csrf: 403 · with the page's _csrf: 302 → <host>/dashboard" in b
                    and "controlForm1 0 · controlForm2 1" in b)(block(t, "control")),
         lambda t: sub_in_block(t, "control", "without the form's _csrf: 403", "without the form's _csrf: 302 → <host>/dashboard")),
        ("STATELESS, a Basic client: 403 without the token; with the page's token AND its jar 302 /dashboard; the token without the jar 403",
         lambda t: (lambda b: "POST /customers without _csrf: 403 · with the page's _csrf and the jar: 302 → <host>/dashboard · with the page's _csrf, NO jar: 403" in b
                    and "statelessBasic1 0 · statelessBasic2 1 · statelessBasic3 0" in b)(block(t, "stateless")),
         lambda t: sub_in_block(t, "stateless", "NO jar: 403", "NO jar: 302 → <host>/dashboard")),
        ("STATELESS, a Basic client: its form page writes a session cookie (+1)",
         lambda t: "GET /customers/new 200 (+1 Set-Cookie: JSESSIONID)" in line(block(t, "stateless"), "write, a Basic client"),
         lambda t: sub_in_block(t, "stateless", "GET /customers/new 200 (+1", "GET /customers/new 200 (+0")),
        ("the copy with no switch, a Basic client: its form page writes a session cookie too (+1)",
         lambda t: "GET /customers/new 200 (+1 Set-Cookie: JSESSIONID)" in line(block(t, "control"), "write, a Basic client"),
         lambda t: sub_in_block(t, "control", "GET /customers/new 200 (+1", "GET /customers/new 200 (+0")),
        ("the rows differ by one flag",
         lambda t: bool(re.search(r"^flags differing between the rows: added --copy18\.policy=STATELESS$", t, M)),
         lambda t: t.replace("added --copy18.policy=STATELESS", "added --copy18.policy=STATELESS added --x=1", 1)),
    ],
    "own-token": [
        ("the remember-me sign-in leaves two cookies, the remember-me one set",
         lambda t: line(t, "Asha signs in with remember-me=on").endswith("the jar holds: JSESSIONID remember-me") and bool(re.search(r"^the remember-me cookie: set, [0-9]+ characters$", t, M)),
         lambda t: t.replace("the jar holds: JSESSIONID remember-me", "the jar holds: JSESSIONID", 1)),
        ("the copied cookie alone: 3 requests 200, each a new JSESSIONID, 3 statements",
         lambda t: line(t, "the copied remember-me cookie ALONE").count("200 +1 Set-Cookie: JSESSIONID;") == 3 and "app_user statements for the 3: 3 ·" in line(t, "the copied remember-me cookie ALONE"),
         lambda t: sub_in_line(t, "the copied remember-me cookie ALONE", "for the 3: 3", "for the 3: 0")),
        ("the reader (Hibernate's bind trace): each lookup asked for Asha",
         lambda t: line(t, "the copied remember-me cookie ALONE").rstrip().endswith("the names those lookups bound: [Asha] ×3"),
         lambda t: sub_in_line(t, "the copied remember-me cookie ALONE", "[Asha] ×3", "[Ravi] ×3")),
        ("the logout: 302 /login?logout, her jar's remember-me cleared, her jar alone 401",
         lambda t: "POST /logout 302 → <host>/login?logout · the jar's remember-me after: absent · the jar alone after: GET /customers 401" in t,
         lambda t: t.replace("remember-me after: absent", "remember-me after: present", 1)),
        ("the copy taken before the logout still answers 200 after it",
         lambda t: bool(re.search(r"^the copy taken BEFORE the logout, after it: GET /customers 200 \+1 Set-Cookie: JSESSIONID · app_user statements: 1$", t, M)),
         lambda t: t.replace("after it: GET /customers 200", "after it: GET /customers 401", 1)),
        ("the control: no cookie, 401",
         lambda t: "control: GET /customers with no cookie: 401" in t,
         lambda t: t.replace("no cookie: 401", "no cookie: 200", 1)),
    ],
    "exercise": [
        ("broken (STATELESS): FAIL on the session half, bash and zsh -f", lambda t: ex_ok(t, "exercise"), lambda t: ex_plant(t, "exercise")),
        ("solution (IF_REQUIRED): PASS, bash and zsh -f", lambda t: ex_ok(t, "solution"), lambda t: ex_plant(t, "solution")),
        ("refused by name (csrf(c -> c.disable())): FAIL on the CSRF half, bash and zsh -f", lambda t: ex_ok(t, "refused"), lambda t: ex_plant(t, "refused")),
        ("plant: csrf(AbstractHttpConfigurer::disable) FAILS on the CSRF half, bash and zsh -f", lambda t: ex_ok(t, "plant-method-ref"), lambda t: ex_plant(t, "plant-method-ref")),
        ("plant: csrf(c -> c.ignoringRequestMatchers(\"/**\")) FAILS on the CSRF half, bash and zsh -f", lambda t: ex_ok(t, "plant-ignoring-all"), lambda t: ex_plant(t, "plant-ignoring-all")),
        ("the exercise line: at most 25 words",
         lambda t: (lambda m: bool(m) and int(m.group(1)) <= 25)(re.search(r"^EXERCISE — the line: .* [(]([0-9]+) words[)]$", t, M)),
         lambda t: re.sub(r"[(][0-9]+ words[)]", "(26 words)", t, count=1)),
    ],
    "numbers": [
        ("the numbers were derived (no derivation error)",
         lambda t: "- Basic: " in t and "Traceback" not in t,
         lambda t: t + "\nTraceback (most recent call last):"),
    ],
    "plants": [
        ("every other check's plant turned it red",
         lambda t: len(re.findall(r"^  red   ", t, M)) == sum(len(v) for k, v in CHECKS.items() if k != "plants") and "GREEN" not in t,
         lambda t: t.replace("  red   ", "  GREEN ", 1)),
    ],
}


def numbers(d):
    r = lambda n: open(os.path.join(d, n + ".m"), encoding="utf-8").read()
    b, co, sl, ot, ex = (r(n) for n in ("build", "cost", "stateless", "own-token", "exercise"))
    g = lambda rx, s, i=1, fl=0: re.search(rx, s, fl).group(i)
    out = []
    ba = line(co, "Basic:")
    out.append("- Basic: %s requests, %s statements on app_user, Set-Cookie on %d of them" % (ba.count(" 200 "), g(r"for the 3: ([0-9]+)$", ba), 3 - ba.count("+0 Set-Cookie;")))
    out.append("- the form sign-in (anchor's jar): %s statement counted from before the sign-in page; the jar holds %s cookie(s): %s" % (
        g(r"after the sign-in: ([0-9]+)", co), len(g(r"the jar holds: (.*)$", line(co, "form: ")).split()), g(r"the jar holds: (.*)$", line(co, "form: "))))
    fs = line(co, "form session:")
    out.append("- the form session: %d requests answered 200, %s statements" % (fs.count(" 200 "), g(r"for the 3: ([0-9]+)$", fs)))
    st = block(sl, "stateless"); ct = block(sl, "control")
    out.append("- the STATELESS copy: sign-in %s, then %d of 3 requests 302 to /login; statements %s at sign-in, %s for the 3" % (
        g(r"sign-in POST ([0-9]{3} → \S+)", line(st, "form:")), line(st, "3 requests").count("[302 → <host>/login]"),
        g(r"after the sign-in: ([0-9]+)", line(st, "form:")), g(r"for the 3: ([0-9]+)$", line(st, "3 requests"))))
    out.append("- the copy with no switch: %d of 3 whoami 200 principal=Asha" % line(ct, "3 requests").count("[200 principal=Asha]"))
    out.append("- the write route POST /customers on the copy with no switch (form): without the token %s, with it %s" % (
        g(r"without the form's _csrf: ([0-9]{3})", ct), g(r"with the page's _csrf: ([0-9]{3}[^·\n]*)", ct).strip()))
    wb = line(st, "write, a Basic client")
    out.append("- STATELESS, Basic client: without the token %s; with the token and its jar %s; with the token, no jar %s; its form page Set-Cookie +%s" % (
        g(r"without _csrf: ([0-9]{3})", wb), g(r"and the jar: ([0-9]{3}[^·\n]*)", wb).strip(), g(r"NO jar: ([0-9]{3})", wb), g(r"customers/new 200 [(][+]([0-9])", wb)))
    rm = line(ot, "the copied remember-me cookie ALONE")
    out.append("- remember-me (anchor's jar): the copy alone %d of 3 requests 200, each +1 JSESSIONID; %s statements for 3; the cookie %s characters" % (
        rm.count("200 +1 Set-Cookie: JSESSIONID;"), g(r"for the 3: ([0-9]+)", rm), g(r"set, ([0-9]+) characters", ot)))
    out.append("- remember-me after the logout: the copy taken before answers %s" % g(r"after it: GET /customers ([0-9]{3})", ot))
    out.append("- the copy's TiffinBoxSecurity.java: %s lines added, %s removed; Copy18.java %s lines" % (
        g(r"anchor.s: ([0-9]+) lines added", b), g(r"lines added, ([0-9]+) removed", b), g(r"Copy18.java ([0-9]+) lines", b)))
    rr = runs(ex)
    out.append("- the exercise: %s" % " · ".join("%s %s" % (v, "/".join("PASS" if "\nPASS: " in rr.get((sh, v), "") else "FAIL" for sh in ("bash", "zsh -f")))
                                         for v in ("exercise", "solution", "refused", "plant-method-ref", "plant-ignoring-all")))
    out.append("- the exercise line: %s words" % g(r"[(]([0-9]+) words[)]", ex))
    return "\n".join(out)


def main():
    cmd = sys.argv[1]
    if cmd == "check":
        n, f = sys.argv[2], sys.argv[3]; t = open(f, encoding="utf-8").read()
        bad = [d for d, fn, _ in CHECKS[n] if not fn(t)]
        for d in bad:
            print(f"  ✗ {n}: {d}")
        print(f"  chk18 {n}: {len(CHECKS[n]) - len(bad)} / {len(CHECKS[n])} checks green")
        sys.exit(1 if bad else 0)
    if cmd == "selftest":
        d = sys.argv[2]; bad = 0
        for n, cs in CHECKS.items():
            if n == "plants":
                continue
            t = open(os.path.join(d, n + ".m"), encoding="utf-8").read()
            for desc, fn, plant in cs:
                p = plant(t)
                red = fn(t) and p != t and not fn(p)
                bad += not red
                print(f"  {'red  ' if red else 'GREEN'} {n} · {desc}")
        tot = sum(len(v) for k, v in CHECKS.items() if k != 'plants')
        print(f"  plants that turned their check red: {tot - bad} / {tot}")
        sys.exit(1 if bad else 0)
    if cmd == "plantself":
        t = open(sys.argv[2], encoding="utf-8").read(); desc, fn, plant = CHECKS["plants"][0]
        ok = fn(t) and not fn(plant(t))
        print(f"  plants check on its own planted copy: {'red' if ok else 'GREEN'}"); sys.exit(0 if ok else 1)
    if cmd == "numbers":
        print(numbers(sys.argv[2])); sys.exit(0)
    sys.exit("check NAME FILE | selftest DIR | plantself FILE | numbers DIR")


if __name__ == "__main__":
    main()
