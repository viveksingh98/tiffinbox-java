"""c10-unit20/harness/chk20.py — one check per claim of unit 20, each over its masked capture, each shown able to fail.
  check NAME FILE   every check of capture NAME holds in FILE (exit 1 and the failing check's name otherwise)
  selftest OUTDIR   for every check: a planted copy of its capture (the matched text replaced by PLANTED) must turn THAT check red
  numbers OUTDIR    every number the script may say, read off the masked captures, with its capture file and line (never typed)
Usage: python3 -I -B chk20.py check|selftest|numbers ..."""
import re, sys, os

ACC9 = r"\['access_token', 'expires_in', 'id_token', 'not-before-policy', 'refresh_expires_in', 'refresh_token', 'scope', 'session_state', 'token_type'\]"
CHECKS = {
 "kc": [
  ("image-by-digest", r"^image present before the start \(docker image inspect by digest\): yes$", 1),
  ("version", r"^version: Keycloak 26\.8\.2$", 1),
  ("loopback-port", r"^published: 8080/tcp -> 127\.0\.0\.1:21692 $", 1),
  ("realm-one-post", r"^create realm \(one POST /admin/realms\): 201$", 1),
  ("code-lifespan-60", r"'accessCodeLifespan': 60\b", 1),
  ("token-lifetimes", r"'accessTokenLifespan': 300, 'ssoSessionIdleTimeout': 1800", 1),
 ],
 "flow": [
  ("discovery-200", r"^--- 1 discovery: 200 application/json ", 1),
  ("discovery-56-keys", r"^  keys in the document: 56$", 1),
  ("issuer-local", r"^  issuer = http://127\.0\.0\.1:21692/realms/tiffinbox$", 1),
  ("grant-types-10", r"^  grant_types_supported \(10, sorted\): \['authorization_code', ", 1),
  ("keyset-2", r"^  keys: 2$", 1),
  ("keyset-no-private", r"private-parts=\[\]$", 2),
  ("front-page-200", r"^  A GET /auth: STATUS 200 title=Sign in to tiffinbox form=1$", 1),
  ("front-302-four-names", r"^  A POST credentials: STATUS 302 Location → http://127\.0\.0\.1:21699/callback params=\['state', 'session_state', 'iss', 'code'\] state-equal=True code=<98 chars, 2 dots> ", 1),
  ("back-one-post-nine-names", r"^  A-genuine \[code A, age=<s> s, before on this code: none\]: STATUS 200 names=" + ACC9, 1),
  ("replay-refused", r"^  A-replay \[code A, age=<s> s, before on this code: A-genuine\]: STATUS 400 error=invalid_grant description='Code not valid'$", 1),
  ("no-verifier-refused", r"^  N-no-verifier \[code N, age=<s> s, before on this code: none\]: STATUS 400 error=invalid_grant description='PKCE code verifier not specified'$", 1),
  ("burned-after-no-verifier", r"^  N-genuine-after \[code N, age=<s> s, before on this code: N-no-verifier\]: STATUS 400 error=invalid_grant description='Code not valid'$", 1),
  ("wrong-verifier", r"^  B-wrong-verifier \[code B, age=<s> s, before on this code: none\]: STATUS 400 error=invalid_grant description='PKCE verification failed: Code mismatch'$", 1),
  ("burned-after-wrong", r"^  B-right-after-wrong \[code B, age=<s> s, before on this code: B-wrong-verifier\]: STATUS 400 error=invalid_grant description='Code not valid'$", 1),
  ("E-genuine-200", r"^  E-genuine \[code E, age=<s> s, before on this code: none\]: STATUS 200 names=" + ACC9, 1),
  ("other-redirect", r"^  F-other-redirect \[code F, age=<s> s, before on this code: none\]: STATUS 400 error=invalid_grant description='Incorrect redirect_uri'$", 1),
  ("unregistered-redirect-400-page", r"^  wrong-redirect: STATUS 400  page-title=Sign in to tiffinbox message=Invalid parameter: redirect_uri$", 1),
  ("access-3-parts", r"^  access_token: 3 parts, lengths ", 1),
  ("access-18-claims", r"^    payload names \(18\): \['acr', ", 1),
  ("id-19-claims", r"^    payload names \(19\): \['acr', 'at_hash', 'aud', ", 1),
  ("refresh-11-claims", r"^    payload names \(11\): \['aud', 'azp', ", 1),
  ("access-azp-iss-no-aud", r"^    values: \{'iss': 'http://127\.0\.0\.1:21692/realms/tiffinbox', 'azp': 'pkce-cli', 'typ': 'Bearer', 'scope': 'email openid profile'\} exp-iat=300 s ", 1),
  ("refresh-hs512", r"^    header: \{alg: HS512, typ: JWT, ", 1),
  ("E-userinfo-200", r"^  E's access token \(its code used once\): STATUS 200  names=", 1),
  ("A-401-session-ended", r"^  A's access token \(its code was replayed once after the exchange\): STATUS 401 WWW-Authenticate: Bearer realm=\"tiffinbox\", error=\"invalid_token\", error_description=\"user_session_not_found\"", 1),
  ("no-token-401", r"^  no token: STATUS 401 WWW-Authenticate: Bearer realm=\"tiffinbox\"$", 1),
  ("garble-same-length", r"^  the garbled header differs from E's in <1-8> characters .* lengths equal: yes$", 1),
  ("garbled-401", r"^  signature garbled \(8 chars\): STATUS 401 WWW-Authenticate: Bearer realm=\"tiffinbox\", error=\"invalid_token\", error_description=\"Token verification failed\"", 1),
  ("E-control-after-garble-200", r"^  E's unmodified token again, after the garbled one \(the control in the same breath\): STATUS 200$", 1),
 ],
 "age": [
  ("under-60-200", r"^  X-under-60 \[code X, age=<s> s, before on this code: none\]: STATUS 200 names=" + ACC9, 1),
  ("under-60-true", r"^  X's age at its exchange < 60 s: True$", 1),
  ("after-61-refused", r"^  Y-after-61 \[code Y, age=<s> s, before on this code: none\]: STATUS 400 error=invalid_grant description='Code not valid'$", 1),
  ("after-61-true", r"^  Y's age at its exchange >= 61 s: True · the realm's accessCodeLifespan \(read back at start\): 60 s$", 1),
 ],
 "exercise": [
  ("bash-broken-fails", r"^bash broken \(exercise/exchange\.sh\): code age when the exchange began: under 60 s · token requests sent on this code: 2 · FAIL invalid_grant 'Code not valid' · exit 1$", 1),
  ("bash-solution-passes", r"^bash solution \(exercise/solution/exchange\.sh\): code age when the exchange began: under 60 s · token requests sent on this code: 1 · PASS 200 access_token \(3 parts\) · exit 0$", 1),
  ("bash-refused-fails", r"^bash refused \(exercise/refused/exchange\.sh — retrying the same code with the right verifier\): code age when the exchange began: under 60 s · token requests sent on this code: 3 · FAIL invalid_grant 'Code not valid' · exit 1$", 1),
  ("zsh-broken-fails", r"^zsh -f broken \(exercise/exchange\.sh\): code age when the exchange began: under 60 s · token requests sent on this code: 2 · FAIL invalid_grant 'Code not valid' · exit 1$", 1),
  ("zsh-solution-passes", r"^zsh -f solution \(exercise/solution/exchange\.sh\): code age when the exchange began: under 60 s · token requests sent on this code: 1 · PASS 200 access_token \(3 parts\) · exit 0$", 1),
  ("zsh-refused-fails", r"^zsh -f refused \(exercise/refused/exchange\.sh — retrying the same code with the right verifier\): code age when the exchange began: under 60 s · token requests sent on this code: 3 · FAIL invalid_grant 'Code not valid' · exit 1$", 1),
 ],
 "sweep": [
  ("container-removed", r"containers named c10s4-u20-\*: 0 · listeners on 21692: 0$", 1),
  ("counts-equal", r"· equal to before: yes$", 1),
 ],
}

def run_checks(name, text):
    bad = []
    for cid, rx, n in CHECKS[name]:
        if len(re.findall(rx, text, re.M)) < n: bad.append(cid)
    return bad

def main():
    cmd = sys.argv[1]
    if cmd == "check":
        name, f = sys.argv[2], sys.argv[3]
        if name not in CHECKS: print(f"chk20 {name}: no checks (numbers / plants are checked by their own steps)"); return 0
        bad = run_checks(name, open(f).read())
        print(f"chk20 {name}: {len(CHECKS[name]) - len(bad)} of {len(CHECKS[name])} checks hold" + (f" — RED: {bad}" if bad else ""))
        return 1 if bad else 0
    if cmd == "selftest":
        d = sys.argv[2]; total = red = 0; passed = []
        for name, checks in CHECKS.items():
            text = open(os.path.join(d, name + ".m")).read()
            if run_checks(name, text): print(f"  {name}: the unplanted capture is not green — no selftest"); return 1
            for cid, rx, n in checks:
                planted = re.sub(rx, "PLANTED", text, flags=re.M)
                total += 1
                if cid in run_checks(name, planted): red += 1
                else: passed.append(f"{name}/{cid}")
            print(f"  {name}: {len(checks)} checks, each red on its own plant: {all(f'{name}/{c[0]}' not in passed for c in checks)}")
        print(f"plants: {total} · red: {red} · passed (must be 0): {len(passed)} {passed if passed else ''}")
        return 0 if (red == total and not passed) else 1
    if cmd == "numbers":
        d = sys.argv[2]
        def find(name, rx, grp=1):
            for i, line in enumerate(open(os.path.join(d, name + ".m")).read().splitlines(), 1):
                m = re.search(rx, line)
                if m: return m.group(grp), f".r-{name}.out:{i}"
            return "NOT FOUND", f".r-{name}.out:-"
        rows = [
          ("keys in the discovery document", "flow", r"keys in the document: (\d+)"),
          ("grant types the document lists", "flow", r"grant_types_supported \((\d+), sorted\)"),
          ("keys in the key set", "flow", r"^  keys: (\d+)"),
          ("private parts in the first key", "flow", r"private-parts=(\[\])"),
          ("callback parameters", "flow", r"A POST credentials: .*params=(\[[^\]]*\])"),
          ("the code's length (chars)", "flow", r"A POST credentials: .*code=<(\d+) chars"),
          ("token-response names", "flow", r"A-genuine .*names=(\[[^\]]*\])"),
          ("access token parts", "flow", r"access_token: (\d+) parts"),
          ("access token claims", "flow", r"payload names \((18)\)"),
          ("ID token claims", "flow", r"payload names \((19)\)"),
          ("refresh token claims", "flow", r"payload names \((11)\)"),
          ("access token exp-iat (s) — on screen only", "flow", r"'typ': 'Bearer'.*exp-iat=(\d+) s"),
          ("refresh token exp-iat (s) — on screen only", "flow", r"'typ': 'Refresh'.*exp-iat=(\d+) s"),
          ("garbled: characters the sed overwrites", "flow", r"signature garbled \((\d+) chars\)"),
          ("garbled: status", "flow", r"signature garbled \(8 chars\): STATUS (\d+)"),
          ("no token: status", "flow", r"no token: STATUS (\d+)"),
          ("E's control: status", "flow", r"E's unmodified token again.*STATUS (\d+)"),
          ("the realm's code lifespan (s)", "kc", r"'accessCodeLifespan': (\d+)"),
          ("code exchanged under 60 s: status", "age", r"X-under-60 .*STATUS (\d+)"),
          ("code exchanged at >= 61 s: description", "age", r"Y-after-61 .*description='([^']*)'"),
        ]
        for label, cap, rx in rows:
            v, where = find(cap, rx); print(f"  {label}: {v}  ({where})")
        bad = [r for r in rows if find(r[1], r[2])[0] == "NOT FOUND"]
        print(f"numbers: {len(rows)} · not found: {len(bad)}")
        return 1 if bad else 0
    print(__doc__); return 2

sys.exit(main())
