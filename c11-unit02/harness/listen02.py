"""listen02.py LOG — S11.22 / R.716: every listening socket the census saw in the test JVM matched to a "Tomcat started on port N" line of the
SAME run, the match made on the raw port numbers BEFORE anything is masked; then printed masked. Per context: the listeners that are new
since the previous context's reading (matched / UNMATCHED); at the last context's reading (the fork-end hook's output does not reach Maven's log): each listener matched or UNMATCHED. Never prints a port.
PLANT=1 drops one Tomcat line before the match (one more listener must come out UNMATCHED)."""
import os, re, sys
log = open(sys.argv[1], errors="replace").read()
tomcat = re.findall(r"Tomcat started on port (\d+)", log)
if os.environ.get("PLANT") == "1" and tomcat:
    tomcat = tomcat[1:]
tset = set(tomcat)
print(f"'Tomcat started on port' lines in the run: {len(tomcat)} ({len(tset)} distinct ports)")
prev = set()
rows = re.findall(r"^CENSUS listen-raw ctx#(\d+) \[(.*?)\]$", log, re.M)
ids = {}
for m in re.finditer(r"^CENSUS class=com\.tiffinbox\.[\w.]+?\.?(\w+) ctx#(\d+) NEW", log, re.M):
    ids.setdefault(m.group(2), m.group(1))
for cid, lst in rows:
    now = set(x.strip() for x in lst.split(",") if x.strip())
    new = sorted(now - prev)
    parts = []
    for a in new:
        port = a.rsplit(":", 1)[1]; addr = a.rsplit(":", 1)[0]
        parts.append(f"{addr}:<port> {'matched to a Tomcat line' if port in tset else 'UNMATCHED'}")
    print(f"ctx#{cid} ({ids.get(cid, '?')}): listeners {len(now)}, new {len(new)}" + (": " + "; ".join(parts) if parts else ""))
    prev = now
if rows:
    end = [x.strip() for x in rows[-1][1].split(",") if x.strip()]
    mt = [a for a in end if a.rsplit(":", 1)[1] in tset]
    un = [a for a in end if a not in mt]
    print(f"at the last context's reading (ctx#{rows[-1][0]}): {len(end)} listening sockets · {len(mt)} matched to a 'Tomcat started on port' line · {len(un)} UNMATCHED"
          + (" (" + ", ".join(a.rsplit(':', 1)[0] + ":<port>" for a in un) + ")" if un else ""))
else:
    print("no census listener reading")
