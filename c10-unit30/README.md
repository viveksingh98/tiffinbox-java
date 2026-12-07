# Course 10 · unit 30 — Roles vs Authorities vs Scopes

**Anchor change (on unit 29's `after`).** `before/` is a frozen copy of `../c10-unit29/after`; `after/` is `../c10-tiffinbox` byte for byte at
this commit. The rule list in `TiffinBoxSecurity` is UNCHANGED (the owner line keeps `hasAuthority("OWNER")`, `TiffinBoxSecurity.java:60`); the
change adds one test class and the anchor README's dated note (`.r-build.out`: the files, 0 removed lines, main sources the same, the web jar
byte-equal before / after):

| file | what |
| --- | --- |
| `tiffinbox-web/src/test/java/com/tiffinbox/web/AuthorityNamesTest.java` | the users table's authorities as stored (Asha `OWNER`, Ravi `CUSTOMER`, none starting with `ROLE_`) and the owner line through TiffinBox's own chain over HTTP Basic (Asha 200, Ravi 403 on `/revenue`) |
| `README.md` (anchor) | a dated "since unit 30" note |

The `hasRole("OWNER")` line is the harness's and the exercise's plant, never shipped. The shutdown token stays as it is (⚑S5A-4: its successor
is NAMED, not retired — see the notes below); nothing about `/shutdown` was changed or measured here.

## The BLOCK (the brief's AMENDMENT §U30 order) — filed under `spring-security-complete/_research/ev30-2026-12-06/`

(1) **The test + `verify` WITH the ITs ×3 + the plant** (`captures/verify-v1..v3.txt`, `plants.txt`): `mvn -o -B clean verify` on a `cp -c`
copy, each run's head gated on 1-minute AND 5-minute load < 8 (v1 2.66 / 3.87, v2 5.93 / 5.17, v3 6.37 / 5.88): exit 0 ×3, reactor parent + 4
modules SUCCESS, web 152 (unit 29's 147 + 5) · ITs 15 · client 6 · issuer 2, 0 failures 0 errors, `AuthorityNamesTest` 5/0F0E,
`OwnerRoutesTest` 6/0F0E, Downloading 0. Plant (ONE method word: `hasRole("OWNER")` on the owner line) → `AuthorityNamesTest` 5 run, 1
failure, red on its own line `ashaPassesTheOwnerLine:61 [Asha GET /revenue through the owner line]`; control (the shipped
`hasAuthority("OWNER")`) → 5/0F0E. One more run on a `cp -c` copy of `c10-tiffinbox` as committed (= `after/`, `diff -r` same), 2026-12-07
(`b/verify-b1.txt`, load 5.73 / 4.67 at its head): exit 0, web 152 · ITs 15 · client 6 · issuer 2, 0F 0E, Downloading 0.

(2) **The hook, its control, the token, the wrong solution** (`captures/core-r1..r3.txt` and `.r-core.out`; `harness/core30.sh`, built
from the S5A probe's filed `core.sh` F block, `u30tok.sh` and `wrong.sh` F2): the SAME tree `tw` (after/ + `harness/tw.diff`, the probe's
filed harness tree), the same users, the same request, ONE thing changed — no `probe.s5a.order` (`hasAuthority("OWNER")`) → Asha
`GET /revenue` **200** `{"monthRevenue":24300}`, Ravi 403; `probe.s5a.order=role` (`hasRole("OWNER")`) → **Asha 403**
`{"status":403,"error":"Forbidden","path":"/revenue"}`, Ravi 403. Chain 29 filters in both; the WARN / ERROR lines equal by text (4 vs 4, 0
differing). The authorities read on the running app: Asha `[FACTOR_PASSWORD, OWNER]`, Ravi `[CUSTOMER, FACTOR_PASSWORD]`. Method level (G,
method security on in the harness only): Asha `hasRole('OWNER')` 403, `hasAuthority('OWNER')` 200, the three scope checks 403; Ravi 403 on all
five. The issuer (TiffinBox's own `tiffinbox-issuer`, client_credentials, scope `orders.read`): token 200, three dot-joined parts, **8
claims** (`aud exp iat iss jti nbf scope sub` — names only), **no role / authorities claim**; at TiffinBox (resource-server profile, chain 31
filters) its authorities are **`[FACTOR_BEARER, SCOPE_orders.read]`**; `hasAuthority('SCOPE_orders.read')` 200; bare `orders.read`,
`hasRole('orders.read')`, `hasRole('OWNER')`, `hasAuthority('OWNER')` and `/revenue` → 403 with the `insufficient_scope` header and an empty
body. A Basic user on the same JVM keeps `OWNER` (Asha `authority` 200; Asha / Ravi on `scope` → 403, bare `WWW-Authenticate: Bearer`).
F2 (`hasRole("ROLE_OWNER")`): the start stops — `java.lang.IllegalArgumentException: ROLE_OWNER should not start with ROLE_ since ROLE_ is
automatically prepended when using hasAnyRole. Consider using hasAnyAuthority instead.` (inside `BeanInstantiationException … 'tiffinBoxChain'`),
no java process left.

(3) **The "names hasAnyRole" clause — read off the jar only** (`.r-build.out`, `unzip -p … | strings`):
`org/springframework/security/authorization/AuthorityAuthorizationManager.class` in spring-security-core-7.1.3.jar holds TWO refusal
strings — `… is automatically prepended when using hasAnyRole. Consider using hasAnyAuthority instead.` (a string-concat template, so
`strings` prints only its tail; these are the words the start printed) and a separate, whole `… should not start with ROLE_ since ROLE_ is
automatically prepended when using hasRole. Consider using hasAuthority instead.`; `AllAuthoritiesAuthorizationManager.class` holds only
the hasAnyRole tail. `chk30.py` checks both strings in `AuthorityAuthorizationManager`'s block, each red on its own plant. The script may say
"the message names hasAnyRole" (the start's own words, F2) and that the jar also holds a hasRole wording which this start did NOT print; how
the configuration's `hasRole` reaches the hasAnyRole wording is not measured.

**S10.2 by capture** (`.r-core.out` S10.2): before/'s and after/'s web jars are byte-equal (`.r-build.out`, md5); started with no profile
each: 29 filters, Asha 200 / Ravi 403, WARN / ERROR lines 4 vs 4, 0 differing, by TEXT with FULL logger names (each start also writes
`full.log` with the pattern `%level %logger : %m`) — `io.netty.resolver.dns.DnsServerAddressStreamProviders`,
`org.flywaydb.core.internal.database.base.Database`, `org.springdoc.core.events.SpringDocAppInitializer` ×2; **0** from a logger under
`org.springframework.security`. This fixes the blind count RED #622 / BLUE #653 found in unit 29's `core29.sh` / `chk29.py` (an abbreviated
name such as `o.s.core.events.SpringDocAppInitializer` is springdoc's, and Spring Security's own abbreviate as `o.s.security.…` or `s.s.w.…`,
which `^o\.s\.s\.` never matched); unit 29's files are not edited. Each start prints its jar's md5 prefix.

## Whose words (each read off a capture line or a class in the jar)

| what the client or the log shows | whose | where |
| --- | --- | --- |
| `{"status":403,"error":"Forbidden","path":"/revenue"}` (Asha under `hasRole("OWNER")`; Ravi under either word) | Spring Boot's error body (the error dispatch, permitted by TiffinBox's first rule) | `.r-core.out` Ac / F |
| `WWW-Authenticate: Bearer error="insufficient_scope", error_description="The request requires higher privileges than provided by the access token.", error_uri="https://tools.ietf.org/html/rfc6750#section-3.1"` — for EVERY missing authority on the token, a role check included | Spring Security's: the description string is held by `BearerTokenAccessDeniedHandler` (spring-security-oauth2-resource-server 7.1.3) — read off the jar; the header as captured | `.r-core.out` J; the jar's string in `.r-build.out` |
| a bare `WWW-Authenticate: Bearer`, empty body (a Basic user refused on the resource-server profile) | the resource-server profile's chain (header as captured; the class not read) | `.r-core.out` J |
| `java.lang.IllegalArgumentException: ROLE_OWNER should not start with ROLE_ since ROLE_ is automatically prepended when using hasAnyRole. Consider using hasAnyAuthority instead.` (the start stops) | Spring Security's words; the hasAnyRole template's tail is held by `AuthorityAuthorizationManager` (and `AllAuthoritiesAuthorizationManager`) in spring-security-core 7.1.3 — read off the jar (the same class also holds a separate hasRole wording, not printed by this start) | `.r-core.out` F2, `.r-exercise.out`; the jar's strings in `.r-build.out` |

## Notes for the script writer

- The hook (measured ×3, same tree, one word changed): "Asha owns TiffinBox — yet `hasRole("OWNER")` refuses her: four oh three. Her
  authority is `OWNER`; a role check asks for `ROLE_OWNER`." Control: the shipped `hasAuthority("OWNER")` → Asha 200.
- `string`: an authority is a plain string; TiffinBox stores `OWNER` and `CUSTOMER` (AuthorityNamesTest), and sign-in adds
  `FACTOR_PASSWORD` (read on the running app). `factor`: the token's twin is `FACTOR_BEARER` (U12's call-back).
- `scope`: the issuer's token carries 8 claims and no role claim; TiffinBox turns its `scope` into `SCOPE_orders.read`. Only the prefixed
  name passes; a bare `orders.read`, `hasRole('orders.read')` and both owner checks are refused.
- `words`: Spring Security answers every missing authority on a token with the same `insufficient_scope` header — it says "the access token"
  even for a role check. Say it as Spring Security's words (the string lives in `BearerTokenAccessDeniedHandler`, read off the jar).
- The wrong solution `hasRole("ROLE_OWNER")`: the start stops with Spring Security's words, quoted exactly (never paraphrased as "hasRole").
  "The message names hasAnyRole" is the start's own words; the jar holds another wording, hasRole's, in the same class that this start did not
  print — never say which code path chose it (unmeasured).
- `choose`: `hasAuthority` with the exact stored string. A `ROLE_` convention through a converter or `GrantedAuthorityDefaults` is named, not
  shown (unmeasured).
- `token` (⚑S5A-4, NAMED, NOT RETIRED): the owner line already guards `POST /shutdown` with OWNER + two factors; the shutdown token stays in
  Section 5. Name the successor; do not say the token is gone.
- Keycloak roles are not part of this unit's measurement — say "TiffinBox's own issuer's token".
- No duration words: nothing in this unit's captures is a duration (the token's lifetime is not voiced).

## Ports (§P, unit 30 = 21690-21699)

21691 Ac (control) · 21692 F (hook) · 21693 G (method level) · 21694 F2 (never starts) · 21695 B (before/'s jar) · 21696 Aa (after/'s jar) ·
21697 the issuer (TiffinBox's own `tiffinbox-issuer`, unit 27) · 21698 J (resource-server profile, issuer-uri = 21697) · 21699 the exercise
check · 21890-21899 the ITs during `verify` only.

## The exercise (≤ 25 words on the card)

"The owner line says `hasRole("OWNER")` and Asha gets 403. Make it let her in, Ravi still out." (17 words) Files:
`exercise/TiffinBoxSecurity.java` (broken: `hasRole("OWNER")`), `exercise/solution/` (`hasAuthority("OWNER")`), `exercise/refused/`
(`hasRole("ROLE_OWNER")` — REFUSED BY NAME, after its behaviour: the start stops). `exercise/check.sh` APPLIES the file (built into after/'s
web jar offline, started on 21699) and asks Asha and Ravi `GET /revenue`; PASS only on Asha 200 AND Ravi 403 — the card says both. Run under
bash AND `zsh -f` (`.r-exercise.out`). Depends on: JDK 25, mvn, the seed, openssl, perl, curl.

## The receipts (`bash receipts.sh`)

Runs of record ×3 md5-equal (bash 3.2 · bash 5.x · bash 3.2 in a sealed sparse `git clone --shared` in a path with a space); `receipts.md5`
lists every capture cited here: build, core, exercise, scan, chk. `harness/chk30.py`: every check over the captures, each plant red on its own
check (`.r-chk.out`). Timing and load go to `.r-*.run`, never into a capture. The issuer's token lives in a 600 file in the run's scratch folder
and is deleted after use; the captures carry its shape and claim NAMES only — no token, kid, `sub` / `jti` value or client secret.

## UNMEASURED

- Keycloak's `realm_access` roles and how they would reach TiffinBox through the same converter (#598) — this unit says `SCOPE_` vs roles for
  TiffinBox's OWN issuer's token only.
- A `ROLE_` convention through a converter or `GrantedAuthorityDefaults` (named in the beat `choose`, not run).
- Retiring the shutdown token (⚑S5A-4: named, not retired — the stop path of every receipt depends on it).
- Why the refusal names `hasAnyRole` when the code calls `hasRole`: only that both wordings (hasAnyRole's template and a separate hasRole
  one) live in `AuthorityAuthorizationManager` is read off the jar; the call path from the configuration's `hasRole` to the hasAnyRole
  wording is not measured.
