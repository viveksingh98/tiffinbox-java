#!/bin/bash
# stale03.sh WEBLOG CORECAPTURE — BLOCK item 5: readers that would carry a stale form of what unit 03 names. Counts, titles and names only.
#  (a) Course 11's S11.21 bean-check table (_builders/s1checks11.py U02_CENSUS) beside this receipt's census (the reference row);
#  (b) the S1 brief's Unit 03 numbers (PRE-BOUNDARY, the probe's tree) beside this receipt's capture, one row per number: EQUAL / MOVED /
#      not in this capture (each brief figure is first found in the brief's own text, so a figure the brief no longer carries says so);
#  (c) the units unit 03 calls back BY TITLE (Course 6 U28, Course 7 U39, Course 8 U07 / U18 / U21, Course 9 U10 / U21): each script's title
#      line, its lines naming the slice, and its spoken lines (blockquotes) carrying a bean count - a LIVE count of another course's tree;
#  (d) the factory's Course 11 tools naming unit 03's probe package or folder (read only).
set -u; R=$(cd "$(dirname "$0")/../.." && pwd); cd "$R"; log=$1 core=$2
C11="${C11_DIR:-/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps}"
LV="$(dirname "$C11")"
T="${FACTORY_TOOLS:-$HOME/Desktop/PromptVidya-Automation}"
echo "(a) _builders/s1checks11.py U02_CENSUS (CENSUS_BY_TREE['u02-bf2f8d8']) vs this receipt's census:"
python3 -I - "$C11/_builders/s1checks11.py" "$log" <<'PY'
import re, sys
src = open(sys.argv[1]).read(); log = open(sys.argv[2], errors="replace").read()
tab = eval(re.search(r"^U02_CENSUS = (\{.*\})$", src, re.M).group(1))
for cls, (b, t) in sorted(tab.items()):
    m = re.search(r"^CENSUS class=\S+\." + cls + r" ctx#\d+ (?:NEW|reused) beans=(\d+) tiffinbox=(\d+)", log, re.M)
    got = f"{m.group(1)} / {m.group(2)}" if m else "not in this run"
    print(f"    {cls}: table {b} / {t} · this census {got} · {'EQUAL' if m and (int(m.group(1)), int(m.group(2))) == (b, t) else ('STALE' if m else 'not compared')}")
m = re.search(r"^CENSUS class=\S+\.ProbeEnvMockTest ctx#\d+ NEW beans=(\d+) tiffinbox=(\d+)", log, re.M)
print(f"    the MOCK reference row (ProbeEnvMockTest, unit 01's probe): in the table {'yes' if 'ProbeEnvMockTest' in tab else 'no (a labelled probe, no anchor class)'} · this census {m.group(1) + ' / ' + m.group(2) if m else '?'}")
PY
echo "(b) the S1 brief's Unit 03 figures (pre-boundary) vs this receipt's core capture:"
python3 -I - "$C11/_briefs/UNIT-BRIEFS-S1-SPRING-TEST-CONTEXT.md" "$core" <<'PY'
import re, sys
b = open(sys.argv[1], encoding="utf-8").read(); c = open(sys.argv[2], encoding="utf-8").read()
u3 = b[b.index("## Unit 03 "):b.index("## Unit 04 ")]
def blk(name):
    m = re.search(r"^  " + name + r" \([^)]*\): .*?(?=^  \w+ \([^)]*\): |^  the witness|^== |\Z)", c, re.M | re.S)
    return m.group(0) if m else ""
rows = [  # label, the brief's own text (must be found in its Unit 03), class block, regex on the block, expected form
 ("@WebMvcTest beans (TiffinBox's) - the tree's own TiffinBoxWebTest", r"\*\*250 \(21\)\*\*", "TiffinBoxWebTest", r"beans (\d+) · TiffinBox's \(com\.tiffinbox\) (\d+)", "250 (21)"),
 ("@WebMvcTest imports in its key - the tree's own", r"23 auto-configurations in its key", "TiffinBoxWebTest", r"imports in its key: (\d+)", "23"),
 ("@WebMvcTest conditions - the tree's own", r"Web 78/35", "TiffinBoxWebTest", r"conditions: positive (\d+) · negative (\d+)", "78/35"),
 ("@DataJpaTest beans", r"\*\*104 \(4\)\*\*", "ProbeDataJpaTest", r"beans (\d+) · TiffinBox's \(com\.tiffinbox\) (\d+)", "104 (4)"),
 ("@DataJpaTest imports", r"104 \(4\)\*\*, 13", "ProbeDataJpaTest", r"imports in its key: (\d+)", "13"),
 ("@DataJpaTest conditions", r"Jpa 35/21", "ProbeDataJpaTest", r"conditions: positive (\d+) · negative (\d+)", "35/21"),
 ("@DataJdbcTest beans", r"\*\*87 \(3\)\*\*", "ProbeDataJdbcTest", r"beans (\d+) · TiffinBox's \(com\.tiffinbox\) (\d+)", "87 (3)"),
 ("@DataJdbcTest imports", r"87 \(3\)\*\*, 11", "ProbeDataJdbcTest", r"imports in its key: (\d+)", "11"),
 ("@DataJdbcTest conditions", r"Jdbc 35/19", "ProbeDataJdbcTest", r"conditions: positive (\d+) · negative (\d+)", "35/19"),
 ("@JsonTest beans", r"\*\*41 \(1\)\*\*", "ProbeJsonTest", r"beans (\d+) · TiffinBox's \(com\.tiffinbox\) (\d+)", "41 (1)"),
 ("@JsonTest imports", r"41 \(1\)\*\*, 3", "ProbeJsonTest", r"imports in its key: (\d+)", "3"),
 ("@JsonTest conditions", r"Json 12/1", "ProbeJsonTest", r"conditions: positive (\d+) · negative (\d+)", "12/1"),
 ("@RestClientTest beans", r"\*\*50 \(1\)\*\*", "ProbeRestClientTest", r"beans (\d+) · TiffinBox's \(com\.tiffinbox\) (\d+)", "50 (1)"),
 ("@DataRedisTest beans", r"\*\*39 \(0\)\*\*", "ProbeDataRedisTest", r"beans (\d+) · TiffinBox's \(com\.tiffinbox\) (\d+)", "39 (0)"),
 ("@DataRedisTest imports", r"39 \(0\)\*\*, 5", "ProbeDataRedisTest", r"imports in its key: (\d+)", "5"),
 ("@DataRedisTest conditions", r"Redis 15/4", "ProbeDataRedisTest", r"conditions: positive (\d+) · negative (\d+)", "15/4"),
 ("@RestClientTest CacheManager cell", r"RestClient not measured", "ProbeRestClientTest", r"CacheManager=(\d+)", "not measured"),
 ("@DataMongoTest bare", r"not measured — ev03", "ProbeDataMongoTest", r"(ctx#\d+ NEW · beans \d+|context: FAILED to load)", "not measured"),
 ("@DataElasticsearchTest bare", r"not measured — ev03", "ProbeDataElasticsearchTest", r"(ctx#\d+ NEW · beans \d+|context: FAILED to load)", "not measured"),
 ("@WebMvcTest BARE (no row in the brief: BLUE read, not run)", r"ev03 measures the bare `@WebMvcTest`", "ProbeWebMvcBareTest", r"(ctx#\d+ NEW · beans \d+|context: FAILED to load)", "not measured"),
 ("the Redis stand-in port", r"127\.0\.0\.1:22599, never bound", "ProbeDataRedisTest", r"listeners on (22129) before the call \(lsof\): 0", "22599"),
]
for label, brx, cls, crx, exp in rows:
    inb = re.search(brx, u3) is not None
    m = re.search(crx, blk(cls), re.M)
    if not m: got = "not in this capture"
    elif len(m.groups()) == 2 and "beans" in crx: got = f"{m.group(1)} ({m.group(2)})"
    elif len(m.groups()) == 2: got = f"{m.group(1)}/{m.group(2)}"
    else: got = m.group(1).replace("context: FAILED to load", "FAILED to load")
    verdict = "EQUAL" if got == exp else ("MOVED" if m else "?")
    print(f"    {label}: brief '{exp}' ({'found in the brief' if inb else 'NOT FOUND in the brief'}) · this capture '{got}' · {verdict}")
PY
echo "(c) the units unit 03 calls back BY TITLE (read only; a spoken line = a '> \"' blockquote of the script):"
for f in spring-web-mvc/scripts-and-decks/28-testing-the-web-layer.md:@WebMvcTest data-jpa-hibernate/scripts-and-decks/39-capstone-tiffinbox-on-postgres.md:@DataJpaTest \
         spring-data-beyond-jpa/scripts-and-decks/07-testing-the-jdbc-layer.md:@DataJdbcTest spring-data-beyond-jpa/scripts-and-decks/18-mongodb-documents-not-rows.md:@DataMongoTest \
         spring-data-beyond-jpa/scripts-and-decks/21-full-text-search-the-analyzer-explained.md:@DataElasticsearchTest rest-apis-done-right/scripts-and-decks/10-code-generation-from-the-contract.md:MockRestServiceServer \
         rest-apis-done-right/scripts-and-decks/21-timeouts-and-retries-from-the-callers-side.md:MockRestServiceServer; do
  s=${f%%:*} a=${f##*:}; p="$LV/$s"
  if [ -f "$p" ]; then echo "    $s: title \"$(/usr/bin/grep -m1 '^# ' "$p" | sed 's/^# //')\" · lines naming ${a#@} (with or without the @): $(/usr/bin/grep -c -- "${a#@}" "$p") · spoken lines with a bean count: $(/usr/bin/grep -E '^> "' "$p" | /usr/bin/grep -ciE '[0-9a-z-]+ beans')"
  else echo "    $s: NOT FOUND"; fi; done
C6="$LV/spring-web-mvc/scripts-and-decks/28-testing-the-web-layer.md"
echo "    Course 6 U28 :94, its LIVE line, byte-exact (Course 6's tree, Boot 4.1.1, no security - never this tree's number): \"$(sed -n 94p "$C6" | /usr/bin/grep -o 'the slice holds a hundred and thirty beans, seven of them TiffinBox'"'"'s, on Boot four point one, here')\""
echo "(d) the factory's Course 11 tools naming probe03 / c11-unit03 (read only): $(cd "$T" 2>/dev/null && /usr/bin/grep -lE 'probe03|c11-unit03' *11*.py 2>/dev/null | paste -sd' ' -)(empty = none)"
