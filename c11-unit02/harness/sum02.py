"""sum02.py LOG REPORTS-DIR — a twin run's masked summary: the fork's Census line (locale, cache properties, argLine), per class its context
(NEW / reused), beans / TiffinBox's, the cache's size and misses; context events; PauseProbe; the witness's lines; tests per class from the
Surefire XML; the first cause of a failure. Run-varying values (ports, pids, hit counts, paths) never printed."""
import re, sys, glob, xml.etree.ElementTree as ET
log = open(sys.argv[1], errors="replace").read()
def mask(s):
    s = re.sub(r"(/private)?/(tmp|var)/[^ ]*", "<path>", s)
    s = re.sub(r"127\.0\.0\.1:\d+", "127.0.0.1:<port>", s)
    return s
for m in re.finditer(r"^CENSUS fork pid=<pid> locale=(\S+) pause=(\S+) maxSize=(\S+) threshold=(\S+) argLine=(.*)$", log, re.M):
    print(f"census: locale {m.group(1)} · pause {m.group(2)} · maxSize {m.group(3)} · threshold {m.group(4)} · the fork's JVM arguments (whole, paths masked): {mask(m.group(5))}")
seen = set()
for line in log.splitlines():
    m = re.match(r"CENSUS class=com\.tiffinbox\.web\.(\w+) (ctx#\d+ (NEW|reused) beans=(\d+) tiffinbox=(\d+)|context=FAILED) size=(\d+) hits=\d+ misses=(\d+)", line)
    if m:
        what = f"{m.group(2).split(' beans')[0]} beans {m.group(4)} ({m.group(5)} TiffinBox's)" if m.group(3) else "context FAILED"
        print(f"census: {m.group(1)} · {what} · cache size {m.group(6)} misses {m.group(7)}")
        continue
    m = re.match(r"CENSUS event (ctx#\d+) (\w+)", line)
    if m:
        print(f"event: {m.group(1)} {m.group(2)}"); continue
    if line.startswith("PAUSEPROBE") or line.startswith("PLANT8") or line.startswith("context cache:"):
        print(mask(line)); continue
    if line.startswith("java.lang.IllegalStateException: ApplicationContext failure threshold") and "threshold" not in seen:
        seen.add("threshold"); print("cause: " + re.sub(r" for \[.*", "", line)); continue
for f in sorted(glob.glob(sys.argv[2] + "/TEST-*.xml")):
    r = ET.parse(f).getroot()
    errs = [ (c.get("name"), (c.find("error") if c.find("error") is not None else c.find("failure"))) for c in r.iter("testcase")]
    print(f"tests: {r.get('name').split('.')[-1]} {r.get('tests')} run · {r.get('failures')} failures · {r.get('errors')} errors · {r.get('skipped')} skipped")
    for n, e in errs:
        if e is not None:
            first = (e.get("type") or "") + " " + re.sub(r" for \[.*", "", (e.get("message") or "").split("\n")[0])[:160]
            at = re.search(r"at com\.tiffinbox\.web\.\w+\.\w+\((\w+\.java:\d+)\)", e.text or "")
            print(f"  {n}: {mask(first.strip())}{' (' + at.group(1) + ')' if at else ''}")
