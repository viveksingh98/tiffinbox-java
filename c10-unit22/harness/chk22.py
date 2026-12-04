"""c10-unit22/harness/chk22.py — ONE CHECK PER CLAIM over the masked captures, each beside a plant that must turn it red (c10-unit21's chk21 form).
  python3 -I -B chk22.py check NAME FILE     every check of capture NAME must hold (exit 1 names the first that does not)
  python3 -I -B chk22.py numbers OUTDIR      every number the script may say, read off the captures (never typed)
  python3 -I -B chk22.py selftest OUTDIR     each check run on a planted copy of its capture: the plant (OLD -> NEW inside the matched text,
                                             once) must turn THAT check red, and the unplanted capture must keep it green (the control)
A check is (capture, label, regex, plant). The plant changes the one thing the claim is about (a status, a count, a name), so a check that
cannot fail, or that cannot tell the claim from its opposite, shows up here as a plant that stays green."""
import re, sys, os

T = r"http://127\.0\.0\.1:21610"
K = r"http://127\.0\.0\.1:21612"
C = [
 # build
 ("build", "after/ builds offline, 0 downloads", r"mvn -o package \(after/\): exit 0 · Downloading from: 0 · the jar: present", ("exit 0", "exit 1")),
 ("build", "the edit set: 5 files, 0 lines removed", r"before -> after \(diff -ruN\): files 5 · .* removed lines \(\^-\[\^-\]\): 0$", ("files 5", "files 4")),
 ("build", "the five files named", r"the files: tiffinbox-core/src/main/java/com/tiffinbox/AppUserRepository\.java tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxOAuth2Users\.java tiffinbox-web/src/main/resources/application-oauth2\.yaml tiffinbox-web/src/test/java/com/tiffinbox/web/OAuth2AccountLinkTest\.java tiffinbox-web/src/test/java/com/tiffinbox/web/OAuth2ProfileYamlTest\.java$", ("TiffinBoxOAuth2Users", "TiffinBoxSecurity")),
 ("build", "after/ = c10-tiffinbox", r"after/ = c10-tiffinbox byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "before/ = c10-unit21/after", r"before/ = c10-unit21/after byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "no ProbeS4 / DRAFT shipped", r"ProbeS4 / DRAFT in after/: 0 files", ("0 files", "1 files")),
 ("build", "variant W planted once and built", r"variant W \(the wrong solution\): /dashboard hasAnyAuthority\(\"OWNER\", \"OIDC_USER\"\) - 1 rule replaced\n(.*\n)*mvn -o package \(bw\): exit 0 · Downloading from: 0$", ("1 rule", "0 rule")),
 ("build", "variant E planted once and built", r"variant E \(the name matched exactly\): findById\(name\) - 1 call replaced\n(.*\n)*mvn -o package \(be\): exit 0 · Downloading from: 0$", ("1 call", "0 call")),
 # presets (Google etc. as TEXT off the jar, no request)
 ("presets", "the reader ran sealed (dead SOCKS proxy) and exited 0, nothing on stderr", r"dead SOCKS proxy \(127\.0\.0\.1:9\).*\nreader: exit 0 · stderr lines 0$", ("exit 0", "exit 1")),
 ("presets", "GOOGLE: endpoints, issuer, three scopes, sub, client_secret_basic, PKCE required", r"^GOOGLE: authorization=https://accounts\.google\.com/o/oauth2/v2/auth token=https://www\.googleapis\.com/oauth2/v4/token userInfo=https://www\.googleapis\.com/oauth2/v3/userinfo jwkSet=https://www\.googleapis\.com/oauth2/v3/certs issuer=https://accounts\.google\.com scopes=\[openid, profile, email\] userNameAttribute=sub clientAuth=client_secret_basic grant=authorization_code redirect=\{baseUrl\}/\{action\}/oauth2/code/\{registrationId\} requireProofKey=true$", ("clientAuth=client_secret_basic", "clientAuth=client_secret_post")),
 ("presets", "GITHUB: no issuer, no key set (no OIDC)", r"^GITHUB: .* jwkSet=null issuer=null scopes=\[read:user\] userNameAttribute=id ", ("issuer=null", "issuer=https://github.com")),
 ("presets", "FACEBOOK: no issuer, client_secret_post", r"^FACEBOOK: .* jwkSet=null issuer=null .* clientAuth=client_secret_post ", ("issuer=null", "issuer=https://facebook.com")),
 ("presets", "X: no issuer", r"^X: .* jwkSet=null issuer=null scopes=\[users\.read, tweet\.read\] ", ("issuer=null", "issuer=https://x.com")),
 ("presets", "OKTA without a domain: build() throws", r"^OKTA: build\(\) without a domain -> IllegalArgumentException: authorizationUri cannot be empty$", ("IllegalArgumentException", "OK")),
 ("presets", "OKTA with your domain: OIDC scopes, sub", r"^OKTA with your domain's endpoints: scopes=\[openid, profile, email\] userNameAttribute=sub clientAuth=client_secret_basic requireProofKey=true$", ("userNameAttribute=sub", "userNameAttribute=id")),
 ("presets", "a plain registration: client_secret_basic, PKCE required", r"^a plain ClientRegistration \(no preset\): clientAuth=client_secret_basic requireProofKey=true$", ("requireProofKey=true", "requireProofKey=false")),
 ("presets", "five presets", r"^presets: 5$", ("5", "4")),
 # default (S10.2 / S10.100)
 ("default", "default chain 29, no OAuth2 filter", r"chain \[any request\]: 29 filters: \[(?![^\]]*OAuth2)[^\]]*\]", ("'LogoutFilter', ", "'LogoutFilter', 'OAuth2AuthorizationRequestRedirectFilter', ")),
 ("default", "default: /oauth2/authorization/keycloak -> 302 /login", r"GET /oauth2/authorization/keycloak: STATUS 302 Location: " + T + r"/login$", ("21610/login", "21612/realms/tiffinbox/protocol/openid-connect/auth")),
 ("default", "default login page: 0 provider links", r"/login page: oauth2 links=0 forms=2", ("links=0", "links=1")),
 ("default", "default log: 0 lines name OAuth2 / ClientRegistration", r"log lines naming OAuth2 / ClientRegistration: 0$", (": 0", ": 4")),
 # kc
 ("kc", "Keycloak 26.8.2 by digest, image present before (no pull)", r"image present before the start \(docker image inspect by digest\): yes", ("yes", "no")),
 ("kc", "the version read off the container", r"version: Keycloak 26\.8\.2$", ("26.8.2", "26.0.0")),
 ("kc", "tiffinbox-web is confidential (a secret)", r"client tiffinbox-web read back: publicClient=False clientAuthenticatorType=client-secret ", ("publicClient=False", "publicClient=True")),
 ("kc", "THE CASE MEASUREMENT: created as Asha, Keycloak stores asha", r"users read back \(username as Keycloak stores it; created as Asha and kiran\): \['asha', 'kiran'\]$", ("'asha'", "'Asha'")),
 # signin (the profile; the mapping on the running jar)
 ("signin", "profile chain 31 with the two OAuth2 filters", r"chain \[any request\]: 31 filters: \[.*'OAuth2AuthorizationRequestRedirectFilter'.*'OAuth2LoginAuthenticationFilter'", ("31 filters", "29 filters")),
 ("signin", "the login page's link text is client-name", r'/login page: oauth2 links=href="/oauth2/authorization/keycloak" forms=2 link-text=Keycloak \(local\)$', ("link-text=Keycloak (local)", "link-text=http://127.0.0.1:21612/realms/tiffinbox")),
 ("signin", "HOOK x3: Keycloak's asha signs in and opens the owner's dashboard: 200, three fresh sign-ins", r"(sign-in [123] as Keycloak's asha \(created as Asha, stored as asha; TiffinBox's row Asha OWNER\): callback STATUS 302 Location: " + T + r"/dashboard\?continue · GET /dashboard \(OWNER\): STATUS 200 · GET /customers/new \(any signed-in user\): STATUS 200\n){3}", ("GET /dashboard (OWNER): STATUS 200", "GET /dashboard (OWNER): STATUS 403")),
 ("signin", "kiran (no row) signs in but is no owner: 403, a customer page 200", r"sign-in as Keycloak's kiran \(no TiffinBox row\): callback STATUS 302 Location: " + T + r"/dashboard\?continue · GET /dashboard \(OWNER\): STATUS 403 · GET /customers/new \(any signed-in user\): STATUS 200$", ("STATUS 403", "STATUS 200")),
 ("signin", "the page Asha got is the dashboard", r"the dashboard page Asha got \(sign-in 3\): title=Dashboard · TiffinBox$", ("title=Dashboard", "title=Error")),
 ("signin", "Keycloak's own events: four LOGIN + CODE_TO_TOKEN pairs by tiffinbox-web, no error", r"Keycloak.s own event list \(type, client; oldest first\): 8 \[(\('LOGIN', 'tiffinbox-web'\), \('CODE_TO_TOKEN', 'tiffinbox-web'\)(, )?){4}\]$", ("): 8 [", "): 7 [")),
 # wrong (variants on the jar)
 ("wrong", "the wrong solution: kiran (no row) opens the owner's dashboard - 200", r"variant W .*\n  Keycloak's kiran \(no TiffinBox row\): callback STATUS 302 Location: " + T + r"/dashboard\?continue · GET /dashboard \(OWNER\): STATUS 200 ", ("GET /dashboard (OWNER): STATUS 200", "GET /dashboard (OWNER): STATUS 403")),
 ("wrong", "the name matched exactly: Keycloak's asha gets 403 (her name does not arrive as 'Asha')", r"variant E .*\n  Keycloak's asha \(TiffinBox's row Asha OWNER\): callback STATUS 302 Location: " + T + r"/dashboard\?continue · GET /dashboard \(OWNER\): STATUS 403 ", ("STATUS 403", "STATUS 200")),
 # exercise
 ("exercise", "bash: broken FAIL on Asha (OWNER missing)", r"^bash broken \(exercise/TiffinBoxOAuth2Users\.java\): FAIL \( aProviderUserWithNoRowIsNotAnOwner:green theProvidersAshaOpensTheOwnersDashboard:FAIL expected 200 but was 403 theRowIsAshaAndTheKeyIsComparedAsWritten:green \) · exit 1$", ("theProvidersAshaOpensTheOwnersDashboard:FAIL", "theProvidersAshaOpensTheOwnersDashboard:green")),
 ("exercise", "bash: solution PASS", r"^bash solution \(exercise/solution/TiffinBoxOAuth2Users\.java\): PASS \( aProviderUserWithNoRowIsNotAnOwner:green theProvidersAshaOpensTheOwnersDashboard:green theRowIsAshaAndTheKeyIsComparedAsWritten:green \) · exit 0$", ("PASS", "FAIL")),
 ("exercise", "bash: refused BY NAME - kiran gets 200", r"^bash refused \(.*hasAnyAuthority\(\"OWNER\",\"OIDC_USER\"\)\): FAIL \( aProviderUserWithNoRowIsNotAnOwner:FAIL expected 403 but was 200 theProvidersAshaOpensTheOwnersDashboard:FAIL missing \"OWNER\" theRowIsAshaAndTheKeyIsComparedAsWritten:green \) · exit 1$", ("expected 403 but was 200", "green")),
 ("exercise", "zsh -f: broken FAIL", r"^zsh -f broken \(exercise/TiffinBoxOAuth2Users\.java\): FAIL \( aProviderUserWithNoRowIsNotAnOwner:green theProvidersAshaOpensTheOwnersDashboard:FAIL expected 200 but was 403 theRowIsAshaAndTheKeyIsComparedAsWritten:green \) · exit 1$", ("theProvidersAshaOpensTheOwnersDashboard:FAIL", "theProvidersAshaOpensTheOwnersDashboard:green")),
 ("exercise", "zsh -f: solution PASS", r"^zsh -f solution \(exercise/solution/TiffinBoxOAuth2Users\.java\): PASS \( aProviderUserWithNoRowIsNotAnOwner:green theProvidersAshaOpensTheOwnersDashboard:green theRowIsAshaAndTheKeyIsComparedAsWritten:green \) · exit 0$", ("PASS", "FAIL")),
 ("exercise", "zsh -f: refused BY NAME", r"^zsh -f refused \(.*hasAnyAuthority\(\"OWNER\",\"OIDC_USER\"\)\): FAIL \( aProviderUserWithNoRowIsNotAnOwner:FAIL expected 403 but was 200 theProvidersAshaOpensTheOwnersDashboard:FAIL missing \"OWNER\" theRowIsAshaAndTheKeyIsComparedAsWritten:green \) · exit 1$", ("expected 403 but was 200", "green")),
 # sweep
 ("sweep", "container removed, images and volumes equal", r"after: images <n> volumes <n> · equal to before: yes", ("yes", "no")),
 ("sweep", "no JVM, no listener in the band", r"this run's JVMs still alive: 0 · listeners 21600-21699: 0$", ("alive: 0", "alive: 1")),
]

def ok(rx, text): return re.search(rx, text, re.M) is not None

def check(name, text):
    return [lbl for (n, lbl, rx, _) in C if n == name and not ok(rx, text)]

def numbers(outdir):
    r = lambda n: open(os.path.join(outdir, n + ".m")).read()
    b, d, s, p, k, w = r("build"), r("default"), r("signin"), r("presets"), r("kc"), r("wrong")
    def g(rx, t, i=1):
        m = re.search(rx, t, re.M)
        return m.group(i) if m else "MISSING"
    users = len(re.findall(r"'\w+'", g(r'users read back .*: (\[.*\])$', k)))
    return [
      f"edit set files: {g(r'files (\d+) ·', b)} · added lines starting with a non-'+' character (blank lines excluded): {g(r'blank lines excluded\): (\d+)', b)} · added lines in all: {g(r'added lines in all \(\^\+ minus the \+\+\+ headers\): (\d+)', b)} · removed: {g(r'removed lines \(\^-\[\^-\]\): (\d+)', b)}",
      f"default chain filters: {g(r'chain \[any request\]: (\d+) filters', d)} · profile chain filters: {g(r'chain \[any request\]: (\d+) filters', s)}",
      f"presets: {g(r'^presets: (\d+)$', p)} · Google scopes: {len(g(r'^GOOGLE: .* scopes=\[([^\]]*)\]', p).split(','))} · Keycloak users: {users}",
      f"asha's dashboard 200s (fresh sign-ins): {len(re.findall(r'as Keycloak.s asha .*GET /dashboard \(OWNER\): STATUS 200', s))} · kiran's dashboard: {g(r'Keycloak.s kiran .*GET /dashboard \(OWNER\): STATUS (\d+)', s)} · kiran under the wrong solution: {g(r'variant W .*\n  .*GET /dashboard \(OWNER\): STATUS (\d+)', w)} · asha matched exactly: {g(r'variant E .*\n  .*GET /dashboard \(OWNER\): STATUS (\d+)', w)}",
      f"Keycloak events (tiffinbox-web): {g(r'oldest first\): (\d+) \[', s)}",
    ]

def main():
    mode = sys.argv[1]
    if mode == "check":
        name, f = sys.argv[2], sys.argv[3]; t = open(f).read()
        if name == "numbers": return 0 if "MISSING" not in t else 1
        if name == "plants": return 0 if re.search(r"^ALL \d+ PLANTS RED, \d+ CONTROLS GREEN$", t, re.M) else 1
        if not any(n == name for (n, *_) in C): print(f"chk22: no checks for {name}"); return 1
        bad = check(name, t)
        if bad: print(f"chk22 {name}: NOT HOLDING: {bad}"); return 1
        print(f"chk22 {name}: {sum(1 for c in C if c[0] == name)} checks hold"); return 0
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
