"""Course 10 unit 15: reads a sealed Chrome's NetLog to COUNTS (the raw file holds request URLs and stays under the run's secrets/).
Usage: python3 -I netlog15.py NETLOG.json  — prints: loopback origins (names), TCP connects (loopback / not), URLs to a non-loopback host
(count, and how many distinct hosts), never a path or a query. The proxy on 127.0.0.1:21549 is the seal (never bound): a request Chrome
tries to send off loopback goes there and fails."""
import json, re, sys

t = open(sys.argv[1]).read()
if not t.rstrip().endswith("}"):
    t = t.rstrip().rstrip(",") + "]}"
d = json.loads(t)
ct = {v: k for k, v in d["constants"]["logEventTypes"].items()}
urls, conns = set(), set()
for e in d["events"]:
    p = e.get("params", {})
    ty = ct.get(e["type"], "")
    if "url" in p:
        urls.add(p["url"])
    if ty in ("TCP_CONNECT_ATTEMPT", "TCP_CONNECT") and "address" in p:
        conns.add(p["address"])
loop = re.compile(r"^(https?|wss?)://127\.0\.0\.1(:|/)")
nonloop = [u for u in urls if "://" in u and not loop.match(u) and not u.startswith(("data:", "chrome:", "about:", "blob:"))]
hosts = sorted({re.sub(r"^\w+://([^/:]+).*", r"\1", u) for u in nonloop})
lo = sorted({re.sub(r"^(\w+://[^/]+).*", r"\1", u) for u in urls if loop.match(u)})
tcp_off = sorted(c for c in conns if not c.startswith("127.0.0.1:"))
print(f"NetLog: loopback origins {lo} · TCP connects {len(conns)} (off loopback {len(tcp_off)}; to {sorted(conns)}) · "
      f"URLs Chrome attempted to a non-loopback host: {len(nonloop)} across {len(hosts)} hosts (all *.google.com / *.googleapis.com / *.gstatic.com: "
      f"{all(h.endswith(('google.com', 'googleapis.com', 'gstatic.com')) for h in hosts)})")
