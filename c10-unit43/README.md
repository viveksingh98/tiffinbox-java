# Course 10 · Unit 43 — Capstone: TiffinBox, Locked Down (`43-capstone-tiffinbox-locked-down`) (ANCHOR CHANGE on unit 41's after)

**An ANCHOR CHANGE (⚑S7-3): the open API list closed, and one asserting test that pins it.** `c10-tiffinbox` changes in four files, +17 −2
(.r-build.out:4): one token on the owner-only GET line of `TiffinBoxSecurity.java` (.r-build.out:6,
the line itself .r-build.out:10); `ResourceServerOpaqueTest`'s helper asks `GET /api/v1/orders` (one line,
.r-build.out:7); `SecurityTestToolkitTest` gains ONE method,
`signedInNonOwnerIsRefusedTheApiListAndTheOwnerReadsIt` (.r-build.out:8, .r-build.out:11);
the anchor README gains one dated note (.r-build.out:5). No migration, no new file (.r-build.out:9).
`before/` = unit 41's `after` (= `../c10-unit41/after` byte for byte, tree `46ea239e`) and `after/` = the edited `c10-tiffinbox` byte for byte
(.r-build.out:1). No `Probe*` file under `after/` or `../c10-tiffinbox` (.r-build.out:2).
*Course 11 set-up (2026-12-10): since `d67b024` (Course 10 unit 44, the anchor README's dated paragraph) a re-run of this receipt answers
"no" on its line `after/ = c10-tiffinbox byte for byte`: the two trees differ in `README.md` only (`diff -rq`), no code or test line; the
committed captures stay as they were made at `b402642`.*

**The harness** (`harness/`, first line of its README: "HARNESS — receipt scripts and LABELLED copies; nothing here is TiffinBox") holds the
receipt's scripts, the realm document (`realm43.py`), the LABELLED client probe test `ProbeS7BClientTest.java` (a probe's, never the anchor's)
and the plant files: each LABELLED copy is `after/` with ONE file replaced (.r-build.out:13 to .r-build.out:17).

## Runs of record — `receipts.sh`

`bash c10-unit43/receipts.sh` writes `.r-build.out` (trees, the diff of record, the plant copies, the per-runner counts with their plant, the
offline packages), `.r-core.out` (ONE receipt: the issuer on 127.0.0.1:21840, Keycloak by digest as container `c10u43-kc` on 127.0.0.1:21825,
TiffinBox on 127.0.0.1:21820 one JVM at a time — `after/`, the LABELLED copies `ln43` and `ph43`, then `before/`; then the anchor's test
classes offline; F1-F8 as `CHECK … want / got / PASS|FAIL` rows, each with its `CHECK PLANT` row), `.r-exercise.out` (bash AND `zsh -f`, the
answer on 127.0.0.1:21828), `.r-scan.out`, `.r-chk.out`; md5s in `receipts.md5`. Offline over `m2-seed-c10-s5b`; PostgreSQL / Redis are not
started (TiffinBox runs on H2, .r-core.out:18); Chrome is not run — curl plays the browser in the sign-in walks
(.r-core.out:20 to .r-core.out:23), and no sentence of this unit shows a browser.

## The receipt's rows (each `CHECK` row and its `PLANT` row)

- start: one chain of 33 filters (.r-core.out:16), profiles `oauth2` + `resource-server`
  (.r-core.out:17).
- **F1 social login + the account link (units 21, 22):** Asha's walk → `/dashboard` 200 (.r-core.out:24); PLANT on the LABELLED
  copy `ln43` (the link bean's `@Component` removed) → 403 (.r-core.out:69). zoe's own row: 403 on `/dashboard` — no OWNER
  authority (.r-core.out:29).
- **F2 the issuer's token (units 27, 25):** the machine token → `GET /api/v1/orders` 200 · 5 (.r-core.out:31); PLANT one signature
  character changed → 401 `invalid_token` (.r-core.out:32).
- **F3 the list closed (unit 43):** Ravi, Kiran (Basic), zoe (her Keycloak session), the machine token → 403 (.r-core.out:34
  to .r-core.out:37); Asha (Basic and her Keycloak session) → 200 · 4
  (.r-core.out:38, .r-core.out:39); the machine token on Ravi's record → 403
  (.r-core.out:40); Ravi's own record → 200 (.r-core.out:41).
  PLANT = the same four on `before/` (TiffinBox as shipped) → 200 · 4 each (.r-core.out:82 and the three lines after it).
- **The `Accept` pair:** anonymous `GET /api/v1/customers` → 401 with `Accept: application/json`, 302 with `text/html`
  (.r-core.out:42, .r-core.out:43).
- **F4 CSRF (unit 36):** Asha's keyed write (`?days=1`, a valid `Idempotency-Key`) without the CSRF token → 403
  (.r-core.out:46); PLANT the same write with the token → 201 (.r-core.out:48). The S7B probe's 400 had two
  causes, measured: no key → `idempotency-key-missing`; no `days` → a 400 with no problem `type` (.r-core.out:50).
- **F5 headers (unit 39):** `/login` carries `frame-ancestors 'none'` · `same-origin` · `DENY` (.r-core.out:52); PLANT on the
  LABELLED copy `ph43` (the `.headers(…)` customizer removed) → csp and ref empty (.r-core.out:73).
- **F6 method security (unit 31):** MethodSecurityTest 3 / 0 (.r-core.out:88); PLANT `pms` (no `@EnableMethodSecurity`) → 3 / 1,
  red MethodSecurityTest.raviSeesOnlyHimself:50 (.r-core.out:93).
- **F7 Course 9's client:** `orderPage` with the issuer's token → 200 · items 5 (.r-core.out:60); PLANT without the token → 401
  (.r-core.out:61). The client's `customerFields` with the token → 403 (.r-core.out:56) — the list is the
  owner's now; the client is never "working" for the list.
- **F8 the tests (units 41, 43):** SecurityTestToolkitTest 12 / 0 (.r-core.out:89); PLANT `p41` (H2's MockMvc without
  `springSecurity()`) → red SecurityTestToolkitTest.anonymousIsChallengedThroughTheChain:63 (.r-core.out:96); PLANT
  `tp1` (the one token removed) → red ONLY SecurityTestToolkitTest.signedInNonOwnerIsRefusedTheApiListAndTheOwnerReadsIt:137, its L1 line
  (.r-core.out:99). SecurityHeadersTest 2 / 0 (.r-core.out:90); PLANT on `ph43` → 2 / 2 (.r-core.out:103).
  F6 / F8 / F8h are run INSIDE the receipt (offline `test -pl tiffinbox-web -am -Dtest=…`, the reports' counts read).
- Docker images / volumes equal before and after, no `c10u43-*` container left, the three ports free (.r-core.out:104).

## Numbers — each printed by a shipped command

- Web default-test: **51 classes / 192 tests** on `after/` (source, .r-build.out:20), 51 / 191 on `before/` (.r-build.out:25);
  the ITs **6 classes / 15 tests** (source, the same line as 192); client 3 / 6, issuer 1 / 2 (.r-build.out:21, .r-build.out:22). The
  counter's plant: +1 class / +1 test (.r-build.out:30).
- SecurityTestToolkitTest **12**, MethodSecurityTest **3**, SecurityHeadersTest **2** (reports, the F6 / F8 rows above).
- 403 / 200 / 401 / 302; 4 entries; 5 order items; 33 filters (the rows above).
- `mvn -o clean verify` WITH the ITs ×3 on the edited anchor (lane research `_research/ev43-2026-12-10/finish/captures/verify-f1-f3.txt`, not a
  capture of this folder): exit 0 each — web default-test 192 / 0, the `*IT` run 15 / 0 (its reports: 6 classes · 15 tests), client 6 / 0,
  issuer 2 / 0, Downloading 0, no Testcontainers container left. The 12-10 morning lane's red `ElasticsearchIT` start was settled first: the IT
  alone ×3 on the base tree and ×3 on the edited tree, interleaved, 1-min load 4.5-6.4 — 2 / 0 in both executions on all six runs, no start
  timeout (`finish/captures/item1-es-alone.txt`): the same behaviour on both trees; the morning's reds came with a 1-min load of 9-30.

## Notes for the script writer

- **The hook, first breath:** zoe is an account this receipt creates at the identity provider; TiffinBox has no row for her. On TiffinBox
  AS SHIPPED (`before/`) she signs in and asks for the customer list: 200 · 4 (.r-core.out:81). Then one token on one rule line, the
  same request → 403 (.r-core.out:36). Say both facts about zoe together: as shipped, and receipt-made.
- List reads are said as status and count only ("two hundred, four customers"); no body, no name from the list.
- F1's and F5's plants run on LABELLED copies (`ln43`, `ph43`): never "TiffinBox without the link" — "a labelled copy without the link".
- zoe's 403 on `/dashboard` = "no OWNER authority" (her provider account has no row the link could read) — never "no row" alone.
- The machine token: orders 200 · 5, the list 403, Ravi's record 403 (the F2 / F3 rows).
- Course 9's client: `orderPage` 200 · 5 with the token, 401 without; `customerFields` 403 with the token. Never "the client works" for the list.
- The pinning test is the anchor's own (`SecurityTestToolkitTest`); the red line of its plant is on L1 only (.r-core.out:99).
- The three OPEN rows are NOT paid here: C10-14, C10-16e and C10-23 are handed to unit 44, by name.
- curl plays the browser in the walks; no browser is shown.
- The issuer's token length is the issuer's choice and is not said.

**Exercise card (20 words, `wc -w`):** "Ravi, Kiran and the machine token can read every customer. Close GET /api/v1/customers to the owner, and close nothing else."

`exercise/` = the broken file (`before/`'s `TiffinBoxSecurity.java`); `check.sh` runs the answer and reads it, under bash and `zsh -f`:
broken FAIL (.r-exercise.out:2), solution PASS (.r-exercise.out:3), W1 `anyRequest().hasAuthority("OWNER")` REFUSED BY
NAME — the machine token's orders 403 (.r-exercise.out:4), W2 an `/api/v1/**` owner line REFUSED BY NAME — the
machine token's orders 403 AND Ravi's own record 403 (.r-exercise.out:5); the planted near-miss (the token on the owner
POST line) FAIL (.r-exercise.out:6); the same five under `zsh -f` (.r-exercise.out:7 to .r-exercise.out:11).

## Stale readers of the closure

No shipped script reads `GET /api/v1/customers` against a LIVE `c10-tiffinbox`: of the git-tracked scripts naming the list route, those naming
`c10-tiffinbox` use it only as an equality / tree-hash / comment line (lane research `stale43.txt`, with its plant). Unit 35's anchor-README
sentence (`c10-tiffinbox/README.md:352`) stays; the unit 43 note names it as superseded.

## Secrets gate

`harness/scan.sh`: every value this run generated, the scratch path, JWT and auth-header shapes, and ANY 32+ hex or 24+ char base64-shaped
run outside a NAMED allow-line (one per shape, each with its reason, in the script) — .r-scan.out:41; the allow-lines used,
per file, .r-scan.out:6; the plants (incl. a bare 32-hex, a value without a final newline, a 32-hex on a line holding
"md5") each HIT (.r-scan.out:48, .r-scan.out:50), the empty control CLEAN (.r-scan.out:53).

## UNMEASURED

- Chrome (no sentence shows the browser).
- The issuer token's length (not printed).
- The ITs' 6 / 15 are counted from source in this folder's captures; their report count (6 / 15) is lane research (the `verify` runs above).
