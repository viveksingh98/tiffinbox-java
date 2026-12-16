"""read24.py EFF0 EFFP ACT0 — the exercise check's READING (unit 24): the effective POM without and with -Pnightly, and the default
active-profiles log. Prints 'clean · limit N' or 'NOT CLEAN (<reason>)'. A fork limit = surefire.timeout or forkedProcessTimeoutInSeconds."""
import sys, re
def model(path):
    s = open(path, encoding="utf-8", errors="replace").read()
    act = re.sub(r"<profiles>.*?</profiles>", "", s, flags=re.S)
    vals = re.findall(r"<(?:surefire\.timeout|forkedProcessTimeoutInSeconds)>\s*(\d+)\s*<", act)
    return vals, len(re.findall(r"<activation>", s))
v0, a0 = model(sys.argv[1]); vP, aP = model(sys.argv[2])
act0 = open(sys.argv[3], encoding="utf-8", errors="replace").read()
m = re.search(r"The following profiles are active:\s*\n(.*?)(?:\n\s*\n\s*\n|\[INFO\] -|\Z)", act0, re.S)
default_active = bool(m and re.search(r"-\s+\S", m.group(1)))
junit = bool(re.search(r"junit\.jupiter\.execution\.timeout", open(sys.argv[2], encoding="utf-8", errors="replace").read()))
if a0 or aP or default_active: print("NOT CLEAN (a profile active by default / an <activation> element: the default build would carry it)")
elif v0: print("NOT CLEAN (a fork limit in the default build's model: package and verify would carry it)")
elif not vP: print("NOT CLEAN (no fork limit under -Pnightly%s)" % ("; JUnit's default timeout does not reach a hang while the context loads" if junit else ""))
elif int(max(vP, key=int)) > 120: print("NOT CLEAN (a fork limit above 120: this check cannot wait it out — use a number at most 120 here)")
else: print("clean · limit %s · not in the default build, no <activation>" % max(vP, key=int))
