"""c10-unit26/harness/mask25.py — masks BY SHAPE the per-run numbers of a capture (stdin -> stdout).
  out : the published body (.r-NAME.out, md5-equal across runs of record): clock times, seconds-to-ready, image / volume counts, the
        scan's count of run values known, the byte count of Boot's 500 error body (it carries a timestamp).
  run : the .r-NAME.run body: nothing masked (no capture carries a secret value — the harness prints shapes; scan26.py checks it).
Usage: python3 -I -B mask25.py out|run < raw > masked"""
import re, sys
mode = sys.argv[1]
t = sys.stdin.read()
if mode == "out":
    t = re.sub(r"\b\d{2}:\d{2}:\d{2}\b", "<time>", t)
    t = re.sub(r"after \d+ s \(read", "after <s> s (read", t)
    t = re.sub(r"images \d+ volumes \d+", "images <n> volumes <n>", t)
    t = re.sub(r"STATUS 500 body: <\d+ bytes>", "STATUS 500 body: <n bytes>", t)   # Boot's error body carries a timestamp
    t = re.sub(r"run values known to the substring scan: \d+", "run values known to the substring scan: <n>", t)
sys.stdout.write(t)
