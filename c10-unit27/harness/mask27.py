"""c10-unit27/harness/mask27.py — masks BY SHAPE the per-run numbers of a capture (stdin -> stdout).
  out : the published body (.r-NAME.out, md5-equal across runs of record): clock times, the issuer's start seconds (its own log line), the kid
        md5 PREFIXES (a new key every start: the line that compares them prints its own differ yes/no, unmasked), expires_in (299 or 300 by the
        millisecond), the seconds between the two t3 asks, the authorization server chain's lambda identity, FACTOR_BEARER's issuedAt instant, the scan's count of run values known, the byte count of Boot's 500 error body.
  run : the .r-NAME.run body: nothing masked (no capture carries a secret value — the harness prints shapes; scan27.py checks it).
Usage: python3 -I -B mask27.py out|run < raw > masked"""
import re, sys
mode = sys.argv[1]
t = sys.stdin.read()
if mode == "out":
    t = re.sub(r"\b\d{2}:\d{2}:\d{2}\b", "<time>", t)
    t = re.sub(r"Started IssuerApp in [0-9.]+ seconds", "Started IssuerApp in <s> seconds", t)
    t = re.sub(r"\['[0-9a-f]{8}'\]", "['<md5-8>']", t)
    t = re.sub(r"expires_in \d+", "expires_in <n>", t)
    t = re.sub(r"\$\$Lambda/0x[0-9a-f]+@[0-9a-f]+", "$$Lambda/<id>", t)   # the authorization server chain's matcher: a lambda's identity per JVM
    t = re.sub(r"issuedAt=[0-9TZ:.-]+", "issuedAt=<instant>", t)   # FACTOR_BEARER's issue instant (Spring Security 7.1)
    t = re.sub(r"seconds since ask 1: \d+", "seconds since ask 1: <s>", t)
    t = re.sub(r"STATUS 500 body: <\d+ bytes>", "STATUS 500 body: <n bytes>", t)
    t = re.sub(r"run values known to the substring scan: \d+", "run values known to the substring scan: <n>", t)
sys.stdout.write(t)
