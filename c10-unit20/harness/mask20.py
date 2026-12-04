"""c10-unit20/harness/mask20.py — masks BY SHAPE the per-run numbers of a capture (stdin -> stdout).
  out : the published body (.r-NAME.out, md5-equal across runs of record): clock times, seconds-to-ready, a code's age, image / volume
        counts, the docker-stats line's memory / cpu / pids, and the garbled header's changed-character count (1-8: the sed writes 8
        A's; a signature character that already was A stays the same) — each replaced by its shape.
  run : the .r-NAME.run body: nothing masked here (no capture carries a secret value — the harness prints shapes; scan20.py checks it).
Usage: python3 -I -B mask20.py out|run < raw > masked"""
import re, sys
mode = sys.argv[1]
t = sys.stdin.read()
if mode == "out":
    t = re.sub(r"\b\d{2}:\d{2}:\d{2}\b", "<time>", t)
    t = re.sub(r"after \d+ s \(read", "after <s> s (read", t)
    t = re.sub(r"age=\d+ s", "age=<s> s", t)
    t = re.sub(r"images \d+ volumes \d+", "images <n> volumes <n>", t)
    t = re.sub(r"mem \S+ / \S+ cpu \S+ pids \d+", "mem <MiB> / <GiB> cpu <%> pids <n>", t)
    t = re.sub(r"differs from E's in [1-8] characters", "differs from E's in <1-8> characters", t)
sys.stdout.write(t)
