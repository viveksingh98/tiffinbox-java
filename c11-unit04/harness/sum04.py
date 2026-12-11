"""sum04.py LOG [LABEL] - one row's summary: the web module's Surefire totals from the log's own result lines, the witness's last line,
the CtxProbe lines grouped per context (cooks / probe.* / harness beans), the U04 lines verbatim, and every 'Caused by' / exception
headline that names a bean override (verbatim, the first of each; identity hashes masked to @<id>, each line cut at 400 chars)."""
import re, sys
log = open(sys.argv[1], errors="replace").read()
log = re.sub(r"@[0-9a-f]{5,8}\b", "@<id>", log)   # identity hashes vary run to run (EV04b)
lab = sys.argv[2] if len(sys.argv) > 2 else ""
tot = re.findall(r"^\[(?:INFO|ERROR|WARNING)\] Tests run: (\d+), Failures: (\d+), Errors: (\d+), Skipped: (\d+)$", log, re.M)
if tot:
    t = tot[-1]; print(f"{lab}suite totals (the web module's last Surefire result line): {t[0]} tests · {t[1]} failures · {t[2]} errors · {t[3]} skipped")
cls = re.findall(r"^\[(?:INFO|ERROR|WARNING)\] Tests run: \d+.* -- in (\S+)$", log, re.M)
print(f"{lab}classes reported: {len(set(cls))}")
w = re.findall(r"^context cache: .*$", log, re.M)
if w: print(f"{lab}the witness's last line: {w[-1]}")
ctx = {}
for m in re.finditer(r"^U04CTX class=(\S+) (ctx#\d+|context=FAILED)(?: (NEW|reused))?(.*)$", log, re.M):
    c, k, n, rest = m.groups(); ctx.setdefault((k, rest.strip()), []).append(c)
def kn(x): return int(x[0][0][4:]) if x[0][0].startswith("ctx#") else 999
for (k, rest), cs in sorted(ctx.items(), key=kn):
    print(f"{lab}{k}: {len(cs)} test instances, {len(set(cs))} classes · {rest}")
cooks = sorted({re.search(r"cooks=(\S+)", r).group(1) for (_, r) in ctx if "cooks=" in r})
if ctx: print(f"{lab}contexts printed: {len({k for k, _ in ctx})} · cooks values across them: {cooks}")
for l in re.findall(r"^U04 .*$", log, re.M): print(f"{lab}{l}")
seen = set()
for l in re.findall(r"^(?:Caused by: )?\S*(?:Exception|Error): .*(?:override|Unable to).*$", log, re.M):
    if l not in seen: seen.add(l); print(f"{lab}EXCEPTION LINE: {l[:400]}")
bad = sorted(set(re.findall(r"^\[ERROR\] Tests run: .* <<< (?:FAILURE|ERROR)! -- in (\S+)$", log, re.M)))
print(f"{lab}classes with failures or errors: {len(bad)}" + (f" · first: {bad[0]}" if bad else ""))
