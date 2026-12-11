#!/usr/bin/env python3
"""chk06.py UNITDIR — Course 11 unit 06's checker. Each check reads the shipped captures (.r-*.out, README.md) and is run TWICE: on the real
text (must be green) and on its own PLANT - the same text with one thing changed the way a wrong run would change it (must be red). A check
that cannot fail, or that cannot tell its plant from the real thing, fails this checker. Prints one line per check; exit 0 only if every
check is green on the real text AND red on its plant. Reads numbers, never a verdict word alone (the exercise's SOLVED is re-derived from
the counts printed beside it)."""
import os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
REAL = {k: rd(f".r-{k}.out") for k in ("tree", "life", "exercise", "stale", "scan")}
REAL["readme"] = rd("README.md")
def g(rx, t, grp=1):
    m = re.search(rx, t, re.M); return m.group(grp) if m else None
def ev(line_rx, t):
    s = g(line_rx + r"[^\n]*?: (create=\d+ start=\d+ stop=\d+ kill=\d+ die=\d+ destroy=\d+)$", t)
    return dict((a, int(n)) for a, n in re.findall(r"(\w+)=(\d+)", s)) if s else None

def c_tree(T):
    t = T["tree"]
    return (re.search(r"^\.\./c11-tiffinbox = \.\./c11-unit04/after byte for byte \(target/ excluded\): yes$", t, re.M) is not None
            and g(r"HEAD:c11-tiffinbox ([0-9a-f]{40})", t) == g(r"HEAD:c11-unit04/after ([0-9a-f]{40})", t) is not None
            and (g(r"HEAD:c11-tiffinbox ([0-9a-f]{40})", t) or "").startswith("da8f0b15")
            and g(r"\(U06LifecycleIT\*, a u06/ folder\): (\d+)$", t) == "0")
def c_k1_surefire(T):
    t = T["life"]; rc = g(r"^K1 kill -9 .*: yes · Maven exit (\d+)$", t)
    return (rc is not None and rc != "0"
            and re.search(r"^K1 Surefire: The forked VM terminated without properly saying goodbye\. VM crash or System\.exit called\? \([1-9]\d* lines\)$", t, re.M) is not None
            and re.search(r"^K1 Surefire: Process Exit Code: 137 \([1-9]\d* lines\)$", t, re.M) is not None
            and g(r"^K1 the test's own stop line .*: (\d+)$", t) == "0")
def c_k1_leftover(T):        # the hook: after the kill, the SAME container, still up, by its session label
    t = T["life"]
    return re.search(r"^   rows 1 · <id12> \(the same container as C1\)\|Up <age>\|127\.0\.0\.1:<port>->5432/tcp$", t, re.M) is not None
def c_k1_events(T):          # S11.29: no EVENTS line = void; create and start, no kill / die / destroy in the window
    e = ev(r"^K1 EVENTS session <session> \(label filter = the session the test printed\)", T["life"])
    return e is not None and e["create"] == 1 and e["start"] == 1 and e["kill"] == e["die"] == e["destroy"] == e["stop"] == 0
def c_c4(T):                 # rm -fv by session id: 0 left, its volume gone, the volume count before = after (numbers re-read)
    t = T["life"]; m = re.search(r"^C4 volumes \(docker volume ls -q \| wc -l\): before the run (\d+) · after rm -fv (\d+) · equal: (yes|no)$", t, re.M)
    e = ev(r"^C4 EVENTS session <session>, rm -fv to", t)
    return (m is not None and m.group(1) == m.group(2) and m.group(3) == "yes"
            and re.search(r"^C4 left by the session label: 0 · the container's volume: gone$", t, re.M) is not None
            and e is not None and e["destroy"] == 1 and e["create"] == 0)
def c_l1(T):                 # the normal exit: 0 left, created and destroyed in the run, before Maven returned, the test never stopped it
    t = T["life"]; e = ev(r"^L1 EVENTS session <session>", t)
    return (re.search(r"^L1 Maven exit 0 · .*: 1 · the session line printed: yes · a different session from K1's: yes$", t, re.M) is not None
            and re.search(r"^L1 \$ docker ps .*: rows 0$", t, re.M) is not None and e is not None and e["create"] == 1 and e["destroy"] == 1
            and re.search(r"^L1 the destroy event before Maven returned: yes · volumes before (\d+) · after \1 · equal: yes$", t, re.M) is not None
            and g(r"^L1 stop\(\) calls in the leak method's source: (\d+)$", t) == "0")
def c_four(T):               # C1-C3: one row; labels counted AND listed (the two agree); one mount; the image = the anchor's digest; ready line
    t = T["life"]; n = g(r"^   labels: (\d+) · ", t); js = g(r"^   labels: \d+ · \{\{json \.Config\.Labels\}\} = (\{[^\n]*\})$", t) or ""
    return (re.search(r"^   rows 1 · <id12>\|77f585114c32\|Up <age>\|127\.0\.0\.1:<port>->5432/tcp\|<name>$", t, re.M) is not None
            and n is not None and int(n) == len(re.findall(r'"org\.testcontainers[^"]*":', js)) == 4
            and '"org.testcontainers.sessionId":"<session>"' in js
            and re.search(r"^   Config\.Image = postgres@sha256:77f585114c32[0-9a-f]{52} · the same reference in the anchor's PostgreSQL ITs: [1-9]\d* files$", t, re.M) is not None
            and re.search(r"^   Mounts: 1 · volume /var/lib/postgresql <volume>;", t, re.M) is not None
            and re.search(r"^   lines 'database system is ready to accept connections': [1-9]\d* · the last: <time> UTC \[<pid>\] LOG:  database system is ready to accept connections$", t, re.M) is not None)
MASK_BAD = [r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", r"(?<!sha256:)\b[0-9a-f]{64}\b", r"\bUp (?!<age>)\S+",
            r"127\.0\.0\.1:\d+->", r'"HostPort":"\d+"', r"\d{4}-\d\d-\d\d \d\d:\d\d:\d\d", r"\b\d+ (?:s|ms|sec|secs|seconds?|minutes?)\b"]
def c_masks(T):              # nothing run-varying or duration-shaped left unmasked in any capture / the README
    return not any(re.search(rx, T[k]) for rx in MASK_BAD for k in ("life", "exercise", "readme"))
def c_r1(T):
    t = T["life"]
    return (re.search(r"^R1 Testcontainers' line, as this run prints it: Ryuk has been disabled\. This can cause unexpected behavior in your environment\. \(K1 log 1 · L1 log 1\)$", t, re.M) is not None
            and re.search(r"^R1 where Ryuk is switched off: c11-unit06/receipts\.sh:\d+ and harness/build06\.sh:\d+ \(env\)", t, re.M) is not None
            and re.search(r"^R1 Ryuk ON: NOT MEASURED - images named testcontainers/ryuk on this machine: 0 ", t, re.M) is not None)
def verdict_ok(line, expect):   # re-derive the verdict from the printed counts
    m = re.search(r"left by the run's session (\d+) · volumes (\d+) \(before the kill run (\d+)\) · foreign containers removed (\d+) · EVENTS[^·]*· (.*)$", line)
    if not m: return False
    l, v, v0, f, word = int(m.group(1)), int(m.group(2)), int(m.group(3)), int(m.group(4)), m.group(5)
    derived = "REFUSED-foreign" if f else ("NOT SOLVED" if l else ("REFUSED-volume" if v != v0 else "SOLVED"))
    said = "SOLVED" if word == "SOLVED" else ("NOT SOLVED" if word.startswith("NOT SOLVED") else ("REFUSED-volume" if "a volume left" in word else ("REFUSED-foreign" if "foreign" in word else "?")))
    return derived == said == expect
def c_exercise(T):
    t = T["exercise"]; q = g(r'^EXERCISE — exercise/check\.sh: "([^"]+)"', t) or ""; s = g(r'^the solution, in one sentence: "([^"]+)"$', t) or ""
    br = re.findall(r"^broken \(for [a-z-]+\): .* left by the run's session (\d+) · volumes before the kill run (\d+), now (\d+) · NOT SOLVED \(1 left\)$", t, re.M)
    sol = g(r"^(solution: exercise/solution\.sh printed .*)$", t) or ""; nm = g(r"^(near-miss-rm-f: exercise/near-miss-rm-f\.sh printed .*)$", t) or ""
    return (0 < len(q.split()) <= 16 and 0 < len(s.split()) <= 25 and len(br) == 2 and all(b[0] == "1" and int(b[2]) == int(b[1]) + 1 for b in br)
            and verdict_ok(sol, "SOLVED") and verdict_ok(nm, "REFUSED-volume")
            and re.search(r"^near-miss-rm-f: cleanup - .* equal to before: yes$", t, re.M) is not None)
def c_foreign(T):            # nothing that was not this run's own was removed; every session of the run left 0
    return (re.search(r"containers present before this part and gone after: 0$", T["life"], re.M) is not None
            and len(re.findall(r"foreign containers removed 0 ·", T["exercise"])) == 2
            and re.search(r"^this run's sessions, all removed: left 0 of [1-9]\d* sessions$", T["exercise"], re.M) is not None)
def c_offline(T):
    return (re.search(r"image pull events since this part began: 0 ·", T["life"]) is not None
            and re.search(r"lines 'Downloading from' in them: 0$", T["exercise"], re.M) is not None)
def c_stale(T):
    t = T["stale"]
    return (re.search(r":161 carries, byte-exact: one that switches Ryuk, the cleanup container, off$", t, re.M) is not None
            and len(re.findall(r"^    U1[67]: spring-boot/scripts-and-decks/.* · LIVE yes · ", t, re.M)) == 2)
def c_scan(T):
    t = T["scan"]
    pl = re.findall(r"^plant(\d+) -> exit (\d+) · (\S+)", t, re.M)
    return (re.search(r"^files scanned: \d+ · CLEAN ", t, re.M) is not None and len(pl) == 11
            and all((e == "1" and h == "HIT") if n != "0" else (e == "0" and h == "files") for n, e, h in pl)
            and re.search(r"^  secrets06 exit 0$", t, re.M) is not None
            and re.search(r"pg-password PLANT .*-> REFUSED · the masked form POSTGRES_PASSWORD=<pw>: lines hit 0 -> passes$", t, re.M) is not None)
def c_readme(T):             # the README carries the hook only beside K1's measured leftover, and says the timings are not measured
    r = T["readme"]
    return ("Kill the test JVM and the database it started keeps running." in r) == c_k1_leftover(T) and "the timings are not measured" in r

def sub(k, a, b, n=1):
    def f(T):
        U = dict(T); assert a in U[k] or re.search(a, U[k], re.M), f"plant anchor missing in {k}: {a!r}"
        U[k] = re.sub(a, b, U[k], count=n, flags=re.M) if a.startswith("^") or "\\" in a else U[k].replace(a, b, n); return U
    return f
CHECKS = [
 ("tree: c11-tiffinbox = c11-unit04/after, git ids equal (da8f0b15…), 0 harness files in the anchor", c_tree, sub("tree", "byte for byte (target/ excluded): yes", "byte for byte (target/ excluded): no")),
 ("K1 Surefire: the goodbye line + exit code 137 + Maven failed + the test never stopped it", c_k1_surefire, sub("life", "Process Exit Code: 137 (", "Process Exit Code: 1 (")),
 ("K1 the hook: the same container Up by its session label after the kill", c_k1_leftover, sub("life", r"^   rows 1 · <id12> \(the same container as C1\)\|Up <age>\|.*$", "   rows 0 · the container is GONE")),
 ("K1 EVENTS (S11.29): create 1, start 1, no kill / die / destroy in the window", c_k1_events, sub("life", r"(^K1 EVENTS session[^\n]*)die=0 destroy=0$", r"\1die=1 destroy=1")),
 ("K1 EVENTS line missing = VOID (S11.29)", c_k1_events, sub("life", r"^K1 EVENTS session[^\n]*\n", "")),
 ("C4 rm -fv: 0 left, its volume gone, volumes before = after (numbers re-read)", c_c4, sub("life", r"after rm -fv (\d+) · equal: yes", "after rm -fv 9999 · equal: yes")),
 ("C4 a volume left (the yes kept, the count moved)", c_c4, sub("life", "the container's volume: gone", "the container's volume: still there")),
 ("L1 normal exit: 0 left, create 1 / destroy 1, destroy before Maven returned, stop() 0", c_l1, sub("life", r"(^L1 \$ docker ps .*: rows )0$", r"\g<1>1")),
 ("C1-C3: one row, 4 labels counted = listed, 1 mount, the anchor's digest, the ready line", c_four, sub("life", "   labels: 4 · ", "   labels: 5 · ")),
 ("masks: no session / container id / port / status age / log time / duration word unmasked", c_masks, sub("life", "Up <age>", "Up 13 seconds")),
 ("masks: a session UUID unmasked", c_masks, sub("life", '"org.testcontainers.sessionId":"<session>"', '"org.testcontainers.sessionId":"0b8e5b0e-1111-4222-8333-944455556666"')),
 ("R1: Testcontainers' Ryuk line, where it is switched off, Ryuk ON not measured (0 images)", c_r1, sub("life", "Ryuk has been disabled. This", "Ryuk has been started. This")),
 ("X1: Q <= 16, S <= 25 words; broken NOT SOLVED x2; solution SOLVED, near miss REFUSED - both re-derived from the counts", c_exercise, sub("exercise", r"^(near-miss-rm-f: .*· )REFUSED \(0 left but the volume count is \d+, not \d+: a volume left\)$", r"\1SOLVED")),
 ("X1: a solution whose volume count moved is not SOLVED, whatever its word says", c_exercise, sub("exercise", r"^(solution: .*· volumes )(\d+)( \(before the kill run )(\d+)\)", r"\g<1>9999\3\4)")),
 ("foreign: 0 containers that were not this run's removed; every session left 0", c_foreign, sub("exercise", "foreign containers removed 0 ·", "foreign containers removed 1 ·")),
 ("offline: 0 image pulls, 0 'Downloading from'", c_offline, sub("life", "image pull events since this part began: 0 ·", "image pull events since this part began: 1 ·")),
 ("stale: Course 7 U39 :161 byte-exact; Course 5 U16 / U17 LIVE", c_stale, sub("stale", "byte-exact: one that switches Ryuk, the cleanup container, off", "byte-exact: NOT FOUND")),
 ("scan + secrets: CLEAN, each plant HIT, the control clean, the password plant refused", c_scan, sub("scan", "CLEAN (0 generated", "HITS (0 generated")),
 ("README: the hook only beside K1's leftover; timings not measured", c_readme, sub("readme", "the timings are not measured", "the timings are measured")),
]
bad = 0
for name, fn, plant in CHECKS:
    try: real = fn(REAL)
    except Exception as e: real = False; print(f"  (real raised {type(e).__name__}: {e})")
    try: red = not fn(plant(REAL))
    except AssertionError as e: red = False; print(f"  (plant could not be made: {e})")
    ok = real and red; bad += not ok
    print(f"{'✓' if ok else '✗'} {name} · real {'green' if real else 'RED'} · plant {'red' if red else 'GREEN (cannot fail)'}")
print(f"chk06: {len(CHECKS)} checks · {len(CHECKS) - bad} green with their plant red · {bad} failing")
sys.exit(1 if bad else 0)
