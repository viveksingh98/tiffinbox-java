# Course 10 · unit 26 — Opaque Tokens and Introspection

**Anchor change (on unit 25's).** `before/` is a frozen copy of `../c10-unit25/after`; `after/` is `../c10-tiffinbox` byte for byte at this
commit. The change lets TiffinBox's API take OPAQUE bearer tokens — it asks the provider about each one (RFC 7662 introspection) — only where an
introspection endpoint is configured, and only when no JWT key source is:

| file | what |
| --- | --- |
| `TiffinBoxSecurity.java` | an `ObjectProvider<OpaqueTokenIntrospector>` and the `else if (introspectors.getIfAvailable() != null) http.oauth2ResourceServer(o -> o.opaqueToken(withDefaults()))` under unit 25's `if` (the DSL takes one of `jwt` / `opaqueToken`; a `JwtDecoder` wins when both are configured) |
| `application-opaque.yaml` | the profile `opaque`: `introspection-uri` = the LOCAL provider's realm (`127.0.0.1:18885`), `client-id: tiffinbox-rs`; NO secret key — the secret comes from the config tree `secrets/spring/security/oauth2/resourceserver/opaquetoken/client-secret` |
| `ResourceServerOpaqueTest` | the test's own introspection endpoint (the JDK's HttpServer on the loopback): an inactive token → 401 `Bearer … "Provided token isn't active"`, an active one → 200, and one question per request |
| `OpaqueProfileYamlTest` | the profile as the yaml writes it (S10.107): the introspection-uri and client-id read from the file, no client secret, no jwt issuer |
| `README.md` (anchor) | a dated "since unit 26" note (line 11 kept) |

No pom change: the introspector is in `spring-security-oauth2-resource-server` (unit 25's jar); `BOOT-INF/lib` is unchanged (`.r-build.out`).
Unit 25's three tests are byte-equal in `before/` and `after/`. The edit set as counted off `before/` → `after/` is in `.r-build.out`.

## The BLOCK (S10.88; the AMENDMENT's ev26 order) — run before anything below (filed under `spring-security-complete/_research/ev26-2026-12-05/block/`)

- `mvn -o -B verify` WITH the ITs ×3 on a `cp -c` copy (`harness/block26.sh` → `verify26.sh`), each started only at 1-minute AND 5-minute load
  < 8 (printed; the script waits while either is higher): **exit 0 ×3 · web 141 / ITs 15 / client 6 each run** (read off each run's log; unit
  25's 138 + this unit's 3) · `ResourceServerOpaqueTest` 2/0/0, `OpaqueProfileYamlTest` 1/0/0, unit 25's `ResourceServerJwtTest` 2/0/0,
  `NoResourceServerByDefaultTest` 1/0/0, `ResourceServerProfileYamlTest` 1/0/0, `OpenApiSpecTest` 1/0/0 (the OpenAPI document unmoved) each
  run · `ElasticsearchIT` 2/0/0 · 0 "Downloading from" · Testcontainers left 0. Loads before the three verifies: 3.17/7.88, 4.85/7.29, 5.68/6.88.
- Plants ×3 (`harness/plants26.sh`), each red by ITS OWN test, unit 25's jwt tests green in every variant, the control green ×3:
  - **A** the opaque branch removed → `ResourceServerOpaqueTest.anActiveTokenIsAnsweredAndEveryRequestAsks:69` (`expected: 200 but was: 401`)
    and `.anInactiveTokenIsRefused:61` (the challenge is Basic, not Bearer);
  - **B** `opaqueToken()` whenever no `JwtDecoder` exists (a bare `else`) → `NoResourceServerByDefaultTest` ERROR, deepest cause
    `NoSuchBeanDefinitionException: No qualifying bean of type '…introspection.OpaqueTokenIntrospector' available` (the default context cannot
    start) — unit 25's test refuses unit 26's plant B unchanged;
  - **C** the yaml key renamed (`introspection-uri` → `introspection-url`) → `OpaqueProfileYamlTest.theProfileNamesTheLocalProvidersIntrospectionEndpoint:28`
    `expected: "http://127.0.0.1:<port>/realms/…/introspect" but was: null`.
- The plant rounds were gated on the 1-minute load only: each round's four parallel test JVMs lift the 5-minute average above 8 by
  themselves (measured: 48 one-minute after round 1 of the first attempt). A first BLOCK attempt (verify ×3 green, plants round 1 as above) was
  stopped and re-run whole after one test line changed (the test-only client secret shortened below S4-a v2's 16-character threshold); both
  are filed (`block26-attempt1-superseded.txt`, `block26.txt`).

## The receipts (`C26_M2=<a cp -c clone of m2-seed-c10-s4> ./receipts.sh`)

Every capture below is in `receipts.md5` (the scan's too — RED-U25 #527); `.r-NAME.run` files are the unmasked run bodies (one per run, not
hashed). Runs of record ×3, md5-equal on all ten: bash 3.2 (`publish`), bash 5.3, bash 3.2 from a sealed copy in a path with a space. Masked by
shape (`harness/mask26.py`): clock times, seconds to ready, image / volume counts, the byte count of Boot's 500 error body (a timestamp), the scan's
count of run values. `receipts.md5` itself is left out of the scan's file list (it exists only after the first publish).

| capture | what it shows |
| --- | --- |
| `build` | both jars offline (0 downloads); the edit set (files, `^+[^+]`, numstat); after/ = c10-tiffinbox, before/ = c10-unit25/after; unit 25's lines kept; the SHIPPED yaml's keys; `BOOT-INF/lib` before / after; WHOSE WORDS: the classes of the boot jar's resource-server jar holding "Provided token isn't active" |
| `kc` | Keycloak 26.8.2 by digest, 127.0.0.1:21740 only; the realm: three confidential clients (flags read back), each client's service-account user read by its own endpoint, events on |
| `default` | S10.2: A (after/, no profile) beside B (before/ = unit 25's anchor): the same chain, a bearer header → `Basic`; A2 / B2 with unit 25's profile: the same chain, the batch token 200 on both |
| `introspect` | Keycloak's introspection endpoint by curl: active / member count per asker; no credentials; the token's own client; Keycloak's reasons off its event list |
| `opaque` | H (the opaque profile): its chain vs the default; refusals in Spring Security's words; the audience mapper added → active true → 200; `/dashboard`; INTROSPECT_TOKEN per call on H vs G (jwt); revocation on H vs G |
| `exercise` | the behavioural check under bash and `zsh -f` |
| `down` | the provider paused, then stopped, after H and G started |
| `sweep`, `plants`, `scan` | the sweep; chk26's plants (each check red on its own plant); S4-a v2 |

## Notes for the script writer

- **The shipped profile vs this run (RED-U25 #518, the same trap).** `application-opaque.yaml` names `http://127.0.0.1:18885/realms/tiffinbox/…/introspect`
  and `client-id: tiffinbox-rs`, and has NO client-secret key (`build`). Every run here sets the introspection-uri ON THE COMMAND LINE to the
  throw-away Keycloak on 21740 (`receipts.sh` `OPQ`; `opaque :1` says so), and puts tiffinbox-rs's secret in H's config tree. Unit 25's profile
  in `default` A2 / B2 and in G: its issuer-uri likewise set on the command line (`PROF`). Say "the shipped file names its own address; for this
  run a command-line setting pointed it at this Keycloak".
- **Audience is the whole story (the hook, measured ×3).** tiffinbox-batch's token (aud `account, tiffinbox-api`, sorted) introspected by
  tiffinbox-rs → `active: false` with ONE member; a junk string → the same answer; Keycloak's own reason on its event list: "Client
  'tiffinbox-rs' is not in the token audience" (`introspect`). TiffinBox's opaque path then answers 401 `Bearer error="invalid_token",
  error_description="Provided token isn't active"` — for the good token exactly as for junk (`opaque`). One thing changed: the mapper
  `aud-tiffinbox-rs` (201) → a FRESH token's aud gains `tiffinbox-rs` → active true, 18 members → H 200. A token minted BEFORE the mapper stays
  inactive (the aud is inside the token).
- **The token's own client is not enough** (the wrong solution): tiffinbox-batch introspecting its own token → `active: false`, before and
  after the mapper; Keycloak's reason "Client 'tiffinbox-batch' is not in the token audience". No credentials → 401 `invalid_client` "Invalid
  client or Invalid client credentials" (Keycloak's).
- **One question per request:** Keycloak's INTROSPECT_TOKEN count rose by 3 for H's 3 calls and by 0 for G's 3 (unit 25's jwt path) — counted
  on Keycloak's event list (S4B.d), not on TiffinBox's log.
- **Why some teams prefer it — revocation:** the token revoked at Keycloak (200) → introspection false → H 401 "Provided token isn't active" at
  once; G (jwt) still 200 for the same revoked token; a token minted after → 200 on both (the control).
- **The price — the provider must be up:** Keycloak paused → H's request did not answer within curl's 20 s (no status; "hangs" — the probe gave
  up at 40 s); G answered 200 from its warm key cache. Keycloak STOPPED → H answered **500** within 20 s (connection refused; not 401); G 200.
  The brief's UNMEASURED row "opaque path with Keycloak stopped" is now measured: 500.
- **Chains:** the opaque profile adds the same two filters as unit 25's jwt profile (29 → 31: `OAuth2ProtectedResourceMetadataFilter`,
  `BearerTokenAuthenticationFilter`); no token → the API's challenge stays `Basic`. The default run and unit 25's profile are unmoved by this
  change (A = B, A2 = B2, filter names in order).
- **Shipped endpoints only (§U26).** `/api/v1/customers` (200 / 401) and `/dashboard` (403 `insufficient_scope`, "The request requires higher
  privileges than provided by the access token."). The principal's class (`BearerTokenAuthentication`) is visible on no endpoint TiffinBox ships
  — the probe read it on its harness `/probe/whoami`; not shown or voiced as TiffinBox's.
- **Numbers that moved from the brief:** the probe's "23 names" was a USER token (pkce-cli); tiffinbox-batch's active answer has **18** members
  here. The token's aud ORDER differs run to run (Keycloak's) — captures print it sorted. Web tests 141 (not a brief number).
- **No token string, kid, `sub` / `jti` value or client secret is in this unit or its filing** (unit 26 has no on-screen exemption). The two
  test-only placeholders in `ResourceServerOpaqueTest` (the client id `test-introspector`, the client secret word `not-a-secret`) are words, not values.

### Whose words (each resting on a capture IN THIS UNIT)

| words | whose | capture |
| --- | --- | --- |
| "Provided token isn't active" (`error_description` of the 401) | Spring Security's — the string is in `SpringOpaqueTokenIntrospector.class` (and `RestClientOpaqueTokenIntrospector`, `SpringReactiveOpaqueTokenIntrospector`) of `spring-security-oauth2-resource-server-7.1.3.jar` inside this run's boot jar | `build` (WHOSE WORDS lines), `opaque` |
| `Bearer error="invalid_token"`, `error_uri`, `resource_metadata` | Spring Security's challenge (the resource server's entry point) | `opaque` |
| "insufficient_scope" / "The request requires higher privileges than provided by the access token." | Spring Security's (403 on `/dashboard`) | `opaque` |
| "Client 'tiffinbox-rs' is not in the token audience", "Client 'tiffinbox-batch' is not in the token audience", "Access token JWT check failed" | Keycloak's — `details.reason` on its event list | `introspect` |
| `active: false` / `true`, `invalid_client` "Invalid client or Invalid client credentials" | Keycloak's introspection endpoint | `introspect`, `opaque` |
| 500 with the provider stopped | TiffinBox's (Boot's error body); its log counts "Connection refused" | `down` |

## UNMEASURED (named; not to be voiced)

- The principal class / authority names on a shipped endpoint (none exposes them).
- Why the 500 with the provider stopped (only the status and two log phrase counts are captured; the exception chain is not filed).
- How long H waits on a paused provider before it gives up on its own (curl stopped at 20 s; no client timeout is configured in the anchor).
- A user token (pkce-cli) on the opaque path — the realm here has no person; the probe's 23-member answer is not re-taken.
- Introspection response caching (none configured; each call asked — the count above).
- Chrome (curl plays the caller); Keycloak's outbound traffic; a real (non-local) provider.

## Exercise (`exercise/`)

"Every request with a fresh token gets 401 'Provided token isn't active'. Make introspection work." — broken `batch-mappers.json` (tiffinbox-batch
with the `tiffinbox-api` mapper only), `solution/batch-mappers.json` (+ `aud-tiffinbox-rs`), `refused/application-opaque.yaml` (`client-id:
tiffinbox-batch` — introspecting with the token's own client; refused BY NAME). `check.sh` is behavioural: the learner's file is APPLIED to the
run's Keycloak (`apply.py` replaces the client's mappers) or used as the opaque profile file of a fresh TiffinBox (X, 21726), then a fresh batch
token asks `GET /api/v1/customers`; PASS only on 200. Run by `receipts.sh` (it needs the run's Keycloak and H) under bash AND `zsh -f`. It depends
on the env `receipts.sh` sets (`EX_H`, `EX_SEC`, `EX_K`, `EX_JAR`, `EX_PY`, `JAVA_HOME`), `/usr/bin/curl`, `perl`, and the python receipts.sh uses.
