"""c10-unit23/harness/mask23.py — masks BY SHAPE the per-run numbers of a capture (stdin -> stdout).
  out : the published body (.r-NAME.out, md5-equal across runs of record): clock times, seconds-to-ready, a code's age, image / volume counts,
        the md5 prefixes of the session cookies (each run mints its own; the capture keeps their EQUALITY as a printed yes/no).
  run : the .r-NAME.run body: nothing masked (no capture carries a secret value — the harness prints shapes; scan23.py checks it).
Usage: python3 -I -B mask23.py out|run < raw > masked"""
import re, sys
mode = sys.argv[1]
t = sys.stdin.read()
if mode == "out":
    t = re.sub(r"\b\d{2}:\d{2}:\d{2}\b", "<time>", t)
    t = re.sub(r"after \d+ s \(read", "after <s> s (read", t)
    t = re.sub(r"age=\d+ s", "age=<s> s", t)
    t = re.sub(r"images \d+ volumes \d+", "images <n> volumes <n>", t)
    t = re.sub(r"md5:[0-9a-f]{12}", "md5:<12>", t)
sys.stdout.write(t)
