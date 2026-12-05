#!/usr/bin/env python3
"""c10-unit24/harness/jshape24.py — the SHAPE of a token response / a JWT / the key set (the probe's jshape.py + the key-set and diff reads of
its u24.sh). Prints names, lengths and the non-secret values (alg, typ, iss, aud, azp, client_id, scope, preferred_username, exp - iat);
NEVER a token, a kid, a sub / jti value, an address claim's value.
  python3 -I -B jshape24.py FILE [label]                 FILE = a token JSON or a bare JWT
  python3 -I -B jshape24.py --keys JWKS JWT CERT_OUT     the key set's shape; the JWT's kid matched; the sig key's x5c written to CERT_OUT
  python3 -I -B jshape24.py --diff JWT_A JWT_B           the decoded claims that differ (names; iss/azp values only), header and signature equal?"""
import base64, json, sys

def b64d(s): return base64.urlsafe_b64decode(s + "=" * (-len(s) % 4))
SAFEC = ("iss", "aud", "azp", "client_id", "typ", "scope", "preferred_username")
SHOWDIFF = ("iss", "azp")

def jwt(t, name):
    ps = t.split(".")
    if len(ps) != 3: print(f"  {name}: not a 3-part JWT (parts={len(ps)}, length={len(t)})"); return
    h = json.loads(b64d(ps[0])); c = json.loads(b64d(ps[1]))
    hs = {k: (h[k] if k in ("alg", "typ") else f"<{len(str(h[k]))}>") for k in sorted(h)}
    vals = {k: (" ".join(sorted(c[k].split())) if k == "scope" else c[k]) for k in SAFEC if k in c}   # scope sorted: Keycloak's order varies per start
    life = c["exp"] - c["iat"] if "exp" in c and "iat" in c else None
    print(f"  {name}: 3 parts lengths={[len(x) for x in ps]} header={hs} claims({len(c)})={sorted(c)}")
    print(f"  {name}: values={vals} exp-iat={life} person-claims={sorted(k for k in ('sid','nonce','session_state','email','given_name','family_name','name') if k in c)}")

if sys.argv[1] == "--keys":
    k = json.load(open(sys.argv[2]))["keys"]; t = open(sys.argv[3]).read().strip()
    print(f"  keys: {len(k)} " + " ".join(sorted(f"[kty={x['kty']} alg={x.get('alg')} use={x.get('use')} kid=<{len(x['kid'])}> n=<{len(x.get('n',''))}> x5c={'x5c' in x}]" for x in k))
          + f" private-parts={[p for x in k for p in ('d','p','q','dp','dq','qi') if p in x]}")
    h = json.loads(b64d(t.split(".")[0])); m = [x for x in k if x["kid"] == h["kid"]]
    print(f"  token 1: header kid matches a key set entry: {bool(m)} (that entry: use={m[0].get('use') if m else None} alg={m[0].get('alg') if m else None}); signature bytes={len(b64d(t.split('.')[2]))}")
    sig = [x for x in k if x.get("use") == "sig" and x.get("alg") == "RS256"][0]
    open(sys.argv[4], "w").write("-----BEGIN CERTIFICATE-----\n" + sig["x5c"][0] + "\n-----END CERTIFICATE-----\n")
elif sys.argv[1] == "--diff":
    a, b = (open(f).read().strip().split(".") for f in sys.argv[2:4])
    ca, cb = json.loads(b64d(a[1])), json.loads(b64d(b[1]))
    diff = sorted(k for k in set(ca) | set(cb) if ca.get(k) != cb.get(k))
    vary = [k for k in diff if k not in SHOWDIFF]
    print(f"claims that differ: {[k for k in diff if k in SHOWDIFF]}" + "".join(f" {k}: {ca.get(k)} -> {cb.get(k)}" for k in diff if k in SHOWDIFF)
          + f" · every other differing claim is a per-request id or time (jti / iat / exp; values never printed): {set(vary) <= {'jti', 'iat', 'exp'}}"
          + f" · header equal: {a[0] == b[0]} · signature equal: {a[2] == b[2]}")
else:
    raw = open(sys.argv[1]).read().strip(); label = sys.argv[2] if len(sys.argv) > 2 else ""
    if raw.startswith("{"):
        d = json.loads(raw)
        print(f"{label} response names={sorted(d)} " + " ".join(f"{k}={' '.join(sorted(str(d[k]).split())) if k == 'scope' else d[k]}" for k in ("token_type", "expires_in", "refresh_expires_in", "scope", "error", "error_description") if k in d))
        for k in ("access_token", "refresh_token", "id_token"):
            if k in d: jwt(d[k], f"{label.strip()} {k}".strip())
    else:
        jwt(raw, label or "token")
