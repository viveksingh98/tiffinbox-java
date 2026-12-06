"""c10-unit28/harness/scan28.py — S4-a v2 (S10.104 / R.691) BY HAND over every file the unit files or commits, PLANTS FIRST.
  python3 -I -B scan27.py S4A_V2_PY SECRETS_DIR|- LISTFILE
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
            if f in ("sec-issuer", "sec-issuer-web", "issuer-user-pw", "admin-pw", "asha-pw", "sec-rs", "client-secret", "password", "shutdown-token", "remember-me-key", "asha", "ravi"):   # the issuer's two client secrets + Boot's user password, Keycloak's admin / user passwords, tiffinbox-rs's secret, TiffinBox's config tree
                if len(s) >= 8: vals.add(s)
                if s.startswith("{noop}") and len(s) > 14: vals.add(s[6:])
                if f == "sec-rs": real["client_secret"] = s
                if f == "asha-pw": real["password"] = s
            elif f == "ids.code":   # every token and generated secret the harness read, one per line
                for v in s.split():
                    if len(v) >= 8: vals.add(v)
            elif f.endswith(".json"):
                try: d = json.loads(s)
                except Exception: continue
                if isinstance(d, dict):
                    for k in ("access_token", "refresh_token", "id_token"):
                        if isinstance(d.get(k), str) and len(d[k]) >= 8: vals.add(d[k]); real.setdefault(k, d[k])
            elif f.endswith(".hdr") or f == "csrf.hdr":
                w = s.split()[-1] if s.split() else ""
                if len(w) >= 8: vals.add(w)
            elif f.endswith((".at", ".rt", ".it", ".code", ".verifier", ".ver")) or f == "csrf" or ("." not in f and s.count(".") == 2 and len(s) > 40):   # token / code / verifier files (the issuer's refresh token is opaque: no dots)
                if len(s) >= 8: vals.add(s)
    # the decoded parts of every token: sub / jti / sid values and the kid (unit 28 has NO on-screen exemption)
    import base64
    for v in list(vals):
        if v.count(".") == 2:
            for part in v.split(".")[:2]:
                try: d = json.loads(base64.urlsafe_b64decode(part + "=" * (-len(part) % 4)))
                except Exception: continue
                for k in ("sub", "jti", "sid", "kid", "session_state"):
                    if isinstance(d.get(k), str) and len(d[k]) >= 8 and d[k] != "tiffinbox-batch": vals.add(d[k])   # SAS sets sub = the client id (a public name, printed by name)
    lines = {
      "real-bearer": "Authorization: Bearer " + real.get("access_token", ""), "real-access-token-field": '"access_token":"' + real.get("access_token", "") + '"',
      "real-jwt-bare": real.get("access_token", ""), "real-client-secret-yaml": "client-secret: " + real.get("client_secret", ""),
      "real-client-secret-form": "client_secret=" + real.get("client_secret", ""),
      "real-refresh-token-field": '"refresh_token":"' + real.get("refresh_token", "") + '"', "real-password-form": "password=" + real.get("password", ""),
    }
    miss = [k for k, v in lines.items() if not hits(v)]
    gap = "spring.security.oauth2.authorizationserver.client.batch.registration.client-secret={noop}" + real.get("client_secret", "")
    print("known v2 gap, NOT counted (a tools-lane row): the issuer's own secret property form with the {noop} prefix and a run value — v2 %s" % ("refuses it" if hits(gap) else "PASSES it"))
    absent = [k for k in ("access_token", "refresh_token", "client_secret", "password") if k not in real]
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
print(f"files scanned: {n} · lines carrying the anchor's shutdown-token placeholder (passed by name): {passed} · hits: {h}")
sys.exit(0 if (ok and h == 0) else 1)
