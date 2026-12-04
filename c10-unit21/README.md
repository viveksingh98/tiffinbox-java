# Course 10 · Unit 21 — Authorization Code + PKCE, Step by Step (`21-authorization-code-pkce-step-by-step`)

**ANCHOR CHANGE** (brief ⚑S4-2). `before/` = unit 19's `after/` (a real tree); `after/` = `c10-tiffinbox` byte for byte (a real tree). The change:

| file (in `c10-tiffinbox/tiffinbox-web/`) | what |
|---|---|
| `pom.xml` | `spring-boot-starter-security-oauth2-client` (Boot-managed) |
| `src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java` | an `ObjectProvider<ClientRegistrationRepository>`; `oauth2Login()` only `if (registrations.getIfAvailable() != null)` |
| `src/main/resources/application-oauth2.yaml` | the profile `oauth2`: registration `keycloak` (client id `tiffinbox-web`, scope `openid,profile,email`), provider `issuer-uri` + `user-name-attribute: preferred_username`; the client secret only as the config tree's file `secrets/spring/security/oauth2/client/registration/keycloak/client-secret` (generated per run, never committed) |
| `src/test/java/com/tiffinbox/web/OAuth2LoginTest.java` | inline registration, endpoints on port 9: 302 to the provider with `code_challenge_method=S256`, `code_challenge=`, `nonce=`, `state=`; the login page's link |
| `src/test/java/com/tiffinbox/web/NoOAuth2ClientByDefaultTest.java` | no `ClientRegistrationRepository` on the default run; `/oauth2/authorization/keycloak` → 302 `/login`. Its javadoc says it CANNOT tell the edit from the anchor (the anchor also answers 302 `/login`); it exists to refuse plant B |
| `src/test/java/com/tiffinbox/web/OAuth2ProfileYamlTest.java` | **new at ev21 (S10.107)**: `@ActiveProfiles("oauth2")`, the yaml's keys read FROM the file (registration `keycloak` only, client id, scope, provider `keycloak` only, `user-name-attribute`, issuer); binds Boot's `OAuth2ClientProperties` only — nothing dialled |

Edit set (`.r-build.out:3`): **6 files; 117 added lines that start with a non-`+` character (`^+[^+]` — blank lines excluded); 130 added lines in all
(`^+` minus the `+++` headers); 1 line removed.** (The brief's "5 files, +85 non-blank / 93" was the probe's set before the profile-loaded test and
the javadoc sentence.)

## The BLOCK (S10.106) — green before anything else, 2026-12-04 by `date`
Filed in `spring-security-complete/_research/ev21-2026-12-04/captures/block-verify-plants.txt` (scripts `harness/verify21.sh`, `harness/plants21.sh`,
run from the lane's scratch folder beside the S4 probe's `guard.sh` and a `cp -c` clone of `m2-seed-c10-s4`; Maven logs in `../logs/maven/`).
- **(1) `mvn -o -B verify` WITH the ITs ×3**, `uptime` before each (load 3.67 / 4.72 / 3.41): **exit 0 ×3, BUILD SUCCESS ×3, web 129 / 0 F 0 E,
  ITs 15 / 0 F 0 E, client 6 / 0 F 0 E, Downloading 0 ×3**; `ElasticsearchIT` 2 / 0 / 0 in every run (read off each log). 129 = the anchor's 126 + 3
  new tests; ITs 15 and client 6 as at the anchor (ev19). **(1a) did not run** — `ElasticsearchIT` never errored.
  A first attempt (18:29) is filed too: (3)'s test then built the registrations with the issuer cleared and Boot's mapper refused
  `authorizationGrantType cannot be null` (1 error) — the test was rewritten (below) before the three runs.
- **(2) plants ×3** (all four variants per round, the control in every round): **A** (`oauth2Login()` removed) → `OAuth2LoginTest` FAIL at
  `OAuth2LoginTest.java:33` "Expecting actual: "http://127.0.0.1:<port>/login" to start with: "http://127.0.0.1:9/auth?"" — the other two green;
  **B** (`oauth2Login()` unconditional) → `NoOAuth2ClientByDefaultTest` ERROR (the context fails at `TiffinBoxSecurity.java:78`), deepest cause
  `NoSuchBeanDefinitionException: No qualifying bean of type '…ClientRegistrationRepository' available` — the other two green; **control** 3 / 3 green.
  The summary's `red:` field reads **1** on every plant (the probe's regex `[A-Za-z]+(Test|IT)` could not match a class name with a digit — `OAuth2…` —
  so it read 0 on a red plant, BLUE #390; this lane's is `[A-Za-z0-9]+`).
- **(3) the profile-loaded test + plant C ×3**: **C** (`registration:` → `registrations:` in `application-oauth2.yaml`) → `OAuth2ProfileYamlTest` FAIL at
  `OAuth2ProfileYamlTest.java:27` "Expecting actual: {} to contain only following keys: ["keycloak"]" while `OAuth2LoginTest` and
  `NoOAuth2ClientByDefaultTest` stay green (they copy the keys inline — S10.107's point).
  **Deviation from the brief, argued:** the brief asked for "only the endpoints overridden to port 9". That cannot keep a Boot context from dialling:
  Boot 4.1.3's `OAuth2ClientPropertiesMapper.getBuilderFromIssuerIfPossible` calls `ClientRegistrations.fromIssuerLocation` whenever `issuer-uri` is
  non-null (an `ifnull` and nothing else — read with `javap -c` off the seed's `spring-boot-security-oauth2-client-4.1.3.jar`), and a property cannot
  make it null; without the issuer the mapper needs a grant type the yaml does not carry (the first attempt). So the test binds the profile's
  `OAuth2ClientProperties` and builds no registration: every asserted value comes from the file, nothing is dialled, and plant C turns it red.

## The receipts — `./receipts.sh` (three runs of record, every body md5-equal 3 / 3)
`C21_M2=<a cp -c clone of m2-seed-c10-s4> ./receipts.sh [publish]`. Captures (`.r-NAME.out` masked body, `.r-NAME.run` with the S10.65 header):

| capture | md5 (3 / 3) | what it shows |
|---|---|---|
| build | `ece4aca83f3a5174f6b0f30d71cea57a` | after/ built offline (0 downloads); the edit set counted; after/ = c10-tiffinbox; 0 ProbeS4 / DRAFT |
| default | `25ee020804693bede50d7d699a4efebf` | S10.2 / S10.100 on after/'s jar, no profile |
| kc | `75f61ade0c5853e70cdb975c021bcde4` | Keycloak 26.8.2 by digest, its realm by one POST, events on |
| signin | `2052eb3b13a44402a3d86384091cea46` | the profile's sign-in by curl; back channel from both sides; replay; tampered state |
| browser | `c0700c8b4d9dc5989ea091127344df09` | the same sign-in in **sealed headless Chrome** — its DevTools network events (the network tab) |
| walk | `8c41aef01967b2dc2c4d8354f3983ca3` | U20's filed walk (`flow21.sh` = `c10-unit20/harness/flow20.sh`, port 21602) on this run's Keycloak |
| sweep | `78c7a623c86ff3ecded766d95eb27df7` | the container removed (rm -fv), images and volumes equal, 0 JVMs, 0 listeners 21600-21699 |
| exercise | `20bd5ff5028121698448d24e67757dc0` | the behavioural check, three variants, bash AND `zsh -f` |
| numbers | `d8de56b35ceeed0eb236ac68a5b90fa1` | every number below, read off the captures by `chk21.py numbers` |
| plants | `131330e25399652b201ce4b9bbdf2de6` | `chk21.py`'s 61 checks, each red on its own plant, each control green |

Runs of record: (1) bash 3.2 `publish` in D; (2) bash 5.3.9 in D; (3) bash 3.2 in a sealed copy in a path with a space, its own seed clone. Each
log through `check_unit10.py --runlog` → PASS. Logs: `spring-security-complete/_research/ev21-2026-12-04/logs/r1..r3/` (MD5SUMS).
S4-a v2 (S10.104) by hand in every run: BLUE's 23 plants refused 23, 23 near misses flagged 0; 9 real lines built from the run's own values (code,
verifier, state, nonce, Bearer, `id_token` field, refresh JWT, password, the client secret as YAML) refused 9; 51 files (the unit's files, the edit
set's 6 files in after/, every capture) by the nine patterns and by every run value (60) as a substring: **0 hits**. One placeholder passed by name
and counted: the anchor's test property `tiffinbox.shutdown-token=not-the-real-token` (a kebab-case word run; 4 lines in the edit set). The anchor's
other files are not re-scanned (committed before Section 4; a whole-tree trial met only that placeholder and `README.md:1738`'s prose "password=…").

## Notes for the script writer — every number with its capture line (capture over brief)
- **Default run unchanged** (S10.100): 29 filters, none named OAuth2 (`.r-default.out:3`); `/oauth2/authorization/keycloak` → 302 `/login`
  (`:4`); the login page lists 0 provider links (`:5`); 0 log lines name OAuth2 / ClientRegistration (`:6`).
- **The profile adds two filters**: 31 (`.r-signin.out:3`) — `OAuth2AuthorizationRequestRedirectFilter` right after `LogoutFilter`,
  `OAuth2LoginAuthenticationFilter` right after `GenerateOneTimeTokenFilter`.
- **The link's text is the issuer URL** (`.r-signin.out:4`, `.r-browser.out:4`) — U22 sets `client-name`.
- **The redirect Spring builds** (`.r-signin.out:7`, in Chrome's network tab `.r-browser.out:7`): `response_type=code client_id=tiffinbox-web
  scope=openid profile email state=<44> redirect_uri=…/login/oauth2/code/keycloak nonce=<43> code_challenge=<43> code_challenge_method=S256` — PKCE on
  a client that HAS a secret (Keycloak's client read back as confidential, `client-secret`, no PKCE attribute set: `.r-kc.out:9`).
- **The front channel in the browser** (`.r-browser.out:5-13`): link → 302 → Keycloak's page (password field) → POST with form fields `username,
  password, credentialId` → 302 to TiffinBox's callback with **4** names `state=<44> session_state=<24> iss=… code=<98>` → 302 to `/`, which answers
  **404** (TiffinBox has no home page; in curl's run, which first asked for `/dashboard`, the callback went to `/dashboard?continue` → 403 —
  `.r-signin.out:10,12`). Chrome's store after it: `JSESSIONID` + Keycloak's 4 cookies on `/realms/tiffinbox/` (`:14`); 0 requests to any other
  host (`:16`). Say "the browser's network tab" only for these lines; every other line is curl's (S10.89).
- **A new session id at the callback**: JSESSIONID md5 before ≠ after (`.r-signin.out:10`, "changed: yes").
- **Signed in, but not an owner**: `/customers/new` 200 (`:11`; anonymous 302 `/login` `:5`); `/dashboard` 403 (`:12`).
- **The back channel is TiffinBox's own — from both sides** ×3 runs: TiffinBox's client log (DEBUG) names the discovery GET 1 and the userinfo GET 1
  but **0 token POSTs** and 0 key-set GETs (`.r-signin.out:14-17`); Keycloak's OWN event list: `LOGIN` then `CODE_TO_TOKEN` by `tiffinbox-web`, twice
  (`:29`), 6 after Chrome's sign-in, still 0 token POSTs in TiffinBox's log, userinfo 3 (`.r-browser.out:18-19`). Which HTTP client sends the token
  POST stays UNMEASURED (it is not in that log).
- **A replayed callback** → 302 `/login?error`, in a fresh client and in the signed-in one (`.r-signin.out:19,21`); **the page's text, read:**
  "Invalid credentials" in 3 alert elements (`:20,22`) — S10.98: say the page's words for the replay and the tampered state only. The reason, off the
  TRACE line: `[authorization_request_not_found]` ×3 (two replays + the tampered state, `:28`). No error event at Keycloak (`:29`) — refused before
  any provider call.
- **A tampered `state`** → `/login?error`, page "Invalid credentials" (`:24-25`); the SAME code with the genuine state → 302 `/`, then 200 (`:26-27`):
  the code was never spent.
- **The verifier's check is Keycloak's** (S10.99's provider end, `.r-walk.out`, curl's `pkce-cli`): no verifier 400 `invalid_grant` "PKCE code
  verifier not specified" (`:31`), then the genuine request on that code "Code not valid" (`:32`); wrong verifier "PKCE verification failed: Code
  mismatch" (`:36`). Each on its own code, ages printed (S10.97).
- **HOOK, ×3 runs with its control in each** (`.r-walk.out:26-27,66-67`): A-genuine 200, A-replay 400 "Code not valid", A's token at userinfo **401
  `invalid_token` "user_session_not_found"**, E's (its code used once) **200**. Measured on Keycloak 26.8.2 with curl's `pkce-cli`, NOT on TiffinBox's
  client — voice it as Keycloak's (S10.101 / S10.108). (U20's ×3 is a separate set of runs; do not add them.)
- **The verifier's length on TiffinBox's own client: UNMEASURED** (AMENDMENT A-1) — Spring sends it on the back channel, which no capture here reads.
  Say "its hash is the challenge" only from the walk's S256 line if voiced, never a TiffinBox length.
- Exercise (`.r-exercise.out`): broken FAIL (`OAuth2LoginTest:FAIL`), solution PASS, **refused by name — `oauth2Login()` unconditional** FAIL
  (`NoOAuth2ClientByDefaultTest:ERROR NoSuchBeanDefinitionException`), the same three under `zsh -f` (lines 2-7).

## UNMEASURED (named, not voiced)
- The `code_verifier`'s length on TiffinBox's client (A-1); which HTTP client sends Spring's token POST.
- The provider DOWN at start in this unit's runs (the probe's ×2, `u21-r1/-r2` S7 — not re-taken here; say it as the probe's or leave it).
- Chrome beyond the front channel lines above (no Chrome replay / tampered state).
- The `ldap` / `redis-session` profiles combined with `oauth2`.

## Files
`receipts.sh` · `harness/lib21.sh` (Keycloak by digest, TiffinBox's jar under `env -i`, shapes) · `harness/flow21.sh` (U20's walk, port 21602) ·
`harness/cdp21.mjs` (sealed Chrome over DevTools, node's own WebSocket) · `harness/chk21.py` (61 checks + plants + numbers) · `harness/mask21.py` ·
`harness/scan21.py` + `harness/s4a_v2.py` (BLUE's, `cmp`-equal) · `harness/loc.py` · `harness/verify21.sh`, `harness/plants21.sh` (the BLOCK's) ·
`exercise/` · `receipts.md5`. Ports: 21600 TiffinBox · 21602 Keycloak (`c10s4-u21-kc`) · 21607 Chrome's DevTools · 21609 / 21698 / 21699 never bound.
