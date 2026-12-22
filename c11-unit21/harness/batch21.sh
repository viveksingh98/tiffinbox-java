#!/bin/bash
# batch21.sh OUT.tsv — Course 11 unit 21: S11.5's one batch for this anchor change, RUN ONCE and recorded (harness/record/batch21.tsv, pre-registered in
# harness/record/batch-prereg.txt); the receipt re-reads the record and never runs this. N = 30 free runs of the one changed test class,
# ArchitectureTest (it starts no context, so no class shares one with it), in the `package` runner on after/, no re-run of a failing test,
# three queues of ten, a fresh Maven JVM and a fresh test JVM each. One row per run; nothing is stopped or added on what it shows.
set -u
U="$(cd "$(dirname "$0")/.." && pwd)"; OUT="$1"; P="$(mktemp -d /tmp/c11u21b.XXXXXX)"; export P; . "$U/harness/lib21.sh"; mkdir -p "$P/home" "$P/logs"
printf 'run\tqueue\tstart\tend\tseconds\trc\tclasses\ttests\tfailures\terrors\tcontexts\n' > "$P/rows"
q() { local n="$1" i t k a b r s; t=$(wtree "q$n"); repo "q$n"
  for i in 1 2 3 4 5 6 7 8 9 10; do k="q$n-$i"; a=$(date +%s); s=$(date '+%H:%M:%S')
    r=$(one "$t" "q$n" "$k" ArchitectureTest clean package -Dsurefire.rerunFailingTestsCount=0 | sed 's/.*rc=//'); b=$(date +%s)
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$k" "$n" "$s" "$(date '+%H:%M:%S')" "$((b - a))" "$r" \
      "$(sf "$t" | grep '^tiffinbox-web default-test' | sed -E 's/.*classes ([0-9]+) tests ([0-9]+) failures ([0-9]+) errors ([0-9]+) .*/\1	\2	\3	\4/')" "$(grep -c 'contexts loaded' "$P/logs/$k.log")" >> "$P/rows"
  done; }
q 1 & q 2 & q 3 & wait
cp "$P/rows" "$OUT"; echo "Downloading from: $(cat "$P"/logs/*.log | grep -c 'Downloading from')"; rm -rf "${P:?}"
