"""c10-unit17/harness/body17.py PATH FILE — one response body's summary for the surface capture (python3 -I -B). /actuator/health* that is
JSON: its status and its component names (free disk space differs per start); anything else: the byte count and md5 prefix of the body
with every CSRF-shaped token (40+ characters of [A-Za-z0-9_-]), every ISO timestamp (an error body's "timestamp") and the loopback port
masked — each differs per start. Never prints a value."""
import hashlib, json, re, sys

path, f = sys.argv[1], sys.argv[2]
b = open(f, "rb").read()
if path.startswith("/actuator/health"):
    try:
        d = json.loads(b)
        print("status %s, components [%s]" % (d.get("status"), " ".join(sorted(d.get("components", {})))))
        sys.exit(0)
    except ValueError:
        pass
m = re.sub(rb"[A-Za-z0-9_-]{40,}", b"<token>", b)
m = re.sub(rb"127\.0\.0\.1:[0-9]+", b"<host>", m)
ts = len(re.findall(rb"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]+)?(?:Z|[+-][0-9]{2}:?[0-9]{2})?", m))
m = re.sub(rb"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]+)?(?:Z|[+-][0-9]{2}:?[0-9]{2})?", b"<time>", m)
print("%d bytes masked, md5 %s · CSRF-shaped tokens masked %d, timestamps masked %d" % (len(m), hashlib.md5(m).hexdigest()[:12], len(re.findall(rb"[A-Za-z0-9_-]{40,}", b)), ts))
