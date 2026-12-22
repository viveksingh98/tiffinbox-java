"""workflow25.py FILE --list | --run ROOT [--built] - Course 11 unit 25. FILE is read by a real YAML parser, Ruby's psych, which macOS ships (Course 3's
workflow receipt uses it too). --list prints the jobs and their run: lines. --run executes them: a job only when every job it needs is green; in a job the run:
steps in order, each written UNEDITED to a file and run by `bash -e FILE`, in ROOT/working-directory: a red line stops
its step, the first red step stops its job. This is not GitHub's runner. `uses:` steps are not run and are listed as such. --built: a step whose text is one mvn line is not
run again (the caller built the tree with that very line). A key this reader does not run (if:, shell:, env:, continue-on-error: ...) is REFUSED, never ignored.
Exit 0 only when every job is green."""
import sys, os, json, subprocess, tempfile
f, mode = sys.argv[1], sys.argv[2]; root = sys.argv[3] if len(sys.argv) > 3 else "."; built = "--built" in sys.argv
p = subprocess.run(["/usr/bin/ruby", "-rpsych", "-rjson", "-e", "puts JSON.generate(Psych.safe_load(File.read(ARGV[0], encoding: 'UTF-8')))", f], capture_output=True, text=True)
if p.returncode: print("REFUSED: not YAML"); sys.exit(1)
try:
    w = json.loads(p.stdout); jobs = w["jobs"]; assert jobs and all(d["steps"] for d in jobs.values())
except (KeyError, TypeError, AssertionError, AttributeError): print("REFUSED: no job with steps"); sys.exit(1)
KJ, KS = {"runs-on", "needs", "steps", "name", "permissions"}, {"name", "uses", "with", "run", "working-directory"}
for j, d in jobs.items():
    x = (set(d) - KJ) | {k for s in d["steps"] for k in set(s) - KS}
    if x: print(f"REFUSED: job {j} uses {' '.join(sorted(x))}, which this reader does not run"); sys.exit(1)
    if not any("run" in s for s in d["steps"]): print(f"REFUSED: job {j} has no run: step"); sys.exit(1)
print(f"read by Ruby's psych: jobs {len(jobs)} · run: steps {sum('run' in s for d in jobs.values() for s in d['steps'])} · uses: steps {sum('uses' in s for d in jobs.values() for s in d['steps'])}")
state = {}; logs = os.environ.get("WF_LOGS", tempfile.gettempdir())
for j, d in jobs.items():
    needs = d.get("needs") or []; needs = [needs] if isinstance(needs, str) else needs
    print(f"job {j}" + (f" (needs {', '.join(needs)})" if needs else ""))
    if mode == "--run" and any(state.get(n) != "green" for n in needs): state[j] = "skipped"; print("  skipped: a job it needs is not green"); continue
    state[j] = "green"
    for i, s in enumerate(d["steps"]):
        if "uses" in s: print(f"  uses {s['uses']}: not run here"); continue
        n = s.get("name", "(no name)"); body = s["run"]; wd = s.get("working-directory", ".")
        if state[j] == "red": print(f"  not reached: {n}"); continue
        print(f"  step: {n} [{wd}]"); [print(f"    | {l}") for l in body.rstrip().splitlines()]
        if mode != "--run": continue
        if built and body.strip().startswith("mvn ") and "\n" not in body.strip(): print("    exit 0 (built above with this very line)"); continue
        with tempfile.NamedTemporaryFile("w", suffix=".sh", delete=False) as t: t.write(body)
        log = os.path.join(logs, f"{j}-{i}.log")
        with open(log, "w") as lf: rc = subprocess.run(["bash", "-e", t.name], cwd=os.path.join(root, wd), stdout=lf, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL).returncode
        os.unlink(t.name); out = open(log, encoding="utf-8", errors="replace").read().splitlines()
        if len(out) <= 14: [print(f"    > {l}") for l in out]
        print(f"    exit {rc}")
        if rc: state[j] = "red"
if mode == "--run":
    g = all(v == "green" for v in state.values()); print("WORKFLOW " + ("GREEN" if g else "RED") + ": " + " · ".join(f"{k} {v}" for k, v in state.items())); sys.exit(0 if g else 1)
