#!/usr/bin/env python3
"""readme22.py UNITDIR - writes UNITDIR/README.md from the shipped captures (.r-*.out) and the exercise texts; every number in it is READ off a
capture line (a value it cannot read prints as MISSING, and chk22 then fails). No duration word, no seed number in a sentence, no class name in
camel case outside code spans (lesson 30: the spoken names are given in 'For the script'). Python 3.9 (the receipt's /usr/bin/python3)."""
import os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
C = {k: rd(".r-%s.out" % k) for k in ("tree", "p0", "seeds", "witness", "census", "plants", "exercise", "order", "b1", "stale")}
def g(k, rx, i=1, d="MISSING"):
    m = re.search(rx, C[k], re.M)
    return (m.group(i) or d) if m else d
W = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen",
     "sixteen", "seventeen", "eighteen", "nineteen", "twenty", "twenty-one", "twenty-two", "twenty-three", "twenty-four", "twenty-five",
     "twenty-six", "twenty-seven", "twenty-eight", "twenty-nine", "thirty"]
def w(n):
    try: return W[int(n)]
    except Exception: return "MISSING"
L = []
add = L.append
add("# Course 11, unit 22 — Test Data: Builders and the Shared-Fixture Problem")
add("")
add("An anchor change, test code only. `before` = `../c11-unit18/after`; `after/` = before + `harness/edit/apply22.sh` = `../c11-tiffinbox`. "
    "Run `bash c11-unit22/receipts.sh` (bash 3.2 or 5): every number below is read off its captures (`.r-*.out`, md5 in `receipts.md5`).")
add("")
add("## The change")
add("- Files: %s (%s); lines added %s, removed %s; `src/main` or `pom.xml` files in the diff: %s." % (
    g("tree", r"^  files: (\d+) ·"), " ".join("`%s`" % f for f in g("tree", r"^  main code files in the diff \(src/main or a pom\.xml\): \d+ · the files: (.*)$").split()),
    g("tree", r"every added line: (\d+)"), g("tree", r"every removed line: (\d+)"), g("tree", r"main code files in the diff \(src/main or a pom\.xml\): (\d+)")))
add("- `CustomerBuilder.java`: a test-data builder for `Customer` (`aCustomer().named(…).mealsPerDay(…).build()`), a plain class: Spring stereotype or "
    "configuration annotation lines %s (with `@Component` planted on a scratch copy: %s), no `@Test`." % (
    g("tree", r"CustomerBuilder\.java \(after/\): Spring stereotype / configuration annotation lines: (\d+)"), g("tree", r"S11\.39 plant .*annotation lines: (\d+) \(the check can fail\)")))
add("- `CustomerFieldsTest.java`: its three list tests make two customers of their own with the builder, add them through the customer repository, "
    "assert only on those two, and remove them after each test. Lines naming Meera, before → after: %s." % g("tree", r"before -> after: (\d+ -> \d+) lines naming Meera"))
add("")
add("## P0, the census, the jar")
add("- `%s` · `%s`" % (g("p0", r"^(p0-before: maven exit \d+ · classes \d+ · tests \d+ · F \d+ · E \d+)"), g("p0", r"^(p0-after: maven exit \d+ · classes \d+ · tests \d+ · F \d+ · E \d+)")))
add("- `%s`: the fields test keeps the shared key; the builder is no test class and adds no context." % g("p0", r"^(CENSUS contexts before \d+ -> after \d+ \(\+\d+\))"))
add("- `%s` (`%s`): test sources never enter the jar." % (g("p0", r"^(JAR md5 distinct values over the six builds .*)$"), g("p0", r"^p0-after: jar md5 ([0-9a-f]{32})$")))
add("")
add("## The order dependence (`before`)")
add("Recorded once and only re-read here: the order batch, the plants and near misses, and B1; re-run by every receipt: P0 on both sides, the jar, the census, the witness, and the record's red and green seeds on before/ and after/. "
    "As ruling 10 has it, the receipt reads its red and green seeds off the hashed order record (it does not shuffle until one is red), so every run of record replays the same class orders.")
add("")
add("- Red, as the shipped test prints it: `%s`" % g("seeds", r"^  \[red-b-1\] ASSERT (.*)$"))
add("- The red seed on before: `%s`, `%s`; under the fix, the same seed: `%s`, `%s`." % (
    g("seeds", r"^red-b-1: maven exit \d+ · (classes \d+ · tests \d+ · F \d+ · E \d+)"), g("seeds", r"^red-b-1: .*(feed@\S+ fields@\S+: [^·]+?) ·"),
    g("seeds", r"^red-a-1: maven exit \d+ · (classes \d+ · tests \d+ · F \d+ · E \d+)"), g("seeds", r"^red-a-1: .*(feed@\S+ fields@\S+: [^·]+?) ·")))
add("- The green seed (the control): before `%s` · after `%s`." % (g("seeds", r"^green-b-1: maven exit \d+ · (classes \d+ · tests \d+ · F \d+ · E \d+)"), g("seeds", r"^green-a-1: maven exit \d+ · (classes \d+ · tests \d+ · F \d+ · E \d+)")))
add("- \"Before\" always means before in that run's own class order (its `Running` lines), never \"first of all classes\".")
add("")
rb, nb = g("order", r"before red (\d+) of \d+ ·"), g("order", r"before red \d+ of (\d+) ·")
ra, na = g("order", r"after red (\d+) of \d+ ·"), g("order", r"after red \d+ of (\d+) ·")
add("**The recorded batch** (Surefire's random class order, module `tiffinbox-web`, this machine; alternated before / after; `harness/order-record.txt`): "
    "before red in %s of %s complete runs, after red in %s of %s." % (rb, nb, ra, na))
add("")
add("| side | feed test before the fields test, red | … green | fields test before the feed test, red | … green |")
add("|---|---|---|---|---|")
for s in ("before/", "after/"):
    m = re.search(r"^TWO-BY-TWO " + re.escape(s) + r" feed-before-fields & red (\d+) · feed-before-fields & green (\d+) · fields-before-feed & red (\d+) · fields-before-feed & green (\d+)$", C["order"], re.M)
    add("| %s | %s |" % (s, " | ".join(m.groups()) if m else "MISSING | MISSING | MISSING | MISSING"))
add("")
add("- `%s` — never more is claimed." % g("order", r"^(BOUND after/ .*?) \(command:"))
add("- `%s`" % g("order", r"^(FISHER .*?) \(command:"))
add("- Voiced only as \"%s of %s before, zero of %s after\", with its scope: Surefire's random class order, this module, this machine." % (w(rb), w(nb), w(na)))
add("- The full red condition: red when the feed test has committed its customer AND the fields test's context reads the list after that commit.")
add("")
add("## Why: one database, many contexts, a cached list (the witness, a labelled harness on a scratch copy)")
for s, n in (("before", "wit-b"), ("after", "wit-a")):
    add("- %s, default order: `%s` · `%s` · `%s`" % (s, g("witness", r"^  \[" + n + r"\] (classes witnessed .*)$"), g("witness", r"^  \[" + n + r"\] (writer classes .*)$"),
        g("witness", r"^  \[" + n + r"\] writer set md5 \w+ · (rows: .*)$")))
add("- At the fields test (after/): `%s` — the fixed test writes and deletes its own two rows in each test, so the witness does not count it as a writer." % g("witness", r"^  \[wit-a\] (AT CustomerFieldsTest: .*)$"))
for n in ("wit-s1", "wit-s2"):
    add("- A green run with the feed test before the fields test (EV22a's): `%s` · `%s`" % (g("witness", r"^" + n + r": .*(feed@\S+ fields@\S+: [^·]+?) ·"), g("witness", r"^  \[" + n + r"\] (AT CustomerFieldsTest: .*)$")))
add("- Those two: %s" % g("witness", r"^RULING6 (.*)$"))
add("")
add("## B1 (S11.5's batch for this change, recorded)")
add("- `%s` — the fields test and every class it shares the test context with; `%s`." % (g("b1", r"^(B1FULL tally: .*)$"), g("b1", r"^(runs green with .*)$")))
add("")
add("## What the fix removes")
add("It removes this test's dependence on rows other test classes commit. The shared database stays, and every context still keeps a cached customer list: "
    "the fields test now compares only the values of the rows it wrote (it still checks that every row of the list has exactly the asked fields, `CustomerFieldsTest.java:80-81`), "
    "and after each of its tests it removes its rows and clears its own context's caches (`:60-:61`).")
add("Fix A (the fields test on a database of its own) is not built: BLUE measured it at one context more (16 → 17), and it still reads the seed.")
add("")
add("## Plants and near misses (recorded, `harness/plants-record.txt`, three runs each)")
add("| plant | red · green (S11.54) | the reds |")
add("|---|---|---|")
for k, lab in (("anil", "a fifth seed row that sorts first (V2)"), ("zara", "a fifth seed row that sorts last + her login (V2 + V8)"),
               ("filterplant", "the filter answer + Priya's meal type changed (V2)"), ("fixbplant", "fix B + Priya's meal type changed (V2)")):
    rg = g("plants", r"^  \[" + k + r"-1\] S11\.54 (red \d+ · green \d+)")
    reds = sorted(set(re.findall(r"^  \[" + k + r"-1\] RED (\S+)", C["plants"], re.M)))
    add("| %s | %s | %s |" % (lab, rg, " ".join("`" + r + "`" for r in reds) or "none"))
add("")
add("## Exercise")
add("- Question: \"%s\" (%s words)" % (g("exercise", r"^EXERCISE — \"(.*)\" \(\d+ words"), g("exercise", r"^EXERCISE — .*\((\d+) words")))
add("- Solution: \"%s\" (%s words)" % (g("exercise", r"^the solution, in one sentence: \"(.*)\" \(\d+ words"), g("exercise", r"^the solution, in one sentence: .*\((\d+) words")))
add("")
add("| answer | verdict (read from two lines) |")
add("|---|---|")
for a in ("broken", "solution", "near-miss-dirties-context", "near-miss-order", "near-miss-rerun", "near-miss-filter"):
    add("| %s | %s |" % (a, g("exercise", r"^" + a + r" \[result\] .* -> (.*)$")))
add("")
add("## What the order batch runs, and does not run")
for l in re.findall(r"^DOES-NOT-RUN (.*)$", C["order"], re.M):
    add("- " + l)
    if "Failsafe" in l: add("  - *Correction (2026-12-15, Course 11 unit 24): the anchor runs no Failsafe — its integration tests run in Surefire's second execution `container-tests`, bound to integration-test. The line above is the pre-registered record's word, kept as filed.*")
add("- That part's md5: `%s`." % g("order", r"^the record.s .does not run. part: md5 ([0-9a-f]{32})$"))
add("")
add("## For the script")
add("- Spoken names: `CustomerFieldsTest` → the fields test · `FeedTest` → the feed test · `CustomerBuilder` → the customer builder · `UsersTableTest` → the users-table test · `runOrder=random` → Surefire's random order.")
add("- May not say: a seed number; any sentence chk22's lesson-34 gate refuses; a bare default-order claim (say: green in the three fixed orders tried on this machine); S11.50's words for this red (it is an order dependence: one seed, the same red three times); a rate; a count the receipt does not re-derive on its own trees.")
add("")
add("## Not measured")
add("- Surefire's default order on another file system (E-S4-1) · parallel forks · the container ITs · fix A on this tree.")
open(os.path.join(u, "README.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")
print("README.md written: lines %d · MISSING %d" % (len(L), sum(l.count("MISSING") for l in L)))
