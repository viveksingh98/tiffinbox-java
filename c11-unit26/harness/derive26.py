#!/usr/bin/env python3
"""derive26.py REPO - Course 11 unit 26 (EV26 2026-12-22, RULING 105 (1)): every count this unit says, read off its source file on the day, never typed.
(1) the registry java11_series.py, parsed with ast and never imported; (2) this repository's c11-unitNN folders and the captures their receipts.md5
publish; (3) the runners' counts, off unit 25's filed lists; (4) the suite this course started from and the one it leaves, both trees counted by ONE
rule over their test source; (5) contract tools in the project's source, with a plant that must hit; (6) the next course's NAME, off the roadmap.
No date, load, commit or md5 of a file another lane edits is printed: the output is hashed three times. T11 / TRACK name the two outside folders."""
import ast, collections, os, pathlib, re, sys
R = pathlib.Path(sys.argv[1])
T = os.environ.get("T11", os.path.expanduser("~/Desktop/PromptVidya-Automation")) + "/java11_series.py"
RM = os.environ["TRACK"] + "/_briefs/TRACK-ROADMAP.md"

def registry(path):
    v = {}
    for n in ast.parse(open(path, encoding="utf-8").read()).body:
        if isinstance(n, ast.Assign) and len(n.targets) == 1 and isinstance(n.targets[0], ast.Name):
            name = n.targets[0].id
            if name in ("TITLES", "SECTIONS", "SLUGS", "PLAYLIST_NAME"): v[name] = ast.literal_eval(n.value)
            if name == "SECTION_OF":   # a dict of comprehensions over range(): evaluated with range alone, no other name
                v[name] = eval(compile(ast.Expression(n.value), "SECTION_OF", "eval"), {"__builtins__": {}, "range": range})
    return v
g = registry(T); t, s, so, sl = g["TITLES"], g["SECTIONS"], g["SECTION_OF"], g["SLUGS"]
print("== (1) the registry (java11_series.py, read with ast)")
print(f"PLAYLIST_NAME {g['PLAYLIST_NAME']!r} - len(TITLES) {len(t)} - len(SECTIONS) {len(s)} - len(SLUGS) {len(sl)} - every title has a slug and a section: {'yes' if set(t) == set(sl) == set(so) else 'no'}")
per = collections.Counter(so.values())
print("units per section: " + " - ".join(f"S{k} {s[k]!r}: {per[k]}" for k in sorted(s)) + f" - total {sum(per.values())}")
print("section names in order: " + " | ".join(s[k] for k in sorted(s)))
print(f"first {t['01']!r} - last {t[max(t)]!r} - this unit's slug {sl['26']!r}")

def rows(p):   # receipts.md5's capture rows: 'name md5' or '.r-name.out md5'; a listed FILE of the unit is not a capture
    c = 0
    for l in open(p, encoding="utf-8"):
        m = re.match(r"^(\S+) [0-9a-f]{32}$", l.rstrip("\n"))
        if m and (re.match(r"^\.r-[\w-]+\.out$", m.group(1)) or not (p.parent / m.group(1)).exists()): c += 1
    return c
fold = sorted(p.name for p in R.iterdir() if p.is_dir() and re.match(r"^c11-unit\d\d$", p.name)); want = [f"c11-unit{k}" for k in sorted(t)]
before = [f for f in fold if f != "c11-unit26"]
print("== (2) this repository")
print(f"c11-unitNN folders {len(fold)} - one per title: {'yes' if fold == want else 'no'}")
has = lambda x: sum((R / f / x).exists() for f in before)
print(f"the {len(before)} units before this one: with a README.md {has('README.md')} - with a receipts.sh {has('receipts.sh')} - with a receipts.md5 {has('receipts.md5')} - with an exercise folder {has('exercise')}")
print(f"captures those {len(before)} receipts.md5 files publish: {sum(rows(R / f / 'receipts.md5') for f in before)}")

def filed(name):
    c = collections.OrderedDict()
    for l in open(R / "c11-unit25/harness" / name, encoding="utf-8"):
        if l.strip() and not l.startswith("#"):
            m, ex, cls, n = l.split(); a = c.setdefault((m, ex), [0, 0]); a[0] += 1; a[1] += int(n)
    return c
f = filed("suite.counts"); tot = lambda ex=None: tuple(sum(v[i] for k, v in f.items() if ex in (None, k[1])) for i in (0, 1))
print("== (3) every runner, off unit 25's filed list (c11-unit25/harness/suite.counts; that unit's receipt compares it with what ran)")
print("; ".join(f"{m} {ex} {a[0]} classes {a[1]} tests" for (m, ex), a in sorted(f.items())))
print(f"filed in all: {tot()[0]} classes {tot()[1]} tests - default-test {tot('default-test')[1]} - container-tests {tot('container-tests')[1]}")
print("the contract harnesses, counted apart and never added: " + "; ".join(f"{n} {sum(v[1] for v in filed(n).values())} test(s)" for n in ("contract-api.counts", "contract-client.counts")))
print(f"unit 25's tree: before -> {os.readlink(R / 'c11-unit25/before')} - after -> {os.readlink(R / 'c11-unit25/after')}")

ANN = re.compile(r"^\s*@(?:Test|ParameterizedTest|RepeatedTest|ArchTest)\b", re.M)
def tree(root):
    c = {}
    for p in sorted((R / root).glob("*/src/test/java/**/*.java")):
        n = len(ANN.findall(p.read_text(encoding="utf-8")))
        if n: c[p.stem] = n
    return c
a, b = tree("c10-unit43/after"), tree("c11-unit21/after"); same = tree("c11-tiffinbox")
print("== (4) the suite this course started from, and the one it leaves (one rule on both trees: a line that starts with @Test, @ParameterizedTest, @RepeatedTest or @ArchTest)")
print(f"start, c10-unit43/after: {len(a)} classes {sum(a.values())} tests - end, c11-unit21/after: {len(b)} classes {sum(b.values())} tests - the rule's end = unit 25's filed list: {'yes' if (len(b), sum(b.values())) == tot() else 'no'}")
print(f"classes added {len(set(b) - set(a))}: {' '.join(sorted(set(b) - set(a)))} - classes gone {len(set(a) - set(b))} - classes on both trees with another count {sum(a[k] != b[k] for k in set(a) & set(b))} - tests added {sum(b.values()) - sum(a.values())}")
print(f"the long-lived project c11-tiffinbox counts the same as c11-unit21/after, class by class: {'yes' if same == b else 'no'}")

TOOL = re.compile(r"stubborn|spring-cloud-contract|springframework\.cloud\.contract|au\.com\.dius", re.I)   # unit 25's own pattern (census25.py)
def tools(root): return sum(1 for p in (R / root).rglob("*") if p.is_file() and p.suffix in (".java", ".xml", ".yaml", ".yml", ".groovy") and "target" not in p.parts and TOOL.search(p.read_text(encoding="utf-8", errors="replace")))
print("== (5) contracts in the long-lived project")
print(f"files of c11-tiffinbox that name a contract tool: {tools('c11-tiffinbox')} - PLANT, the same grep on unit 19's harness tree: {tools('c11-unit19/after')} (at least 1) - OpenApiSpecTest there: {'yes' if 'OpenApiSpecTest' in same else 'no'} - ArchitectureTest there: {'yes' if 'ArchitectureTest' in same else 'no'}")

heads = re.findall(r"^### COURSE (\d+) — (.+?)(?: \(.*)?$", open(RM, encoding="utf-8").read(), re.M); names = {int(k): v for k, v in heads}
print("== (6) the next course, by name only (the roadmap's own heading)")
print(f"after {names[11]!r}: {names[12]!r}")
