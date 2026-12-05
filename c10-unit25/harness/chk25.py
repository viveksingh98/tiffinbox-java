"""c10-unit25/harness/chk25.py — ONE CHECK PER CLAIM over the masked captures, each beside a plant that must turn it red (c10-unit23's chk23 form).
  python3 -I -B chk25.py check NAME FILE     every check of capture NAME must hold (exit 1 names the first that does not)
  python3 -I -B chk25.py selftest OUTDIR     each check run on a planted copy of its capture: the plant (OLD -> NEW inside the matched text,
                                             once) must turn THAT check red, and the unplanted capture must keep it green (the control)
A check is (capture, label, regex, plant). The plant changes the one thing the claim is about (a status, a count, a name, a word)."""
import re, sys, os

BI = r'Bearer error="invalid_token", error_description="'
TAIL = r'", error_uri="https://tools\.ietf\.org/html/rfc6750#section-3\.1", resource_metadata="http://127\.0\.0\.1:<port>/\.well-known/oauth-protected-resource"'
C = [
 # build
 ("build", "after/ builds offline, 0 downloads", r"mvn -o package \(after/\): exit 0 · Downloading from: 0 · the jar: present", ("exit 0", "exit 1")),
 ("build", "before/ builds offline", r"mvn -o package \(before/\): exit 0 · Downloading from: 0 · the jar: present", ("exit 0", "exit 1")),
 ("build", "the edit set: 7 files (6 + the README note), 1 line removed", r"before -> after \(diff -ruN\): files 7 · .* removed lines \(\^-\[\^-\]\): 1$", ("files 7", "files 6")),
 ("build", "the README: 8 added, 0 removed (line 11 kept)", r"^  8 0 README\.md$", ("  8 0", "  8 1")),
 ("build", "the pom: 6 added, 0 removed", r"^  6 0 tiffinbox-web/pom\.xml$", ("  6 0", "  7 0")),
 ("build", "TiffinBoxSecurity: 6 added, 1 removed (the jwt branch only)", r"^  6 1 tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity\.java$", ("  6 1", "  8 1")),
 ("build", "the profile yaml added", r"^  8 0 tiffinbox-web/src/main/resources/application-resource-server\.yaml$", ("  8 0", "  0 0")),
 ("build", "the profile-loaded yaml test added", r"^  \d+ 0 tiffinbox-web/src/test/java/com/tiffinbox/web/ResourceServerProfileYamlTest\.java$", ("ResourceServerProfileYamlTest", "OAuth2ProfileYamlTest")),
 ("build", "after/ = c10-tiffinbox", r"after/ = c10-tiffinbox byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "before/ = c10-unit23/after", r"before/ = c10-unit23/after byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "no probe endpoint / opaque branch shipped", r"in after/ \(U26's line pair and the probe's endpoint never shipped here\): 0 files", ("0 files", "1 files")),
 ("build", "BOOT-INF/lib grows by the resource server's jars", r"BOOT-INF/lib entries \(unzip -l \| grep -c BOOT-INF/lib/, README §\): before/ 191 · after/ 193", ("after/ 193", "after/ 191")),
 ("build", "jar files 190 -> 192, the two resource-server jars", r"of which jar files \(BOOT-INF/lib/\*\.jar; the directory entry itself not counted\): before/ 190 · after/ 192\njars only in after/: spring-boot-security-oauth2-resource-server-4\.1\.3\.jar spring-security-oauth2-resource-server-7\.1\.3\.jar$", ("after/ 192", "after/ 190")),
 ("build", "nothing leaves the jar", r"jars only in before/: 0$", (": 0", ": 1")),
 ("build", "Nimbus 10.9.1 on the boot jar's class path", r"nimbus-jose-jwt in after/'s boot jar: nimbus-jose-jwt-10\.9\.1\.jar", ("10.9.1", "10.9")),
 # kc
 ("kc", "the image by digest present", r"image present before the start \(docker image inspect by digest\): yes", ("yes", "no")),
 ("kc", "published on 127.0.0.1 only", r"published: 8080/tcp -> 127\.0\.0\.1:21740 ", ("127.0.0.1:21740", "0.0.0.0:21740")),
 ("kc", "Keycloak 26.8.2", r"version: Keycloak 26\.8\.2", ("26.8.2", "26.8.1")),
 ("kc", "realm created", r"create realm \(one POST /admin/realms\): 201", (": 201", ": 409")),
 ("kc", "no user in the realm", r"users in the realm \(read back\): 0 ", (": 0 ", ": 1 ")),
 ("kc", "batch: service account only, the mapper, the harness lifespan", r"client tiffinbox-batch read back: flags AS REQUIRED · mappers \['aud-tiffinbox-api'\] · access\.token\.lifespan 90", ("flags AS REQUIRED", "flags NOT AS REQUIRED")),
 ("kc", "web: service account only, no mapper", r"client tiffinbox-web read back: flags AS REQUIRED · mappers \[\]", ("mappers []", "mappers ['x']")),
 # default (S10.2)
 ("default", "A and B: 29 filters each", r"^  chain \[any request\]: 29 filters:.*\n  chain \[any request\]: 29 filters:", ("29 filters", "31 filters")),
 ("default", "chain A = chain B", r"chain A = chain B \(the filter names, in order\): yes", ("yes", "no")),
 ("default", "no bearer filter in either default chain", r"^  chain \[any request\]: 29 filters: (?!.*Bearer)[^\n]*\n  chain \[any request\]: 29 filters: (?!.*Bearer)[^\n]*$", ("'BasicAuthenticationFilter'", "'BearerTokenAuthenticationFilter'")),
 ("default", "A: a bearer header is not read (Basic challenge)", r"A GET /api/v1/customers with the genuine bearer token: STATUS 401 WWW-Authenticate: Basic realm=\"Realm\"", ("STATUS 401", "STATUS 200")),
 ("default", "B (the anchor): the same", r"B GET /api/v1/customers with the genuine bearer token: STATUS 401 WWW-Authenticate: Basic realm=\"Realm\"", ("Basic realm", "Bearer realm")),
 ("default", "A: 0 log lines naming the resource server", r"log lines naming JwtDecoder\|BearerToken\|resourceserver: 0\)", (": 0)", ": 1)")),
 # spine
 ("spine", "C: 31 filters with the two resource-server filters", r"chain \[any request\]: 31 filters: .*'OAuth2ProtectedResourceMetadataFilter'.*'BearerTokenAuthenticationFilter'", ("31 filters", "29 filters")),
 ("spine", "no token: the challenge stays Basic", r"C no token GET /api/v1/customers: +STATUS 401 WWW-Authenticate: Basic realm=\"Realm\"", ("Basic realm", "Bearer realm")),
 ("spine", "genuine -> 200", r"C genuine GET /api/v1/customers: +STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("spine", "sig8 -> Invalid signature", r"C 2-sig8 \(8 signature characters changed\): +STATUS 401 WWW-Authenticate: " + BI + r"An error occurred while attempting to decode the Jwt: Signed JWT rejected: Invalid signature" + TAIL, ("Invalid signature", "Valid signature")),
 ("spine", "payload tamper -> Invalid signature", r"C 3-payload \(azp changed, signature kept\): +STATUS 401 WWW-Authenticate: " + BI + r"An error occurred while attempting to decode the Jwt: Signed JWT rejected: Invalid signature", ("STATUS 401", "STATUS 200")),
 ("spine", "alg none -> Unsupported algorithm of none", r"C 4-none \(alg none, signature empty\): +STATUS 401 WWW-Authenticate: " + BI + r"Unsupported algorithm of none" + TAIL, ("of none", "of RS256")),
 ("spine", "HS256 with the public key -> refused", r"C 5-hs256-pubkey \(HS256 keyed with the public key\): STATUS 401 WWW-Authenticate: " + BI + r"An error occurred while attempting to decode the Jwt: Signed JWT rejected: Another algorithm expected, or no matching key\(s\) found" + TAIL, ("Another algorithm", "The algorithm")),
 ("spine", "other-iss -> The iss claim is not valid", r"C other-iss \(the same key, asked for through localhost\): STATUS 401 WWW-Authenticate: " + BI + r"An error occurred while attempting to decode the Jwt: The iss claim is not valid" + TAIL, ("iss claim", "aud claim")),
 ("spine", "the control again 200", r"C genuine again \(the control\): +STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("spine", "/dashboard -> 403 insufficient_scope", r"C GET /dashboard genuine \(hasAuthority OWNER\): STATUS 403 WWW-Authenticate: Bearer error=\"insufficient_scope\", error_description=\"The request requires higher privileges than provided by the access token\.\"", ("STATUS 403", "STATUS 200")),
 ("spine", "no audiences: someone else's token passes", r"C tiffinbox-web's token \(aud \[account\]; no audiences set\): STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("spine", "the metadata document is public", r"C GET /\.well-known/oauth-protected-resource \(no token\): STATUS 200 body: <\d+ bytes> member names \['bearer_methods_supported', 'resource', 'tls_client_certificate_bound_access_tokens'\]", ("STATUS 200", "STATUS 401")),
 ("spine", "batch aud holds tiffinbox-api", r"  batch: claims \d+ .* · aud \['tiffinbox-api', 'account'\] · azp tiffinbox-batch", ("'tiffinbox-api', ", "")),
 ("spine", "web aud is account only", r"  web: +claims \d+ .* · aud \['account'\] · azp tiffinbox-web", ("['account']", "['tiffinbox-api', 'account']")),
 ("spine", "the localhost token's iss names localhost", r"batch through localhost: iss http://localhost:21740/realms/tiffinbox", ("localhost:21740", "127.0.0.1:21740")),
 ("spine", "D: someone else's token -> The aud claim is not valid", r"D tiffinbox-web's token \(aud \[account\]\): +STATUS 401 WWW-Authenticate: " + BI + r"An error occurred while attempting to decode the Jwt: The aud claim is not valid" + TAIL, ("aud claim", "iss claim")),
 ("spine", "D: batch's token -> 200", r"D tiffinbox-batch's token \(aud has tiffinbox-api\): +STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("spine", "CSRF: bearer POST without a CSRF token -> 201", r"bearer, no CSRF token: +STATUS 201 ", ("STATUS 201", "STATUS 403")),
 ("spine", "CSRF: Basic POST without a CSRF token -> 403", r"Basic Asha, no CSRF token: +STATUS 403 ", ("STATUS 403", "STATUS 201")),
 ("spine", "CSRF: Basic + the session's CSRF token -> 201", r"Basic Asha \+ the session's CSRF token: +STATUS 201 ", ("STATUS 201", "STATUS 403")),
 ("spine", "every spine request before exp", r"every SPINE / AUDIENCE / CSRF request made before the batch token's exp: yes", ("yes", "NO")),
 # skew
 ("skew", "the token's lifetime = the harness setting", r"the token's exp - iat: 90 s", ("90 s", "300 s")),
 ("skew", ">= 50 s past exp -> 200", r"at exp\+<s> s \(>= 50: yes; < 60: yes\): STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("skew", ">= 70 s past exp -> 401 Jwt expired", r"at exp\+<s> s \(>= 70: yes; < 80: yes\): STATUS 401 WWW-Authenticate: " + BI + r"An error occurred while attempting to decode the Jwt: Jwt expired at <the token's exp, ISO-8601 UTC>" + TAIL, ("Jwt expired", "Jwt valid")),
 ("skew", "the refusal names the token's own exp", r"the refusal's instant = the token's exp: yes", ("yes", "no")),
 # keys / down
 ("keys", "warm cache, provider paused -> 200", r"C fresh token, provider paused \(warm key cache\): STATUS 200 ", ("STATUS 200", "STATUS 500")),
 ("keys", "cold, provider paused -> 500", r"E fresh token, provider paused \(cold — no key set yet\): STATUS 500 ", ("STATUS 500", "STATUS 401")),
 ("keys", "provider back -> 200", r"E fresh token, provider back: STATUS 200 ", ("STATUS 200", "STATUS 500")),
 ("keys", "provider down at start: TiffinBox starts", r"F starts: yes", ("yes", "no")),
 ("keys", "provider down at start: a token -> 500", r"F starts: yes · a fresh batch token: STATUS 500 ", ("STATUS 500", "STATUS 401")),
 # sweep
 ("sweep", "container removed", r"containers named c10s4b-\*: 0 · listeners on 21740: 0", ("c10s4b-*: 0", "c10s4b-*: 1")),
 ("sweep", "images / volumes equal", r"equal to before: yes", ("yes", "no")),
 ("sweep", "no JVM, no listener", r"this run's JVMs still alive: 0 · listeners 21700-21799: 0", ("alive: 0", "alive: 1")),
 # exercise
 ("exercise", "bash broken FAIL on the other API's token", r"^bash broken \(exercise/application-resource-server\.yaml\): FAIL \( aTokenForSomeoneElsesApiIsRefused:FAIL expected 401 but was 200 tiffinBoxsOwnTokenIsAccepted:green \) · exit 1$", ("FAIL (", "PASS (")),
 ("exercise", "bash solution PASS", r"^bash solution \(exercise/solution/application-resource-server\.yaml\): PASS \( aTokenForSomeoneElsesApiIsRefused:green tiffinBoxsOwnTokenIsAccepted:green \) · exit 0$", ("PASS (", "FAIL (")),
 ("exercise", "bash refused BY NAME", r"^bash refused \(exercise/refused/TiffinBoxSecurity\.java\): FAIL \( aTokenForSomeoneElsesApiIsRefused:FAIL expected 401 but was 200 tiffinBoxsOwnTokenIsAccepted:green ; REFUSED BY NAME: hasAuthority\(\"SCOPE_profile\"\)", ("REFUSED BY NAME", "refused")),
 ("exercise", "zsh -f broken FAIL", r"^zsh -f broken \(exercise/application-resource-server\.yaml\): FAIL \( aTokenForSomeoneElsesApiIsRefused:FAIL expected 401 but was 200 tiffinBoxsOwnTokenIsAccepted:green \) · exit 1$", ("FAIL (", "PASS (")),
 ("exercise", "zsh -f solution PASS", r"^zsh -f solution \(exercise/solution/application-resource-server\.yaml\): PASS \( aTokenForSomeoneElsesApiIsRefused:green tiffinBoxsOwnTokenIsAccepted:green \) · exit 0$", ("PASS (", "FAIL (")),
 ("exercise", "zsh -f refused BY NAME", r"^zsh -f refused \(exercise/refused/TiffinBoxSecurity\.java\): FAIL \( aTokenForSomeoneElsesApiIsRefused:FAIL expected 401 but was 200 tiffinBoxsOwnTokenIsAccepted:green ; REFUSED BY NAME: hasAuthority\(\"SCOPE_profile\"\)", ("REFUSED BY NAME", "refused")),
]

def run(name, text):
    for cap, label, rx, _ in C:
        if cap == name and not re.search(rx, text, re.M): return label
    return None

if sys.argv[1] == "check":
    bad = run(sys.argv[2], open(sys.argv[3]).read())
    if bad: print(f"chk25 {sys.argv[2]}: NOT HELD: {bad}"); sys.exit(1)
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
