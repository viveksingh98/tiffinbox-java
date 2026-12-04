"""c10-unit21/harness/mask21.py — masks BY SHAPE the per-run numbers of a capture (stdin -> stdout).
  out : the published body (.r-NAME.out, md5-equal across runs of record): clock times, seconds-to-ready, a code's age, image / volume counts,
        the md5 prefixes of the session cookies (each run mints its own; the capture keeps their EQUALITY as a printed yes/no), and the garbled
        header's changed-character count (1-8: the sed writes 8 A's; a signature character that already was A stays the same).
  run : the .r-NAME.run body: nothing masked (no capture carries a secret value — the harness prints shapes; scan21.py checks it).
Usage: python3 -I -B mask21.py out|run < raw > masked"""
import re, sys
mode = sys.argv[1]
t = sys.stdin.read()
if mode == "out":
    t = re.sub(r"\b\d{2}:\d{2}:\d{2}\b", "<time>", t)
    t = re.sub(r"after \d+ s \(read", "after <s> s (read", t)
    t = re.sub(r"age=\d+ s", "age=<s> s", t)
    t = re.sub(r"images \d+ volumes \d+", "images <n> volumes <n>", t)
    t = re.sub(r"md5:[0-9a-f]{12}", "md5:<12>", t)
    t = re.sub(r"differs from E's in [1-8] characters", "differs from E's in <1-8> characters", t)
sys.stdout.write(t)
