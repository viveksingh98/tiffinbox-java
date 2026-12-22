"""readerplants25.py WORKFLOW25 P - Course 11 unit 25: the workflow reader can fail. Seven small workflow files, each run three times; one line per file."""
import sys, os, subprocess
W, P = sys.argv[1:3]; d = os.path.join(P, "reader"); os.makedirs(d, exist_ok=True)
def y(steps): return "name: p\njobs:\n  suite:\n    runs-on: ubuntu-latest\n    steps:\n" + steps + "  contracts:\n    needs: suite\n    runs-on: ubuntu-latest\n    steps:\n      - run: touch contracts-ran\n"
S = [("a red step, a later step after it", '      - run: "false"\n      - run: touch later-ran\n'), ("a red line in the middle of a block", "      - run: |\n          echo one\n          exit 3\n          touch later-ran\n"),
     ("every step green", "      - run: echo fine\n      - run: touch later-ran\n"), ("NEAR MISS, a red command before a pipe", "      - run: false | cat\n      - run: touch later-ran\n"),
     ("a key the reader does not run", '      - run: "false"\n        continue-on-error: true\n'), ("not YAML", '      - run: "never closed\n')]
for n, s in S:
    f = os.path.join(d, "p.yml"); open(f, "w").write(y(s)); seen = set()
    for _ in range(3):
        for x in ("later-ran", "contracts-ran"):
            if os.path.exists(os.path.join(d, x)): os.unlink(os.path.join(d, x))
        r = subprocess.run([sys.executable, "-I", W, f, "--run", d], capture_output=True, text=True, env={**os.environ, "WF_LOGS": d})
        seen.add(f"exit {r.returncode} · the later step ran: {'yes' if os.path.exists(os.path.join(d, 'later-ran')) else 'no'} · the job that needs it ran: {'yes' if os.path.exists(os.path.join(d, 'contracts-ran')) else 'no'} · {r.stdout.strip().splitlines()[-1]}")
    print(f"{n}: three runs, {'the same: ' + seen.pop() if len(seen) == 1 else 'NOT the same: ' + ' | '.join(sorted(seen))}")
