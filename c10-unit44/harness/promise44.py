#!/usr/bin/env python3
"""promise44.py — Course 10 unit 44's opening CHECK: Course 9 unit 26's close (script 26, the quoted line) against this course's registry.
The quote's words are read (lesson count, section count, the first lesson's title) and compared with java10_series.py read by ast (never
imported). PLANT: the same comparison on a scratch copy of the registry with ONE title removed -> FAIL. usage: promise44.py [PLANT]"""
import ast, os, re, sys, tempfile
T = os.path.expanduser("~/Desktop/PromptVidya-Automation/java10_series.py")
S = "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/rest-apis-done-right/scripts-and-decks/26-whats-next-who-is-allowed-to-call-it.md"
W = {"one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50}
def words(x): return sum(W[p] for p in x.split("-"))
def reg(src):
    v = {}
    for n in ast.parse(src).body:
        if isinstance(n, ast.Assign) and len(n.targets) == 1 and isinstance(n.targets[0], ast.Name) and n.targets[0].id in ("TITLES", "SECTIONS"):
            v[n.targets[0].id] = ast.literal_eval(n.value)
    return v
q = [l for l in open(S, encoding="utf-8") if "The next course on this channel is Spring Security" in l][0]
m = re.search(r"planned as ([a-z-]+) lessons in ([a-z-]+) sections\. Its first lesson, (.+?), demonstrates", q)
pl, ps, pt = words(m.group(1)), words(m.group(2)), m.group(3)
print(f"  the promise (script 26, the quoted line): lessons {m.group(1)!r} = {pl} · sections {m.group(2)!r} = {ps} · first lesson {pt!r}")
def check(label, src):
    v = reg(src); t, s = v["TITLES"], v["SECTIONS"]
    ok = (len(t) == pl and len(s) == ps and t.get("01") == pt)
    print(f"CHECK {label}: want lessons {pl} · sections {ps} · TITLES['01'] {pt!r} / got {len(t)} · {len(s)} · {t.get('01')!r} / {'PASS' if ok else 'FAIL'}")
    return ok
src = open(T, encoding="utf-8").read()
a = check("the registry today (java10_series.py)", src)
# PLANT: one title removed from a scratch copy of the registry (the line of TITLES['43'] dropped), the same check
lines = src.split("\n"); tn = [n for n in ast.parse(src).body if isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") == "TITLES"][0]
k = [kk.lineno - 1 for kk in tn.value.keys if isinstance(kk, ast.Constant) and kk.value == "43"]
assert len(k) == 1, ("the plant needs exactly one TITLES['43'] line", len(k))
b = check("PLANT a scratch registry copy, TITLES['43'] removed (one line)", "\n".join(lines[:k[0]] + lines[k[0] + 1:]))
sys.exit(0 if (a and not b) else 1)
