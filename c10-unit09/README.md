# c10-unit09 — *Form Login, Logout and Remember-Me*

Course 10, Section 2's second anchor change: the whole browser flow with the cookie inspected. TiffinBox's chain gains hash-based
remember-me; its key comes from the config tree and is never committed. `before/` is a frozen copy of `../c10-unit08/after` (unit 08's
tree, 142 files `eb55087d…`); `after/` is `../c10-tiffinbox` after this unit (143 files `bda1b123…`). Every number below is printed by
`./receipts.sh` into a `.r-*.out` capture (git-ignored, re-made by every run; `receipts.md5` pins their md5s); the capture's name is
given in brackets. No cookie value, session id, CSRF value, password or key appears anywhere: names, attributes, lengths, field
counts and booleans only (two values are compared in memory, and only "yes" / "no" is printed).

## The anchor change [`tests`]

BLUE C10-S2's three-file edit set (`spring-security-complete/_research/s2-blue-2026-12-01/trees/u09b-vs-u08b.diff`), re-applied on
the anchor at `2b61d68` (it applied clean) and re-measured 3/3 before anything else: `mvn -o clean verify` → web 105 / 0, ITs 14 / 0,
client 6 / 0, three times, 0 downloads, ITs on 127.0.0.1:21890-21894, volumes 315 → 315 (filed
`spring-security-complete/_research/ev09-2026-12-01/remeasure-blue-set/`). Then edits that change no behaviour: the probe's
`PROBE (C10 S2, U09 candidate)` labels read `Course 10, unit 09` (the chain's comment now names the key's file) and
`TiffinBoxSecurity`'s javadoc gains a two-line paragraph on remember-me. **1 new, 3 changed: +75 / −3; without the README card 3 files
+63 / −3** (BLUE's +60 / −3; the difference is the javadoc paragraph).

| file | | lines |
|---|---|---|
| `tiffinbox-web/.../TiffinBoxSecurity.java` | changed | +8 / −2 — `tiffinBoxChain(HttpSecurity http, UserDetailsService users, @Value("${tiffinbox.remember-me-key}") String rememberMeKey)` and `.rememberMe(r -> r.key(rememberMeKey.strip()).userDetailsService(users))` |
| `tiffinbox-web/src/test/.../TestUsers.java` | changed | +2 / −1 — `REMEMBER_ME_KEY = generated()` (per JVM, `SecureRandom`) put in as `tiffinbox.remember-me-key` |
| `tiffinbox-web/src/test/.../RememberMeTest.java` | new | +53 — 1 test: the form sign-in with the box ticked sets the cookie; the cookie alone gets 200; ONE hex character of the decoded SIGNATURE changed, re-encoded (name, expiry, algorithm asserted untouched) gets 401 |
| `README.md` | changed | +12 — unit 09's card |

**Where the key lives (S10.5).** `${tiffinbox.remember-me-key}` is read from the config tree `application.yaml` already imports
(`optional:configtree:./secrets/`): the file `secrets/tiffinbox/remember-me-key` beside the shutdown token — git-ignored
(`git check-ignore` → yes), 600, generated per JVM by every start in these receipts (`openssl rand -hex 32`); git lists no file named
`remember-me-key` under `c10-tiffinbox`; `harness/tree09.py keygrep` finds **0** lines in 71 `src/main` sources that give remember-me a
literal key (its self-test: 2 planted `.key("…")` lines caught, 3 key-from-a-variable lines pass). The tests get a per-JVM key from
`TestUsers`. Without the file the start stops (the placeholder cannot be resolved). **A new key makes an old cookie invalid** [`restart`]:
on PostgreSQL 18.6 (`c10u09-pg`, by digest, `--pull never`, 127.0.0.1:21481), start 1 (key K1) → Asha signs in with the box ticked and
the cookie alone is `RememberMeAuthenticationToken`; start 2, the same key handed over as a 600 file, Asha's stored hash unchanged
(md5 compared in the shell) → the old cookie still signs her in; start 3, a new key, the stored hash still unchanged → the old cookie
gets **401** (302 `/login` with `Accept: text/html`) and is cleared. (On H2 every start is a new database, so a restart re-hashes Asha's
password too — PostgreSQL is used to hold everything but the key fixed.)

**Tests** (`mvn -o clean package`, failures recorded per tree; P1 and P2 differ from `after/` in `TiffinBoxSecurity.java` only):

| tree | web | client | red | what it shows |
|---|---|---|---|---|
| before (unit 08) | 104 / 0 | 6 / 0 | — | (no such class) |
| **after** | **105 / 0** | **6 / 0** | — | `RememberMeTest` ok |
| P1 — no `.rememberMe(...)` (the exercise's broken state) | 105 | 6 / 0 | **1** error, `RememberMeTest` ("No value present": no remember-me cookie) | remember-me removed → counted |
| P2 — remember-me that never checks the signature (BLUE's `SkipsSignature`) | 105 | 6 / 0 | **1**, `RememberMeTest` (expected 401 but was 200) | the forged cookie signed in |
| P3 — P2 + the probe's OLD test (index 5 of the base64 text changed) | 105 | 6 / 0 | **0 — green** | the old test cannot tell: its change broke the name, not the signature (RED #92, S10.41) |

`verify` on `after/`: **105 · 14 ITs · 6**, 0 failures, the five ITs on 127.0.0.1:21890-21894, Testcontainers left 0, volumes 315 →
315, images 9 → 9. R.605's grep over 41 test sources: 0 lines disable or ignore CSRF. The committed OpenAPI document is byte-equal and
its drift guard (`OpenApiSpecTest`) green on all five trees. BOOT-INF/lib 172 → 172 (0 lines different). 0 downloads in every build.

## The flow, by curl [`flow`] — after/ on H2, 127.0.0.1:21480

The harness's two routes (`harness/src/c10u09/U09Ctx.java`, on the class path, never in the jar): `/probe/whoami` (name, authorities
— a factor by its NAME, never its instant — the token's class, and `AuthenticationTrustResolver`'s `isRememberMe` /
`isFullyAuthenticated`) and `/probe/events` (each authentication event by class).

- **page** — `GET /login` 200; one form, `POST /login`, fields `username:text, password:password, remember-me:checkbox, _csrf:hidden`;
  the hidden `_csrf` 96 characters (masked); no other host named. (The checkbox's attributes are single-quoted: a reader that only
  knows double quotes misses it — the probe's hazard, fixed in `chk09.py fields`.)
- **wrong** — Asha with a password generated for the attempt → **302 `/login?error`**, `Set-Cookie: remember-me=; Expires=<date>; Path=/` (a
  failed sign-in clears the cookie: empty, already expired), event `AuthenticationFailureBadCredentialsEvent(… BadCredentialsException)`.
- **right, box not ticked** — **302 `/`**, `Set-Cookie: JSESSIONID=<session>; Path=/; HttpOnly`, the session id changed (yes), no
  remember-me cookie; events `AuthenticationSuccessEvent · SessionFixationProtectionEvent · InteractiveAuthenticationSuccessEvent`;
  whoami: `Asha`, `[FACTOR_PASSWORD,OWNER]`, `UsernamePasswordAuthenticationToken`, rememberMe false, **fully authenticated true**.
- **remember** — the box ticked: `Set-Cookie: remember-me=<remember-me>; Expires=<date>; Max-Age=1209600; Path=/; HttpOnly` — **no
  `Secure`, no `SameSite`** on plain-HTTP loopback. By shape: **120 characters**, base64 (standard alphabet, padding stripped), decoded
  **4 fields**: the name `Asha`, an expiry (present, 13 digits), the algorithm `SHA256`, a signature of **64 hex characters** (`<sig>`).
- **alone** — a new jar holding only that cookie: whoami → `Asha`, **`[OWNER]` only (no `FACTOR_PASSWORD`)**,
  **`RememberMeAuthenticationToken`**, rememberMe true, **fully authenticated false**; a new session is set; `GET /revenue` 200.
- **forged** — one hex character of the decoded signature changed, re-encoded (name, expiry, algorithm the same, length 120) →
  **302 `/login`** with `Accept: text/html` (401 to curl's own Accept), `Set-Cookie: remember-me=; Expires=<date>; Path=/` (cleared), no authentication event.
- **logout** — `GET /logout` → 200, Spring Security's confirmation page (one form, `POST /logout`, `_csrf:hidden`) and **still signed
  in**; `POST /logout` without the CSRF token → **403**, still signed in; with it → **204** to curl, `remember-me` cleared, event
  `LogoutSuccessEvent`; the old session cookie → 302 `/login`. **A copy of the remember-me cookie taken before logout still signs in
  (200)**: hash-based remember-me keeps no server-side record — logout clears the client's cookie, not the value (a reason for the
  persistent-token variant, not run here). The same POST from curl with `Accept: text/html` → **302 `/login?logout`**. Who answers
  204: `HttpBasicConfigurer.registerDefaults` → `registerDefaultLogoutSuccessHandler`, which constructs an
  `HttpStatusReturningLogoutSuccessHandler` (`javap -p -c`, 1 / 1 / 1) — `httpBasic()`'s handler for non-browser clients (S10.45).
- **before/** (unit 08's tree, 21486): the page's fields `username, password, _csrf` — no checkbox; a POST with `remember-me=on` sets
  `JSESSIONID` only.

## The flow, in sealed Chrome [`browser`] — Chrome 158, headless, DevTools on 21487

Course 6 U23's flags (dead proxy 127.0.0.1:9, resolver `MAP * ~NOTFOUND, EXCLUDE 127.0.0.1`) + S10.43's (`EXCLUDE localhost`,
`--proxy-bypass-list=localhost;127.0.0.1`), a profile of its own under `.harness/chrome` (deleted after; 0 Chrome processes left from
it); `harness/cdp09.mjs` drives it over DevTools with node's own WebSocket. Visitor A: anonymous `/dashboard` → `/login`; the form's
fields as above, `_csrf` 96 characters; remember-me ticked and *Sign in* clicked → `POST /login [form fields: username, password,
remember-me, _csrf] → GET /dashboard?continue (after 302)`; **Chrome's store: `JSESSIONID` HttpOnly true · Secure false · SameSite
(none set) · session-only · 32 characters; `remember-me` HttpOnly true · Secure false · SameSite (none set) · persistent · 120
characters**; the session id changed: true; the cookie's 4 fields by shape. Visitor B (a new browser context, no cookies) given only
A's remember-me cookie → lands on `/dashboard` ("Dashboard · TiffinBox"), a session id of its own, whoami
`RememberMeAuthenticationToken`, not fully authenticated. Visitor C given the signature-forged cookie → `/login`, and **Chrome's store
no longer holds remember-me**. A's logout: `GET /logout` → "Confirm Log Out?" (still signed in) → *Log Out* → `POST /logout [_csrf] →
GET /login?logout (after 302)`; Chrome keeps a new `JSESSIONID` only; `/dashboard` → `/login`. **The TCP seal: Chrome's NetLog —
TCP connects on 127.0.0.1 ports 9 and 21480, 0 off loopback** (R.601). Chrome's own URL requests to vendor hosts go to the dead proxy;
their count and hosts are in `.harness/out/netlog-full.txt`, never hashed or voiced (R.611).

**Secure and SameSite**: measured absent on both cookies, in curl's headers and in Chrome's store, on plain-HTTP loopback. The `Secure`
flag needs TLS — **unit 40** owns it; SameSite and CSRF hardening — **Section 6**.

## Baselines against before/, signed in as Asha [`surfaces`]

The seven `466c20ed…` before = after (0 moved); the old surface (13 requests) 0 moved; the two pages (`/customers/new`,
`/dashboard`) 0 moved; Course 9's API surface before = start A (21480) = start B (21482), 0 moved. **The sign-in page moved by exactly
3 added lines** (anonymous `GET /login`, CSRF field masked): `<p>`, `<input type='checkbox' name='remember-me'/>`, ` Remember me on this
computer.</p>` — Spring Security's default page draws the checkbox once remember-me is configured.

## The exercise [`exercise`] — see `exercise/README.md`

"Tick remember-me and nothing is remembered. Make the cookie alone sign Asha in." (13 words, by `wc -w`). Broken (P1's file): no
remember-me cookie → FAIL; the solution (unit 09's file): the cookie alone → 200, PASS; refused by name: `key("tiffinbox")` — a literal
key in the source, FAIL before anything starts. Under bash and `zsh -f`, the same.

## Gates [`plants`]

`harness/gate09.py` wraps the secrets gate v4 (`_builders/secrets10v4.py` `611b9e48…` + `c10-demo-values.txt` `d4484540…`, both
pinned; unit 09 has no demo value): masks (a remember-me cookie → `<remember-me>`, a session cookie → `<session>`, v4's masks, every
value under the run's `secrets/` — keys, passwords, cookie jars → `<secret>`) and scans every capture; its 7 plants (a remember-me
cookie as `Set-Cookie` and as `Cookie`, the decoded signature, a session cookie, a hidden `_csrf` field, the run's key, an environment
value) are refused, the near miss (the masked shapes this unit prints) passes, the mask control holds. `harness/chk09.py` checks each
capture fact by fact; every check has a plant that it refuses.

## Run it

    ./receipts.sh            # every capture, checked, compared with receipts.md5
    ./receipts.sh exercise   # the exercise alone

Ports 21480-21489 only (21480 after/, 21481 PostgreSQL, 21482 after/ again, 21486 before/, 21487 Chrome's DevTools, 21488 the
exercise, 21489 never bound); the ITs on 21890-21894 during `verify`. Maven offline against `.m2-demo` (a `cp -c` clone of
`m2-seed-c10-s2`, git-ignored). Needs Docker (OrbStack) for `verify` and the restart beat, Chrome and node for the browser beat.
