# c10-unit04 — *SecurityFilterChain and the Lambda DSL*

Course 10 (*Spring Security — complete*), Section 1's unit `04`. **An anchor change** (S10.8): `before/` is a frozen copy of unit 02's
`after` (`132 8b6e739e…` — the `tests` capture prints it equal to `../c10-unit02/after`), `after/` a frozen copy of `../c10-tiffinbox` after
this unit (`135 e91f4d3f…`, printed equal). Built after units 02, 01 and 03 (EVIDENCE BATCHES 02 → 01 → 03 → 04).

The hook, as the brief gives it (its numbers are the `gone` capture's: four old-style classes, each exit 1, on Spring Security 7.1.3):

> Four lines of Spring Security's old style. The compiler on the version this course pins, 7.1.3, rejects every one.

Every number in this README is printed by `./receipts.sh` into the capture named beside it (`.r-<name>.out`, git-ignored, rebuilt by every
run; its md5 in `receipts.md5`). Nothing here is typed from the brief: where the brief's number and the run's differ, the README says the run's.

## Runs of record

Three runs, each ending `== every capture = published (17 lines)` (the two tree hashes + 15 captures), each log through
`~/.venvs/slides2video/bin/python ~/Desktop/PromptVidya-Automation/check_unit10.py 04 --runlog LOG`. The secrets gate ran over every capture
through `harness/gate04.py` (`secrets10.py` md5-pinned `32cb6364…` = `_builders/secrets10.py`). Every build offline (`Downloading lines 0`).

<!-- runs: begin -->
| run | how | result | load at start | load at end |
|---|---|---|---|---|
| run1-bash32 | `./receipts.sh publish` (macOS's bash 3.2.57; fresh `.harness`), wrote `receipts.md5` | exit 0, every capture = published (17) | `2.85 3.41 3.05` | `3.57 3.42 3.18` |
| run2-bash53 | `/opt/homebrew/bin/bash receipts.sh` (bash 5.3.9) | exit 0, every capture = published (17) | `3.57 3.42 3.18` | `4.35 4.98 4.09` |
| run3-sealed | a fresh `git clone` of the repository with this change applied, in a path with a space (`sealed clone/`), no `.m2-demo` (re-cloned from the seed by the receipt), `./receipts.sh` | exit 0, every capture = published (17) | `4.35 4.98 4.09` | `3.28 4.16 4.01` |
<!-- runs: end -->

Five earlier sets are superseded (their logs filed under `_research/ev04-2026-11-30/` — sets 1-4 in `superseded*/`, set 5 at the top): set 1's runs 2 and 3 differed from
run 1 in `asha` and `ravi` only — the signed-in census printed per-start values (the bill link's `sig` / `expires`, the ETags of the bill
link and the order list, a billing run's random id); the census now masks them as the API surface does (S10.26). Set 2's run 1 stopped at
`start`: ProbeBase prints the servlet filters after Boot's Started line, and the capture read the log too early; it now waits for them. Set 3 was stopped after its run 1 (green): the `tests` capture's first
failure message of tree A's classes carried a JVM identity hash (`WebMergedContextConfiguration@…`), which differs per run; chk04's
surefire reader now masks it (`@<hash>`). Set 4's run 1 stopped at `tests`: that mask's first form was a Python syntax error (chk04 refused the capture); fixed. Set 5 (EV04's last, 2026-12-01 00:22-00:55) ended with 15 of 17 lines equal: `asha` and `ravi` still differed. LANE
EV04-FINISH (2026-12-01) read the differing lines of two runs' captures (not their hashes) and found four per-start values the census printed
only when signed in (anonymously those requests answer 401): (1) **the CSRF field of TiffinBox's own forms** (`/customers/new` for both users,
Ravi's re-rendered form): Thymeleaf writes `type="hidden" name="_csrf" value=…` — attribute order type, name, value — and the census's mask
knew only Spring Security's login-page order (name, type, value), so the body hash carried the per-render token; (2) **the Whitelabel page's
`<div id='created'>` timestamp** (Ravi's `GET /dashboard` as `text/html`, 403); (3) **`/actuator/prometheus`'s samples** (Asha; uptime,
memory and timers — its size moved with them, 62719 vs 62092 B); (4) **Actuator's JSON order** (`/actuator/mappings`, Asha: member order, as
EV01-EV03 measured, and the order of the dispatcher servlet's 46 rows — the same rows, order only). None is a behavioural difference (statuses, headers and every other body equal). Settled by shape
(S10.25) in the census: the field mask takes either attribute order; the timestamp → `<created>`; Prometheus → its metric families (the
`# TYPE` lines, sorted; size → `<per-start-size>`; the `jvm_gc_*` families left out — `jvm_gc_concurrent_phase_time_seconds` was there in one
start and not the next: it follows the collector, not the requests); Actuator's JSON → members sorted and the dispatcher rows sorted, every
other list in its order (`harness/canon04.py`). Each has a planted control in
the `plants` capture (`canon04.py selftest`, 13 controls: a changed member value, a removed member, reordered servlet filters, a changed
dispatcher row, an added family, a changed family type and another hidden field are each still seen — DIFFERENT), checked by chk04. The same reading found why set 5's run 2 differed in `tests`: chk04 cut
a failure message at 110 characters before masking the identity hash (4-8 hex digits), so the cut moved; it now masks, then cuts.

## The change, file by file (`tests` capture: `git diff --no-index --numstat before after`)

3 new, 7 changed, 0 removed · +117 / −23 lines; without this folder's README card: **9 files +100 / −23**.
- **new** `tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity.java` +55: one `@Configuration` — the `SecurityFilterChain`
  bean `tiffinBoxChain` in the lambda DSL (`dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()`; health, `/login`, static resources
  open; `POST /shutdown`, `/revenue`, `/kitchen`, `/dashboard`, `/actuator/**` → `hasAuthority("OWNER")`; `anyRequest().authenticated()`;
  form login + HTTP Basic; no `csrf(` line — CSRF on; no `cors(` line) and the `UserDetailsService` bean `tiffinBoxUsers`: an
  `InMemoryUserDetailsManager` with `Asha` (`OWNER`) and `Ravi` (`CUSTOMER`), passwords from `${tiffinbox.users.asha}` /
  `${tiffinbox.users.ravi}` (the config tree's `secrets/tiffinbox/users/asha|ravi`), encoded by `PasswordEncoderFactories`' delegating
  encoder (`{bcrypt}`). The `tests` capture's source line: SecurityFilterChain beans 1 · the ERROR rule 1 · `csrf(` 0 · `cors(` 0 · a password
  or hash in the tree's YAML/properties/Java 0 files.
- **new** `src/test/java/.../TestUsers.java` +33 (an `EnvironmentPostProcessor`, test scope: both passwords generated once per test JVM
  with `SecureRandom`, added to every test context's environment) and **new** `src/test/resources/META-INF/spring.factories` +2 (names it).
- **changed** `SignedIn.java` +3 / −5 (signs in as Asha with `TestUsers.ASHA`, no longer Boot's `user` off `SecurityProperties`);
  `FullStackTest` +3 / −5 (its three `setBasicAuth` calls: Asha); `CustomerPatchesTest`, `CustomerReadsTest`, `IdempotencyKeyTest`,
  `FeedTest` +1 / −3 or −4 each (the `SecurityProperties` field and import gone; `new SignedIn(port)`); `README.md` +17 (unit 04's card).
- **`BOOT-INF/lib` 172 = 172**, lines different 0 — the change adds no jar (`tests`).

## The captures — what each one shows

- **`tests`** — the trees and their builds (`mvn -o clean package`, test failures recorded): `before/` web 95 / 0, client 6 / 0 · **A** =
  `before/` + `TiffinBoxSecurity.java` alone (tests unedited): web **77 errors in 18 classes** (every `@SpringBootTest` context fails —
  filed measurement `_research/ev04-2026-11-30/a-cause.txt`: 18 × `Could not resolve placeholder 'tiffinbox.users.asha'`; the
  `@WebMvcTest` slice, 15 tests, stays green — it does not load `TiffinBoxSecurity`), client 6 / 0 · **after/** web **95 / 0**, client
  **6 / 0** · **P** = after/ minus `SignedIn`'s CSRF-header line (R.605's plant): **23 red** (CustomerPatchesTest 13, CustomerReadsTest 2,
  FeedTest 1, IdempotencyKeyTest 7 — "expected: 201 but was: **403**": the ERROR rule makes the CSRF refusal read 403 here, where unit 02's
  plant read 401) · R.605's grep over 38 test sources: 0 lines · `verify` on after/: exit 0, **95 · 14 ITs · 6**, the ITs' own binding lines
  127.0.0.1:21890-21894, Testcontainers left 0, volumes 315 → 315, images 9 → 9.
- **`gone`** — javac against after/'s `BOOT-INF/lib` (Spring Security 7.1.3), the S1 probe's five sources byte for byte (`harness/gone/`,
  md5s = the probe's `MD5SUMS`): `Gone1` (`extends WebSecurityConfigurerAdapter`) exit 1, 2 errors, "symbol: class
  WebSecurityConfigurerAdapter" · `Gone2` (`csrf(c -> c.and())`) exit 1, 1 error, "method and()", location `CsrfConfigurer<HttpSecurity>` ·
  `Gone3` (`authorizeRequests`) exit 1, 1 error, "method authorizeRequests(…)", location `HttpSecurity` · `Gone4` (`new AntPathRequestMatcher`)
  exit 1, 2 errors, "class AntPathRequestMatcher", location package `…web.util.matcher` · **the control** (`authorizeHttpRequests` +
  `PathPatternRequestMatcher`) exit 0. In the config and web jars: `WebSecurityConfigurerAdapter`, `AntPathRequestMatcher.class`,
  `ExpressionUrlAuthorizationConfigurer` 0 each, the controls present. The "why" (6.5's *Preparing for 7.0* pages) is the brief's citation —
  no page was read for this unit.
- **`start`** — after/ with `--debug`: **the generated-password line 0** (Boot's user backed off); the users' two config-tree files mode 600;
  **one chain, 16 filters, no `CorsFilter`, `CsrfFilter` kept** (the "Will secure" line printed); the condition report:
  `ManagementWebSecurityAutoConfiguration` and `…SecurityFilterChainConfiguration` **Did not match** — "found beans of type
  '…SecurityFilterChain' tiffinBoxChain"; `UserDetailsServiceAutoConfiguration` **Did not match** — "found beans of type
  '…UserDetailsService' tiffinBoxUsers"; the chain's servlet filter at −100. A start with **no users' files**: Started 0, "Could not resolve
  placeholder 'tiffinbox.users.asha'".
- **`anon`, `asha`, `ravi`, `tally`** — the S1 probe's 42-request census on after/ in one JVM, anonymous, then as Asha, then as Ravi (each
  through `CURL_HOME`'s `.curlrc`: user, agent, a 600 jar, the CSRF header — BLUE's `u04r.sh` order): **anonymous 24 × 401 / 9 × 403 /
  4 × 200 / 3 × 302 / 1 × 304 / 1 × 413** = BLUE's; the 9 × 403 are the 9 write requests (8 write handlers), each `Invalid CSRF` and Boot's
  JSON body; `Location` `http://127.0.0.1:<port>/login`; the anonymous preflight 401. **Asha 27 × 200** (3 × 201, 1 × 202, 2 × 302, 1 × 304,
  1 × 400, **1 × 403**, 3 × 404, **1 × 410**, 1 × 413, 1 × 500). **Ravi 8 × 403 and 2 × 201** — Ravi's whole tally = BLUE's.
  **The measured difference from the brief's Numbers:** Asha's `GET /customers/Ravi` is **410** here (BLUE: 403) — BLUE measured the S1
  probe's chain, which carries the ownership probe rule; the anchor does not (see *What differed*). Asha's 1 × 403 is `POST /shutdown` without
  the token (TiffinBox's own 403).
- **`dispatch`** — S10.27's pairs, each with its REQUEST and ERROR lines. **Shipped chain:** anonymous write **403** (`Invalid CSRF`,
  `AccessDeniedHandlerImpl`, then `BasicErrorController` on ERROR writes `{"status":403,…}`) · anonymous read **401** with Boot's body +
  `WWW-Authenticate: Basic` · direct `GET /error` anonymous 401 / Asha **500 `{"status":999,"error":"None"}`** · **Asha's write with no CSRF
  token 403** · Ravi `/revenue` 403 · Asha `/revenue` 200 · a wrong password 401 · Ravi `/customers/Ravi` 410 and `/customers/ravi` 410 (no
  ownership rule). **The loser (u04b), labelled:** the probe's `U04Chain --c10.error-permit=false` on before/'s jar — the anonymous write
  **401, empty body**; Asha's token-less write **401** (`Invalid CSRF` on REQUEST, read by the client as "not authenticated").
- **`ownership`** — **the probe rule, labelled, never the anchor's** (`U04Chain --c10.error-permit=true`, `#name == authentication.name`,
  on before/'s jar): Ravi → `/customers/Ravi` **410** (allowed; the route is retired), `/customers/ravi` **403** (the case), `/customers/Meera`
  403; Asha → `/customers/Ravi` 403.
- **`cors`** — shipped (no `cors` line): 16 filters, no `CorsFilter`, the anonymous preflight **401** (the entry point, not a CORS refusal) ·
  **declared without a source** (labelled variant `--c10.cors=true`): 17 filters with `CorsFilter`, the preflight **200, empty, 0
  `Access-Control-*` headers**. Dropped as unused (U38's).
- **`shutdown`** — ⚑3 (B) on the shipped chain: **Ravi + token + CSRF 403** (`AccessDeniedHandlerImpl`, no CSRF line — authorization) ·
  **Asha + token, no CSRF 403** (`Invalid CSRF`) · the JVM still running. **⚑3 (A), the loser, labelled** (`--c10.shutdown-csrf-ignored=true`):
  Asha + token, no CSRF → **200** `{"stopping":true}`, the JVM stopped.
- **`seven`** — Course 5's seven requests (`c5-unit11/curlset.sh`, md5 `bfa34552…`, unedited) as Asha through the `.curlrc`: **md5
  `466c20ed7e0d5439cb052f32ce09de1b`** = the set-up's, 0 moved; 7 of 7 carry the `.curlrc`'s agent; the seven's `POST /shutdown` stops the JVM.
- **`surfaces`** — signed in, each surface in a fresh JVM: before/ (unit 02's tree) as Boot's `user`, after/ as Asha. **The old surface
  `5f6f4a60…` (13) = before/'s, 0 lines different; the pages `/customers/new` 979 B `92d92b94…` (1 `_csrf` field, masked) and `/dashboard`
  1022 B `1073b51d…` = before/'s; Course 9's API surface `b68ff1b3…` on 21430 and 21432 (two starts, two ports, R.597) = before/'s on
  21436.** Nothing a signed-in owner sees moved with the chain.
- **`exercise`** — below. **`plants`** — the gate's 5 plants refused and its near miss passed; chk04's 14 plants each refused; canon04's 13 controls (7 planted differences each still seen).

## The exercise

"Your turn: this chain uses authorizeRequests and will not compile on the pin. Rewrite it with authorizeHttpRequests." (17 words, the
brief's). `exercise/ExerciseChain.java` (broken) → javac **exit 1**, "method authorizeRequests(…)"; `solution/ExerciseChain.java` → javac
exit 0, **anonymous 401, signed in 200, PASS**; `refused/ExerciseChain.java` (`anyRequest().permitAll()`, S10.35) → javac exit 0, anonymous
**200**, refused by name ("the chain lets everyone in (permitAll)"). Each under bash and `zsh -f` (`exercise` capture). The chain runs on
unit 02's tree (no chain of its own), signed in as Boot's generated user.

## Hygiene (S10.5, S10.6, S10.21, S10.25)

Every JVM gets its shutdown token and Asha's and Ravi's passwords generated per run (`openssl rand -hex 16`) into its own config tree under
the git-ignored `.harness/run/<label>/secrets/` (600, directories 700); `c10-tiffinbox/secrets/` is git-ignored (`tests` capture prints all
three `check-ignore` answers). Credentials reach curl on standard input or in a 600 `.curlrc` (`CURL_HOME` exported only inside the subshell
that runs a surface, ⚑2), never on a command line. The tests' passwords exist only in the test JVM's memory. No password, bcrypt hash of a
live password, session id, CSRF value or token is in any capture: every capture is masked by shape (gate v3's masks + the run's own values
→ `<secret>`) and scanned by gate v3 before it is published; the run's secrets are deleted at exit (and on an interrupt).

## The folders, the harness and the ports

`before/`, `after/` (frozen trees) · `receipts.sh` (modes `all`, `publish`, `exercise`; `dev` reuses the tests capture, never a run of record)
· `harness/`: `lib04.sh` (unit 02's `lib02.sh` + the users), `chk04.py` (a check and a plant per capture), `gate04.py` + `secrets10.py`
(gate v3), `canon04.py` (the signed-in census's per-start bodies by shape, with its controls), `tree04.py`, `gone/` (the probe's five sources), `src/c10probe/ProbeBase.java` (unit 02's) and `U04Chain.java` (the S1 probe's,
md5 `8243bbc6…` = its `MD5SUMS`; used only for the labelled variants, always on before/'s jar) · `exercise/`. Ports: 21430 after/ · 21432
after/'s second API start · 21433 the labelled variants · 21436 before/ · 21438 the exercise · 21439 never bound (the census's foreign
Origin); the anchor's ITs 21890-21894 during `verify`. 21431 (PostgreSQL) unused.

## What differed from the brief

1. **The ownership rule is the probe's, not the anchor's.** The brief calls it "a probe rule"; BLUE's Numbers were measured on the probe's
   `U04Chain`, which carries it. Shipped on `GET /customers/{name}` (a retired route, 410) it turned Course 9's `CustomerReadsTest`
   ("the old address answers 410") red for the owner (measured: 1 failure, 403); the anchor ships without it and the `ownership` beat runs
   it as a labelled variant. Effect on the Numbers: Asha's `/customers/Ravi` 410 (BLUE 403) — anonymous and Ravi unchanged.
2. **No `cors` line** (the probe's chain: `cors(c -> c.disable())`): EV03 measured a declared chain without one has 16 filters and no
   `CorsFilter`; the `start` and `cors` captures re-measure it on the anchor.
3. **The chain bean is `tiffinBoxChain`** (the brief quotes the probe's `probeChain` in the condition report line).
4. **The tests sign in as Asha** through a test-scope `EnvironmentPostProcessor` — 9 files +100 / −23 in all (the brief did not size it).
5. **No PostgreSQL** (21431 unused: no beat needs a store). **The problem-detail pair** (CARRIED to U04's receipt) **not measured** — carried on.
6. **The exercise runs on unit 02's tree**, signed in as Boot's user (the anchor's own chain would be a second chain for any request).

## For RED / BLUE S1-scripts — the values the video may say

Hook as the brief. Gloss: **an authority** ("a name the user holds — OWNER, CUSTOMER — that a rule asks for"). Say "16 filters", "of 42
anonymous requests 24 answer 401 and 9 answer 403 — the 9 writes, refused by CSRF", "Asha: 27 of 42 answer 200", "Ravi: 8 refused with
403", "the seven as Asha: 0 moved", "Boot's generated password: gone". Never "every endpoint 401"; never "a 401 on a write is CSRF's" for
U04's chain (that is Boot's default's, units 02-03); a 403 on Asha's write is CSRF's, a 403 for Ravi on `/revenue` is the authority's — say
which. The ownership rule only as "a probe rule, not shipped". The CORS line: "the chain we declare has no CorsFilter — so a preflight is
just an anonymous request: 401".
