#!/bin/bash
# core04.sh — unit 04's core receipt: WIP-NOTE rows (1)-(8) less (8) (the exercise is its own part) and (10) (verify, its own part).
#   (1) the edit set re-made by harness/edit/apply04.sh on a copy of before/ = after/ (and = the EV04 draft's diff after path/timestamp
#       normalisation: the S11.5 batch of record, 0 of 30, holds only while this is yes); `clean package` of before/ and after/ (jar md5, lib count,
#       per class from Surefire's XML + a PLANT, the witness's lines); the suite census (unit 02's Census.java, package census) on both trees: per
#       class ctx# / beans / TiffinBox's, ctx#1's classes, ctx#1's key line md5 (identity hashes masked).
#   (2)-(7) the LABELLED rows (rows04.sh): override table + profile + runner, the mask plant, the two exceptions, nested vs top-level
#       @TestConfiguration, base / leak / test-yaml hide (+ the stale target/test-classes run). P holds before/ after/ m2/; H = this folder.
set -u; : "${P:?}" "${H:?}"
W=tiffinbox-web/src/test/java/com/tiffinbox/web
echo "== (1) the edit set: harness/edit/apply04.sh on a copy of before/"
cp -c -R "$P/before" "$P/ed" 2>/dev/null || cp -R "$P/before" "$P/ed"
bash "$H/edit/apply04.sh" "$P/ed" | sed 's/^/  /'
echo "  the re-made tree = after/ (target/ excluded): $(diff -r --exclude=target "$P/ed" "$P/after" > /dev/null 2>&1 && echo yes || echo no)"
norm() { sed -E 's#[^ 	]*/(tiffinbox-(web|core|client|issuer)/)#\1#g; s#^((---|\+\+\+) [^	]+)	.*#\1#'; }
(cd "$P" && diff -ruN before after) | norm > "$P/u04.diff"; norm < "$H/edit/u04-edit-set.diff" > "$P/u04-draft.diff"
echo "  diff before/ -> after/ = harness/edit/u04-edit-set.diff (the EV04 draft's, paths and timestamps normalised): $(cmp -s "$P/u04.diff" "$P/u04-draft.diff" && echo yes || echo no) · files $(/usr/bin/grep -c '^diff ' "$P/u04.diff") · +$(/usr/bin/grep -cE '^\+[^+]' "$P/u04.diff") -$(/usr/bin/grep -cE '^-[^-]' "$P/u04.diff")"
rm -rf "$P/ed"
echo "  classes carrying the plain line before / after: $(/usr/bin/grep -rlxF '@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")' "$P/before/$W" | wc -l | tr -d ' ') / $(/usr/bin/grep -rlxF '@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")' "$P/after/$W" | sed 's#.*/##' | LC_ALL=C sort | paste -sd' ' -) · classes on @TiffinBoxSpringTest after: $(/usr/bin/grep -rlx '@TiffinBoxSpringTest' "$P/after/$W" | wc -l | tr -d ' ')"
# the census trees: a copy + census/Census.java + its spring.factories key
for t in before after; do cp -c -R "$P/$t" "$P/c-$t" 2>/dev/null || cp -R "$P/$t" "$P/c-$t"; TT="$P/c-$t/tiffinbox-web/src/test"; mkdir -p "$TT/java/census"; cp "$H/census/Census.java" "$TT/java/census/"
  sed -i.bak 's/^org.springframework.test.context.TestExecutionListener=com.tiffinbox.web.ContextCacheReport$/&,census.Census/' "$TT/resources/META-INF/spring.factories"; rm -f "$TT/resources/META-INF/spring.factories.bak"; done
for t in before after; do ( bash "$H/build04.sh" "$P/$t" "$P/logs/pkg-$t.log" clean package > /dev/null 2>&1; echo $? > "$P/logs/pkg-$t.rc" ) &
  ( bash "$H/build04.sh" "$P/c-$t" "$P/logs/census-$t.log" -pl tiffinbox-web -am clean test > /dev/null 2>&1; echo $? > "$P/logs/census-$t.rc" ) & done; wait
echo "  clean package, offline (before/ and after/ side by side, each its own folder):"
for t in before after; do echo "  $t: maven exit $(cat "$P/logs/pkg-$t.rc") · jar md5 $(md5 -q "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" 2>/dev/null) · BOOT-INF/lib jars $(unzip -l "$P/$t/tiffinbox-web/target/tiffinbox-web-1.0.0.jar" 'BOOT-INF/lib/*' 2>/dev/null | /usr/bin/grep -c 'BOOT-INF/lib/.')"; done
echo "  -- tests per class, web module, default-test runner (Surefire XML): before/ vs after/"
python3 -I "$H/perclass04.py" "$P/before/tiffinbox-web/target/surefire-reports" "$P/after/tiffinbox-web/target/surefire-reports" | sed 's/^/  /'
echo "  -- the same compare, PLANT (one testcase dropped from after/ in memory): must DIFFER"
PLANT=1 python3 -I "$H/perclass04.py" "$P/before/tiffinbox-web/target/surefire-reports" "$P/after/tiffinbox-web/target/surefire-reports" | tail -2 | sed 's/^/  /'
for t in before after; do echo "  -- the witness's lines, $t: $(/usr/bin/grep -c '^context cache:' "$P/logs/pkg-$t.log")"; /usr/bin/grep '^context cache:' "$P/logs/pkg-$t.log" | sed 's/^/    /'; done
echo "  the witness's lines before/ = after/ byte for byte: $(cmp -s <(/usr/bin/grep '^context cache:' "$P/logs/pkg-before.log") <(/usr/bin/grep '^context cache:' "$P/logs/pkg-after.log") && echo yes || echo no)"
echo "  -- the suite census (unit 02's Census.java), before/ vs after/: maven exit $(cat "$P/logs/census-before.rc") / $(cat "$P/logs/census-after.rc")"
python3 -I - "$P/logs/census-before.log" "$P/logs/census-after.log" <<'PY' | sed 's/^/  /'
import hashlib, re, sys
def rd(f):
    log = open(f, errors="replace").read()
    cls = {m.group(1): (m.group(2), m.group(3), m.group(4)) for m in re.finditer(r"^CENSUS class=(\S+) (ctx#\d+) (?:NEW|reused) beans=(\d+) tiffinbox=(\d+)", log, re.M)}
    key = re.search(r"^CENSUS key ctx#1 (.*)$", log, re.M)
    k = re.sub(r"@[0-9a-f]{5,8}\b", "@<id>", key.group(1)) if key else ""
    return cls, hashlib.md5(k.encode()).hexdigest() if k else "none"
b, kb = rd(sys.argv[1]); a, ka = rd(sys.argv[2])
c1 = sorted(c for c, v in a.items() if v[0] == "ctx#1"); v1 = {a[c][1:] for c in c1}
print(f"census per class (ctx# + beans + TiffinBox's): before {len(b)} classes · after {len(a)} classes · {'EQUAL' if a == b and a else 'DIFFER'}")
print(f"ctx#1 after: {len(c1)} classes · beans / TiffinBox's {' '.join('/'.join(x) for x in sorted(v1))} · contexts {len({v[0] for v in a.values()})}")
print(f"ctx#1's key line (CENSUS key, identity hashes masked) md5: before {kb} · after {ka} · {'equal' if kb == ka else 'DIFFER'}")
PY
rm -rf "$P/c-before" "$P/c-after"
echo "== (2)-(7) the LABELLED rows (each a fresh copy of after/ + CtxProbe; the files each row adds are named on its line)"
bash "$H/rows04.sh"
