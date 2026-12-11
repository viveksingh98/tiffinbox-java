# c11-unit02 — The Test Context Cache (Course 11, Testing Spring Apps · unit 02)

The course's first anchor change and its first unit built. One change to `c11-tiffinbox`, test code only: **step A** merges the one
incidental context split the Section 1 census found and adds a witness that makes the suite print its own context count; **step B**
moves the six ITs off Course 10's fixed ports onto loopback ports Docker picks. Every number below is printed by `receipts.sh` into a
`.r-*.out` capture and filled into this README by `harness/readme02.py` (never typed); `receipts.md5` holds the captures' md5s.

**The pin (dated 2026-12-10).** Spring Boot 4.2.0 is GA (2026-11-19) and its BOM moves the test stack (JUnit 6.1.3, Mockito 5.24.0,
Surefire 3.6.1). Course 11 stays on **Boot 4.1.3** (Framework 7.0.11, JUnit 6.0.3, Mockito 5.23.0, Surefire 3.5.6), because the Section 1
probe measured the move tree red, 190 of 192: Framework 7.1's server-sent events write `data: ` where FeedTest expects `data:`, and Spring
Security 7.2's one-time-code redirect is relative where OneTimeCodeTest expects an absolute one (`testing-spring-apps/_briefs/UNIT-BRIEFS-S1-SPRING-TEST-CONTEXT.md`, ⚑1).
This receipt does not re-run that move.

## The change (`before/` → `after/`)

- `before/` = the set-up tree (`c11-tiffinbox` at the set-up commit) = `../c10-unit43/after` but for README.md; content hashes (md5 of the
  sorted per-file md5 list): before/ `0f32980d20b2780997717c75d87a66a9`, ../c10-unit43/after `43c4d65908cffb428b3f8cd522549c1c`, after/ `535555ea52eed5192bd8c3984f241874`. `after/` = `../c11-tiffinbox`.
- The diff of record: **11 files, +113 / −16 lines**, main-code files (src/main or a pom.xml): **0**.
- **Step A** — FeedTest: `@AutoConfigureRestTestClient` and its unused `RestTestClient` field removed (−4 lines). UsersTableTest: the
  annotation removed, its client built in a `@BeforeEach` from `@LocalServerPort`. `ContextCacheReport` (new, src/test) + one
  `spring.factories` line: the witness. No context's key changes for any other class (a `TestExecutionListener` is not a key ingredient).
- **Step B** — the six ITs: `bindIpAndPort("127.0.0.1", <fixed>)` → `bindIp("127.0.0.1")` (fixed binds in src/test: 6 → 0);
  ElasticsearchIT's port assertion → `singleElement().asString().matches("127\\.0\\.0\\.1:[0-9]+->9200/tcp")`, run alone on four port
  lists by `harness/EsPattern.java`: one loopback port passes; `0.0.0.0`, `::` and a second published port each fail (`.r-build.out`).
  `18885` stays in three profile-YAML binder tests: an asserted issuer URI read from a YAML file, not a bind.

## What the receipt measured (`.r-core.out`, `.r-verify.out`)

- **The jar (S11.9):** before/ and after/ build the same executable jar, md5 `46a656e2d029831b705688270d6c2858`, `BOOT-INF/lib` 192 jars.
- **Tests (S11.2, Surefire's XML, default-test runner):** 51 classes / 192 tests in both trees, every class's test names equal
  (`harness/perclass02.py`; its plant — one testcase dropped — reads DIFFER).
- **The witness:** after/ prints 15 lines, the last `context cache: 15 contexts loaded in this test JVM, 15 held, last by OAuth2ProfileYamlTest`. The same witness on a LABELLED copy of before/ (the witness and
  its `spring.factories` line only) prints 16 lines: **16 → 15**. The census over the whole web suite saw 50 Spring test
  classes and 15 contexts NEW — the witness's own count equals it (S11.19).
- **The ten key plants** (each a LABELLED twin of FeedTest beside FeedTest, one ingredient changed, its expectation printed before the
  run): every one loaded a second context —
  `classes` ctx#2 NEW beans 709 (50 TiffinBox's) · cache size 2 misses 2 · `properties` (one character) ctx#2 NEW beans 707 (50 TiffinBox's) · cache size 2 misses 2 · `@ActiveProfiles` ctx#2 NEW beans 707 (50 TiffinBox's) · cache size 2 misses 2 ·
  `@TestPropertySource` ctx#2 NEW beans 707 (50 TiffinBox's) · cache size 2 misses 2 · an initializer ctx#2 NEW beans 707 (50 TiffinBox's) · cache size 2 misses 2 · `@DynamicPropertySource` (no container) ctx#2 NEW beans 707 (50 TiffinBox's) · cache size 2 misses 2 ·
  `@Import` ctx#2 NEW beans 710 (50 TiffinBox's) · cache size 2 misses 2 · `@MockitoBean` on a type with no bean (CREATED) ctx#2 NEW beans 708 (51 TiffinBox's) · cache size 2 misses 2 · `webEnvironment` MOCK
  ctx#2 NEW beans 702 (50 TiffinBox's) · cache size 2 misses 2 · `@ContextHierarchy` (a new key; nothing more is claimed) ctx#2 NEW beans 709 (50 TiffinBox's) · cache size 2 misses 2.
  The baseline twin: ctx#1 reused beans 707 (50 TiffinBox's) · cache size 1 misses 1; the `@Tag` control (not a key ingredient): ctx#1 reused beans 707 (50 TiffinBox's) · cache size 1 misses 1.
  The bean check (S11.21) reads the twin against the census's RANDOM_PORT context (707 beans, 50 TiffinBox's); a harness `@Configuration`
  planted INSIDE `com.tiffinbox` contaminates it — ctx#1 reused beans 709 (51 TiffinBox's) · cache size 1 misses 1 — and the check fails there, as it must.
- **The natural mock:** FeedTest given FullStackTest's two extra ingredients (`@AutoConfigureRestTestClient` + `@MockitoBean CustomerRepository`)
  → FullStackTest reuses FeedTest's context, and FeedTest errors: `java.util.concurrent.TimeoutException (FeedTest.java:73)` (the mocked repository saves nothing, so no event
  arrives). The same two classes without the plant: two contexts, both green.
- **The mechanisms** (events on screen, `.r-core.out`): `@DirtiesContext` → `ContextClosedEvent`, the next user loads a new context;
  `maxSize=1` → each new context closes the eldest; pausing — default (`ON_CONTEXT_SWITCH`): `ContextPausedEvent` when another context
  runs, `ContextRestartedEvent` on reuse, the pauseable probe bean stopped and started again; `never`: no pause; `always`: paused after every
  class. **Paused is not closed.** The failure threshold (1): the first twin's load fails (`tiffinbox.cooks=0`), the second (same key) is
  refused without a try ("ApplicationContext failure threshold (1) exceeded"), and the witness says "loaded no context" for both.
- **Listeners (S11.22):** each listening socket's port was matched to a "Tomcat started on port" line of the same run before masking.
  At the last context's reading: 7 listening sockets · 7 matched to a 'Tomcat started on port' line · 0 UNMATCHED. DirectoryLoginTest's context brings the LDAP test server's listener, unmatched, as it must: ctx#11 (DirectoryLoginTest): listeners 6, new 2: 127.0.0.1:<port> UNMATCHED; 127.0.0.1:<port> matched to a Tomcat line.
  So "eight Tomcats" is not said: the count is the listeners' count, matched one by one.
- **Step B, `clean verify` WITH the ITs on after/ (S11.7, S11.26):** container-tests 6 classes · 15 tests; 6 containers, each
  `127.0.0.1:<port>->…` only; containers removed by the run's own Testcontainers session ids. The fixed-port loser, shown once on a
  LABELLED copy: a container holding 127.0.0.1:22118 → "port is already allocated".
- **The seven** (`.r-seven.out`) — a determinism check of the receipt's recipe, LABELLED (the jars are byte-equal): before/'s jar vs
  after/'s, anonymous EQUAL (statuses 401 401 401 401 401 401 403), signed in as Asha by Basic EQUAL (statuses
  200 200 200 200 404 405 403; the signed-in POST /shutdown carries no CSRF token).
- **Stale readers** (`.r-stale.out`): nothing outside the anchor reads its ITs' old ports; Course 10's units read their own frozen copies.

## The exercise (`exercise/`)

"This class splits the cache. Make it reuse FeedTest's context without changing what it tests." (15 words) — `exercise/FeedTwinTest.java`
is shipped broken (its token property differs by one character); `exercise/check.sh` reads the witness's count, not the exit code (both
answers are green): broken → 2 contexts loaded, FAIL; `solution/` → 1, PASS; `near-miss-no-test/` (the test removed) → REFUSED by name.

## Notes for the script writer

- A context count is the witness's own ("contexts loaded"), never the cache's miss or hit count; "held" is the cache's size.
- Say "paused" and "closed" apart: a context switch pauses (Tomcat keeps listening), `@DirtiesContext` and eviction close.
- A plant's row is the LABELLED twin's, never TiffinBox's suite. `@ContextHierarchy` is said only as "a new key".
- No duration word and no speed adjective: this unit measured counts, not time (C11-19 stays unpaid).
- Ports are `<port>`; the test literal `not-the-real-token` is named as what it is, never masked.

## Not measured here

The S11.5 free-run batch (N = 30) of the changed classes; any timing; `@DynamicPropertySource` over a per-class container; the M2 merge
(annotate the 16 classes instead) — argued only. Course 10's two open gaps (client TLS, the OpenAPI security scheme) are not placed in
Course 11.

## Reproduce

`bash c11-unit02/receipts.sh` (bash 3.2 or 5; JDK 25; the seed `testing-spring-apps/_research/m2-seed-c11-s1`; Docker on OrbStack with the
images present). Captures: build `db92d069387bfcdf635266e73ac81185` · core `c59f914d0d086bfaf25b325a0f39b543` · verify `59310ecf989347c493713e046446ac01` · seven `9c818b03f1075f2a11137eb919ff04b7` · stale `18902fe0b21714c58dde446d50a76aba` ·
exercise `0b3b43acbbc30673be42bb2b9a74a29b`. `scan` and `chk` read this README, so their md5s are in `receipts.md5` only.

*Repo fix (2026-12-11): the scan's scratch-path test missed a path inside this receipt's own mktemp folder, so its plant 2 exited 0 in the
runs filed at `f29b77f`, and `chk02.py`'s `scan-plants` let any line stand between plant 1 and plant 10;
both now take unit 01's form (each plant read alone, plant 2 HITs). No code or test line moves.*
