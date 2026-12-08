# Course 10 · Unit 33 — ACLs, and When You Actually Need Them (HARNESS unit — no anchor change)

**What this folder is.** Unit 33 shows Spring Security's ACL module once, with its cost counted, on a labelled harness copy of
TiffinBox. **`c10-tiffinbox` is not edited by this unit**: `before/` and `after/` both point at `../c10-unit32/after` (the tree
`c10-tiffinbox` is, `75856583`). Everything the ACL needs lives in `harness/` and is applied to a scratch copy by `harness/mk33.py`
(the harness tree `th`); it is never shipped. Why harness and not anchor: the module adds four tables, seven beans and a declared
expression handler, and unit 32's one rule already answers TiffinBox's one ownership question — the setup row says harness, the
measurement agrees (the brief's ⚑S5B-1).

Run the receipts: `bash c10-unit33/receipts.sh` (JDK 25, Maven offline over the seed `m2-seed-c10-s5b`, which holds
`spring-security-acl` 7.1.3; openssl, perl, git). It builds `th` and `after/`, runs `harness/core33.sh` (every row set three times in
one run), the exercise under bash and `zsh -f`, a scan, and `harness/chk33.py`, and writes `receipts.md5`.

## What the harness adds (read off `.r-build.out`)
- `harness/ProbeS5B.java` — the S5B probe's harness, copied unchanged: its `Acl` class wires the module's own classes
  (`JdbcMutableAclService`, `BasicLookupStrategy`, `SpringCacheBasedAclCache`, `AclPermissionEvaluator`, ...) — `.r-build.out:7`;
  the labelled route `GET /probe/s5b/acl/{name}` calls a non-final service method with `@PreAuthorize("hasPermission(#customer, 'READ')")` — `.r-build.out:9`.
- `harness/V900__probe_acl.sql` — the four ACL tables (H2), read only when a start adds that Flyway location — `.r-build.out:6`.
- `harness/BlueShare.java` — BLUE S5B's plain alternative, copied unchanged: a one-table shares rule on TiffinBox's real bill route,
  switched on by `--blue.share`. `harness/Ev33Wrong.java` — the exercise's wrong solution as a start switch (`--ev33.owner=Ravi`).
- Unit 32's harness statement counter `Ev32Sql` (a datasource proxy keyed by SQL shape) is copied in by `mk33.py` from
  `../c10-unit32/harness/`, its `Ev32Ways` dependency removed. The web jar gains one library — `.r-build.out:10`.

## Ports (S10.10)
| use | port |
|---|---|
| J1 / J2 / J3 | 21720 / 21721 / 21722 |
| S1 / S2 / S0 | 21723 / 21724 / 21725 |
| X1 ... X5 (one at a time, after J and S stopped) | 21720 ... 21724 |
| W0 / W1 / W2 | 21725 / 21726 / 21727 |
| S10.2: A0 then H0 | 21728 |
| exercise check | 21729 |

## The rows (`.r-core.out`; each row set r1, r2, r3 in one run — the r1 line is cited)
| row | answer | capture |
|---|---|---|
| ACL wired (evaluator on a declared handler), Meera's record shared with Ravi: Ravi → Meera on the **harness** route | 200 `acl-bill Meera`, 3 statements the first time (one join over the four ACL tables), 2 after | `.r-core.out:9` |
| the same JVM, TiffinBox's **real** bill route `/api/v1/customers/Meera/bill`, Ravi | 403, 1 statement | `.r-core.out:24` |
| Ravi → Sunil (harness) · Ravi → own · Meera → own · Asha (owner) → Meera | 403 · 200 · 200 · **403** | `.r-core.out:14` |
| control J2: the shared entry gone (one thing changed) — Ravi → Meera | 403 | `.r-core.out:28` |
| J3: no ACL beans — Ravi → own | 403, `DenyAllPermissionEvaluator` WARN | `.r-core.out:37` |
| rows the seed wrote for 4 customers | acl_sid 5 · acl_class 1 · acl_object_identity 4 · acl_entry 5 (4 without the share) | `.r-core.out:5` |
| shares table, one row Meera → Ravi, on the **real** bill route: Ravi → Meera | 200 (the CSV), 3 statements (`app_user` + `customer` + `customer_share`), then 2 every time after | `.r-core.out:57` |
| shares table: Ravi → Sunil · Ravi → own · Asha → Meera | 403, 2 · 200, 2 (no share read) · 200, 1 | `.r-core.out:62` |
| control S2: the row absent (one thing changed) — Ravi → Meera | 403, 2 | `.r-core.out:68` |
| S0: the shipped rule, same jar — Ravi → Meera | 403, 1 | `.r-core.out:76` |
| X1 no cache | the start stops: `IllegalArgumentException: AclCache required` | `.r-core.out:86` |
| X2 the module's own identity query on H2 | the seed's first ACL write fails: `BadSqlGrammarException … [call identity()]`, H2's `Function "IDENTITY" not found` | `.r-core.out:95` |
| X3 no transaction around the seed | `IllegalArgumentException: Transaction must be running` | `.r-core.out:102` |
| X4 no tables | H2's `Table "ACL_SID" not found`, inside Spring's `BadSqlGrammarException` | `.r-core.out:109` |
| X5 / W0 the evaluator as a `PermissionEvaluator` bean only — Ravi → his own record | 403, `DenyAllPermissionEvaluator` WARN | `.r-core.out:119` |
| W1 the wrong solution: Ravi re-stored as OWNER | Ravi holds OWNER (`/revenue` 200) — his own record still 403 | `.r-core.out:129` |
| W2 control: the evaluator set on a declared handler, Ravi still OWNER | own 200, Sunil 403 | `.r-core.out:138` |
| S10.2: `after/`'s default start vs `th`'s default start | 29 filters each, chain line byte-equal, WARN lines equal by text | `.r-core.out:446` |

## Whose words
| body / line | whose | read off |
|---|---|---|
| `{"status":403,"error":"Forbidden","path":…}` (every 403 here) | Spring Boot's error body (the request refused by Spring Security's authorization; written by Boot's error controller) | `.r-core.out`, the same body unit 32 attributed to Boot |
| `{"detail":"no customer named Nobody","status":404,"title":"Not Found"}` | the harness route's `ResponseStatusException` (its own text), rendered as a problem by Spring | `harness/ProbeS5B.java` `acl()` |
| `Denying user Ravi permission 'READ' on object com.tiffinbox.CustomerEntity` (WARN) | Spring Security's `DenyAllPermissionEvaluator` (full logger name in the capture) | `.r-core.out`; the text also read off the jar, `.r-build.out` |
| `AclCache required` | Spring Security's ACL module (`BasicLookupStrategy`'s constructor assert, through the harness's `probeAclLookup` bean) | `.r-core.out` X1 cause lines |
| `Function "IDENTITY" not found` / `Table "ACL_SID" not found` | H2's, wrapped by Spring's `BadSqlGrammarException` | `.r-core.out` X2 / X4 |
| `Transaction must be running` | Spring Security's ACL module: asserted in `JdbcMutableAclService` (its first frame outside Spring's `Assert`, `createOrRetrieveSidPrimaryKey`) | `.r-core.out:105` |

## Notes for the script writer
- **Hook (measured three times, `.r-core.out:9` and `.r-core.out:24`):** "Meera shares her record with Ravi.
  TiffinBox's ownership rule cannot see that: four oh three. An access-control list can: two hundred — for one more statement the
  first time a record is checked after the list's cache is emptied, none after." Say on screen that the two hundred is on a **labelled
  harness route** and the four oh three on TiffinBox's real bill route — two rules on two routes, one JVM.
- **The statements, scoped:** counted by a named counter — unit 32's harness datasource proxy, by SQL shape. On the default run's H2:
  the first check of a record after the list's cache is emptied is 3 statements = the user lookup of a Basic sign-in on every request +
  the route's customer select + one join over the four ACL tables; the same check again is 2. The route without an ACL answers with the
  same 2 (`.r-core.out:37`), so the list costs one statement the first time, none after. PostgreSQL: not run.
- **The rows:** 4 tables; for 4 customers 5 / 1 / 4 / 5 rows (the shared entry is the fifth entry). The owner Asha is refused Meera's
  record on the ACL route: the list knows no authority unless an entry names it.
- **The plain alternative (the `when` beat):** one shares table read by unit 32's own rule on the real bill route: Ravi gets Meera's bill
  with the row, 403 without it; it pays one statement on every check that is not the owner's or the customer's own (3 the first time,
  2 after: the user lookup and the share). One kind of share needs no ACL — measured. Where an ACL earns its four tables (grants per
  object across many object types, several permission bits, inheritance) is ARGUED, not measured — say so.
- **Wiring hazards, each a start or a check with one step left out:** no cache → the start stops; the module's own identity query on
  H2 → the seed's first ACL write fails; no transaction → the seed fails, in the ACL module's words; no tables → H2's words; the evaluator as a bean only → every
  check refused with Spring Security's WARN, Ravi refused his own record. It counts only set on a declared expression handler — and
  that handler drops a role hierarchy unless given it too (measured by the probe, unit 34's to re-take; not re-measured here).
- **Harness-only, never TiffinBox's shipped code:** the ACL route, the ACL beans and tables, the shares table, the counter, the
  "make him admin" switch. Only the real bill route's 403 is TiffinBox's.
- **Exercise card (20 words):** "Ravi is refused his own record on the ACL route: four oh three. Wire the list so his own entry
  counts." Broken: the evaluator as a bean only (FAIL). Solution: the evaluator set on a declared expression handler (PASS: Ravi's own
  200, Sunil's 403, Meera's own 200). Wrong solution, measured three times before the card and refused by name: Ravi given the OWNER
  authority — still 403 (`.r-core.out:129`; `.r-exercise.out`).

## Exercise
`exercise/Ev33Wiring.java` is the learner's file (broken: empty); `exercise/solution/` and `exercise/refused/` hold the solution and
the wrong solution. `exercise/check.sh DIR` (run by `receipts.sh` under bash and `zsh -f`) builds the file into the harness tree, starts
it with the evaluator as a bean only, and asks Ravi → his own record, Ravi → Sunil's, Meera → her own in one JVM; PASS only on
200 · 403 · 200. Behaviour first; only after a FAIL is the "make him admin" file refused by name. Depends on: JDK 25, mvn, the seed,
openssl, perl, curl.

## UNMEASURED
- PostgreSQL's identity query for the ACL module (H2 only here; BLOCK ev33 (6): voiced only if run — not run).
- The owner reading through the list via an authority entry (a `GrantedAuthoritySid`) — not written, not asked.
- The declared handler dropping a `RoleHierarchy`: the probe's B§4 H4 / H5, not re-taken in this unit (unit 34's).
- Where an ACL is worth its cost beyond one share — argued, not measured.
- No duration of any kind: the cache is "the first time" / "after that".
- The advisory read of 2026-12-08 (`_research/advisory-2026-12-08/advisory/advisory-read-2026-12-08.txt`, 0 on the pin) stands; no web act here.
