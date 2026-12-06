# Course 10 · unit 29 — Request-Level Authorization

**Anchor change (the first of Section 5, on unit 27's `after`; unit 28 was a harness unit).** `before/` is a frozen copy of
`../c10-unit27/after`; `after/` is `../c10-tiffinbox` byte for byte at this commit. The rule list in `TiffinBoxSecurity` is UNCHANGED; the
change adds one test class and the anchor README's dated note (`.r-build.out`: the files, 0 removed lines, main sources the same):

| file | what |
| --- | --- |
| `tiffinbox-web/src/test/java/com/tiffinbox/web/OwnerRoutesTest.java` | one MockMvc test per owner route through TiffinBox's own chain (HTTP Basic, the users table): Ravi 403 on `/revenue`, `/kitchen`, `/dashboard`; Asha 200 on each |
| `README.md` (anchor) | a dated "since unit 29" note |

**Why `/revenue` and not `/revenue/**` (BLOCK (4)).** Under the profile `dev` a handler for `GET /revenue/by-customer` exists (`Revenue.java`,
`@Profile("dev")`), but `dev` needs Postgres, Redis, MongoDB and Elasticsearch running (`application-dev.yaml`; this unit runs no container),
so Ravi on dev's route was NOT asked. What WAS measured, on the default run at DEBUG (`.r-core.out`, Pd): Ravi `GET /revenue/by-customer` →
`FilterChainProxy : Secured GET /revenue/by-customer`, then 404 "No static resource" — the exact matcher `/revenue` does not cover the sub-path,
and the chain lets Ravi through. The anchor change therefore keeps the rule list as it is, and **dev's route is UNMEASURED** (named below).

## The BLOCK (S10.88 / S10.106; the brief's AMENDMENT §U29 order) — filed under `spring-security-complete/_research/ev29-2026-12-06/`

1. **The route census against every route source** (RED #590) — `.r-census.out`, ×3 identical at evidence (`captures/census-r1..r3.txt`).
   THE ACCESS CHANGE, named: the JVM runs with `--management.endpoints.web.exposure.include=health,mappings,prometheus` (a run setting; the
   shipped list is `health,prometheus`), and `/actuator/mappings` is read by Asha WITH both factors (form sign-in + her TOTP code from the
   anchor's own `scripts/TotpCode.java`) — the owner line is untouched. Ravi → 403, Asha (password only) → 302 to `/login/totp`, Asha (two
   factors) → 200. Every route source of that start: dispatcher-servlet rows 47 (handler-method 37 + resource handlers 10), servlets 1, servlet
   filters 10. Reconciled:
   - **TRACE 27 → 37:** the 37 handler-method rows are 33 distinct (methods, path) + 4 `produces` / `consumes` variants (`/error` html,
     `GET /dashboard` html, the two `PATCH` media types, the form `POST /customers`); the 33 = the TRACE census's 27 (all present, 0 TRACE-only)
     + 6 rows Spring MVC's TRACE lines never print: `/error` (BasicErrorController) and Actuator's 5 (`/actuator`, `health`, `health/**`,
     `mappings` — present only because of the access change — and `prometheus`).
   - **S1's 36 → today's 37:** S1's own tree (`../c10-unit01/after` = `../c10-unit02/before`, built from the seed, its mappings read with the same
     run setting; S1 has no chain) gives 46 rows (36 handler + 10 resource); **46 rows equal today's field for field** (controller, methods,
     pattern, method name, consumes, produces); **one row added since S1: `POST /account/sessions/end-all` → `TiffinBoxSessions.endAll`**; 0 rows
     only in S1.
   - **Every GET-answering row asked as Ravi, Asha (password) and Asha (two factors)** — the table below, read off `.r-census.out`.
   - **Derived by the shipped command** (`harness/census29.py table`): of the **20 distinct GET paths Spring MVC maps** (21 GET handler rows, not
     `/actuator`, not `/error`), **3 refuse Ravi** (`/dashboard`, `/kitchen`, `/revenue`) and **17 answer him as they answer Asha** — U35's "17"
     re-derived from this table; Actuator's `/actuator`, `/actuator/mappings`, `/actuator/prometheus` refuse Ravi (403) and send Asha for her
     second factor (302); `health` answers everyone; the 10 resource-handler rows answer Ravi as Asha (404 for the paths asked).
     Ledger row C10-15 ("who may call", read side): this table is what pays it — the lane does not edit the ledger.
2. **The test set + `mvn -o -B verify` WITH the ITs ×3** (`harness/verify29.sh`, each started at 1-min AND 5-min load < 8, printed): exit 0 ×3;
   reactor TiffinBox + Core, Web, Client, Issuer SUCCESS; web 147 / web ITs 15 / client 6 / issuer 2, 0 F 0 E each run (web was 141 at unit 27:
   +6 = `OwnerRoutesTest` 6/0F0E); Downloading 0; Testcontainers left 0. **Plant** (`harness/plants29.sh`, the broad line ADDED above the owner
   line): `OwnerRoutesTest` red on its own three assertion lines — `raviIsRefusedTheRevenue:35`, `raviIsRefusedTheKitchen:40`,
   `raviIsRefusedTheDashboard:45`, each `expected: 403 but was: 200`; **control** (the same line below the owner line) 6/0F0E green.
3. **core's A / C / Dc and the LITERAL wrong solution W, ×3 on the same tree** (`harness/core29.sh`; C / Dc / W are one jar, the harness tree =
   after/ + `harness/tw.diff` = the S5A probe's filed switch + one `wrong` option; never shipped): see `.r-core.out`.
4. **Profile dev** — not run (above); **the firewall's 400s attributed at DEBUG** (`.r-core.out`, Pd) — the whose-words table.

## Whose words (each read off a capture line or a class in the jar)

| what the client or the log shows | whose | where |
| --- | --- | --- |
| `{"status":403,"error":"Forbidden","path":"/revenue"}` | Spring Boot's error body (the error dispatch, permitted by TiffinBox's first rule) | `.r-core.out` A / Dc |
| `AccessDeniedHandlerImpl : Responding with 403 status code` | Spring Security's log line (DEBUG) | `.r-core.out` Pd |
| 302 → `/login/totp?factor.type=totp&factor.reason=missing` | TiffinBox's chain: `defaultDeniedHandlerForMissingAuthority(LoginUrlAuthenticationEntryPoint("/login/totp"), FACTOR_TOTP)` | `.r-census.out` |
| `java.lang.IllegalStateException: Can't configure dispatcherTypeMatchers after anyRequest` (the start stops) | Spring Security's `AbstractRequestMatcherRegistry` (spring-security-config 7.1.3) | `.r-core.out` L; the jar's three strings in `.r-build.out` ("read off the jar", not each measured) |
| `/revenue;x=1`, `//revenue`, `/./revenue` (sent as-is, `curl --path-as-is`) → 400; the log: `Rejecting request due to: The request was rejected because the URL contained a potentially malicious String ";"` (and `"//"`; for `/./revenue`: `… because the URL was not normalized.`) | Spring Security's `HttpStatusRequestRejectedHandler` (logger `s.s.w.f.HttpStatusRequestRejectedHandler`), the exception `RequestRejectedException` from `StrictHttpFirewall` | `.r-core.out` Pd |
| the 400's JSON body `{"status":400,"error":"Bad Request",…}` | Spring Boot's error body | `.r-core.out` Pd |
| `/revenue%2F` → 400 as an HTML page "HTTP Status 400 – Bad Request" | Tomcat's own error page (the request never reaches the chain's log) | `.r-core.out` Pd |
| 404 `{"detail":"No static resource …","title":"Not Found"}` | Spring MVC's resource handling (after the chain logged `Secured GET …`) | `.r-core.out` Pd |

## Notes for the script writer

- The hook (AMENDMENT §U29): "Add one line above TiffinBox's owner rule — and Ravi, a customer, reads the month's revenue: two hundred. Spring
  Security starts without a word of warning." By capture: C → Ravi `GET /revenue` 200 `{"monthRevenue":24300}`, `/kitchen` 200, `/dashboard`
  200 (all four customers' names); the start's WARN lines equal A's by TEXT (4 vs 4, 0 differing), none from a Spring Security logger.
- The control is the SAME line one position lower (Dc): 403 each. The wrong solution W (a second `/revenue` owner line under `/**`): Ravi
  still 200 — first match wins, the second owner line is never reached.
- `loud`: "Spring Security refuses any rule written after `anyRequest()` — the start stops" (measured with `anyRequest()` first; the other two
  refusal strings are shown as read off the jar).
- The census sentence: "Of the 20 GET paths Spring MVC maps, only the three owner routes refuse Ravi; Actuator's paths sit behind their own owner
  line — Ravi 403 there too, and Asha is sent for her second factor." Say "GET paths Spring MVC maps", not "TiffinBox's routes".
- Anonymous `GET /revenue` → 302 to `/login` (form login), not 401.
- `docs` (AMENDMENT #594): CVE-2026-59333 (`hasIpAddress` / `IpAddressMatcher`) and CVE-2026-59273 (`ELRequestMatcher`) — "documentation",
  "clear on this pin" by `_research/s5a-probe-2026-12-06/advisory/s5a-modules-read-pin.txt`; 59273 by NUMBER ONLY (its advisory text is not on
  disk; not fetched).
- No duration words: nothing in this unit's captures is a duration.

## Ports (§P, unit 29 = 21680-21689)

21680 census (after/, the access change) · 21681 S1's tree in the census, A in core · 21682 C · 21683 Dc · 21684 W · 21685 L (never starts) ·
21686 Pd (DEBUG) · 21688 the exercise check · 21890-21899 the ITs during `verify` only.

## The exercise (≤ 25 words on the card)

"A new line `requestMatchers("/**").authenticated()` lets Ravi read `/revenue`. Make the owner routes refuse him again." Files:
`exercise/TiffinBoxSecurity.java` (broken: the line above the owner line), `exercise/solution/` (the line below it), `exercise/refused/` (a
second `/revenue` owner line under `/**` — REFUSED BY NAME). `exercise/check.sh` APPLIES the file (built into after/'s web jar offline, started
on 21688) and asks Ravi `/revenue`, `/kitchen`, `/dashboard` and Asha `/revenue`; PASS only on 403 ×3 and 200. Run under bash AND `zsh -f`
(`.r-exercise.out`). Depends on: JDK 25, mvn, the seed, openssl, perl, curl.

## The receipts (`bash receipts.sh`)

Runs of record ×3 md5-equal (bash 3.2 · bash 5.x · bash 3.2 in a sealed sparse `git clone --shared` in a path with a space); `receipts.md5`
lists every capture cited here: build, census, core, exercise, scan, chk. `harness/chk29.py`: every check over the captures, each plant red on
its own check (`.r-chk.out`). Timing and load go to `.r-*.run`, never into a capture.

## The route table (read off `.r-census.out`: path · kind · handler · Ravi · Asha password · Asha two factors)

| path (asked) | kind | handler | Ravi | Asha (password) | Asha (two factors) |
| --- | --- | --- | --- | --- | --- |
| `/**` (`/x`) | resource/other | ResourceHttpRequestHandler | 404 | 404 | 404 |
| `/actuator` (`/actuator`) | handler | WebMvcLinksHandler | 403 | 302 | 200 |
| `/actuator/health` (`/actuator/health`) | handler | OperationHandler | 200 | 200 | 200 |
| `/actuator/health/**` (`/actuator/health/x`) | handler | OperationHandler | 404 | 404 | 404 |
| `/actuator/mappings` (`/actuator/mappings`) | handler | OperationHandler | 403 | 302 | 200 |
| `/actuator/prometheus` (`/actuator/prometheus`) | handler | OperationHandler | 403 | 302 | 200 |
| `/api/v1/billing-runs/{id}` (`/api/v1/billing-runs/1`) | handler | BillingRuns | 404 | 404 | 404 |
| `/api/v1/customers` (`/api/v1/customers`) | handler | CustomerFields | 200 | 200 | 200 |
| `/api/v1/customers/{name}` (`/api/v1/customers/Meera`) | handler | CustomerReads | 200 | 200 | 200 |
| `/api/v1/customers/{name}/bill` (`/api/v1/customers/Meera/bill`) | handler | CustomerBills | 200 | 200 | 200 |
| `/api/v1/customers/{name}/bill-link` (`/api/v1/customers/Meera/bill-link`) | handler | CustomerBills | 200 | 200 | 200 |
| `/api/v1/customers/{name}/bill/signed` (`/api/v1/customers/Meera/bill/signed`) | handler | CustomerBills | 400 | 400 | 400 |
| `/api/v1/customers/{name}/pauses/{id}` (`/api/v1/customers/Meera/pauses/1`) | handler | CustomerPauses | 404 | 404 | 404 |
| `/api/v1/orders` (`/api/v1/orders`) | handler | OrderPages | 200 | 200 | 200 |
| `/api/v1/orders/{id}` (`/api/v1/orders/1`) | handler | OrderResources | 200 | 200 | 200 |
| `/customers` (`/customers`) | handler | TiffinBoxServer | 200 | 200 | 200 |
| `/customers/feed` (`/customers/feed`) | handler | CustomerFeed | 410 | 410 | 410 |
| `/customers/new` (`/customers/new`) | handler | DashboardPage | 410 | 410 | 410 |
| `/customers/{name}` (`/customers/Meera`) | handler | TiffinBoxServer | 410 | 410 | 410 |
| `/dashboard` (`/dashboard`) | handler | DashboardPage | 403 | 200 | 200 |
| `/dashboard` (`/dashboard`) | handler | TiffinBoxServer | 403 | 200 | 200 |
| `/error` (`/error`) | handler | BasicErrorController | 500 | 500 | 500 |
| `/kitchen` (`/kitchen`) | handler | TiffinBoxServer | 403 | 200 | 200 |
| `/revenue` (`/revenue`) | handler | TiffinBoxServer | 403 | 200 | 200 |
| `/swagger-ui.html` (`/swagger-ui.html`) | handler | SwaggerWelcomeWebMvc | 302 | 302 | 302 |
| `/swagger-ui/**` (`/swagger-ui/x`) | resource/other | ResourceHttpRequestHandler | 404 | 404 | 404 |
| `/swagger-ui/*index.html` (`/swagger-ui/xindex.html`) | resource/other | ResourceHttpRequestHandler | 404 | 404 | 404 |
| `/swagger-ui/*swagger-initializer.js` (`/swagger-ui/xswagger-initializer.js`) | resource/other | ResourceHttpRequestHandler | 404 | 404 | 404 |
| `/v3/api-docs` (`/v3/api-docs`) | handler | OpenApiWebMvcResource | 200 | 200 | 200 |
| `/v3/api-docs.yaml` (`/v3/api-docs.yaml`) | handler | OpenApiWebMvcResource | 406 | 406 | 406 |
| `/v3/api-docs/swagger-config` (`/v3/api-docs/swagger-config`) | handler | SwaggerConfigResource | 200 | 200 | 200 |
| `/webjars/**` (`/webjars/x`) | resource/other | ResourceHttpRequestHandler | 404 | 404 | 404 |
| `/webjars/*swagger-ui/**` (`/webjars/xswagger-ui/x`) | resource/other | ResourceHttpRequestHandler | 404 | 404 | 404 |
| `/webjars/*swagger-ui/*index.html` (`/webjars/xswagger-ui/xindex.html`) | resource/other | ResourceHttpRequestHandler | 404 | 404 | 404 |
| `/webjars/*swagger-ui/*swagger-initializer.js` (`/webjars/xswagger-ui/xswagger-initializer.js`) | resource/other | ResourceHttpRequestHandler | 404 | 404 | 404 |
| `/webjars/*swagger-ui/5.35.1/*index.html` (`/webjars/xswagger-ui/5.35.1/xindex.html`) | resource/other | ResourceHttpRequestHandler | 404 | 404 | 404 |
| `/webjars/*swagger-ui/5.35.1/*swagger-initializer.js` (`/webjars/xswagger-ui/5.35.1/xswagger-initializer.js`) | resource/other | ResourceHttpRequestHandler | 404 | 404 | 404 |

Write rows (listed, never sent): 9 — `PATCH /api/v1/customers/{name}` (application/json-patch+json) → CustomerPatches.jsonPatch; `PATCH /api/v1/customers/{name}` (application/merge-patch+json) → CustomerPatches.merge; `POST /account/sessions/end-all` → TiffinBoxSessions.endAll; `POST /api/v1/billing-runs` → BillingRuns.startBillingRun; `POST /api/v1/customers/{name}/pauses` → CustomerPauses.add; `POST /customers` → TiffinBoxServer.add; `POST /customers` (application/x-www-form-urlencoded) → DashboardPage.add; `POST /customers/import` (multipart/form-data) → CustomerImport.importCsv; `POST /shutdown` → TiffinBoxServer.shutdown.

## UNMEASURED

- Ravi on `GET /revenue/by-customer` under the profile `dev` (its handler exists only there; needs four services) — so `/revenue/**` was NOT
  added; whether dev's route should be owner-only is RED's / the script's to name.
- The write routes (9 rows, listed above, never sent) — U35.
- Whose words for any 400 other than the four paths asked here (three attributed to Spring Security's firewall at DEBUG, `%2F` to Tomcat's page).
  Note: without `--path-as-is` curl removes `/./` itself before sending (ev29's first core run, filed as `core-r0-curl-normalised-dot-path.txt`).
- Actuator endpoints other than `health`, `mappings`, `prometheus` (not exposed on the default run; `mappings` only by this run's setting).
- CVE-2026-59273's class (number only).
