"""c10-unit28/exercise/story.py — the exercise's behaviour, run BY check.sh (never by hand). The stolen-refresh-token story on a FRESH realm:
  1 a realm "tiffinbox-ex" is made on the run's Keycloak (the run's realm representation, renamed: pkce-cli, the throw-away user) — admin REST,
    a fresh admin token per call (they last 60 s)
  2 the learner's file is APPLIED: a JSON file = a partial realm representation PUT on the realm; a revoke-request file (its token_type_hint
    line) = that revoke SENT for the sign-in's newest token of that type after the first refresh
  3 sign in (code flow + PKCE as the user) → RT1; RT1 used → RT2; RT1 used AGAIN (the thief); RT2 used (Asha)
  4 the realm deleted. Prints one line; exit 0 = PASS (the reuse refused AND RT2 refused: the sign-in ended), 1 = FAIL.
Every token, code and verifier is appended to the run's ids.code (600) for the scan; nothing printed is a value.
usage: python3 -I story.py K SECRETS_DIR FILE"""
import json, sys, os, re, html, base64, hashlib, secrets, urllib.request, urllib.parse, urllib.error, http.cookiejar
K, S, F = sys.argv[1:4]
R = "tiffinbox-ex"; CB = "http://127.0.0.1:21749/callback"; OIDC = f"{K}/realms/{R}/protocol/openid-connect"
def remember(v):
    if v:
        with open(S + "/ids.code", "a") as f: f.write(v + "\n")
def admin():
    d = urllib.parse.urlencode({"client_id": "admin-cli", "username": "c10admin", "grant_type": "password", "password": open(S + "/kc/admin-pw").read().strip()}).encode()
    return "Bearer " + json.loads(urllib.request.urlopen(f"{K}/realms/master/protocol/openid-connect/token", d, timeout=30).read())["access_token"]
def call(m, url, body=None):
    r = urllib.request.Request(url, method=m, data=json.dumps(body).encode() if body is not None else None, headers={"Authorization": admin(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(r, timeout=30) as x: return x.status, x.read()
    except urllib.error.HTTPError as e: return e.code, e.read()
def post(url, form):
    try:
        with urllib.request.urlopen(url, urllib.parse.urlencode(form).encode(), timeout=30) as x: return x.status, json.loads(x.read() or b"{}")
    except urllib.error.HTTPError as e:
        b = e.read()
        try: return e.code, json.loads(b)
        except Exception: return e.code, {}
class Loopback(http.cookiejar.DefaultCookiePolicy):   # Keycloak marks its login cookies Secure; the run's Keycloak is plain http on 127.0.0.1 only
    def return_ok_secure(self, cookie, request): return True
class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k): return None
call("DELETE", f"{K}/admin/realms/{R}")
rep = json.load(open(S + "/kc/realm.json")); rep["realm"] = R
st, _ = call("POST", f"{K}/admin/realms", rep)
if st != 201: print(f"FAIL ( the fresh realm was not made: {st} )"); sys.exit(1)
txt = open(F).read(); applied = ""; hint = None
if F.endswith(".json"):
    body = json.loads(txt); st, _ = call("PUT", f"{K}/admin/realms/{R}", body)
    st2, b = call("GET", f"{K}/admin/realms/{R}"); r = json.loads(b)
    applied = "realm PUT %s · revokeRefreshToken %s · refreshTokenMaxReuse %s" % (st, r.get("revokeRefreshToken"), r.get("refreshTokenMaxReuse"))
else:
    m = re.search(r"^token_type_hint:\s*(\S+)", txt, re.M); hint = m.group(1) if m else None
# sign in (pkce-cli, code flow + PKCE S256, the user's password from the run's 600 file)
jar = http.cookiejar.CookieJar(Loopback()); op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar), NoRedirect)
v = secrets.token_urlsafe(48); ch = base64.urlsafe_b64encode(hashlib.sha256(v.encode()).digest()).rstrip(b"=").decode(); state = secrets.token_urlsafe(24)
remember(v); remember(state)
q = urllib.parse.urlencode({"response_type": "code", "client_id": "pkce-cli", "redirect_uri": CB, "scope": "openid", "state": state, "code_challenge": ch, "code_challenge_method": "S256"})
page = op.open(f"{OIDC}/auth?{q}", timeout=30).read().decode()
act = html.unescape(re.search(r'<form[^>]*id="kc-form-login"[^>]*action="([^"]+)"', page).group(1))
try: op.open(act, urllib.parse.urlencode({"username": "asha", "password": open(S + "/kc/asha-pw").read().strip(), "credentialId": ""}).encode(), timeout=30); loc = ""
except urllib.error.HTTPError as e: loc = e.headers.get("Location", "")
code = urllib.parse.parse_qs(urllib.parse.urlsplit(loc).query).get("code", [""])[0]; remember(code)
s0, t0 = post(f"{OIDC}/token", {"grant_type": "authorization_code", "client_id": "pkce-cli", "code": code, "redirect_uri": CB, "code_verifier": v})
for k in ("access_token", "refresh_token", "id_token"): remember(t0.get(k))
rt1 = t0.get("refresh_token", "")
s1, t1 = post(f"{OIDC}/token", {"grant_type": "refresh_token", "client_id": "pkce-cli", "refresh_token": rt1})
for k in ("access_token", "refresh_token", "id_token"): remember(t1.get(k))
rt2 = t1.get("refresh_token", "")
if hint:
    tok = t1.get(hint, "")
    sr, _ = post(f"{OIDC}/revoke", {"client_id": "pkce-cli", "token_type_hint": hint, "token": tok})
    applied = "revoke (token_type_hint %s) %s" % (hint, sr)
s2, t2 = post(f"{OIDC}/token", {"grant_type": "refresh_token", "client_id": "pkce-cli", "refresh_token": rt1})
for k in ("access_token", "refresh_token", "id_token"): remember(t2.get(k))
s3, t3 = post(f"{OIDC}/token", {"grant_type": "refresh_token", "client_id": "pkce-cli", "refresh_token": rt2})
for k in ("access_token", "refresh_token", "id_token"): remember(t3.get(k))
call("DELETE", f"{K}/admin/realms/{R}")
gone = call("GET", f"{K}/admin/realms/{R}")[0]
w = lambda s, t: "%s%s" % (s, (" %s %r" % (t.get("error"), t.get("error_description"))) if "error" in t else "")
line = "%s · sign-in %s · RT1 %s · RT1 again %s · RT2 %s · realm deleted %s" % (applied, w(s0, t0), w(s1, t1), w(s2, t2), w(s3, t3), "yes" if gone == 404 else "no")
if s0 == 200 and s1 == 200 and s2 == 400 and s3 == 400:
    print("PASS ( %s )" % line); sys.exit(0)
print("FAIL ( %s )" % line + (" ; REFUSED BY NAME: revoking the %s (token_type_hint=%s) — the sign-in's refresh tokens still work" % ("access token" if hint == "access_token" else hint, hint) if hint else ""))
sys.exit(1)
