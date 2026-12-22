#!/usr/bin/env python3
"""promise26.py - Course 11 unit 26's opening CHECK (EV26 2026-12-22, RULING 105 (2)): Course 10's last lesson, LIVE, promised this course in words.
The quoted line is read off that lesson's script byte for byte (its line number, bytes, md5, the script's md5: each against the value filed here from the
unit brief and the 2026-12-22 read), its words are read as numbers, and set beside this course's registry, parsed with ast. Two PLANTS on scratch copies
of the registry must FAIL: one title removed; one section removed. usage: TRACK=... [T11=...] python3 -I promise26.py ; exit 0 only when the check
passes and both plants fail."""
import ast, hashlib, json, os, re, sys
T = os.environ.get("T11", os.path.expanduser("~/Desktop/PromptVidya-Automation"))
S = os.environ["TRACK"] + "/spring-security-complete/scripts-and-decks/44-whats-next-proving-it-stays-working.md"
SCRIPT_MD5 = "570f76ad"; LINE = 129   # the brief's (UNIT-BRIEFS-S5-CLOSE.md, Unit 26, census): the script's md5 (its first eight), the line
W = {w: i for i, w in enumerate("zero one two three four five six seven eight nine ten".split())}; W.update(twenty=20, thirty=30, forty=40, fifty=50)
def words(x): return sum(W[p] for p in x.split("-"))
raw = open(S, "rb").read(); lines = raw.decode("utf-8").split("\n"); KEY = "The next course on the roadmap is"
at = [i for i, l in enumerate(lines, 1) if KEY in l]; q = lines[at[0] - 1]
ok0 = hashlib.md5(raw).hexdigest().startswith(SCRIPT_MD5) and at == [LINE]
print(f"the promise: Course 10's last script, line {' '.join(map(str, at))} (filed: {LINE}) - the script is the one the brief read: {'yes' if ok0 else 'no'} - the line's bytes {len(q.encode())}, md5 {hashlib.md5(q.encode()).hexdigest()[:8]}")
print("  | " + q)
live = json.load(open(T + "/upload_state_java10.json"))
print(f"  that lesson carries a video id in the upload state: {'yes' if live.get('44', {}).get('video_id') else 'no'}")
m = re.search(r"The next course on the roadmap is (.+?), listed as ([a-z-]+) units in ([a-z-]+) sections\.", q)
name, pu, ps = m.group(1), words(m.group(2)), words(m.group(3))
print(f"  its words, read: course {name!r} - units {m.group(2)!r} = {pu} - sections {m.group(3)!r} = {ps}")
def reg(src):
    v = {}
    for n in ast.parse(src).body:
        if isinstance(n, ast.Assign) and isinstance(n.targets[0], ast.Name) and n.targets[0].id in ("TITLES", "SECTIONS", "PLAYLIST_NAME"): v[n.targets[0].id] = ast.literal_eval(n.value)
    return v
def check(label, src):
    v = reg(src); got = (v["PLAYLIST_NAME"], len(v["TITLES"]), len(v["SECTIONS"])); good = got == (name, pu, ps)
    print(f"CHECK {label}: promised {pu} units, {ps} sections, {name!r} / the registry holds {got[1]} units, {got[2]} sections, {got[0]!r} / {'PASS' if good else 'FAIL'}"); return good
src = open(T + "/java11_series.py", encoding="utf-8").read()
def drop(var, key):   # the registry with one entry of a dict taken out, by the entry's own place in the source
    node = [n for n in ast.parse(src).body if isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") == var][0].value
    k = [i for i, x in enumerate(node.keys) if x.value == key]; assert len(k) == 1; i = k[0]; L = src.split("\n"); a, b = node.keys[i], node.values[i]
    assert a.lineno == b.end_lineno; ln = L[a.lineno - 1].encode(); L[a.lineno - 1] = (ln[:a.col_offset] + re.sub(rb"^\s*,", b"", ln[b.end_col_offset:])).decode(); return "\n".join(L)
a = check("the registry today", src); b = check("PLANT, a scratch registry with the title of unit 25 removed", drop("TITLES", "25")); c = check("PLANT, a scratch registry with section 4 removed", drop("SECTIONS", 4))
sys.exit(0 if ok0 and a and not b and not c else 1)
