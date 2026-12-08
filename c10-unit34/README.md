# Course 10 · Unit 34 — Role Hierarchies and Permission Models (ANCHOR CHANGE on unit 32's after)

**What this folder is.** Unit 34 gives the kitchen its own login and keeps the owner's kitchen page with one role hierarchy line.
`c10-tiffinbox` is edited; `before/` is unit 32's `after/` (tree `75856583`; unit 33 was a harness unit) and `after/` is the edited
anchor, both real trees. Harness rows (another bean set, a declared expression handler, the near miss, the wrong solution) run on a
labelled copy of `after/` made by `harness/mk34.py` (the harness tree `th`), never shipped.

Run the receipts: `bash c10-unit34/receipts.sh` (JDK 25, Maven offline over the seed `m2-seed-c10-s5b`, openssl, perl). It builds
`after/`, `before/` and `th`, counts the diff of record, runs `harness/core34.sh` three times (r1, r2, r3), the exercise under bash and
`zsh -f`, a scan and `harness/chk34.py`, and writes `receipts.md5`.

## The edit set (the diff of record, counted by command in `.r-build.out`)
Declared before any edit: `spring-security-complete/_research/ev34-2026-12-08/DECLARED.txt` (with one correction, below).
- `TiffinBoxSecurity.java`: the owner line loses `/kitchen`; a new line `.requestMatchers("/kitchen").hasAuthority("KITCHEN")`;
  a new bean `roleHierarchy()` returning `RoleHierarchyImpl.fromHierarchy("OWNER > KITCHEN")`; a Javadoc paragraph.
  Rule lines: 1 removed, 2 added, the chain's rule list 8 → 9 lines `.r-build.out:14`; the bean: 4 code lines, 1 of them the
  hierarchy `.r-build.out:18`. `ownerWithTwoFactors()` and `billOwner()` unchanged `.r-build.out:26`.
- `V9__kitchen_user.sql` (core's `db/migration`, plain SQL for H2 and PostgreSQL): one row, `('Kiran', 'KITCHEN')`, `customer_id`
  NULL as Asha's, no password column `.r-build.out:23`. Kiran's password is the config tree's `secrets/tiffinbox/users/kiran`,
  stored as a bcrypt hash at start by the existing runner; every recipe here that signs Kiran in writes that file (600, per run).
- Tests apart: 4 files, 5 new test methods `.r-build.out:24` — `KitchenHierarchyTest` (new), `TestUsers` (+ Kiran's generated
  password), and BOTH Flyway history pins gain V9 `.r-build.out:25`: `CustomerEntityRepositoryIT` (PostgreSQL) and
  `CustomerAggregatesIT` (H2). The second pin was not in the brief: the lane's first verify went red on it (CORRECTION in DECLARED.txt).
- The anchor's `README.md`: a dated unit-34 note. All files: `.r-build.out:6`; per file `.r-build.out:7` onwards.
- No dependency added: the web jar's libraries are equal before and after `.r-build.out:29`.

**The kitchen user is Kiran**: not one of the four seeded customers (the probe re-stored Sunil, a customer, on its harness only), a
name an English voice says plainly, and the name BLUE's V9 measurement used, so its IT prediction is compared on the same row.

## The BLOCK (the brief's AMENDMENT §U34 order) — filed under `spring-security-complete/_research/ev34-2026-12-08/captures/`
1. **verify WITH the ITs ×3 + plants** (`verify-v1..v3.txt` + logs, `plants.txt` + `plant-*.log`): each `mvn -o -B clean verify`
   exit 0, Downloading 0; web 167 / ITs 15 / client 6 / issuer 2 in each run's own log; `KitchenHierarchyTest` 5/0, `OwnerRoutesTest`
   6/0, `UsersTableTest` 6/0; both ITs print 9 history rows ending in V9. Plants, each red on its own line, control green:
   bean removed → `ashaReadsTheKitchen:35`; the prefix form in the bean's place → `ashaReadsTheKitchen:35`; `/kitchen` back on the
   owner line → `kiranReadsTheKitchen:40`; V9 left out → the three Kiran tests; the IT history line without V9 →
   `CustomerEntityRepositoryIT` `theMigrationsAreTheSchema:88` ("some elements were not expected"); the IT as shipped green. Counts
   grep before the first verify (`counts-grep.txt`): no test counts all `app_user` rows; `UsersTableTest` counts customers' users and
   named rows only (Kiran has no customer row) — it stayed 6/0. The first verify (`r0-verify-v1-red-*`) is filed, not counted.
   The verify ran on the tree before the anchor README note was added; README.md is the only difference (`verify-tree-vs-anchor.txt`).
2. **H0-H5 ×3 + K** (`.r-core.out`, each row set in r1, r2, r3; the r1 line cited) — the table below.
3. **What the kitchen login still reads** — Aa rows, below.
4. **The lines counted** — the edit set above.
5. **The wrong solution for KITCHEN ×3** (W) before the card — below; the exercise refuses it by name.

## The rows (`.r-core.out`; Aa = after/'s own jar, SHIPPED; Hs H0 H1 H2 K H4 H5 W = the labelled harness tree)
| row | answer | capture |
|---|---|---|
| before/: `/kitchen` on the owner line — Asha · Ravi · Kiran (no row there) | 200 · 403 · 401 | `.r-core.out:6` |
| **H3 shipped**: Kiran `/kitchen` | 200 `{"ordersCooked":120,"ordersValue":24300}` | `.r-core.out:14` |
| H3 shipped: Kiran `/revenue` · `/dashboard` | 403 · 403 | `.r-core.out:15` |
| **H3 shipped: Asha `/kitchen`** (the bean) · `/revenue` | **200** · 200 | `.r-core.out:17` |
| H3 shipped: Ravi `/kitchen` | 403 | `.r-core.out:20` |
| stored authorities with the bean (Hs) — Kiran · Asha · Ravi | `[FACTOR_PASSWORD, KITCHEN]` · `[FACTOR_PASSWORD, OWNER]` · `[CUSTOMER, FACTOR_PASSWORD]` | `.r-core.out:45` |
| the same without the bean (H0) | equal: the bean changes no stored authority | `.r-core.out:63` |
| **H3b** = H0 (the bean gone, one thing changed): Kiran `/kitchen` · **Asha `/kitchen`** · Asha `/revenue` | 200 · **403** · 200 | `.r-core.out:73` |
| H0: a rule asking `hasAuthority("CUSTOMER")` — Asha at the request rule · hand-built manager · method | 403 · 403 · 403 | `.r-core.out:65` |
| H1 `fromHierarchy("OWNER > CUSTOMER")`: Asha at the request rule · hand-built manager · method | 200 · **403** · 200 | `.r-core.out:92` |
| H1: 29 filters, 0 WARN / ERROR lines from a logger under Spring Security | 29 · 0 | `.r-core.out:89` |
| H1: Ravi does not climb — `/revenue` | 403 | `.r-core.out:99` |
| H2 the docs' prefix form for CUSTOMER: Asha at the request rule · manager · method | 403 · 403 · 403 | `.r-core.out:104` |
| **K** = H0 + one line `/kitchen` `hasAnyAuthority("OWNER", "KITCHEN")`, no bean: Asha · Kiran · Ravi · Kiran `/revenue` | 200 · 200 · 403 · 403 | `.r-core.out:81` |
| H4 bare bean + a declared `DefaultMethodSecurityExpressionHandler` (bean not set on it): Asha request rule · method | 200 · **403** | `.r-core.out:115` |
| H5 = H4 with the bean set on the handler: Asha at the method | 200 | `.r-core.out:121` |
| **W** the prefix form for KITCHEN (the wrong solution): Asha `/kitchen` · Kiran `/kitchen` | **403** · 200 | `.r-core.out:127` |
| (3) Kiran → Meera's record (her price) | 200 | `.r-core.out:23` |
| (3) Kiran → Course 9's list `GET /customers` (every price) | 200 | `.r-core.out:24` |
| (3) Asha starts a billing run (CSRF token sent) · Kiran reads it (every bill) | 202 · 200 | `.r-core.out:26` |
| unit 32 `billOwner()` on the new anchor: Asha · Ravi · Kiran → Meera's bill | 200 (CSV) · 403 · 403 | `.r-core.out:31` |
| unit 12 `ownerWithTwoFactors()` on the new anchor (`/actuator/prometheus`): Asha with both factors · Ravi · Kiran | 200 · 403 · 403 | `.r-core.out:36` |
| S10.2: before/ vs after/ — filters · chain line · WARN lines by text | 29 / 29 · byte-equal · 4 vs 4, 0 differing, 0 from Spring Security | `.r-core.out:131` |

## Whose words
| body / line | whose | read off |
|---|---|---|
| `{"status":403,"error":"Forbidden","path":…}` (every 403 here) | Spring Boot's error body; the refusal is Spring Security's: `AccessDeniedHandlerImpl` logs "Responding with 403 status code" at DEBUG for each (logger under `org.springframework.security.web.access`) | `.r-core.out:40` |
| `{"status":401,"error":"Unauthorized",…}` + `WWW-Authenticate: Basic realm="Realm"` (Kiran on before/, no such row) | Spring Boot's error body; the challenge is Spring Security's Basic entry point | `.r-core.out:8` |
| the exercise's PASS / FAIL / REFUSED BY NAME lines | this unit's `exercise/check.sh` | `.r-exercise.out` |
| start failures | none in this unit: every start read its Started line and readiness 200 | `.r-core.out` |

## Notes for the script writer
- Hook (measured three times on the anchor): "TiffinBox gives the kitchen its own login — and Asha, the owner, is locked out of her
  own kitchen page: four oh three. One hierarchy line, owner above kitchen, and she is back: two hundred." H3b 403 (`.r-core.out:73`, Asha at `:75`) beside
  H3 200 on the shipped tree `.r-core.out:17`; one bean changed. The kitchen login itself is Kiran.
- `bare`: TiffinBox's authorities are bare words — Asha `OWNER`, Ravi `CUSTOMER`, Kiran `KITCHEN` (unit 30's call-back) `.r-core.out:46`.
- `refused` / `line`: with no hierarchy, a rule asking for CUSTOMER refuses the owner at the rule and at the method `.r-core.out:65`;
  `fromHierarchy("OWNER > CUSTOMER")` lets her through at both `.r-core.out:92`, `.r-core.out:94`. Ravi does not climb.
- `prefix`: the docs' builder `withDefaultRolePrefix().role("OWNER").implies(...)` does nothing for bare authorities: 403 in every place
  `.r-core.out:104`; for KITCHEN it is the exercise's wrong answer `.r-core.out:127`.
- `manual`: a hand-built `AuthorityAuthorizationManager` does not read the bean — 403 `.r-core.out:93` (harness-only route). On
  the shipped tree, unit 12's `ownerWithTwoFactors()` and unit 32's `billOwner()` still answer Asha 200 and Ravi 403: they ask for
  OWNER, the top, so the bean changes nothing for them `.r-core.out:31`, `.r-core.out:36`.
- `feature`: "a kitchen login that gets the kitchen page but not the revenue or dashboard routes" — Kiran 200 on `/kitchen`, 403 on
  `/revenue` and `/dashboard` `.r-core.out:15`. The kitchen page carries the month's orders value
  (`ordersValue` 24300) — say that once; never "sees nothing of the money".
- What the kitchen login still reads until unit 35 (everything under the catch-all, as any signed-in user): Meera's record with her
  price `.r-core.out:23`, Course 9's customer list with every price `.r-core.out:24`, and a billing run
  Asha started with every bill `.r-core.out:27`. Name these; unit 35 closes them.
- `model`: the split cost, counted: one rule line edited plus one rule line added, one migration row, one hierarchy line (a bean of
  four code lines) `.r-build.out:14`. Argument, not measurement: every kitchen-side route added later would repeat OWNER on its own
  line; one hierarchy line does not.
- `handler` (harness-only): a declared method-security expression handler drops the bean at the method — Asha 403 there while the
  request rule says 200 `.r-core.out:116`; given the bean, 200 `.r-core.out:121`. Unit 33 declared such a handler for its ACL.
- The near miss (harness): `hasAnyAuthority("OWNER", "KITCHEN")` on `/kitchen` also gives Asha 200 `.r-core.out:81` — the
  card says "without touching the /kitchen rule", and the check refuses it by name.
- Harness-only facts are the `/probe/s5b/...` routes, H1, H2, H4, H5, K and W: say "on a labelled harness route" or "on a harness copy".
- Exercise card (19 words, `wc -w`): "The kitchen login works, but Asha gets four oh three on /kitchen. Fix it without touching the /kitchen rule."

## Ports (§P, unit 34 = 21730-21739)
core: 21730 Bx · 21731 Aa · 21732 Hs · 21733 H0 · 21734 H1 · 21735 H2 · 21736 K · 21737 H4 · 21738 H5 · 21739 W; 21739 the exercise
check (after core). 21890-21899 the ITs during `verify` only.

## The exercise (≤ 25 words on the card)
Files: `exercise/TiffinBoxSecurity.java` (broken: after/'s file without the bean), `exercise/solution/` (after/'s file),
`exercise/refused/` (the docs' prefix form for KITCHEN), `exercise/nearmiss/` (no bean, `/kitchen` widened to `hasAnyAuthority`).
`exercise/check.sh DIR` applies the learner's `TiffinBoxSecurity.java` over after/, builds offline, starts on 21739 and asks Kiran
`/kitchen`, Asha `/kitchen`, Kiran `/revenue`, Ravi `/kitchen`; PASS only on 200 · 200 · 403 · 403 AND the `/kitchen` rule and the
owner line as shipped. Behaviour first; then the prefix form and the changed rule are REFUSED BY NAME `.r-exercise.out:6`,
`.r-exercise.out:8`. Broken FAIL `.r-exercise.out:2`, solution PASS `.r-exercise.out:4`, each under bash and `zsh -f`.

## The receipts (`bash receipts.sh`)
Runs of record ×3 md5-equal (bash 3.2 · bash 5.x · bash 3.2 in a sealed sparse `git clone --shared` in a path with a space);
`receipts.md5` lists every capture cited here: build, core, exercise, scan, chk. `harness/chk34.py`: every check over the captures, each
plant red on its own check (`.r-chk.out`); scan has its own check. Timing and load go to `.r-*.run`, never into a capture. Passwords,
Basic headers, CSRF tokens, TOTP codes and cookies are 600 files in the run's scratch folder, never printed. S10.23: the dated advisory
read of 2026-12-08 stands (`_research/advisory-2026-12-08/advisory/advisory-read-2026-12-08.txt`, 0 on the pin); no web act here.

## Stale elsewhere (listed, not edited)
Earlier units name `/kitchen` among the owner's routes; true for their trees, not for this anchor: `c10-unit29/README.md`,
`c10-unit29/harness/` (core, chk, plants), `c10-unit29/exercise/check.sh`, `c10-unit30/harness/` (plants, chk), `c10-unit04/README.md`,
and the anchor README's own earlier notes (unit 29's note, the rules summary). `OwnerRoutesTest` still holds on this tree (Asha 200,
Ravi 403 on `/kitchen`), so its wording "owner route" is now loose but not false.

## UNMEASURED
- The bean on PostgreSQL's default run (only the IT's history line ran there); the hierarchy on the `ldap`, `oauth2`, `resource-server`
  and `opaque` profiles' sign-ins.
- The kitchen user on unit 35's fixed tree (ev35's).
- `billOwner()` with a hierarchy that puts something above OWNER (it compares the string; not measured).
- Any duration: none is claimed.
