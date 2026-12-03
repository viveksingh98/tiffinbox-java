"""c10-unit16/harness/chk16.py — unit 16's capture checks (python3 -I -B; no third-party module).
  chk16.py check NAME FILE   every check of capture NAME over FILE (the masked body); exit 1 on the first red one
  chk16.py selftest DIR      each check run on a PLANTED copy of its capture (DIR/NAME.m) — each plant must turn its check red, and the
                             unplanted capture must be green; prints one line per check
  chk16.py numbers DIR       every number the script may say, derived from the captures (never typed)
Each check can fail AND tells its capture apart: the plant changes exactly the fact the check reads."""
import os, re, sys

M = re.M


def block(t, name):
    """the lines of scenario / run `=== name …` up to the next `===` or a blank line."""
    m = re.search(r"^=== " + re.escape(name) + r"\b.*?(?=^=== |\n\n|\Z)", t, re.S | M)
    return m.group(0) if m else ""


def line(b, prefix):
    m = re.search(r"^" + re.escape(prefix) + r".*$", b, M)
    return m.group(0) if m else ""


def flags(t, name):
    m = re.search(r"^=== " + re.escape(name) + r" · flags: (.*)$", t, M)
    return set(m.group(1).split()) if m else None


def sub_in_block(t, name, old, new):
    b = block(t, name)
    return t.replace(b, b.replace(old, new, 1), 1) if b and old in b else t + "\n#PLANT-NOT-APPLIED"


CHECKS = {
    "build": [
        ("both builds exit 0 with 0 downloads",
         lambda t: bool(re.search(r"^anchor build .*: exit 0 · Downloading 0 ·", t, M)) and bool(re.search(r"^copy build .*: exit 0 · Downloading 0 ·", t, M)),
         lambda t: t.replace("exit 0 · Downloading 0", "exit 0 · Downloading 2", 1)),
        ("the anchor's tree = c10-unit14/after = 66b9e4a0…, no status line",
         lambda t: bool(re.search(r"HEAD:c10-tiffinbox (66b9e4a0[0-9a-f]{32}) · HEAD:c10-unit14/after \1 · equal yes · status lines under c10-tiffinbox 0$", t, M)),
         lambda t: t.replace("equal yes", "equal no", 1)),
        ("the copy's switches: 0 in the anchor, found in copy/ (control)",
         lambda t: bool(re.search(r"-- c10-tiffinbox\): 0 · control, the same grep over copy/: [1-9][0-9]*$", t, M)),
         lambda t: t.replace("-- c10-tiffinbox): 0 ·", "-- c10-tiffinbox): 3 ·", 1)),
        ("the anchor's own suite green in every module",
         lambda t: bool(re.search(r"^anchor build .*tests per module: Tests run", t, M)) and "Failures: 0, Errors: 0" in t
         and not re.search(r"^anchor build .*(Failures: [1-9]|Errors: [1-9])", t, M),
         lambda t: t.replace("Failures: 0, Errors: 0", "Failures: 1, Errors: 0", 1)),
    ],
    "chain": [
        ("one chain printed",
         lambda t: bool(re.search(r"^chains printed: 1$", t, M)),
         lambda t: t.replace("chains printed: 1", "chains printed: 2", 1)),
        ("the filter count = the names in the printed list, DisableEncodeUrlFilter first",
         lambda t: (lambda lst, n: bool(lst) and bool(n) and len(lst.group(1).split(",")) == int(n.group(1)) and lst.group(1).startswith("DisableEncodeUrlFilter,"))(
             re.search(r'^the chain for "any request": (.*)$', t, M), re.search(r"^filters in that chain [^:]*: ([0-9]+) · first: DisableEncodeUrlFilter · DisableEncodeUrlFilter at position 1 ", t, M)),
         lambda t: t.replace(", CsrfFilter,", ",", 1)),
        ("no concurrency filter on the anchor; one on the copy with maximumSessions(1)",
         lambda t: "ConcurrentSessionFilter in it: 0" in line(t, "filters in that chain") and "ConcurrentSessionFilter in it: 1" in line(t, "the copy with --copy16.max-sessions=1"),
         lambda t: t.replace("ConcurrentSessionFilter in it: 1", "ConcurrentSessionFilter in it: 0", 1)),
    ],
    "default": [
        ("the id changes at sign-in, read at both ends (S10.80)",
         lambda t: "sign-in: 302 → <host>/ " in t and "and after: different yes" in t and "of its session id: yes" in t and " principal=Asha " in line(t, "whoami (the server's end)"),
         lambda t: t.replace("and after: different yes", "and after: different no", 1)),
        ("the server's session: Tomcat's, 1800 s (the anchor's default)",
         lambda t: "session-class=org.apache.catalina.session.StandardSessionFacade maxInactiveInterval=1800" in t,
         lambda t: t.replace("maxInactiveInterval=1800", "maxInactiveInterval=60", 1)),
        ("the cookie: JSESSIONID, HttpOnly, no SameSite",
         lambda t: bool(re.search(r"^the sign-in POST's Set-Cookie \(attributes\): Set-Cookie: JSESSIONID=<value>; Path=/; HttpOnly$", t, M)),
         lambda t: t.replace("Path=/; HttpOnly", "Path=/; HttpOnly; SameSite=Lax", 1)),
    ],
    "fixation": [
        ("attack: the redirect hands the attacker an id; Asha signs in on it; his address answers principal=Asha",
         lambda t: (lambda b: "his id: the redirect's Location" in b and "the id in her Location: the attacker's" in b
                    and bool(re.search(r"^4 her own whoami .*: 200 principal=Asha$", b, M)) and bool(re.search(r"^5 attacker GET /copy16/whoami;jsessionid=<his>: 200 principal=Asha ·", b, M)))(block(t, "attack")),
         lambda t: sub_in_block(t, "attack", "<his>: 200 principal=Asha ·", "<his>: 302 → <host>/login ·")),
        ("attack: the firewall logs no reject (it is relaxed)",
         lambda t: "the firewall's reject lines in this JVM's log: 0" in block(t, "attack"),
         lambda t: sub_in_block(t, "attack", "reject lines in this JVM's log: 0", "reject lines in this JVM's log: 1")),
        ("D1: the planted link answers 400, the firewall's own words name ';'; nothing signs in on his id",
         lambda t: (lambda b: bool(re.search(r"^2 victim .*: 400 ", b, M)) and bool(re.search(r"reject lines in this JVM's log: [1-9][0-9]* · its own words: RequestRejectedException: .*\";\"", b))
                    and "principal=Asha" not in line(b, "5 attacker") and "3 victim POST: not sent" in b)(block(t, "D1-firewall")),
         lambda t: sub_in_block(t, "D1-firewall", "<his>: 400 ", "<his>: 200 ")),
        ("D2: no id handed out anywhere; the attacker's (made-up) id signs nobody in",
         lambda t: (lambda b: "no id written anywhere" in b and "principal=Asha" not in line(b, "5 attacker"))(block(t, "D2-encodeurl")),
         lambda t: sub_in_block(t, "D2-encodeurl", "no id written anywhere", "the redirect's Location")),
        ("D3: the sign-in moves to a NEW id; Asha signed in; the attacker's id signs nobody in",
         lambda t: (lambda b: "the id in her Location: a NEW one" in b and bool(re.search(r"^4 her own whoami .*: 200 principal=Asha$", b, M)) and "principal=Asha" not in line(b, "5 attacker"))(block(t, "D3-changeid")),
         lambda t: sub_in_block(t, "D3-changeid", "a NEW one", "the attacker's")),
        ("D4: Asha (her own jar) signs in; the planted id answers 302 /login, in the address and as a cookie",
         lambda t: (lambda b: bool(re.search(r"^4 her own whoami .*: 200 principal=Asha$", b, M)) and "principal=Asha" not in line(b, "5 attacker")
                    and line(b, "5 attacker").count("302 → <host>/login") == 2)(block(t, "D4-cookieonly")),
         lambda t: sub_in_block(t, "D4-cookieonly", "4 her own whoami (her jar): 200 principal=Asha", "4 her own whoami (her jar): 302 → <host>/login")),
        ("every defence is one flag from the attack (S10.79), read off the scenarios' own flag lines",
         lambda t: all(flags(t, d) is not None and len(flags(t, "attack") ^ flags(t, d)) == 1 for d in ("D1-firewall", "D2-encodeurl", "D3-changeid", "D4-cookieonly"))
         and len(re.findall(r"^D[1-4]-[a-z]+: flags differing from the attack's: removed --[^ ]+$", t, M)) == 4,
         lambda t: re.sub(r"^(=== D1-firewall · flags: .*)$", r"\1 --copy16.max-sessions=1", t, count=1, flags=M)),
        ("the access log: the attack's ;jsessionid= request lines masked (C10-13)",
         lambda t: bool(re.search(r"request lines carrying ;jsessionid= [1-9][0-9]* · first: \"[A-Z]+ [^\"]*;jsessionid=<session>", block(t, "attack"))),
         lambda t: sub_in_block(t, "attack", ';jsessionid=<session> HTTP/1.1"', ';jsessionid=PLANTED HTTP/1.1"')),
    ],
    "concurrency": [
        ("C1: the second sign-in expires the first — the expired body (200), then 302 /login",
         lambda t: (lambda b: bool(re.search(r'^A whoami: 200 body: "This session has been expired', b, M)) and line(b, "A again:") == "A again: 302 → <host>/login")(block(t, "C1-publisher")),
         lambda t: sub_in_block(t, "C1-publisher", 'A whoami: 200 body: "This session has been expired', "A whoami: 200 principal=Asha")),
        ("C3: prevents-login refuses the second (/login?error); with the publisher a logout frees the slot",
         lambda t: (lambda b: "B: Asha signs in again: 302 → <host>/login?error" in b and bool(re.search(r"^E: Asha signs in after that logout: 302 → <host>/ · E whoami: 200 principal=Asha$", b, M)))(block(t, "C3-prevents-publisher")),
         lambda t: sub_in_block(t, "C3-prevents-publisher", "after that logout: 302 → <host>/ ·", "after that logout: 302 → <host>/login?error ·")),
        ("C4: without the publisher the logout does not free the slot",
         lambda t: "E: Asha signs in after that logout: 302 → <host>/login?error" in block(t, "C4-prevents-no-publisher"),
         lambda t: sub_in_block(t, "C4-prevents-no-publisher", "after that logout: 302 → <host>/login?error", "after that logout: 302 → <host>/")),
        ("the registry named: the in-JVM default (no sessionRegistry( and no store-backed registry in copy/)",
         lambda t: "(sessionRegistry( in copy/: 0 · SpringSessionBackedSessionRegistry in copy/: 0)" in t,
         lambda t: t.replace("sessionRegistry( in copy/: 0", "sessionRegistry( in copy/: 1", 1)),
    ],
    "basic": [
        ("B0 (the anchor's chain): a Basic GET sets no cookie; a wrong password answers 401 with or without the jar",
         lambda t: (lambda b: "200 +0 Set-Cookie" in line(b, "1 Basic") and line(b, "2 the same").endswith(": 401 +0 Set-Cookie: JSESSIONID") and line(b, "3 the same").endswith(": 401 +0 Set-Cookie: JSESSIONID"))(block(t, "B0-anchor-chain")),
         lambda t: sub_in_block(t, "B0-anchor-chain", "the same jar: 401", "the same jar: 200")),
        ("B1: a Basic GET gets a session; a WRONG password WITH that cookie answers 200, the same request without it 401",
         lambda t: (lambda b: "200 +1 Set-Cookie" in line(b, "1 Basic") and line(b, "2 the same").endswith(": 200 +0 Set-Cookie: JSESSIONID") and line(b, "3 the same").endswith(": 401 +0 Set-Cookie: JSESSIONID"))(block(t, "B1-max-sessions")),
         lambda t: sub_in_block(t, "B1-max-sessions", "WRONG password, the same jar: 200", "WRONG password, the same jar: 401")),
        ("B1: a Basic client expires the same user's browser session; B0: it does not",
         lambda t: 'then F whoami: 200 body: "This session has been expired' in block(t, "B1-max-sessions") and "then F whoami: 200 principal=Asha" in block(t, "B0-anchor-chain"),
         lambda t: sub_in_block(t, "B1-max-sessions", 'then F whoami: 200 body: "This session has been expired', "then F whoami: 200 principal=Asha")),
    ],
    "refused": [
        ("the refused edit: red tests named = the failures counted; its own test green; the anchor's suite green",
         lambda t: (lambda m, n, c: bool(m) and bool(n) and int(m.group(2)) > 0 and int(m.group(2)) + int(m.group(3)) == int(n.group(1)) and c)(
             re.search(r"tests per module: Tests run: ([0-9]+), Failures: ([0-9]+), Errors: ([0-9]+)", line(t, "the refused edit")),
             re.search(r"^red tests \(named by the log\): ([0-9]+) ·", t, M),
             "ConcurrentSessionsTest among them: 0" in t and bool(re.search(r"^control .*Tests run: [0-9]+, Failures: 0, Errors: 0, Skipped: 0\|Tests run: [0-9]+, Failures: 0, Errors: 0, Skipped: 0$", t, M))),
         lambda t: t.replace("ConcurrentSessionsTest among them: 0", "ConcurrentSessionsTest among them: 1", 1)),
    ],
    "exercise": [
        ("bash and zsh -f: broken FAIL on principal=Asha, solution PASS, refused FAIL on principal=Asha",
         lambda t: all(re.search(re.escape(f"-- {sh} exercise/check.sh <copy> 21558 <run> {v}") + r"\n(?:(?!-- ).*\n)*?" + re.escape(want) + r".*\n   exit " + code, t)
                       for sh in ("bash", "zsh -f") for v, want, code in (("exercise", "FAIL: the attacker's id still signs in as Asha (principal=Asha)", "1"),
                                                                         ("solution", "PASS: Asha signed in on a new id", "0"),
                                                                         ("refused", "FAIL: the attacker's id still signs in as Asha (principal=Asha)", "1"))),
         lambda t: t.replace("PASS: Asha signed in on a new id", "FAIL: Asha's own sign-in did not hold", 1)),
    ],
    "numbers": [
        ("every number derived (none missing)",
         lambda t: len(re.findall(r"^- ", t, M)) >= 12 and "None" not in t and "?" not in t,
         lambda t: t.replace("- ", "- None ", 1)),
    ],
    "plants": [
        ("every check's plant turned it red",
         lambda t: len(re.findall(r"^  red   ", t, M)) == sum(len(v) for k, v in CHECKS.items() if k != "plants") and "GREEN" not in t,
         lambda t: t.replace("  red   ", "  GREEN ", 1)),
    ],
}


def numbers(d):
    r = lambda n: open(os.path.join(d, n + ".m"), encoding="utf-8").read()
    b, ch, de, fx, cc, ba, rf, ex = (r(n) for n in ("build", "chain", "default", "fixation", "concurrency", "basic", "refused", "exercise"))
    g = lambda rx, s, i=1, fl=0: re.search(rx, s, fl).group(i)
    out = []
    lst = g(r'^the chain for "any request": (.*)$', ch, 1, M).split(", ")
    out.append("- filters in the anchor's chain: %d (first %s; chains printed %s)" % (len(lst), lst[0], g(r"chains printed: ([0-9]+)", ch)))
    out.append("- the copy with maximumSessions(1): filters %s (ConcurrentSessionFilter added)" % g(r"max-sessions=1: filters ([0-9]+)", ch))
    out.append("- the anchor's session timeout (maxInactiveInterval): %s seconds" % g(r"maxInactiveInterval=([0-9]+)", de))
    D4 = ("D1-firewall", "D2-encodeurl", "D3-changeid", "D4-cookieonly")
    ds = [x for x in D4 if "principal=Asha" not in line(block(fx, x), "5 attacker")]
    out.append("- defences that stop the attack put back alone: %d of 4 (%s)" % (len(ds), ", ".join(ds)))
    ok = [x for x in D4 if " principal=Asha" in line(block(fx, x), "control:")]
    out.append("- defences whose positive control (her plain sign-in) holds: %d of 4 (%s)" % (len(ok), ", ".join(ok)))
    vs = [x for x in D4 if re.search(r"^4 her own whoami .*: 200 principal=Asha$", block(fx, x), M)]
    out.append("- defences where she signs in through the planted link itself (her whoami 200 principal=Asha): %d of 4 (%s)" % (len(vs), ", ".join(vs)))
    out.append("- the firewall's answer to the planted link: %s" % g(r"^2 victim [^:]*: ([0-9]{3})", block(fx, "D1-firewall"), 1, M))
    out.append("- the attack row: the attacker's address answers %s" % g(r"^5 attacker [^:]*: ([0-9]{3} principal=[A-Za-z]+)", block(fx, "attack"), 1, M))
    m = re.search(r"tests per module: Tests run: ([0-9]+), Failures: ([0-9]+), Errors: ([0-9]+)", line(rf, "the refused edit"))
    out.append("- the refused anchor edit: %d of %s web tests red" % (int(m.group(2)) + int(m.group(3)), m.group(1)))
    rx = r"TiffinBoxSecurity.java[)]: ([0-9]+) added · code lines [^:]*: ([0-9]+)"
    out.append("- the refused edit's config: %s lines added, %s of them code; the test apart" % (g(rx, rf), g(rx, rf, 2)))
    out.append("- red by class: %s" % g(r"by class: (.*)$", rf, 1, M).strip())
    ctl = re.findall(r"Tests run: ([0-9]+), Failures", line(rf, "control"))
    out.append("- the anchor's suite (control): web %s / client %s, 0 failures" % (ctl[0], ctl[1]))
    for k in ("B0-anchor-chain", "B1-max-sessions"):
        bb = block(ba, k)
        out.append("- %s: Basic GET Set-Cookie %s · wrong password + cookie -> %s · wrong password, no cookie -> %s" % (
            k, g(r"[+]([0-9]) Set-Cookie", line(bb, "1 Basic")), g(r": ([0-9]{3}) ", line(bb, "2 the same")), g(r": ([0-9]{3}) ", line(bb, "3 the same"))))
    out.append("- the copy's TiffinBoxSecurity.java: %s lines added; Copy16.java %s lines" % (g(r"anchor.s: ([0-9]+) lines added", b), g(r"Copy16.java ([0-9]+) lines", b)))
    out.append("- the exercise line: %s words" % g(r"[(]([0-9]+) words[)]", ex))
    return "\n".join(out)


def main():
    cmd = sys.argv[1]
    if cmd == "check":
        n, f = sys.argv[2], sys.argv[3]; t = open(f, encoding="utf-8").read()
        bad = [d for d, fn, _ in CHECKS[n] if not fn(t)]
        for d in bad:
            print(f"  ✗ {n}: {d}")
        print(f"  chk16 {n}: {len(CHECKS[n]) - len(bad)} / {len(CHECKS[n])} checks green")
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
        print(f"  plants that turned their check red: {sum(len(v) for k, v in CHECKS.items() if k != 'plants') - bad} / {sum(len(v) for k, v in CHECKS.items() if k != 'plants')}")
        # the plants capture's own check, on a planted copy of these lines (it must see one GREEN)
        sys.exit(1 if bad else 0)
    if cmd == "plantself":
        t = open(sys.argv[2], encoding="utf-8").read(); desc, fn, plant = CHECKS["plants"][0]
        ok = fn(t) and not fn(plant(t))
        print(f"  plants check on its own planted copy: {'red' if ok else 'GREEN'}"); sys.exit(0 if ok else 1)
    if cmd == "numbers":
        print(numbers(sys.argv[2])); sys.exit(0)
    sys.exit("check NAME FILE | selftest DIR | numbers DIR")


if __name__ == "__main__":
    main()
