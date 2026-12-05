"""c10-unit23/harness/scan23.py — S4-a v2 (S10.104 / R.691) BY HAND over every file the unit files or commits, PLANTS FIRST.
  python3 -I -B scan23.py S4A_V2_PY SECRETS_DIR|- LISTFILE
1. BLUE's s4a_v2.py (cmp-equal copy beside this file) is executed in a module (its own 23 plants / 23 near misses and knock-out printed by
   NAME); v2 must refuse every plant and flag no near miss.
2. With this run's values still on disk (SECRETS_DIR; '-' when none — the filing scan after the run): REAL lines built from them (a code,
   a verifier, a state, a nonce, a Bearer access token, an id_token field, a password) must each be refused by v2 — the "real lines from
   ev23's own captures before masking" BLUE asked for.
3. Every file in LISTFILE: v2's nine patterns AND every run value (>= 8 chars) as a plain substring. Hits print file:line:pattern —
   never the value. Exit 0 only when 1 and 2 hold and 3 finds nothing."""
import sys, os, io, re, json, contextlib, importlib.util, urllib.parse as up

spec = importlib.util.spec_from_file_location("s4a_v2", sys.argv[1]); mod = importlib.util.module_from_spec(spec)
buf = io.StringIO()
with contextlib.redirect_stdout(buf):
    try: spec.loader.exec_module(mod)
    except SystemExit as e: blue_exit = e.code
    else: blue_exit = 0
V2, PLANTS, NEAR = mod.V2, mod.PLANTS, mod.NEAR
hits = lambda t: sorted(k for k, r in V2.items() if r.search(t))
pm = [k for k, v in PLANTS.items() if not hits(v)]; nf = [k for k, v in NEAR.items() if hits(v)]
summ = [l for l in buf.getvalue().splitlines() if l.startswith("SUMMARY")]
print(f"S4-a v2 ({os.path.basename(sys.argv[1])}): {summ[0] if summ else 'no SUMMARY'} · its exit {blue_exit}")
print(f"plants first: BLUE/RED/probe plants {len(PLANTS)} — refused {len(PLANTS)-len(pm)}; near misses {len(NEAR)} — flagged {len(nf)}")
ok = blue_exit == 0 and not pm and not nf

vals = set(); real = {}
sd = sys.argv[2]
if sd != "-" and os.path.isdir(sd):
    for root, _, files in os.walk(sd):
        for f in files:
            p = os.path.join(root, f)
            try: s = open(p, errors="replace").read().strip()
            except Exception: continue
            if f in ("client-secret", "shutdown-token", "remember-me-key", "asha", "ravi"):   # TiffinBox's config tree + the client secret
                if len(s) >= 8: vals.add(s)
                if f == "client-secret": real["client_secret"] = s
                continue
            if f.endswith((".code", ".verifier", ".challenge", ".state", ".nonce", ".wrongv")) or f in ("asha-pw", "kiran-pw", "admin-pw", "verifier", "code"):
                if f == "ids.code":   # every cookie value and generated secret the harness read, one per line
                    for v in s.split():
                        if len(v) >= 8: vals.add(v)
                    continue
                if len(s) >= 8: vals.add(s)
                ext = f.rsplit(".", 1)[-1]
                if ext in ("code", "verifier", "state", "nonce") and ext not in real: real[ext] = s
                if f in ("asha-pw", "kiran-pw"): real.setdefault("password", s)
            elif f.endswith(".json"):
                try: d = json.loads(s)
                except Exception: continue
                if isinstance(d, dict):
                    for k in ("access_token", "id_token", "refresh_token", "session_state"):
                        if isinstance(d.get(k), str) and len(d[k]) >= 8:
                            vals.add(d[k]); real.setdefault(k, d[k])
            elif f.endswith(".loc"):
                for k, v in up.parse_qs(up.urlsplit(s).query).items():   # units 22-23: every callback, authorize and logout Location
                    if k in ("code", "state", "session_state", "nonce", "code_challenge", "id_token_hint") and len(v[0]) >= 8:
                        vals.add(v[0]); real.setdefault(k, v[0])
            elif f.endswith(".hdr"):
                vals.add(s.split()[-1]) if len(s.split()[-1]) >= 8 else None
    lines = {
      "real-callback-code": "code=" + real.get("code", ""), "real-code-challenge": "code_challenge=" + real.get("code_challenge", ""),
      "real-state": "state=" + real.get("state", ""), "real-nonce": "nonce=" + real.get("nonce", ""),
      "real-bearer": "Authorization: Bearer " + real.get("access_token", ""), "real-access-token-field": '"access_token":"' + real.get("access_token", "") + '"',
      "real-refresh-jwt": real.get("refresh_token", ""), "real-password": "username=asha&password=" + real.get("password", ""),
      "real-client-secret-yaml": "client-secret: " + real.get("client_secret", ""),
    }
    miss = [k for k, v in lines.items() if not hits(v)]
    absent = [k for k in ("code", "code_challenge", "state", "nonce", "access_token", "refresh_token", "password", "client_secret") if k not in real]
    print(f"real lines from this run's values (before masking): {len(lines)} — refused {len(lines)-len(miss)} {('MISSED: '+str(miss)) if miss else ''}"
          f"{(' · values absent: '+str(absent)) if absent else ''} · run values known to the substring scan: {len(vals)}")
    ok = ok and not miss and not absent
else:
    print("real lines: none (no run values on disk — the filing scan); patterns only")

# c10-unit21's rule: ONE placeholder passed by name — the anchor's test property `tiffinbox.shutdown-token=not-the-real-token` (a kebab-case word run, the
# placeholder class S4-a v2 already passes for client-secret; in 30 of the anchor's test files since before Section 4, and in the unit's new
# tests, which copy the anchor's form; unit 22's OAuth2AccountLinkTest too). Only that exact text is removed from a line before the patterns run; the count is printed.
PLACEHOLDER = "tiffinbox.shutdown-token=not-the-real-token"
passed = 0
n = 0; h = 0
for p in open(sys.argv[3]).read().splitlines():
    if not p.strip() or not os.path.isfile(p): continue
    n += 1
    try: t = open(p, errors="replace").read()
    except Exception: continue
    for i, line in enumerate(t.splitlines(), 1):
        if PLACEHOLDER in line: passed += 1; line = line.replace(PLACEHOLDER, "")
        k = hits(line)
        sub = [1 for v in vals if v in line]
        if k or sub:
            h += 1; print(f"  HIT {p}:{i}: {','.join(k)}{' run-value' if sub else ''}")
    for k in ("s4-jwt", "s4-secret-block"):   # the two patterns that span lines
        for m in V2[k].finditer(t):
            if "\n" in m.group(0): h += 1; print(f"  HIT {p}:{t[:m.start()].count(chr(10))+1}: {k} (across lines)")
print(f"files scanned: {n} · lines carrying the anchor's placeholder {PLACEHOLDER!r} passed by name: {passed} · hits: {h}")
sys.exit(0 if (ok and h == 0) else 1)
