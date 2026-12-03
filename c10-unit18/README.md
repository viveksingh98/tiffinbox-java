# Course 10 · Unit 18 — Stateless vs Stateful

**No anchor change** (⚑S3-1). `before/` and `after/` point at `../c10-unit17/after` — the same tree as `../c10-tiffinbox` (git tree
`1a0ee19d…`, checked by the `build` capture). TiffinBox's chain names no session-creation policy (Spring Security's default,
`IF_REQUIRED`) and keeps CSRF on. Two things run here: **the anchor's own jar** (what each request costs; TiffinBox's own token) and a
**labelled copy** of the anchor, named as a copy everywhere:

| folder | what it is |
|---|---|
| `copy/` | THE LABELLED COPY: the anchor's `TiffinBoxSecurity.java` with ONE labelled block reading `copy18.policy` (`STATELESS`, `IF_REQUIRED`, …) and the exercise's hook, and `Copy18.java` (`/copy18/whoami` answers the principal and the **md5** of the session id — never the id). With no switch given the copy runs the anchor's chain. CSRF is not touched (`csrf(` appears 0 times in `copy/`). |
| `exercise/` | the exercise (see its README): broken, solution, the wrong solution refused by name, and the check's two plants. |
| `harness/` | `lib18.sh` (start / stop / sign-in / whoami / Basic helpers; ids and cookies as md5 prefixes only; the statement counter), `chk18.py` (a check per capture fact, each beside a plant that turns it red; `numbers` derives every number below), `mask18.py` (`check_unit10.mask_s3`, S10.78), `scan18.py` (gate v4 + S10.78 + this run's values, with plants and near misses). |

    ./receipts.sh            # every capture, checked, compared with receipts.md5
    ./receipts.sh exercise   # the exercise alone, under bash and zsh -f

Ports: 21570 the anchor's jar · 21576 the labelled copy · 21578 the exercise · 21579 never bound — all on 127.0.0.1. Maven is offline
(`-o`) against `.m2-demo`, a `cp -c` clone of `spring-security-complete/_research/m2-seed-c10-s3`; every build log counts 0 downloads.
No container, no browser: **curl is the client** ("a client that keeps cookies") — say it on screen. A statement is a line of Hibernate's
SQL log (`--logging.level.org.hibernate.SQL=debug`) that reads `from app_user`, counted from the JVM's log before and after the act.

Run values (Asha's and Ravi's passwords, the remember-me key, the shutdown token) are generated for every start into `.harness/run/`
(600 files, git-ignored), and every session id and cookie the harness reads is kept there too, so the scan knows them; the captures carry
md5 prefixes, statuses, Locations and cookie NAMES only. Each run writes `.r-NAME.run` (S10.65: `date -u`, run number, shell, the JVMs'
PIDs, the sha256 prefix of that capture's first remember-me key) and `.r-NAME.out` (the body with the per-run md5 prefixes masked) — the
`.out` bodies are md5-equal across the three runs of record (`receipts.md5`).

## The captures

- `build` — both jars built offline (0 downloads, tests skipped: no anchor change), the anchor's tree unchanged, a copy's or the probe's
  switches absent from `c10-tiffinbox` (0) and present in `copy/` (the control); the anchor names no session-creation policy and calls no
  `csrf(`; the copy's diff counted.
- `cost` — the anchor's own jar: HTTP Basic, 3 requests (`GET /customers`, Asha's password in each) vs the form's session (the sign-in
  counted from BEFORE the sign-in page, S10.87; then 3 requests with the cookie jar); the no-credential control.
- `stateless` — the labelled copy: the `control` row (no switch = the anchor's chain) and the `stateless` row (`--copy18.policy=STATELESS`,
  one flag apart — printed and diffed). Each row: the form sign-in and 3 whoami; then **the CSRF line on a real write route** — the
  dashboard's "Add a customer" form, `POST /customers` — from the form's jar and from a Basic client with its own jar; the dashboard read
  back to show which writes were stored.
- `own-token` — TiffinBox's OWN token (⚑S3-1 as BLUE ruled, RED #262): U09's hash-based remember-me cookie on the anchor's own jar. The
  copied cookie alone, 3 requests; the name each lookup asked for, read by Hibernate's bind trace (the reader is named); Asha's logout;
  the copy taken before the logout, asked after it.
- `exercise` — `exercise/check.sh` (behavioural, RED #265) under bash AND `zsh -f`: broken, solution, refused, and both plants.
- `numbers` — every number below, derived from the captures by `chk18.py numbers` (never typed).
- `plants` — every chk18 check run on a planted copy of its capture: each turns red (32 of 32), and the plants check has its own plant.

## Notes for the script writer — every number as a capture line

- **Basic costs a lookup on every request:** `Basic: GET /customers ×3 …: [ 200 +0 Set-Cookie; 200 +0 Set-Cookie; 200 +0 Set-Cookie; ] ·
  app_user statements for the 3: 3` — 3 for 3, 0 cookies (`cost`).
- **The cookie costs one lookup at sign-in:** `form: GET /login 200 (+1 Set-Cookie: JSESSIONID) · sign-in POST 302 → <host>/ · app_user
  statements from BEFORE the sign-in page to after the sign-in: 1 · the jar holds: JSESSIONID`, then `form session: GET /customers ×3 with
  the jar: [ 200 +0 …; 200 +0 …; 200 +0 …; ] · app_user statements for the 3: 0` — 1 at sign-in, 0 for 3, one cookie (`cost`). The hook
  ("one lookup at sign-in … 3 requests, 3 queries") follows these two lines.
- **The failure receipt (the copy, `STATELESS`):** `sign-in POST 302 → <host>/`, then `[302 → <host>/login] ×3` — and still 1 statement at
  sign-in, 0 for the 3. The control row on the copy: `[200 principal=Asha] ×3` (`stateless`). Say "on the copy".
- **CSRF stays on, and under STATELESS its token still lives in a session** (the copy): the sign-in page under `STATELESS` still answers
  `+1 Set-Cookie: JSESSIONID`; a Basic client's `GET /customers/new` (the form page) `200 (+1 Set-Cookie: JSESSIONID)`; then `POST /customers`
  without `_csrf` **403**, with the page's `_csrf` and that jar **302 → /dashboard**, with the page's `_csrf` and NO jar **403**; the dashboard
  lists only the write that carried both (`statelessBasic2 1`, the other two 0). On the control row the form's own write: without the token
  403, with it 302 → /dashboard (`controlForm2 1`, `controlForm1 0`).
- **TiffinBox's own token (the anchor's jar):** the remember-me cookie (120 characters) copied ALONE: `[ 200 +1 Set-Cookie: JSESSIONID ×3 ]`,
  **3 statements for 3**, each lookup bound to `[Asha]` (the reader: Hibernate's bind trace); after `POST /logout 302 → <host>/login?logout`
  (her jar's remember-me cleared, her jar alone 401) **the copy taken before the logout answers 200** (1 statement). Call U09 back by title,
  *Form Login, Logout and Remember-Me*.
- **The exercise:** broken FAIL (the session half: `[302 /login] ×3`) · solution PASS · refused `csrf(c -> c.disable())` FAIL (the CSRF half:
  without the token `302 /dashboard`, not 403) · plants `csrf(AbstractHttpConfigurer::disable)` and `csrf(c -> c.ignoringRequestMatchers("/**"))`
  FAIL the same way — under bash and `zsh -f`, every run of record.

### Capture over brief (differences the script must follow)
1. **A real write route, not the probe's 404:** the brief's CSRF hazard ("the Basic POST with the page's token passed CSRF: 404 for a route
   that does not exist") is replaced by the dashboard's real form, `POST /customers`: 403 without the token; with the page's token AND the
   client's jar 302 → /dashboard and the customer stored; with the token but NO jar 403 — the token is checked against the session that
   minted it (`stateless`).
2. **"Basic: 0 cookies" holds for a request that renders no form** (`GET /customers`, `cost`). A Basic client that loads a page WITH a form
   (`GET /customers/new`) gets `+1 Set-Cookie: JSESSIONID` — on the anchor's chain AND under `STATELESS` (`stateless`, both rows): the CSRF
   token's session. Say "a Basic request to the API sets no cookie", not "Basic never gets a cookie".
3. **The principal of the remember-me requests on the anchor's jar** is read by Hibernate's bind trace (`[Asha] ×3`), not by a whoami
   (the anchor has none). BLUE's "200 principal=Asha" was the probe's whoami on its switched tree; on the anchor the voiced line is "each
   lookup asked for Asha", with the reader named (S10.92).
4. **Requests:** the anchor's numbers use `GET /customers` (JSON; with no credential 401), not the probe's `/probe/whoami`; the copy's use
   `/copy18/whoami`. The failure receipt's Locations are BLUE's (`/` then `/login` ×3).
5. **The exercise's refused answer and plants keep the policy given back (`IF_REQUIRED`)** so that they test the CSRF half: each passes the
   session half (200 principal=Asha ×3) and fails on "the write WITHOUT the token answered 302 /dashboard, not 403". With `STATELESS` kept
   they would fail the session half and prove nothing about CSRF.

### Unmeasured — not voiced
- Chrome (S10.15): no browser claim is made; every claim is curl's. "The browser cannot stay signed in" in the exercise line is the copy's
  answer to a client that keeps cookies.
- A bearer token (Section 4, by title only): never built, never shown. "Stateless Basic, CSRF off" is named and refused (S10.22), never run
  as a chain.
- U17's logout and U19's end-all are called back by title, not re-measured here; the remember-me remedy stays "named, not shown" (⚑S3-5).
