# Course 10 · Unit 41 — Testing Security (`41-testing-security`) (ANCHOR CHANGE on unit 40's after: tests only)

**An ANCHOR CHANGE, tests only (⚑S7-1).** `c10-tiffinbox` gains ONE test file,
`tiffinbox-web/src/test/java/com/tiffinbox/web/SecurityTestToolkitTest.java` (11 tests, each asserting). No main-source line, no migration,
no other file (`.r-build.out:5`, `.r-build.out:3`, `.r-build.out:4`). `before/` = unit 40's `after`
(= `../c10-unit40/after` byte for byte, tree `626998ee`) and `after/` = the edited `c10-tiffinbox` byte for byte (`.r-build.out:1`).
The anchor README is unchanged: the stale-pin hunt (BLOCK (7)) found no live reader of the old count.
The new class's tests, in file order: `.r-build.out:7`.

**The harness** (`harness/`, first line of its README: "HARNESS — a test TiffinBox does not ship: MockMvc built WITHOUT the security chain") is
the S7 probe's `ProbeS7SecurityTest` cut to its H1 / H2 rows, plus an ASSERTING H1 test (BLOCK (5)) and a print of `jwt()`'s default
Authentication (BLOCK (6)). It is run on a scratch copy of `after/` plus that one file — never TiffinBox's own test.

## Runs of record — `receipts.sh` (×3, md5-equal)

`bash c10-unit41/receipts.sh` writes `.r-build.out` (trees, the diff of record, the `SCOPE_` check, the per-runner counts and the idiom counts on
`after/` and `before/`, each counter with its plant), `.r-core.out` (the anchor's new class alone on `after/`; the harness class on its copy:
run A without the chain property, run B with `-Dunit41.chain=on`), `.r-exercise.out` (bash AND `zsh -f`), `.r-scan.out`, `.r-chk.out`; md5s in
`receipts.md5`. Run ×3: bash 3.2, bash 5, and bash 3.2 in a sealed sparse `git clone --shared` in a path with a space — md5-equal (lane
research `rec1-bash32.txt`, `rec2-bash5.txt`, `rec3-sealed.txt`; compared in `gate41.txt`). MockMvc binds no port; this unit starts no
server (band 21800-21809 unused; `verify` uses the ITs' own containers). Offline over `m2-seed-c10-s5b`, Downloading 0 in every Maven log.

## BLOCK ev41 — what each item measured (the brief's numbering, (4) first)

- **(4) each test's plant, run once, red on its own line** (`harness/plants41.sh`; the plant = the pair's own measured control, ⚑S7-1):
  - H2 — `.apply(springSecurity())` dropped from its own MockMvc: research `plants41.txt:5`
  - C1 — `.with(csrf())` ADDED: research `plants41.txt:28`
  - C2 — `.with(csrf())` dropped: research `plants41.txt:42`
  - U1 — `.authorities(owner())` added to `user("asha")`: research `plants41.txt:59`
  - U2 — `.authorities(owner())` dropped: research `plants41.txt:75`
  - J1 — `.authorities(owner())` added to `jwt()`: research `plants41.txt:81`
  - J2 — dropped: research `plants41.txt:97`
  - O1 — `.authorities(owner())` added to `oidcLogin()`: research `plants41.txt:115`
  - O2 — dropped: research `plants41.txt:131`
  - W1 — `@WithMockUser` → `@WithMockUser(authorities = "OWNER")`: research `plants41.txt:143`
  - W2 — the reverse: research `plants41.txt:159`
  - control (the class as shipped): research `plants41.txt:168`
  Each plant reddened its own test and no neighbour: every plant run reads 1 RED and 10 pass, the control 0 RED and 11 pass (the per-case lines of research `plants41.txt`). No test was redesigned or dropped. `SCOPE_` in the shipped class: `.r-build.out:9`; its plant (the probe tree's own
  comment line appended to a temp copy) hits: `.r-build.out:10`.
- **(1) the new class on the edited anchor ×3:** r1 / r2 / r3 each 11 tests, 0 failures, 0 errors (research research `run41-r1.txt:7`,
  research `run41-r2.txt:7`, research `run41-r3.txt:7`); r1 = r2 = r3 by the probe's `cmp3.sh`: research `cmp3-41.txt:1`. In the receipts: `.r-core.out:4`.
- **(2) `verify` WITH the ITs ×3** (`harness/verify41.sh`, Docker, the ITs' containers; exit 0, Downloading 0; per runner as each run's
  own log prints it — web `default-test`, the `*IT` run `container-tests`, client, issuer):
  v1: research `verify41-v1.txt:4` · research `verify41-v1.txt:6`
  v2: research `verify41-v2.txt:4` · research `verify41-v2.txt:6`
  v3: RED, not on a test of this unit — `ElasticsearchIT`'s container did not start in time ("Timed out waiting for log output", the
  testcontainers wait; 1-min load ≈ 20-22 from other lanes): research `verify41-v3.txt:3`, research `verify41-v3-cause.txt:2`; every
  `default-test` class green in it (research `verify41-v3.txt:4`). Re-taken as v4, nothing changed:
  v4: research `verify41-v4.txt:4` · research `verify41-v4.txt:6`
  So `verify` WITH the ITs is green ×3 as v1 / v2 / v4.
  The Flyway history pins did not move (no migration): research `verify41-v1.txt:5`.
- **(3) every FORECAST replaced by a printed number** — two sources, the test trees' SOURCE (`count41.sh`, `grep41.sh`) and the surefire
  REPORTS (`rep41.sh` over `verify` v1's copy, and each `verify` log):

  | the brief's FORECAST | printed on the edited tree (source: count41 classes / `@Test` lines; grep41 USE = `.with(NAME(` uses, `files` = classes) | printed from the reports (verify's per-runner line; rep41: classes with a report / tests they ran) | held? |
  |---|---|---|---|
  | web default-test classes 50 → 51, tests 180 → 191 | `.r-build.out:13` | research `verify41-v1.txt:8` | HELD |
  | ITs unchanged 6 / 15 | same line | v1's per-module line (above) | HELD |
  | client 6 / issuer 2 | `.r-build.out:14`, `.r-build.out:15` | research `verify41-v1.txt:9`, research `verify41-v1.txt:10` | HELD |
  | `.with(user(` uses 1 → 5 | `.r-build.out:30` | research `verify41-v1.txt:12` | HELD |
  | `.with(jwt(` 0 → 2 | `.r-build.out:33` | research `verify41-v1.txt:16` | HELD |
  | `.with(oidcLogin(` 0 → 2 | `.r-build.out:34` | research `verify41-v1.txt:17` | HELD |
  | `.with(csrf(` 7 → 8 | `.r-build.out:32` | research `verify41-v1.txt:14` | HELD |
  | `apply(springSecurity())` classes 7 → 8 | `.r-build.out:29` | research `verify41-v1.txt:18` | HELD |
  | `@WithMockUser` classes 1 → 2 | `.r-build.out:27` | research `verify41-v1.txt:11` | HELD |

  The two sources count different things for the uses and agree where they overlap: grep41 counts USES (5 `.with(user(` calls), rep41 counts the
  CLASSES that hold one and ran (2: `DefaultLogoutTest`, `SecurityTestToolkitTest`) — no disagreement. The uses are counted as `.with(NAME(` (grep41's USE lines); a bare `user(` count includes `SignedIn.user()` (the brief's hazard): on
  `after/` the bare count reads `.r-build.out:28` while the USE count reads 5; the plant (a `SignedIn.user()` line added) moves the
  bare count by one and the USE count not at all (`.r-build.out:45` then the next lines). The counters' own plants:
  `.r-build.out:23` (count41 +1 / +1).
- **(5) an ASSERTING harness test** (`Unit41HarnessTest.h1Asserting`: 200 AND `$[0].name`, nobody signed in) — green without the chain, red
  with it, ×3: run A r1 / r2 / r3 research `harness-off-r1.txt:8`, research `harness-off-r2.txt:8`, research `harness-off-r3.txt:8`;
  run B (`-Dunit41.chain=on`, the one thing changed) r1 / r2 / r3 research `harness-on-r1.txt:27`, research `harness-on-r2.txt:27`,
  research `harness-on-r3.txt:27`. In the receipts: `.r-core.out:21` and `.r-core.out:53`.
- **(6) `jwt()`'s default authorities, printed:** `.r-core.out:28` (×3 in research: research `harness-off-r1.txt:15`,
  research `harness-off-r2.txt:15`, research `harness-off-r3.txt:15`).
- **(7) the stale-pin hunt** (lane research `stale41.txt`, its plant `stale41-plant.txt`; a first version that used `grep -P` printed 0 lines
  for the builders / decks whatever they held — its plant did not hit — filed as `stale41-v0-*`, replaced by perl). `\b180\b` in D's `c10-*` READMEs / receipts / checks (trees aside): 12 lines (research `stale41.txt:15`), every one HISTORY or not a count: `c10-unit40/README.md:37` (unit 40's own `verify` receipt, "web 180", true on its tree — left alone), `c10-tiffinbox/README.md:1895` (a rule id R.180), `c10-unit08/README.md:15` (+180 lines), eight `seq 1 180` loops in units 20-28's `lib*.sh`, `c10-unit35/harness/chk35.py:67` (a bill of 180). In `_builders/*.py` and `scripts-and-decks/**` (text files): 3 lines (research `stale41.txt:20`) — `s1008.py:372` (a line index), unit 35's slides and their backup (Meera's bill 180). The 50-classes figure and "50 / 180": 0 lines anywhere. Live readers this commit must move: NONE — so `c10-tiffinbox/README.md` is not edited (it states no live web test count). The plant hits each pattern (research `stale41-plant.txt:20`).
- **(8) S10.23:** the dated advisory read of 2026-12-08 stands (`_research/advisory-2026-12-08/advisory/advisory-read-2026-12-08.txt`;
  expires 2026-12-16). This unit names no advisory.
- **(9) the scan:** the fixed `scan.sh` (the S6B probe's, cmp-equal to unit 40's) HIT a planted value WITHOUT a final newline (exit 1) before
  its CLEAN was trusted (research research `scanplant41.txt:2`); over the shipped captures + this README: `.r-scan.out:6`. The
  secrets-v4 shape gate with S4-a v2 and the hand rules over the captures + READMEs: research `gate41.txt` (its plant FAILS it).

**Probe vs today** (research `compare41.txt`): every probe row the unit uses is the SAME today — the 11 pairs asserted by the anchor class pass r1 / r2 / r3 at the probe's status (research `compare41.txt:2` … research `compare41.txt:12`), and the harness's H1 / H2 print the probe's 200 / 401 Basic ×3 (research `compare41.txt:13`, research `compare41.txt:14`). No finding. Two probe rows have no counterpart here and are cited as the probe's: J3 (a real `Bearer` header on the default run → 401 Basic) and W0 (`@WithMockUser`'s principal `name=user authorities=[ROLE_USER]`), `run41-r1.txt` of the S7 probe. NEW beside the probe (not a difference): the asserting H1 test (5), `jwt()`'s default authorities (6), and `@WithMockUser` WITHOUT the chain answered 200 (the exercise's wrong-mockuser run — the probe had no such row, RED #1060).

## Notes for the script writer

Whose test each line is: **the harness's** (`Unit41HarnessTest`, a test TiffinBox does not ship, on a copy of `after/`) or **the anchor's**
(`SecurityTestToolkitTest` and the tests TiffinBox already carried). Every count below is the edited tree's, printed by a shipped command,
with its runner named — there is NO Failsafe: the anchor runs TWO Surefire executions, `default-test` (no `*IT`) and `container-tests`
(`*IT` only, Docker).

- **Hook (the harness's):** "This test asks TiffinBox for Asha's customer list with nobody signed in. TiffinBox answers two hundred." — on
  screen `.r-core.out:25` (MockMvc built without `springSecurity()`). One line later, one line changed
  (`.apply(springSecurity())`): `.r-core.out:27` — four-oh-one with HTTP Basic's challenge.
- **`nochain` (the harness's):** because BLOCK (5) is filed, the script MAY say the hole's test is GREEN: `h1Asserting` asserts two hundred AND
  the first customer's name in the answer, with nobody signed in, and passes without the chain (`.r-core.out:21`); the same test
  with the chain applied fails — "Status expected 200 but was 401" (`.r-core.out:53`). Say it as that: a green test that
  proves the wrong thing. "Reaches the handler" is available only as "the answer carries the first customer's name" (the body key the
  handler writes), nothing wider.
- **`chain` (the anchor's):** the anchor's own `apply(springSecurity())` classes are counted (`.r-build.out:29` — 8 with the new
  one); the `@WebMvcTest` slice's route to the chain (`@AutoConfigureMockMvc`'s `addFilters` default true, Boot's security customizer) is
  READ off the jars (the S7 probe's `javap41.txt`), NOT plant-proved here — say "read", never "measured".
- **`counts` (the anchor's, per runner):** web `default-test` 191 tests in 51 classes; `container-tests` (the `*IT` run) 15 in 6; client 6;
  issuer 2 — source `.r-build.out:13` and reports research `verify41-v1.txt:4`. Before this unit: 180 / 50
  (`.r-build.out:18`).
- **`csrf` (the anchor's):** C1 — signed in, POST /logout without the token → 403; C2 — the same with `csrf()` → 302 to `/login?logout`.
  Each test fails when its partner's one change is made (BLOCK (4) above: C1's plant ADDS the token, C2's drops it).
- **`user` (the anchor's):** U1 `user("asha")` → 403; U2 the same with the OWNER authority → 200.
- **`mockuser` (the anchor's + the jar):** `@WithMockUser`'s defaults READ off the jar: user / USER / password (the S7 probe's `javap41.txt:3-8`);
  seen at run time as `name=user authorities=[ROLE_USER]` — the probe's row (`run41-r1.txt`, W0), cited as the probe's. W1 → 403, W2
  (`authorities = "OWNER"`) → 200.
- **`jwt` (the anchor's):** J1 `jwt()` → 403, J2 with OWNER → 200, on the default run that has no `JwtDecoder` bean — cite the anchor's own
  `NoResourceServerByDefaultTest.java:21` (it asserts the bean list empty and is in the green 191). Say beside it: `jwt()` "tests the rules,
  not the token". `jwt()`'s default authorities ARE now printed (BLOCK (6), the harness's print, not an anchor test): `[SCOPE_read]` (`.r-core.out:28`) — nameable as "the harness printed SCOPE_read"; the anchor class itself carries no `SCOPE_` comment.
- **`oidc` (the anchor's):** O1 `oidcLogin()` → 403, O2 with OWNER → 200 — on a context with NO client registration (the default run); say so.
- **`decoder` (the anchor's, READ):** `ResourceServerJwtTest`'s two 401s (real port, real decoder) test the token; `jwt()` tests the rules.
  Both said, never merged. That test ran green in each `verify` (research `verify41-v1.txt:6`).
- **`added` (the anchor's):** the class `SecurityTestToolkitTest`, 11 tests; web `default-test` 180 → 191, 50 → 51 classes; `.with(user(` 1 → 5,
  `.with(jwt(` 0 → 2, `.with(oidcLogin(` 0 → 2, `.with(csrf(` 7 → 8, `apply(springSecurity())` classes 7 → 8, `@WithMockUser` classes 1 → 2 —
  every one PRINTED (BLOCK (3) table), none a forecast any more.
- **`next`:** the full toolkit is handed on by name: *Testing Spring Apps*, its *Security Tests in Depth*.
- **No duration word.** A test run's time is never a claim.

**Exercise card (23 words, `wc -w`):** "This test expects 401 for a stranger asking for TiffinBox's customers, and fails: it got 200. Fix the test, not the expected status."

Broken = `exercise/CustomersChainTest.java` (MockMvc without `springSecurity()`, asserts 401) → FAIL, "expected: 401 but was: 200"
(`.r-exercise.out:2`). Solution = `exercise/solution/` (`.apply(springSecurity())`) → PASS (`.r-exercise.out:3`). Wrong
solutions REFUSED BY NAME: the expected status changed to 200 (its run passes; the check refuses it, `.r-exercise.out:4`) and
`@WithMockUser` added (`.r-exercise.out:5` — the check's own run measured it: without the chain, `@WithMockUser` still gets 200, "expected: 401 but was: 200"; a FINDING beside the brief, which had no such row — voice it only as this exercise row). A planted near-miss (`springSecurity()` only in
a comment) FAILS (`.r-exercise.out:6`). The same five under `zsh -f`: `.r-exercise.out:7` … `.r-exercise.out:11`.
The check READS the class (comments stripped) AND RUNS it; broken ≠ solved by exit alone. In the receipts the bash pass runs each class; the `zsh -f` pass reads the same classes again and reuses the bash pass's run of the SAME bytes (md5-keyed, printed as "(the same bytes, run earlier in this folder)") — the shell difference under test is the check script's own reading and verdict.

## UNMEASURED (the brief's unit 41 bullets, minus what this lane measured)

- The `@WebMvcTest` slice's chain by a plant (read only, the S7 probe's `javap41.txt`).
- Why `oidcLogin()` needs no client registration here (measured that it does not; the reason is not read).
- MEASURED HERE (no longer unmeasured): the asserting H1 test (BLOCK (5)); each of the 11 plants (BLOCK (4)); `jwt()`'s default authorities (BLOCK (6)); `@WithMockUser` without the chain → 200 (the exercise's wrong-mockuser run).

## Stale / owed elsewhere

ev40's list (its README's "stale / owed elsewhere", carried: ev39's list, #982, RED #970's pins) · BLOCK (4) of ev39 / ev40: units 09 / 13 /
21's Chrome captures re-taken on the new tree (NOT this lane's) · the receipts / harness files of earlier units that compare their own
`after/` with `../c10-tiffinbox` byte for byte now read "no" (the class RED #970 named; each unit's own `after/` is untouched) · the
S7 brief's CARRIED list (setup-brief correction, OPEN ledger rows C10-14 / 16e / 23, the tools-lane `CVEID` strip) · `c10-unit40/README.md`
line 1's "Course 10's last unit" — FIXED in this commit (RED #1040), the only line of `c10-unit40/**` touched.
