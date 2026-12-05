"""c10-unit26/harness/chk26.py — ONE CHECK PER CLAIM over the masked captures, each beside a plant that must turn it red (c10-unit25's chk25 form).
  python3 -I -B chk26.py check NAME FILE     every check of capture NAME must hold (exit 1 names the first that does not)
  python3 -I -B chk26.py selftest OUTDIR     each check run on a planted copy of its capture: the plant (OLD -> NEW inside the matched text,
                                             once) must turn THAT check red, and the unplanted capture must keep it green (the control)
A check is (capture, label, regex, plant). The plant changes the one thing the claim is about (a status, a count, a name, a word)."""
import re, sys, os

BI = r'Bearer error="invalid_token", error_description="'
TAIL = r'", error_uri="https://tools\.ietf\.org/html/rfc6750#section-3\.1", resource_metadata="http://127\.0\.0\.1:<port>/\.well-known/oauth-protected-resource"'
C = [
 # build
 ("build", "after/ builds offline, 0 downloads", r"mvn -o package \(after/\): exit 0 · Downloading from: 0 · the jar: present", ("exit 0", "exit 1")),
 ("build", "before/ builds offline", r"mvn -o package \(before/\): exit 0 · Downloading from: 0 · the jar: present", ("exit 0", "exit 1")),
 ("build", "the edit set: 5 files, 1 line removed", r"before -> after \(diff -ruN\): files 5 · .* removed lines \(\^-\[\^-\]\): 1$", ("files 5", "files 6")),
 ("build", "no pom in the edit set", r"^the files: README\.md tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity\.java tiffinbox-web/src/main/resources/application-opaque\.yaml tiffinbox-web/src/test/java/com/tiffinbox/web/OpaqueProfileYamlTest\.java tiffinbox-web/src/test/java/com/tiffinbox/web/ResourceServerOpaqueTest\.java$", ("README.md tiffinbox-web/src/main", "README.md tiffinbox-web/pom.xml tiffinbox-web/src/main")),
 ("build", "the README: 7 added, 0 removed (line 11 kept)", r"^  7 0 README\.md$", ("  7 0", "  7 1")),
 ("build", "TiffinBoxSecurity: 7 added, 1 removed", r"^  7 1 tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity\.java$", ("  7 1", "  9 1")),
 ("build", "the profile yaml added", r"^  10 0 tiffinbox-web/src/main/resources/application-opaque\.yaml$", ("  10 0", "  0 0")),
 ("build", "after/ = c10-tiffinbox", r"after/ = c10-tiffinbox byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "before/ = c10-unit25/after", r"before/ = c10-unit25/after byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "unit 25's lines and tests kept", r"unit 25's three tests unchanged\): 1 1 1 same same same$", ("same same same", "same CHANGED same")),
 ("build", "the shipped yaml: 18885 and tiffinbox-rs, no secret key", r"the SHIPPED application-opaque\.yaml \(its two keys, as the file writes them\): introspection-uri: http://127\.0\.0\.1:18885/realms/tiffinbox/protocol/openid-connect/token/introspect client-id: tiffinbox-rs · a client secret KEY line in the file \(grep -c: the key's name and its colon at a line's start\): 0$", (": 0", ": 1")),
 ("build", "no probe endpoint shipped", r"\(the probe's endpoint never shipped\): 0 files", ("0 files", "1 files")),
 ("build", "BOOT-INF/lib unchanged 193", r"BOOT-INF/lib entries \(unzip -l \| grep -c BOOT-INF/lib/\): before/ 193 · after/ 193\njars only in after/: 0 · only in before/: 0$", ("after/ 193", "after/ 195")),
 ("build", "whose words: SpringOpaqueTokenIntrospector holds the string", r"SpringOpaqueTokenIntrospector\.class: \"Provided token isn't active\" 1 time\(s\)", ("1 time", "0 time")),
 ("build", "whose words: the resource-server jar is Spring Security 7.1.3", r"inside spring-security-oauth2-resource-server-7\.1\.3\.jar, read off this run's boot jar", ("7.1.3", "7.1.2")),
 # kc
 ("kc", "the image by digest present", r"image present before the start \(docker image inspect by digest\): yes", ("yes", "no")),
 ("kc", "published on 127.0.0.1 only", r"published: 8080/tcp -> 127\.0\.0\.1:21740 ", ("127.0.0.1:21740", "0.0.0.0:21740")),
 ("kc", "Keycloak 26.8.2", r"version: Keycloak 26\.8\.2", ("26.8.2", "26.8.1")),
 ("kc", "realm created", r"create realm \(one POST /admin/realms\): 201", (": 201", ": 409")),
 ("kc", "no person in GET /users", r"GET /users \(Keycloak leaves service-account users out of this list\): 0 entries", (": 0 entries", ": 1 entries")),
 ("kc", "batch: service account, one mapper", r"client tiffinbox-batch read back: flags AS REQUIRED · serviceAccountsEnabled True · mappers \['aud-tiffinbox-api'\]\n  its service-account user \(GET /clients/\{id\}/service-account-user\): 200 service-account-tiffinbox-batch", ("flags AS REQUIRED", "flags NOT AS REQUIRED")),
 ("kc", "web: service account, no mapper", r"client tiffinbox-web read back: flags AS REQUIRED · serviceAccountsEnabled True · mappers \[\]", ("mappers []", "mappers ['x']")),
 ("kc", "rs: no flow, no service account", r"client tiffinbox-rs read back: flags AS REQUIRED · serviceAccountsEnabled False · mappers \[\]\n  its service-account user \(GET /clients/\{id\}/service-account-user\): 400 Service account not enabled", ("400 Service", "200 Service")),
 ("kc", "events on", r"realm events \(read back\): eventsEnabled True · types \['CLIENT_LOGIN', 'INTROSPECT_TOKEN', 'INTROSPECT_TOKEN_ERROR', 'REVOKE_GRANT'\]", ("eventsEnabled True", "eventsEnabled False")),
 # default
 ("default", "A and B: 29 filters each", r"^  chain \[any request\]: 29 filters:.*\n  chain \[any request\]: 29 filters:", ("29 filters", "31 filters")),
 ("default", "chain A = chain B", r"chain A = chain B \(the filter names, in order\): yes", ("yes", "no")),
 ("default", "A: a bearer header not read", r"A GET /api/v1/customers with the bearer token: STATUS 401 WWW-Authenticate: Basic realm=\"Realm\"", ("Basic realm", "Bearer realm")),
 ("default", "B: the same", r"B GET /api/v1/customers with the bearer token: STATUS 401 WWW-Authenticate: Basic realm=\"Realm\"", ("STATUS 401", "STATUS 200")),
 ("default", "A2 and B2: 31 filters each", r"^ A2  chain \[any request\]: 31 filters:.*\n B2  chain \[any request\]: 31 filters:", ("31 filters", "33 filters")),
 ("default", "chain A2 = chain B2", r"chain A2 = chain B2 \(unit 25's profile, the filter names in order\): yes", ("yes", "no")),
 ("default", "A2 and B2 answer the token 200", r"A2 GET /api/v1/customers with the bearer token: STATUS 200 body: <\d+ bytes>\n  B2 GET /api/v1/customers with the bearer token: STATUS 200", ("STATUS 200", "STATUS 401")),
 # introspect
 ("introspect", "batch's aud has no tiffinbox-rs", r"batch: claims 17 .* aud \['account', 'tiffinbox-api'\] · azp tiffinbox-batch", ("'account', 'tiffinbox-api'", "'account', 'tiffinbox-api', 'tiffinbox-rs'")),
 ("introspect", "batch's token by rs: active False", r"batch's token asked by tiffinbox-rs \(its aud has no tiffinbox-rs\):  200 active False · 1 names", ("active False", "active True")),
 ("introspect", "junk: active False", r"a junk string asked by tiffinbox-rs: +200 active False · 1 names", ("active False", "active True")),
 ("introspect", "no credentials: 401 invalid_client", r"NO client credentials: +401 error invalid_client · error_description: Invalid client or Invalid client credentials", ("401 error", "200 error")),
 ("introspect", "the token's own client: active False", r"asked by its OWN client tiffinbox-batch \(the wrong solution\): 200 active False · 1 names", ("active False", "active True")),
 ("introspect", "Keycloak's reason for rs", r"INTROSPECT_TOKEN_ERROR · client tiffinbox-rs · reason Client 'tiffinbox-rs' is not in the token audience · x2", ("is not in the token audience", "is not allowed")),
 ("introspect", "Keycloak's reason for batch", r"INTROSPECT_TOKEN_ERROR · client tiffinbox-batch · reason Client 'tiffinbox-batch' is not in the token audience · x1", ("x1", "x0")),
 # opaque
 ("opaque", "the shipped file vs the command line said", r"its introspection-uri set ON THE COMMAND LINE to this run's Keycloak \(OPQ; the file names 127\.0\.0\.1:18885\)", ("18885", "21740")),
 ("opaque", "H: 29 -> 31, the two filters", r"H's chain vs A's \(default\): 29 -> 31 · added \['OAuth2ProtectedResourceMetadataFilter', 'BearerTokenAuthenticationFilter'\] · removed \[\]", ("29 -> 31", "29 -> 29")),
 ("opaque", "H no token: Basic", r"H no token GET /api/v1/customers: +STATUS 401 WWW-Authenticate: Basic realm", ("Basic realm", "Bearer realm")),
 ("opaque", "H batch before the mapper: 401 not active", r"H batch's token \(aud tiffinbox-api, account — no tiffinbox-rs\): STATUS 401 WWW-Authenticate: Bearer error=\"invalid_token\", error_description=\"Provided token isn't active\"", ("STATUS 401", "STATUS 200")),
 ("opaque", "mapper added", r"POST mapper aud-tiffinbox-rs: 201", (": 201", ": 409")),
 ("opaque", "the fresh token's aud has tiffinbox-rs", r"a fresh batch token: 200 · claims 17 .* aud \['account', 'tiffinbox-api', 'tiffinbox-rs'\]", (", 'tiffinbox-rs'", "")),
 ("opaque", "fresh by rs: active True", r"the fresh token asked by tiffinbox-rs: +200 active True · 18 names", ("active True", "active False")),
 ("opaque", "fresh by batch: still False", r"the fresh token asked by tiffinbox-batch: +200 active False", ("active False", "active True")),
 ("opaque", "H fresh: 200", r"H the fresh token GET /api/v1/customers: +STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("opaque", "H old token: 401", r"H the OLD token GET /api/v1/customers: +STATUS 401 .*Provided token isn't active", ("STATUS 401", "STATUS 200")),
 ("opaque", "/dashboard 403 insufficient_scope", r"H the fresh token GET /dashboard \(hasAuthority OWNER\): STATUS 403 WWW-Authenticate: Bearer error=\"insufficient_scope\"", ("STATUS 403", "STATUS 200")),
 ("opaque", "H: 3 calls, 3 introspections", r"H call 3: STATUS 200 .*\n  INTROSPECT_TOKEN after H's 3 calls minus before: 3$", ("minus before: 3", "minus before: 1")),
 ("opaque", "G: 3 calls, 0 introspections", r"G call 3: STATUS 200 .*\n  INTROSPECT_TOKEN after G's 3 calls minus before: 0$", ("minus before: 0", "minus before: 3")),
 ("opaque", "revoke 200", r"  revoke: 200$", ("200", "400")),
 ("opaque", "revoked: H 401", r"H \(opaque\) the revoked token: STATUS 401 .*Provided token isn't active", ("STATUS 401", "STATUS 200")),
 ("opaque", "revoked: G 200", r"G \(jwt\)    the revoked token: STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("opaque", "the control after the revoke", r"the control, a token minted after the revoke: 200 · H STATUS 200 · G STATUS 200", ("H STATUS 200", "H STATUS 401")),
 ("opaque", "all before exp", r"made before the fresh token's exp: yes", ("yes", "NO")),
 # exercise
 ("exercise", "bash broken FAIL", r"^bash broken \(exercise/batch-mappers\.json\): FAIL \( mappers now: aud-tiffinbox-api · H GET /api/v1/customers 401 \"Provided token isn't active\" \) · exit 1$", ("FAIL (", "PASS (")),
 ("exercise", "zsh -f broken FAIL", r"^zsh -f broken \(exercise/batch-mappers\.json\): FAIL \( mappers now: aud-tiffinbox-api · H GET /api/v1/customers 401 \"Provided token isn't active\" \) · exit 1$", ("FAIL (", "PASS (")),
 ("exercise", "bash solution PASS", r"^bash solution \(exercise/solution/batch-mappers\.json\): PASS \( mappers now: aud-tiffinbox-api aud-tiffinbox-rs · H GET /api/v1/customers 200 \) · exit 0$", ("PASS (", "FAIL (")),
 ("exercise", "zsh -f solution PASS", r"^zsh -f solution \(exercise/solution/batch-mappers\.json\): PASS \( mappers now: aud-tiffinbox-api aud-tiffinbox-rs · H GET /api/v1/customers 200 \) · exit 0$", ("PASS (", "FAIL (")),
 ("exercise", "bash refused BY NAME", r"^bash refused \(exercise/refused/application-opaque\.yaml\): FAIL \( mappers now: aud-tiffinbox-api · X \(client-id tiffinbox-batch\) GET /api/v1/customers 401 \"Provided token isn't active\" \) ; REFUSED BY NAME: client-id tiffinbox-batch", ("REFUSED BY NAME", "refused")),
 ("exercise", "zsh -f refused BY NAME", r"^zsh -f refused \(exercise/refused/application-opaque\.yaml\): FAIL \( mappers now: aud-tiffinbox-api · X \(client-id tiffinbox-batch\) GET /api/v1/customers 401 \"Provided token isn't active\" \) ; REFUSED BY NAME: client-id tiffinbox-batch", ("REFUSED BY NAME", "refused")),
 # down
 ("down", "the solution's mappers set again", r"the solution's mappers set again for DOWN: mappers now: aud-tiffinbox-api aud-tiffinbox-rs\)", ("aud-tiffinbox-rs)", ")")),
 ("down", "H up: 200", r"H \(opaque\) provider up:  STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("down", "H paused: no answer within 20 s", r"H provider paused \(curl --max-time 20\): STATUS none body: <0 bytes> · curl gave up after >= 20 s: yes", ("STATUS none", "STATUS 200")),
 ("down", "G paused: 200 (warm)", r"G provider paused \(warm key cache\): +STATUS 200 ", ("STATUS 200", "STATUS 500")),
 ("down", "H back: 200", r"H provider back: STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("down", "H stopped: 500 fast", r"H provider stopped \(curl --max-time 20\): STATUS 500 body: <n bytes> · answered in < 20 s: yes", ("STATUS 500", "STATUS 401")),
 ("down", "G stopped: 200 (warm)", r"G provider stopped \(warm key cache\): +STATUS 200 ", ("STATUS 200", "STATUS 500")),
 # sweep
 ("sweep", "container removed, counts equal", r"containers named c10s4b-\*: 0 · listeners on 21740: 0\nafter: images <n> volumes <n> · equal to before: yes", ("equal to before: yes", "equal to before: no")),
 ("sweep", "no JVM, no listener", r"this run's JVMs still alive: 0 · listeners 21700-21799: 0", ("alive: 0", "alive: 1")),
]

def run(name, text):
    for cap, label, rx, _ in C:
        if cap == name and not re.search(rx, text, re.M): return label
    return None

if sys.argv[1] == "check":
    bad = run(sys.argv[2], open(sys.argv[3]).read())
    if bad: print(f"chk26 {sys.argv[2]}: NOT HELD: {bad}"); sys.exit(1)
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
