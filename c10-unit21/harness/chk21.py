"""c10-unit21/harness/chk21.py — ONE CHECK PER CLAIM over the masked captures, each beside a plant that must turn it red.
  python3 -I -B chk21.py check NAME FILE     every check of capture NAME must hold (exit 1 names the first that does not)
  python3 -I -B chk21.py numbers OUTDIR      every number the script may say, read off the captures (never typed)
  python3 -I -B chk21.py selftest OUTDIR     each check run on a planted copy of its capture: the plant (OLD -> NEW inside the matched text,
                                             once) must turn THAT check red, and the unplanted capture must keep it green (the control)
A check is (capture, label, regex, plant). The plant changes the one thing the claim is about (a status, a count, a name), so a check that
cannot fail, or that cannot tell the claim from its opposite, shows up here as a plant that stays green."""
import re, sys, os

C = [
 # build
 ("build", "after/ builds offline, 0 downloads", r"mvn -o package \(after/\): exit 0 · Downloading from: 0 · the jar: present", ("exit 0", "exit 1")),
 ("build", "the edit set: 6 files, 1 line removed", r"before -> after \(diff -ruN\): files 6 · .* removed lines \(\^-\[\^-\]\): 1$", ("files 6", "files 5")),
 ("build", "the six files named", r"the files: tiffinbox-web/pom\.xml tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity\.java tiffinbox-web/src/main/resources/application-oauth2\.yaml tiffinbox-web/src/test/java/com/tiffinbox/web/NoOAuth2ClientByDefaultTest\.java tiffinbox-web/src/test/java/com/tiffinbox/web/OAuth2LoginTest\.java tiffinbox-web/src/test/java/com/tiffinbox/web/OAuth2ProfileYamlTest\.java$", ("application-oauth2.yaml", "application.yaml")),
 ("build", "after/ = c10-tiffinbox", r"after/ = c10-tiffinbox byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "no ProbeS4 / DRAFT shipped", r"ProbeS4 / DRAFT in after/: 0 files", ("0 files", "1 files")),
 # default (S10.2 / S10.100)
 ("default", "default chain 29, no OAuth2 filter", r"chain \[any request\]: 29 filters: \[(?![^\]]*OAuth2)[^\]]*\]", ("'LogoutFilter', ", "'LogoutFilter', 'OAuth2AuthorizationRequestRedirectFilter', ")),
 ("default", "default: /oauth2/authorization/keycloak -> 302 /login", r"GET /oauth2/authorization/keycloak: STATUS 302 Location: http://127\.0\.0\.1:21600/login$", ("21600/login", "21602/realms/tiffinbox/protocol/openid-connect/auth")),
 ("default", "default login page: 0 provider links", r"/login page: oauth2 links=0 forms=2", ("links=0", "links=1")),
 ("default", "default log: 0 lines name OAuth2 / ClientRegistration", r"log lines naming OAuth2 / ClientRegistration: 0$", (": 0", ": 4")),
 # kc
 ("kc", "Keycloak 26.8.2 by digest, image present before (no pull)", r"image present before the start \(docker image inspect by digest\): yes", ("yes", "no")),
 ("kc", "the version read off the container", r"version: Keycloak 26\.8\.2$", ("26.8.2", "26.0.0")),
 ("kc", "the realm's code lifespan 60 s, events on", r"realm read back: \{'accessTokenLifespan': 300, 'accessCodeLifespan': 60, 'eventsEnabled': True\}", ("True", "False")),
 ("kc", "tiffinbox-web is confidential (a secret), PKCE not forced by the provider", r"client tiffinbox-web read back: publicClient=False clientAuthenticatorType=client-secret .* pkce attribute=unset$", ("publicClient=False", "publicClient=True")),
 # signin
 ("signin", "profile chain 31: the two filters, each in its place", r"chain \[any request\]: 31 filters: \[.*'LogoutFilter', 'OAuth2AuthorizationRequestRedirectFilter', 'GenerateOneTimeTokenFilter', 'OAuth2LoginAuthenticationFilter', 'TotpFilter'", ("'OAuth2LoginAuthenticationFilter', ", "")),
 ("signin", "the login page's link, its text the issuer URL", r'/login page: oauth2 links=href="/oauth2/authorization/keycloak" forms=2 link-text=http://127\.0\.0\.1:21602/realms/tiffinbox$', ("link-text=http://127.0.0.1:21602/realms/tiffinbox", "link-text=Keycloak")),
 ("signin", "anonymous: a signed-in page sends to /login", r"anonymous GET /customers/new: STATUS 302 Location: http://127\.0\.0\.1:21600/login$", ("STATUS 302", "STATUS 200")),
 ("signin", "the redirect Spring builds: PKCE S256 + nonce + state on a client with a secret", r"GET /oauth2/authorization/keycloak: STATUS 302 -> http://127\.0\.0\.1:21602/realms/tiffinbox/protocol/openid-connect/auth response_type=code client_id=tiffinbox-web scope=openid profile email state=<44> redirect_uri=http://127\.0\.0\.1:21600/login/oauth2/code/keycloak nonce=<43> code_challenge=<43> code_challenge_method=S256$", ("code_challenge=<43> ", "")),
 ("signin", "Keycloak's page asks for the password", r"Keycloak's authorize: STATUS 200 title=Sign in to tiffinbox password form=1$", ("form=1", "form=0")),
 ("signin", "the callback's four names", r"credentials POST -> http://127\.0\.0\.1:21600/login/oauth2/code/keycloak state=<44> session_state=<24> iss=http://127\.0\.0\.1:21602/realms/tiffinbox code=<98>$", ("code=<98>", "error=access_denied")),
 ("signin", "the callback: 302 to the saved request, a new session id", r"TiffinBox's callback: STATUS 302 Location: http://127\.0\.0\.1:21600/dashboard\?continue · JSESSIONID before=md5:<12> after=md5:<12> · changed: yes$", ("changed: yes", "changed: no")),
 ("signin", "signed in: a signed-in page answers 200", r"GET /customers/new \(any signed-in user\) signed in through Keycloak: STATUS 200$", ("STATUS 200", "STATUS 302")),
 ("signin", "Keycloak's asha is not an OWNER: /dashboard 403", r"GET /dashboard \(OWNER\) as Keycloak's asha: STATUS 403$", ("STATUS 403", "STATUS 200")),
 ("signin", "TiffinBox's client log: the discovery GET once", r"HTTP GET /realms/tiffinbox/\.well-known/openid-configuration: 1$", (": 1", ": 0")),
 ("signin", "TiffinBox's client log: the token POST not in it", r"HTTP POST /realms/tiffinbox/protocol/openid-connect/token: 0$", (": 0", ": 1")),
 ("signin", "TiffinBox's client log: the userinfo GET once", r"HTTP GET /realms/tiffinbox/protocol/openid-connect/userinfo: 1$", (": 1", ": 0")),
 ("signin", "replayed callback (fresh client) -> /login?error", r"replayed in a fresh client that started its own sign-in: STATUS 302 Location: http://127\.0\.0\.1:21600/login\?error$", ("login?error", "dashboard?continue")),
 ("signin", "replayed callback: the page's text read", r"replayed in a fresh client.*\n  the page it lands on says: 'Invalid credentials' in \d+ alert element\(s\)$", ("'Invalid credentials'", "'Signed in'")),
 ("signin", "replayed callback (signed-in client) -> /login?error, its page read", r"replayed in the signed-in client: STATUS 302 Location: http://127\.0\.0\.1:21600/login\?error\n  the page it lands on says: 'Invalid credentials' in \d+ alert element\(s\)$", ("login?error", "")),
 ("signin", "tampered state -> /login?error, its page read", r"tampered state: STATUS 302 Location: http://127\.0\.0\.1:21600/login\?error\n  the page it lands on says: 'Invalid credentials' in \d+ alert element\(s\)$", ("login?error", "")),
 ("signin", "the same code with the genuine state signs in: the code was unspent", r"then the genuine state, the SAME code: STATUS 302 Location: http://127\.0\.0\.1:21600/\nGET /customers/new after it: STATUS 200$", ("STATUS 200", "STATUS 302")),
 ("signin", "the refusals' reason off the TRACE line", r"\[authorization_request_not_found\] x[1-9]", ("authorization_request_not_found", "invalid_nonce")),
 ("signin", "Keycloak's own event list: LOGIN then CODE_TO_TOKEN by tiffinbox-web, twice, no error event", r"its own event list \(type, client; oldest first\): 4 \[\('LOGIN', 'tiffinbox-web'\), \('CODE_TO_TOKEN', 'tiffinbox-web'\), \('LOGIN', 'tiffinbox-web'\), \('CODE_TO_TOKEN', 'tiffinbox-web'\)\]$", ("('CODE_TO_TOKEN', 'tiffinbox-web'), ('LOGIN'", "('CODE_TO_TOKEN_ERROR', 'tiffinbox-web', 'invalid_code'), ('LOGIN'")),
 # browser (sealed headless Chrome, its DevTools network events: what the network tab lists)
 ("browser", "Chrome ran sealed (dead proxy, resolver NOTFOUND but loopback)", r"^Chrome: Google Chrome <version> \(headless; c10-unit17's flags - dead proxy 127\.0\.0\.1:9, resolver MAP \* ~NOTFOUND", ("dead proxy", "a live proxy")),
 ("browser", "the login page's provider link, its text the issuer URL", r'the page.s provider link: /oauth2/authorization/keycloak "http://127\.0\.0\.1:21602/realms/tiffinbox"$', ('"http://127.0.0.1:21602/realms/tiffinbox"', '"Keycloak"')),
 ("browser", "network tab: the link, then the 302 to Keycloak's auth with PKCE S256 + nonce + state", r"^    GET TiffinBox /oauth2/authorization/keycloak\n    GET Keycloak /realms/tiffinbox/protocol/openid-connect/auth \? response_type=code client_id=tiffinbox-web scope=openid profile email state=<44> redirect_uri=http://127\.0\.0\.1:21600/login/oauth2/code/keycloak nonce=<43> code_challenge=<43> code_challenge_method=S256 \(after 302\)$", ("code_challenge=<43> ", "")),
 ("browser", "Keycloak's page with a password field", r'title "Sign in to tiffinbox" · password field: true$', ("true", "false")),
 ("browser", "network tab: the credentials POST (field names only)", r"^    POST Keycloak /realms/tiffinbox/login-actions/authenticate \? .* \[form fields: username, password, credentialId\]$", ("username, password", "username")),
 ("browser", "network tab: the 302 back to TiffinBox's callback with its four names", r"^    GET TiffinBox /login/oauth2/code/keycloak \? state=<44> session_state=<24> iss=http://127\.0\.0\.1:21602/realms/tiffinbox code=<98> \(after 302\)$", ("code=<98>", "error=access_denied")),
 ("browser", "network tab: TiffinBox's 302 to / (no saved request in this browser; / answers 404 - TiffinBox has no home page)", r"^    GET TiffinBox / \(after 302\)\n    lands on TiffinBox / · HTTP status of the page: 404$", ("(after 302)", "(after 200)")),
 ("browser", "Chrome's store: TiffinBox's JSESSIONID + Keycloak's four cookies on its realm path", r"cookie store after the sign-in \(names\): AUTH_SESSION_ID \(Keycloak path /realms/tiffinbox/\), JSESSIONID, KC_AUTH_SESSION_HASH \(Keycloak path /realms/tiffinbox/\), KEYCLOAK_IDENTITY \(Keycloak path /realms/tiffinbox/\), KEYCLOAK_SESSION \(Keycloak path /realms/tiffinbox/\)$", ("JSESSIONID, ", "")),
 ("browser", "signed in in the browser: a signed-in page 200", r"GET TiffinBox /customers/new in the same browser: GET TiffinBox /customers/new · lands on TiffinBox /customers/new · status 200$", ("status 200", "status 302")),
 ("browser", "0 requests to any other host", r"requests to any host other than TiffinBox and Keycloak: 0$", (": 0", ": 2")),
 ("browser", "Chrome stopped", r"Chrome processes left from this profile: 0 · 21607 listening: 0$", ("left from this profile: 0", "left from this profile: 1")),
 ("browser", "Keycloak's events: Chrome's sign-in added LOGIN + CODE_TO_TOKEN by tiffinbox-web (6 in all)", r"Keycloak's event list again \(oldest first\): 6 \[(\('LOGIN', 'tiffinbox-web'\), \('CODE_TO_TOKEN', 'tiffinbox-web'\)(, )?){3}\]$", ("): 6 [", "): 5 [")),
 ("browser", "TiffinBox's client log: still no token POST; userinfo 3 (one per sign-in)", r"HTTP POST …/token 0 · HTTP GET …/userinfo 3$", ("token 0", "token 3")),
 # walk (U20's filed walk on this run's Keycloak)
 ("walk", "a code exchanged once: 200", r"A-genuine \[code A, age=<s> s, before on this code: none\]: STATUS 200 names=", ("STATUS 200", "STATUS 400")),
 ("walk", "the same code again: 400 Code not valid", r"A-replay \[code A, age=<s> s, before on this code: A-genuine\]: STATUS 400 error=invalid_grant description='Code not valid'$", ("Code not valid", "ok")),
 ("walk", "HOOK: the replayed code's token now 401 user_session_not_found", r"A's access token \(its code was replayed once after the exchange\): STATUS 401 WWW-Authenticate: Bearer realm=\"tiffinbox\", error=\"invalid_token\", error_description=\"user_session_not_found\"", ("STATUS 401", "STATUS 200")),
 ("walk", "HOOK control: E's token (its code used once) 200", r"E's access token \(its code used once\): STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("walk", "no verifier: 400 PKCE code verifier not specified (S10.99's provider end)", r"N-no-verifier \[code N, age=<s> s, before on this code: none\]: STATUS 400 error=invalid_grant description='PKCE code verifier not specified'$", ("not specified", "accepted")),
 ("walk", "the refused exchange burned code N", r"N-genuine-after \[code N, age=<s> s, before on this code: N-no-verifier\]: STATUS 400 error=invalid_grant description='Code not valid'$", ("STATUS 400", "STATUS 200")),
 ("walk", "wrong verifier: Code mismatch", r"B-wrong-verifier \[code B, age=<s> s, before on this code: none\]: STATUS 400 error=invalid_grant description='PKCE verification failed: Code mismatch'$", ("Code mismatch", "ok")),
 ("walk", "garbled signature 401, E's again 200", r"signature garbled \(8 chars\): STATUS 401 .*Token verification failed.*\n  E's unmodified token again, after the garbled one \(the control in the same breath\): STATUS 200$", ("STATUS 401", "STATUS 200")),
 # exercise
 ("exercise", "bash: broken FAIL on OAuth2LoginTest", r"^bash broken \(exercise/TiffinBoxSecurity\.java\): FAIL \( OAuth2LoginTest:FAIL NoOAuth2ClientByDefaultTest:green \) · exit 1$", ("FAIL ( OAuth2LoginTest:FAIL", "PASS ( OAuth2LoginTest:green")),
 ("exercise", "bash: solution PASS", r"^bash solution \(exercise/solution/TiffinBoxSecurity\.java\): PASS \( OAuth2LoginTest:green NoOAuth2ClientByDefaultTest:green \) · exit 0$", ("PASS", "FAIL")),
 ("exercise", "bash: refused BY NAME (unconditional) FAIL on the default context", r"^bash refused \(exercise/refused/TiffinBoxSecurity\.java — oauth2Login\(\) unconditional\): FAIL \( OAuth2LoginTest:green NoOAuth2ClientByDefaultTest:ERROR NoSuchBeanDefinitionException \) · exit 1$", ("ERROR NoSuchBeanDefinitionException", "green")),
 ("exercise", "zsh -f: broken FAIL", r"^zsh -f broken \(exercise/TiffinBoxSecurity\.java\): FAIL \( OAuth2LoginTest:FAIL NoOAuth2ClientByDefaultTest:green \) · exit 1$", ("FAIL ( OAuth2LoginTest:FAIL", "PASS ( OAuth2LoginTest:green")),
 ("exercise", "zsh -f: solution PASS", r"^zsh -f solution \(exercise/solution/TiffinBoxSecurity\.java\): PASS \( OAuth2LoginTest:green NoOAuth2ClientByDefaultTest:green \) · exit 0$", ("PASS", "FAIL")),
 ("exercise", "zsh -f: refused BY NAME FAIL", r"^zsh -f refused \(exercise/refused/TiffinBoxSecurity\.java — oauth2Login\(\) unconditional\): FAIL \( OAuth2LoginTest:green NoOAuth2ClientByDefaultTest:ERROR NoSuchBeanDefinitionException \) · exit 1$", ("ERROR NoSuchBeanDefinitionException", "green")),
 # sweep
 ("sweep", "container removed, images and volumes equal", r"after: images <n> volumes <n> · equal to before: yes", ("yes", "no")),
 ("sweep", "no JVM, no listener in the band", r"this run's JVMs still alive: 0 · listeners 21600-21699: 0$", ("alive: 0", "alive: 1")),
]

def ok(rx, text): return re.search(rx, text, re.M) is not None

def check(name, text):
    bad = [lbl for (n, lbl, rx, _) in C if n == name and not ok(rx, text)]
    return bad

def numbers(outdir):
    r = lambda n: open(os.path.join(outdir, n + ".m")).read()
    b, d, s, w = r("build"), r("default"), r("signin"), r("walk")
    g = lambda rx, t, i=1: (re.search(rx, t, re.M) or [None, "MISSING"] * 3)[i] if re.search(rx, t, re.M) else "MISSING"
    out = [
      f"edit set files: {g(r'files (\d+) ·', b)} · added lines starting with a non-'+' character (blank lines excluded): {g(r'blank lines excluded\): (\d+)', b)} · added lines in all: {g(r'added lines in all \(\^\+ minus the \+\+\+ headers\): (\d+)', b)} · removed: {g(r'removed lines \(\^-\[\^-\]\): (\d+)', b)}",
      f"default chain filters: {g(r'chain \[any request\]: (\d+) filters', d)} · profile chain filters: {g(r'chain \[any request\]: (\d+) filters', s)}",
      f"callback parameter names: {len(re.findall(r'(?:^| )(\w+)=', g(r'credentials POST -> \S+ (.*)$', s)))} · state length: {g(r'state=<(\d+)>', s)} · nonce length: {g(r'nonce=<(\d+)>', s)} · code_challenge length: {g(r'code_challenge=<(\d+)>', s)} · code length: {g(r'code=<(\d+)>', s)}",
      f"Keycloak events (tiffinbox-web): {g(r'oldest first\): (\d+) \[', s)} · authorization_request_not_found lines: {g(r'\[authorization_request_not_found\] x(\d+)', s)} · 'Invalid credentials' alert elements on the replayed page: {g(r'fresh client.*\n  the page it lands on says: .Invalid credentials. in (\d+) alert', s)}",
      f"statuses: dashboard {g(r'as Keycloak.s asha: STATUS (\d+)', s)} · replay token {g(r'A-replay .*STATUS (\d+)', w)} · replayed code's token at userinfo {g(r'replayed once after the exchange\): STATUS (\d+)', w)} · E's {g(r'its code used once\): STATUS (\d+)', w)} · no verifier {g(r'N-no-verifier .*STATUS (\d+)', w)}",
    ]
    return out

def main():
    mode = sys.argv[1]
    if mode == "check":
        name, f = sys.argv[2], sys.argv[3]; t = open(f).read()
        if not any(n == name for (n, *_ ) in C) and name not in ("numbers", "plants"): print(f"chk21: no checks for {name}"); return 1
        if name == "numbers": return 0 if "MISSING" not in t else 1
        if name == "plants": return 0 if re.search(r"^ALL \d+ PLANTS RED, \d+ CONTROLS GREEN$", t, re.M) else 1
        bad = check(name, t)
        if bad: print(f"chk21 {name}: NOT HOLDING: {bad}"); return 1
        print(f"chk21 {name}: {sum(1 for c in C if c[0]==name)} checks hold"); return 0
    if mode == "numbers":
        for l in numbers(sys.argv[2]): print(l)
        return 0
    if mode == "selftest":
        red = 0; green = 0; fails = []
        for (n, lbl, rx, (old, new)) in C:
            t = open(os.path.join(sys.argv[2], n + ".m")).read()
            m = re.search(rx, t, re.M)
            if not m: fails.append(f"{n}: {lbl}: the control is red"); continue
            green += 1
            span = m.group(0)
            if old not in span: fails.append(f"{n}: {lbl}: the plant's text is not in the match"); continue
            planted = t[:m.start()] + span.replace(old, new, 1) + t[m.end():]
            if ok(rx, planted): fails.append(f"{n}: {lbl}: PLANT STAYED GREEN")
            else: red += 1; print(f"  red on its plant: {n}: {lbl}  ({old!r} -> {new!r})")
        for f in fails: print("  FAIL " + f)
        if fails: return 1
        print(f"ALL {red} PLANTS RED, {green} CONTROLS GREEN"); return 0
    return 2

sys.exit(main())
