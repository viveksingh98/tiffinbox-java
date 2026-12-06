"""c10-unit27/harness/chk27.py — ONE CHECK PER CLAIM over the masked captures, each beside a plant that must turn it red (c10-unit26's chk26 form).
  python3 -I -B chk27.py check NAME FILE     every check of capture NAME must hold (exit 1 names the first that does not)
  python3 -I -B chk27.py selftest OUTDIR     each check run on a planted copy of its capture: the plant (OLD -> NEW inside the matched text,
                                             once) must turn THAT check red, and the unplanted capture must keep it green (the control)
A check is (capture, label, regex, plant). The plant changes the one thing the claim is about (a status, a count, a name, a word).
No count line that cannot fail (RED-U25 #520): every count is matched as a number the plant changes."""
import re, sys, os

C = [
 # build
 ("build", "after/ builds offline, both jars", r"mvn -o package \(after/\): exit 0 · Downloading from: 0 · the web jar: present · the issuer jar: present", ("exit 0", "exit 1")),
 ("build", "before/ builds offline, no issuer", r"mvn -o package \(before/\): exit 0 · Downloading from: 0 · the web jar: present · the issuer jar: ABSENT", ("ABSENT", "present")),
 ("build", "root pom: 3 -> 4 modules", r"the root pom's modules: before/ 3 · after/ 4 \(tiffinbox-core tiffinbox-web tiffinbox-client tiffinbox-issuer\)", ("after/ 4", "after/ 3")),
 ("build", "the edit set: 6 files, 0 removed", r"before -> after \(diff -ruN\): files 6 · .* removed lines \(\^-\[\^-\]\): 0$", ("files 6", "files 7")),
 ("build", "the files", r"^the files: README\.md pom\.xml tiffinbox-issuer/pom\.xml tiffinbox-issuer/src/main/java/com/tiffinbox/issuer/IssuerApp\.java tiffinbox-issuer/src/main/resources/application\.yaml tiffinbox-issuer/src/test/java/com/tiffinbox/issuer/IssuerTokenTest\.java$", ("README.md pom.xml", "README.md tiffinbox-web/pom.xml")),
 ("build", "root pom: one line added", r"^  1 0 pom\.xml$", ("  1 0", "  2 0")),
 ("build", "README: 9 added, 0 removed (line 11 kept)", r"^  9 0 README\.md$", ("  9 0", "  9 1")),
 ("build", "after/ = c10-tiffinbox", r"after/ = c10-tiffinbox byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "before/ = c10-unit26/after", r"before/ = c10-unit26/after byte for byte \(diff -r, target excluded\): yes", ("yes", "no")),
 ("build", "core/web/client unchanged", r"in after/ = unit 26's after \(diff -r each\): same same same$", ("same same same", "same CHANGED same")),
 ("build", "unit 25/26 tests unchanged", r"OpaqueProfileYamlTest\): same same same same same$", ("same same same same same", "same same CHANGED same same")),
 ("build", "the shipped yaml: basic only, orders.read, no secret key", r"client-id: tiffinbox-batch client-authentication-methods: client_secret_basic authorization-grant-types: client_credentials scopes: orders\.read · a client secret KEY line in the file \(grep -c: the key's name and its colon at a line's start\): 0 · the config tree import: 1$", (": 0 ·", ": 1 ·")),
 ("build", "no SecurityFilterChain in the module", r"a SecurityFilterChain in the module: 0 files", ("0 files", "1 files")),
 ("build", "web BOOT-INF/lib 193 = 193", r"BOOT-INF/lib entries of the WEB jar \(unzip -l \| grep -c BOOT-INF/lib/\): before/ 193 · after/ 193\nthe web jar's library list: before/ = after/ \(unzip -Z1 BOOT-INF/lib, sorted\): yes", ("after/ 193", "after/ 195")),
 ("build", "the issuer jar holds SAS 7.1.3 + Boot's 4.1.3 module", r"its authorization-server jars: spring-boot-security-oauth2-authorization-server-4\.1\.3\.jar spring-security-oauth2-authorization-server-7\.1\.3\.jar", ("7.1.3.jar", "7.1.2.jar")),
 ("build", "the key's origin: Boot's JwtAutoConfiguration.generateRsaKey", r"classes naming generateRsaKey: org/springframework/boot/security/oauth2/server/authorization/autoconfigure/servlet/OAuth2AuthorizationServerJwtAutoConfiguration\.class\n  javap -p OAuth2AuthorizationServerJwtAutoConfiguration\.class: generateRsaKey\(\) jwkSource\(\) · its constant pool \(strings < class\): java/security/KeyPairGenerator 1 · java/util/UUID 1 · randomUUID 1", ("KeyPairGenerator 1", "KeyPairGenerator 0")),
 ("build", "whose words: 'no matching key(s) found' is Nimbus's", r"\"no matching key\(s\) found\": nimbus-jose-jwt-10\.9\.1\.jar com/nimbusds/jwt/proc/DefaultJWTProcessor\.class", ("nimbus-jose-jwt", "spring-security-oauth2-jose")),
 ("build", "whose words: the decode prefix is Spring Security's NimbusJwtDecoder", r"\"An error occurred while attempting to decode the Jwt: \": spring-security-oauth2-jose-7\.1\.3\.jar org/springframework/security/oauth2/jwt/NimbusJwtDecoder\.class", ("NimbusJwtDecoder.class", "JwtDecoders.class")),
 # spine
 ("spine", "the issuer started (its own log line)", r"I1 up on 21720 — its own log: Started IssuerApp in <s> seconds", ("I1 up", "I1 down")),
 ("spine", "the authorization server chain: 25 filters", r"^  chain \[org\.springframework\.security\.config\.annotation\.web\.configurers\.oauth2\.server\.authorization\.OAuth2AuthorizationServerConfigurer\$\$Lambda/<id>\]: 25 filters:", ("25 filters", "24 filters")),
 ("spine", "Boot's default chain: 15 filters", r"^  chain \[any request\]: 15 filters: \['DisableEncodeUrlFilter'.*'UsernamePasswordAuthenticationFilter'", ("15 filters", "16 filters")),
 ("spine", "OAuth metadata 14 members", r"GET /\.well-known/oauth-authorization-server: STATUS 200 members 14 ", ("members 14", "members 15")),
 ("spine", "OpenID configuration 19 members", r"GET /\.well-known/openid-configuration: STATUS 200 members 19 ", ("members 19", "members 18")),
 ("spine", "one RSA key, no private part", r"GET /oauth2/jwks: keys 1 · \['kty RSA alg None use None kid <36 chars>'\] · private members present: none", ("keys 1", "keys 2")),
 ("spine", "wrong secret 401 invalid_client", r"wrong secret \(Basic\):  STATUS 401 error invalid_client ", ("STATUS 401", "STATUS 200")),
 ("spine", "genuine 200", r"genuine \(Basic\):       STATUS 200 members 4 \['access_token', 'expires_in', 'scope', 'token_type'\]", ("STATUS 200", "STATUS 401")),
 ("spine", "8 claims, aud = the client, sub = the client id", r"claims 8 \['aud', 'exp', 'iat', 'iss', 'jti', 'nbf', 'scope', 'sub'\] · iss http://127\.0\.0\.1:21720 · aud \['tiffinbox-batch'\] · scope \['orders\.read'\] · exp-iat 300 s · sub = the client id tiffinbox-batch: yes", ("claims 8", "claims 9")),
 ("spine", "no typ in the header", r"header members \['alg', 'kid'\] \(alg RS256\)", ("['alg', 'kid']", "['alg', 'kid', 'typ']")),
 ("spine", "unknown scope 400 invalid_scope", r"unknown scope orders\.write: STATUS 400 error invalid_scope", ("STATUS 400", "STATUS 200")),
 ("spine", "the loop: J 200 with SCOPE_orders.read", r"J t1 GET /api/v1/customers: STATUS 200 body: <\d+ bytes> · authorities \(TiffinBox's own DEBUG line, sorted\) \['FACTOR_BEARER', 'SCOPE_orders\.read'\]$", ("SCOPE_orders", "SCOPE_orders.write SCOPE_orders")),
 ("spine", "time alone fetched nothing: 0 key-set GETs after the two t3 asks", r"GETs of /oauth2/jwks at the restarted issuer after the two t3 asks: 0$", ("asks: 0", "asks: 1")),
 ("spine", "the new kid made TiffinBox fetch: 1 key-set GET after t4", r"GETs of /oauth2/jwks at the restarted issuer after t4: 1$", ("t4: 1", "t4: 0")),
 ("spine", "J without a token: Basic", r"J no token GET /api/v1/customers: STATUS 401 WWW-Authenticate: Basic realm=", ("Basic realm", "Bearer realm")),
 ("spine", "introspect t1 active true 11", r"introspect t1 \(Basic\): +STATUS 200 members 11 .* · active True", ("active True", "active False")),
 ("spine", "revoke 200", r"revoke t1 \(Basic, token_type_hint access_token\): STATUS 200 ", ("STATUS 200", "STATUS 400")),
 ("spine", "after revoke: active false", r"introspect t1 after the revoke: STATUS 200 members 1 \['active'\] · active False", ("active False", "active True")),
 ("spine", "J still 200 after revoke", r"J t1 after the revoke: +STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("spine", "the in-memory authorization service, on the running issuer", r"^  1 · org\.springframework\.security\.oauth2\.server\.authorization\.InMemoryOAuth2AuthorizationService$", ("InMemoryOAuth2", "JdbcOAuth2")),
 ("spine", "a new key per start", r"kid md5 prefix before \['<md5-8>'\] · after \['<md5-8>'\] · differ: yes", ("differ: yes", "differ: no")),
 ("spine", "restarted issuer forgets t3", r"introspect t3 at the restarted issuer: STATUS 200 members 1 \['active'\] · active False", ("active False", "active True")),
 ("spine", "t3 ask 1 200", r"J t3 \(issued before the restart\), ask 1: STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("spine", "t3 ask 2 200", r"J t3, ask 2 \(20 s later, still no new token\): STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("spine", "t4 200 at J", r"J t4: STATUS 200 ", ("STATUS 200", "STATUS 401")),
 ("spine", "t3 then 401, the exact words", r"J t3 again: STATUS 401 WWW-Authenticate: Bearer error=\"invalid_token\", error_description=\"An error occurred while attempting to decode the Jwt: Signed JWT rejected: Another algorithm expected, or no matching key\(s\) found\"", ("STATUS 401", "STATUS 200")),
 # exercise
 ("exercise", "broken FAIL 400 invalid_scope (bash, zsh)", r"^bash broken .*: FAIL \( client_secret_basic · scope orders\.write · POST /oauth2/token 400 invalid_scope \) · exit 1\nzsh -f broken .*: FAIL \( client_secret_basic · scope orders\.write · POST /oauth2/token 400 invalid_scope \) · exit 1$", ("400 invalid_scope", "200 invalid_scope")),
 ("exercise", "solution PASS 200 (bash, zsh)", r"^bash solution .*: PASS \( client_secret_basic · scope orders\.read · POST /oauth2/token 200 \) · exit 0\nzsh -f solution .*: PASS \( client_secret_basic · scope orders\.read · POST /oauth2/token 200 \) · exit 0$", ("PASS", "FAIL")),
 ("exercise", "client_secret_post refused by name, orders.write", r"^bash refused .*: FAIL \( client_secret_post · scope orders\.write · POST /oauth2/token 401 invalid_client \) ; REFUSED BY NAME: client_secret_post .* · exit 1\nzsh -f refused .*401 invalid_client \) ; REFUSED BY NAME", ("401 invalid_client", "200 invalid_client")),
 ("exercise", "client_secret_post refused by name, orders.read", r"^bash refused-read .*: FAIL \( client_secret_post · scope orders\.read · POST /oauth2/token 401 invalid_client \) ; REFUSED BY NAME: client_secret_post .* · exit 1\nzsh -f refused-read .*401 invalid_client \) ; REFUSED BY NAME", ("401 invalid_client", "200 invalid_client")),
 # default
 ("default", "A and B: 29 filters each", r"^ A  chain \[any request\]: 29 filters:.*\n B  chain \[any request\]: 29 filters:", ("29 filters", "31 filters")),
 ("default", "chain A = chain B", r"chain A = chain B \(the filter names, in order\): yes", ("yes", "no")),
 ("default", "A: a bearer header -> Basic", r"A GET /api/v1/customers with the bearer token: STATUS 401 WWW-Authenticate: Basic realm=", ("Basic realm", "Bearer realm")),
 ("default", "B: a bearer header -> Basic", r"B GET /api/v1/customers with the bearer token: STATUS 401 WWW-Authenticate: Basic realm=", ("Basic realm", "Bearer realm")),
 ("default", "unit 25's profile: A2 = B2", r"chain A2 = chain B2: yes", ("yes", "no")),
 ("default", "unit 25's profile: 200 on both", r"A2 the bearer token: STATUS 200 .* · B2: STATUS 200 ", ("B2: STATUS 200", "B2: STATUS 401")),
 ("default", "unit 26's profile: A3 = B3", r"chain A3 = chain B3: yes", ("yes", "no")),
 # sweep
 ("sweep", "no JVM, no listener", r"this run's JVMs still alive: 0 · listeners 21700-21799: 0", ("alive: 0", "alive: 1")),
]

def run(name, text):
    for cap, label, rx, _ in C:
        if cap == name and not re.search(rx, text, re.M): return label
    return None

if sys.argv[1] == "check":
    bad = run(sys.argv[2], open(sys.argv[3]).read())
    if bad: print(f"chk27 {sys.argv[2]}: NOT HELD: {bad}"); sys.exit(1)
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
