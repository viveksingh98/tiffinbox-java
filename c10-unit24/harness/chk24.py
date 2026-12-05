"""c10-unit24/harness/chk24.py — one check per claim of unit 24, each over its masked capture; each check is shown red on its own plant.
  python3 -I -B chk24.py check NAME FILE    every check of capture NAME must hold (exit 1 + the failing check names otherwise)
  python3 -I -B chk24.py numbers DIR        every number the script may say, read off DIR/*.m (never typed), with its capture and line
  python3 -I -B chk24.py selftest DIR       each check run on a planted copy of its capture (the matched text replaced): each must turn red
A check is (name, capture, a regex that must match). The walk's verdict lines are matched on BOTH decoders' lines where the claim is
"both decoders"; the decoder is the harness's (Decode24.java), never TiffinBox's."""
import re, sys, os

R = lambda s: re.compile(s, re.M)
CHECKS = [
  ("block1-selftest-green", "s4bshow", R(r"^SELFTEST GREEN$")),
  ("block1-new-plants-refused", "s4bshow", R(r"(?:^  PLANT M\d [^\n]*-> REFUSED [^\n]*\n){9}")),
  ("block1-knockouts-all-pass", "s4bshow", R(r"(?:^\s+-\S+\s.*off: PASSES · plants through: [1-9]\d*\n){9}")),
  ("block1-near-misses", "s4bshow", R(r"NEAR  N1 .*-> passes\n\s+NEAR  N2 .*-> passes\n\s+NEAR  N3 .*-> passes")),
  ("kc-version", "kc", R(r"^version: Keycloak 26\.8\.2$")),
  ("kc-realm-created", "kc", R(r"^create realm \(one POST /admin/realms\): 201$")),
  ("kc-no-user", "kc", R(r"^users in the realm \(read back\): 0 \[\]$")),
  ("kc-127-only", "kc", R(r"^published: 8080/tcp -> 127\.0\.0\.1:21740 $")),
  ("flags-standard-off", "flags", R(r"standardFlowEnabled = False \(required False\): OK")),
  ("flags-direct-off", "flags", R(r"directAccessGrantsEnabled = False \(required False\): OK")),
  ("flags-sa-on", "flags", R(r"serviceAccountsEnabled = True \(required True\): OK")),
  ("flags-all", "flags", R(r"^batch flags: ALL AS REQUIRED$")),
  ("walk-token-200", "walk", R(r"^1 token request .*: STATUS 200$")),
  ("walk-other-200", "walk", R(r"^2 the same request asked at localhost.*: STATUS 200$")),
  ("walk-no-refresh", "walk", R(r"^  batch response names=\['access_token', 'expires_in', 'not-before-policy', 'refresh_expires_in', 'scope', 'token_type'\]")),
  ("walk-service-account", "walk", R(r"^  batch access_token: values=\{.*'azp': 'tiffinbox-batch'.*'preferred_username': 'service-account-tiffinbox-batch'\} exp-iat=\d+ person-claims=\[\]$")),
  ("walk-genuine-both", "walk", R(r"^1-genuine:\n  withJwkSetUri      -> ACCEPTED .*\n  fromIssuerLocation -> ACCEPTED ")),
  ("walk-sig8-both", "walk", R(r"^2-sig8:\n  withJwkSetUri      -> REFUSED BadJwtException: .*Invalid signature\n.*\n  fromIssuerLocation -> REFUSED BadJwtException: .*Invalid signature")),
  ("walk-payload-both", "walk", R(r"^3-payload:\n  withJwkSetUri      -> REFUSED BadJwtException: .*Invalid signature\n.*\n  fromIssuerLocation -> REFUSED BadJwtException: .*Invalid signature")),
  ("walk-none-both", "walk", R(r"^4-none:\n  withJwkSetUri      -> REFUSED BadJwtException: Unsupported algorithm of none\n.*\n  fromIssuerLocation -> REFUSED BadJwtException: Unsupported algorithm of none")),
  ("walk-hs256-both", "walk", R(r"^5-hs256-pubkey:\n  withJwkSetUri      -> REFUSED BadJwtException: .*Another algorithm expected, or no matching key\(s\) found\n.*\n  fromIssuerLocation -> REFUSED BadJwtException: .*Another algorithm expected, or no matching key\(s\) found")),
  ("walk-otheriss-split", "walk", R(r"^6-other-iss:\n  withJwkSetUri      -> ACCEPTED .*\n  fromIssuerLocation -> REFUSED JwtValidationException: .*The iss claim is not valid")),
  ("walk-kid-matches-sig", "walk", R(r"header kid matches a key set entry: True \(that entry: use=sig alg=RS256\)")),
  ("walk-no-private", "walk", R(r"private-parts=\[\]$")),
  ("algs-nimbus-printed", "algs", R(r"^  Nimbus on the class path: nimbus-jose-jwt-[\d.]+\.jar")),
  ("algs-set-read", "algs", R(r"^  withJwkSetUri      -> com\.nimbusds\.jose\.proc\.\S+ \S+=\[")),
  ("algs-strings-spring", "algs", R(r"'Unsupported algorithm of ': [1-9]\d* class\(es\)\n(?:    [^\n]*\n)*?    spring-security-oauth2-jose-7\.1\.3\.jar!org/springframework/security/oauth2/jwt/NimbusJwtDecoder\.class\n")),
  ("algs-strings-nimbus", "algs", R(r"'Another algorithm expected, or no matching key\(s\) found': [1-9]\d* class\(es\)\n(?:    [^\n]*\n)*?    nimbus-jose-jwt-[\d.]+\.jar!com/nimbusds/jwt/proc/DefaultJWTProcessor\.class\n")),
  ("wrong-otheriss-accepted", "wrong", R(r"^  6-other-iss -> ACCEPTED ")),
  ("wrong-genuine-accepted", "wrong", R(r"^  1-genuine -> ACCEPTED ")),
  ("ex-bash-broken-fail", "exercise", R(r"^bash broken .*: FAIL \(genuine -> ACCEPTED · other-iss -> ACCEPTED\) · exit 1$")),
  ("ex-bash-solution-pass", "exercise", R(r"^bash solution .*: PASS \(genuine -> ACCEPTED · other-iss -> REFUSED .*iss claim is not valid\) · exit 0$")),
  ("ex-bash-refused-by-name", "exercise", R(r"^bash refused .*: REFUSED BY NAME: setJwtValidator\(JwtValidators\.createDefault\(\)\).*FAIL .* · exit 1$")),
  ("ex-zsh-broken-fail", "exercise", R(r"^zsh -f broken .*: FAIL \(genuine -> ACCEPTED · other-iss -> ACCEPTED\) · exit 1$")),
  ("ex-zsh-solution-pass", "exercise", R(r"^zsh -f solution .*: PASS \(genuine -> ACCEPTED · other-iss -> REFUSED .*iss claim is not valid\) · exit 0$")),
  ("ex-zsh-refused-by-name", "exercise", R(r"^zsh -f refused .*: REFUSED BY NAME: setJwtValidator\(JwtValidators\.createDefault\(\)\).*FAIL .* · exit 1$")),
  ("sweep-counts-equal", "sweep", R(r"equal to before: yes$")),
  ("sweep-issuer-gone", "sweep", R(r"curl exit 7 \(connection refused: the issuer and its key set are gone\)")),
  ("sweep-anchor", "sweep", R(r"HEAD:c10-tiffinbox = HEAD:c10-unit23/after: yes · status lines under c10-tiffinbox: 0")),
  ("sweep-no-jvm", "sweep", R(r"^JVMs left by this run .*: 0$")),
  ("show-listed-4", "show", R(r"^SHOW — \.r-24\.show: md5 lines 4 \(1-genuine, 2-sig8, 4-none, 5-hs256\), port 21740, diff-only 2")),
  ("show-whole-4", "show", R(r"24-show\.txt: whole strings 4 \(each md5-listed\)")),
  ("show-s4b-clean", "show", R(r"^s4b-show over the slide's material and \.r-24\.show: s4b-show over 1 files: refusals 0$")),
]

def check(name, text):
    return [n for n, c, rx in CHECKS if c == name and not rx.search(text)]

def numbers(d):
    rd = lambda n: open(os.path.join(d, n + ".m")).read() if os.path.exists(os.path.join(d, n + ".m")) else ""
    w = rd("walk"); out = []
    def at(t, rx, label, cap):
        m = re.search(rx, t, re.M)
        if not m: out.append(f"  {label}: NOT FOUND"); return
        line = t[:m.start()].count("\n") + 1
        out.append(f"  {label}: {m.group(1)}  ({cap}.out:{line})")
    at(w, r"^  batch access_token: 3 parts lengths=(\[\d+, \d+, \d+\])", "genuine token: parts / lengths", "walk")
    at(w, r"^  batch access_token: 3 parts .* claims\((\d+)\)", "genuine token: claim names", "walk")
    at(w, r"^  batch access_token: 3 parts .* header=(\{[^}]*\})", "genuine header (kid as a length)", "walk")
    at(w, r"^  batch access_token: values=\{.*'aud': (\[[^\]]*\]|'[^']*')", "aud", "walk")
    at(w, r"exp-iat=(\d+)", "exp - iat (s; a lifetime, not voiced in U24 — dur words 0)", "walk")
    at(w, r"^  keys: (\d+) ", "keys in the key set", "walk")
    at(w, r"signature bytes=(\d+)", "signature bytes", "walk")
    at(w, r"changed signature characters in 2-sig8: (\d+)", "characters changed in 2-sig8", "walk")
    at(w, r"^  4-none: parts=3 lengths=(\[\d+, \d+, \d+\])", "4-none lengths", "walk")
    at(w, r"^  5-hs256-pubkey: parts=3 lengths=(\[\d+, \d+, \d+\])", "5-hs256 lengths", "walk")
    at(w, r"public key PEM .*\((\d+) bytes\)", "public key PEM bytes", "walk")
    at(w, r"^  batchl access_token: values=\{'iss': '([^']+)'", "6-other-iss iss", "walk")
    at(rd("algs"), r"^  withJwkSetUri      -> (.*)$", "accepted JWS algorithms, withJwkSetUri", "algs")
    at(rd("algs"), r"^  fromIssuerLocation -> (.*)$", "accepted JWS algorithms, fromIssuerLocation", "algs")
    at(rd("algs"), r"^  Nimbus on the class path: (\S+)", "Nimbus jar on the class path", "algs")
    print("\n".join(out)); return 0 if not any("NOT FOUND" in l for l in out) else 1

if __name__ == "__main__":
    m = sys.argv[1]
    if m == "check":
        bad = check(sys.argv[2], open(sys.argv[3]).read())
        if bad: print(f"chk24 {sys.argv[2]}: FAILED {bad}"); sys.exit(1)
        sys.exit(0)
    if m == "numbers": sys.exit(numbers(sys.argv[2]))
    if m == "selftest":
        d = sys.argv[2]; bad = 0
        for n, c, rx in CHECKS:
            t = open(os.path.join(d, c + ".m")).read()
            mt = rx.search(t)
            planted = t[:mt.start()] + "PLANTED" + t[mt.end():] if mt else t
            red = n in check(c, planted)
            bad += not red
            print(f"  {n:28s} on {c:9s}: {'red' if red else 'STILL GREEN (the check cannot fail)'}")
        print(f"checks {len(CHECKS)} · red on their plants {len(CHECKS) - bad}")
        sys.exit(1 if bad else 0)
