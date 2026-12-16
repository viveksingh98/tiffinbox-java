#!/usr/bin/env python3
"""chk22.py UNITDIR - Course 11 unit 22's checker (chk18's form). Each check reads the shipped captures (.r-*.out, README.md, the exercise texts,
the edit set as shipped in after/) and is run TWICE: on the real text (must be green) and on its own PLANT - the same text with one thing changed
the way a wrong run or a wrong sentence would change it (must be red). Exit 0 only if every check is green on the real text AND red on its plant.
Values are read off the lines (per run, per side, per answer), never a verdict word or an exit alone. Python 3.9."""
import os, re, sys, types
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
KEYS = ("tree", "p0", "seeds", "witness", "census", "plants", "exercise", "order", "b1", "stale", "scan")
REAL = {k: rd(".r-%s.out" % k) for k in KEYS}
REAL["readme"] = rd("README.md")
REAL["student"] = "\n".join(rd(n) for n in ("README.md", "exercise/QUESTION.txt", "exercise/SOLUTION.txt"))
REAL["edit"] = rd("after/tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerBuilder.java") + "\n" + rd("after/tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerFieldsTest.java")
REAL["question"] = rd("exercise/QUESTION.txt"); REAL["solution"] = rd("exercise/SOLUTION.txt")
B = os.environ.get("C11_BUILDERS", "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders")
_s = open(os.path.join(B, "dur11.py")).read(); _s = _s[:_s.index('if __name__ == "__main__":')] if 'if __name__ == "__main__":' in _s else _s
DUR = types.ModuleType("dur11"); DUR.__dict__["__file__"] = os.path.join(B, "dur11.py"); exec(_s, DUR.__dict__)
def has(rx, t): return re.search(rx, t, re.M) is not None
def cnt(rx, t): return len(re.findall(rx, t, re.M))
def grp(rx, t, i=1):
    m = re.search(rx, t, re.M); return m.group(i) if m else None
def sub(T, k, a, b, n=1):
    assert a in T[k], "plant anchor not found in %s: %s" % (k, a[:80])
    T = dict(T); T[k] = T[k].replace(a, b, n); return T
def subrx(T, k, rx, b):
    assert re.search(rx, T[k], re.M), "plant anchor not found in %s: %s" % (k, rx[:80])
    T = dict(T); T[k] = re.sub(rx, b, T[k], count=1, flags=re.M); return T
def add(T, k, line): T = dict(T); T[k] = T[k] + "\n" + line + "\n"; return T
def student(T, line):
    T = dict(T)
    for k in ("student", "readme"): T[k] = T[k] + "\n" + line + "\n"
    return T
LIST = {"CustomerFieldsTest#theFullListHoldsEveryField", "CustomerFieldsTest#namesOnly", "CustomerFieldsTest#namesAndMealTypes"}
RUN = r"^%s: maven exit (\d+) · classes (\d+) · tests (\d+) · F (\d+) · E (\d+) · seed (\S+)(?: \(fixed order\))? · classes run (\d+) · feed@(\d+) fields@(\d+): (the feed test before the fields test|the fields test before the feed test) · context cache: (\d+) contexts loaded · Downloading from (\d+)$"
def run(t, n):
    m = re.search(RUN % re.escape(n), t, re.M)
    if not m: return None
    reds = set(re.findall(r"^  \[" + re.escape(n) + r"\] RED (\S+) ", t, re.M))
    return dict(rc=int(m.group(1)), classes=int(m.group(2)), tests=int(m.group(3)), bad=int(m.group(4)) + int(m.group(5)), seed=m.group(6),
                fe=int(m.group(8)), fi=int(m.group(9)), rel=m.group(10), ctx=int(m.group(11)), dl=int(m.group(12)), reds=reds)
def three(t, p): return [run(t, "%s-%d" % (p, i)) for i in (1, 2, 3)]
def rel_ok(r): return (r["fe"] < r["fi"]) == (r["rel"] == "the feed test before the fields test")
# ---- the change
def c_tree(T):
    t = T["tree"]
    return (has(r"^pin c11-unit22/after: re-derived equal: yes$", t) and has(r"^  the same bytes as harness/edit/u22-edit-set\.diff: yes$", t)
            and has(r"^  files: 2 · every added line: \d+ · every removed line: \d+ · new files: 1$", t)
            and has(r"applied clean · the result = after/ byte for byte: yes · applied a second time: refused$", t) and has(r"^a unit 19, 20 or 21 folder named by this unit's files: 0$", t))
def c_pin(T):
    t = T["tree"]
    return (has(r"^pin c11-unit22/after: re-derived equal: yes$", t) and has(r"^pin plant 1 \(a file added to the live anchor\): pins not equal 0 → stays green$", t)
            and has(r"^pin plant 2 \(.*\): pins not equal [1-9]\d* → RED$", t))
def c_main(T): return has(r"^  main code files in the diff \(src/main or a pom\.xml\): 0 · the files: tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerBuilder\.java tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerFieldsTest\.java$", T["tree"])
def c_untouched(T):
    m = re.search(r"^  untouched .*$", T["tree"], re.M)
    if not m: return False
    pairs = re.findall(r" ([A-Za-z0-9_.]+) ([0-9a-f]{12}) = ([0-9a-f]{12})", m.group(0))
    return len(pairs) == 7 and all(a == b for _, a, b in pairs)
def c_scan_builder(T):   # S11.39: a builder reachable by TiffinBoxApp's scan
    t = T["tree"]
    return (has(r"^  CustomerBuilder\.java \(after/\): Spring stereotype / configuration annotation lines: 0 · package com\.tiffinbox\.web · test sources only: 0 under src/main · the dated Javadoc 'Course 11, unit 22 \(2026-12-15\)' 1$", t)
            and has(r"^  S11\.39 plant \(@Component put on the builder, a scratch copy\): Spring stereotype / configuration annotation lines: [1-9]\d* \(the check can fail\)$", t)
            and not re.search(r"^\s*@(org\.springframework\.stereotype\.)?(Component|Service|Repository|Configuration|TestConfiguration|Bean)\b", T["edit"], re.M))
def c_no_plant_in_d(T): return has(r"^harness files under after/ and \.\./c11-tiffinbox \(harness22/, 'ev22 PLANT', 'ev22 NEAR MISS'\): 0 folders · 0 files$", T["tree"]) and "ev22 PLANT" not in T["edit"] and "ev22 NEAR MISS" not in T["edit"]
def c_fields_shape(T):
    return has(r"^  CustomerFieldsTest\.java: annotation lines before its class, before -> after: @TiffinBoxSpringTest -> @TiffinBoxSpringTest · @Test methods 5 -> 5 · @Test in CustomerBuilder\.java 0 · the dated Javadoc 'Course 11, unit 22 \(2026-12-15\)' 1$", T["tree"]) and has(r"before -> after: [1-9]\d* -> 0 lines naming Meera", T["tree"])
def c_lesson34_code(T): return has(r"a refused sentence \(order no longer / does not matter, in any order, order-independent\) 0 · 'still shared' lines [1-9]\d* · 'still be stale' lines [1-9]", T["tree"])
# ---- P0 / census / J1
def c_p0(T):
    p = T["p0"]
    return all(has(r"^p0-%s: maven exit 0 · classes 55 · tests 197 · F 0 · E 0 · census 'context cache: 16 contexts loaded' · Downloading from 0 · Surefire reports for CustomerBuilder 0$" % s, p) and has(r"^p0-%s: BUILD SUCCESS$" % s, p) for s in ("before", "after"))
def c_census(T): return has(r"^CENSUS contexts before 16 -> after 16 \(\+0\): ", T["p0"]) and "`CENSUS contexts before 16 -> after 16 (+0)`" in T["readme"]
def c_newctx(T):   # a new context anywhere in this unit's runs of the shipped trees (seeds, witness)
    rs = [run(T["seeds"], n) for n in ("red-b-1", "red-a-1", "green-b-1", "green-a-1")] + [run(T["witness"], n) for n in ("wit-b", "wit-a", "wit-s1", "wit-s2")]
    return all(r is not None and r["ctx"] == 16 for r in rs)
def c_jar(T):
    p = T["p0"]
    return has(r"^JAR md5 distinct values over the six builds \(p0 \+ J1, before and after\): 1 of 6 builds$", p) and cnt(r"^J1 (before|after) build [23]: maven exit 0 · Downloading from 0 · jar md5 [0-9a-f]{32}$", p) == 4
# ---- the seeds (re-run by the receipt)
def c_seeds(T):   # rulings 9-10: the record's red seed and green seed, once each on before/ and on after/
    t = T["seeds"]; rb, ra, gb, ga = (run(t, n) for n in ("red-b-1", "red-a-1", "green-b-1", "green-a-1"))
    if None in (rb, ra, gb, ga): return False
    s = grp(r"^SEEDS read off harness/order-record\.txt .*the first before/ run marked RED -> seed (\d+) ", t); g = grp(r"the first before/ run marked green -> seed (\d+)$", t)
    return (rb["bad"] == 3 and rb["reds"] == LIST and rb["seed"] == s and rb["tests"] == 197 and rb["rel"] == "the feed test before the fields test"
            and ra["bad"] == 0 and ra["tests"] == 197 and ra["seed"] == s and (ra["fe"], ra["fi"]) == (rb["fe"], rb["fi"])
            and cnt(r'^  \[red-b-1\] ASSERT CustomerFieldsTest#namesOnly: actual starts \[\{"name":"Kavya"\},\{"name":"Meera"\}… · expected to start with \[\{"name":"Meera"\},\{"name":"Priya"\},\{"name":"Ravi"\},\{"name":"Sunil"\} · at CustomerFieldsTest\.seedFirst\(CustomerFieldsTest\.java:53\) <- CustomerFieldsTest\.namesOnly\(CustomerFieldsTest\.java:76\)$', t) == 1
            and g is not None and gb["seed"] == g and ga["seed"] == g)
def c_green_control(T):   # ruling 5 / 9: the record's GREEN seed, green on before/ and on after/
    gb, ga = run(T["seeds"], "green-b-1"), run(T["seeds"], "green-a-1")
    return gb is not None and ga is not None and gb["bad"] == 0 and ga["bad"] == 0 and gb["tests"] == ga["tests"] == 197 and (gb["fe"], gb["fi"]) == (ga["fe"], ga["fi"])
def c_b1(T):   # ruling 11: S11.5's batch for this change, recorded, hashed, read here
    b = T["b1"]
    return (has(r"^record harness/b1full-record\.txt md5 [0-9a-f]{32} · runs listed 30$", b) and has(r"^B1FULL tally: green 30 / red 0 of 30 · classes 22$", b)
            and has(r"^runs green with 22 classes, the fields test's 5 tests and 1 context: 30$", b) and has(r"^EXPECT b1full: 30 runs of 22 classes \[[A-Za-z0-9,]*CustomerFieldsTest[A-Za-z0-9,]*\]", b))
def c_recorded_said(T):   # ruling 9: the README says in one sentence which parts are recorded and which re-run; ruling 10: where the seeds come from
    r = T["readme"]
    return ("Recorded once and only re-read here: the order batch, the plants and near misses, and B1; re-run by every receipt: P0 on both sides, the jar, the census, the witness, and the record's red and green seeds on before/ and after/." in r
            and "the receipt reads its red and green seeds off the hashed order record (it does not shuffle until one is red)" in r)
def c_ranfirst(T):   # lesson 32: "before" derived from the run's own positions, on every run line of every capture and of the record
    rs = [run(T[k], n) for k in ("seeds", "witness", "plants") for n in re.findall(r"^([a-z0-9]+(?:-[a-z0-9]+)*): maven exit", T[k], re.M)]
    rec = re.findall(r"^o[ab]-\d+ seed \d+ · classes run \d+ · feed@(\d+) fields@(\d+) (feed-before-fields|fields-before-feed) ", T["order"], re.M)
    return (len(rs) > 0 and all(r is not None and rel_ok(r) for r in rs) and len(rec) > 0
            and all((int(a) < int(b)) == (l == "feed-before-fields") for a, b, l in rec))
# ---- the order record (recorded once, re-read here)
def recruns(T):
    return re.findall(r"^(o[ab])-(\d+) seed (\d+) · classes run (\d+) · feed@(\d+) fields@(\d+) (feed-before-fields|fields-before-feed) (RED|green) · tests (\d+) · red (\d+)(?: · reds (.*))?$", T["order"], re.M)
def c_order_seeds(T):   # a random batch whose seeds are not printed
    rr = recruns(T); lines = cnt(r"^o[ab]-\d+ ", T["order"])
    return len(rr) > 0 and len(rr) == lines and all(len(x[2]) >= 10 for x in rr) and len({x[2] for x in rr}) == len(rr)
def c_order_tally(T):
    t = T["order"]; rr = recruns(T)
    b = [x for x in rr if x[0] == "ob"]; a = [x for x in rr if x[0] == "oa"]
    rb = sum(1 for x in b if x[7] == "RED"); ra = sum(1 for x in a if x[7] == "RED")
    okreds = all(set(x[10].split()) == LIST for x in rr if x[7] == "RED") and all(x[7] == ("RED" if int(x[9]) else "green") for x in rr) and all(x[8] == "197" for x in rr)
    tb = grp(r"^TALLY before/ complete runs (\d+) · red (\d+) ·", t, 2); ta = grp(r"^TALLY after/ complete runs (\d+) · red (\d+) ·", t, 2)
    nb = grp(r"^TALLY before/ complete runs (\d+) ·", t); na = grp(r"^TALLY after/ complete runs (\d+) ·", t)
    return (okreds and tb == str(rb) and ta == str(ra) and nb == str(len(b)) and na == str(len(a))
            and has(r"^re-derived here from the run lines: before red %d of %d · after red %d of %d · " % (rb, len(b), ra, len(a)), t)
            and has(r"^RUNS the record's runs per side: before %d, after %d " % (len(b), len(a)), t))
def c_order_twobytwo(T):
    rr = recruns(T); ok = True
    for side, k in (("before/", "ob"), ("after/", "oa")):
        xs = [x for x in rr if x[0] == k]; c = lambda f, r: sum(1 for x in xs if x[6] == f and x[7] == r)
        ok = ok and has(r"^TWO-BY-TWO %s feed-before-fields & red %d · feed-before-fields & green %d · fields-before-feed & red %d · fields-before-feed & green %d$" % (
            re.escape(side), c("feed-before-fields", "RED"), c("feed-before-fields", "green"), c("fields-before-feed", "RED"), c("fields-before-feed", "green")), T["order"])
    return ok and sum(1 for x in rr if x[0] == "ob" and x[6] == "fields-before-feed" and x[7] == "RED") == 0
def c_bound_fisher(T):   # ruling 3: the bound for 0 of N by its filed command, Fisher's p by its filed command
    t = T["order"]; rr = recruns(T); na = sum(1 for x in rr if x[0] == "oa"); ra = sum(1 for x in rr if x[0] == "oa" and x[7] == "RED")
    if ra: return False
    v = grp(r"^BOUND after/ 0 red of %d: one-sided 95 %% upper bound ([0-9.]+) \(command: python3 -c 'N=%d; print\(round\(1-0\.05\*\*\(1/N\),4\)\)'\)$" % (na, na), t)
    return v is not None and abs(float(v) - round(1 - 0.05 ** (1 / na), 4)) < 1e-9 and has(r"^FISHER before red \d+ of \d+ · after red 0 of %d · two-sided p [0-9.e-]+ · one-sided \(before > after\) p [0-9.e-]+ \(command: python3 -I harness/fisher\.py \d+ \d+ 0 %d\)$" % (na, na), t)
def c_order_hashed(T):
    t = T["order"]
    return (has(r"^record harness/order-record\.txt md5 [0-9a-f]{32} · pre-registration harness/order-prereg\.txt md5 [0-9a-f]{32} · filed [0-9a-f]{32} filed 2026-12-15 \d\d:\d\d:\d\d CET$", t)
            and grp(r"^addendum harness/order-prereg-addendum\.txt md5 ([0-9a-f]{32}) · filed", t) == grp(r"^addendum .* · filed ([0-9a-f]{32}) filed 2026-12-15 \d\d:\d\d:\d\d CET$", t) is not None and grp(r"^addendum harness/order-prereg-addendum\.txt md5 ([0-9a-f]{32}) · filed", t) is not None
            and grp(r"pre-registration harness/order-prereg\.txt md5 ([0-9a-f]{32})", t) == grp(r"· filed ([0-9a-f]{32}) filed", t))
def c_dnr(T):   # lesson 29 / ruling 7: the hashed "what the batch runs / does not run" part, in the record and in the README
    ls = re.findall(r"^DOES-NOT-RUN (.*)$", T["order"], re.M)
    return (len(ls) >= 6 and has(r"^the record's 'does not run' part: md5 [0-9a-f]{32}$", T["order"]) and all(("- " + l) in T["readme"] for l in ls)
            and any("module tiffinbox-web" in l for l in ls) and any("JUnit's method order" in l for l in ls) and any("E-S4-1" in l for l in ls) and any("container" in l for l in ls))
def c_readme_counts(T):   # a typed count where a derived one is claimed: the README's counts = the captures' derived ones
    t = T["order"]; m = re.search(r"^re-derived here from the run lines: before red (\d+) of (\d+) · after red (\d+) of (\d+) ", t, re.M)
    if not m: return False
    ok = ("before red in %s of %s complete runs, after red in %s of %s." % m.groups()) in T["readme"]
    for n in ("wit-b", "wit-a"):
        wl = grp(r"^  \[%s\] (writer classes .*)$" % n, T["witness"]); ok = ok and wl is not None and ("`" + wl + "`") in T["readme"]
    if m.group(2) != "30" or m.group(4) != "30":   # ruling 3: no claim uses 30 unless the record reached it
        ok = ok and not re.search(r"\bof (30|thirty)\b", T["readme"])
    return ok
def c_writers(T):   # ruling 2: the writer count is the witness's, on before/ and on after/; the fixed test's own rows not counted
    w = T["witness"]; b = grp(r"^  \[wit-b\] writer classes \(net customer rows up on the shared H2 after the class\) (\d+): ", w); a = grp(r"^  \[wit-a\] writer classes \(net customer rows up on the shared H2 after the class\) (\d+): ", w)
    return (b is not None and a is not None and has(r"^  \[wit-a\] AT CustomerFieldsTest: .* rows named zf<hex>- left behind 0$", w)
            and "CustomerFieldsTest+" not in (grp(r"^  \[wit-a\] (writer classes .*)$", w) or "x") and has(r"^  \[wit-b\] classes witnessed \d+ · contexts 16 · on jdbc:h2:mem:tiffinbox \d+ ", w))
def c_ruling6(T):
    r6 = grp(r"^RULING6 (.*)$", T["witness"]) or ""
    ok = all(("%s explained by the witness" % n) in r6 or ("%s not explained by the witness" % n) in r6 for n in ("wit-s1", "wit-s2"))
    for n in ("wit-s1", "wit-s2"):
        r = run(T["witness"], n)
        if r is None: return False
        if ("%s explained by the witness" % n) in r6:
            ok = ok and r["bad"] == 0 and r["rel"] == "the feed test before the fields test" and has(r"^  \[%s\] AT CustomerFieldsTest: table rows \d+ .*Kavya rows [1-9]\d* · its context's cached list: \d+ names, Kavya in it: no" % n, T["witness"])
    return ok and ("Those two: " + r6) in T["readme"]
def c_ruling6_words(T):   # the allowed sentence is the full condition; "always" / "every time the feed test runs first" refused
    s = T["student"]
    return ("red when the feed test has committed its customer AND the fields test's context reads the list after that commit" in s
            and not re.search(r"\balways\b[^.]*\bred\b|\bred\b[^.]*\balways\b|every time the feed test (runs|ran|goes) (first|before)", s, re.I))
# ---- plants and near misses (recorded)
def c_plants_s1154(T):
    p = T["plants"]; ok = has(r"^record harness/plants-record\.txt md5 [0-9a-f]{32} · run lines 27$", p)
    for k, nred, ids in (("anil", 3, LIST), ("zara", 1, {"UsersTableTest#everySeededCustomerHasARowAndOnlyRaviALogin"})):
        for i in (1, 2, 3):
            r = run(p, "%s-%d" % (k, i))
            ok = ok and r is not None and r["bad"] == nred and r["reds"] == ids and has(r"^  \[%s-%d\] S11\.54 red %d · green %d · the plant's row sorts (first|last)$" % (k, i, nred, r["tests"] - nred), p)
    return ok and has(r"^\| a fifth seed row that sorts first \(V2\) \| red 3 · green 194 \|", T["readme"]) and has(r"^\| a fifth seed row that sorts last \+ her login \(V2 \+ V8\) \| red 1 · green 196 \| `UsersTableTest#everySeededCustomerHasARowAndOnlyRaviALogin` \|$", T["readme"])
def c_x3(T):   # ruling 5: every plant / near miss three equal runs
    p = T["plants"]; ok = True
    for k in ("anil", "zara", "dirties", "order", "orderconf", "rerun", "filter", "filterplant", "fixbplant"):
        rs = three(p, k)
        ok = ok and None not in rs and len({(r["bad"], tuple(sorted(r["reds"])), r["ctx"], r["fe"], r["fi"], r["seed"]) for r in rs}) == 1
    return ok
def c_exercise(T):
    e = T["exercise"]
    want = {"broken": "BROKEN as shipped (the exercise's start)", "solution": "SOLVED",
            "near-miss-dirties-context": "NOT SOLVED: still red, and +1 context (closing a context does not empty the shared database)",
            "near-miss-order": "NOT SOLVED: a bare @Order moved nothing and stayed red; with the class orderer the fields test runs first and goes green - the order is pinned, the dependence stays",
            "near-miss-rerun": "NOT SOLVED: red on every try - a rerun repeats the same state"}
    return all(has(r"^%s \[result\] .* -> %s$" % (re.escape(a), re.escape(v)), e) and ("| %s | %s |" % (a, v)) in T["readme"] for a, v in want.items())
def c_exboth(T):   # each verdict true to BOTH of its lines (re-derived here from the result and the other line)
    e = T["exercise"]
    d = re.search(r"^near-miss-dirties-context \[result\] .*: RED x3 \(197 tests, 3 red: .*\) · \[its line\] contexts (\d+) \(the shipped suite (\d+)\) -> NOT SOLVED", e, re.M)
    o = re.search(r"^near-miss-order \[result\] .*: RED x3 .*; with Jupiter's class orderer switched on: GREEN x3 .* · \[its line\] class positions bare feed@(\d+) fields@(\d+) · with the orderer feed@\d+ fields@1 \(the shipped run: feed@(\d+) fields@(\d+), the same seed \d+\) -> NOT SOLVED", e, re.M)
    s = re.search(r"^solution \[result\] .*: GREEN (?:x3|once) \(197 tests, 0 red: none\) · \[its line\] the same class order \(feed@(\d+) fields@(\d+) = before's feed@(\d+) fields@(\d+)\) · contexts (\d+) \(before (\d+)\) -> SOLVED$", e, re.M)
    r = re.search(r"^near-miss-rerun \[result\] .*: RED x3 .* · \[its line\] 'Run 1:' / 'Run 2:' / 'Run 3:' lines naming the fields test: (\d+) / (\d+) / (\d+) · .* -> NOT SOLVED", e, re.M)
    return bool(d and o and s and r and int(d.group(1)) > int(d.group(2)) and o.group(1, 2) == o.group(3, 4) and s.group(1, 2) == s.group(3, 4) and s.group(5) == s.group(6)
                and int(r.group(1)) == int(r.group(2)) == int(r.group(3)) == 3)
def c_filter(T):   # ruling 1: the filter near miss rests on BOTH lines (green under the red seed; red under the plant, fix B green beside it) - or it is not judged
    e = T["exercise"]
    m = re.search(r"^near-miss-filter \[result\] filter the list to the seed's four names, the probe's red seed: (GREEN|RED) x3 .* · \[its line\] under the vegpriya seed plant: the filter answer (RED|GREEN) x3 \(\d+ tests, \d+ red: ([^)]*)\) · fix B under the same plant: the fields test's tests red (\d+) .* -> (.*)$", e, re.M)
    if not m: return False
    sep = m.group(1) == "GREEN" and m.group(2) == "RED" and bool(set(m.group(3).split()) & LIST) and m.group(4) == "0"
    v = "NOT SOLVED - green today, still reads the seed's rows" if sep else "NOT JUDGED (the plant does not separate the two)"
    return m.group(5) == v and ("| near-miss-filter | %s |" % v) in T["readme"] and (sep or "near-miss-filter" not in T["solution"].split("Refused by name")[-1])
def c_question(T):
    q = grp(r"^QUESTION: (.*)$", T["question"]); s = grp(r"^SOLUTION: (.*)$", T["solution"])
    return (q is not None and s is not None and len(q.split()) <= 25 and len(s.split()) <= 25 and has(r"^EXERCISE — \"%s\" \(%d words by wc -w\)$" % (re.escape(q), len(q.split())), T["exercise"])
            and has(r"^dur11 over QUESTION / SOLUTION: 0$", T["exercise"]) and "the shared database stays" in s)
# ---- wording (student-facing lines)
def c_lesson34(T):
    s = T["student"]
    return ("The shared database stays, and every context still keeps a cached customer list" in T["readme"] and "It removes this test's dependence on rows other test classes commit." in T["readme"]
            and not re.search(r"order (no longer|does not|doesn.t) matters?|in any order|order-independent|however the classes|whatever the order", s, re.I))
def c_seed_number(T): return not re.search(r"(?<![0-9a-f])\d{13,}(?![0-9a-f])", T["student"])
def c_names(T):   # lesson 30: no camel-case class name outside code spans in README prose
    prose = re.sub(r"`[^`]*`", "", T["student"])
    return not re.search(r"\b(CustomerFieldsTest|FeedTest|CustomerBuilder|UsersTableTest|TiffinBoxApp|CustomerRepository)\b", prose)
def c_duration(T):
    return (not any(DUR.DUR.search(l) for l in T["student"].splitlines()) and has(r"^dur11 \(testing-spring-apps/_builders/dur11\.py, read-only\) over the edit set: comment lines with a duration word 0 · code lines \(identifiers included\) 0$", T["tree"]))
def c_default_order(T): return not re.search(r"default order is green|green in the default order", T["student"], re.I)
def c_offline(T):
    allx = "\n".join(T[k] for k in ("p0", "seeds", "witness", "plants", "b1"))
    ds = re.findall(r"Downloading from (\d+)", allx); return len(ds) >= 38 and all(d == "0" for d in ds)
def c_shape(T): return not any("SHAPE-FAIL" in T[k] for k in KEYS)
def c_census_ann(T): return has(r"^'class CustomerBuilder': before files 0 · after files 1$", T["census"]) and has(r"^'seedFirst': before files 1 · after files 0$", T["census"]) and has(r"^a surefire runOrder in any anchor pom\.xml \(before / after\): 0 / 0$", T["census"])
def c_stale(T):
    s = T["stale"]
    return (has(r"^build-and-test/scripts-and-decks/18-test-architecture\.md:433 md5 [0-9a-f]{12} · > \"A retry hides a flake\. A seed reproduces it\. Only the state makes it stop\.\"$", s)
            and has(r"^build-and-test/scripts-and-decks/18-test-architecture\.md:426 md5 [0-9a-f]{12} · > \"The fix\. No static, and a fresh list before every test\. Order cannot matter when nothing is left behind\.\"$", s)
            and has(r"^'order does not matter': files 0$", s))
def c_scan(T):
    s = T["scan"]
    return (has(r"^files scanned: \d+ · CLEAN ", s) and cnt(r"^plant(10|[1-9]) -> exit 1 · ", s) == 10 and has(r"^plant0 -> exit 0 · files scanned: 1 · CLEAN", s)
            and cnt(r"^secrets gate v[34] \(\d+ patterns\): \d+ files · lines hit 0 · CLEAN$", s) == 2 and has(r"^  secrets22 exit 0$", s))
CHECKS = [
    ("tree", c_tree, lambda T: sub(T, "tree", "applied a second time: refused", "applied a second time: applied")),
    ("pin-own-frozen-tree", c_pin, lambda T: sub(T, "tree", "re-derived equal: yes", "re-derived equal: no")),
    ("main-or-pom-moved", c_main, lambda T: subrx(T, "tree", r"main code files in the diff \(src/main or a pom\.xml\): 0", "main code files in the diff (src/main or a pom.xml): 1")),
    ("untouched", c_untouched, lambda T: subrx(T, "tree", r"(FeedTest\.java [0-9a-f]{12} = )[0-9a-f]{12}", r"\g<1>000000000000")),
    ("builder-not-scanned-S11.39", c_scan_builder, lambda T: dict(T, edit=T["edit"].replace("final class CustomerBuilder {", "@Component\nfinal class CustomerBuilder {"))),
    ("plant-left-in-D", c_no_plant_in_d, lambda T: sub(T, "tree", "0 folders · 0 files", "0 folders · 1 files")),
    ("fields-test-shape", c_fields_shape, lambda T: sub(T, "tree", "@Test methods 5 -> 5", "@Test methods 5 -> 4")),
    ("lesson34-in-code", c_lesson34_code, lambda T: subrx(T, "tree", r"order-independent\) 0 ·", "order-independent) 1 ·")),
    ("p0", c_p0, lambda T: sub(T, "p0", "p0-after: maven exit 0 · classes 55 · tests 197 · F 0", "p0-after: maven exit 0 · classes 55 · tests 196 · F 0")),
    ("census-16-16", c_census, lambda T: sub(T, "p0", "CENSUS contexts before 16 -> after 16 (+0)", "CENSUS contexts before 16 -> after 17 (+1)")),
    ("new-context-in-a-run", c_newctx, lambda T: subrx(T, "seeds", r"^(red-a-1: .*)context cache: 16 contexts loaded", r"\1context cache: 17 contexts loaded")),
    ("jar-md5", c_jar, lambda T: sub(T, "p0", "1 of 6 builds", "2 of 6 builds")),
    ("seeds-red-before-green-after", c_seeds, lambda T: subrx(T, "seeds", r"^(red-a-1: maven exit 0 · classes 55 · tests 197 · )F 0", r"\1F 3")),
    ("seeds-assert-line", c_seeds, lambda T: subrx(T, "seeds", r'^(  \[red-b-1\] ASSERT CustomerFieldsTest#namesOnly: actual starts \[\{"name":")Kavya', r"\1Meera")),
    ("green-control", c_green_control, lambda T: subrx(T, "seeds", r"^(green-a-1: maven exit 0 · classes 55 · tests 197 · )F 0", r"\1F 3")),
    ("b1-ruling11", c_b1, lambda T: sub(T, "b1", "B1FULL tally: green 30 / red 0 of 30", "B1FULL tally: green 29 / red 1 of 30")),
    ("recorded-vs-rerun-ruling9-10", c_recorded_said, lambda T: sub(T, "readme", "(it does not shuffle until one is red)", "")),
    ("ran-first-derived", c_ranfirst, lambda T: subrx(T, "order", r"^(ob-\d+ seed \d+ · classes run \d+ · feed@)(\d+)( fields@)(\d+)( )(feed-before-fields|fields-before-feed)", lambda m: m.group(1) + m.group(2) + m.group(3) + m.group(4) + m.group(5) + ("fields-before-feed" if m.group(6) == "feed-before-fields" else "feed-before-fields"))),
    ("ran-first-derived-seeds", c_ranfirst, lambda T: subrx(T, "seeds", r"^(red-b-1: .*): the feed test before the fields test ·", r"\1: the fields test before the feed test ·")),
    ("batch-seeds-printed", c_order_seeds, lambda T: subrx(T, "order", r"^(oa-\d+ )seed \d+", r"\1seed none")),
    ("order-tally", c_order_tally, lambda T: subrx(T, "order", r"^(ob-\d+ seed \d+ · classes run \d+ · feed@\d+ fields@\d+ \S+ )green · tests 197 · red 0$", r"\1RED · tests 197 · red 3 · reds CustomerFieldsTest#namesOnly")),
    ("order-two-by-two", c_order_twobytwo, lambda T: subrx(T, "order", r"^(TWO-BY-TWO before/ feed-before-fields & red )(\d+)", lambda m: m.group(1) + str(int(m.group(2)) + 1))),
    ("bound-and-fisher", c_bound_fisher, lambda T: subrx(T, "order", r"one-sided 95 % upper bound ([0-9.]+)", "one-sided 95 % upper bound 0.05")),
    ("order-record-hashed", c_order_hashed, lambda T: subrx(T, "order", r"(pre-registration harness/order-prereg\.txt md5 )[0-9a-f]{32}", r"\g<1>not-an-md5")),
    ("does-not-run-lesson29", c_dnr, lambda T: dict(T, readme=re.sub(r"^- [^\n]*JUnit's method order[^\n]*\n", "", T["readme"], count=1, flags=re.M))),
    ("typed-count-not-derived", c_readme_counts, lambda T: subrx(T, "readme", r"before red in (\d+) of", lambda m: "before red in %d of" % (int(m.group(1)) + 2))),
    ("writers-by-witness-ruling2", c_writers, lambda T: subrx(T, "witness", r"^(  \[wit-a\] AT CustomerFieldsTest: .* rows named zf<hex>- left behind )0$", r"\g<1>2")),
    ("writer-count-typed", c_readme_counts, lambda T: dict(T, readme=re.sub(r"(`writer classes \(net customer rows up on the shared H2 after the class\) )(\d+)", lambda m: m.group(1) + str(int(m.group(2)) + 1), T["readme"]))),
    ("ruling6-explained", c_ruling6, lambda T: subrx(T, "witness", r"^(  \[wit-s1\] AT CustomerFieldsTest: .*Kavya in it: )no", r"\1yes")),
    ("ruling6-refused-always", c_ruling6_words, lambda T: student(T, "Shuffled, the fields test is always red once the feed test is in front.")),
    ("ruling6-refused-every-time", c_ruling6_words, lambda T: student(T, "It goes red every time the feed test runs first.")),
    ("plants-S11.54", c_plants_s1154, lambda T: subrx(T, "plants", r"^(  \[zara-2\] S11\.54 red 1) · green 196", r"\1")),
    ("plants-x3-ruling5", c_x3, lambda T: subrx(T, "plants", r"^(order-3: maven exit 0 · classes 55 · tests 197 · F )3", r"\g<1>0")),
    ("exercise-verdicts", c_exercise, lambda T: subrx(T, "exercise", r"^(near-miss-order \[result\] .* -> ).*$", r"\1SOLVED")),
    ("exercise-both-lines", c_exboth, lambda T: subrx(T, "exercise", r"^(near-miss-dirties-context \[result\] .* · \[its line\] contexts )(\d+)", r"\g<1>16")),
    ("filter-ruling1", c_filter, lambda T: subrx(T, "exercise", r"(fix B under the same plant: the fields test's tests red )0", r"\g<1>3")),
    ("question-solution", c_question, lambda T: dict(T, question=T["question"].replace("QUESTION: ", "QUESTION: Please read this one first, because ", 1))),
    ("lesson34-refused-sentence", c_lesson34, lambda T: student(T, "Now the order no longer matters for this suite.")),
    ("seed-number-in-student-line", c_seed_number, lambda T: student(T, "Try seed 8093924464438083 yourself.")),
    ("spoken-names-lesson30", c_names, lambda T: student(T, "Then CustomerFieldsTest goes red.")),
    ("duration-word", c_duration, lambda T: student(T, "The shuffled run took 40 seconds.")),
    ("default-order-bare", c_default_order, lambda T: student(T, "The default order is green.")),
    ("offline", c_offline, lambda T: subrx(T, "seeds", r"Downloading from 0$", "Downloading from 4")),
    ("masks-held", c_shape, lambda T: add(T, "plants", "SHAPE-FAIL line 4: a value left unmasked")),
    ("census", c_census_ann, lambda T: sub(T, "census", "'seedFirst': before files 1 · after files 0", "'seedFirst': before files 1 · after files 1")),
    ("stale-readers", c_stale, lambda T: sub(T, "stale", "Only the state makes it stop.", "Only a retry makes it stop.")),
    ("scan-secrets", c_scan, lambda T: subrx(T, "scan", r"^files scanned: (\d+) · CLEAN .*$", r"files scanned: \1 · HITS")),
]
bad = 0
for name, fn, plant in CHECKS:
    try: real = fn(REAL)
    except Exception as e: real = False; print("  (%s: %s %s)" % (name, type(e).__name__, e))
    try: pl = fn(plant(REAL))
    except AssertionError as e: pl = None; print("  (%s: %s)" % (name, e))
    except Exception: pl = False
    ok = real is True and pl is False
    bad += not ok
    print("%s %s: real %s · plant %s" % ("PASS" if ok else "FAIL", name, "green" if real else "RED", "red" if pl is False else ("NOT PLANTED" if pl is None else "GREEN (cannot fail)")))
print("chk22: %d/%d checks green on the real text and red on their own plant" % (len(CHECKS) - bad, len(CHECKS)))
sys.exit(1 if bad else 0)
