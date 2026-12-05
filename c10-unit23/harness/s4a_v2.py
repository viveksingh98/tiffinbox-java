"""s4a_v2.py — BLUE C10-S4 2026-12-04: the Section 4 secrets rule S4-a v2 (PROPOSAL for the tools lane; S10.104 / R.691 by hand until landed).
Plants are generated here at run time from os.urandom / an in-memory HMAC key — no value from any probe run is written into this file or
its output; the output prints plant NAMES and pattern NAMES only.
It runs: the probe's 12 plants + 12 near misses (copied by shape from gate_s4.py), RED C10-S4 #380's 5 plants + 3 honest strings, BLUE's own
extra plants and near misses; then the v1 rule (gate_s4.py:50-54, copied) beside v2; then a knock-out control: each v2 pattern removed in turn
must let at least one plant through (every pattern earns its place, and the check can fail).
Usage: python3 -I s4a_v2.py   (exit 0 when v2 refuses every plant and passes every near miss; exit 1 otherwise)"""
import os, re, sys, base64, hmac, hashlib, json
from urllib.parse import quote

def b64u(b): return base64.urlsafe_b64encode(b).rstrip(b"=").decode()
key = os.urandom(32)
def jwt(payload, alg="RS256"):
    h = {"alg": alg, "typ": "JWT", "kid": b64u(os.urandom(32))}
    hp = b64u(json.dumps(h).encode()) + "." + b64u(json.dumps(payload).encode())
    return hp + "." + b64u(hmac.new(key, hp.encode(), hashlib.sha256).digest() * 8)[:342]
J = jwt({"iss": "http://127.0.0.1:21610/realms/tiffinbox", "sub": "x", "exp": 1, "iat": 0, "azp": "tiffinbox-web"})
RT = jwt({"typ": "Refresh"}, alg="HS512")
code = b64u(os.urandom(18)) + "." + b64u(os.urandom(27)) + "." + b64u(os.urandom(27))   # Keycloak's code shape: 98 chars, 2 dots
sec = os.urandom(16).hex(); ver = b64u(os.urandom(48))[:64]; st = b64u(os.urandom(33)); no = b64u(os.urandom(32))[:43]
pw = b64u(os.urandom(12)); ott = b64u(os.urandom(24))
basic = base64.b64encode(("tiffinbox-web:" + sec).encode()).decode()

PLANTS = {   # the probe's 12 (gate_s4.py), by shape
  "jwt-bare": J,
  "jwt-bearer-header": "Authorization: Bearer " + J,
  "token-json-access": '{"access_token":"' + J + '","expires_in":300}',
  "token-json-refresh": '"refresh_token": "' + RT + '"',
  "token-json-id": '"id_token":"' + J + '"',
  "callback-code": "http://127.0.0.1:21600/login/oauth2/code/keycloak?state=" + st + "&session_state=" + b64u(os.urandom(18)) + "&iss=x&code=" + code,
  "code-bare-form": "code=" + code,
  "client-secret-prop": "spring.security.oauth2.client.registration.keycloak.client-secret=" + sec,
  "client-secret-json": '"secret":"' + sec + '"',
  "code-verifier-form": "code_verifier=" + ver,
  "state-in-authorize": "/auth?response_type=code&client_id=tiffinbox-web&state=" + st + "&nonce=" + no,
  "jwt-split-lines": J.split(".")[0] + ".\n" + J.split(".")[1] + ".\n" + J.split(".")[2],
  # RED C10-S4 #380's five (each PASSED v1)
  "RED-code-urlencoded": "GET /login?continue=" + quote("/login/oauth2/code/keycloak?state=" + st + "&code=" + code, safe=""),
  "RED-secret-yaml-block": "client-secret: |\n  " + sec,
  "RED-basic-header": "Authorization: Basic " + basic,
  "RED-password-form": "username=asha&password=" + pw,
  "RED-ott-token": "GET /login/ott?token=" + ott,
  # BLUE's own
  "BLUE-fragment-token": "http://127.0.0.1:21699/cb#access_token=" + J.split(".")[2] + "&token_type=Bearer",
  "BLUE-id-token-hint": "/logout?id_token_hint=" + J.split(".")[0] + "." + J.split(".")[1] + "&post_logout_redirect_uri=x",
  "BLUE-secret-yaml-folded": "client-secret: >-\n    " + sec,
  "BLUE-password-urlenc": quote("username=asha&password=" + pw, safe=""),
  "BLUE-bearer-opaque": "Authorization: Bearer " + b64u(os.urandom(30)),
  "BLUE-basic-bare-log": "sending basic " + basic + " to the token endpoint",
}
NEAR = {     # the probe's 12
  "masked-jwt": "access_token: <jwt> (3 parts, lengths 111 / 662 / 342)",
  "token-names": "names=['access_token', 'expires_in', 'id_token', 'refresh_token', 'token_type']",
  "token-type": '"token_type":"Bearer","expires_in":300',
  "eyJ-alone": "a JWT starts eyJ because {\" is its first two bytes",
  "challenge-method": "code_challenge_method=S256",
  "masked-code": "code=<98> state=<44> nonce=<43>",
  "status-code": "status code=200 and error=invalid_grant",
  "version-dots": "Spring Security 7.1.3 / Boot 4.1.3 / Keycloak 26.8.2",
  "package-dots": "org.springframework.security.oauth2.client.registration",
  "error-desc": "error_description='PKCE verification failed: Code mismatch'",
  "www-auth": 'WWW-Authenticate: Bearer realm="tiffinbox", error="invalid_token"',
  "issuer-url": "issuer = http://127.0.0.1:21610/realms/tiffinbox",
  # RED C10-S4 #380's three honest strings (v1 FLAGGED each)
  "RED-error-code": "error code=invalid_user_info_response",
  "RED-secret-placeholder": "client-secret: replace-with-your-own",
  "RED-state-error": "state=authorization_request_not_found",
  # BLUE's own
  "BLUE-password-masked": "username=asha&password=<value>",
  "BLUE-ott-masked": "GET /login/ott?token=<43>",
  "BLUE-basic-realm": 'WWW-Authenticate: Basic realm="tiffinbox"',
  "BLUE-basic-words": "HTTP Basic authentication stays on for the API",
  "BLUE-yaml-block-masked": "client-secret: |\n  <generated per run>",
  "BLUE-continue-plain": "GET /login?continue=" + quote("/dashboard", safe=""),
  "BLUE-verifier-proof": "code_verifier: 64 chars, S256(verifier) == code_challenge: True",
  "BLUE-hint-masked": "id_token_hint=<1155>",
}

V1 = {  # gate_s4.py:50-54, copied
  "s4-jwt": re.compile(r"(?<![A-Za-z0-9_-])eyJ[A-Za-z0-9_-]{8,}\.\s*eyJ[A-Za-z0-9_-]{8,}\.\s*[A-Za-z0-9_-]{16,}"),
  "s4-token-field": re.compile(r"\"?(?:access_token|refresh_token|id_token)\"?\s*[:=]\s*\"?(?!<)[A-Za-z0-9_.-]{16,}"),
  "s4-bearer": re.compile(r"\bBearer\s+(?!<)(?!realm)[A-Za-z0-9_.~+/-]{16,}"),
  "s4-oauth-param": re.compile(r"(?<![A-Za-z0-9_])(?:code|state|nonce|code_verifier|session_state|code_challenge)=(?!<)[A-Za-z0-9_.~%-]{16,}"),
  "s4-client-secret": re.compile(r"(?i)(?:client[-_.]?secret|\"secret\")\s*[\"']?\s*[:=]\s*[\"']?(?!<)[A-Za-z0-9_.~-]{12,}"),
}
# v2. Shared pieces: EQ = '=' or its URL-encoding; START = a name boundary, also after an encoded '?' or '&';
# WORDS = a value that is only lower-case words joined by '_' or '-' (an error code, a placeholder) — never a run value's shape.
EQ = r"(?:=|%3[Dd])"
START = r"(?:(?<![A-Za-z0-9_])|(?<=%3[Ff])|(?<=%26))"
WORDS_ = r"(?![a-z]+(?:_[a-z]+)+(?![A-Za-z0-9_.~%-]))"
WORDSH = r"(?![a-z]+(?:-[a-z]+)+(?![A-Za-z0-9_.~-]))"
V2 = {
  "s4-jwt": re.compile(r"(?<![A-Za-z0-9_-])eyJ[A-Za-z0-9_-]{8,}\.\s*eyJ[A-Za-z0-9_-]{8,}"),   # v1's, signature part no longer required
  "s4-token-field": re.compile(r"\"?(?:access_token|refresh_token|id_token)\"?\s*(?:[:=]|%3[Dd])\s*\"?(?!<)[A-Za-z0-9_.-]{16,}"),
  "s4-bearer": V1["s4-bearer"],
  "s4-basic": re.compile(r"(?i)(?:authorization\s*:\s*basic\s+(?!<)(?!realm)[A-Za-z0-9+/]{8,}={0,2}"
                         r"|\bbasic\s+(?!<)(?!realm)(?=[A-Za-z0-9+/]*[0-9+/=])[A-Za-z0-9+/]{16,}={0,2})"),
  "s4-oauth-param": re.compile(START + r"(?:code|state|nonce|code_verifier|session_state|code_challenge|token|id_token_hint)" + EQ
                               + r"(?!<)" + WORDS_ + r"[A-Za-z0-9_.~%-]{16,}"),
  "s4-password": re.compile(r"(?i)" + START + r"password" + EQ + r"(?![<*])[^&\s\"']{4,}"),
  "s4-client-secret": re.compile(r"(?i)(?:client[-_.]?secret|\"secret\")\s*[\"']?\s*(?:[:=]|%3[Dd])\s*[\"']?(?!<)" + WORDSH + r"[A-Za-z0-9_.~-]{12,}"),
  "s4-secret-block": re.compile(r"(?i)client[-_.]?secret\s*:\s*[|>][-+]?[ \t]*\r?\n[ \t]+(?!<)[A-Za-z0-9_.~+/=-]{12,}"),
}
def hits(rules, t): return sorted(k for k, r in rules.items() if r.search(t))

bad = 0
print("s4a_v2.py — plants %d, near misses %d (names only; values generated at run time, never printed)" % (len(PLANTS), len(NEAR)))
print("%-26s %-34s %s" % ("PLANT", "v1 (gate_s4.py:50-54)", "v2"))
v1miss = v2miss = 0
for k, v in PLANTS.items():
    a, b = hits(V1, v), hits(V2, v)
    v1miss += not a; v2miss += not b
    print("%-26s %-34s %s" % (k, ",".join(a) or "PASSES (missed)", ",".join(b) or "PASSES (missed)"))
print("%-26s %-34s %s" % ("NEAR MISS", "v1", "v2"))
v1fp = v2fp = 0
for k, v in NEAR.items():
    a, b = hits(V1, v), hits(V2, v)
    v1fp += bool(a); v2fp += bool(b)
    print("%-26s %-34s %s" % (k, ",".join(a) or "passes", ",".join(b) or "passes"))
print("SUMMARY: plants %d — v1 refuses %d, v2 refuses %d; near misses %d — v1 flags %d, v2 flags %d"
      % (len(PLANTS), len(PLANTS) - v1miss, len(PLANTS) - v2miss, len(NEAR), v1fp, v2fp))
print("KNOCK-OUT (v2 minus one pattern → plants that then pass):")
for k in V2:
    rest = {n: r for n, r in V2.items() if n != k}
    through = [p for p, v in PLANTS.items() if not hits(rest, v)]
    print("  without %-18s → %d through %s" % (k, len(through), through))
sys.exit(0 if (v2miss == 0 and v2fp == 0) else 1)
