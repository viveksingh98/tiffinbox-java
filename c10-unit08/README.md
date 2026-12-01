# c10-unit08 — *UserDetailsService and a Real User Table*

Course 10, Section 2's first anchor change. Asha and Ravi leave the in-memory store for a table in Course 7's migration folder: V8
makes `app_user`, Spring Data JPA reads it on every sign-in, the config tree still gives the first password — and the name is compared
exactly as the data spells it. `before/` is a frozen copy of `../c10-unit06/after` (unit 06's tree, 138 files `ecf743a8…`); `after/`
is `../c10-tiffinbox` after this unit (142 files `eb55087d…`). Every number below is printed by `./receipts.sh` into a `.r-*.out`
capture (git-ignored, re-made by every run; `receipts.md5` pins their md5s); the capture's name is given in brackets.

## The anchor change [`tests`]

BLUE C10-S2's seven-file edit set (`spring-security-complete/_research/s2-blue-2026-12-01/trees/u08b-vs-anchor.diff`), re-applied on
the anchor at `1f6350a` and re-measured 3/3 before anything else (`mvn -o clean verify`: web 104 / 0, ITs 14 / 0, client 6 / 0, three
times; 0 downloads; ITs on 127.0.0.1:21890-21894; volumes 315 → 315 — filed `_research/ev08-2026-12-01/remeasure-blue-set/`). Then
two edits that change no behaviour: the probe's `PROBE (C10 S2, U08 candidate)` comment labels read `Course 10, unit 08`, and
`TiffinBoxSecurity`'s javadoc paragraph on the users (two lines) now names the table. **4 new, 4 changed: +180 / −11; without the
README card 7 files +164 / −11** (BLUE's count +162 / −9; the difference is the two javadoc lines).

| file | | lines |
|---|---|---|
| `tiffinbox-core/.../db/migration/V8__app_user.sql` | new | +13 — `app_user` (`username` VARCHAR(60) the key, `password_hash` VARCHAR(100) NULL, `enabled`, `authority`, `customer_id` → `customer`); Asha OWNER; every seeded customer (Ravi, Meera, Sunil, Priya) CUSTOMER with its customer row; **no `password_hash` in any INSERT** |
| `tiffinbox-core/.../AppUserEntity.java`, `AppUserRepository.java` | new | +37, +9 — the row by JPA; `findByPasswordHashIsNull()` |
| `tiffinbox-web/.../TiffinBoxSecurity.java` | changed | +41 / −9 — the in-memory manager gone; a delegating `PasswordEncoder` bean; `TiffinBoxUsers` = `UserDetailsService` AND `UserDetailsPasswordService` over the table; the `ApplicationRunner` `passwordsFromConfigTree` |
| `tiffinbox-web/src/test/.../UsersTableTest.java` | new | +62 — 6 tests (below) |
| `CustomerEntityRepositoryIT`, `CustomerAggregatesIT` | changed | +1 / −1 each — their Flyway history pins list `8` (S10.48: a migration's IT pins are in its edit set) |
| `README.md` | changed | +16 — unit 08's card |

**S10.5 — no password and no hash committed.** `harness/tree08.py hashgrep` reads every file `git ls-files -co --exclude-standard`
lists under `c10-tiffinbox` (git grep's file list) for a stored-password VALUE — `{bcrypt}` / `{noop}` / `{sha256}`… followed by a
value, or `$2a$`/`$2b$`/`$2y$` + cost + salt characters: **142 files, 0 lines**. Its planted control: two planted lines caught, four
placeholder / prefix-only lines (`{bcrypt}$2a$10$<53>`, `startsWith("{bcrypt}$2a$10$")`, …) pass; and on a real tree, `c10-unit07`
(which shows its labelled demo hash) → 10 lines.

**The users, before → after (the AMENDMENT's ruling).** Before: `InMemoryUserDetailsManager` built from `tiffinbox.users.asha|ravi`
(the config tree `secrets/tiffinbox/users/asha|ravi`, git-ignored, 600). After: the rows of `app_user`; the same two config-tree files
are now the **first password** of a row with no hash — at start the runner stores `{bcrypt}` of `tiffinbox.users.<lower-case name>`
into each row whose `password_hash` is NULL, and never reads the file again for that row (measured on PostgreSQL, [`pg`]). Meera,
Sunil and Priya have rows and no file, so no hash: one customer login today. The config tree's import line, `TestUsers.java` and
`SignedIn.java` are byte-equal before → after: **the tests still sign in exactly as since unit 04** — `TestUsers` (a test
`EnvironmentPostProcessor`) puts per-JVM random `tiffinbox.users.asha` / `.ravi` into every test context, and now the runner stores
their hashes into the H2 rows at context start. Receipts: every TiffinBox start gets both files generated (600) into its own config
tree. **Live readers of `c10-tiffinbox`:** the receipts of units 01-07 name it in 7 files, 0 lines build or start from it — each unit
builds and starts its own `after/`; their identity lines (a hash of `../c10-tiffinbox` beside their `after/`) now print a different
hash, as unit 04's did after unit 06.

**Tests** (`mvn -o clean package`, failures recorded per tree; each plant tree differs from `after/` in `TiffinBoxSecurity.java` only):

| tree | web | client | red | which `UsersTableTest` tests go red |
|---|---|---|---|---|
| before (unit 06) | 98 / 0 | 6 / 0 | — | (no such class) |
| **after** | **104 / 0** | **6 / 0** | — | all six ok |
| P1 — the in-memory store back (before's `TiffinBoxSecurity.java`) | 104 | 6 / 0 | **4**, all in UsersTableTest | `theNameIsComparedAsStored` (the in-memory manager accepts `asha` for `Asha`), `ashaSignsInFromTheTable` (no hash in the row), `everySeededCustomerHasARowAndOnlyRaviALogin`, `anOutdatedHashIsReStoredAtSignIn` |
| P2 — no password service (BLUE's plant) | 104 | 6 / 0 | **2**, all in UsersTableTest | `anOutdatedHashIsReStoredAtSignIn` (stays cost 4), `ashaSignsInFromTheTable` (runs after it, finds cost 4) |
| P3 — the config-tree runner removed (the exercise's broken state) | 104 | 6 / 0 | **16** (CustomerAuditByTest 2, CustomerReadsTest 5, IdempotencyKeyTest 7, UsersTableTest 2) | `ravisRowNamesTheSeededCustomer`, `everySeededCustomerHasARowAndOnlyRaviALogin` |

**The distinguishing problem.** The 98 earlier tests pass unchanged with EITHER store (P1: 0 of them red) — they cannot tell the table
from memory. `UsersTableTest` can: the in-memory store back → 4 of its 6 red (the case test is the one that says "the data's name");
the password service removed → 2 red (the re-store test). **P3 is 16, not the brief's 33** (the probe's four-test class): BLUE's
`anOutdatedHashIsReStoredAtSignIn` writes a hash of `TestUsers.ASHA` into Asha's row of the JVM-wide H2 database
(`jdbc:h2:mem:tiffinbox;DB_CLOSE_DELAY=-1`), so every class surefire runs after `UsersTableTest` signs Asha in anyway. Measured 3/3
the same; said, not fixed (a test-isolation note for whoever next edits that class). The OpenAPI drift guard (`OpenApiSpecTest`) is
green on all five trees; the committed document is byte-equal before → after. R.605: 0 test lines disable or ignore CSRF.

**verify** (after/, Testcontainers on OrbStack, Ryuk off, images present only): **104 · 14 ITs · 6**, the ITs on 127.0.0.1:21890-21894
(their own `IT BINDINGS` lines), Flyway's history in the ITs' PostgreSQL 8 rows with `8 app user true`; volumes 315 → 315, images 9 → 9.
**BOOT-INF/lib 172 → 172** (0 lines different: JPA and Spring Security were already there).

## The beats [`h2`, `pg`]

One TiffinBox per database, the harness's class `U08Ctx` on the class path (`--spring.main.sources`, never in the jar) and a labelled
flag `--spring.jpa.properties.hibernate.session_factory.statement_inspector=c10u08.U08Ctx$Insp`. The rows are read by a second client —
on H2 the harness's `JdbcTemplate` route, on PostgreSQL 18.6 (`c10u08-pg`, by digest, `--pull never`, removed with its volume) `psql`.
**A password column is printed by its SHAPE only** (`{bcrypt}$2a$10$<53> (68)`, `NULL`); no id, no timestamp. **Every beat line is
EQUAL on H2 and PostgreSQL** (the check compares them), the columns and the versioned history too.

| beat | measured (both databases) |
|---|---|
| `migration` | "Successfully applied 8 migrations … now at version v8"; history 8 versioned rows, the last `8 app user true` (H2 adds one Flyway bookkeeping row with no version: 1 vs 0, printed, not compared); columns `username character varying(60) NO`, `password_hash character varying(100) YES`, `enabled boolean NO`, `authority character varying(20) NO`, `customer_id bigint YES` |
| `bootstrap` | after the start: Asha and Ravi `{bcrypt}$2a$10$<53> (68)`, Meera / Priya / Sunil `NULL`; each customer row linked by name (`customer=Ravi` …); no generated-password line |
| `signin` | Asha `/revenue` 200; Ravi `/revenue` 403, `/api/v1/customers/Ravi` 200; Meera, Sunil, Priya 401 and 401 |
| `nohash` | a row with no hash reads as a wrong password: `AuthenticationFailureBadCredentialsEvent(BadCredentialsException)` ×6 — `hideUserNotFoundExceptions` turns the service's `UsernameNotFoundException` into bad credentials |
| `case` | `asha` with Asha's own password → 401, `ASHA` → 401 (bad credentials ×2); rows named `asha` 0, `Asha` 1. **Whose rule:** the data's — `TiffinBoxUsers` asks `findById(name)` and both databases compare `VARCHAR` exactly (the in-memory manager lower-cases its keys: P1's red case test) |
| `queries` | after a reset, 3 sign-ins (two `GET /revenue` and the read itself) → `appUserStatements 3`, all selects: **1 statement per sign-in, uncached** (S10.19) |
| `link` + auditor | Asha `POST /customers` Uma 201, Ravi's merge patch 200 → the row `Uma 2 Asha/Ravi` — U06's auditor still stamps the principal's exact name |
| `upgrade` | the harness stores a cost-4 hash of Asha's own password → `{bcrypt}$2a$04$<53> (68)`; read again before she signs in (as Ravi on H2, by psql) still `$04$`; **after ONE sign-in (200) → `{bcrypt}$2a$10$<53> (68)`** — `DaoAuthenticationProvider` calls `TiffinBoxUsers.updatePassword` (U07 says it on its harness; U08 proves it on the table) |
| `enabled` | `enabled` false for Ravi → 401, `AuthenticationFailureDisabledEvent(DisabledException)`; the last rows show `Ravi … enabled=false` |
| second start (PostgreSQL) | the same database, a new config tree with new files: Flyway "Schema "public" is up to date. No migration necessary.", 0 applied; Asha with the new file → **401**, her stored hash unchanged (md5 compared in the shell, never printed) — the file gives only the FIRST password |
| `users.ddl` (CARRIED) | `JdbcUserDetailsManager`'s `users.ddl` from `spring-security-core-7.1.3.jar` (3 lines) on PostgreSQL 18.6: `ERROR:  type "varchar_ignorecase" does not exist` |

**Hazard (seen, then designed out of the receipt):** Boot logs its `Started TiffinBox…` line BEFORE `ApplicationRunner`s run — the runner
that stores the first hashes. In two development runs a sign-in in that window was refused (Ravi's row still `NULL` on PostgreSQL; the
exercise's solution 401 once). The harness and `exercise/check.sh` now wait for `/actuator/health/readiness` = 200 (Boot sets
`ACCEPTING_TRAFFIC` after the runners). Not a capture — a design note for every later receipt that signs in right after a start.

## Baselines [`surfaces`]

`before/` and `after/` both signed in as Asha, each surface in a fresh JVM: **the seven `466c20ed…` 0 moved**; **old surface
`5f6f4a60…` (13 requests) 0 moved**; **pages `92d92b94…` / `1073b51d…` 0 moved**; **Course 9's API surface `b68ff1b3…` on 21476 = 21470
= 21472, 0 moved**. The committed OpenAPI document's drift guard: GREEN.

## The exercise (`exercise/`, shipped broken)

"The table has no hashes and every sign-in fails. Give Asha a password without committing one." (16 words by `wc -w`; the brief's
line, unchanged.) See `exercise/README.md`. Under bash and `zsh -f`, both the same:

| variant | migration folder | Asha `/revenue` | verdict |
|---|---|---|---|
| broken (`TiffinBoxSecurity.java` = P3's) | 0 stored-password lines | **401** (Ravi 401) | FAIL, exit 1 |
| solution (unit 08's own file: the runner) | 0 | **200** (Ravi 403) | PASS, exit 0 |
| refused (the broken file + a `{bcrypt}` hash for Asha put into V8, made at check time by `refused/hash-into-V8.sh` under the run's `secrets/`) | **1** | — (nothing started) | FAIL by name: "a stored password in the migration folder (1 line(s) in V8__app_user.sql)", exit 1 |

## The checks and the gate [`plants`]

`harness/chk08.py`: a check per capture and 17 plants (each a planted copy of a real capture with one fact broken — P1's case test
green, P3 at the brief's 33, `asha` found, 6 statements, the second start's 200, H2 ≠ PostgreSQL, a Disabled event read as bad
credentials, …), every one refused. The secrets gate v4 (`spring-security-complete/_builders/secrets10v4.py` + its fixture, both
md5-pinned, loaded as unit 07's `gate07.py` does) — unit 08 has **no demo value**: plants refused — a run-shaped hash bare and labelled
as a demo value, unit 07's demo hash on unit 08, the run's own value, an environment value; the near miss (unit 08's row shapes, a
lower-case md5) passes; the mask control turns a run-shaped hash into `<53>`. The gate scans every capture with the run's own values
still on disk before anything is published: CLEAN.

## Ports, containers

21470 `after/` · 21471 `c10u08-pg` · 21472 `after/` again (the API surface's second start) · 21476 `before/` · 21478 the exercise ·
21479 never bound; the anchor's ITs 21890-21894 during `verify` only. One named container, `c10u08-pg`, removed with its volume.

## Not measured here (said)

Locked / expired accounts (V8 has one status column, `enabled`). The browser sign-in with this table (unit 09's). Who may patch whose
row (U35's).

## Runs of record

<!-- runs: begin -->
Three runs, each ending `== every capture = published (8 lines)` (the two tree hashes + 6 captures), each log through
`~/.venvs/slides2video/bin/python ~/Desktop/PromptVidya-Automation/check_unit10.py 08 --runlog LOG` → `RESULT (run logs): PASS` (the
unit gate: "no 08-*.md in scripts-and-decks/ yet" — the script stage writes it). Every build offline (`Downloading lines 0`).

| run | how | result | load at start |
|---|---|---|---|
| run1-bash32 | `/bin/bash ./receipts.sh publish` (macOS's bash 3.2.57; fresh `.harness`), wrote `receipts.md5` | exit 0, every capture = published (8), → 14:40:21 | `2.89 3.35 3.25` |
| run2-bash53 | `/opt/homebrew/bin/bash ./receipts.sh` (bash 5.3.9; fresh `.harness`) | exit 0, every capture = published (8), → 14:49:09 | `2.55 3.27 3.30` |
| run3-sealed | a fresh `git clone` of the repository (HEAD `1f6350a`) with `c10-tiffinbox/` and `c10-unit08/` copied in (no `.harness`, `.m2-demo`, `.r-*`), in a path with a space (`sealed clone/`), the seed by `C10_SEED`, the gate by `C10_BUILDERS`, `./receipts.sh` | exit 0, every capture = published (8), its `receipts.now` = `receipts.md5`, → 14:59:24 | `3.67 6.12 5.21` |

Captures (md5): tests `e9186517…` · h2 `cb39450f…` · pg `3ed1956f…` · surfaces `05baebb3…` · exercise `50381dac…` · plants `3fb075a4…`.
The exercise runs under bash and `zsh -f` inside every run.

Not runs of record, said so: four development runs (14:19-14:33) found the harness's `@RequestParam`s without names (500 — compiled
without `-parameters`), H2's quoted lower-case Flyway columns and its version-NULL bookkeeping row, events read through a 300-byte cut,
the check's file list split on the path's space, and the start-up window above (Ravi `NULL` on PostgreSQL, the exercise's solution 401
once) — the receipts now wait for readiness.
<!-- runs: end -->

## Reproduce

    ./receipts.sh            # every capture, checked, compared with receipts.md5 (exit 0 only when all equal)
    ./receipts.sh exercise   # the exercise alone, bash and zsh -f (after one full run has built .harness/x/after)
