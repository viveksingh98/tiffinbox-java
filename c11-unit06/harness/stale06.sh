#!/bin/bash
# stale06.sh — BLOCK ev06 item 6: readers that would carry a stale form of what unit 06 names. Titles, LIVE flags, file:line numbers and counts;
# a LIVE line is printed only byte-exact, as its own course's (never paraphrased).
#  (a) Course 5 (spring-boot) U16 "A Dockerfile You Control", U17 "Docker Compose for Development": title line, LIVE = the factory's
#      upload_state_java5.json holds a video id for the unit (read only, no id printed), the lines naming docker ps / inspect / logs / rm / volume;
#  (b) Course 7 (data-jpa-hibernate) U39 :161 - the Ryuk sentence, re-read byte-exact (the phrase found on that line, as Course 7's own);
#  (c) Course 8 (spring-data-beyond-jpa): every unit script naming Testcontainers, Ryuk or a docker ps / rm / inspect / logs command;
#  (d) the anchor's own README: its Ryuk paragraph (what it says a killed JVM leaves) beside K1.
set -u; R=$(cd "$(dirname "$0")/../.." && pwd); cd "$R"
LV="/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek"
T="${FACTORY_TOOLS:-$HOME/Desktop/PromptVidya-Automation}"
python3 -I - "$LV" "$T" <<'PY'
import glob, hashlib, json, os, re, sys
lv, t = sys.argv[1], sys.argv[2]
def up(n):
    try: return json.load(open(os.path.join(t, f"upload_state_java{n}.json")))
    except Exception as e: print(f"    upload_state_java{n}.json could not be read: {type(e).__name__} - LIVE not known"); return None
def live(st, k): return "?" if st is None else ("yes" if isinstance(st.get(k), dict) and st[k].get("video_id") else "no")
def head(f): return open(f, encoding="utf-8").read().splitlines()
CMD = re.compile(r"docker (ps|inspect|logs|rm|volume)|compose down|\bvolumes?\b", re.I)
print("(a) Course 5 (spring-boot) - called back BY TITLE:")
s5 = up(5)
for n in ("16", "17"):
    f = sorted(glob.glob(os.path.join(lv, "spring-boot/scripts-and-decks", n + "-*.md")))[0]; L = head(f)
    hits = [str(i + 1) for i, l in enumerate(L) if CMD.search(l)]
    print(f"    U{n}: spring-boot/scripts-and-decks/{os.path.basename(f)} · title line: {L[0]} · LIVE {live(s5, n)} · md5 {hashlib.md5(open(f, 'rb').read()).hexdigest()[:8]}… · lines naming a docker command or a volume: {len(hits)} ({' '.join(':' + h for h in hits[:12])})")
print("(b) Course 7 (data-jpa-hibernate) U39 :161 - the Ryuk sentence:")
s7 = up(7); f = sorted(glob.glob(os.path.join(lv, "data-jpa-hibernate/scripts-and-decks", "39-*.md")))[0]; L = head(f)
ph = "one that switches Ryuk, the cleanup container, off"
print(f"    U39: data-jpa-hibernate/scripts-and-decks/{os.path.basename(f)} · LIVE {live(s7, '39')} · :161 carries, byte-exact: {ph if ph in L[160] else 'NOT FOUND'}")
print(f"    U39 lines naming Ryuk: {' '.join(':' + str(i + 1) for i, l in enumerate(L) if 'Ryuk' in l)}")
print("(c) Course 8 (spring-data-beyond-jpa) - unit scripts naming Testcontainers, Ryuk or docker ps / rm / inspect / logs (called back by TITLE):")
s8 = up(8); rx = re.compile(r"Testcontainers|Ryuk|docker (ps|rm|inspect|logs)")
for f in sorted(glob.glob(os.path.join(lv, "spring-data-beyond-jpa/scripts-and-decks", "[0-9][0-9]-*.md"))):
    L = head(f); h = [i + 1 for i, l in enumerate(L) if rx.search(l)]
    if h:
        n = os.path.basename(f)[:2]
        print(f"    U{n}: {L[0]} · LIVE {live(s8, n)} · lines {len(h)} · Ryuk lines {sum(1 for l in L if 'Ryuk' in l)} · docker ps/rm/inspect/logs lines {sum(1 for l in L if re.search(r'docker (ps|rm|inspect|logs)', l))}")
print("(d) the anchor's README (../c11-tiffinbox/README.md), its Ryuk paragraph:")
L = head("c11-tiffinbox/README.md")
for i, l in enumerate(L):
    if "Ryuk" in l: print(f"    :{i + 1} names Ryuk")
k = [i + 1 for i, l in enumerate(L) if "a test JVM killed by force leaves its container" in l]
print(f"    'a test JVM killed by force leaves its container' at: {' '.join(':' + str(x) for x in k) or 'none'} - agrees with K1 (the leftover listed by label, removed by docker rm -fv with its volume) only if K1's capture shows it")
PY
