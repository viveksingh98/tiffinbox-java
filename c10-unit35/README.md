# Course 10 · Unit 35 — Authorization Bugs: The Top Failure Modes (ANCHOR CHANGE on unit 34's after)

**What this folder is.** Unit 35 reproduces the top authorization failure modes on TiffinBox and closes them in the anchor. `c10-tiffinbox`
is edited; `before/` is unit 34's `after/` (tree `1cc77580`) and `after/` is the edited anchor, both real trees. Harness rows run on
labelled copies made by `harness/mk35.py` (never shipped): S = `before/` + unit 32's statement counter (`Ev32Sql`), C = `after/` + the
counter, O = C with the PATCH line made owner-only (the exercise's wrong solution), N = C with the signed-in name taken out of the key's
fingerprint.

Run the receipts: `bash c10-unit35/receipts.sh` (JDK 25, Maven offline over the seed `m2-seed-c10-s5b`, openssl, perl). It builds
`after/`, `before/` and the four harness trees, counts the diff of record, runs `harness/core35.sh` three times (r1, r2, r3), the exercise
under bash and `zsh -f`, a scan and `harness/chk35.py`, and writes `receipts.md5`.

## The edit set (the diff of record, counted by command in `.r-build.out`)
BLUE S5B's chosen edit set (tree C, AMENDMENT §U35 items 1-4), applied by hand on unit 34's `after/`:
- `TiffinBoxSecurity` — five rule lines below unit 32's bill line, above `anyRequest()` (`.r-build.out:16`): GET a customer's record and a
  pause by its id → `billOwner()` (GET only: a rule without a method would answer the PATCH first, `.r-build.out:22`); POST a pause →
  `billOwner()`; PATCH a customer → `billOwner()` (the customer on his own row, or the owner); POST `/customers`, `/customers/import`,
  `/api/v1/billing-runs` → `hasAuthority("OWNER")`; GET `/customers` (the old list) and a run → `hasAuthority("OWNER")`.
- `CustomerPatches` — the price is the owner's: a changed `pricePerMeal` from a caller without OWNER is refused before any write
  (`.r-build.out:23`).
- `IdempotencyKeyFilter` — the fingerprint carries the signed-in name, unconditional; its class Javadoc says so (`.r-build.out:24`).
- Tests: `CustomerAuditByTest.ashaAddsRaviChanges` rewritten (it asserted a customer changing a row that is not his — the bug itself:
  now Ravi is refused Asha's customer, and changes his own row and back); `AuthorizationBugsTest` new, six tests, each write with its
  session's CSRF token and a stored-value witness (`.r-build.out:25`). The anchor README's test line and a dated note.
- No migration (both Flyway history pins stay; `.r-build.out:26`), no dependency (`.r-build.out:28`).

## The BLOCK (AMENDMENT §U35 order) — filed under `spring-security-complete/_research/ev35-2026-12-08/captures/`
1. Edit set DECLARED first (`DECLARED.txt`). `mvn -o -B clean verify` WITH the ITs, three runs (`verify-v1..v3.txt`), exit 0 each,
   Downloading 0: web 173 / ITs 15 / client 6 / issuer 2; `AuthorizationBugsTest` 6/0, `CustomerAuditByTest` 3/0, `KitchenHierarchyTest`
   5/0, `OwnershipTest` 7/0, `CustomerPatchesTest` 13/0, `IdempotencyKeyTest` 8/0, `BillingRunsTest` 4/0; both Flyway history pins at 9 rows.
   A fourth run on the committed tree (`verify-v4.txt`, the anchor README note added after v3) reads the same. Plants (`plants.txt`), each
   one edit, red on its own assertion line, control green: the GET read line removed → `raviIsRefusedMeerasRecord:74` +
   `raviIsRefusedAPauseOnMeera:91`; the POST pause line → `raviIsRefusedAPauseOnMeera:86`; the PATCH line → `raviCannotSetHisOwnPrice:114`
   + `ashaAddsRaviChanges:57`; the POST owner line → `raviIsRefusedTheOwnersWrites:125`; the GET owner line → `raviIsRefusedARun:142` +
   `raviIsRefusedMeerasRecord:76`; the price rule → `raviCannotSetHisOwnPrice:100`; the fingerprint line → `ashaReplayingRavisKeyIs422:155`.
2. BLUE's `u35b` R1-R7 re-taken on unit 34's `after` ×3 (`.r-core.out`, S beside C on one jar set, one thing changed per control).
3. O (the wrong solution) ×3 (`.r-core.out`, row set O), before the exercise card.
4. The kitchen login Kiran on S and C ×3 (row sets K35).
5. The list route: **left open, named** (default; no measurement budget spent on ruling it): `GET /api/v1/customers` on C — Ravi 200,
   Kiran 200, every customer's name (`.r-core.out:187`, `.r-core.out:188`).
6. Profile "dev"'s `POST /dishes` as Ravi: UNMEASURED (named below).

## The rows (`.r-core.out`, r1 lines; every row ×3 — chk35 counts each in r1, r2 and r3)
| row | S (unit 34's after) | C (after/, SHIPPED) | capture |
|---|---|---|---|
| **hook**: Ravi PATCHes his own `pricePerMeal` to 1 (his CSRF token) · stored, read by Asha | 200 · 1 | **403** "only the owner sets a price" · 120 (2 `select customer`, no update) | `.r-core.out:42` · `.r-core.out:136` |
| Ravi → Meera's record | 200 (her price) | 403 | `.r-core.out:21` · `.r-core.out:111` |
| Ravi → his own record · Asha → Meera's | 200 · 200 | 200 · 200 | `.r-core.out:112` |
| Ravi → the old list `GET /customers` | 200 (every price) | 403 | `.r-core.out:24` · `.r-core.out:114` |
| Ravi → `GET /api/v1/customers` | 200 | **200 — stays open** | `.r-core.out:115` |
| Course 9 unit 26's eight writing handlers as Ravi (counted by `grep` over the eight status lines) | **7 of 8 ran** (3 inserts, 2 updates, 1 `insert pause`, 1 run; `/shutdown` 403) | **0 of 8**, 8 refused 403 | `.r-core.out:50` · `.r-core.out:140` |
| Ravi adds Zed (`POST /customers` JSON) | 201, 1 `insert customer`, Zed 200 | 403, 0 statements, Zed 404 | `.r-core.out:33` · `.r-core.out:123` |
| Ravi pauses Meera with his own key | 201, `insert pause` | 403, 0 statements | `.r-core.out:75` · `.r-core.out:162` |
| Ravi starts a billing run | 202 | 403 | `.r-core.out:48` · `.r-core.out:138` |
| Ravi's own meal type → VEGAN | 200 | **200, stored VEGAN** | `.r-core.out:143` |
| Ravi → Meera's row (unit 06's shape) | 200, stored | 403, unchanged | `.r-core.out:57` · `.r-core.out:148` |
| Ravi → the run Asha started | **200 with every customer's bill** | 403 (Asha 200) | `.r-core.out:65` · `.r-core.out:155` |
| Ravi with Meera's key on her pause route | 201, Meera's stored answer, 1 statement | 403, 0 statements (the chain answers before the key is read) | `.r-core.out:72` · `.r-core.out:162` |
| Asha (allowed on Meera's pauses) with Meera's key | — | **422** in TiffinBox's words, 1 statement (N, the name out: 201 Meera's stored pause, 1 statement) | `.r-core.out:168` · `.r-core.out:236` |
| Meera repeats her own request | replay | replay, 1 statement | `.r-core.out:171` |
| a pause read by its id — Ravi | 200 | 403 | `.r-core.out:83` · `.r-core.out:173` |
| **O** (PATCH owner-only): Ravi's own meal type · unit 32's rename | — | 403 · 403 (Ravindra 404) | `.r-core.out:206` · `.r-core.out:217` |
| unit 32's rename (Ravi → Ravindra) on C | 200 | 200 (Ravindra 200, Ravi 404) | `.r-core.out:193` |
| Kiran (KITCHEN) → Meera's record · the old list · a run · Meera's pause | 200 each | 403 each (Asha 200 each, beside it) | `.r-core.out:86` · `.r-core.out:182` |
| Kiran pauses Meera (his CSRF token) | 201 | 403, 0 statements | `.r-core.out:94` · `.r-core.out:185` |
| unit 34's `/kitchen`: Kiran · Asha · Ravi | — | 200 · 200 · 403 | `.r-core.out:190` |
| Y1 Ravi's PATCH WITHOUT the session's token (labelled `CsrfFilter`'s, never counted as a fix) | — | 403, row unchanged | `.r-core.out:196` |
| S10.2: before/ vs after/ — filters · chain line · WARN lines by text | 29 / 29 · byte-equal · 4 vs 4, 0 differing, 0 from Spring Security | | `.r-core.out:8` |

What the hierarchy does for Asha on the kitchen rows: nothing is needed — every C row that refuses Kiran is answered by `billOwner()`
(the name, or OWNER) or `hasAuthority("OWNER")`, and Asha holds OWNER directly; `OWNER > KITCHEN` gives her nothing on these routes
(`billOwner()` is hand-built and does not read the bean, unit 34's README).

## Whose words
| body / line | whose | read off |
|---|---|---|
| `{"detail":"only the owner sets a price","status":403,"title":"Forbidden"}` | TiffinBox's (`CustomerPatches`, a problem detail) | `.r-core.out:136` |
| `{"detail":"This Idempotency-Key was first used with a different request. Use a new key for a new request.",…,"status":422}` | TiffinBox's (`IdempotencyKeyFilter`) | `.r-core.out:168` |
| `{"status":403,"error":"Forbidden","path":…}` (every rule refusal) | Spring Boot's error body; the refusal is Spring Security's authorization filter | `.r-core.out:111` |
| the tokenless PATCH's 403 (same body) | `CsrfFilter`'s — CSRF, not authorization; unit 36 | `.r-core.out:196` |
| Zed / Ravi 404 witnesses | TiffinBox's not-found answer, read as a status only | `.r-core.out:123` |

## Notes for the script writer
- Hook: "Ravi, a customer, sets his own price per meal to one. TiffinBox answers two hundred and stores it." — S: 200, stored 1, read
  back by Asha (`.r-core.out:42`); after the fix: 403 in TiffinBox's words, stored 120 (`.r-core.out:136`).
- The four modes (the amendment's names), each S then C:
  1. IDOR on a read — the record, the old list, the pause, the run: Ravi 200 on S, 403 on C (`.r-core.out:21`,
     `.r-core.out:111`; `.r-core.out:65`, `.r-core.out:155`).
  2. IDOR on a write — Ravi pauses Meera's tiffins with his own key (S 201 `insert pause`, `.r-core.out:75`) and changes
     Meera's row (S 200, `.r-core.out:57`); C 403 each, nothing written.
  3. Broken function-level access — Ravi's own price, adding customers, starting a run: 7 of Course 9 unit 26's 8 writing handlers
     ran as Ravi on S, 0 of 8 on C (`.r-core.out:50`, `.r-core.out:140`).
  4. The key not its caller's — after the pause line Ravi never reaches the key (0 statements, `.r-core.out:162`); a
     principal the rule allows still could: with the name out of the fingerprint Asha gets Meera's stored pause (`.r-core.out:236`); with it,
     422 (`.r-core.out:168`).
- Statements are the counter's (unit 32's datasource proxy, harness-only): 4 when the pause route runs, 1 for a replay or a 422, 0 when
  the chain refuses.
- Harness-only: the statement counter and the O / N trees are labelled harness copies; every status above is TiffinBox's own route.
- Whose words: the price refusal and the 422 are TiffinBox's; the plain 403 bodies are Boot's error body on Spring Security's refusal; a
  write refused without its CSRF token is `CsrfFilter`'s and proves CSRF only (one sentence, then forward to unit 36, "CSRF: The Attack,
  Then the Defence").
- What STAYS OPEN after this unit, on screen: `GET /api/v1/customers` lists every customer to any signed-in user — Ravi 200 and Kiran
  200 on C (`.r-core.out:187`, `.r-core.out:188`); profile "dev"'s `POST /dishes` was not asked.
- Unit 06's test now has Ravi refused on Asha's customer, and changing his own row. Unit 32's rename still works on C (`.r-core.out:193`).
- Exercise card (20 words): "Ravi can set his own price. Make the price the owner's — and keep Ravi changing his own meal type."

## Ports (§P, unit 35 = 21740-21749)
Bx 21744 · Aa 21745 · S 21740 · C 21741 · O 21742 · N 21743 · the exercise 21749. The ITs use their own block only during `verify`.

## The exercise (≤ 25 words on the card)
Card: "Ravi can set his own price. Make the price the owner's — and keep Ravi changing his own meal type." The learner's file is
`CustomerPatches.java`; `exercise/CustomerPatches.java` is S's (broken), `exercise/solution/` after/'s. `check.sh` asks six requests in one
JVM (Ravi's own price + its stored value, Ravi's own meal type + its stored value, Ravi on Meera's row, Asha sets Meera's price) and passes
only on 403 · 120 · 200 · VEGAN · 403 · 200. Refused by name: `exercise/refused/` (the PATCH line made owner-only — Ravi's own meal type
403) and `exercise/nearmiss/` (the PATCH line removed — Meera's row opens to Ravi). `.r-exercise.out`, bash and `zsh -f`.

## The receipts (`bash receipts.sh`)
Three runs of record, md5-equal: bash 3.2 (publish), bash 5.x, bash 3.2 in a sealed sparse clone in a path with a space
(`_research/ev35-2026-12-08/receipts/`). `receipts.md5` lists build, core, exercise, scan, chk.

## Stale elsewhere (listed, not edited; each read with grep)
- `c10-unit06/README.md:24`: "Ravi patches → `Asha/Ravi`" — on this anchor Ravi's PATCH of Asha's customer is 403 (the test is rewritten).
- `c10-unit32/README.md:92` and `:121`: who may PATCH / rename a customer left to unit 35 ("any signed-in user may PATCH today") — now
  answered: the customer on his own row (price excepted) or the owner.
- `c10-unit34/README.md:95` (and its row table): what the kitchen login "still reads until unit 35" — on this anchor 403 each.
- Course 9's units (26's write routes, 04's idempotency fingerprint) were NOT scanned for wording this anchor contradicts — owed to the
  script lane.

## UNMEASURED
- Profile "dev"'s `POST /dishes` as Ravi (BLOCK (6)) — not asked.
- `GET /api/v1/customers` ruled to OWNER with the resource-server tests changed — not attempted (the list stays open, named).
- F0 (a read line without a method above the PATCH line) on this tree — not re-taken (BLUE: on C it changes no answer).
- Unit 31's `visibleCustomers()` as a receipt row: no shipped route calls it; only `MethodSecurityTest` (3/0 in `verify-v1.log:604`)
  covers it.
- A per-field PATCH rule beyond the price (only the price is the owner's).
