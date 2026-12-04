"""c10-unit19/harness/mask19.py — the masks of unit 19's captures (run with the factory's venv python, -I -B).
  mask19.py run TOOLS < raw > run    the per-run body: ;jsessionid=<hex> -> <session>, then check_unit10.mask_s3 (S10.78: UUID, base64 of one,
                                     a JSESSIONID / SESSION / remember-me value), loopback ports kept (they are the unit's band)
  mask19.py out TOOLS < raw > out    the same, then the per-run numbers made equal across runs: md5 prefixes -> md5:<m>, the server's full
                                     session md5 -> <m>, an exit line's elapsed seconds -> <s>
TOOLS = the folder holding check_unit10.py (the factory's tools). Never prints a value it masks."""
import re, sys

mode, tools = sys.argv[1], sys.argv[2]
sys.path.insert(0, tools)
import check_unit10 as c  # noqa: E402

t = sys.stdin.read()
t = re.sub(r";jsessionid=[0-9A-Fa-f]{8,}", ";jsessionid=<session>", t, flags=re.I)
t = c.mask_s3(t)
if mode == "out":
    t = re.sub(r"md5:[0-9a-f]{12}\b", "md5:<m>", t)
    t = re.sub(r"session-md5=[0-9a-f]{32}\b", "session-md5=<m>", t)
    t = re.sub(r"\b[0-9]+ s elapsed\b", "<s> s elapsed", t)
elif mode != "run":
    sys.exit("mode: run or out")
sys.stdout.write(t)
