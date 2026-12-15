"""flake23.py runs.tsv batch test planted(yes|no) prereg_filed_line [extra key=value ...] — writes a .flake record to stdout, GENERATED from the
batch record (never typed): k and N from the rows (kept = expected test count), the exact interval by cp23.py, load range, the batch record's md5."""
import sys, re, subprocess, os, hashlib
tsv, batch, test, planted, prereg = sys.argv[1:6]; extra = sys.argv[6:]
here = os.path.dirname(os.path.abspath(__file__))
out = subprocess.run([sys.executable, "-I", os.path.join(here, "tally23.py"), tsv, batch], capture_output=True, text=True).stdout.strip()
m = re.search(r"N kept (\d+) · red (\d+) · CP95 k=\d+ N=\d+ interval ([0-9.]+-[0-9.]+)(?: · one-sided 95 % upper ([0-9.]+))? · load\(1-min\) (\S+) · flakes (\d+) · excluded (\d+)", out)
if not m: sys.exit("flake23: batch not found: " + batch)
n, k, ci, one, load, fl, ex = m.groups()
rows = "".join(l for l in open(tsv) if l.split("\t")[0] == batch)
print(f"pre_registered: {prereg}\ntest: {test}\nplanted: {planted}\nbatch: {batch}\nk: {k}\nN: {n}\ninterval: {ci}" + (f"\none_sided_upper: {one}" if one else "")
      + f"\nload_1min: {load}\nflakes_in_report: {fl}\nexcluded: {ex}\nbatch_rows_md5: {hashlib.md5(rows.encode()).hexdigest()}\ngenerated_by: flake23.py from {os.path.basename(tsv)}")
for e in extra: print(e.replace("=", ": ", 1))
