"""c10-unit25/harness/mask25.py — masks BY SHAPE the per-run numbers of a capture (stdin -> stdout).
  out : the published body (.r-NAME.out, md5-equal across runs of record): clock times, seconds-to-ready, image / volume counts, the SKEW
        offsets (each run's exact second after exp; the capture keeps the bracket as printed yes / no: >= 50 and < 60, >= 70 and < 80).
  run : the .r-NAME.run body: nothing masked (no capture carries a secret value — the harness prints shapes; scan25.py checks it).
Usage: python3 -I -B mask25.py out|run < raw > masked"""
import re, sys
mode = sys.argv[1]
t = sys.stdin.read()
if mode == "out":
    t = re.sub(r"\b\d{2}:\d{2}:\d{2}\b", "<time>", t)
    t = re.sub(r"after \d+ s \(read", "after <s> s (read", t)
    t = re.sub(r"images \d+ volumes \d+", "images <n> volumes <n>", t)
    t = re.sub(r"at exp\+\d+ s ", "at exp+<s> s ", t)
sys.stdout.write(t)
