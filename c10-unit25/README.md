# Course 10 · unit 25 — Resource Server: Validating Tokens

**Anchor change (the first of Section 4B).** `before/` is a frozen copy of `../c10-unit23/after` (unit 24 changed no anchor); `after/` is
`../c10-tiffinbox` byte for byte at this commit. The change makes TiffinBox's API a resource server for JWT bearer tokens — only where a key
source is configured:

| file | what |
| --- | --- |
| `tiffinbox-web/pom.xml` | `spring-boot-starter-security-oauth2-resource-server` (Boot manages the version) |
| `TiffinBoxSecurity.java` | an `ObjectProvider<JwtDecoder>` and ONE `if`: `http.oauth2ResourceServer(o -> o.jwt(withDefaults()))` only when a `JwtDecoder` bean exists |
| `application-resource-server.yaml` | the profile `resource-server`: `spring.security.oauth2.resourceserver.jwt.issuer-uri` = the LOCAL provider's realm (18885) |
| `ResourceServerJwtTest` | with a key source on port 9 (nothing listens, nothing dialled): an unsigned and a malformed token → 401 `Bearer … invalid_token` |
| `NoResourceServerByDefaultTest` | the default run: no `JwtDecoder` bean, a bearer header → 401 `Basic` (it exists to refuse plant B) |
| `ResourceServerProfileYamlTest` | the profile as the yaml writes it (S10.107): issuer-uri read from the file, no jwk-set-uri, no introspection |

The probe's candidate (`spring-security-complete/_research/s4b-probe-2026-12-05/trees/edit25-vs-anchor.diff`, 5 files) also carried an
`else if` for an `OpaqueTokenIntrospector`: that line pair is unit 26's and is NOT here. The profile test is this unit's sixth file. The edit
set as counted off `before/` → `after/` is in `.r-build.out` (receipts), never copied from the probe. The three new test files and the yaml
take the candidate's text; the pom and `TiffinBoxSecurity` lines were made by hand on the anchor at `3475137`.

## The BLOCK (S10.88) — run by the lane before anything below (filed under `spring-security-complete/_research/ev25-2026-12-05/block/`)

- `mvn -o -B verify` WITH the ITs ×3 on a `cp -c` copy (`harness/block25.sh` → `verify25.sh`), each started only at 1-minute AND 5-minute
  load < 8 (#485; the script waited while the load was higher): exit 0 ×3 · web 138 / ITs 15 / client 6 each run (read off each run's log) ·
  `ElasticsearchIT` 2/0/0 each run · `OpenApiSpecTest` green each run (the OpenAPI document unmoved) · 0 "Downloading from".
- Plants ×3 (`harness/plants25.sh`), each red by ITS OWN assertion line, the control green ×3:
  - **A** the resource server removed → `ResourceServerJwtTest.anUnsignedTokenIsRefused:32` and `.aMalformedTokenIsRefused:39`
    (`Expecting actual: "Basic realm="Realm", charset="UTF-8"" to start with: "Bearer"`);
  - **B** `oauth2ResourceServer()` unconditional → `NoResourceServerByDefaultTest` ERROR, deepest cause `NoSuchBeanDefinitionException:
    No qualifying bean of type 'org.springframework.security.oauth2.jwt.JwtDecoder' available` (the default context cannot start);
  - **C** the yaml key renamed (`issuer-uri` → `issuer-url`) → `ResourceServerProfileYamlTest.theProfileNamesTheLocalProvidersIssuer:27`
    `expected: "http://127.0.0.1:<port>/realms/tiffinbox" but was: null`.

## The receipts (`C25_M2=<a cp -c clone of m2-seed-c10-s4> ./receipts.sh`)

| capture | what it shows |
| --- | --- |
| `build` | both jars offline (0 downloads); the edit set (files, `^+[^+]`, numstat); after/ = c10-tiffinbox, before/ = c10-unit23/after; no probe endpoint or opaque branch shipped; `BOOT-INF/lib` before / after by `unzip -l`; the jars added; Nimbus on the boot jar's class path |
| `kc` | Keycloak 26.8.2 by digest, 127.0.0.1:21740 only; the realm: two service-account clients, 0 users |
| `default` | S10.2: A (after/, starter on the class path, no profile) beside B (the anchor): 29 filters each, the same names in order; a bearer token at the API → 401 `Basic` on both |
| `spine` | C (the profile + the run's issuer): 31 filters; every refusal's exact words; `/dashboard` 403; audience on D; CSRF on a SHIPPED POST |
| `skew` | #478: one token on the running jar at ≥ 50 s and ≥ 70 s past its own `exp` |
| `keys` | warm / cold key cache with the provider paused; the provider down at start |
| `sweep`, `exercise`, `plants`, `scan` | the sweep; the exercise check under bash and `zsh -f`; chk25's plants; S4-a v2 |

## Notes for the script writer

- **Whose words.** Every `error_description` is Spring Security's (the resource server's `BearerTokenAuthenticationEntryPoint` /
  `BearerTokenAccessDeniedHandler`), behind Spring's prefix "An error occurred while attempting to decode the Jwt: "; "Signed JWT rejected:
  Invalid signature" and "Another algorithm expected, or no matching key(s) found" are Nimbus's (unit 24 read the jars; Nimbus
  `nimbus-jose-jwt-10.9.1.jar` is the one in the boot jar); "Unsupported algorithm of none", "The iss claim is not valid", "The aud claim is
  not valid", "Jwt expired at …" are Spring Security's. The 403 on `/dashboard` is `insufficient_scope` with "The request requires higher
  privileges than provided by the access token." (Spring's).
- **The skew (#478, the AMENDMENT §U25).** Measured on the RUNNING jar ×3 (one run of record each): one tiffinbox-batch token answered 200 at
  ≥ 50 s and < 60 s past its own `exp`, and 401 "Jwt expired at <its exp>" at ≥ 70 s and < 80 s past it; offsets are the request's clock minus
  the token's own `exp` (the exact second is in each `.r-skew.run`: exp+51 s → 200 and exp+71 s → 401 in each run of record). That brackets the allowed skew in [50 s, 70 s) on this jar — with Spring
  Security's default `JwtTimestampValidator` clock skew PT1M (a bare instance, `defaults.txt:1`) it is consistent with "sixty seconds of clock
  skew". The running decoder's validator was NOT read by reflection (no harness fixture inside TiffinBox's context): the voiced number rests on
  the HTTP bracket plus the default, said that way. **Harness setting:** tiffinbox-batch's access-token lifespan is 90 s in this realm (the
  client attribute `access.token.lifespan`), so a token is unexpired through the whole SPINE walk (the capture checks it) and the skew points
  come ~2.5 minutes after issue. It is the harness's, not Keycloak's default (300 s) and not TiffinBox's.
- **Shipped endpoints only (#479).** Bearer GET = `GET /api/v1/customers`; scopes are not roles = `GET /dashboard` (`hasAuthority("OWNER")`)
  → 403 `insufficient_scope`; CSRF = the shipped `POST /api/v1/customers/{name}/pauses?days=1` (`CustomerPauses`, with an `Idempotency-Key`):
  bearer without a CSRF token → 201, Basic without → 403, Basic + the session's CSRF token → 201. The principal's CLASS and its authority
  NAMES (`JwtAuthenticationToken`, `FACTOR_BEARER`, `SCOPE_…`) are visible on no endpoint TiffinBox ships: they were read only on the probe's
  `/probe/whoami` (a harness fixture, `u25-rN`) and are voiced, if at all, as the harness's reading, never as TiffinBox's answer.
- **The challenge without a token stays `Basic`** on this anchor (the default chain's entry point); `Bearer error=…` appears only for a
  presented-and-refused token, and each such challenge names `resource_metadata` (`/.well-known/oauth-protected-resource`, public, 200).
- **Audience.** The anchor's profile sets NO `audiences` (the brief's candidate): with the profile as shipped, a token minted for another API
  (tiffinbox-web's, `aud [account]`) is ACCEPTED (spine `C tiffinbox-web's token … 200`); `audiences: tiffinbox-api` (D) refuses it with "The
  aud claim is not valid" and accepts tiffinbox-batch's (aud `[tiffinbox-api, account]`, the realm's audience mapper). That gap is the
  exercise. In this harness realm tiffinbox-web is a service account (no browser flow) — the words "tiffinbox-web's token" name a client
  without the mapper, nothing more.
- **Provider down.** At start: TiffinBox starts, and a token then answers 500 (not 401). After start with the provider paused: a jar that
  already fetched the key set answers 200 (warm), one that has not answers 500 (cold), 200 once the provider is back.
- **No token string, kid, `sub` / `jti` / `sid` value or client secret is in this unit or its filing** (unit 25 has no on-screen exemption;
  ⚑S4B-1 is unit 24's only). Captures carry statuses, words, claim NAMES, `iss` / `aud` / `azp` / `scope` and lengths. S4-a v2
  (`harness/scan25.py`, BLUE's `s4a_v2.py` cmp-equal) runs its plants and near misses first, then real lines built from the run's own
  values, then every unit file, every capture and every line the edit ADDS (the anchor README's older lines predate this unit: its
  `password=…` placeholder at README.md:1746 is Course 9's, commit 5b6ea72, and is not this unit's to change).
- **README line 11** of `c10-tiffinbox/README.md` is not edited; a dated note "since unit 25" is appended to the notes block with the
  `BOOT-INF/lib` counts (`.r-build.out`). The builders that name that README (`_builders/s1008.py`, `s1009.py`, `s1011.py`, `s1012.py`) read
  it with `gshow(p, rev=EVC)` at each unit's pinned evidence commit, never at HEAD — the appended note moves no published md5.

## UNMEASURED (named; not to be voiced)

- The running decoder's `JwtTimestampValidator` clock skew by reflection off TiffinBox's own context (see the skew note).
- The principal class / authority names on a shipped endpoint (none exposes them).
- The wrong solution `hasAuthority("SCOPE_profile")` against Keycloak's tokens on the running jar: measured only by the exercise's test
  (its own key set, two tokens one `aud` apart) — still 200 for the other API's token, refused by name.
- The C9 rate limiter keyed by `sub`: not run. Read off the code: `RateLimitFilter` keys its bucket by `request.getRemoteAddr()`, never by the
  principal, so a bearer token changes no bucket.
- Chrome (curl plays the caller); Keycloak's outbound traffic; a real (non-local) provider.

## Exercise (`exercise/`)

"TiffinBox accepts tiffinbox-web's token, minted for someone else's API. Make the API demand its own audience." — broken
`application-resource-server.yaml` (no `audiences`), `solution/application-resource-server.yaml` (`audiences: tiffinbox-api`),
`refused/TiffinBoxSecurity.java` (`hasAuthority("SCOPE_profile")` on `/api/**` — refused BY NAME). `check.sh` is behavioural: the file in a
`cp -c` copy of `after/`, `AudienceExerciseTest` (an in-test key set; two tokens one `aud` apart) run offline; PASS only when it runs and
passes. Under bash and `zsh -f`. It depends on `mvn` and a JDK 25 on `PATH` as the caller sets them (receipts.sh: `JAVA_HOME=/opt/homebrew/opt/openjdk@25`),
`/usr/bin/python3`, `cp -c` (#510: nothing beyond what receipts.sh already requires).
