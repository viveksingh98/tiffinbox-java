"""census25.py UNIT RAN - Course 11 unit 25: what the suite holds, by command. RAN = count25.py --write of this receipt's verify; the sources are before/'s, their
comments taken out first (an annotation glued to the end of a Javadoc is code). The security tests are counted by ONE definition, printed with the number,
from the repository's own history (git log on the folders c5- to c11-tiffinbox); two other definitions are printed as what was not chosen."""
import sys, os, re, glob, subprocess, collections
U, ran = sys.argv[1:3]; T = os.path.join(U, "before"); W = os.path.join(T, "tiffinbox-web/src/test/java"); REPO = os.path.dirname(os.path.abspath(U))
run = {}
for l in open(ran, encoding="utf-8"): m, e, c, n = l.split(); run[c] = (m, e, int(n))
def code(p): t = re.sub(r"/\*.*?\*/", " ", open(p, encoding="utf-8").read(), flags=re.S); return re.sub(r"(?m)^\s*//.*$", "", t)
src = {c: code(os.path.join(W, c.replace(".", "/") + ".java")) for c, (m, e, n) in run.items() if m == "tiffinbox-web"}
sh = lambda c: c.rsplit(".", 1)[-1]
SL = r"@(WebMvcTest|DataJpaTest|JdbcTest|DataJdbcTest|DataRedisTest|DataMongoTest|DataElasticsearchTest|JsonTest|RestClientTest)\b"
sl = [(re.search(r"@ContextConfiguration\(classes = (\w+)\.class\)", t).group(1), re.search(SL, t).group(0), c) for c, t in src.items() if re.search(SL, t)]
conf = sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(W, "slice/*.java")) if "@SpringBootConfiguration" in code(p))
print(f"SLICES: configurations in src/test/java/slice {len(conf)} ({' '.join(conf)}) · test classes that use one {len(sl)} · configurations used {len({s[0] for s in sl})}")
for k in ("default-test", "container-tests"): print(f"  in {k}: " + " · ".join(f"{sh(c)} ({a}, {x})" for x, a, c in sorted(sl) if run[c][1] == k))
it = [c for c in run if run[c][1] == "container-tests"]; print(f"CONTAINERS: test classes in container-tests {len(it)} · tests {sum(run[c][2] for c in it)} ({' '.join(sorted(map(sh, it)))})")
pat = re.compile(r"stubborn|spring-cloud-contract|springframework\.cloud\.contract|au\.com\.dius", re.I); hit = []; dirs = []
for dp, dn, fn in os.walk(T + "/"):
    dn[:] = [d for d in dn if d != "target"]; dirs += [d for d in dn if d in ("contracts", "pacts")]
    hit += [f for f in fn if f.endswith((".java", ".xml", ".yml", ".yaml", ".json")) and pat.search(open(os.path.join(dp, f), encoding="utf-8", errors="replace").read())]
print(f"CONTRACTS in this tree: files that name a contract tool {len(hit)} · contracts or pacts folders {len(dirs)} · so contract tests 0" if not hit and not dirs else f"CONTRACTS in this tree: {hit} {dirs}")
OA = "com.tiffinbox.web.OpenApiSpecTest"; oa = re.search(r"void (\w+)", src[OA]).group(1); print(f"  OpenApiSpecTest is not one: {run[OA][2]} test, the served document against the committed one ({oa})")
ar = [c for c, t in src.items() if "@AnalyzeClasses" in t]; print(f"ARCHITECTURE: classes {len(ar)} ({' '.join(map(sh, ar))}) · rules {sum(len(re.findall(r'@ArchTest', src[c])) for c in ar)}")
def first(c):
    for k in range(5, 12):
        if subprocess.run(["git", "-C", REPO, "log", "-1", "--format=%h", "--", f"c{k}-tiffinbox/tiffinbox-web/src/test/java/{c.replace('.', '/')}.java"], capture_output=True, text=True).stdout.strip(): return k
F = {c: first(c) for c in src}
if None in F.values(): sys.exit("census25: no history for " + " ".join(c for c in F if F[c] is None))
imp = {c for c, t in src.items() if re.search(r"^import (static )?org\.springframework\.security", t, re.M)}; ref = {c for c, t in src.items() if re.search(r"isUnauthorized|isForbidden|\b401\b|\b403\b", t)}
c10 = {c for c in src if F[c] == 10}; c11 = {c for c in imp if F[c] == 11}; sec = c10 | c11
def pl(a, b): return f"{a} class{'' if a == 1 else 'es'}, {b} test{'' if b == 1 else 's'}"
def n(s, k=None): x = [c for c in s if k in (None, run[c][1])]; return pl(len(x), sum(run[c][2] for c in x))
print("SECURITY, by this definition: the web test classes that Course 10 (Spring Security) first added to the project, and those Course 11 added that import Spring Security")
print(f"  {n(sec)} · in default-test {n(sec, 'default-test')} · in container-tests {n(sec, 'container-tests')} · from Course 10: {n(c10)} · from Course 11: {n(c11)} ({' '.join(sorted(map(sh, c11)))})")
print(f"  {' '.join(sorted(map(sh, sec)))}")
print(f"  NOT CHOSEN, other definitions give other numbers: the source imports Spring Security: {n(imp)} · the source names 401 or 403: {n(ref)}")
by = collections.Counter(); bt = collections.Counter()
for c, k in F.items(): by[k] += 1; bt[k] += run[c][2]
print("web test classes by the course that first added them: " + " · ".join(f"Course {k}: {pl(by[k], bt[k])}" for k in sorted(by)))
