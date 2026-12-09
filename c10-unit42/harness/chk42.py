#!/usr/bin/env python3
"""chk42.py — Course 10 unit 42's checks over its own captures and README (run by receipts.sh after the captures exist). Each check names the
capture it reads and a regex one line of it must match (MULTILINE). Then each check's PLANT: the capture text with the matching line(s)
replaced by "PLANTED" - the check must go red on it (a check that cannot fail is reported as BROKEN). usage: chk42.py UNITDIR"""
import re, sys
u = sys.argv[1]
def rd(n):
    try: return open(f"{u}/{n}", encoding="utf-8").read()
    except OSError: return ""
F = {k: rd(f".r-{k}.out") for k in ("build", "core", "exercise", "scan")}; F["README"] = rd("README.md"); F["HREADME"] = rd("harness/README.md")
TOK = r"<masked: equals this run's shutdown-token file: yes, 32 chars>"
MASK = r'"\*\*\*\*\*\*" \(Boot\'s mask\)'
C = [
 ("anchor-tree", "build", r"^the anchor: HEAD:c10-tiffinbox 46ea239e \(unit 42 does not edit it\) · ta = c10-tiffinbox byte for byte \(target/ aside\): yes$"),
 ("copy-one-file", "build", r"^THE LABELLED HARNESS COPY tp vs ta: files differing 1 · files it adds: ProbeS7Env\.java · ProbeS7Env\.java = harness/ProbeS7Env\.java byte for byte: yes"),
 ("copy-switches", "build", r"^ProbeS7Env's switches \(start properties, each off by default\): probe\.s7\.env=authenticated probe\.s7\.boom=on · its only route: /probe42/boom · the anchor's main source holds that route: 0 files$"),
 ("builds-offline", "build", r"^build labelled-copy: exit 0 · Downloading 0 · BUILD SUCCESS$"),
 ("J1-404-json", "core", r"^== J1 (?:.*\n)*?  GET /no-such-route as Asha Accept application/json -> 404 · application/problem\+json · keys detail,instance,status,title "),
 ("J1-404-browser", "core", r"^== J1 (?:.*\n)*?  GET /no-such-route as Asha Accept text/html -> 404 · application/problem\+json · keys detail,instance,status,title "),
 ("J2-ravi-403", "core", r"^== J2 (?:.*\n)*?  GET /actuator/env/tiffinbox\.shutdown-token as Ravi\(Basic\) -> 403 · keys error,path,status,timestamp$"),
 ("J2-asha-1f-totp", "core", r"^== J2 (?:.*\n)*?  GET /actuator/env/tiffinbox\.shutdown-token as Asha\(Basic\) -> 302 · Location: http://<host>/login/totp\?factor\.type=totp&factor\.reason=missing"),
 ("J2-asha-2f-token", "core", r"^== J2 (?:.*\n)*?  GET /actuator/env/tiffinbox\.shutdown-token as Asha\(two factors, session\) -> 200 · .* · value " + re.escape("<masked: equals this run's shutdown-token file: yes, 32 chars>")),
 ("J3-copy-chain", "core", r"^== J3 (?:.*\n)*?  chain \[Or \[PathPattern \[/actuator/env/\*\*\]\]\]: 12 filters\n  chain \[any request\]: 29 filters$"),
 ("J3-ravi-reads", "core", r"^== J3 (?:.*\n)*?  GET /actuator/env/tiffinbox\.shutdown-token as Ravi\(Basic\) -> 200 · .* · value " + re.escape("<masked: equals this run's shutdown-token file: yes, 32 chars>")),
 ("J3-control-clear", "core", r"^== J3 (?:.*\n)*?  GET /actuator/env/tiffinbox\.port as Ravi\(Basic\) -> 200 · property\.source commandLineArgs · value value 2181\d "),
 ("J4-ravi-masked", "core", r"^== J4 (?:.*\n)*?  GET /actuator/env/tiffinbox\.shutdown-token as Ravi\(Basic\) -> 200 · .* · value " + MASK),
 ("J4-control-masked", "core", r"^== J4 (?:.*\n)*?  GET /actuator/env/tiffinbox\.port as Ravi\(Basic\) -> 200 · .* · value " + MASK),
 ("J4-asha-clear", "core", r"^== J4 (?:.*\n)*?  GET /actuator/env/tiffinbox\.shutdown-token as Asha\(Basic\) -> 200 · .* · value " + re.escape("<masked: equals this run's shutdown-token file: yes, 32 chars>")),
 ("J5-boot-4-keys", "core", r"^== J5 (?:.*\n)*?  GET /probe42/boom as Asha Accept application/json -> 500 · application/json · keys error,path,status,timestamp "),
 ("J5-page", "core", r"^== J5 (?:.*\n)*?  GET /probe42/boom as Asha Accept text/html -> 500 · text/html;charset=UTF-8 · \d+ bytes · title 'Something broke · TiffinBox'"),
 ("J6-unchanged", "core", r"^== J6 (?:.*\n)*?  GET /probe42/boom as Asha Accept application/json -> 500 · application/json · keys error,path,status,timestamp "),
 ("J6-log-plant-hits", "core", r"^  PLANT \(jvm\.log \+ 1 planted line\): grep -F 'server\.error' [1-9]\d* · grep -E 'server\\\.error\|deprecat' [1-9]\d*$"),
 ("J7-message-trace", "core", r"^== J7 (?:.*\n)*?  GET /probe42/boom as Asha Accept application/json -> 500 · application/json · keys error,message,path,status,timestamp,trace .* trace: \d+ lines"),
 ("P-provider", "core", r"^== P (?:.*\n)*?  ProviderManager TRACE lines in full\.log: [1-9]"),
 ("lane-left-0", "core", r"^JVMs of this lane left: 0$"),
]
for sh in ("bash", "zsh"):
    C += [
     (f"ex-{sh}-broken-fail", "exercise", rf"^{sh} broken: rc 1 · FAIL \( Ravi: 200 · " + re.escape("<masked: equals this run's shutdown-token file: yes, 32 chars>") + r" · Asha: 200 · <masked: equals this run's shutdown-token file: yes, 32 chars> \)$"),
     (f"ex-{sh}-solution-pass", "exercise", rf"^{sh} solution: rc 0 · PASS \( Ravi: 200 · " + MASK + r" · Asha: 200 · <masked: equals this run's shutdown-token file: yes, 32 chars> \)$"),
     (f"ex-{sh}-oldkeys-refused", "exercise", rf"^{sh} wrong-oldkeys: rc 1 · FAIL .* ; REFUSED BY NAME: server\.error\.include-\* are Boot 3's names"),
     (f"ex-{sh}-noexposure-refused", "exercise", rf"^{sh} wrong-noexposure: rc 1 · FAIL .* ; REFUSED BY NAME: env deleted from the exposure"),
     (f"ex-{sh}-nearmiss-fail", "exercise", rf"^{sh} plant-nearmiss: rc 1 · FAIL \( Ravi: 200 · " + MASK + r" · Asha: 200 · " + MASK + r" \)$"),
    ]
C += [
 ("scan-clean", "scan", r"^files scanned: 5 · CLEAN .* · plants hit 2 of 2$"),
 ("readme-first-line", "README", r"\A# Course 10 · Unit 42 — Information Leaks"),
 ("harness-first-line", "HREADME", r"\AHARNESS — a copy TiffinBox does not ship: one chain line that asks only for a signed-in user on /actuator/env/\*\*$"),
 ("readme-timing-dropped", "README", r"timing is not measured here"),
]
bad = broken = 0
for name, src, rx in C:
    t = F[src]; r = re.compile(rx, re.M)
    ok = bool(r.search(t))
    planted = r.sub("PLANTED", t) if ok else t
    pl = not r.search(planted)
    bad += not ok; broken += not pl
    print(f"{'ok ' if ok else 'RED'} {name} ({src}) · plant: {'red' if pl else 'NOT RED - BROKEN'}")
m = re.search(r"Exercise card \((\d+) words, `wc -w`\):\*\* \"([^\"]+)\"", F["README"])
wc = len(m.group(2).split()) if m else -1
okc = m is not None and wc == int(m.group(1)) and wc <= 25
print(f"{'ok ' if okc else 'RED'} card-words: {wc} (≤ 25 and = the README's own count; plant: + 26 words -> {'red' if wc + 26 > 25 else 'NOT RED'})")
notes = re.search(r"^## Notes for the script writer\n(.*?)(?=^## )", F["README"], re.M | re.S)
n = notes.group(1) if notes else ""
dw = len(re.findall(r"\b(seconds?|minutes?|hours?|days?|weeks?|years?|slower|faster|ms|milliseconds?)\b", n, re.I))
print(f"{'ok ' if notes and dw == 0 else 'RED'} notes-duration-words: {dw} in {len(n.splitlines())} lines (plant: 'slower' appended -> {'red' if re.search(r'slower', n + ' slower') else 'NOT RED'})")
pair = re.compile(r"TiffinBox[^.\n]*\b(read|reads|leak|leaks|leaked)\b[^.\n]*\btoken\b", re.I)
pairs = [l for l in n.splitlines() if pair.search(l) and not re.search(r"\bcopy\b", l, re.I)]
print(f"{'ok ' if notes and not pairs else 'RED'} no 'TiffinBox … read / leaked the token' line without the copy's label: {len(pairs)} (plant: 'TiffinBox leaks the token.' -> {'red' if pair.search('TiffinBox leaks the token.') else 'NOT RED'})")
bad += (not okc) + (not notes or dw != 0) + bool(pairs)
print(f"checks {len(C) + 3} · red {bad} · plants not red {broken}")
sys.exit(1 if bad or broken else 0)
