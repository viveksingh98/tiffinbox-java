# c10-unit12 — *Multi-Factor Authentication*

Course 10, Section 2's fourth anchor change: TiffinBox's TOTP as a **step-up** — the sign-in stays one factor (the password); two
owner surfaces, the Actuator and `POST /shutdown`, ask for a second one. **Whose half is whose:** Spring Security 7.1.3 records the
password as a factor (`FACTOR_PASSWORD` on every password sign-in), can demand another factor (`AllRequiredFactorsAuthorizationManager`)
and can send a request missing one to a page (`defaultDeniedHandlerForMissingAuthority`) — **but ships no TOTP**. The code check
(RFC 6238 over RFC 4226, by hand on `javax.crypto.Mac`), the **provider**, the **processing filter** (`POST /login/totp`) and the
**page** (`GET /login/totp`) are **TiffinBox's** (`TiffinBoxTotp`), and so is the learner's half: `scripts/TotpCode.java` enrols Asha
and is her authenticator in the terminal. `before/` is a frozen copy of `../c10-unit11/after` (unit 11's tree, 145 files `076f1840…`);
`after/` is `../c10-tiffinbox` after this unit (148 files `47866d91…`). Every number below is printed by `./receipts.sh` into a
`.r-*.out` capture (git-ignored, re-made by every run; `receipts.md5` pins their md5s; the evidence run filed copies under
`spring-security-complete/_research/ev12-2026-12-02/logs/`); the capture's name is given in brackets. **No TOTP code, secret or
otpauth URI appears anywhere** — a code is `<6 digits>`, a secret `<totp-secret>` with its length, a URI `otpauth://<totp-uri>`; nor
does a cookie, session id, CSRF value, password or key.

## The anchor change [`tests`]

BLUE S2B's six-file edit set (`spring-security-complete/_research/s2b-blue-2026-12-02/trees/u12-vs-anchor-blue.diff`, md5
`4f9a7f6e…`) applied clean on the anchor at `05d482d` (no hunk placed by hand) and re-measured before anything else: `mvn -o clean test`
→ web **117** / client **6**, three times, the anchor's control 108 / 6, and the twelve plants each red for its own reason, 0 downloads
(filed `spring-security-complete/_research/ev12-2026-12-02/remeasure-blue-set/`). Nothing was edited after it. **3 new, 3 changed:
+561 (52 blank) / −4** — BLUE's count, re-counted here by `harness/tree12.py diffstat`.

| file | | lines |
|---|---|---|
| `tiffinbox-web/.../TiffinBoxTotp.java` | new | +188 — `code` (HMAC-SHA1 over the step, dynamic truncation, six digits), `base32`; `TotpProvider` (the code for this step or `STEPS_BACK` = 1 step back, each step once per user, `MAX_WRONG_CODES` = 5 wrong codes in a row lock that user's code step — both memories decided in ONE `ConcurrentHashMap.compute` per user, per JVM; adds `FACTOR_TOTP` to what the password earned); `TotpFilter` (`POST /login/totp`, only for someone signed in; session strategy `ChangeSessionIdAuthenticationStrategy` + `CsrfAuthenticationStrategy`; a wrong code → `/login/totp?error`, the limit → the session ends, `/login?locked`); `TotpPageFilter` (the page: `code` + `_csrf`, a filter so Course 9's served OpenAPI document stays the committed one) |
| `tiffinbox-web/.../TiffinBoxSecurity.java` | changed | +27 / −3 — `POST /shutdown` and `/actuator/**` (health stays open) on `ownerWithTwoFactors()` (OWNER first, then the password factor AND `FACTOR_TOTP`); the entry point for a missing `FACTOR_TOTP` → `/login/totp`; the two filters |
| `tiffinbox-web/src/test/.../MfaTest.java` | new | +235 — 9 tests (below) |
| `tiffinbox-web/src/test/.../TestUsers.java` | changed | +20 / −1 — a TOTP secret for Asha and for Ravi per test JVM (Ravi's lock is measured on Ravi) |
| `scripts/TotpCode.java` | new | +70 — `--new <file>` enrols (20 random bytes as base32, mode 600, no trailing newline, the secret never printed; a second `--new` refuses); `<file>` prints the current code. A single-file program the JDK runs alone |
| `README.md` | changed | +21 — unit 12's card: enrol before you start, the authenticator, what the scope and the limit cost |

No dependency (the POMs are byte-equal; BOOT-INF/lib **172 → 172**, 0 BouncyCastle jars), no migration (Flyway's last V stays **8**).
**Nothing secret is committed**: hashgrep over `after/` (148 files) → 0; `totpgrep` (a base32 secret of 32 characters or an otpauth
URI with a value; its self-test catches both and passes the RFC 4648 alphabet constant) → 0; `TotpCode.java` names no otpauth URI and
prints no secret. The config tree's `secrets/tiffinbox/totp/asha` is git-ignored (`c10-tiffinbox/.gitignore`: `secrets/`).

**Tests** (`mvn -o clean package`, failures recorded per tree; each plant is ONE change against `after/`, the same replacements as
BLUE's `mkplants.py`, built by `harness/tree12.py make`):

| tree | web | red | which tests — and why |
|---|---|---|---|
| before (unit 11) | 108 / 0 (client 6 / 0) | — | (no `MfaTest`) |
| **after** | **117 / 0** (client 6 / 0) | — | `MfaTest` 9 ok |
| fA — the Actuator on `hasAuthority("OWNER")` (the exercise's broken state) | 117 | **5**, all `MfaTest` | the password alone opens the Actuator (200) |
| fB — no `defaultDeniedHandlerForMissingAuthority` | 117 | **4**, all `MfaTest` | **403**, no page — the failure receipt: a factor Spring Security does not ship gets no page unless you give it one |
| fC — the password factor dropped at the code step | 117 | **1**, `theCodeFinishesTheSignInOnce` | after the code the session lacks `FACTOR_PASSWORD` |
| fD — no once rule | 117 | **2**, `theCodeFinishesTheSignInOnce`, `oneCodeIsAcceptedOnceEvenWhenSentTwiceAtOnce` | the replay accepted; more than one of eight pass |
| fG — the GLOBAL `@EnableMultiFactorAuthentication(PASSWORD, FACTOR_TOTP)` | 117 | **40** (34 failures + 6 errors) in **9** classes, `MfaTest` 5 of them | every signed-in request wants both factors — why the scope is named per route group (S10.50) |
| fV — a non-RFC truncation (`% 100_000`) | 117 | **1**, `theCodeCheckIsTheRfcs` | only the RFC test sees it |
| pS — no `ChangeSessionIdAuthenticationStrategy` | 117 | **1**, `theCodeFinishesTheSignInOnce` | the session id kept at the step |
| fR — no `CsrfAuthenticationStrategy` | 117 | **1**, `theCodeFinishesTheSignInOnce` | the token issued before the step still accepted |
| fT — no limit (`MAX_WRONG_CODES` = `Integer.MAX_VALUE`) | 117 | **1**, `fiveWrongCodesLockTheCodeStepForThatUser` | the fifth wrong code → `?error`, not `/login?locked` (the test's loop uses the literal 5) |
| fW — a 10-step window | 117 | **1**, `aCodeTwoStepsOldIsRefused` | a code two steps old accepted |
| fX — get / put instead of one `compute` | 117 | **1**, `oneCodeIsAcceptedOnceEvenWhenSentTwiceAtOnce` | the race: more than one of eight pass in some round |
| fH — `POST /shutdown` on OWNER alone | 117 | **1**, `thePasswordAloneIsSentToTheCodePage` | the token check answers (403) instead of the code page |
| fGx — fA + the global annotation (the exercise's global answer) | 117 | **41** | (the exercise check refuses it by `/revenue`) |

The twelve counts are the brief's, re-measured: equal on every plant (fA 5 · fB 4 · fC 1 · fD 2 · fG 40 · fV 1 · pS 1 · fR 1 · fT 1 ·
fW 1 · fX 1 · fH 1). The failing tests' first message lines are in the capture (`firstfail`, ports and session ids masked).
`verify` on `after/`: **117 · 14 ITs · 6**, 0 failures, the five ITs on 127.0.0.1:21890-21894, Testcontainers left 0, volumes 315 →
315, images 10 → 10 — S10.48's run, owed since the probe. R.605's grep over 43 test sources: 0 lines disable or ignore CSRF. The
committed OpenAPI document is byte-equal and its drift guard green on all fifteen trees (the page is a filter, not a `@Controller`).
The shipped jar holds no `Receipt*` / `U12Ctx` / `c10u12` class; 0 downloads in every build.

**`MfaTest`, the nine:** `thePasswordAloneIsSentToTheCodePage` (password → `/revenue` 200, the Actuator and `POST /shutdown` → 302 the
code page, asserted with `factor.type=totp&factor.reason=missing`) · `theCodeFinishesTheSignInOnce` (the code → the saved request, the
session id changed, the old CSRF token 403, the replay refused, the code without `_csrf` 403) · `aWrongCodeIsRefused` ·
`fiveWrongCodesLockTheCodeStepForThatUser` (Ravi: four `?error`, the fifth `/login?locked`, a new session's right code locked) ·
`aCodeTwoStepsOldIsRefused` (a fixed clock: one step back accepted, two refused) · `oneCodeIsAcceptedOnceEvenWhenSentTwiceAtOnce`
(8 threads × **200** rounds on a fixed clock, exactly one passes each round) · `basicAndRaviStayOutOfTheActuator` ·
`theCodeAndTheCookieKeepTheirPagesButNotTheActuator` · `theCodeCheckIsTheRfcs` (RFC 4226's **10** HOTP values, RFC 6238's **6** SHA1
times, RFC 4648's `foobar`). The limit's arithmetic, from `TiffinBoxTotp.java`'s own constants by `harness/tree12.py derive`:
1,000,000 codes, `STEPS_BACK` + 1 = 2 valid per guess → **500,000** guesses expected without a limit; with it, at most 5 wrong guesses.

## The beats [`flow`] — 127.0.0.1:21510, one JVM, Asha enrolled at its start

Asha's TOTP secret is made at the JVM's start by the anchor's own program, every code by the anchor's own authenticator — the
receipt uses only shipped programs (S10.57). The code goes from `TotpCode.java` into a 600 file and from there to curl
(`--data-urlencode code@file`): never on a command line, never in a process list, never printed.
- **enrol** — `java scripts/TotpCode.java --new secrets/tiffinbox/totp/asha` → "enrolled: … (base32, 32 characters, mode 600) - the
  secret is never printed"; the file: mode **600**, **32** bytes, no trailing newline, all of A-Z2-7; a second `--new` → **exit 1**.
- **factor** — the password's form sign-in → 302 `/`; `/probe/whoami` (the harness's route): `[FACTOR_PASSWORD,OWNER]`,
  `UsernamePasswordAuthenticationToken` — Spring Security records the factor (U04's authority list gains it; the instant never printed).
- **scope** — the password alone: `/revenue` **200**; `/actuator/health` 200 (open); `/actuator/mappings` and `/actuator/prometheus` →
  **302 `/login/totp?factor.type=totp&factor.reason=missing`**; `POST /shutdown` with a WRONG `X-Shutdown-Token` → **302 the code page**
  (the token is never read: the factor check comes first; the JVM stays up); Ravi → the Actuator **403** (OWNER first).
- **page** — `GET /login/totp` 200: one form, `POST /login/totp`, fields `code`, `_csrf`; 0 other hosts; anonymous → 401.
- **authenticator** — `java scripts/TotpCode.java secrets/tiffinbox/totp/asha` → `<6 digits>` (6 characters, all digits); a phone app
  would read the same secret from an `otpauth://<totp-uri>` (shape only — this tree never prints one). The code without `_csrf` → **403**.
- **wrong** — one wrong code → 302 `/login/totp?error`; the page then says "That code was not accepted."
- **in** — a fresh code with the CSRF token issued BEFORE the step → **302 `/actuator/prometheus?continue`** (the saved request); a new
  `JSESSIONID` set — the session id present before and after, **changed: yes** (S10.52, U09 / U16's fixation lesson at elevation);
  `/probe/whoami` → `[FACTOR_PASSWORD,FACTOR_TOTP,OWNER]`; the Actuator **200**; `POST /logout` with the token issued before → **403**:
  the CSRF token rotated too.
- **once** — the same code in a fresh session → `/login/totp?error`; eight sessions post ONE fresh code at once → **passed 1, refused 7**
  (one round here on the live clock; `MfaTest` runs the same eight on a fixed clock for **200** rounds). A replay is refused, not
  counted as a guess.
- **basic** — HTTP Basic with the password alone → 302 the code page (and a session cookie — the request cache's); `/revenue` 200. A
  script cannot finish the step: Prometheus can no longer scrape `/actuator/prometheus` (production gives the scraper its own port or
  credential — named, not built).
- **others** — unit 11's one-time code (Asha's own, read through the receipt-only route): `[FACTOR_OTT,OWNER]`, `/revenue` 200, the
  Actuator **401** + `WWW-Authenticate: Basic` to a program and **302 `/login?factor.type=password&factor.type=totp&factor.reason=missing&
  factor.reason=missing`** to `Accept: text/html` — both factors named missing. Unit 09's remember-me cookie alone: `[OWNER]` (no factor
  at all), `RememberMeAuthenticationToken`, `/revenue` 200, the Actuator **401** / **302 `/login`**. The password factor is missing first.
- **limit** — five wrong codes in a row: four `?error`, the **fifth → 302 `/login?locked`**; that session is gone (the Actuator → 302
  `/login`); a NEW session's RIGHT code → **`/login?locked`**; her password pages stay open (`/revenue` 200; the Actuator → the code
  page). Brute force, named (RFC 4226 §7.3): without a limit, 2 valid codes per guess of 1,000,000 → **500,000** guesses expected —
  printed by `harness/tree12.py derive` from the constants, never typed; with it, at most 5.
- **restart** — the memories are per JVM: a new start (Asha enrolled again) accepts her code — the lock lasts until a restart here
  (production keeps the counter with the user and gives an unlock path — named, not built).

## The browser [`browser`] — sealed Chrome walks the code page

Course 6 U23's flags + S10.43's (`EXCLUDE localhost`, `--proxy-bypass-list=localhost;127.0.0.1`), a profile of its own, DevTools on
127.0.0.1:21517 (`harness/cdp12.mjs`, node's own WebSocket). The password and the code are read from 600 files and typed by the
browser into the pages.
- A, anonymous: `/actuator/prometheus` → the sign-in page. The browser's own `POST /login` [username, password, remember-me, _csrf] →
  302 `/actuator/prometheus?continue` → **302 `/login/totp?factor.type=totp&factor.reason=missing`**; the code page's form `POST
  /login/totp` (`code`: autocomplete `one-time-code`; `_csrf` hidden, 96 characters), 0 other hosts.
- The authenticator's code typed, Verify clicked: the browser's own **`POST /login/totp` [code, _csrf] → 302
  `/actuator/prometheus?continue` → 200**, Prometheus text on the page; the session id changed at the step: **true**; `/revenue` 200.
- B, a new browser context holding ONLY A's remember-me cookie: `/revenue` 200; **the Actuator → the sign-in page** — the missing
  PASSWORD factor, as a browser sees it.
- NetLog: TCP connects on 127.0.0.1 ports 9 (the dead proxy) and 21510 only — **0 TCP connects off 127.0.0.1** (the TCP seal, said as
  that and nothing more; Chrome's own URL requests to vendor hosts die at the dead proxy, their count is not hashed — R.611).

## Baselines [`surfaces`] — against `before/`, signed in as Asha with the PASSWORD ONLY

| baseline | before (unit 11) | after (unit 12) | moved |
|---|---|---|---|
| the seven (`c5-unit11/curlset.sh`) | `466c20ed…`, stopped by its `POST /shutdown` | not stopped | **by exactly one row (2 lines):** `POST /shutdown` 200 `{"stopping":true}` → **302** — the shutdown now wants the second factor |
| the old surface (13 requests) | `5f6f4a60…` | moved | **by exactly its last row (10 lines):** `POST /shutdown` (no token) 403 problem detail → **302 the code page** — the factor check now answers before the token check |
| the two pages | `92d92b94…` / `1073b51d…` | same | 0 |
| Course 9's API surface | `b68ff1b3…` (21516) | `b68ff1b3…` (21510 = 21512) | 0 |
| the Actuator rows (health, readiness, prometheus, mappings, `/actuator`) | 200 ×5 | health 200 ×2; prometheus, mappings, `/actuator` → **302 the code page** | 3 rows (6 lines): the step-up's scope, by design |
| the sign-in page (anonymous `/login`, CSRF masked) | 200, 1751 B | same | 0 — the code page is a page of its own, the sign-in form unchanged |

The committed OpenAPI document is byte-equal (drift guard green, `tests`); BOOT-INF/lib 172 = 172; R.605's grep 0 lines (control: its
two planted lines caught).

## The exercise [`exercise`]

"The owner's Actuator opens with the password alone. Make it ask for Asha's authenticator code, and send her to the code page."
(**22 words**). Under bash and `zsh -f`, each the same: **broken** (fA) → the Actuator **200**, `/revenue` 200 → FAIL, exit 1 ·
**solution** → the Actuator **302 the code page**, `/revenue` **200** → PASS, exit 0 · **refused by name — no entry point** (fB) →
the Actuator **403** → FAIL · **refused by name — the global annotation** (fGx) → the Actuator 302 the code page (a one-request check
would PASS it) but `/revenue` **302 too** → FAIL (S10.58). See `exercise/README.md`.

## The gates [`plants`]

`harness/gate12.py plant`: gate v4 (unit 12, no demo value) refuses all eight plants — a real-shaped base32 secret, an otpauth URI with
a value, a 6-digit code in context, the run's own code alone, the run's own TOTP secret alone, a session cookie, a hidden `_csrf`
field, Boot's generated-password line unmasked; unit 12's masked shapes pass; the mask controls hold (a bare secret → `<totp-secret>`,
Boot's line → `<generated-password>`, the RFC 4648 alphabet constant kept, a Basic header → masked by check_unit10's `mask4b`).
`harness/chk12.py selftest`: every check on a planted copy of its capture is refused. Every capture is scanned by gate v4 with the
run's own values (every secret, code, password, key and jar the run made) before it is published.

## Measured, and where it differs from the brief

- Every count the brief gives was re-measured equal: 117 / 6 ×3, the twelve plants (fA 5 · fB 4 · fC 1 · fD 2 · fG 40 in 9 classes ·
  fV 1 · pS 1 · fR 1 · fT 1 · fW 1 · fX 1 · fH 1), +561 (52 blank) / −4 in 6 files, BOOT-INF/lib 172 with 0 BouncyCastle, the exercise
  check (after PASS; fA, fB, fGx FAIL). New here: `verify` **117 · 14 · 6** (S10.48); fGx = **41** red.
- `others`: the brief says the Actuator answers "302 `/login`" to a browser for unit 11's code. Measured: **302
  `/login?factor.type=password&factor.type=totp&factor.reason=missing&factor.reason=missing`** for the one-time code (it carries
  `FACTOR_OTT`, so both factors are named missing), and plain **302 `/login`** for the remember-me cookie (it carries no factor at all).
- The saved request after the code is the LAST Actuator page asked for (the receipt asks `/actuator/mappings` before
  `/actuator/prometheus`, so it lands on `/actuator/prometheus?continue`); in Chrome the password sign-in itself first returns to
  `/actuator/prometheus?continue`, which then sends her to the code page.
- `once`: one round of eight concurrent posts on the live clock (exactly one passes); the 200 rounds are `MfaTest`'s on a fixed clock.
  The race plants' failure messages show `[round <r>] … but was: <more than 1>` — which round fails and how many pass vary per run.
- The API surface's second start uses 21512 (inside the unit's band; the brief's slot list names no second-start port).

## Run it

    ./receipts.sh            # every capture, checked by harness/chk12.py, compared with receipts.md5 (exit 0 only when all equal)
    ./receipts.sh exercise   # the exercise alone (bash and zsh -f)

Needs: JDK 25 at `/opt/homebrew/opt/openjdk@25`, Maven, the seed `spring-security-complete/_research/m2-seed-c10-s2` (copied by
`cp -c` into `.m2-demo/`, git-ignored; every build offline), OrbStack for `verify` (images present only), Chrome + node for the
`browser` beat, ports 21510-21519 and 21890-21894 free. Interrupt-safe: JVMs, Chrome, containers, secrets and codes go at exit.
