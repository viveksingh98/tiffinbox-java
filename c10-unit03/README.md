# c10-unit03 — *The Filter Chain, Printed*

Course 10 (*Spring Security — complete*), Section 1's unit `03`. **No anchor change** (S10.8): `before` and `after` are both links whose
text is `../c10-unit02/after` — unit 02's tree, `c10-tiffinbox` at `9391d7d`. `c10-tiffinbox` is not touched: the `build` capture prints
its git tree `0982141c18e363e7447089fdfbdea72cbd7acc49` = `HEAD:c10-unit02/after` with 0 status lines, and unit 02's `after/` = `../c10-tiffinbox`
file for file (`132 8b6e739e…`). Built after units 02 and 01 (EVIDENCE BATCHES 02 → 01 → 03).

The hook, as the brief gives it (its two numbers are the `trace` capture's):

> Seventeen filters run before TiffinBox sees a request. The log names every one, in order.

Every number in this README is printed by `./receipts.sh` into the capture named beside it (`.r-<name>.out`, git-ignored, rebuilt by every
run; its md5 in `receipts.md5`). Nothing here is typed from the brief: where the brief's number and the run's differ, the README says the run's.

## Runs of record

Three runs, each ending `== every capture = published (9 lines)` (unit 02's tree hash + 8 captures), each log through
`~/.venvs/slides2video/bin/python ~/Desktop/PromptVidya-Automation/check_unit10.py --runlog LOG` → `RESULT (run logs): PASS`. The unit gate
(`check_unit10.py 03`) has no script to check yet (the script stage writes it); the secrets gate ran over every capture through
`harness/gate03.py` (the same `secrets10.py`, md5-pinned `32cb6364…`). The build offline (`Downloading lines 0`).

<!-- runs: begin -->
| run | how | result | load at start | load at end |
|---|---|---|---|---|
| run1-bash32 | `/bin/bash ./receipts.sh publish` (macOS's bash 3.2.57; fresh `.harness`), wrote `receipts.md5` | exit 0, every capture = published (9) | `3.72 3.40 3.24` | `3.93 3.55 3.31` |
| run2-bash53 | `/opt/homebrew/bin/bash receipts.sh` (bash 5.3.9) | exit 0, every capture = published (9) | `3.93 3.55 3.31` | `3.86 3.60 3.35` |
| run3-sealed | a fresh `git clone` of the repository (HEAD `d63a35a`) with `c10-unit03/` copied in, in a path with a space (`sealed clone/`), no `.m2-demo` (re-cloned from the seed by the receipt), `./receipts.sh` | exit 0, every capture = published (9) | `3.86 3.60 3.35` | `3.33 3.51 3.33` |
<!-- runs: end -->

Not runs of record, said so: development runs found the exercise's chain bean named like its class (`exerciseChain` twice: the JVM refused
to start — renamed `chain`), a check that printed a filter's position twice, a password count that looked for the value on the logger's own
line (Boot prints it on the continuation line), and the first set of runs of record stopped at its sealed clone (`receipts.sh` was not
executable; `/bin/bash ./receipts.sh` had hidden it) — superseded whole, mode `755` since.

## THE HAZARD — the raw TRACE log (S10.25)

`org.springframework.security` at TRACE prints live session ids. In this receipt the raw log exists only as `.harness/run/trace/jvm.log`
(git-ignored), is **counted** by `harness/chk03.py leaks` against the run's own values (read from 600 files, compared in memory, printed as
counts only) and **by shape**, is turned into the published view by `chk03.py trace` with every session id replaced by a label
(`<session:jar>`, `<session:other-1>`), then masked by gate v3's shapes, scanned, and **deleted at exit** with the run's secrets (the raw
log, the jar, the generated password, the CSRF header file, the shutdown-token files) — `rm -rf .harness/run` in the exit trap, interrupt or
not. No session id value is in any shipped file; none is in the counts either.

## The captures — what each one shows

- **`build`** — before/after → `../c10-unit02/after` (no tree copied); unit 02's tree `132 8b6e739e0c90324f3a246a456878c565` = `../c10-tiffinbox`;
  `c10-tiffinbox`'s git tree `0982141c…` = `HEAD:c10-unit02/after`, `0` status lines. One build, `mvn -o clean package -DskipTests` (no test is
  claimed here — unit 02's `tests` capture holds them): exit `0`, `0` downloads; BOOT-INF/lib `172`; Spring Security `7.1.3` (config, core,
  crypto, web).
- **`trace`** — one JVM on `21420`, `--logging.level.org.springframework.security=TRACE`, the receipt's own request list:
  `(1)` anonymous `GET /customers` → `401` · `(2)` signed in (Boot's user, Basic, a 600 jar) `GET /customers` → `200` · `(3)` **refused**:
  signed in `POST /customers` with no CSRF token → `401` · the session's token fetched from `/login` (`96` characters) · `(4)` the token's
  write → `201` · `(5)` `POST /shutdown` signed in with the shutdown token and no CSRF token → `401`, still running; stopped by SIGTERM
  (exit `143`, Boot's graceful lines). The chain, **`17` filters, in order, from the log's own `Invoking … (n/17)` lines**:
  `DisableEncodeUrlFilter (1/17)`, `WebAsyncManagerIntegrationFilter`, `SecurityContextHolderFilter`, `HeaderWriterFilter`, **`CorsFilter (5/17)`**,
  `CsrfFilter`, `LogoutFilter`, `UsernamePasswordAuthenticationFilter`, `DefaultResourcesFilter`, `DefaultLoginPageGeneratingFilter`,
  `DefaultLogoutPageGeneratingFilter`, `BasicAuthenticationFilter`, `RequestCacheAwareFilter`, `SecurityContextHolderAwareRequestFilter`,
  `AnonymousAuthenticationFilter`, `ExceptionTranslationFilter`, `AuthorizationFilter (17/17)` — the same `17` in the same order as the
  chain's own `Will secure any request with filters:` line (DEBUG, `DefaultSecurityFilterChain`, the chain `managementSecurityFilterChain` —
  Actuator's, unit 02's one chain). `FilterChainProxy` lines `144` over the six requests (`38 · 20 · 27 · 12 · 20 · 27`); `Invoking` lines
  `34 · 17 · 23 · 10 · 17 · 23` — a refused request walks the chain twice: its REQUEST and its ERROR dispatch. Every security line of each
  request is printed (level, logger, message). The refused POST wrote, in order: `Did not find a CSRF token in the [X-CSRF-TOKEN] request
  header` · `Did not find a CSRF token in the [_csrf] request parameter` · `Invalid CSRF token found for http://127.0.0.1:21420/customers` ·
  `Responding with 403 status code` · then `Securing GET /error` · … · `Using default entry point …BasicAuthenticationEntryPoint` — the 401
  the client saw is the ERROR dispatch's (S10.27). The handler: `(1)` `0`, `(2)` `1`, `(3)` `0`.
- **`leaks`** — **the failure receipt**, counted on the raw log before any mask (`822` lines, `225` at TRACE, `44` at DEBUG):
  - **session ids by shape** (an upper-case 32-hex run — Tomcat's id): **`13` occurrences of `2` distinct ids — the jar's `10` and the other
    session's `3`** (the anonymous request's own session, created when the request cache saved its ERROR dispatch); by form: `HttpSession <32 hex>`
    `5` (TRACE, `HttpSessionSecurityContextRepository`), `SessionId=<32 hex>` `8` (TRACE `7` — `AnonymousAuthenticationFilter`,
    `ExceptionTranslationFilter`; **DEBUG `1` — `BasicAuthenticationFilter`**); the jar's id by value `10` on `10` lines (4 loggers). Control:
    one planted `Created HttpSession <fresh 32-hex>` line → `14` of `3`; near misses (the masked forms, a lower-case md5, a 31- and a
    33-character run) → `13` of `2`.
  - the generated password `1` — Boot's own message (`UserDetailsServiceAutoConfiguration`, its continuation line), elsewhere `0` (control `2`,
    near miss `1`); the Basic header's base64 `0` · the CSRF token `0` · the shutdown token `0` (each control `1`, near miss `0`) — all three
    were on the wire in this run (requests 2-5).
  - **Deterministic by the request list:** the six requests create exactly two sessions; both counts are hashed (equal over the three runs).
- **`filters`** — the servlet filters as registered (the harness bean `ProbeBase`: `ServletContextInitializerBeans`, Boot's order), the TRACE
  JVM: `9` — `characterEncodingFilter` (`-2147483648`), `webMvcObservationFilter`, **`formContentFilter -9900`**, **`requestContextFilter -105`**,
  **`springSecurityFilterChain -100`** (a `DelegatingFilterProxyRegistrationBean`), **`rateLimitFilter -95`** (`/api/v1/*`),
  **`idempotencyKeyFilter -90`** (`/customers`, `/api/v1/customers/*`), **`apiEtagFilter -80`** (`/api/v1/*`), `resourceUrlEncodingFilter`
  (`2147483647`). TiffinBox's own filters in its sources: `3` (`ConditionalGets`, `IdempotencyKeyFilter`, `RateLimitFilter` — Course 9's),
  `ORDER` constants `-80` / `-90` / `-95`. **A resolving filter: none** (`*Resolv*` classes `0`, registered names `0`) — C10-11.
- **`course9`** — Course 9's share, one DEBUG JVM on `21421` (unit 02's level): the key stored signed in (Boot's user + the session's token)
  → `201`, the handler ran `1`; **replayed anonymously with an anonymous session's token → `401`, `WWW-Authenticate`, no stored answer, the
  handler `0`** — the decisions: anonymous context, the Basic entry point, on REQUEST and ERROR (authorization refused it); **replayed with no
  token → `401`** — `Invalid CSRF token found` + `Responding with 403` on REQUEST, the entry point on ERROR (CSRF refused it). Never the key
  filter: the chain is at `-100`, the key filter at `-90`. C10-17 (U03's share): `GET /api/v1/customers/Ravi` signed in → `200` with
  `ETag: "v0"` beside `Cache-Control: no-cache, no-store, max-age=0, must-revalidate`; again with `If-None-Match` → `304`, `ETag: "v0"`.
  **Which component wrote which header, and when: unmeasured here — U39 decides it** (said in the capture).
- **`encodeurl`** — `DisableEncodeUrlFilter (1/17)` (the `trace` run); Course 6's `server.servlet.session.tracking-modes: cookie` beside it;
  anonymous `GET /dashboard` (`text/html`) → `302`, `Location: http://127.0.0.1:<port>/login`, one `Set-Cookie: JSESSIONID`; `GET /login` →
  `200`, one `Set-Cookie`, form `action="/login"`; `;jsessionid=` in those headers and bodies: `0`.
- **`exercise`**, **`plants`** — below.

## The exercise

> Your turn: print the chain with CORS switched off and count the filters again.

`14` words (`exercise`). `exercise/check.sh JARDIR PORT RUNDIR [CHAIN.java]`, under bash and `zsh -f`, on `127.0.0.1:21428`
(`DefaultSecurityFilterChain` at DEBUG; the "Will secure" line read):
- **broken** (as shipped: no chain declared — the default): `17` filters, `CorsFilter at 5`, `CsrfFilter at 6` → `FAIL: 17 filters, CorsFilter at
  5 - CORS is still on`, exit `1`;
- **the solution** (`exercise/solution/ExerciseChain.java`: form login + Basic + `http.cors(c -> c.disable())`): `16`, `CorsFilter absent`,
  `CsrfFilter at 5` → `PASS`, exit `0`;
- **refused** (S10.35's plausible wrong solution, `exercise/refused/ExerciseChain.java`: `http.csrf(c -> c.disable())`): `15`, `CorsFilter
  absent`, `CsrfFilter absent` → `FAIL: CorsFilter is gone, but so is CsrfFilter - switch off CORS only`, exit `1`.
Each asks `GET /customers` anonymously (`401` in all three) and stops by SIGTERM (exit `143`).

## Hygiene (S10.5, S10.6, S10.21, S10.25)

Boot's generated password read off its own line into a 600 file and handed to curl on standard input (`-K -`) or from a 600 `.rc` file; the
jar, the CSRF header and the shutdown-token header each a 600 file (`-H @file`); the shutdown token generated per JVM (`openssl rand -hex 16`,
a config-tree file). No value on a command line. Every capture masked (gate v3's shapes + the run's own values) and scanned by
`harness/gate03.py scan` before publishing; the gate's five plants refused and its near miss passed (`plants`); chk03's `7` plants refused
(`plants`). The raw log and the secrets deleted at exit (above).

## The folders, the harness and the ports

`receipts.sh` (modes `all`, `publish`, `exercise`) · `harness/lib03.sh` (ported from `c10-unit02/harness/lib02.sh`: JVMs under `env -i`,
SIGTERM stop, the CSRF token into a 600 header file, the per-dispatch decisions) · `harness/chk03.py` (a check and a plant per capture; `leaks`
— counts only; `trace` — the labelled view; `filters`; `vol` masks object identity hashes) · `harness/gate03.py` + `secrets10.py` (gate v3,
md5-pinned) · `harness/src/c10probe/ProbeBase.java` (unit 02's copy: the handler witness, the servlet filters in order). Ports: `21420` the
TRACE JVM · `21421` the Course 9 / encode-url JVM · `21428` the exercise · `21429` never bound. `.m2-demo/` (a `cp -c` clone of
`m2-seed-c10-s1`) and `.harness/` are git-ignored.

## What differed from the brief

- The brief's counts were the probe's run (another request list): jar `9` + others `3`, `137` FilterChainProxy lines. This receipt's list —
  the three requests + the token's fetch, a write with the token and the shutdown token's POST (so all three values meet the log) — gives jar
  `10` + other `3` (`13` of `2` ids) and `144`. The password count stays `1`, the other three `0`.
- The shutdown token is sent without a CSRF token (→ `401`, U02's beat) and the JVM stops by SIGTERM (⚑3: SIGTERM at U02-U03); the probe stopped
  it with a signed-in token POST.
- Course 9's share and the encode-url beat run in a second JVM (`21421`, DEBUG), so the TRACE run's counts stay the six requests' own.
- DEBUG's `SessionId=` is counted in the TRACE log (TRACE includes DEBUG): `1` line at DEBUG, by `BasicAuthenticationFilter`.
- The exercise's solution declares only the filter-shaping lines of unit 04's probe chain (form login, Basic, `cors(c -> c.disable())`); its
  rules and users stay unit 04's. Measured beside it (`C10/_research/ev03-2026-11-30/omit-run.txt`, not shipped): the same chain with **no**
  `cors` line also prints `16`, no `CorsFilter` — a declared chain has a `CorsFilter` only when it asks for one; the default chain has it.

## For RED / BLUE S1-scripts — the values the video may say

`17` filters, `DisableEncodeUrlFilter` first, `CorsFilter` 5th, `AuthorizationFilter` last — from the log's own `(n/17)` lines · a refused
request walks the chain twice (REQUEST, then ERROR) · the refused POST's five lines (above) · the chain at `-100`, Course 9's limiter `-95`, key
`-90`, ETag filter `-80` · the anonymous replay refused by CSRF (no token) or by authorization (an anonymous token), never by the key filter ·
`ETag "v0"` beside `no-store`, and its `304` — the mechanism unmeasured (U39) · no `;jsessionid=` · TiffinBox has no resolving filter · the
TRACE log held **`13` session-id occurrences of `2` sessions — `10` of the jar's, `3` of another's**; password `1` (Boot's own line), Basic
header, CSRF token, shutdown token `0`. Never voiced: durations, `Started … in`, any session id.
