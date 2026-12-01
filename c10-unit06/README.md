# c10-unit06 — *SecurityContextHolder and the Principal*

Course 10 (*Spring Security — complete*), Section 1's unit `06`. **An anchor change** (S10.8): `before/` is a frozen copy of unit 04's
`after` (`135 e91f4d3f…` = `../c10-unit04/after`), `after/` = `../c10-tiffinbox` file for file (`138 ecf743a8…`) — the first two lines
of `receipts.md5`, re-derived by every run (`tests`).

The hook, as the brief gives it (its "three times out of three" is the `inheritable` capture's):

> With the inheritable mode switched on, Ravi asked. The task answered as Asha. Three times out of three.

Every number in this README is printed by `./receipts.sh` into the capture named beside it (`.r-<name>.out`, git-ignored, rebuilt by every
run; its md5 in `receipts.md5`). Nothing here is typed from the brief: where the brief's number and the run's differ, the README says so.

## The anchor change (`tests`)

3 new files, 6 changed (the README card among them), **+173 / −8**; without the README 8 files **+159 / −8**:

| file | | lines |
|---|---|---|
| `tiffinbox-core/.../db/migration/V7__customer_audit_by.sql` | new | +5 — two `ALTER TABLE customer ADD COLUMN … VARCHAR(60)`: `created_by`, `updated_by` |
| `tiffinbox-core/.../CustomerEntity.java` | changed | +30 / −2 — `@CreatedBy @Column(length = 60, updatable = false) createdBy`, `@LastModifiedBy @Column(length = 60) updatedBy`, two getters, the javadoc |
| `tiffinbox-web/.../TiffinBoxAuditor.java` | new | +34 — the one `AuditorAware<String>` bean (`principalAuditor`): the name of `SecurityContextHolder.getContext().getAuthentication()`, empty when there is none, it is not authenticated, or it is the anonymous token |
| `tiffinbox-web/.../TiffinBoxApp.java` | changed | +3 / −2 — the javadoc's "No AuditorAware bean … waits for Course 10" now names the bean |
| `tiffinbox-web/src/test/.../CustomerAuditByTest.java` | new | +75 — 3 tests: Asha adds → `Asha/Asha`, Ravi patches → `Asha/Ravi`; the JSON cannot set them (over-post ignored, `createdBy` in a patch 422); the seeded four NULL |
| `tiffinbox-web/src/test/.../SignedIn.java` | changed | +6 / −1 — a second constructor for another user (Ravi) |
| `CustomerEntityRepositoryIT`, `CustomerAggregatesIT` | changed | +4 / −2, +2 / −1 — the tests the change forces: their Flyway history lists `7` |
| `README.md` | changed | +14 — unit 06's card |

How the tests sign in: as unit 04 — `SignedIn` over HTTP with Basic (Asha's or Ravi's password generated per test JVM by `TestUsers`,
never written) and the session's CSRF token on every write; CSRF on everywhere (R.605's grep: **0** lines over 39 test sources). TiffinBox
sets no strategy: `setStrategyName`, `MODE_INHERITABLE…` or `spring.security.strategy` in `after/`: **0 files**.

**Tests** (offline, `Downloading lines 0` in every build): `before/` web **95 / 0**, client **6 / 0** · `after/` web **98 / 0** (+3, the
auditor's test), client **6 / 0** · the plant **P** = `after/` minus `TiffinBoxAuditor.java` (1 path, the tests unedited): web 98, **2
failures**, both in `CustomerAuditByTest` ("expected `Asha/Asha` but was `NULL/NULL`"; the seeded-four test stays green) · `verify` on
`after/`: **98 · 14 ITs · 6**, exit 0, the ITs on `127.0.0.1:21890`-`21894` (one binding each), PostgreSQL 18.6 by Testcontainers:
Flyway's history **7 rows** with `7 customer audit by true` (V7 runs there too); the repository IT's save with no principal prints
`createdBy null`; volumes 315 → 315, images 9 → 9, no IT container left. BOOT-INF/lib **172 = 172** (no jar added; no
`context-propagation` jar).

**The API surface does not move.** `createdBy` / `updatedBy` are not components of the record `Customer` (0 mentions), which every
JSON body is built from — the brief's design, kept: no new field in any API body. The committed OpenAPI document
(`src/test/resources/openapi/tiffinbox.json`) names neither (0) and is byte-equal before and after; its drift guard `OpenApiSpecTest`
is **green** on `before/`, `after/` and P. Course 9's API surface: unmoved (`surfaces`).

## The beats

**`validate` — the start.** `after/`'s jar on H2: Flyway `Migrating schema "PUBLIC" to version "7 - customer audit by"`, "Successfully
applied 7 migrations … now at version v7"; `ddl-auto: validate`; it starts; Boot's generated-password line 0. **The control:** the
same jar with `--spring.flyway.target=6` (V7 not applied) applies 6 and does not start — `Schema validation: missing column
[created_by] in table [customer]`. The validator is what proves the mapping and the migration agree.

**`strategy` / `async` / `decorated` — the shipped strategy** (after/ + the harness's routes, `harness/src/c10u06/U06Ctx.java`, labelled;
Asha, three requests in one JVM): **3 / 3** each — strategy `ThreadLocalSecurityContextHolderStrategy`; the request thread `virtual: true`;
the principal `Asha`; **`@Async` on Boot's `applicationTaskExecutor` → `<none> virtual=true`** (the failure receipt); the same executor
wrapped in `DelegatingSecurityContextAsyncTaskExecutor` → `Asha`; a fresh virtual thread → `<none>`; Micrometer's context-propagation on
the class path: `false`. The pool of two created inside Asha's request, then Ravi ×3, default strategy: `task1/task2: <none>` 3 / 3.

**`inheritable` — the labelled two-request run** (`-Dspring.security.strategy=MODE_INHERITABLETHREADLOCAL`, a JVM flag before the main
class, printed on the capture's `cmd` line; the anchor never ships it): strategy `InheritableThreadLocalSecurityContextHolderStrategy`
3 / 3; a fresh virtual thread → `Asha` 3 / 3; `@Async` → `Asha` 3 / 3. **The stale principal:** the pool of two created inside Asha's
request (she gets `Asha/Asha`), then used by Ravi → `{"caller":"Ravi","task1":"Asha","task2":"Asha"}` **3 / 3**. **The control** — the
same flag, the pool created at start-up (`--c10.pool-at-start=true`, a fresh JVM): Asha's and Ravi's tasks all answer **`<none>`** (the
pool's threads were born on the start-up thread, which had no principal to copy). The beat needs the pool born inside the first
caller's request; this control is what prints otherwise.

**`scoped`** — `spring-security-core-7.1.3.jar` (after/'s BOOT-INF/lib): classes matching `Scoped` **0** · control
`ThreadLocalSecurityContextHolderStrategy.class` **2** (its own and `InheritableThreadLocal…`'s — the pattern matches both),
`InheritableThreadLocalSecurityContextHolderStrategy.class` 1, `GlobalSecurityContextHolderStrategy.class` 1.

**`auditor`** — H2 (the harness's `JdbcTemplate` route, the second client) and PostgreSQL 18.6 (`c10u06-pg`, by digest, `--pull never`,
127.0.0.1:21451, password generated 600 by `--env-file` and the config tree; psql the second client), each a fresh JVM on V7:

| step | H2 | PostgreSQL |
|---|---|---|
| Asha `POST /customers` Uma | 201 | 201 |
| Asha `POST /customers` Vani with `createdBy`/`updatedBy`/`lastModifiedBy`/`created_by` = Ravi in the JSON (the over-post) | 201 | 201 |
| Ravi merge patch Uma `{mealsPerDay:2}` | 200 | 200 |
| Ravi merge patch Uma `{createdBy:"Ravi", mealsPerDay:3}` | **422** "the patched customer cannot be read at createdBy" | **422** |
| `createdBy`/`updatedBy`/`created_by`/`updated_by` in the 5 other API bodies | 0 | 0 |

The rows (name · meals · created_by/updated_by · the stamps' NULL-ness; **ids and times not printed**), H2 = PostgreSQL **EQUAL**:
Ravi 2 NULL/NULL · Meera 1 NULL/NULL · Sunil 3 NULL/NULL · Priya 1 NULL/NULL (stamps NULL) · **Uma 2 Asha/Ravi** · **Vani 1 Asha/Asha**
(stamps set). The left-out values, by shape (the control): Uma's `created_at` a timestamp 1, Vani's id an integer 1, rows with a NULL
`created_at` and a non-NULL `created_by` 0. PostgreSQL's columns: `created_by character varying(60)`, `updated_by character varying(60)`.
`c10u06-pg` removed with its volume (volumes 315 → 315, images 9 → 9).

**The Numbers** (brief: "3/3 ×5; columns 2; rows 6 = 4 NULL, Uma Asha/Ravi, Vani Asha/Asha"): reproduced on the SHIPPED tree — 3 / 3 for
strategy, async, decorated, inheritable's fresh thread and the stale pool; 2 columns; 6 rows as the brief says.

**Baselines against `before/`** (`surfaces`; both trees signed in as Asha through `CURL_HOME`'s `.curlrc`, each surface in a fresh JVM,
R.595): the seven **466c20ed…** on both — **0 moved** (7 agent lines each, stopped by their POST /shutdown) · the old surface
`5f6f4a60…` (13 requests) — **0 moved** · the pages `92d92b94…` / `1073b51d…` — **0 moved** · Course 9's API surface `b68ff1b3…` on
21456 (before), 21450 and 21452 (after, two ports, two starts) — **0 moved**, A = B; `createdBy`/`updatedBy` in its bodies 0.

## The exercise (`exercise/`, shipped broken)

> Your turn: an @Async task loses the principal. Wrap the executor so the task sees Asha, three times out of three. (21 words)

Measured (`exercise`, bash and `zsh -f`, port 21458):

| variant | the task, Asha ×3 | strategy | verdict |
|---|---|---|---|
| broken (`exerciseExecutor` returns the bare `SimpleAsyncTaskExecutor`) | `<none>` (0 of 3) | `ThreadLocal…` | FAIL, exit 1 |
| solution (`new DelegatingSecurityContextAsyncTaskExecutor(e)`, one line) | **Asha 3 of 3** | **`ThreadLocalSecurityContextHolderStrategy`** | PASS, exit 0 |
| refused (the broken file + `refused/jvm.flags` = the inheritable mode, S10.35) | Asha 3 of 3 | `InheritableThreadLocal…` | FAIL, exit 1 — refused by name |

## The checks and the gate

`harness/chk06.py` checks every fact of every capture and is planted once per capture (8 plants, each refused — `plants`).
`harness/gate06.py` = gate v3 (`secrets10.py`, md5-pinned `32cb6364…`) + the run's own values (the users' passwords, the shutdown
token, PostgreSQL's password, the CSRF tokens) → `<secret>`; its 5 plants refused, its near miss passed; every capture and the
`validate` JVM log scanned CLEAN before publishing.

## Ports, containers

21450 after/ · 21451 `c10u06-pg` · 21452 after/ again (the API surface's second start) · 21456 before/ · 21458 the exercise · 21459 never
bound; the ITs 21890-21894 during `verify`. One container by name (`c10u06-pg`), removed with its volume.

## Not measured here (said)

The SSE feed's async dispatch as Ravi (the probe's 8 (e), dropped; CARRIED to this receipt by the brief) — **not measured**; nothing
about it is claimed. Ravi can still patch another customer's row (U35's subject, named, not fixed).

## Runs of record

<!-- runs: begin -->
Three runs, each ending `== every capture = published (11 lines)` (the two tree hashes + 9 captures), each log through
`~/.venvs/slides2video/bin/python ~/Desktop/PromptVidya-Automation/check_unit10.py 06 --runlog LOG` → `RESULT (run logs): PASS` (exit 2:
the unit gate has no `06` script yet — the script stage writes it). Every build offline (`Downloading lines 0`).

| run | how | result | load at start |
|---|---|---|---|
| run1-bash32 | `/bin/bash ./receipts.sh publish` (macOS's bash 3.2.57; fresh `.harness`), wrote `receipts.md5` | exit 0, every capture = published (11), 07:59:13 → 08:08:20 | `10.95 10.06 8.08` |
| run2-bash53 | `/opt/homebrew/bin/bash ./receipts.sh` (bash 5.3.9; fresh `.harness`) | exit 0, every capture = published (11), → 08:14:15 | `5.03 11.16 10.33` |
| run3-sealed | a fresh `git clone` of the repository (HEAD `24610cd`) with `c10-tiffinbox/` and `c10-unit06/` copied in (no `.harness`, `.m2-demo`, `.r-*`), in a path with a space (`sealed clone/`), the seed by `C10_SEED`, `./receipts.sh` | exit 0, every capture = published (11), its `receipts.now` = `receipts.md5`, → 08:20:28 | `5.75 6.70 8.35` |

Not runs of record, said so: two development runs (07:41-07:59) found two source greps that counted javadoc lines (narrowed to the
annotation lines and `instanceof`), Hibernate's message written `Schema-validation` (it prints `Schema validation`), the seeded Ravi's
meals typed as 1 in the checker (V2 seeds 2), and a `chk06` plant that the exercise check passed (its bash part ran on into the zsh part);
the second development run's nine capture hashes equal the runs of record's.
<!-- runs: end -->

## Reproduce

    ./receipts.sh            # every capture, checked, compared with receipts.md5 (exit 0 only when all equal)
    ./receipts.sh exercise   # the exercise alone, bash and zsh -f (after one full run has built .harness/x/after)
