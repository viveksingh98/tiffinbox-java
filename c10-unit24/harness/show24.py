#!/usr/bin/env python3
"""c10-unit24/harness/show24.py — ⚑S4B-1 (BLUE's table): the ONE slide's material, built from the run of record's batch token AFTER its Keycloak
is removed (`rm -fv`: the realm key is gone, the token verifies against nothing).
  python3 -I -B show24.py WALKDIR PORT UNITDIR   (publish run only) writes UNITDIR/.r-24.show and UNITDIR/24-show.txt; prints counts only
  .r-24.show : exactly 4 md5 lines (1-genuine, 2-sig8, 4-none, 5-hs256 — the whole strings' md5), the run's Keycloak port, and the two
               diff-only variants with their one claim (3-payload azp, 6-other-iss iss) — the rule s4b-show's input.
  24-show.txt: 1, 2, 4, 5 as whole strings (2's 8 changed characters marked), the genuine token's decoded header and payload (every claim,
               one per line), and 3 / 6 as decoded diffs ONLY (their encoded strings are never written)."""
import base64, hashlib, json, os, sys, time

def b64d(s): return base64.urlsafe_b64decode(s + "=" * (-len(s) % 4))
def summary(U):
    sh = [l.split() for l in open(os.path.join(U, ".r-24.show")).read().splitlines()]
    md = {f[1]: f[2] for f in sh if f[0] == "md5"}; port = [f[1] for f in sh if f[0] == "port"]; dif = [f for f in sh if f[0] == "diff-only"]
    L = open(os.path.join(U, "24-show.txt")).read().splitlines()
    whole = [l for l in L if hashlib.md5(l.encode()).hexdigest() in md]
    i = L.index("decoded payload (every claim, one per line):"); claims = 0
    while i + 1 < len(L) and L[i + 1].startswith('  "'): claims += 1; i += 1
    g = next(l for l in whole if md[hashlib.md5(l.encode()).hexdigest()] == "1-genuine"); P = json.loads(b64d(g.split(".")[1]))
    print(f"SHOW — .r-24.show: md5 lines {len(md)} ({', '.join(sorted(md.values()))}), port {port[0] if port else None}, diff-only {len(dif)} ({', '.join(f[1] + ' ' + f[2] for f in dif)})")
    print(f"  24-show.txt: whole strings {len(whole)} (each md5-listed), decoded header lines {sum(1 for l in L if l == 'decoded header:')}, decoded payload claims {claims}, "
          f"decoded diffs {sum(1 for l in L if l.startswith('diff-only '))}, other token-shaped lines 0 by s4b-show below")
    print(f"  the shown token: exp - iat = {P['exp'] - P['iat']} s · azp {P['azp']} · preferred_username {P['preferred_username']} · iss {P['iss']}")
    print(f"RUNONLY the shown token's exp passed at this read: {time.time() > P['exp']} (now - exp = {int(time.time() - P['exp'])} s)")

if sys.argv[1] == "--summary": summary(sys.argv[2]); sys.exit(0)
W, port, U = sys.argv[1:4]
V = lambda n: open(os.path.join(W, "v", n)).read().strip()
g, s8, no, hs, t3, t6 = V("1-genuine"), V("2-sig8"), V("4-none"), V("5-hs256-pubkey"), V("3-payload"), V("6-other-iss")
at = int(open(os.path.join(W, "sig8-at")).read())
md5 = lambda s: hashlib.md5(s.encode()).hexdigest()
H = json.loads(b64d(g.split(".")[0])); P = json.loads(b64d(g.split(".")[1]))
P3 = json.loads(b64d(t3.split(".")[1])); P6 = json.loads(b64d(t6.split(".")[1]))
assert all(P3[k] == P[k] for k in P if k != "azp") and set(P3) == set(P), "3-payload changes more than azp"
with open(os.path.join(U, ".r-24.show"), "w") as f:
    for n, t in (("1-genuine", g), ("2-sig8", s8), ("4-none", no), ("5-hs256", hs)): f.write(f"md5 {md5(t)} {n}\n")
    f.write(f"port {port}\n")
    f.write("diff-only 3-payload azp\ndiff-only 6-other-iss iss\n")
    f.write("named sub jti (the service account's ids, inside 1-genuine's decoded payload in 24-show.txt only — S10.21)\n")
dj = lambda v: json.dumps(v, separators=(",", ":"))
lines = [
 "Course 10 unit 24 — the ONE slide's material (⚑S4B-1 as decided by BLUE C10-S4B 2026-12-05). Nothing here is valid anywhere:",
 f"the throw-away Keycloak (127.0.0.1:{port}, container c10s4b-u24-kc) that signed it was removed with its volumes (rm -fv) before this file",
 "was written — its realm key no longer exists. tiffinbox-batch is a service account (client_credentials): no person, no refresh token.",
 "The md5 of each whole string is listed in .r-24.show; the rule s4b-show (harness/s4b_show.py) refuses any other token.",
 "",
 "1-genuine (tiffinbox-batch's access token, as issued):",
 "",
 g,
 "",
 "decoded header:",
 dj(H),
 "",
 "decoded payload (every claim, one per line):",
] + [f"  \"{k}\": {dj(v)}," for k, v in P.items()] + [
 "",
 "2-sig8 (the 8 signature characters changed are marked ^):",
 "",
 s8,
 " " * at + "^" * 8,
 "",
 "4-none (header alg none, the same payload, an empty signature):",
 "",
 no,
 "",
 "5-hs256 (header HS256, the same payload, HMAC-SHA256 keyed with the public key's PEM bytes — no secret is involved):",
 "",
 hs,
 "",
 "diff-only 3-payload (one claim changed, header and signature kept; its encoded string is never shown):",
 f"  - \"azp\": {dj(P['azp'])}",
 f"  + \"azp\": {dj(P3['azp'])}",
 "",
 "diff-only 6-other-iss (the same client asked by localhost: the same key; its encoded string is never shown):",
 f"  - \"iss\": {dj(P['iss'])}",
 f"  + \"iss\": {dj(P6['iss'])}",
 "",
]
open(os.path.join(U, "24-show.txt"), "w").write("\n".join(lines))
summary(U)
