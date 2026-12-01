#!/usr/bin/env python3
"""c10-unit07/harness/chk07.py — the course's harness, never TiffinBox's. The checker of unit 07's captures (no anchor change).
  chk07.py check NAME FILE   the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk07.py selftest DIR      every check on its real capture DIR/NAME.m (must pass) and on planted copies (one fact broken each; must be refused)
  chk07.py plantself FILE    the plants capture itself: a copy with one plant line turned to PASSED must be refused
  chk07.py hash DIR          files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out) — chk05's
Every check also runs HYG: a run value's characters never appear — no unmasked bcrypt body, no argon2 / scrypt salt or digest, no hex run
of 40+ (pbkdf2's digest; build's git tree ids excepted), no base64-like run of 20+ holding a digit, an upper and a lower letter, except the ONE pinned demo hash on its
labelled line (shown); no clock word (nanoTime, currentTimeMillis, ms, seconds) next to a number in any capture but build."""
import hashlib, os, re, sys

SKIP = {"target", ".m2-demo", "secrets", ".harness"}
def thash(d):
    fs = []
    for root, dirs, files in os.walk(d, followlinks=True):
        dirs[:] = sorted(x for x in dirs if x not in SKIP)
        for f in sorted(files): fs.append(os.path.relpath(os.path.join(root, f), d))
    lines = [f"{p} {hashlib.md5(open(os.path.join(d, p), 'rb').read()).hexdigest()}" for p in sorted(fs)]
    return len(lines), hashlib.md5(("\n".join(lines) + "\n").encode()).hexdigest()

DEMO_MD5 = "ad35b3f1843d3a8ae5894b3ccd3e7628"     # gate v4's SHOW10["07"] row: md5 of the demo hash's `$2a$10$…` text
LABEL = "demo value, never valid"

def hyg(name, t):
    out = []
    for l in t.splitlines():
        demo = None
        for m in re.finditer(r"\$2[aby]\$\d\d\$(?!<)[./A-Za-z0-9]{53}", l):
            if hashlib.md5(m.group(0).encode()).hexdigest() == DEMO_MD5 and LABEL in l and name == "shown": demo = m.group(0); continue
            out.append("an unmasked bcrypt hash")
        ll = l.replace(demo, "") if demo else l
        if re.search(r"\$argon2[a-z]+\$v=\d+\$m=\d+,t=\d+,p=\d+\$(?!<)", ll): out.append("an argon2 salt/digest")
        if re.search(r"\$[0-9a-f]{4,8}\$(?!<)[A-Za-z0-9+/=]{8,}", ll): out.append("an scrypt salt/digest")
        if re.search(r"[0-9a-f]{40,}", ll) and not (name == "build" and "git tree" in ll): out.append("a hex run of 40+")
        for w in re.findall(r"[A-Za-z0-9+/]{20,}", ll.replace("Argon2PasswordEncoder", "").replace("/", " ")):
            if re.search(r"\d", w) and re.search(r"[A-Z]", w) and re.search(r"[a-z]", w): out.append("a base64-like run"); break
        if name != "build" and re.search(r"(?i)\b(nanoTime|currentTimeMillis)\b|\d\s*(ms|millis|seconds?)\b", ll): out.append("a clock value")
    return sorted(set(out))

def R(rx): return lambda t: re.search(rx, t, re.M) is not None
def E(s): return lambda t: s in t

FACTS = {
  "build": [
    ("before and after are links to ../c10-unit06/after", E("before -> ../c10-unit06/after · after -> ../c10-unit06/after")),
    ("before/ = after/ = c10-tiffinbox by files and md5 (138)", lambda t: (lambda m: bool(m) and m.group(1, 2) == m.group(3, 4) and m.group(1) == "138")(
        re.search(r"\.\./c10-unit06/after\): \((\d+), '([0-9a-f]{32})'\) · \.\./c10-tiffinbox: \((\d+), '([0-9a-f]{32})'\)", t))),
    ("c10-tiffinbox's git tree = HEAD:c10-unit06/after = 9754f107…, 0 status lines", R(r"git tree (9754f107[0-9a-f]{32}) · HEAD:c10-unit06/after \1 · its status lines 0$")),
    ("the build: exit 0, 0 downloads, BUILD SUCCESS", E("exit 0 · Downloading lines 0 · BUILD SUCCESS")),
    ("the seed clone and .harness are git-ignored", E("git-ignored: yes · .harness git-ignored: yes")),
    ("BOOT-INF/lib 172, Spring Security 7.1.3 jars, 0 BouncyCastle jars in the anchor", R(r"BOOT-INF/lib: 172 · .*spring-security-crypto-7\.1\.3\.jar.* · BouncyCastle jars in the anchor: 0$")),
    ("the anchor's encoder is the delegating one; no password service in TiffinBox", E("createDelegatingPasswordEncoder 1 · a UserDetailsPasswordService in main sources: 0 files")),
    ("bcprov 1.87 in the seed clone, sha1 = its .sha1", E("bcprov-jdk18on-1.87.jar in the seed clone yes · its sha1 = the seed's .sha1 file: yes")),
  ],
  "default": [
    ("the default prefix {bcrypt}, shape $2a$10$<53>, length 68", E("prefix {bcrypt} · shape {bcrypt}$2a$10$<53> · length 68 (prefix 8 + hash 60)")),
    ("cost 10 read off the string", R(r"read off the string: algorithm version 2a · cost 10 ")),
    ("matches right true, wrong false", E("matches(the right password) true · matches(a wrong one) false")),
    ("a hash with no {id} -> IllegalArgumentException", E("matches(a hash with no {id}) -> IllegalArgumentException")),
  ],
  "salt": [
    ("the two hashes differ: yes; the salts differ: yes", E("the two hashes differ: yes · their 22-character salts differ: yes")),
    ("both match: yes", E("both match the password: yes")),
    ("the shapes are equal (the mask keeps cost, hides the salt)", E("shapes {bcrypt}$2a$10$<53> and {bcrypt}$2a$10$<53> · shapes equal true")),
    ("the mask's control: a real difference (cost 12) still shows", E("{bcrypt}$2a$12$<53> differs from the cost-10 shape: yes")),
  ],
  "compare": [
    ("argon2id m=16384 t=2 p=1 (@SpringSecurity_v5_8)", E("{argon2@SpringSecurity_v5_8} argon2id v=19 · memory m=16384 KiB · iterations t=2 · parallelism p=1")),
    ("scrypt log2N=16 r=8 p=1 (@SpringSecurity_v5_8)", E("{scrypt@SpringSecurity_v5_8} params field 100801 (hex) -> log2N=16 · r=8 · p=1")),
    ("pbkdf2: the iteration count is NOT in the string", E("{pbkdf2@SpringSecurity_v5_8} hex only (salt + digest); the iteration count is NOT in the string")),
    ("the legacy ids' weaker defaults: argon2 m=4096 t=3, scrypt log2N=14", lambda t: "{argon2} argon2id v=19 · memory m=4096 KiB · iterations t=3" in t and "{scrypt} params field e0801 (hex) -> log2N=14" in t),
    ("every encoder matches its own encode (7 of 7)", lambda t: len(re.findall(r"· matches true$", t, re.M)) == 7 and "matches false" not in t),
    ("BouncyCastle 1.87 on the harness class path", E("BouncyCastle on this class path: yes, bcprov-jdk18on-1.87.jar")),
  ],
  "nobc": [
    ("without BouncyCastle: argon2 -> NoClassDefFoundError, root ClassNotFoundException Argon2Parameters$Builder", E("{argon2@SpringSecurity_v5_8} first encode -> java.lang.NoClassDefFoundError · root java.lang.ClassNotFoundException: org.bouncycastle.crypto.params.Argon2Parameters$Builder")),
    ("without BouncyCastle: scrypt -> NoClassDefFoundError, root ClassNotFoundException generators.SCrypt", E("{scrypt@SpringSecurity_v5_8} first encode -> java.lang.NoClassDefFoundError · root java.lang.ClassNotFoundException: org.bouncycastle.crypto.generators.SCrypt")),
    ("the delegating encoder and both encoder objects build without it (the failure is at the FIRST encode)", lambda t: t.split("-- the same with")[0].count("encoder object built: yes") == 2 and "BouncyCastle on this class path: no\nthe delegating encoder builds: yes" in t),
    ("with 1.87: both first encodes succeed", lambda t: t.split("-- the same with")[-1].count("first encode: encoded") == 2),
  ],
  "noop": [
    ("{noop}: stored as typed", E("what follows the prefix equals the password as typed: true")),
    ("{noop}: matches right true, wrong false", E("the delegating encoder matches it: true · a wrong password: false")),
  ],
  "upgrade": [
    ("upgradeEncoding: cost 10 false, cost 4 true, {sha256} true, {noop} true", E("{bcrypt} cost 10 false · {bcrypt} cost 4 true · {sha256} true · {noop} true")),
    ("at sign-in: cost 4 -> cost 10, re-stored", E("stored {bcrypt}$2a$04$<53> -> signed in -> stored {bcrypt}$2a$10$<53> · re-stored yes")),
    ("at sign-in: {noop} -> {bcrypt} cost 10, re-stored", E("stored {noop}<the password itself> -> signed in -> stored {bcrypt}$2a$10$<53> · re-stored yes")),
    ("at sign-in: cost 10 stays (not re-stored)", E("stored {bcrypt}$2a$10$<53> -> signed in -> stored {bcrypt}$2a$10$<53> · re-stored no")),
    ("both managers are password services", E("JdbcUserDetailsManager true · InMemoryUserDetailsManager true")),
  ],
  "cost": [
    ("cost 10 and cost 12 read off two hashes", E("cost read off the first 10 · off the second 12")),
    ("2^12 / 2^10 = 4, derived", E("2^12 / 2^10 = 4096 / 1024 = 4 (derived from the two numbers read off the hashes; no clock read)")),
  ],
  "shown": [
    ("the demo hash, exactly the pinned string, labelled on its line", lambda t: any(hashlib.md5(m.group(0).encode()).hexdigest() == DEMO_MD5 and LABEL in l
        for l in t.splitlines() for m in re.finditer(r"\$2a\$10\$[./A-Za-z0-9]{53}", l))),
    ("the demo password matches the demo hash; the run's does not", E("the fixture's demo password matches it: true · the run's password matches it: false")),
    ("a running TiffinBox: Asha + the demo password -> 401", R(r"Asha with the fixture's demo password -> 401$")),
    ("a running TiffinBox: demo + the demo password -> 401", R(r"demo with the fixture's demo password -> 401$")),
    ("a running TiffinBox: Asha + this run's password -> 200", R(r"Asha with this run's own password \(the config tree's\) -> 200$")),
    ("TiffinBox stopped by SIGTERM", E("shown stopped by SIGTERM (exit 143)")),
  ],
  "exercise": [
    ("the exercise line, 16 words", E("Make one sign-in store it as bcrypt, cost ten. (16 words)")),
    ("broken (bash and zsh): signs in, {noop} stays, FAIL exit 1", lambda t: len(re.findall(r"check\.sh <lib> <run> exercise/Ex07Users\.java\n   sign-in: signed in\n   stored after one sign-in: \{noop\}<the password itself>\n.*\n   FAIL\n   exit 1", t)) == 2),
    ("solution (bash and zsh): signs in AND {bcrypt}$2a$10$<53>, PASS exit 0", lambda t: len(re.findall(r"exercise/solution/Ex07Users\.java\n   sign-in: signed in\n   stored after one sign-in: \{bcrypt\}\$2a\$10\$<53>\n.*\n   PASS\n   exit 0", t)) == 2),
    ("refused (bash and zsh): REFUSED BadCredentialsException, {noop} stays, refused by name, exit 1", lambda t: len(re.findall(r"exercise/refused/Ex07Users\.java\n   sign-in: REFUSED BadCredentialsException: Bad credentials\n   stored after one sign-in: \{noop\}<the password itself>\n.*\n   REFUSED BY NAME.*\n   exit 1", t)) == 2),
  ],
  "plants": [
    ("every gate plant refused (6)", lambda t: len(re.findall(r"^  plant .*: refused \(", t, re.M)) == 6 and "PASSED" not in t),
    ("the gate's near miss passed and its mask control held", lambda t: re.search(r"near miss .*: passed$", t, re.M) is not None and "mask control: the pinned demo hash kept, a run's real hash masked to <53>: yes" in t),
    ("every chk07 plant refused, every real capture passed", lambda t: re.search(r"^chk07 selftest: (\d+) real captures passed, (\d+) plants refused, 0 plants passed$", t, re.M) is not None),
  ],
}

def check(name, t, quiet=False):
    fails, seen = [], []
    for fact, f in FACTS[name]:
        ok = bool(f(t)); seen.append(("ok  " if ok else "FAIL") + " " + fact)
        if not ok: fails.append(fact)
    h = hyg(name, t)
    seen.append(("ok  " if not h else "FAIL") + " HYG: no run value's characters, no clock value" + ("" if not h else " — " + ", ".join(h)))
    if h: fails.append("HYG")
    if not quiet:
        print(f"  chk07 {name}: " + ("PASS" if not fails else "REFUSED") + f" ({len(seen)} facts)")
        for s in seen: print("     " + s)
    return not fails

# plant values made at run time (never a literal hash in this file — the secrets gate would rightly refuse it)
import secrets as _s
RUNHASH = "$2a$10$" + "".join(_s.choice("./ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") for _ in range(52)) + "e"
RUNB64 = "Ab1" + _s.token_urlsafe(40).replace("-", "A").replace("_", "b")[:41]
# one plant per fact: (capture, the fact's index or "HYG", old, new). Each must make check() refuse.
PLANTS = [
  ("build", 0, "after -> ../c10-unit06/after", "after -> ../c10-unit05/after"),
  ("build", 1, "../c10-tiffinbox: (138, 'ecf743a8", "../c10-tiffinbox: (139, 'ecf743a8"),
  ("build", 2, "its status lines 0", "its status lines 1"),
  ("build", 3, "Downloading lines 0", "Downloading lines 3"),
  ("build", 4, ".harness git-ignored: yes", ".harness git-ignored: no"),
  ("build", 5, "BouncyCastle jars in the anchor: 0", "BouncyCastle jars in the anchor: 1"),
  ("build", 6, "UserDetailsPasswordService in main sources: 0", "UserDetailsPasswordService in main sources: 1"),
  ("build", 7, "its sha1 = the seed's .sha1 file: yes", "its sha1 = the seed's .sha1 file: no"),
  ("default", 0, "shape {bcrypt}$2a$10$<53> · length 68", "shape {bcrypt}$2a$12$<53> · length 68"),
  ("default", 1, "cost 10 ", "cost 12 "),
  ("default", 2, "matches(a wrong one) false", "matches(a wrong one) true"),
  ("default", 3, "-> IllegalArgumentException", "did not throw"),
  ("default", "HYG", "shape {bcrypt}$2a$10$<53>", "shape {bcrypt}" + RUNHASH),
  ("salt", 0, "the two hashes differ: yes", "the two hashes differ: no"),
  ("salt", 1, "both match the password: yes", "both match the password: no"),
  ("salt", 2, "shapes equal true", "shapes equal false"),
  ("salt", 3, "differs from the cost-10 shape: yes", "differs from the cost-10 shape: no"),
  ("compare", 0, "m=16384 KiB · iterations t=2", "m=19456 KiB · iterations t=2"),
  ("compare", 1, "log2N=16 · r=8 · p=1", "log2N=17 · r=8 · p=1"),
  ("compare", 2, "the iteration count is NOT in the string", "310000 iterations read off the string"),
  ("compare", 3, "{argon2} argon2id v=19 · memory m=4096", "{argon2} argon2id v=19 · memory m=16384"),
  ("compare", 4, "length 60 · matches true", "length 60 · matches false"),
  ("compare", 5, "yes, bcprov-jdk18on-1.87.jar", "yes, bcprov-jdk18on-1.81.1.jar"),
  ("compare", "HYG", "$argon2id$v=19$m=16384,t=2,p=1$<salt>$<digest>", "$argon2id$v=19$m=16384,t=2,p=1$" + RUNB64[:22] + "$" + RUNB64[22:]),
  ("compare", "HYG", "shape <hex 96>", "shape " + "ab12" * 24),
  ("nobc", 0, "root java.lang.ClassNotFoundException: org.bouncycastle.crypto.params.Argon2Parameters$Builder", "root java.lang.IllegalStateException: x"),
  ("nobc", 1, "org.bouncycastle.crypto.generators.SCrypt", "org.bouncycastle.crypto.generators.Other"),
  ("nobc", 2, "encoder object built: yes (Argon2PasswordEncoder)", "encoder object built: no (Argon2PasswordEncoder)"),
  ("nobc", 3, "{scrypt@SpringSecurity_v5_8} first encode: encoded", "{scrypt@SpringSecurity_v5_8} first encode: failed"),
  ("noop", 0, "equals the password as typed: true", "equals the password as typed: false"),
  ("noop", 1, "a wrong password: false", "a wrong password: true"),
  ("upgrade", 0, "{bcrypt} cost 10 false", "{bcrypt} cost 10 true"),
  ("upgrade", 1, "stored {bcrypt}$2a$04$<53> -> signed in -> stored {bcrypt}$2a$10$<53>", "stored {bcrypt}$2a$04$<53> -> signed in -> stored {bcrypt}$2a$04$<53>"),
  ("upgrade", 2, "stored {noop}<the password itself> -> signed in -> stored {bcrypt}", "stored {noop}<the password itself> -> signed in -> stored {noop}"),
  ("upgrade", 3, "re-stored no", "re-stored yes"),
  ("upgrade", 4, "InMemoryUserDetailsManager true", "InMemoryUserDetailsManager false"),
  ("cost", 0, "off the second 12", "off the second 11"),
  ("cost", 1, "= 4096 / 1024 = 4 (", "= 4096 / 1024 = 4.00 ("),
  ("cost", "HYG", "no clock read)", "no clock read) · 2^10 took 61 ms"),
  ("shown", 0, " (demo value, never valid)", " (a demo)"),
  ("shown", 0, "W.ELJbvEEK", "W.ELJbvEEL"),
  ("shown", 1, "the run's password matches it: false", "the run's password matches it: true"),
  ("shown", 2, "Asha with the fixture's demo password -> 401", "Asha with the fixture's demo password -> 200"),
  ("shown", 3, "demo with the fixture's demo password -> 401", "demo with the fixture's demo password -> 200"),
  ("shown", 4, "(the config tree's) -> 200", "(the config tree's) -> 401"),
  ("shown", 5, "(exit 143)", "(exit 137)"),
  ("exercise", 0, "(16 words)", "(17 words)"),
  ("exercise", 1, "{noop}<the password itself>\n   signed in: yes · stored as bcrypt cost 10: no · NoOpPasswordEncoder named in the file: 0\n   FAIL\n   exit 1", "{noop}<the password itself>\n   signed in: yes · stored as bcrypt cost 10: no · NoOpPasswordEncoder named in the file: 0\n   PASS\n   exit 0"),
  ("exercise", 2, "stored after one sign-in: {bcrypt}$2a$10$<53>", "stored after one sign-in: {bcrypt}$2a$04$<53>"),
  ("exercise", 3, "   REFUSED BY NAME", "   PASS (no name check)"),
]

def selftest(d):
    real = refused = passed = 0
    for n in FACTS:
        if n == "plants": continue
        p = os.path.join(d, n + ".m")
        t = open(p, encoding="utf-8").read()
        if not check(n, t, quiet=True): print(f"  REAL capture {n} does not pass its own check"); return 1
        real += 1
    for n, idx, old, new in PLANTS:
        t = open(os.path.join(d, n + ".m"), encoding="utf-8").read()
        if old not in t: print(f"  plant {n}/{idx}: its text is not in the capture ({old[:50]!r}) — a plant that cannot apply"); return 1
        ok = check(n, t.replace(old, new, 1), quiet=True)
        if ok: passed += 1; print(f"  plant {n}/{idx} PASSED — the check cannot distinguish it")
        else: refused += 1
    covered = {(n, i) for n, i, _, _ in PLANTS}
    missing = [(n, i) for n in FACTS if n != "plants" for i in list(range(len(FACTS[n])))]
    missing = [x for x in missing if x not in covered]
    print(f"  plants per fact: {len(covered)} facts planted; facts with no plant: {len(missing)} {missing if missing else ''}".rstrip())
    print(f"chk07 selftest: {real} real captures passed, {refused} plants refused, {passed} plants passed")
    return 0 if passed == 0 and not missing else 1

def plantself(p):
    t = open(p, encoding="utf-8").read()
    bad = [t.replace(": refused (", ": PASSED - the gate cannot refuse it (", 1), t.replace("0 plants passed", "1 plants passed"),
           t.replace("mask control: the pinned demo hash kept, a run's real hash masked to <53>: yes", "mask control: ...: NO")]
    r = [check("plants", b, quiet=True) for b in bad]
    print(f"  plants check on 3 planted copies: {'all refused' if not any(r) else 'one PASSED'}")
    return 1 if any(r) else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "hash": print(thash(a[1]))
    elif a[0] == "check": sys.exit(0 if check(a[1], open(a[2], encoding="utf-8").read()) else 1)
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "plantself": sys.exit(plantself(a[1]))
