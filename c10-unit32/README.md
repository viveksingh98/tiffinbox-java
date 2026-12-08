# Course 10 · unit 32 — Ownership Checks

Anchor change on unit 31's `after` (⚑S5A-2): `before/` = `../c10-unit31/after` (byte-equal tree), `after/` = `../c10-tiffinbox` after this unit.
The diff of record (`.r-build.out`, counted off `diff -ruN before after`): three files, nothing removed —

- `TiffinBoxSecurity.java`: ONE rule line above the catch-all, `requestMatchers("/api/v1/customers/{name}/bill",
  "/api/v1/customers/{name}/bill-link").access(billOwner())`, and the manager `billOwner()`: a signed-in user whose name is the path's
  `{name}`, or who holds OWNER (+ a comment line and a Javadoc paragraph).
- `OwnershipTest.java` (NEW, 7 tests through TiffinBox's chain over HTTP Basic): Ravi refused Meera's bill and link; Ravi's own bill and link;
  Asha (OWNER) reads Meera's; no one signed in is asked to sign in; a link Asha minted for Meera opens for Ravi. No test counts rows.
- `README.md` (the anchor's dated note).

**The shipped choice (declared before any edit, `_research/ev32-2026-12-07/DECLARED.txt`): way 1, request rules.** `CustomerBills` stays
`final` and unchanged (a request rule needs no proxy). `/bill` and `/bill-link` are ruled per name; the signed download
(`/bill/signed`) is NOT: `CustomerBills.java:47-61` says the link carries its own signature and calls it "the pattern a presigned URL follows" —
the mint is where identity belongs, and the mint is ruled. The signed route stays under the catch-all (signed in). No dependency added
(BOOT-INF/lib names equal; `spring-security-data` not in the jar).

## The BLOCK (the brief's AMENDMENT §U32 order) — filed under `spring-security-complete/_research/ev32-2026-12-07/b/`

1. **verify WITH the ITs ×3 + plants** (`b/verify-v1..v3.txt` + logs, `b/plants.txt` + `plant-*.log`): each `mvn -o -B clean verify` exit 0
   on a `cp -c` copy, web 162 / ITs 15 / client 6 / issuer 2, `OwnershipTest` 7/0F0E, Downloading 0 (counts off each run's own log; `uptime`
   at each head, load gate as ev30-finish's rule). Plants, each ONE edit, only `OwnershipTest` run: the rule line removed → red
   `raviIsRefusedMeerasBill:54` and `raviIsRefusedMeerasBillLink:73`; the owner branch removed → red `ashaGetsMeerasBill:67` (and the
   signed-link test, whose mint is Asha's); bill-link left out of the matcher → red `raviIsRefusedMeerasBillLink:73`; the signed-in check
   removed → red `anonymousIsAskedToSignIn:87`; the signed download ruled per name too → red `aSignedLinkIsItsOwnProof:93`; control green 7/7.
   A first run on a draft test (`b/v0/`) was green too; the test then changed (the anonymous case now names the anonymous user's own name, so
   the plant can turn it red) and the three runs above are on the tree as committed.
2. **The ways on the REAL route, ×3** (`b/core-r1..r3.txt`, block W; every receipt run's `.r-core.out`): one tree (after/ +
   `harness/mkw.py`: `Ev32Ways.java`, `Ev32Sql.java`, two one-line edits), ONE JVM life; the request's `X-Ev32-Way` header picks the way — the
   same tree, the same user, the same request, one thing changed. The declared NEW non-final service the harness `CustomerBills` calls:
   `Ev32Ways.BillAccess`. The O block re-taken on after/'s own jar (block Aa, method security ON). The hook re-taken on before/'s own jar
   (block Bx).
3. **SQL statements per request per way** (block W): a datasource proxy written for the harness (`Ev32Sql.java`, `java.lang.reflect.Proxy`
   over every DataSource bean, counting each execute call a statement receives), read before and after each request by a filter ahead of
   Spring Security's chain. H2's own query statistics were tried first and read 0 for every request (`b/core-r0-h2stats/`, not used).
4. **The rename, measured ×3** (block RN): Ravi signs in on the form, reads Spring Security's `GET /logout` page (it carries the session's
   CSRF token), then `PATCH /api/v1/customers/Ravi` (merge patch, name Ravindra) — without the token 403, with it 200. Then the ways as Ravi.

**S10.2 by capture** (block S10.2): before/'s and after/'s web jars, no profile — 29 filters each, the chain's DEBUG line byte-equal,
WARN / ERROR lines 4 vs 4 by text with full logger names, 0 differing, 0 under `org.springframework.security` (the four: Netty's DNS
fallback, Flyway's H2 version note, SpringDoc's two "enabled by default" lines). A request rule adds no filter.

## What the ways answered (`.r-core.out`, block W unless named)

| Row | anchor (none) | way 1 rule | way 2a SpEL | way 2b bean | way 3 query | 3w (no owner branch) |
|---|---|---|---|---|---|---|
| Ravi → Meera | 200, 626 B (:43) | 403 (:54) | 403 (:65) | 403 (:76) | 404 (:87) | 404 (:98) |
| Ravi → Ravi | 200, 595 B (:45) | 200 (:56) | 200 (:67) | 200 (:78) | 200 (:89) | 200 (:100) |
| Asha → Meera | 200 (:47) | 200 (:58) | 200 (:69) | 200 (:80) | 200 (:91) | **404 (:102)** |
| Ravi → Zed (nobody) | 404 (:49) | 403 (:60) | 403 (:71) | 403 (:82) | 404 (:93) | 404 (:104) |
| statements, Ravi → Meera | 1 (:44) | 1 (:55) | 1 (:66) | 2 (:77) | 2 (:88) | 2 (:99) |
| statements, Asha → Meera | 1 (:48) | 1 (:59) | 1 (:70) | 1 (:81) | 1 (:92) | 2 (:103) |

Every 200 receipt prints the CSV's first line, `day,customer,meals,price per meal,amount`. The one statement every request makes is the
sign-in's user lookup (`select app_user`); the customer is read from TiffinBox's own cache once warm (warm pass :36-41). Way 2b's bean and
way 3's query each add one statement (`select app_user+customer`) for a customer, none for the owner (2b's owner branch returns first; the
bean's calls are counted beside it: 1 → 5, :77-85). A name nobody has costs the uncached customer lookup (:50).

The rename (block RN): before it, all five ways give Ravi his bill (:115-119). Without the CSRF token the PATCH is refused (:123); with
the token, 200 and the row is named Ravindra (:125). After it — Ravi's user name is still Ravi — `/Ravi/bill`: 404 for none / 1 / 2a / 3,
403 for 2b (:127-131); `/Ravindra/bill`: ways 1 and 2a 403 (:133-134), ways 2b and 3 200 (:135-136). A name check trusts the name; a
key check follows the row.

## Whose words (each read off a capture line or a source in after/)

| What the viewer sees | Whose | Where |
|---|---|---|
| `{"status":403,"error":"Forbidden","path":…}` for way 1, 2a, 2b, the tokenless PATCH | Spring Boot's error body, after Spring Security's `AccessDeniedHandlerImpl` wrote `Responding with 403 status code` (DEBUG, full logger name; 3 in Aa, 6 in W) | core :13, :27, :109, :123 |
| `{"detail":"no customer named Meera",…,"type":"tag:tiffinbox.example,2026:customer-not-found",…}` (404) | TiffinBox's: `TiffinBoxErrors`' handler for `CustomerNotFound` (`.r-build.out`) | core :87, :102 |
| `{"detail":"the signature does not match this link",…,"title":"Link signature invalid",…}` (403) | TiffinBox's: `CustomerBills`' own refusal | core :22 |
| `302` to `/login` for no one signed in (a curl that also accepts text) | Spring Security's form-login entry point; a JSON-only client gets Basic's 401 (`OwnershipTest`) | core :25 |

## Notes for the script writer

- The hook (measured three times on unit 31's own tree): "Ravi signs in and downloads Meera's bill — two hundred, six hundred and
  twenty-six bytes of someone else's month." Beside it, Ravi's own bill: 595 bytes (`.r-core.out:5`, `:6`). Say the route
  (`/api/v1/customers/{name}/bill`) and the CSV's first line, never "data leaked".
- `rule` (way 1, shipped): one rule over the path's name refuses Ravi (403, `:13`) and serves Asha (`:15`); the class stays final. It
  covers only the paths it names: the rule names the bill and the mint (`:16`); on unit 31's tree the mint gave Ravi a link to Meera's bill
  (`:7`). A link the owner minted still opens for Ravi (`:20`) — on purpose: the link is its own proof; change its name and TiffinBox
  refuses it (`:22`).
- `annotation` (way 2): `@PreAuthorize` over the argument, on a new service that is not final — 403 (`:65`, `:76`). The bean in SpEL is
  called once per request (`:77-85`) and costs one more SQL statement for a customer (`:77`), none for the owner (`:81`).
- `query` (way 3): a query scoped by the owner answers 404 for Meera's bill (`:87`) — the same 404 as a name nobody has (`:93`).
  Without the owner's branch, Asha gets 404 too (`:102`): that is the exercise's wrong solution.
- `compare`: 403 says "exists, not yours"; 404 hides whether it exists. Statements: ways 1 and 2a add none, 2b and 3 add one per
  customer request — counted by a datasource proxy (name it as "a statement counter in the harness").
- `compare` (the rename, measured): after Ravi renames his row to Ravindra, ways 1 and 2a refuse him his own bill (`:133-134`);
  ways 2b and 3 follow the row and serve it (`:135-136`). "A name check trusts the name; a key check follows the row." The rename needed
  the session's CSRF token: without it the PATCH was refused (`:123`) — that refusal is CSRF's, not an ownership rule's.
- `forward`: who may PATCH a customer at all is Unit 35's question (Authorization Bugs: The Top Failure Modes). Spring Security can also
  bind the principal into a Spring Data query — named only, not shown.

## Ports (§P, unit 32 = 21710-21719)

core: 21710 W (the ways) · 21711 RN (the rename) · 21714 Bx (before/'s jar) · 21715 Aa (after/'s jar). 21719 the exercise check.
21890-21899 the ITs during `verify` only.

## The exercise (≤ 25 words on the card)

"Ravi can download Meera's bill. Make /api/v1/customers/{name}/bill refuse him and still serve Asha." (13 words by `wc -w`) Files:
`exercise/TiffinBoxSecurity.java` (broken: before/'s, no ownership rule), `exercise/solution/` (after/'s `TiffinBoxSecurity.java`, way 1
with the owner branch), `exercise/refused/` (`CustomerBills.java` with way 3's scoped query and NO owner branch — REFUSED BY NAME after
its behaviour: Asha 404). `exercise/check.sh DIR` APPLIES every `.java` in DIR over before/, builds the web jar offline, starts it on 21719
and asks, in one JVM life: Ravi → Meera, Asha → Meera, Ravi → Ravi; PASS only on 403 · 200 + the CSV's first line · 200 + the first
line. Run under bash AND `zsh -f` (`.r-exercise.out`). Depends on: JDK 25, mvn, the seed, openssl, perl, curl.

## The receipts (`bash receipts.sh`)

Runs of record ×3 md5-equal (bash 3.2 · bash 5.x · bash 3.2 in a sealed sparse `git clone --shared` in a path with a space); `receipts.md5`
lists every capture cited here: build, core, exercise, scan, chk. `harness/chk32.py`: every check over the captures, each plant red on its
own check (`.r-chk.out`); `scan` has its own check. Timing and load go to `.r-*.run`, never into a capture. Passwords, Basic headers, the
CSRF token and the session cookie are 600 files in the run's scratch folder, never printed; the signed link's `sig` and `expires` are masked.

## UNMEASURED

- Ways 2 and 3 as SHIPPED code: they run in the harness only (the declared service `Ev32Ways.BillAccess`); the anchor ships way 1.
- Lines of code per way (only way 1's added lines are counted, `.r-build.out`); statement counts are the default run's H2 with a warm
  cache — PostgreSQL, a cold cache and profile "dev" (Redis) are not measured.
- Who may rename a customer (any signed-in user may PATCH today) — Unit 35's; not measured here.
- The link's lifetime — not voiced, not measured (Section 5 speaks no duration).
- Spring Security's Spring Data integration (`spring-security-data` is not in the seed) — named only.
