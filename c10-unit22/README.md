# Course 10 · Unit 22 — OAuth2 Client: Log In With Google (`22-oauth2-client-log-in-with-google`)

**ANCHOR CHANGE** (brief ⚑S4-3). `before/` = unit 21's `after/` (a real tree); `after/` = `c10-tiffinbox` byte for byte (a real tree).
**Configured for Google, run against a local provider:** Google appears only as the text of Spring Security's preset read off the pin's jar
(`.r-presets.out`, a dead SOCKS proxy, 0 requests); every sign-in here is against Keycloak 26.8.2 by digest on 127.0.0.1. Never a live Google sign-in.

| file (in `c10-tiffinbox/`) | what |
|---|---|
| `tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxOAuth2Users.java` | **new**: an `OAuth2UserService<OidcUserRequest, OidcUser>` bean. It lets Spring Security's `OidcUserService` sign the user in as the provider describes them, then looks up the `app_user` row named by `preferred_username` (case ignored) and, when the row exists and is enabled, ADDS the row's authority (OWNER for Asha). No row → the provider's authorities only. Spring Security 7.1.3's `OAuth2LoginConfigurer.getOidcUserService()` takes a bean of this type when one exists, else a plain `OidcUserService` (read with `javap -c -p` off the seed's `spring-security-config-7.1.3.jar`: `getBeanOrNull(ResolvableType.forClassWithGenerics(OAuth2UserService, OidcUserRequest, OidcUser))`, then `new OidcUserService()`) — declaring the bean is the whole wiring, `TiffinBoxSecurity` is unchanged |
| `tiffinbox-core/src/main/java/com/tiffinbox/AppUserRepository.java` | `Optional<AppUserEntity> findByUsernameIgnoreCase(String)` (a Spring Data derived query; two rows differing only by case would be an error, never a guess) |
| `tiffinbox-web/src/main/resources/application-oauth2.yaml` | `client-name: Keycloak (local)` — the login page's link text (unit 21's page showed the issuer URL) |
| `tiffinbox-web/src/test/java/com/tiffinbox/web/OAuth2ProfileYamlTest.java` | + one line: `client-name` read from the file |
| `tiffinbox-web/src/test/java/com/tiffinbox/web/OAuth2AccountLinkTest.java` | **new**: (1) the case measurement on H2 + V8 (`findById("asha")` empty, `findById("Asha")` present, `findByUsernameIgnoreCase("asha")` → `Asha`); (2) the provider's `asha` through the context's OIDC user service → `/dashboard` 200, OWNER among her authorities; (3) a provider user with no row (`kiran`) → `/dashboard` 403, no OWNER. No provider dialled: the registration has no userinfo address, so the service reads the ID token only; MockMvc with Spring Security's filter chain, the user as an `OAuth2AuthenticationToken` |

## The case rule — what was measured, and what it decided
1. **Keycloak 26.8.2 stores user names in lower case:** the realm user created as `Asha` is read back as `asha` (`.r-kc.out`: "users read back … ['asha', 'kiran']";
   also the lane's first Keycloak, `_research/ev22-2026-12-04/captures/`). So `preferred_username` can never arrive as `Asha`.
2. **H2 compares the key as written:** `findById("asha")` finds nothing, `findById("Asha")` finds the row (`OAuth2AccountLinkTest.theRowIsAshaAndTheKeyIsComparedAsWritten`,
   green in every verify run). Unit 08's password sign-in keeps its exact rule (`UsersTableTest.theNameIsComparedAsStored`, unchanged).
3. **On the running jar:** with the name matched EXACTLY (variant E, `findById`) Keycloak's asha gets **403**; with case ignored **200** (`.r-wrong.out`, `.r-signin.out`).
**Decision:** the link matches the provider's name to the row with case ignored (`findByUsernameIgnoreCase`). PostgreSQL's comparison is not run
here (UNMEASURED — nothing in this unit says how the derived query behaves on PostgreSQL).

Edit set (`.r-build.out:3`): **5 files; 128 added lines that start with a non-`+` character (`^+[^+]` — blank lines excluded); 144 added lines in all
(`^+` minus the `+++` headers); 0 lines removed.** (The brief left the sizes OWED.)

## The BLOCK (S10.106) — green before anything else, 2026-12-04 by `date`
Filed in `spring-security-complete/_research/ev22-2026-12-04/captures/block-verify-plants.txt` (scripts `harness/block22.sh` → `harness/verify22.sh`,
`harness/plants22.sh`, run from the lane's scratch folder beside the S4 probe's `guard.sh` and a `cp -c` clone of `m2-seed-c10-s4`; Maven logs in
`../logs/maven/`). Order: the case measured (Keycloak + H2) → the mapping built → verify ×3 → plants ×3 → the running jar (the receipts).
- **(1) `mvn -o -B verify` WITH the ITs ×3**, load < 8 before each (printed: 6.49 / 5.56 / 6.51; the script waits while it is ≥ 8): **exit 0 ×3,
  BUILD SUCCESS ×3, web 132 / 0 F 0 E, ITs 15 / 0 F 0 E, client 6 / 0 F 0 E, Downloading 0 ×3**; `ElasticsearchIT` 2 / 0 / 0 in every run (read off each
  log); `OAuth2AccountLinkTest` 3 / 0 / 0 and `OpenApiSpecTest` green in each. 132 = unit 21's 129 + the 3 new test methods. **(1a) did not run** —
  no container IT errored. A first pass of the same three verifies and plants (before the test's two assertions were swapped so that the DASHBOARD
  status is asserted first — the brief's "the dashboard test red") is filed beside it as `pass0` (exit 0 ×3, same counts).
- **(2) plants ×3** (all five variants per round, the control in every round; each red by its own assertion line):
  **M** (the mapping removed: the service returns the provider's user unchanged) → `OAuth2AccountLinkTest.theProvidersAshaOpensTheOwnersDashboard`
  FAIL at `OAuth2AccountLinkTest.java:49` "expected: 200 but was: 403"; **W** (the wrong solution `hasAnyAuthority("OWNER", "OIDC_USER")` on `/dashboard`)
  → `aProviderUserWithNoRowIsNotAnOwner` FAIL at `:56` "expected: 403 but was: 200"; **E** (the name matched exactly, `findById`) → `:49` "expected: 200
  but was: 403"; **N** (`client-name` removed) → `OAuth2ProfileYamlTest` FAIL at `:30` "expected: "Keycloak (local)" but was: null"; every other test of
  the pair green; **control** 3 / 3 green; the summary's `red:` field reads 1 on every plant, 0 on the control.
- **(3) the running jar against Keycloak** (`.r-signin.out`, ×3 runs of record): three fresh sign-ins of Keycloak's `asha` → `/dashboard` **200**
  each (×3 per run, ×9 in all), the page's title "Dashboard · TiffinBox"; `kiran` (no row) → **403**, a customer page 200.
- **(4) the wrong solution on the jar** (`.r-wrong.out`): variant W → `kiran` **200** (every provider account an owner — refused by name in the exercise);
  variant E → `asha` **403** (her name does not arrive as `Asha`).

## The receipts — `./receipts.sh` (runs of record, every body md5-equal)
Captures (each checked by `harness/chk22.py`, 41 checks, each red on its own plant — `.r-plants.out`): `build` · `presets` · `default` · `kc` · `signin`
· `wrong` · `sweep` · `exercise` · `numbers` · `plants`; then S4-a v2 by hand (`harness/scan22.py` over BLUE's `s4a_v2.py`, `cmp`-equal): 23 plants refused,
23 near misses passed, 9 real lines built from the run's own values (code, code_challenge, state, nonce, an admin Bearer token and its JSON field,
a refresh JWT, a password, the client secret) refused, then every unit file, the edit set and every capture by pattern AND by every run value
as a substring: **0 hits** (`.r-scan.txt`).
Runs of record: bash 3.2 `publish` in D · bash 5.3 in D · bash 3.2 in a sealed copy in a path with a space (`C22_REPO` names D); every body equal 3 / 3.
Usage: `C22_M2=<cp -c clone of m2-seed-c10-s4> ./receipts.sh` (`publish` writes `receipts.md5` — the first run of record only).

## Notes for the script writer — every number with its capture line (capture over brief)
- **Google is configuration here, never a call.** The preset off the jar (`.r-presets.out` GOOGLE line): authorization / token / userinfo / key-set
  addresses as text, issuer `https://accounts.google.com`, scopes `[openid, profile, email]` (3), user-name attribute `sub`, **`client_secret_basic`**,
  `requireProofKey=true`. What a viewer writes for Google: `spring.security.oauth2.client.registration.google.client-id` / `client-secret` (the preset
  fills the rest; the secret belongs in a config tree or environment, never a command line — unit 21's rule, TiffinBox's own secret is the config
  tree's file). Say "configured for Google, run against a local provider"; the issuer on screen is `http://127.0.0.1:21612/realms/tiffinbox`.
- **Five presets** (`presets: 5`): GitHub, Facebook and X have `issuer=null` and `jwkSet=null` (no OIDC); Facebook and X use `client_secret_post`;
  Okta without your domain throws "authorizationUri cannot be empty", with it: OIDC scopes and `sub`. A plain registration also gets
  `client_secret_basic` and `requireProofKey=true`.
- **The link text:** `link-text=Keycloak (local)` (`.r-signin.out:4`) — unit 21's page showed the issuer URL.
- **The hook's 403 is unit 21's capture** (`u21-r*` / unit 21's `.r-signin.out`: Keycloak's asha → `/dashboard` 403, authorities OIDC_USER + three
  SCOPE_); in THIS unit the same 403 appears for the exercise's broken service (`.r-exercise.out` "expected 200 but was 403") and for variant E on the
  jar. The authorities list as names is read off the test's planted run (plant M's pass0 line: `["OIDC_USER", "SCOPE_openid", "SCOPE_email",
  "SCOPE_profile"]`, filed in `_research/ev22-2026-12-04/captures/`) — 4 authorities, none OWNER.
- **The link:** `sign-in 1..3 as Keycloak's asha … GET /dashboard (OWNER): STATUS 200` ×3 per run; `kiran … STATUS 403`. TiffinBox ADDS the row's
  authority; the principal's NAME stays the provider's `asha` (the name attribute is `preferred_username`) — do not say TiffinBox renames her `Asha`.
- **The case rule:** say "Keycloak stores the name in lower case" (`users read back … ['asha', 'kiran']` for a user created as `Asha`) and "matched
  exactly, Asha gets 403" (`.r-wrong.out` variant E). Say it is TiffinBox's choice for this provider, not a general OAuth2 rule (S10.101).
- **The wrong solution:** `hasAnyAuthority("OWNER","OIDC_USER")` → kiran 200 on the jar (`.r-wrong.out`) and in the exercise ("expected 403 but was
  200"). Voice: "every account the provider signs in becomes an owner".
- **The default run is unchanged** (S10.2 / S10.100): 29 filters, `/oauth2/authorization/keycloak` → 302 `/login`, 0 provider links, 0 OAuth2 log lines
  (`.r-default.out`) — the new bean exists on the default run but nothing calls it.
- **Not to say:** that Google was signed in to, contacted or tested; "0 outbound" from Keycloak (no seal on the container); anything about
  PostgreSQL's case behaviour; that `OAuth2AccountLinkTest` runs a real provider (it hands the service an ID token; the jar run is the provider's).
- The OpenAPI document: `OpenApiSpecTest` green in all three verify runs — unchanged (no route added).

## UNMEASURED (named, not voiced)
- Chrome (curl played the browser, S10.89) · Keycloak's outbound traffic (no seal) · PostgreSQL's comparison for `findByUsernameIgnoreCase` ·
  a disabled `app_user` row signing in through the provider (the code keeps the provider's authorities only; no test) · two rows differing only by case
  (the derived query's error; no test) · the ldap / redis-session profiles combined with `oauth2` · where Spring's OIDC_USER / SCOPE_ list comes from
  (no read of `OidcUserService`'s mapping filed; the hook says what the capture shows, BLUE #377).

## Files
`receipts.sh` · `receipts.md5` · `.r-*.run` / `.r-*.out` (per capture) · `.r-scan.txt` · `harness/` (`lib22.sh`, `chk22.py`, `mask22.py`, `scan22.py`,
`s4a_v2.py` = BLUE's, `Presets22.java`, `verify22.sh`, `plants22.sh`, `block22.sh`) · `exercise/` (`TiffinBoxOAuth2Users.java` broken, `solution/`,
`refused/TiffinBoxSecurity.java`, `check.sh`, `mvn-tests.sh`, `verdict.py`, `README.md`) · `before/` · `after/`.
