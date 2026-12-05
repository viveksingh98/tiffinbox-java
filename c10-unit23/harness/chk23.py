"""c10-unit23/harness/chk23.py — ONE CHECK PER CLAIM over the masked captures, each beside a plant that must turn it red (c10-unit22's chk22 form).
  python3 -I -B chk23.py check NAME FILE     every check of capture NAME must hold (exit 1 names the first that does not)
  python3 -I -B chk23.py selftest OUTDIR     each check run on a planted copy of its capture: the plant (OLD -> NEW inside the matched text,
                                             once) must turn THAT check red, and the unplanted capture must keep it green (the control)
A check is (capture, label, regex, plant). The plant changes the one thing the claim is about (a status, a count, a name), so a check that
cannot fail, or that cannot tell the claim from its opposite, shows up here as a plant that stays green."""
import re, sys, os

T = r"http://127\.0\.0\.1:21620"
K = r"http://127\.0\.0\.1:21622"
C = [
 # build
 ("build", "after/ builds offline, 0 downloads", r"mvn -o package \(after/\): exit 0 · Downloading from: 0 · the jar: present", ("exit 0", "exit 1")),
 ("build", "before/ builds offline", r"mvn -o package \(before/\): exit 0 · Downloading from: 0 · the jar: present", ("exit 0", "exit 1")),
 ("build", "o23 and w23 build offline", r"mvn -o package \(o23\): exit 0 · Downloading from: 0 · the jar: present\nmvn -o package \(w23\): exit 0 · Downloading from: 0 · the jar: present", ("(w23): exit 0", "(w23): exit 1")),
 ("build", "w23 planted once", r"in place of the handler - 1 line replaced", ("1 line", "0 line")),
 ("build", "the edit set: 3 files, 0 lines removed", r"before -> after \(diff -ruN\): files 3 · .* removed lines \(\^-\[\^-\]\): 0$", ("files 3", "files 2")),
 ("build", "the three files named", r"the files: tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity\.java tiffinbox-web/src/test/java/com/tiffinbox/web/DefaultLogoutTest\.java tiffinbox-web/src/test/java/com/tiffinbox/web/OidcLogoutTest\.java$", ("TiffinBoxSecurity", "TiffinBoxOAuth2Users")),
 ("build", "TiffinBoxSecurity: 4 lines added, 0 removed", r"^  4 0 tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity\.java$", ("  4 0", "  5 0")),
 ("build", "after/ = c10-tiffinbox", r"after/ = c10-tiffinbox byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "before/ = c10-unit22/after", r"before/ = c10-unit22/after byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "no harness / probe text shipped", r"WhoAmI23 / ProbeS4 / PROBE t23b / DRAFT in after/: 0 files", ("0 files", "1 files")),
 # default
 ("default", "29 filters in the default chain", r"chain \[any request\]: 29 filters:", ("29 filters", "31 filters")),
 ("default", "no OAuth2 filter in the default chain", r"chain \[any request\]: 29 filters: (?!.*OAuth2)[^\n]*$", ("'LogoutFilter'", "'OAuth2LoginAuthenticationFilter'")),
 ("default", "0 log lines naming OAuth2", r"log lines naming OAuth2 / ClientRegistration: 0$", (": 0", ": 1")),
 ("default", "0 provider links on /login", r"/login page: provider links \(/oauth2/authorization/\)=0 ", ("=0 ", "=1 ")),
 ("default", "default logout (page request) 302 /login?logout", r"POST /logout \(Accept: text/html, with the page's _csrf\): STATUS 302 Location: " + T + r"/login\?logout$", ("STATUS 302", "STATUS 204")),
 ("default", "default logout (no Accept) 204", r"POST /logout \(no Accept header, with the page's _csrf\): STATUS 204 Location: $", ("STATUS 204", "STATUS 302")),
 # kc
 ("kc", "the image by digest present, run with --pull never", r"image present before the start \(docker image inspect by digest\): yes", ("yes", "no")),
 ("kc", "published on 127.0.0.1 only", r"published: 8080/tcp -> 127\.0\.0\.1:21622 ", ("127.0.0.1:21622", "0.0.0.0:21622")),
 ("kc", "Keycloak 26.8.2", r"version: Keycloak 26\.8\.2", ("26.8.2", "26.8.1")),
 ("kc", "realm created", r"create realm \(one POST /admin/realms\): 201", (": 201", ": 409")),
 ("kc", "post-logout redirects set on the client", r"post\.logout\.redirect\.uris=http://127\.0\.0\.1:21620/\*", ("21620/*", "unset")),
 # idtoken
 ("idtoken", "o23 chain: 31 filters with the two OAuth2 filters", r"chain \[any request\]: 31 filters: .*'OAuth2AuthorizationRequestRedirectFilter'.*'OAuth2LoginAuthenticationFilter'", ("31 filters", "29 filters")),
 ("idtoken", "TRACE live before any count", r"TRACE live: lines at TRACE level in the log after the start: yes", ("yes", "no")),
 ("idtoken", "genuine sign-in: PKCE + nonce on the authorize URL", r"authorize -> " + K + r"/realms/tiffinbox/protocol/openid-connect/auth .*scope=openid profile email .*nonce=<43> code_challenge=<43> code_challenge_method=S256", ("nonce=<43>", "nonce=<0>")),
 ("idtoken", "genuine callback 302 /", r"--- 1 genuine[^\n]*\n(.*\n)*?    callback: STATUS 302 Location: " + T + r"/\n", ("Location: http://127.0.0.1:21620/\n", "Location: http://127.0.0.1:21620/login?error\n")),
 ("idtoken", "the principal: DefaultOidcUser, name asha", r"whoami: authentication=OAuth2AuthenticationToken name=asha principal=DefaultOidcUser ", ("principal=DefaultOidcUser", "principal=DefaultOAuth2User")),
 ("idtoken", "OWNER from TiffinBox's row (U22's mapping) beside OIDC_USER", r"authorities=\[[^\]]*OIDC_USER[^\]]*OWNER[^\]]*\]", ("OWNER", "OWNEX")),
 ("idtoken", "the ID token's claim names counted", r"idToken\.claims\(19\)=\[acr, at_hash, aud, auth_time, azp, email, email_verified, exp, family_name, given_name, iat, iss, jti, name, nonce, preferred_username, sid, sub, typ\]", ("claims(19)", "claims(18)")),
 ("idtoken", "iss / aud / nonce present", r" iss=" + K + r"/realms/tiffinbox aud=\[tiffinbox-web\] nonce=present ", ("nonce=present", "nonce=absent")),
 ("idtoken", "the userinfo's claim names counted", r"userInfo\(7\)=\[email, email_verified, family_name, given_name, name, preferred_username, sub\] registration=keycloak", ("userInfo(7)", "userInfo(6)")),
 ("idtoken", "the genuine page has no alert", r"the page a person sees first \(/login, fresh jar\): no alert element", ("no alert element", "'Invalid credentials' in 1 alert element(s)")),
 # nonce
 ("nonce", "crafted: the two nonces differed", r"nonces equal before: False", ("False", "True")),
 ("nonce", "crafted nonce -> /login?error", r"--- 2 [^\n]*\n(.*\n)*?    callback: STATUS 302 Location: " + T + r"/login\?error\n", ("/login?error\n", "/\n")),
 ("nonce", "TRACE [invalid_nonce] 0 -> 1", r"TRACE \[invalid_nonce\] lines: 0 -> 1 ", ("0 -> 1", "0 -> 0")),
 ("nonce", "crafted: not signed in after", r"TRACE \[invalid_nonce\] lines: [^\n]* whoami after: 302$", ("after: 302", "after: 200")),
 ("nonce", "replay: authorization_request_not_found +1, invalid_nonce unchanged", r"the same callback again, same jar \(signed in\): STATUS 302 Location: " + T + r"/login\?error · TRACE \[authorization_request_not_found\]: (\d+) -> (\d+) · \[invalid_nonce\]: 1 -> 1 \(unchanged\)", ("1 -> 1 (unchanged)", "1 -> 2 (unchanged)")),
 ("nonce", "the crafted nonce's page text", r"TRACE \[invalid_nonce\] lines: 0 -> 1[^\n]*\n    the page \(/login\?error, this jar\): 'Invalid credentials' in 3 alert element\(s\)", ("in 3 alert", "in 0 alert")),
 ("nonce", "the replay's page text", r"whoami after the replay: 200\n    the page \(/login\?error, this jar\): 'Invalid credentials' in 3 alert element\(s\)", ("in 3 alert", "in 0 alert")),
 # userinfo
 ("userinfo", "no openid: authorize carries no nonce, callback -> /login?error", r"scope=profile email state=<\d+> redirect_uri=" + T + r"/login/oauth2/code/keycloak-plain code_challenge=<43> code_challenge_method=S256\n    callback: STATUS 302 Location: " + T + r"/login\?error", ("/login?error", "/")),
 ("userinfo", "TRACE [invalid_user_info_response] 0 -> 1", r"TRACE \[invalid_user_info_response\] lines: 0 -> 1 ", ("0 -> 1", "0 -> 0")),
 ("userinfo", "no-openid page text", r"TRACE \[invalid_user_info_response\] lines: 0 -> 1[^\n]*\n    the page \(/login\?error, this jar\): 'Invalid credentials' in 3 alert element\(s\)", ("in 3 alert", "in 0 alert")),
 ("userinfo", "Spring's log line: userinfo 403", r"\[invalid_user_info_response\] An error occurred while attempting to retrieve the UserInfo Resource: 403 Forbidden", ("403 Forbidden", "401 Unauthorized")),
 ("userinfo", "Keycloak's own answer without openid: 403 insufficient_scope", r"\[profile email\] authorize[^\n]*\n[^\n]*id_token: absent\n      userinfo: STATUS 403 · WWW-Authenticate: Bearer realm=\"<realm>\", error=\"insufficient_scope\"", ("STATUS 403", "STATUS 200")),
 ("userinfo", "with openid: 200 and claim names", r"\[openid profile email\] authorize[^\n]*\n[^\n]*\n      userinfo: STATUS 200 · WWW-Authenticate:  · body: claim names \(7\)", ("userinfo: STATUS 200", "userinfo: STATUS 401")),
 ("userinfo", "Keycloak's ID token (no nonce sent by curl): 18 claim names", r"id_token: 3 parts, claim names \(18\) ", ("(18)", "(19)")),
 ("userinfo", "#433: A at userinfo 200 before the replay", r"at userinfo BEFORE the replay:\n      userinfo: STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("userinfo", "#433: the replayed code refused", r"the same code again \(its second use[^\n]*\): STATUS 400 · \{'error': 'invalid_grant'", ("STATUS 400", "STATUS 200")),
 ("userinfo", "#433: A at userinfo 401 after the replay", r"A at userinfo AFTER the replay:\n      userinfo: STATUS 401 ", ("STATUS 401", "STATUS 200")),
 # logout
 ("logout", "default: logout 302 /login?logout", r"\[lo-default\] POST /logout: STATUS 302 -> " + T + r"/login logout=<0>", ("STATUS 302", "STATUS 204")),
 ("logout", "default: signed back in with NO password", r"\[lo-default\] \"Sign in with\" again, SAME jar: Keycloak answers STATUS 302 -> " + T + r"/login/oauth2/code/keycloak [^\n]*code=<\d+> · password form: 0 \(NO password asked\)", ("password form: 0", "password form: 1")),
 ("logout", "default: TiffinBox signed in again", r"\[lo-default\] \.\.\. TiffinBox's callback STATUS 302 -> " + T + r"/ · GET /customers/new: 200", ("new: 200", "new: 302")),
 ("logout", "default: no LOGOUT in Keycloak's list", r"after the default round: LOGOUT events: 0 \[\]", ("events: 0", "events: 1")),
 ("logout", "this unit: logout -> Keycloak's end-session with the two parameters", r"\[lo-oidc\] POST /logout: STATUS 302 -> " + K + r"/realms/tiffinbox/protocol/openid-connect/logout id_token_hint=<\d+> post_logout_redirect_uri=<\d+>", ("openid-connect/logout", "openid-connect/auth")),
 ("logout", "this unit: Keycloak returns to /login?logout", r"\[lo-oidc\] Keycloak's logout endpoint: STATUS 302 -> " + T + r"/login\?logout", ("STATUS 302", "STATUS 200")),
 ("logout", "this unit: the password form again", r"\[lo-oidc\] \"Sign in with\" again, SAME jar: Keycloak answers STATUS 200 · password form: 1$", ("password form: 1", "password form: 0")),
 ("logout", "this unit: one LOGOUT by tiffinbox-web", r"after this unit's round: LOGOUT events: 1 \['tiffinbox-web'\]", ("events: 1", "events: 0")),
 # wrong
 ("wrong", "wrong: logout 302 /login?logout", r"\[lo-wrong\] POST /logout: STATUS 302 -> " + T + r"/login logout=<0> · Set-Cookie on the answer: [^\n]*", ("Set-Cookie", "Set-Kookie")),
 ("wrong", "wrong: signed out of TiffinBox", r"\[lo-wrong\] GET /customers/new after logout: 302", ("logout: 302", "logout: 200")),
 ("wrong", "wrong: Keycloak signs her back in with NO password", r"\[lo-wrong\] \"Sign in with\" again, SAME jar: Keycloak answers STATUS 302 -> [^\n]*· password form: 0 \(NO password asked\)", ("password form: 0", "password form: 1")),
 ("wrong", "wrong: TiffinBox signed in again", r"\[lo-wrong\] \.\.\. TiffinBox's callback STATUS 302 -> " + T + r"/ · GET /customers/new: 200", ("new: 200", "new: 302")),
 ("wrong", "wrong: no LOGOUT at Keycloak", r"after the wrong solution's round: LOGOUT events: 0 \[\]", ("events: 0", "events: 1")),
 ("wrong", "wrong: the event list cleared first", r"WRONG [^\n]*\n  Keycloak's event list cleared \(DELETE /admin/realms/tiffinbox/events\): 204", (": 204", ": 401")),
 # sweep
 ("sweep", "container removed, counts equal", r"equal to before: yes", ("yes", "no")),
 ("sweep", "0 JVMs, 0 listeners", r"this run's JVMs still alive: 0 · listeners 21600-21699: 0", ("alive: 0", "alive: 1")),
 # exercise
 ("exercise", "broken FAILs on the Location (bash)", r"^bash broken \(exercise/TiffinBoxSecurity\.java\): FAIL \( logoutGoesThroughTheProvidersEndSessionEndpoint:FAIL Location not the provider's logout[^\n]*· exit 1$", ("FAIL (", "PASS (")),
 ("exercise", "solution PASSes (bash)", r"^bash solution \(exercise/solution/TiffinBoxSecurity\.java\): PASS \( logoutGoesThroughTheProvidersEndSessionEndpoint:green \) · exit 0$", ("PASS", "FAIL")),
 ("exercise", "refused by name (bash)", r"^bash refused \(exercise/refused/TiffinBoxSecurity\.java\): FAIL \([^\n]*REFUSED BY NAME: deleteCookies\(\"JSESSIONID\"\) / invalidateHttpSession\(true\)[^\n]*· exit 1$", ("REFUSED BY NAME", "REFUSED")),
 ("exercise", "broken FAILs (zsh -f)", r"^zsh -f broken [^\n]*: FAIL \( logoutGoesThroughTheProvidersEndSessionEndpoint:FAIL [^\n]*· exit 1$", ("FAIL (", "PASS (")),
 ("exercise", "solution PASSes (zsh -f)", r"^zsh -f solution [^\n]*: PASS \( logoutGoesThroughTheProvidersEndSessionEndpoint:green \) · exit 0$", ("PASS", "FAIL")),
 ("exercise", "refused by name (zsh -f)", r"^zsh -f refused [^\n]*REFUSED BY NAME[^\n]*· exit 1$", ("REFUSED BY NAME", "REFUSED")),
]

def run(name, text):
    for cap, label, rx, _ in C:
        if cap == name and not re.search(rx, text, re.M):
            return label
    return None

if sys.argv[1] == "check":
    bad = run(sys.argv[2], open(sys.argv[3]).read())
    if bad: print(f"chk23 {sys.argv[2]}: NOT HELD: {bad}"); sys.exit(1)
    sys.exit(0)
if sys.argv[1] == "selftest":
    out = sys.argv[2]; red = 0; stayed = []
    for cap, label, rx, (old, new) in C:
        if cap in ("plants",): continue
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
