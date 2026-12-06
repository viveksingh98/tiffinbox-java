"""c10-unit28/harness/mask28.py — masks BY SHAPE the per-run numbers of a capture (stdin -> stdout).
  out : the published body (.r-NAME.out, md5-equal across runs of record): clock times, seconds-to-ready, image / volume counts, the issuer's
        start seconds (its own log line), the issuer's expires_in (299 or 300 by the millisecond), the scan's count of run values known.
  run : the .r-NAME.run body: nothing masked (no capture carries a secret value — the harness prints shapes; scan28.py checks it).
Usage: python3 -I -B mask28.py out|run < raw > masked"""
import re, sys
mode = sys.argv[1]
t = sys.stdin.read()
if mode == "out":
    t = re.sub(r"\b\d{2}:\d{2}:\d{2}\b", "<time>", t)
    t = re.sub(r"after \d+ s \(read", "after <s> s (read", t)
    t = re.sub(r"images \d+ volumes \d+", "images <n> volumes <n>", t)
    t = re.sub(r"Started IssuerApp in [0-9.]+ seconds", "Started IssuerApp in <s> seconds", t)
    t = re.sub(r"(A's response: .*· expires_in )\d+", r"\1<n>", t)
    t = re.sub(r"(TokenManager\$TokenRevocationCheck)@[0-9a-f]+", r"\1@<id>", t)   # Keycloak's own reason text names an object identity
    t = re.sub(r"run values known to the substring scan: \d+", "run values known to the substring scan: <n>", t)
sys.stdout.write(t)
