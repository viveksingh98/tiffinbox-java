"""c10-unit28/harness/chk28.py — ONE CHECK PER CLAIM over the masked captures, each beside a plant that must turn it red (c10-unit27's chk27 form).
  python3 -I -B chk28.py check NAME FILE     every check of capture NAME must hold (exit 1 names the first that does not)
  python3 -I -B chk28.py selftest OUTDIR     each check run on a planted copy of its capture: the plant (OLD -> NEW inside the matched text,
                                             once) must turn THAT check red, and the unplanted capture must keep it green (the control)
A check is (capture, label, regex, plant). The plant changes the one thing the claim is about (a status, a count, a name, a word).
No count line that cannot fail (RED-U25 #520): every count is matched as a number the plant changes."""
import re, sys, os

RT = r"\['access_token', 'expires_in', 'id_token', 'not-before-policy', 'refresh_expires_in', 'refresh_token', 'scope', 'session_state', 'token_type'\]"
SR = r"\['access_token', 'expires_in', 'id_token', 'refresh_token', 'scope', 'token_type'\]"
C = [
 # build
 ("build", "no anchor change: both links name unit 27's after", r"^the links: before/ -> \.\./c10-unit27/after · after/ -> \.\./c10-unit27/after$", ("after/ -> ../c10-unit27", "after/ -> ../c10-unit26")),
 ("build", "S10.2 by git: HEAD:c10-tiffinbox = HEAD:c10-unit27/after", r"HEAD:c10-tiffinbox = HEAD:c10-unit27/after: yes \(tree 25afab7b\)", ("yes (tree", "no (tree")),
 ("build", "after/ = c10-tiffinbox", r"after/ = c10-tiffinbox byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "c10-tiffinbox untouched (0 changed files)", r"c10-tiffinbox: files changed against HEAD \(git status --porcelain\): 0$", (": 0", ": 1")),
 ("build", "after/ builds offline, both jars", r"mvn -o package \(after/\): exit 0 · Downloading from: 0 · the web jar: present · the issuer jar: present", ("exit 0", "exit 1")),
 ("build", "the shipped issuer yaml says nothing about refresh / reuse", r"clients registered 1 \(tiffinbox-batch\) · grant types: client_credentials · lines naming refresh: 0 · lines naming reuse: 0", ("refresh: 0", "refresh: 1")),
 ("build", "SAS's refresh provider reads the setting and throws invalid_grant", r"OAuth2RefreshTokenAuthenticationProvider: isReuseRefreshTokens calls 1 · the error code it throws \(ldc String invalid_grant\): [1-9]", ("calls 1", "calls 0")),
 ("build", "TokenSettings default reuse true", r"boolean isReuseRefreshTokens\(\) · its builder default \(javap -c builder: reuseRefreshTokens\(true\)\): 1$", ("(true)): 1", "(true)): 0")),
 ("build", "the Boot property's home", r"private boolean reuseRefreshTokens in OAuth2AuthorizationServerProperties\$Token\.class", ("reuseRefreshTokens in", "reuseRefreshToken in")),
 ("build", "\"Provided token isn't active\" is Spring Security's", r"\"Provided token isn't active\" in the web jar's spring-security-oauth2-resource-server-7\.1\.3\.jar: .*SpringOpaqueTokenIntrospector\.class", ("SpringOpaque", "KeycloakOpaque")),
 # kc
 ("kc", "Keycloak 26.8.2 by digest, image already present", r"image present before the start \(docker image inspect by digest\): yes[\s\S]*version: Keycloak 26\.8\.2", ("26.8.2", "26.8.1")),
 ("kc", "realm created", r"no lifetime set\): 201$", ("201", "409")),
 ("kc", "pkce-cli public, PKCE, no direct grants, the aud mapper", r"client pkce-cli read back: publicClient True · standardFlowEnabled True · directAccessGrantsEnabled False · serviceAccountsEnabled False · pkce S256 · mappers \['aud-tiffinbox-rs'\]", ("directAccessGrantsEnabled False", "directAccessGrantsEnabled True")),
 ("kc", "tiffinbox-rs no flow", r"client tiffinbox-rs read back: publicClient False · standardFlowEnabled False · directAccessGrantsEnabled False · serviceAccountsEnabled False", ("standardFlowEnabled False · direct", "standardFlowEnabled True · direct")),
 ("kc", "one throw-away user", r"users in the realm \(GET /users, a count\): 1$", ("count): 1", "count): 2")),
 ("kc", "LIFETIMES: realm defaults 300 / 1800, rotation off", r"realm settings read back: \{'revokeRefreshToken': False, 'refreshTokenMaxReuse': 0, 'accessTokenLifespan': 300, 'ssoSessionIdleTimeout': 1800, ", ("'ssoSessionIdleTimeout': 1800", "'ssoSessionIdleTimeout': 3600")),
 # refresh
 ("refresh", "sign-in L1 200", r"sign-in L1: STATUS 200 ", ("STATUS 200", "STATUS 400")),
 ("refresh", "lifetimes off the response: expires_in 300, refresh_expires_in 1800", r"^ L1  response members 9 .* · expires_in 300 · refresh_expires_in 1800$", ("refresh_expires_in 1800", "refresh_expires_in 300")),
 ("refresh", "the access token: RS256, 19 claims, aud tiffinbox-rs, exp-iat 300", r"^ L1  access_token: parts 3 · header alg RS256 typ JWT · claims 19 .* · aud \['tiffinbox-rs'\] · exp-iat 300 s$", ("claims 19", "claims 18")),
 ("refresh", "the refresh token: HS512, 12 claims, typ Refresh, exp-iat 1800", r"^ L1  refresh_token: parts 3 · header alg HS512 typ JWT · claims 12 \['aud', 'aud_x', 'azp', 'exp', 'iat', 'iss', 'jti', 'prov', 'scope', 'sid', 'sub', 'typ'\] · typ Refresh · azp pkce-cli · aud \['http://127\.0\.0\.1:21740/realms/tiffinbox'\] · exp-iat 1800 s · length \d+$", ("HS512", "RS256")),
 ("refresh", "a refresh token introspects false", r"L1's refresh token asked at the introspection endpoint by tiffinbox-rs: STATUS 200 active False · 1 members", ("active False", "active True")),
 ("refresh", "refresh returns a NEW refresh token", r"RT1 first use:  STATUS 200 members 9 " + RT + r" · a new refresh token came back, a different string from RT1: yes", ("RT1: yes", "RT1: no")),
 ("refresh", "the default accepts the OLD refresh token", r"^  RT1 second use: STATUS 200 members 9 ", ("STATUS 200", "STATUS 400")),
 ("refresh", "the default: RT2 works too", r"^  RT2 \(from the first use\): STATUS 200 ", ("STATUS 200", "STATUS 400")),
 ("refresh", "rotation PUT and read back", r"refreshTokenMaxReuse: 0\}: STATUS 204 · read back: \{'revokeRefreshToken': True, 'refreshTokenMaxReuse': 0,", ("'revokeRefreshToken': True", "'revokeRefreshToken': False")),
 ("refresh", "rotation on: the reuse refused, Keycloak's words", r"RT1 second use \(the reuse\): STATUS 400 error invalid_grant · error_description 'Maximum allowed refresh token reuse exceeded'", ("STATUS 400", "STATUS 200")),
 ("refresh", "the sign-in ended: the newer RT refused", r"RT2 \(the NEWER refresh token\) after the reuse: STATUS 400 error invalid_grant · error_description \"Session doesn't have required client\"", ("STATUS 400", "STATUS 200")),
 ("refresh", "the access token at userinfo: 200 before the reuse", r"S1's access token at userinfo before the reuse: STATUS 200$", ("STATUS 200", "STATUS 401")),
 ("refresh", "the sign-in ended: the access token at userinfo 401 user_session_not_found", r"S1's access token at userinfo after the reuse: STATUS 401 WWW-Authenticate: Bearer realm=\"tiffinbox\", error=\"invalid_token\", error_description=\"user_session_not_found\"", ("STATUS 401", "STATUS 200")),
 ("refresh", "the access token introspects false after the reuse", r"S1's access token asked by tiffinbox-rs after the reuse: STATUS 200 active False", ("active False", "active True")),
 ("refresh", "the sign-in ended: pkce-cli's sessions 2 -> 1 (the user's stay 2)", r"sign-in L3: STATUS 200 · the user's sessions: user 2 · pkce-cli 2[\s\S]*the user's sessions after the reuse: user 2 · pkce-cli 1$", ("reuse: user 2 · pkce-cli 1", "reuse: user 2 · pkce-cli 2")),
 ("refresh", "the control: rotation on, no reuse — the chain works", r"the control \(rotation on, no reuse\) — sign-in L4: STATUS 200 · RT1: STATUS 200 .* · RT2: STATUS 200 ", ("RT2: STATUS 200", "RT2: STATUS 400")),
 ("refresh", "the realm PUT BACK and read", r"the realm PUT BACK \{revokeRefreshToken: false, refreshTokenMaxReuse: 0\}: STATUS 204 · read back: \{'revokeRefreshToken': False, 'refreshTokenMaxReuse': 0,", ("'revokeRefreshToken': False", "'revokeRefreshToken': True")),
 ("refresh", "a revoked refresh token: 'Session not active'", r"L5's refresh token after the revoke: STATUS 400 error invalid_grant · error_description 'Session not active'", ("STATUS 400", "STATUS 200")),
 ("refresh", "G and H: 31 filters each", r"^ H  chain \[any request\]: 31 filters\n G  chain \[any request\]: 31 filters", ("31 filters\n G", "29 filters\n G")),
 ("refresh", "before the revoke: 200 / 200 / 200", r"before: userinfo STATUS 200 · H STATUS 200 body: <\d+ bytes> · G STATUS 200 ", ("H STATUS 200", "H STATUS 401")),
 ("refresh", "revoke an access token 200", r"revoke L6's ACCESS token \(token_type_hint access_token\): STATUS 200", ("STATUS 200", "STATUS 400")),
 ("refresh", "Keycloak's userinfo refuses at once", r"after: Keycloak's userinfo: STATUS 401 WWW-Authenticate: Bearer realm=\"tiffinbox\", error=\"invalid_token\", error_description=\"Token verification failed\"", ("STATUS 401", "STATUS 200")),
 ("refresh", "H (asks Keycloak) refuses at once, Spring Security's words", r"after: H \(asks Keycloak\):  STATUS 401 WWW-Authenticate: Bearer error=\"invalid_token\", error_description=\"Provided token isn't active\"", ("STATUS 401", "STATUS 200")),
 ("refresh", "G (signature only) still 200", r"after: G \(signature only\): STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("refresh", "the fresh control 200 everywhere", r"a FRESH sign-in L7 \(not revoked\): STATUS 200 · userinfo STATUS 200 · H STATUS 200 body: <\d+ bytes> · G STATUS 200 ", ("· G STATUS 200", "· G STATUS 401")),
 ("refresh", "all before exp", r"every request on L6's access token made before its exp: yes", ("yes", "NO")),
 ("refresh", "Keycloak's event list: the reuse reason", r"REFRESH_TOKEN_ERROR · error invalid_token · reason Maximum allowed refresh token reuse exceeded · x1", ("x1", "x0")),
 # wrong
 ("wrong", "the wrong solution: the refresh token still returns a full set", r"L6's refresh token after its access token's revoke: STATUS 200 members 9 " + RT, ("STATUS 200", "STATUS 400")),
 ("wrong", "a full new token set", r"access_token present · refresh_token present · id_token present · the new refresh token differs from L6's: yes", ("refresh_token present", "refresh_token absent")),
 ("wrong", "the new access token works everywhere", r"the new access token: userinfo STATUS 200 · H STATUS 200 body: <\d+ bytes> · G STATUS 200 ", ("H STATUS 200", "H STATUS 401")),
 ("wrong", "G still 200 for the revoked access token", r"L6's REVOKED access token at G \(signature only\), asked again: STATUS 200 ", ("STATUS 200", "STATUS 401")),
 # exercise
 ("exercise", "broken FAIL: the reuse accepted (bash, zsh)", r"^bash broken .*: FAIL \( realm PUT 204 · revokeRefreshToken False · refreshTokenMaxReuse 0 · sign-in 200 · RT1 200 · RT1 again 200 · RT2 200 · realm deleted yes \) · exit 1\nzsh -f broken .*: FAIL \( realm PUT 204 · revokeRefreshToken False · refreshTokenMaxReuse 0 · sign-in 200 · RT1 200 · RT1 again 200 · RT2 200 · realm deleted yes \) · exit 1$", ("RT1 again 200 · RT2 200 · realm deleted yes ) · exit 1\nzsh", "RT1 again 400 · RT2 200 · realm deleted yes ) · exit 1\nzsh")),
 ("exercise", "solution PASS: reuse refused + the sign-in ended (bash, zsh)", r"^bash solution .*: PASS \( realm PUT 204 · revokeRefreshToken True · refreshTokenMaxReuse 0 · sign-in 200 · RT1 200 · RT1 again 400 invalid_grant 'Maximum allowed refresh token reuse exceeded' · RT2 400 invalid_grant \"Session doesn't have required client\" · realm deleted yes \) · exit 0\nzsh -f solution .*: PASS \(.*RT1 again 400 .*· exit 0$", ("PASS", "FAIL")),
 ("exercise", "revoking the access token refused by name (bash, zsh)", r"^bash refused .*: FAIL \( revoke \(token_type_hint access_token\) 200 · sign-in 200 · RT1 200 · RT1 again 200 · RT2 200 · realm deleted yes \) ; REFUSED BY NAME: revoking the access token .* · exit 1\nzsh -f refused .*RT1 again 200 · RT2 200 .*REFUSED BY NAME.* · exit 1$", ("RT1 again 200 · RT2 200 · realm deleted yes ) ; REF", "RT1 again 400 · RT2 200 · realm deleted yes ) ; REF")),
 # spring
 ("spring", "the issuer started (its own log line)", r"SD up on 21720 — its own log: Started IssuerApp in <s> seconds", ("SD up", "SD down")),
 ("spring", "sign-in at the issuer: token 200 with a refresh token", r"sign-in A: STATUS authorize 401 · login 302 · back 302 · token 200 members 6 " + SR, ("token 200", "token 400")),
 ("spring", "the issuer's refresh token is not a JWT, by a test", r"A's refresh token, by a test: parts 1 · first part decodes as a JSON header: no · a JWT: no · length 128 · characters outside the base64url alphabet: 0", ("a JWT: no", "a JWT: yes")),
 ("spring", "default: the SAME refresh token back", r"RT1 first use:  STATUS 200 members 6 " + SR + r" · the refresh token that came back is a different string: no", ("string: no", "string: yes")),
 ("spring", "default: the reuse works", r"RT1 second use: STATUS 200 members 6 " + SR + r" · a different string: no", ("STATUS 200", "STATUS 400")),
 ("spring", "unit 27's revoke rows: J 200", r"token: STATUS 200 · J: STATUS 200 ", ("J: STATUS 200", "J: STATUS 401")),
 ("spring", "introspection active true before", r"introspect \(Basic\): STATUS 200 members 11 .* · active True", ("active True", "active False")),
 ("spring", "the issuer's revoke 200", r"revoke \(Basic, token_type_hint access_token\): STATUS 200 · body <0 bytes>", ("STATUS 200", "STATUS 400")),
 ("spring", "introspection false after", r"introspect after the revoke: STATUS 200 members 1 \['active'\] · active False", ("active False", "active True")),
 ("spring", "TiffinBox's JWT path still 200", r"J after the revoke \(signature only\): STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("spring", "rotation setting on the command line", r"SF up on 21720 — its own log: Started IssuerApp in <s> seconds", ("SF up", "SF down")),
 ("spring", "rotation: a new refresh token each time", r"RT1 first use:  STATUS 200 members 6 " + SR + r" · a different string came back: yes", ("back: yes", "back: no")),
 ("spring", "rotation: the reuse refused invalid_grant, no description", r"RT1 second use \(the reuse\): STATUS 400 error invalid_grant · error_description None", ("STATUS 400", "STATUS 200")),
 ("spring", "rotation: the NEW one still works", r"the NEW refresh token \(from the first use\) after the reuse: STATUS 200 members 6 ", ("STATUS 200", "STATUS 400")),
 # sweep
 ("sweep", "the container removed, images / volumes equal", r"containers named c10s4b-\*: 0 · listeners on 21740: 0\nafter: images <n> volumes <n> · equal to before: yes", ("equal to before: yes", "equal to before: no")),
 ("sweep", "no JVM, no listener", r"this run's JVMs still alive: 0 · listeners 21700-21799: 0", ("alive: 0", "alive: 1")),
]

def run(name, text):
    for cap, label, rx, _ in C:
        if cap == name and not re.search(rx, text, re.M): return label
    return None

if sys.argv[1] == "check":
    bad = run(sys.argv[2], open(sys.argv[3]).read())
    if bad: print(f"chk28 {sys.argv[2]}: NOT HELD: {bad}"); sys.exit(1)
    sys.exit(0)
if sys.argv[1] == "selftest":
    out = sys.argv[2]; red = 0; stayed = []
    for cap, label, rx, (old, new) in C:
        p = os.path.join(out, cap + ".m")
        if not os.path.exists(p): stayed.append(label + " (no capture)"); continue
        t = open(p).read()
        m = re.search(rx, t, re.M)
        if not m: stayed.append(label + " (control red)"); continue
        s = m.group(0)
        if old not in s: stayed.append(label + " (plant text not in the match)"); continue
        planted = t[:m.start()] + s.replace(old, new, 1) + t[m.end():]
        if re.search(rx, planted, re.M): stayed.append(label + " (plant stayed green)"); continue
        red += 1; print(f"  red as planted: {cap}: {label}  [{old!r} -> {new!r}]")
    print(f"checks {len(C)} · plants turned red {red} · stayed green / broken {len(stayed)}")
    for s in stayed: print("  STAYED: " + s)
    sys.exit(0 if not stayed else 1)
