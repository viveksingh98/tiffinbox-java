"""check22.py ANSWER UNITDIR — see check.sh. Answers: broken · solution · near-miss-dirties-context · near-miss-order · near-miss-rerun ·
near-miss-filter. A run line is 'NAME: maven exit X · classes C · tests T · F f · E e · seed S · classes run N · feed@a fields@b: … · context
cache: K contexts loaded · Downloading from D', followed by its '[NAME] RED …' / '[NAME] ASSERT …' / '[NAME] RERUN …' lines."""
import os, re, sys
a, u = sys.argv[1], sys.argv[2]
T = "\n".join(open(os.path.join(u, f), encoding="utf-8").read() for f in (".r-seeds.out", ".r-plants.out") if os.path.exists(os.path.join(u, f)))
LIST = {"CustomerFieldsTest#theFullListHoldsEveryField", "CustomerFieldsTest#namesOnly", "CustomerFieldsTest#namesAndMealTypes"}
def run(n):
    m = re.search(rf"^{re.escape(n)}: maven exit (\d+) · classes (\d+) · tests (\d+) · F (\d+) · E (\d+) · seed (\S+).* feed@(\S+) fields@(\S+): [^·]+· context cache: (\d+) contexts loaded · Downloading from (\d+)$", T, re.M)
    if not m: return None
    reds = set(re.findall(rf"^  \[{re.escape(n)}\] RED (\S+) ", T, re.M))
    asr = re.findall(rf"^  \[{re.escape(n)}\] ASSERT (.*)$", T, re.M); rr = re.findall(rf"^  \[{re.escape(n)}\] RERUN (.*)$", T, re.M)
    return dict(tests=int(m[3]), bad=int(m[4]) + int(m[5]), seed=m[6], pos=(m[7], m[8]), ctx=int(m[9]), reds=reds, asr=asr[0] if asr else "", rerun=rr[0] if rr else "")
def three(p):
    rs = [run(f"{p}-{i}") for i in (1, 2, 3)]
    if any(r is None for r in rs): return None
    key = lambda r: (r["tests"], r["bad"], r["seed"], r["pos"], r["ctx"], tuple(sorted(r["reds"])), r["rerun"])
    return rs[0] if all(key(r) == key(rs[0]) for r in rs) else "UNEQUAL"
def res(r, k="x3"): return f"{'RED' if r['bad'] else 'GREEN'} {k} ({r['tests']} tests, {r['bad']} red: {' '.join(sorted(r['reds'])) or 'none'})"
def one(p): return run(f"{p}-1")
def out(line1, line2, verdict): print(f"{a} [result] {line1} · [its line] {line2} -> {verdict}")
b, s = one("red-b"), one("red-a")   # ruling 9: the receipt re-runs each seed once; the runs of record give the repeats
if a == "broken":
    if not isinstance(b, dict): out("NOT JUDGED", "no run line", "NOT JUDGED"); sys.exit()
    out(f"the shipped test under the record's red seed: {res(b, 'once')}", f"feed@{b['pos'][0]} fields@{b['pos'][1]} · {b['asr'] or 'no ASSERT line'}",
        "BROKEN as shipped (the exercise's start)" if b["bad"] and b["reds"] == LIST and "Kavya" in b["asr"] else "NOT the broken state")
elif a == "solution":
    if not (isinstance(s, dict) and isinstance(b, dict)): out("NOT JUDGED", "no run line", "NOT JUDGED"); sys.exit()
    ok = s["bad"] == 0 and s["tests"] == b["tests"] and s["pos"] == b["pos"] and s["ctx"] == b["ctx"]
    out(f"fix B (after/) under the same seed: {res(s, 'once')}", f"the same class order (feed@{s['pos'][0]} fields@{s['pos'][1]} = before's feed@{b['pos'][0]} fields@{b['pos'][1]}) · contexts {s['ctx']} (before {b['ctx']})",
        "SOLVED" if ok else "NOT SOLVED")
elif a == "near-miss-dirties-context":
    d = three("dirties")
    if not isinstance(d, dict) or not isinstance(b, dict): out("NOT JUDGED", "fewer than three equal runs", "NOT JUDGED"); sys.exit()
    out(f"@DirtiesContext on the feed test, the probe's red seed: {res(d)}", f"contexts {d['ctx']} (the shipped suite {b['ctx']})",
        f"NOT SOLVED: still red, and +{d['ctx'] - b['ctx']} context (closing a context does not empty the shared database)" if d["bad"] and d["reds"] & LIST and d["ctx"] > b["ctx"] else ("NOT SOLVED: still red" if d["bad"] else "GREEN - re-judge"))
elif a == "near-miss-order":
    d, c, sh = three("order"), three("orderconf"), three("rerun")   # baseline: the SHIPPED tree under the same seed (the rerun runs: only a Surefire flag added)
    if not all(isinstance(x, dict) for x in (d, c, sh)): out("NOT JUDGED", "fewer than three equal runs", "NOT JUDGED"); sys.exit()
    moved = c["bad"] == 0 and c["pos"][1] != sh["pos"][1] and c["seed"] == sh["seed"]
    out(f"JUnit @Order(1) on the fields test class, the probe's red seed: {res(d)}; with Jupiter's class orderer switched on: {res(c)}",
        f"class positions bare feed@{d['pos'][0]} fields@{d['pos'][1]} · with the orderer feed@{c['pos'][0]} fields@{c['pos'][1]} (the shipped run: feed@{sh['pos'][0]} fields@{sh['pos'][1]}, the same seed {sh['seed']})",
        "NOT SOLVED: a bare @Order moved nothing and stayed red; with the class orderer the fields test runs first and goes green - the order is pinned, the dependence stays"
        if d["bad"] and d["pos"] == sh["pos"] and d["seed"] == sh["seed"] and moved else ("NOT SOLVED: still red" if d["bad"] else "GREEN - re-judge"))
elif a == "near-miss-rerun":
    d = three("rerun")
    if not isinstance(d, dict): out("NOT JUDGED", "fewer than three equal runs", "NOT JUDGED"); sys.exit()
    out(f"-Dsurefire.rerunFailingTestsCount=2, the probe's red seed: {res(d)}", f"{d['rerun'] or 'no RERUN line'}",
        "NOT SOLVED: red on every try - a rerun repeats the same state" if d["bad"] and d["reds"] & LIST and d["rerun"] else ("NOT SOLVED: still red" if d["bad"] else "GREEN - re-judge"))
elif a == "near-miss-filter":
    f, fp, xb = three("filter"), three("filterplant"), three("fixbplant")
    if not all(isinstance(x, dict) for x in (f, fp, xb)): out("NOT JUDGED", "fewer than three equal runs of filter / filterplant / fixbplant", "NOT JUDGED"); sys.exit()
    sep = f["bad"] == 0 and (fp["reds"] & LIST) and not (xb["reds"] & LIST)
    out(f"filter the list to the seed's four names, the probe's red seed: {res(f)}",
        f"under the vegpriya seed plant: the filter answer {res(fp)} · fix B under the same plant: the fields test's tests red {len(xb['reds'] & LIST)} ({res(xb)})",
        "NOT SOLVED - green today, still reads the seed's rows" if sep else "NOT JUDGED (the plant does not separate the two)")
else:
    print(f"{a}: unknown answer"); sys.exit(2)
