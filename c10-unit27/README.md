# Course 10 · unit 27 — Spring Authorization Server

**Anchor change (on unit 26's).** `before/` is a frozen copy of `../c10-unit26/after`; `after/` is `../c10-tiffinbox` byte for byte at this
commit. The change adds a FOURTH module to the reactor, `tiffinbox-issuer`: TiffinBox's own token issuer — Spring Authorization Server under
Spring Boot — run in its OWN JVM. `tiffinbox-core`, `tiffinbox-web` and `tiffinbox-client` are byte-equal to unit 26's (`.r-build.out`).

| file | what |
| --- | --- |
| `pom.xml` (root) | one line: `<module>tiffinbox-issuer</module>` |
| `tiffinbox-issuer/pom.xml` | parent `tiffinbox-parent`; `spring-boot-starter-security-oauth2-authorization-server` (Boot-managed, no version); `spring-boot-starter-webmvc-test` (test); Boot's build step |
| `IssuerApp.java` | `@SpringBootApplication` + `main` — the module's only main class; no `SecurityFilterChain` of its own (Boot's two chains) |
| `application.yaml` | one client from Boot properties: `tiffinbox-batch`, `client_credentials`, scope `orders.read`, `client_secret_basic` only; the secret is NOT in the file — the config tree `secrets/spring/security/oauth2/authorizationserver/client/batch/registration/client-secret` (`optional:configtree:./secrets/`) |
| `IssuerTokenTest.java` | the issuer on a random port: a client_credentials request → 200; a wrong secret → 401. The secret is a test value set as a property for this test only (built from two constants; no secret in the shipped yaml) |
| `README.md` (anchor) | a dated "since unit 27" note (line 11 kept, §README) |

## The BLOCK (S10.88; §U27 order (1)) — run before anything below (filed under `spring-security-complete/_research/ev27-2026-12-06/block/`)

- `mvn -o -B verify` WITH the ITs ×3 on a `cp -c` copy (`harness/block27.sh` → `verify27.sh`), each started only at 1-minute AND 5-minute load
  < 8 (printed; the script waits while either is higher): **exit 0 ×3 (138 s, 134 s, 138 s)** · the reactor's lines, read off each run's own log:
  `TiffinBox` (the parent) + **four modules** `TiffinBox Core`, `TiffinBox Web`, `TiffinBox Client`, `TiffinBox Issuer` — all SUCCESS · the
  `Tests run:` summary lines in log order **web 141 / web ITs 15 / client 6 / issuer 2, 0 F 0 E, each run** · `IssuerTokenTest` 2/0/0,
  `OpenApiSpecTest` 1/0/0 (the OpenAPI document unmoved), `ResourceServerOpaqueTest` 2/0/0, `ResourceServerJwtTest` 2/0/0 each run · 0
  "Downloading from" · Testcontainers left 0. Loads (1-min / 5-min) before the three verifies: 5.82/3.54, 4.10/7.84, 5.88/7.42
  (the script waited while either was ≥ 8, `block27.txt`). The probe's ×1 read web 137 (before units 25-26 added 4); its "5 modules" counted
  the parent line.
- Plants (`harness/plants27.sh`, `mvn -o -B clean test` over the whole reactor on its own `cp -c` copy; the web module's 141 tests green in
  EVERY variant, read off surefire's XML), two rounds (`block27.txt` round 1, `plants-round2.txt` round 2):
  - **A — the client registration removed** (the yaml's whole `client:` block, 7 lines) → `IssuerTokenTest` **red ×2, as ERRORs, not by an
    assertion line**: the context cannot load — deepest cause `IllegalStateException: Client id must not be empty.` (the test's own secret
    property still names `client.batch.registration`, so Boot's properties hold a client with no id). Said as measured: the test refuses the
    plant at context start.
  - **B — the registration kept, its scope `orders.read` → `orders.write`** (added in round 2 so the refusal is BY ITS OWN ASSERTION LINE) →
    `IssuerTokenTest.aClientGetsAToken` **failure `expected: 200 but was: 400` at `IssuerTokenTest.java:39`**; `aWrongSecretIsRefused` green.
  - **control** (no change) → `IssuerTokenTest` 2/0/0 green, both rounds.
  - Round 2 was started at a 1-minute load of 19.15 (the verify JVMs had just ended; plants are not timing-sensitive — the gate applies to
    the verifies); round 1 at 7.14.


## The receipts (`C27_M2=<a cp -c clone of m2-seed-c10-s4> ./receipts.sh`)

Every capture below is in `receipts.md5` (the scan's too — RED-U25 #527); `.r-NAME.run` files are the unmasked run bodies (one per run, not
hashed). Runs of record ×3, md5-equal on all seven: bash 3.2 (`publish`), bash 5.3, bash 3.2 from a sealed sparse `git clone --shared` in a path with a space. Masked by shape (`harness/mask27.py`): clock times, the issuer's start seconds,
the kid md5 prefixes (the line that compares them keeps its own `differ: yes`), `expires_in`, the seconds between the two t3 asks, the
authorization server chain's lambda identity, FACTOR_BEARER's `issuedAt`, the scan's count of run values. No Keycloak, no container: the
provider is the unit's own issuer JVM.

| capture | what it shows |
| --- | --- |
| `build` | both trees offline (0 downloads); root modules 3 → 4; the edit set (6 files, `^+[^+]`, numstat, 0 removed); after/ = c10-tiffinbox, before/ = c10-unit26/after; core / web / client byte-equal to unit 26's; unit 25's and 26's tests unchanged; the SHIPPED issuer yaml's keys (no secret key); no `SecurityFilterChain` in the module; the web jar's `BOOT-INF/lib` 193 = 193 and the same list; the issuer jar's SAS jars; THE KEY'S ORIGIN (javap of Boot's class); WHOSE WORDS for the 401 |
| `spine` | the issuer: start (its own log line), two chains, two documents, the key set; client_credentials: wrong secret / genuine / unknown scope; the loop (J); introspect / revoke; the store's class on the running JVM; the restart, in the order of record |
| `exercise` | the behavioural check under bash and `zsh -f`, four variants |
| `default` | S10.2 with the module present: A / B, A2 / B2 (unit 25's profile), A3 / B3 (unit 26's profile) |
| `sweep`, `plants`, `scan` | the sweep; chk27's plants (each check red on its own plant); S4-a v2 |

## Notes for the script writer

- **The shipped profile vs this run (RED-U25 #518).** TiffinBox's `application-resource-server.yaml` names `127.0.0.1:18885`; every run here
  sets `spring.security.oauth2.resourceserver.jwt.issuer-uri` ON THE COMMAND LINE to the issuer `http://127.0.0.1:21720` (`receipts.sh`
  `PROF`; `spine :1` says so). Unit 26's opaque profile in `default` A3 / B3: its introspection-uri likewise on the command line (`OPQ`).
- **One class and a yaml make an authorization server.** `IssuerApp` has `main` only; no `SecurityFilterChain` in the module (`build`). The
  running issuer prints TWO chains: the authorization server's **25 filters** and Boot's default **15** (form login) (`spine`, the brief's 25 /
  15 — confirmed). It describes itself twice: OAuth metadata **14** members, the OpenID configuration **19** (the five extra:
  `end_session_endpoint`, `id_token_signing_alg_values_supported`, `scopes_supported`, `subject_types_supported`, `userinfo_endpoint`).
  Both list SIX client authentication methods: the SERVER supports `client_secret_post`; THIS CLIENT's registration allows `client_secret_basic`
  only (that is the exercise).
- **The key set:** 1 key, `kty RSA`, no `alg` / `use` members, kid 36 characters, private members none.
- **The token:** wrong secret → **401 `invalid_client`** (no `error_description`); genuine → 200, members `access_token, expires_in, scope,
  token_type`, `token_type Bearer`, scope `orders.read`; `expires_in` 299 or 300 by the millisecond; the brief: "299" / "300" on screen only, 0 duration
  words (masked); `exp − iat` **300**. **8 claims** `aud, exp, iat, iss, jti, nbf, scope, sub`; `aud` = `tiffinbox-batch`; `sub` = the client id
  (compared, not printed); the header has `alg` RS256 and `kid` and **no `typ`**. Unknown scope `orders.write` → **400 `invalid_scope`**.
- **The loop (no third party):** J (TiffinBox, unit 25's profile, issuer-uri on the command line) → `GET /api/v1/customers` **200**; the
  authorities read off TiffinBox's own DEBUG line (`BearerTokenAuthenticationFilter`, "Set SecurityContextHolder to …"): `SCOPE_orders.read`
  and `FactorGrantedAuthority [authority=FACTOR_BEARER, …]`. Without a token the API's challenge stays `Basic`.
- **Revocation, Spring's words:** introspect → 200 `active: true` (11 members) → `POST /oauth2/revoke` → **200, empty body** → introspect →
  **`{"active": false}` (1 member)** → **J still 200** for the revoked token (J checks the signature, never asks). Unit 28 picks this up.
- **The store (§U27 order (3)):** read off the RUNNING issuer with `jcmd <pid> GC.class_histogram`: `InMemoryOAuth2AuthorizationService` (1
  instance), `InMemoryRegisteredClientRepository`, `InMemoryOAuth2AuthorizationConsentService`, `ImmutableJWKSet` / `JWKSet` — no JDBC class.
  "Forgets at restart" belongs to `InMemoryOAuth2AuthorizationService`: after the restart t3's introspection → `active: false`.
- **The key's origin (RED-U25 #529, off THIS unit's jar):** `generateRsaKey()` and `jwkSource()` are methods of
  `OAuth2AuthorizationServerJwtAutoConfiguration` in `spring-boot-security-oauth2-authorization-server-4.1.3.jar` inside the issuer's boot jar
  (javap); its constant pool names `java/security/KeyPairGenerator`, `java/util/UUID`, `randomUUID`. Say "with no key configured, Spring Boot's
  auto-configuration makes a new key at every start" — Boot's, not SAS's. The restart shows it: kid md5 prefix before ≠ after (`differ: yes`,
  each run; the prefixes themselves are masked in `.out` and printed in `.run`).
- **The restart, order of record (§U27 order (2)), each run:** after the restart, J with t3 (issued before) → **200** (ask 1), **20 s later
  200** (ask 2); then t4 (signed with the new key) → **200** at J; then t3 → **401** `Bearer error="invalid_token", error_description="An error
  occurred while attempting to decode the Jwt: Signed JWT rejected: Another algorithm expected, or no matching key(s) found"`; t4 again 200.
  **Time was separated from the new kid (so "makes TiffinBox fetch" MAY be voiced):** the issuer's Tomcat access log (pattern names the
  user agent; the harness's own curl calls left out) counts TiffinBox's `GET /oauth2/jwks`: before the restart 1 (J's first fetch); at the
  restarted issuer **0 after the two t3 asks 20 s apart**, **1 after t4** — the old token kept passing while time passed and no new kid
  arrived; the first token with the new kid made TiffinBox fetch the new key set, and from then on t3 → 401. (A cache claim by behaviour at
  the provider, S4B.d — not by TiffinBox's log.) Hook after BLUE: "…until a token signed with the new key reaches TiffinBox. Then the old one is
  refused." — and with this measurement the brief's "makes TiffinBox fetch the new key" is also true.
- **Numbers vs the brief:** 25 / 15 filters, 14 / 19 members, 1 key, 8 claims, exp − iat 300, 401 / 400 — all as predicted. Web tests 141
  (the probe's 137 predates units 25-26). Reactor: four modules + the parent line (the probe's "5"). Start time: the brief's 1.97 s is the
  probe's; this unit's start seconds are masked per run (printed in `.run`) — do not voice a number.
- **No token string, kid, `jti` value or client secret is in this unit or its filing** (unit 27 has no on-screen exemption). The test's
  secret is the word `test-only-not-a-secret` (a word run, not a value).

### Whose words (each resting on a capture IN THIS UNIT)

| words | whose | capture |
| --- | --- | --- |
| `invalid_client` (401, wrong secret; `client_secret_post` for this client) / `invalid_scope` (400) | Spring Authorization Server's token endpoint | `spine`, `exercise` |
| `{"active": false}` after `/oauth2/revoke` (200, empty body); after the restart | Spring Authorization Server's introspection endpoint | `spine` |
| "An error occurred while attempting to decode the Jwt: " (the prefix) | Spring Security's — `NimbusJwtDecoder.class` in `spring-security-oauth2-jose-7.1.3.jar` of this boot jar | `build`, `spine` |
| "Signed JWT rejected: Another algorithm expected, or no matching key(s) found" | **Nimbus JOSE+JWT's** — the string is in `DefaultJWTProcessor.class` / `DefaultJOSEProcessor.class` of `nimbus-jose-jwt-10.9.1.jar` in this boot jar, NOT in Spring Security's resource-server jar (the prompt's "Spring Security's resource server's" is corrected by this read); Spring Security wraps it and sends it in its `Bearer` challenge | `build`, `spine` |
| `Bearer error="invalid_token"`, `error_uri`, `resource_metadata`; `Basic realm` without a token | Spring Security's resource server entry points (TiffinBox) | `spine`, `default` |
| a new key every start | Spring Boot's auto-configuration (`OAuth2AuthorizationServerJwtAutoConfiguration.generateRsaKey`) | `build`, `spine` |

## UNMEASURED (named; not to be voiced)

- SAS inside TiffinBox's own JVM (the brief: Boot would back off) — not tried in this lane, by the prompt's rule.
- How long TiffinBox's key cache would keep the OLD key with no new kid beyond the 20 s measured here.
- The authorization_code / refresh_token flows of the issuer (unit 28's Spring side; not in this unit).
- A persistent store (JDBC) and a configured key (`JWKSource` bean) — not built.
- Chrome (curl plays the caller); a non-local issuer.

## Exercise (`exercise/`)

"TiffinBox's batch job asks for `orders.write` and gets `invalid_scope`. Get it a token." The learner's file says HOW the batch job asks:
`client-authentication-method` and `scope`. Broken `batch-token-request.txt` (`client_secret_basic`, `orders.write` → 400 `invalid_scope`);
`solution/batch-token-request.txt` (`orders.read` → 200); refused BY NAME `refused/batch-token-request.txt` and
`refused/batch-token-request-read.txt` (`client_secret_post` with either scope → 401 `invalid_client`: the registration allows
`client_secret_basic` only). `check.sh` is behavioural: the file is APPLIED to a FRESH issuer (the issuer jar, its shipped yaml, a generated
secret in its config tree, 127.0.0.1:21721) — one client_credentials request built from it; PASS only on 200. Run by `receipts.sh` under bash
AND `zsh -f`. It depends on the env `receipts.sh` sets (`EX_H`, `EX_SEC`, `EX_IJAR`, `EX_PY`, `JAVA_HOME`), `/usr/bin/curl`, `perl`, `sed`,
and the python `receipts.sh` uses.
