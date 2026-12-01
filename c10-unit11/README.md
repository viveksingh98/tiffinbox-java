# c10-unit11 — *A Custom AuthenticationProvider*

Course 10, Section 2's third anchor change: TiffinBox's one-time code. **Whose half is whose:** the token store, the generation endpoint
(`POST /ott/generate`), the submit page (`GET /login/ott`) and the filter are **Spring Security's** `oneTimeTokenLogin()`; the
**outbox** and the **provider** are **TiffinBox's** (`TiffinBoxCodes`) — TiffinBox's own provider and outbox on Spring Security's
one-time-token plumbing. `before/` is a frozen copy of `../c10-unit09/after` (unit 09's tree, 143 files `bda1b123…`); `after/` is
`../c10-tiffinbox` after this unit (145 files `076f1840…`). Every number below is printed by `./receipts.sh` into a `.r-*.out` capture
(git-ignored, re-made by every run; `receipts.md5` pins their md5s); the capture's name is given in brackets. **No one-time code
appears anywhere** — a code is shown only by its SHAPE (36 characters, UUID shape); nor does a cookie, session id, CSRF value,
password or key.

## The anchor change [`tests`]

BLUE C10-S2's three-file edit set (`spring-security-complete/_research/s2-blue-2026-12-01/trees/u11b-vs-u09b.diff`), re-applied on
the anchor at `c846d4f` — its added and removed lines identical to BLUE's (`TiffinBoxSecurity`'s two hunks re-placed by hand: their
context lines had been relabelled by unit 09) — and re-measured 3/3 before anything else: `mvn -o clean verify` → web 108 / 0, ITs
14 / 0, client 6 / 0, three times, 0 downloads (filed `spring-security-complete/_research/ev11-2026-12-01/remeasure-blue-set/`). Then
edits that change no behaviour: the probe's `PROBE (C10 S2, U11 candidate)` labels read `Course 10, unit 11`, the test's javadoc no
longer says "outbox file", and `TiffinBoxSecurity`'s javadoc gains a paragraph naming whose half is whose. **2 new, 2 changed:
+191 / −2; without the README card 3 files +177 / −2** (BLUE's +174 / −2; the difference is the javadoc paragraph).

| file | | lines |
|---|---|---|
| `tiffinbox-web/.../TiffinBoxCodes.java` | new | +74 — Spring's `InMemoryOneTimeTokenService` as the token store; `TiffinBoxOutbox` (a `ConcurrentHashMap` in memory: `put`, `take` — which removes —, `size`); the generation handler `toOutbox` (loads the name through TiffinBox's user store and files the code under the name the store returns; an unknown name: nothing delivered, the same redirect to `/login/ott`); `TiffinBoxCodeProvider` (`supports(OneTimeTokenAuthenticationToken)`; `authenticate`: consume the code once, load the user, `AccountStatusUserDetailsChecker.check`, `OneTimeTokenAuthentication` with the user's authorities + `FACTOR_OTT`) |
| `tiffinbox-web/.../TiffinBoxSecurity.java` | changed | +9 / −2 — the chain takes the token service and the handler, permits `/login/ott` and `/ott/generate`, and gains `.oneTimeTokenLogin(o -> o.tokenService(codes).tokenGenerationSuccessHandler(toOutbox).authenticationProvider(new TiffinBoxCodes.TiffinBoxCodeProvider(codes, users)))` — the provider **through the DSL** (S10.39) |
| `tiffinbox-web/src/test/.../OneTimeCodeTest.java` | new | +94 — 3 tests: Ravi's code signs him in once (the same code again → `/login?error`); a disabled user's (Gita's, `enabled` FALSE) code → `/login?error`; four names from the request (`../blue-traversal-plant`, `../../…`, `test-outbox/../../…`, `NoSuchUser`) → 302 with Ravi's `Location`, the outbox size unchanged, no file written |
| `README.md` | changed | +14 — unit 11's card |

**The disabled user is Gita** — the name the anchor's test uses (the brief's hook says "Dina"; one name everywhere: Gita). No
migration is added (Flyway's last V stays **8**; no migration names Gita); every run adds her through the app's own store.
**Nothing secret is committed**: ev08's hashgrep over `after/` (145 files) → 0 lines (control: `c10-unit07` → 1, its demo hash); the
only UUID-shaped string in `after/`'s sources is the all-zero id (Course 9's billing-run example) — no code.

**Tests** (`mvn -o clean package`, failures recorded per tree):

| tree | web | client | red | what it shows |
|---|---|---|---|---|
| before (unit 09) | 105 / 0 | 6 / 0 | — | (no such class) |
| **after** | **108 / 0** | **6 / 0** | — | `OneTimeCodeTest` 3 ok |
| P1 — `status.check(user)` removed (the exercise's broken state) | 108 | 6 / 0 | **1**, `aDisabledUsersCodeIsRefused` (`…/` where `/login?error` was expected) | the status check is what refuses Gita |
| P2 — the provider registered as a `@Bean` (the exercise's refused state) | 108 | 6 / 0 | **35** (8 classes; `OneTimeCodeTest` 3 ok — Gita still refused) | the WARN line "…UserDetailsService beans will not be used…" 6 times in the build log (after/: 0): password and Basic sign-in lose their provider — **35 on this tree, not the probe's 34** |
| P3 — the probe's outbox FILE handler (a file named from the request) | 108 | 6 / 0 | **1**, `aNameFromTheRequestNeverBecomesAFileOrADelivery` | files written OUTSIDE its outbox: `tiffinbox-web/blue-traversal-plant`, `tiffinbox-web/target/blue-traversal-plant`, mode 644 (RED #84) — deleted unread |
| P4 — `.authenticationProvider(...)` removed (Spring Security 7.1.3's own provider) | 108 | 6 / 0 | **1**, `aDisabledUsersCodeIsRefused` | the pin's default signs Gita in (the `spring` beat's tree) |

`verify` on `after/`: **108 · 14 ITs · 6**, 0 failures, the five ITs on 127.0.0.1:21890-21894, Testcontainers left 0, volumes 315 →
315, images 9 → 9. R.605's grep over 42 test sources: 0 lines disable or ignore CSRF. S10.39's grep: 0 `@Bean` methods return an
`AuthenticationProvider` in `after/`'s 72 `src/main` sources (P2: 1; its self-test catches 2 planted, passes 2 near misses). The
committed OpenAPI document is byte-equal and its drift guard green on all six trees. BOOT-INF/lib **172 → 172** (0 lines different);
the shipped jar holds no `Receipt*` / `U11Ctx` / `c10u11` class. 0 downloads in every build.

## The receipt-only route — ev11's first step [`route`]

A receipt must read a code to submit it; TiffinBox has no such route and must never get one. `harness/src/com/tiffinbox/web/
ReceiptOutbox.java` (the course's harness — never `src/main`, never in the jar; in TiffinBox's package because the outbox is
package-private) maps `GET /receipt/outbox/{name}` (takes the code — removing it) and `GET /receipt/outbox-size`, only under the
profile `receipt`, **OWNER only** (the line marked `RULE`). Three proofs, 127.0.0.1:21500:
- **(a) absent from the default run** — the jar alone: anonymous → **401**, Asha (the OWNER) → **404**; `/actuator/mappings` rows naming
  `/receipt`: **0** (control: `/revenue`'s row read, 1). The harness on the class path but the profile not active: **404**, 0 rows.
  Under the profile: 2 rows.
- **(b) Ravi gets 403** — Ravi asks for his code (`POST /ott/generate` → 302 `/login/ott`, the outbox holds 1); Ravi (a CUSTOMER, Basic)
  `GET /receipt/outbox/Ravi` → **403** (15 bytes: "the OWNER only"), the code stays (outbox 1); anonymous → 401. **The plant**: the same route with its
  `RULE` line removed (`harness-plant/`) → Ravi → **200** and a 36-character UUID-shaped body — red: without the rule a customer reads a code.
- **(c) never printed** — Asha → **200**, the body written by curl straight into a 600 file (mode 600); the capture prints **"36
  characters, UUID shape: True"**; the code travels on by that file (`--data-urlencode token@<file>`), never on a command line:
  `POST /login/ott` → 302 `/`, whoami `Ravi`, `[CUSTOMER,FACTOR_OTT]`, `OneTimeTokenAuthentication`. The gate masks any UUID as
  `<code>` and refuses a run's code anywhere.

## The beats [`flow`] — after/ on an H2 FILE database, 127.0.0.1:21500, the harness on the class path, the profile `receipt`

- **store** — start 1 (Flyway makes `app_user`; the runner stores Asha's and Ravi's first hashes), SIGTERM (exit 143); H2's own shell
  `INSERT INTO app_user (username, enabled, authority) VALUES ('Gita', FALSE, 'CUSTOMER')` (update count 1; no password); start 2 (start
  1's password files handed over, 600; Gita's file new → her first hash stored at start). Gita with her password over Basic → **401**,
  `AuthenticationFailureDisabledEvent(…, DisabledException, Gita)` — password sign-in already refuses her.
- **contract** — `javap -p`: `TiffinBoxCodes$TiffinBoxCodeProvider implements AuthenticationProvider` — `authenticate(Authentication)`,
  `supports(Class<?>)`; `supports` asks `OneTimeTokenAuthenticationToken.class.isAssignableFrom`; `authenticate` calls `consume` 1,
  `loadUserByUsername` 1, `AccountStatusUserDetailsChecker.check` 1.
- **outbox** — `username=Ravi` → 302 `/login/ott`, the outbox 0 → 1 (taken back out: a code of the shape above). `../blue-traversal-plant`,
  `../../blue-traversal-plant`, `test-outbox/../../blue-traversal-plant`, `NoSuchUser` → each **302 with Ravi's `Location`** (no
  enumeration), the outbox **0**; files under the run folder and under `c10-unit11/` (the receipt's own `secrets/` and `.harness/tmp`
  left out) **equal before and after — 0 files written**, no `blue-traversal-plant*` anywhere; control: one file written under the run
  folder IS counted (+1).
- **signin** — Ravi's code (read by Asha through the route into a 600 file) in a fresh session: `GET /login/ott` 200 (one form,
  `POST /login/ott`, fields `token:text, _csrf:hidden`); `POST /login/ott` → **302 `/`**, a new session; whoami **`Ravi`,
  `[CUSTOMER,FACTOR_OTT]`, `OneTimeTokenAuthentication`**, fully authenticated; events `AuthenticationSuccessEvent ·
  SessionFixationProtectionEvent · InteractiveAuthenticationSuccessEvent` (`OneTimeTokenAuthentication`, Ravi). (The receipt's own
  Basic reads as Asha are left out of the event lists.)
- **once** — the same code again, a fresh session → **302 `/login?error`**, not signed in (401); the one event seen:
  `AuthenticationFailureProviderNotFoundEvent(OneTimeTokenAuthenticationToken, ProviderNotFoundException, )`.
- **status** (TiffinBox's provider) — `username=Gita` → 302 `/login/ott`, the outbox holds 1 (she is in the store: her code is
  delivered); her code → **302 `/login?error`**, not signed in; `AuthenticationFailureDisabledEvent(OneTimeTokenAuthenticationToken,
  DisabledException, )`. After the starts the rows read Asha / Ravi / Gita with a hash each: she is refused by status, not by password.
- **spring** — the failure receipt, **the pin's own provider**: tree P4 (after/ with `.authenticationProvider(...)` removed from
  `oneTimeTokenLogin` — **Spring Security 7.1.3's default**), the same database, the same Gita: Basic still **401**
  (`DisabledException`), but her code → **302 `/`**, whoami **`Gita`, `[CUSTOMER,FACTOR_OTT]`, `OneTimeTokenAuthentication`** — the
  disabled user signed in. Fair to the framework: `javap -p` of 7.1.3's `OneTimeTokenAuthenticationProvider` — fields `AUTHORITY`,
  `oneTimeTokenService`, `userDetailsService`; methods named `setUserDetailsChecker` **0**, references to `UserDetailsChecker` **0** — it
  has no status check and no setting for one. The filed doc read (`_research/docs-2026-11-29/ss71-servlet-authentication-onetimetoken.html`,
  md5 `5b0787c6…`, the 7.1.3 page) mentions account status **0** times and points to 7.2.0 as the latest stable. The 7.2.0 line's opt-in
  (`setUserDetailsChecker`, gh-17655) is cited only from the setup's filed read (`_briefs/RED-C10-SETUP-INDEPENDENT-2026-11-23.md` row 9,
  quoting 7.2.0's page) — not re-read here and not measured on the pin.
- **bean** — [`tests`] P2: the WARN line, **35 red**.

## Baselines against before/, signed in as Asha [`surfaces`]

The seven `466c20ed…` before = after (0 moved); the old surface `5f6f4a60…` (13 requests) 0 moved; the two pages (`/customers/new`
`92d92b94…`, `/dashboard` `1073b51d…`) 0 moved; Course 9's API surface `b68ff1b3…` before (21506) = start A (21500) = start B (21502), 0
moved. **The sign-in page moved by exactly 22 added lines, 0 removed** (anonymous `GET /login`, 1183 → 1751 bytes, CSRF fields masked):
Spring Security's default page draws a second form once `oneTimeTokenLogin` is configured — "Request a One-Time Token",
`POST /ott/generate`, fields `username:text, _csrf:hidden`, a "Send Token" button; the password form is unchanged.

## The exercise [`exercise`] — see `exercise/README.md`

"Your provider signs in a disabled user. Refuse her, and keep password sign-in working." (14 words, by `wc -w`). Broken (P1's
`TiffinBoxCodes.java`): Asha's password sign-in → `/`, Gita's code → `/` → FAIL; the solution (unit 11's files): Asha → `/`, Gita →
`/login?error` → PASS; **refused by name**: the provider registered as a `@Bean` (P2's two files) — Asha's form sign-in →
`/login?error` (and the OWNER's Basic read of the code → 401) → FAIL "password sign-in no longer works"; on the tree its tests show
Gita refused and 35 red. Under bash and `zsh -f`, the same.

## Gates [`plants`]

`harness/gate11.py` wraps the secrets gate v4 (`_builders/secrets10v4.py` `611b9e48…` + `c10-demo-values.txt` `d4484540…`, both
pinned; unit 11 has no demo value): masks (any UUID but the all-zero one → `<code>`, a session cookie → `<session>`, v4's masks,
every value under the run's `secrets/` — codes, keys, passwords, jars → `<secret>`) and scans every capture; its 8 plants (a code in
context, a code as the `token` field, the run's own code without context, a remember-me cookie, a session cookie, a hidden `_csrf`
field, the run's key, an environment value) are refused, the near miss passes, the mask control holds. `harness/chk11.py` checks each
capture fact by fact; every check has a plant that it refuses.

## Run it

    ./receipts.sh            # every capture, checked, compared with receipts.md5
    ./receipts.sh exercise   # the exercise alone

Ports 21500-21509 only (21500 after/ and P4, 21502 after/ again, 21506 before/, 21508 the exercise, 21509 never bound); the ITs on
21890-21894 during `verify`. Maven offline against `.m2-demo` (a `cp -c` clone of `m2-seed-c10-s2`, git-ignored). Needs Docker
(OrbStack) for `verify` only.
