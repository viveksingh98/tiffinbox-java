#!/usr/bin/env python3
"""ev08.py LABEL EVFILE [SHAREDFP] — Course 11 unit 08: Docker's events of ONE run, already filtered by the run's own Testcontainers session
id(s) (S11.27; lib08.sh's u08_events writes EVFILE: Action|container id|image|TimeNano per line, read >= 3 s after the run ended), summed
the md5-stable way. Per image: containers, create / start / stop / die / destroy counted exactly; kill printed as "kill>=1 each: yes|no"
(the shared PostgreSQL's kill count VARIES run to run - 1 or 2 - lane EV07a: 2 in 25 of 30 runs; the count itself goes to the run file,
never into a capture). Per run: every container's kills before its die and its die before its destroy; the containers with more than one
kill are all the shared PostgreSQL (SHAREDFP = its first 4 hex, compared here and never printed) or, with no SHAREDFP, all postgres.
An EVFILE that does not exist = no EVENTS line = the run is VOID (S11.29). Appends the varying counts to $P/varying.txt."""
import os, sys
label, f = sys.argv[1], sys.argv[2]; fp = sys.argv[3] if len(sys.argv) > 3 else ""
if not os.path.exists(f):
    print(f"EVENTS {label}: none read - VOID (S11.29)"); sys.exit(0)
rows = [l.rstrip("\n").split("|") for l in open(f) if l.count("|") >= 3]
cons = {}
for a, cid, img, t in (r[:4] for r in rows):
    if a not in ("create", "start", "stop", "kill", "die", "destroy"): continue
    name = img.split("@")[0].split("/")[-1].split(":")[0]
    c = cons.setdefault(cid, {"img": name, "ev": []}); c["ev"].append((int(t), a))
by = {}
for cid, c in cons.items():
    d = by.setdefault(c["img"], {"n": 0, "create": 0, "start": 0, "stop": 0, "die": 0, "destroy": 0, "kill1": 0})
    d["n"] += 1
    for _, a in c["ev"]:
        if a != "kill": d[a] += 1
    d["kill1"] += sum(1 for _, a in c["ev"] if a == "kill") >= 1
parts = []
for img in sorted(by):
    d = by[img]
    parts.append(f"{img} containers {d['n']} create={d['create']} start={d['start']} stop={d['stop']} kill>=1 each: {'yes' if d['kill1'] == d['n'] else 'no'} die={d['die']} destroy={d['destroy']}")
print(f"EVENTS {label}: " + (" · ".join(parts) if parts else "no container events"))
def ordered(ev):
    ev = sorted(ev); acts = [a for _, a in ev]
    if "die" not in acts or "destroy" not in acts: return False
    di = max(t for t, a in ev if a == "die"); de = max(t for t, a in ev if a == "destroy")
    return all(t <= di for t, a in ev if a == "kill") and di <= de
multi = [cid for cid, c in cons.items() if sum(1 for _, a in c["ev"] if a == "kill") > 1]
if fp: who = all(cid.startswith(fp) for cid in multi); whos = "the shared PostgreSQL (its id, compared before any mask)"
else: who = all(cons[cid]["img"] == "postgres" for cid in multi); whos = "a postgres container"
print(f"EVENTS {label}: every container's kills before its die, its die before its destroy: {('yes' if all(ordered(c['ev']) for c in cons.values()) else 'no') if cons else 'no container'}"
      f" · every container with more than one kill is {whos}: {'yes' if who else 'no'}")
P = os.environ.get("P")
if P:
    with open(os.path.join(P, "varying.txt"), "a") as o:
        o.write(f"{label}: " + " ".join(f"{cons[c]['img']}:kill={sum(1 for _, a in cons[c]['ev'] if a == 'kill')}" for c in sorted(cons, key=lambda c: cons[c]['img'])) + "\n")
