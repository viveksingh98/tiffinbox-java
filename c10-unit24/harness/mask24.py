"""c10-unit24/harness/mask24.py — masks BY SHAPE the per-run numbers of a capture (stdin -> stdout).
  out : the published body (.r-NAME.out, md5-equal across runs of record): clock times, seconds-to-ready, load averages, image / volume
        counts, the docker-stats line's memory / cpu / pids; RUNONLY lines (the shown token's age at the read) dropped.
  run : the .r-NAME.run body: RUNONLY kept (no capture carries a secret value — the harness prints shapes; scan24.py checks it).
Usage: python3 -I -B mask24.py out|run < raw > masked"""
import re, sys
mode = sys.argv[1]
t = sys.stdin.read()
if mode == "out":
    t = "".join(l for l in t.splitlines(True) if not l.startswith("RUNONLY"))
    t = re.sub(r"\b\d{2}:\d{2}:\d{2}\b", "<time>", t)
    t = re.sub(r"after \d+ s \(read", "after <s> s (read", t)
    t = re.sub(r"images \d+ volumes \d+", "images <n> volumes <n>", t)
    t = re.sub(r"mem \S+ / \S+ cpu \S+ pids \d+", "mem <MiB> / <GiB> cpu <%> pids <n>", t)
    t = re.sub(r"load averages?: [\d. ]+", "load <l1 l5 l15>", t)
sys.stdout.write(t)
