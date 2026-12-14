# c11-unit18 — Security Tests in Depth

An anchor change, test code only: one new test class in `c11-tiffinbox/tiffinbox-web/src/test/java/com/tiffinbox/web/`, `GetPathSweepTest` — **the GET-path sweep**. It asks every GET path that TiffinBox's handler mappings declare, as an API client (`Accept: application/json`) with nobody signed in, and asserts 401 for each one the allow-list does not name. The allow-list ships empty. It is GET only: POST, PUT, PATCH and DELETE routes are not asked. No main source line and no POM line change; the jar is the same. Everything else in this folder is a LABELLED harness run on a scratch copy: `@WithUserDetails` on TiffinBox's own users, a custom `@WithSecurityContext` annotation, `addFilters = false` (top-level and on the nested test class), and the exercise.

Run: `bash c11-unit18/receipts.sh` (offline, Docker only read, no container). `before` is `../c11-unit17/after`; `after/` is `before` + `harness/edit/apply18.sh` = `../c11-tiffinbox`.

## The change
- `files: 1 · non-blank added lines (^+[^+]): 74 · every added line (git numstat's count): 81 · removed lines (^-[^-]): 0 · new files: 1`
- `main code files in the diff (src/main or a pom.xml): 0 · the new files: tiffinbox-web/src/test/java/com/tiffinbox/web/GetPathSweepTest.java`
- `the GET-path sweep's allow-list as shipped: static final Map<String, String> ALLOWED = Map.of(); · the request it sends: .accept(MediaType.APPLICATION_JSON) · typed path literals asserted: 0`
- `WAITS in this unit's shipped anchor file (after/, every line): await calls 0 · atMost calls 0 · Thread.sleep calls 0 · ConditionTimeoutException 0 - no shipped anchor test waits`
- `CENSUS contexts before 16 -> after 16 (+0): the GET-path sweep on the shared key`
- `p0-before: default-test 54 classes · 196 tests · 0 failures · 0 errors · 0 skipped` → `p0-after: default-test 55 classes · 197 tests · 0 failures · 0 errors · 0 skipped`
- the executable jar's md5, before and after, six builds: `46a656e2d029831b705688270d6c2858` (6 builds, 1 distinct value)

## The GET-path sweep (three runs, each line equal)
- `U18 SWEEP GET or no-method-condition mapping x pattern pairs 23 · distinct paths 21 · asked anonymously 21 · 401 x21 · other {} · allow-list {}`
- `U18 SWEEP paths asked [/api/v1/billing-runs/{id}, /api/v1/customers, /api/v1/customers/{name}, /api/v1/customers/{name}/bill, /api/v1/customers/{name}/bill-link, /api/v1/customers/{name}/bill/signed, /api/v1/customers/{name}/pauses/{id}, /api/v1/orders, /api/v1/orders/{id}, /customers, /customers/feed, /customers/new, /customers/{name}, /dashboard, /error, /kitchen, /revenue, /swagger-ui.html, /v3/api-docs, /v3/api-docs.yaml, /v3/api-docs/swagger-config]`
- Nothing is excluded by name: Boot's error page and the API docs are among the twenty-one, and each answered 401.
- `the three runs' U18 lines (sorted) equal: yes · lines 24`

### Its scope: asked as an API client
- `U18 SCOPE the GET-path sweep's request, accept(MediaType.APPLICATION_JSON) - the Accept header READ from the sent request: [application/json] · distinct GET paths 21 · status tally {401=21}`
- `U18 SCOPE the same paths with Accept: text/html (a browser's request) - distinct GET paths 21 · status tally {302=21} · Location {/login=21}`
- So the 401 is the answer to an API client's request; a browser's request for the same paths is sent to the sign-in page (302). Course 10's *Request-Level Authorization* said the same for the revenue page: with no sign-in, 302.

### Path templates
- `U18 TEMPLATES distinct GET paths 21 · with a {variable} 8 · with * or a {name:regex} 0 · signed in as user(Asha) with OWNER, paths answering 401: 0`
- Each `{variable}` is asked as `x`; signed in, every one of those paths reaches its handler (404, 400 or 410 below), so the anonymous 401 comes from Spring Security's chain, not from the handler.
  - `U18 TEMPLATES /api/v1/billing-runs/{id} as /api/v1/billing-runs/x: anonymous -> user(Asha) OWNER 401 -> 404`
  - `U18 TEMPLATES /api/v1/customers/{name} as /api/v1/customers/x: anonymous -> user(Asha) OWNER 401 -> 404`
  - `U18 TEMPLATES /api/v1/customers/{name}/bill as /api/v1/customers/x/bill: anonymous -> user(Asha) OWNER 401 -> 404`
  - `U18 TEMPLATES /api/v1/customers/{name}/bill-link as /api/v1/customers/x/bill-link: anonymous -> user(Asha) OWNER 401 -> 404`
  - `U18 TEMPLATES /api/v1/customers/{name}/bill/signed as /api/v1/customers/x/bill/signed: anonymous -> user(Asha) OWNER 401 -> 400`
  - `U18 TEMPLATES /api/v1/customers/{name}/pauses/{id} as /api/v1/customers/x/pauses/x: anonymous -> user(Asha) OWNER 401 -> 400`
  - `U18 TEMPLATES /api/v1/orders/{id} as /api/v1/orders/x: anonymous -> user(Asha) OWNER 401 -> 400`
  - `U18 TEMPLATES /customers/{name} as /customers/x: anonymous -> user(Asha) OWNER 401 -> 410`

## Which assert each plant reddens
Each plant is ONE change in a scratch copy; the line is the shipped test's own output.
| plant | the change | the assert it reddens | the GET-path sweep's line under it |
|---|---|---|---|
| s1 | `.requestMatchers("/revenue").permitAll()` in TiffinBoxSecurity (scratch) | `GET paths that answer a stranger with something other than 401` | `U18 SWEEP GET or no-method-condition mapping x pattern pairs 23 · distinct paths 21 · asked anonymously 21 · 401 x20 · other {/revenue=200} · allow-list {}` |
| s2 | the allow-list names `/revenue`, which answers 401 (a stale entry) | `allow-list entries that are not a derived GET path answering something other than 401` | `U18 SWEEP GET or no-method-condition mapping x pattern pairs 23 · distinct paths 21 · asked anonymously 21 · 401 x21 · other {} · allow-list {/revenue=ev18 PLANT s2: an entry for a path that answers 401}` |
| s3 | nothing derived (the patterns replaced by an empty set) | `GET paths derived from the handler mappings` | `U18 SWEEP GET or no-method-condition mapping x pattern pairs 0 · distinct paths 0 · asked anonymously 0 · 401 x0 · other {} · allow-list {}` |
| s4 | the status compared with 403 instead of 401 | `GET paths that answer a stranger with something other than 401` | `U18 SWEEP GET or no-method-condition mapping x pattern pairs 23 · distinct paths 21 · asked anonymously 21 · 401 x0 · other {/api/v1/billing-runs/{id}=401, /api/v1/customers=401, /api/v1/customers/{name}=401, /api/v1/customers/{name}/bill=401, /api/v1/customers/{name}/bill-link=401, /api/v1/customers/{name}/bill/signed=401, /api/v1/customers/{name}/pauses/{id}=401, /api/v1/orders=401, /api/v1/orders/{id}=401, /customers=401, /customers/feed=401, /customers/new=401, /customers/{name}=401, /dashboard=401, /error=401, /kitchen=401, /revenue=401, /swagger-ui.html=401, /v3/api-docs=401, /v3/api-docs.yaml=401, /v3/api-docs/swagger-config=401} · allow-list {}` |
| s6 | the allow-list names `/revenu`, a path no mapping has | `allow-list entries that are not a derived GET path answering something other than 401` | `U18 SWEEP GET or no-method-condition mapping x pattern pairs 23 · distinct paths 21 · asked anonymously 21 · 401 x21 · other {} · allow-list {/revenu=ev18 PLANT s6: a path no mapping has}` |
| sa | the GET-path sweep's request sent with a browser's `Accept: text/html` | `GET paths that answer a stranger with something other than 401` | `U18 SWEEP GET or no-method-condition mapping x pattern pairs 23 · distinct paths 21 · asked anonymously 21 · 401 x0 · other {/api/v1/billing-runs/{id}=302, /api/v1/customers=302, /api/v1/customers/{name}=302, /api/v1/customers/{name}/bill=302, /api/v1/customers/{name}/bill-link=302, /api/v1/customers/{name}/bill/signed=302, /api/v1/customers/{name}/pauses/{id}=302, /api/v1/orders=302, /api/v1/orders/{id}=302, /customers=302, /customers/feed=302, /customers/new=302, /customers/{name}=302, /dashboard=302, /error=302, /kitchen=302, /revenue=302, /swagger-ui.html=302, /v3/api-docs=302, /v3/api-docs.yaml=302, /v3/api-docs/swagger-config=302} · allow-list {}` |
| s5 (CONTROL) | s1 + the allow-list naming `/revenue` with a reason | none: GREEN | `U18 SWEEP GET or no-method-condition mapping x pattern pairs 23 · distinct paths 21 · asked anonymously 21 · 401 x20 · other {/revenue=200} · allow-list {/revenue=ev18 CONTROL s5: opened on purpose}` |
- s1's assertion, as the shipped test prints it: `ASSERTION java.lang.AssertionError: [GET paths that answer a stranger with something other than 401] Expecting empty but was: {"/revenue"=200} `
- The harness's own checks: sm (`@EnableMethodSecurity` removed, scratch) → `U18 FILTERS addFilters = false: CustomerDirectory.visibleCustomers() (its @PostFilter) with nobody signed in: returned 4 rows`; ss (a `@Component` inside TiffinBoxApp's scan) → `U18 SCAN beans of a unit-18 test class in TiffinBoxApp's context 1`.
- `WAITS the same count with a sleep put in (plant w, a scratch copy): await calls 0 · atMost calls 0 · Thread.sleep calls 1 · ConditionTimeoutException 0 · lines changed 1`

## The labelled harness: three tools
### `@WithUserDetails` on TiffinBox's users (the user loaded from the users table)
- `U18 WITHUSERDETAILS @WithUserDetails("Asha"): GET /customers 200 · principal Asha · authorities [OWNER] · a user from the users table true`
- `U18 WITHUSERDETAILS @WithUserDetails("Ravi"): GET /customers 403 · principal Ravi · authorities [CUSTOMER] · a user from the users table true`
- `U18 WITHUSERDETAILS UserDetailsService beans in TiffinBoxApp's context: [tiffinBoxUsers] · class com.tiffinbox.web.TiffinBoxSecurity$TiffinBoxUsers`
- A name the table does not hold — `"asha"` in lower case — and the test never starts: see the exercise.
### A custom `@WithSecurityContext` annotation (`@WithTiffinBoxUser`, the custom annotation)
- `U18 CUSTOM @WithTiffinBoxUser(Asha, OWNER): GET /customers 200 · principal Asha · authorities [OWNER] · a user from the users table false`
- `U18 CUSTOM @WithTiffinBoxUser(Ravi, CUSTOMER): GET /customers 403 · principal Ravi · authorities [CUSTOMER] · a user from the users table false`
- `U18 CUSTOM @WithTiffinBoxUser(Nobody, OWNER), a name the users table lacks: GET /customers 200 · principal Nobody · authorities [OWNER] · a user from the users table false`
- The one difference measured: the custom annotation needs no user row; `@WithUserDetails` needs one.
### `addFilters = false`: MockMvc without the servlet filters — Spring Security's chain included
- `U18 FILTERS @AutoConfigureMockMvc (the default), a top-level class: anonymous GET /customers 401`
- `U18 FILTERS addFilters = false, a top-level class: anonymous GET /customers 200`
- `U18 FILTERS addFilters = false on the nested test class inside a filtered class: anonymous GET /customers 401 · the same application context as the enclosing class: true`
- `U18 FILTERS addFilters = false: CustomerDirectory.visibleCustomers() (its @PostFilter) with nobody signed in: threw java.lang.IllegalArgumentException: Failed to evaluate expression 'filterObject.name() == authentication.name or hasAuthority('OWNER')'`
- `the nested test class's line, 401, in the three runs: 3 of 3` — on this tree, in these runs; not a rule of Spring.
- Method security is not a servlet filter: with the filters off, the `@PostFilter` is still evaluated.

## Exercise
- `EXERCISE — exercise/check.sh: "This test signs in as asha, and it never starts. Fix the test." (13 words by wc -w)`
- `the solution, in one sentence: "Sign in as Asha, the name exactly as the users table holds it." (13 words)`
  - `shipped [result] RED · [its line] no line: the test never started -> BROKEN AS SHIPPED: the test never starts (error java.lang.IllegalStateException: Unable to create SecurityContext using @org.springframework.)`
  - `solution [result] GREEN · [its line] GET /customers 200 · signed in as Asha [OWNER] · the users table holds that name: true -> SOLVED`
  - `near-miss-mock-user [result] RED · [its line] GET /customers 403 · signed in as asha [ROLE_USER] · the users table holds that name: false -> NOT SOLVED: red (failure org.opentest4j.AssertionFailedError: expected: 200  but was: 403)`
  - `near-miss-roles-by-hand [result] GREEN · [its line] GET /customers 200 · signed in as asha [OWNER] · the users table holds that name: false -> NOT SOLVED: green, but the users table does not hold that name - nothing came from the table`
  - `near-miss-custom-annotation [result] GREEN · [its line] GET /customers 200 · signed in as asha [OWNER] · the users table holds that name: false -> NOT SOLVED: green, but the users table does not hold that name - nothing came from the table`
  - `near-miss-weakened-expectation [result] RED · [its line] no line: the test never started -> NOT SOLVED: the test never starts (error java.lang.IllegalStateException: Unable to create SecurityContext using @org.springframework.)`
- `the three runs' verdict lines equal: yes · lines 6`

## Census (lesson 28: every mention counted)
- `@WithUserDetails: after/ files 0 lines 0 · the plant (harness/ev18h + exercise/) files 7`
- `@WithSecurityContext: after/ files 0 lines 0 · the plant (harness/ev18h + exercise/) files 3`
- `addFilters: after/ files 0 lines 0 · the plant (harness/ev18h + exercise/) files 2`
- `@AutoConfigureMockMvc: after/ files 1 lines 1 · the plant (harness/ev18h + exercise/) files 2`
- `@WithMockUser: after/ files 3 lines 8 · the plant (harness/ev18h + exercise/) files 3`
- `springSecurity(): after/ files 9 lines 12 · the plant (harness/ev18h + exercise/) files 7`

## B1 (S11.5)
- `B1FULL tally: green 30 / red 0 of 30 · classes 22`
- `runs green with the GET-path sweep's line and 1 context: 30`

## Notes
- The GET-path sweep's request sends `Accept: application/json` (its Javadoc says so, dated): an API client's request, which the chain answers 401. A browser's request for the same paths is answered 302 to `/login` (the scope pair above); the shipped test does not ask that.
- B1's scripts as shipped (`harness/b1full_18.sh`, `harness/b1mvn18.sh`) read the scratch folder from `$S`; the recorded run had the folder typed in. The commands are the same.
- `.r-stale.out` quotes LIVE lines cut at 220 characters; a colon right after the word password is printed as `<:>` so the secrets gates read no field. Each line's md5 is of the whole, unchanged line.

## Not measured
`jwt()` against a real token from `tiffinbox-issuer`; `opaqueToken()`; CSRF's invalid-token case; a `@MockitoBean JwtDecoder`'s context split; POST, PUT, PATCH and DELETE routes (the GET-path sweep is GET only); HEAD.
