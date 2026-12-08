#!/usr/bin/env python3
"""S6 probe 2026-12-08 - Chrome's NetLog read by EVENT TYPE (c10-unit09's chk09.py netlog(), md5 9234737d…, extended): URL requests by host
class; TCP connects (TCP_CONNECT_ATTEMPT address / TCP_CONNECT remote_address) on / off loopback; and, for every address off loopback seen in ANY
event, the event types that carry it (a UDP "connect" Chrome uses to learn its own IPv6 address sends no packet - it is not a TCP connect).
usage: python3 -I netlog6.py NETLOG.json"""
import json, re, sys
t = open(sys.argv[1], errors="replace").read()
if not t.rstrip().endswith("}"):
    t = t.rstrip().rstrip(",") + "]}"
d = json.loads(t)
ct = {v: k for k, v in d["constants"]["logEventTypes"].items()}
urls, conns, anyaddr = set(), set(), {}
loopback = lambda a: a.startswith("127.0.0.1:") or a.startswith("[::1]:")
for e in d["events"]:
    p = e.get("params", {}) or {}
    ty = ct.get(e["type"], str(e["type"]))
    if "url" in p:
        urls.add(p["url"])
    if ty == "TCP_CONNECT_ATTEMPT" and "address" in p:
        conns.add(p["address"])
    if ty == "TCP_CONNECT" and "remote_address" in p:
        conns.add(p["remote_address"])
    for k in ("address", "remote_address"):
        if isinstance(p.get(k), str) and not loopback(p[k]):
            anyaddr.setdefault(p[k], set()).add(ty)
loop = [u for u in urls if re.match(r"^(https?|ws)://(127\.0\.0\.1|localhost)(:|/)", u)]
other = [u for u in urls if u not in loop and not u.startswith(("data:", "chrome:", "about:", "blob:", "chrome-extension:"))]
off = sorted(c for c in conns if not loopback(c))
print(f"URL requests to loopback {len(loop)} · to another host {len(other)} (hosts: {', '.join(sorted({re.sub(r'^[a-z]+://([^/:]+).*', r'\1', u) for u in other})) or 'none'})"
      f" · TCP connects on loopback {len(conns) - len(off)} · TCP connects OFF loopback {len(off)}"
      f" · other events naming an off-loopback address: {'; '.join(a + ' in ' + '+'.join(sorted(v)) for a, v in sorted(anyaddr.items())) or 'none'}")
