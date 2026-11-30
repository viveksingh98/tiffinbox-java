# c10-unit02 — *One Dependency, Everything Changes*

Course 10 (*Spring Security — complete*), Section 1's unit `02`: **Course 10's first anchor change and its first unit built** (S10.8).
`before/` is a frozen copy of `../c10-tiffinbox` at the set-up commit `5b6ea72` (which is `c9-unit25/after` with a README header);
`after/` is `../c10-tiffinbox` after this unit's change. ONE anchor change (BLUE C10-S1's ruling): `spring-boot-starter-security` and its
test starter, the tests' signed-in client with the session's CSRF token (the green edit set BLUE measured), and the five ITs on
`127.0.0.1:21890`-`21894`. This commit also pushes the set-up commit `5b6ea72`.

The hook, as the brief gives it (every half of it is a capture below: `shutdown`, `anon`):

One line in the POM. Now the shutdown token alone is not enough, and the stylesheet asks for a password.

Every number in this README is printed by `./receipts.sh` into the capture named beside it (`.r-<name>.out`, git-ignored, rebuilt by every
run; its md5 in `receipts.md5`). Nothing here is typed from the brief: where the brief's number and the run's agree, the README says the
run's.

## Runs of record

Three runs, each ending `== every capture = published (17 lines)` (2 tree hashes + 15 captures), each log through
`~/.venvs/slides2video/bin/python ~/Desktop/PromptVidya-Automation/check_unit10.py --runlog LOG` → `RESULT (run logs): PASS`. The unit gate
(`check_unit10.py 02`) exits `2` until the script stage writes unit 02's script — the parts that need a script, deck or prompter did not run
here; its secrets gate was run over every capture by `harness/gate02.py` (the same `secrets10.py`, md5-pinned). Every build offline
(`Downloading lines 0` in each).

<!-- runs: begin -->
| run | how | result | load at start | load at end |
|---|---|---|---|---|
| run1-bash32 | `./receipts.sh publish` (macOS's bash 3.2.57; fresh `.harness`), wrote `receipts.md5` | exit 0, every capture = published (17) | `3.76 3.93 3.95` | `3.20 3.54 3.80` |
| run2-bash53 | `/opt/homebrew/bin/bash receipts.sh` (bash 5.3.9) | exit 0, every capture = published (17) | `3.20 3.54 3.80` | `4.15 3.95 3.94` |
| run3-sealed | a fresh `git clone` of the repository with this change applied, in a path with a space (`sealed clone/`), no `.m2-demo` (re-cloned from the seed by the receipt), `./receipts.sh` | exit 0, every capture = published (17) | `4.15 3.95 3.94` | `3.30 3.65 3.80` |
<!-- runs: end -->

Not runs of record, said so: development runs found a bash 3.2 parse of an apostrophe inside `${…:+…}`, the seed path one folder short,
an f-string Python 3.9 refuses, `javac -q`, Boot's password line's mask eating a quote, an entry-point object hash in the decision lines
(now stripped — it moved the census hash), Course 9's `tbstop` measured inside a pipe (its `wait` read 127), a container poll line that
can miss a short-lived container (moved out of the hash), Chrome's NetLog count and TiffinBox's access log of the visit inside the
browser hash (both moved out; one attempt at the first set of three runs stopped at `chk02 refused browser` on a broken `sed` — the
checker refused, as it must); a second set's run 2 differed from run 1 on `surfaces` alone: the signed-in `/customers/new` carries its CSRF field
as `type`, `name`, `value`, so the probe's name-first mask missed it and the body's md5 moved per run — the old surface and the pages now hash
the body after gate v3's field mask, which takes either order; that set was superseded whole).

## Interrupted

One attempt at the runs of record was stopped mid-build (run 2 of that set, inside `mvn package` of tree `A`): SIGINT to the chain's
runner, then SIGTERM to the receipt — bash ran the trap only after Maven's own JVMs were stopped (by pid, by hand); after it: 0 JVMs,
0 listeners in 21400-21999, 0 `secrets/` folders under `.harness/run/`, 0 Testcontainers. The next set of three ran from a fresh `.harness`.

## The change, file by file (`tests` capture: `git diff --no-index --numstat before after`)

1 new, 13 changed, 0 removed — **+141 / −28** with this tree's README card (+15); **13 files +126 / −28** without it:
- `tiffinbox-web/pom.xml` +9: `spring-boot-starter-security` (+4, the `A` tree's whole change) and `spring-boot-starter-security-test`
  in test scope (+5). Boot's parent manages Spring Security `7.1.3`; no version is written.
- The green edit set (BLUE C10-S1, `_research/s1-blue-2026-11-30/out/resume-4d-green-edit-set.diff`, re-measured on this anchor by the
  boundary): `SignedIn.java` new (+57: Boot's `user`, its password read off `SecurityProperties` at run time — never a literal —, the CSRF
  token read from `/login`'s hidden field, sent as `X-CSRF-TOKEN` on each write) and six test classes edited (`CustomerPatchesTest`,
  `CustomerReadsTest`, `IdempotencyKeyTest`, `FeedTest`, `FullStackTest` use `SignedIn`; `TiffinBoxWebTest`'s slice uses `@WithMockUser`
  + `with(csrf())`) — 7 files **+105 / −16** by git's count (BLUE's per-file split differs, its totals are the same).
- `IdempotencyKeyTest` +1 / −1 more: its comment said Spring Security is "not on this class path" — now false (R.250's stale sentence),
  rewritten in place. Not in BLUE's set: a deviation, named below.
- The five ITs (+11 / −11): `bindIpAndPort("127.0.0.1", 21890…21894)`, the `ElasticsearchIT` assertion `127.0.0.1:21894->9200/tcp`, and each
  Javadoc line now says Course 10, unit 02 moved it (S10.9). `c9-tiffinbox` keeps 21280-21284.
- `README.md` +15: the `## Course 10 · unit 02` card.

R.605's grep (`tree02.py csrfgrep`, self-tested on two planted lines first): 0 lines in 37 test sources disable or ignore CSRF.

## The captures — what each one shows

- **`tests`** — the trees, each built offline `clean package` with failures recorded (`tree02.py make` asserts each tree's diff):
  `before` web 95 / 0, client 6 / 0 · **`A` = before + the starter alone (POM +4): 29 red in 5 classes** (CustomerPatchesTest 13,
  CustomerReadsTest 5, FeedTest 1, FullStackTest 3, IdempotencyKeyTest 7; every first failure a 401 or the empty feed) · **`B` = both
  starters (POM +9): 42 red in 6 classes** — the five + `TiffinBoxWebTest` 13 of 15, "Async not started" · **`after`: web 95 / 0, client
  6 / 0** · **`P` = after minus SignedIn's one CSRF-header line: 23 red** (CustomerPatchesTest 13, CustomerReadsTest 2, FeedTest 1,
  IdempotencyKeyTest 7 — R.605's plant). `BOOT-INF/lib` **167 → 172**: `spring-boot-security-4.1.3`, `spring-security-config`, `-core`,
  `-crypto`, `-web` `7.1.3`. `verify` on a copy of `after/` (the anchor's own sources): **95 · 14 ITs · 6**, BUILD SUCCESS, the ITs' own
  lines `IT BINDINGS … -> 127.0.0.1:21890` … `21894` (5 of 5), bound off 127.0.0.1 0, volumes 315 → 315, images 9 → 9, Testcontainers left 0.
  `before/` = the set-up commit's `c10-tiffinbox` (131 files) and `after/` = `../c10-tiffinbox` (132 files), by `tree02.py hash`.
- **`before`** — the set-up tree's four surfaces, each in a fresh JVM on 21416 (R.595): the seven **`466c20ed…`**, the old surface
  **`9ae1ea6d…`** (13 requests), the pages `/customers/new` 839 B **`87df349a…`** · `/dashboard` 1022 B **`1073b51d…`** (0 `_csrf` fields),
  Course 9's API surface **`92ee56fc…`** (10 requests) — the boundary's four baselines, reproduced.
- **`start`** — `after/` with `--debug`: Boot's own line `WARN … .s.a.UserDetailsServiceAutoConfiguration … Using generated security
  password: <secret>` (36 characters, read into a 600 file, once in the log; masked in every capture); **one chain** — one `Will secure any
  request` line with **17 filters** (CsrfFilter, BasicAuthenticationFilter, DefaultLoginPageGeneratingFilter, … AuthorizationFilter);
  `ManagementWebSecurityAutoConfiguration` matched, `ServletWebSecurityAutoConfiguration.SecurityFilterChainConfiguration` did not (Actuator's
  chain is the one); the servlet filters by the harness's ProbeBase: `springSecurityFilterChain` at −100 before Course 9's rate limit −95, key
  −90, ETag −80; the multipart limits **1048576 / 10485760** off the harness bean (S10.29: never Actuator).
- **`anon`** — 42 requests with no `Accept` (46 mapping rows; the stylesheet, `/dashboard`, `POST /customers`, the import and the pause asked
  twice): **401 × 34 / 200 × 4 / 302 × 3 / 304 × 0 / 413 × 1**. The 34 401s carry `WWW-Authenticate: Basic realm="Realm"` and an empty body;
  **33 of the 34 set a session** (`Set-Cookie: JSESSIONID`) — the one without is `GET /dashboard` with `Accept: application/json`; the 200s
  are health, readiness, `/login` and the anonymous preflight; the 302s (`/dashboard` and `/customers/new` as HTML, the feed) carry
  **`Location: http://127.0.0.1:<port>/login`** — absolute on the wire (S10.28); `/nowhere` 401, the stylesheet 401 (with and without
  `If-Modified-Since`), prometheus 401; the over-limit import (1,260,039 B) **413, Tomcat's page, parsed inside `CsrfFilter.doFilterInternal`
  before any authentication** (S10.29). Each request's decision lines show the REQUEST dispatch and the ERROR dispatch (`Securing GET /error`,
  `HttpSessionRequestCache: Saved request …/error?continue to session` — the session's source). TiffinBox's handlers (Boot's error controller
  included) ran **0** times over these 42 and the 42 of **`anonhtml`** (the same with `Accept: text/html`; health answers **406** there).
- **`shutdown`** — `POST /shutdown` with the token alone → **401**: REQUEST — `CsrfFilter` "Invalid CSRF token found", `AccessDeniedHandlerImpl`
  "Responding with 403"; ERROR — anonymous, Basic's entry point → 401 + `WWW-Authenticate`. **The JVM still running: yes** (S10.27: a 401 on
  this write is CSRF's under Boot's default error dispatch, never "not authenticated").
- **`stop`** — Course 9's `tbstop` (c9-unit25/receipts.sh:282-285) on that JVM: the token POST answered 401, the SIGTERM at its 120th poll of
  0.05 s reached, exit 143, "stopped by its recorded pid (SIGTERM)" — what moved is the fallback, not a broken run (the failure receipt).
  Course 10's stop on a fresh JVM: **SIGTERM first, exit 143**, Boot's `Commencing graceful shutdown` and `Graceful shutdown complete`.
- **`csrf`** — the CSRF client (S10.22, `harness/lib02.sh` `csrf_obtain` / `csrf_write`): obtain — `/login` with a fresh 600 jar, one hidden
  `_csrf`, **96 characters of `[A-Za-z0-9_-]`**, into a 600 file, one `JSESSIONID` in the jar; send — Boot's user (stdin) + the jar + the token
  header from a 600 file → **201, rows 4 → 5**; **the same write with no token, the credential unchanged → 401, rows 5 → 5** (the server's
  pair, S10.3); the token again → 201 (it survives a write); the multipart import with the header → 200; **four plants** (absent, empty, mode
  644, wrong shape) → exit 1, "CSRF token missing — write not sent", **0** access-log lines each; `ps` during a write shows the header file's
  path, the token's value **0** times.
- **`sevensigned`** — the seven, `c5-unit11/curlset.sh` unedited (md5 pinned), through a scratch `CURL_HOME/.curlrc` (600: user, agent,
  the jar, the CSRF header; exported only in the subshell that runs it): **`466c20ed…` = before's, 0 lines moved**, 7 of 7 requests with the
  agent, 7 security lines naming `Username=user`; its `POST /shutdown` (token + Boot's user + CSRF) stopped the JVM.
- **`sevenanon`** — no default curl config at the four places (printed); the seven anonymous **`afd26892…`**, 7 of 7 → 401, the JVM still running.
- **`surfaces`** — signed in, each in a fresh JVM: the old surface (13 requests) moved from `9ae1ea6d…` by **6 header lines × 13 answers**
  (`Cache-Control: no-cache, no-store, max-age=0, must-revalidate`, `Expires`, `Pragma`, `X-Content-Type-Options`, `X-Frame-Options`,
  `X-XSS-Protection`), `/customers/new` 839 → 979 B (the hidden field), and one `Set-Cookie` gone; the pages: `/customers/new` moved by the
  field (1 `_csrf`), `/dashboard` **equal** (`1073b51d…`); Course 9's API surface signed in **equal on 21410 (start A) and 21412 (start B)**
  (R.597), moved from `92ee56fc…` by the 6 header lines × 10 answers only. C10-17: the stylesheet keeps `Cache-Control: max-age=31536000` and
  answers **304** to `If-Modified-Since`; `GET /api/v1/customers/Ravi` keeps `ETag: "v0"` beside Spring Security's `no-store` and answers
  **304** to `If-None-Match` — both kept, measured (which component writes which header when is U39's).
- **`key`** — Course 9's key, ×3: stored by Boot's user with the token → 201 (the handler ran); the same key replayed **anonymously with an
  anonymous session's CSRF token → 401** (no CSRF line: authorization refuses, Basic's entry point on REQUEST and ERROR; the stored answer
  not in the body; the handler 0); **with no token → 401** (`CsrfFilter` refuses first; the handler 0). No bypass: both before the key filter.
- **`browser`** — sealed headless Chrome (S10.30: Course 6 U23's flag set, `harness/cdp.mjs` md5 `481f4836…`, DevTools on 21417): Chrome
  visits `/dashboard` → 302 → `/login` 200 + `/default-ui.css` 200; the page it shows: **Please sign in**; Chrome's NetLog: every TCP connect
  on 127.0.0.1 (21410 and the dead proxy's 9), **0 off loopback** — but **URL requests to other hosts are present, not 0** (Chrome's own
  Google services, each sent to the dead proxy; the count and hosts go to `.harness/out/netlog-full.txt`, never hashed — 6 URL requests to 5
  Google hosts in each run of record, filed under `_research/ev02-2026-11-30/`). R.601's "[check: net-log URL
  requests to non-loopback hosts 0]" does **not** hold with U23's flag set either — carried to RED (below).
- **`exercise`** — under bash and `zsh -f` (below).
- **`plants`** — the gate's 5 plants refused and its near miss passed; chk02's 14 plants each refused.

## The exercise

`exercise/README.md`, line 3 (22 words): "Your turn: stop the starter tree with the shutdown token alone; it keeps running. Stop it so Boot logs its
graceful shutdown." `exercise/stop.sh` ships BROKEN (the token alone); `exercise/check.sh` starts TiffinBox itself on 21418 and passes only
on exit **143 AND both graceful lines** — the content, not the exit alone. Measured under bash and `zsh -f`: the broken stop → `401`, "FAIL:
TiffinBox is still running", exit 1; the solution (`solution/stop.sh`, `kill -TERM`) → exit 143, both lines 1, PASS, exit 0; refused by name
(S10.35): `refused/kill9.sh` → exit 137, "FAIL: SIGKILL … killed, not stopped", and `refused/basic-no-csrf.sh` (the token + Boot's user, no
CSRF token) → `401`, still running.

## Hygiene (S10.5, S10.6, S10.21, S10.25)

Every credential is per run: the shutdown token (`openssl rand`, a 600 config-tree file), Boot's generated password (read off its own log
line into a 600 file), the CSRF token (a 600 file), the cookie jars (600) — handed to curl on standard input (`-K -`) or from a 600 file
(`-H @file`, the `.curlrc`), never on a command line; every TiffinBox under `env -i`. Every capture is masked by `harness/gate02.py mask`
(gate v3's shape masks: `JSESSIONID=<session>`, `SessionId=`, `HttpSession `, upper-case 32-hex, the `_csrf` field and value, the CSRF header;
plus every per-run value found under the run's `secrets/` and Boot's password line → `<secret>`) and scanned by `gate02.py scan` with the
run's own values still on disk (`CLEAN`, 16 files) before it is published; the run's `secrets/` are deleted at exit (and on SIGINT). The
whole unit, the anchor's diff and the filed research were scanned once more before `git add` (`secrets10` problems(): CLEAN).

## The folders, the harness and the ports

`before/`, `after/` (tracked) · `receipts.sh`, `receipts.md5` · `harness/`: `lib02.sh` (the JVM, stops, CSRF client, census, surfaces —
ported from the S1 probe's `lib.sh` / `reqs.sh` / `surfaces.sh` and BLUE's `u02k.sh`), `chk02.py` (the checker, a plant per check),
`gate02.py` + `secrets10.py` (the secrets gate, md5 `32cb6364…` = `_builders/secrets10.py`), `tree02.py` (trees, hashes, diffstat, R.605's
grep), `src/c10probe/ProbeBase.java` (copied from the S1 probe, md5 `51013d67…`: the handler witness, the servlet filters, the multipart
limits — harness class path only, never in the jar), `cdp.mjs` + `netlog.py` (Course 6 U23's, byte copies) · `exercise/`. Git-ignored:
`.harness/`, `.m2-demo/` (a `cp -c` clone of `m2-seed-c10-s1`), `.r-*`. Ports: 21410 `after/` · 21412 `after/` again (the API surface's
second start) · 21416 `before/` · 21417 Chrome's DevTools · 21418 the exercise · 21419 never bound; the ITs 21890-21894 during `verify` only.
Nothing in 20400-21399, 21280-21289, 18425 or 18881-18884.

## What differed from the brief

- No step-A JVM (the brief's 21412): every JVM capture runs on `after/`'s jar — `A`'s runtime class path is `after/`'s (the test starter is
  test scope; `BOOT-INF/lib` 172 either way) — and 21412 carries the API surface's second start instead. `A` is measured as a test tree only.
- No PostgreSQL (the brief's 21411): no U02 beat needs a store outside the JVM; the `csrf` rows are read back over HTTP on H2.
- `IdempotencyKeyTest`'s stale comment rewritten (+1 / −1 beyond BLUE's edit set) and the ITs' Javadoc lines say Course 10 moved them.
- The anonymous old surface, pages and API surface are not separate captures: each of their requests is one of the census's 42 (`anon`).
- The browser beat ran sealed, but R.601's URL count is not 0 under U23's flags (6 URL requests to Google hosts in the development runs,
  all to the dead proxy, 0 TCP off loopback) — said, carried, never faked.
- The over-limit import's 413 is read from the census; the import's limits come from the harness bean (no separate capture).

## For RED / BLUE S1-scripts

- R.601's check text ("net-log URL requests to non-loopback hosts 0; the ad-hoc set gave 6") does not distinguish: U23's flag set also gives
  URL requests to Google hosts (blocked at the dead proxy). What holds is the TCP seal (0 connects off 127.0.0.1). The rule's check needs
  rewording; until then a script says "Chrome connected to nothing but this Mac", never "Chrome asked for nothing else".
- The 33-of-34 session finding has two `Saved request` lines per refused GET (`/customers?continue` on REQUEST and `/error?continue` on
  ERROR) in this run's DEBUG log — the brief names only the ERROR one.

## The values the video may say

Counts only, each from the capture named: +4 POM lines (A), +9 (after), 172 jars (`tests`) · 17 filters, one chain (`start`) · 42 requests,
34 / 4 / 3 / 0 / 1, 33 of 34 refusals with a session (`anon`) · the token stop 401 and still running (`shutdown`) · a 96-character token, the
pair 401 / 201, four plants (`csrf`) · the seven 0 lines moved, 6 header lines × 13 answers, `/dashboard` equal (`sevensigned`, `surfaces`) ·
29 red (A), 42 red (B), 0 red after: web 95, client 6; 23 red without the CSRF line (`tests`) · exit 143 (`stop`, `exercise`). No duration
is voiced: `max-age=31536000` and `Expires: 0` are header values, never spoken as durations.
