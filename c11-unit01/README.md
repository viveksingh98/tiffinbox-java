# c11-unit01 — What @SpringBootTest Actually Starts (Course 11, Testing Spring Apps · unit 01)

A harness unit: **no anchor change**. `before/` = `after/` = `../c11-unit02/after` (Course 11's frozen-tree scheme for a no-change unit,
S11.8; no copy is kept here), and `c11-tiffinbox` is not edited. The probe classes live only in a scratch copy's `src/test`, in package
`probe01`, outside `com.tiffinbox` (S11.21). Every number below is printed by `receipts.sh` into a `.r-*.out` capture and filled into this
README by `harness/readme01.py` (never typed); `receipts.md5` holds the captures' md5s.

**The pin (dated 2026-12-10, the Section 1 sweep).** Spring Boot 4.2.0 is GA (2026-11-19) and is not adopted: two of Course 10's tests go red on it (Framework
7.1's server-sent events write `data: ` where FeedTest expects `data:`; Spring Security 7.2's one-time-code redirect is relative where
OneTimeCodeTest expects an absolute one — 190 of 192, measured by the Section 1 probe, `testing-spring-apps/_briefs/UNIT-BRIEFS-S1-SPRING-TEST-CONTEXT.md`
⚑1). Course 11 stays on **Boot 4.1.3** with Tomcat 11.0.29 by the tree's own override (`pom.xml:37`). This receipt does
not re-run that move.

**The context** — the set of beans one test class runs against.

## The trees (`.r-tree.out`)

`../c11-unit02/after` and `../c11-tiffinbox`: content hash (md5 of the sorted per-file md5 list) `535555ea52eed5192bd8c3984f241874` for both, byte for byte
equal: yes; git tree id at HEAD `13cf27c9cad47826b7284031766974ca0c15634c` for both. Harness files in either tree: 0.

## What the receipt measured (`.r-core.out`)

Two LABELLED runs on fresh copies of `../c11-unit02/after` + the census (`harness/census/Census.java`, a `TestExecutionListener` added to
the witness's `spring.factories` line) — offline, `clean`, en-US (the fork's JVM arguments contain the POM's `argLine` as one run: yes).

- **One annotation, MOCK (the hook).** `ProbeEnvMockTest` — `@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = MOCK,
  properties = "tiffinbox.shutdown-token=not-the-real-token")`: **702 beans, 50 of them TiffinBox's**, context class
  `GenericWebApplicationContext`, web server: none. Condition report: positive 324 · negative 201 · unconditional 15 · exclusions 11.
- **FullStackTest's context — three annotations** (class: `@SpringBootTest` + `@AutoConfigureRestTestClient`; field: `@MockitoBean CustomerRepository`, `:36`):
  **711 beans, 50 TiffinBox's, 1 mock** (`customerRepository`), `TomcatWebServer`. Condition report: **positive 329 · negative 200 · unconditional 15 · exclusions 22**.
  Filters, by ONE named method — `getBeanNamesForType(Filter.class, includeNonSingletons=true, allowEagerInit=false)` = **4** (the eager form, `allowEagerInit=true`, also 4),
  `FilterRegistrationBean` beans **5**, `SecurityFilterChain` beans **1**. The bind: yes [127.0.0.1:<port>] — the web server's own
  port found among the fork's listening sockets by `lsof` inside the test JVM, matched before the port is masked.
- **Three web environments side by side.** MOCK: 702 beans, no web server. RANDOM_PORT (`ProbeEnvRandomportTest`): it reused
  FeedTest's context (ctx#1 reused · beans 707), whose census reads 707 beans and `TomcatWebServer`, bind yes [127.0.0.1:<port>]. NONE (`ProbeEnvNoneTest`):
  **refused** — `No qualifying bean of type 'org.springframework.security.config.annotation.web.builders.HttpSecurity' available` (TiffinBoxSecurity's `tiffinBoxChain` asks for `HttpSecurity` at `TiffinBoxSecurity.java:62`;
  NONE makes no web beans). This tree's refusal, not Boot's generic behaviour (S11.23).
- **`useMainMethod = ALWAYS`: refused** — `Cannot use main method as no @SpringBootConfiguration-annotated class is available`. TiffinBoxApp carries 10 annotations (`@Configuration`, `@EnableAutoConfiguration`, `@ComponentScan`, `@EnableConfigurationProperties`, `@EntityScan`, `@EnableJpaRepositories`, `@EnableJdbcRepositories`, `@Import`, `@EnableJpaAuditing`, `@EnableCaching`), no `@SpringBootApplication` (0),
  no `@SpringBootConfiguration` (0), no main (0); the main is `TiffinBoxServer.java:455`.
- **The kitchen, at rest.** Virtual threads in the fork's `jcmd` JSON dump after each class: 0 0 0 0 0 0 (6 classes; all 0). The kitchen's cooks are gone once
  the start is over — `TiffinBoxServer.java:445` `kitchen.close();`. Requests (`spring.threads.virtual.enabled`,
  `application.yaml:58`), billing runs (`BillingRuns.java:108`) and the dashboard (`Dashboard.java:50`, in
  tiffinbox-core) use virtual threads while a test runs. So: "no virtual threads between test classes" — never "the context has no
  virtual threads". The plant: one virtual thread left parked → the same dump reads **1**.
- **No outbound socket.** The sampler reads every socket of the test JVM's own pid (`lsof -i`) before and after every test method and at each
  class's end — fixed points, so the count of samples is the same every run: **18 samples, 1 pid**, non-loopback remote
  ends deduplicated per pid: **0**. Its loopback test on fixed strings: loopback [127.0.0.1, [::127.0.0.1], [::ffff:127.0.0.1], [::1], localhost] outbound [192.0.2.1, [2001:db8::1], 10.0.0.127]. The plant: one UDP socket connected to
  `192.0.2.1` (TEST-NET-1; connecting a UDP socket sends no packet) → **1 ['UDP -> 192.0.2.1:22109']**.
- **The cost, as counts:** this run loaded 3 contexts for six classes (the witness: `context cache: ProbeMainMethodTest loaded no context (2 lookups loaded nothing); still 3 contexts loaded in this test JVM, 3 held`). The timings are not
  measured: qualifying `u01.timing` files: 0 (C11-19 stays unpaid).
- **Course 6 unit 28, called back by title** (*Testing the Web Layer*, Boot 4.1.1, no security; quoted as Course 6's, `.r-core.out`): `:94`
  "the slice holds a hundred and thirty beans, seven of them TiffinBox's, on Boot four point one, here"; `:127` "The slice's MockMvc ran four filters, Tomcat six" — a per-request chain on a slice, not this unit's filter-bean count.

## The exercise (`exercise/`)

"Make ProbeEnvNoneTest load: give it a context that needs no web server." (12 words) — `exercise/ProbeEnvNoneTest.java` is shipped BROKEN (NONE on TiffinBoxApp). `exercise/check.sh` reads
the class's `webEnvironment`, Surefire's XML and the census's context class (`.r-exercise.out`):
broken → FAIL: the context did not load: No qualifying bean of type 'org.springframework.security.config.annotation.web.builders.HttpSecurity'; `solution/` (TiffinBoxApp's annotations, TiffinBoxApp / TiffinBoxSecurity / TiffinBoxCodes left out of the scan) →
**PASS: NONE, loaded: beans=400 tiffinbox=43 · AnnotationConfigApplicationContext · web server: none (not a web-server context)**; `near-miss-mock/` → FAIL: REFUSED: MOCK - it loads (beans=702 tiffinbox=50), but in a GenericWebApplicationContext: a mock servlet environment still needs the web; `near-miss-security-only/` → FAIL: the context did not load: No qualifying bean of type 'org.springframework.security.core.userdetails.UserDetailsService'.

## Notes for the script writer

- Hook: "One annotation. Seven hundred and two beans — and no server." — say MOCK with it; the census line is `ProbeEnvMockTest`'s. Every
  711 is FullStackTest's (three annotations), never "one annotation". FeedTest's context is 707 on this tree.
- Gloss once: "the context: the set of beans one test class runs against".
- "Four filter beans" only with the method named (`allowEagerInit=false`); Course 6's "four filters, Tomcat six" is a per-request chain — a
  different measurement, said as Course 6's.
- NONE and `useMainMethod` are this tree's refusals, read with their exception text.
- Virtual threads: zero BETWEEN classes; the kitchen's cooks closed after the start; requests, billing runs and the dashboard use them
  during a test.
- No outbound socket: say the samples' count only as the fixed points above, never a time-based rate.
- No duration word and no word that rates a run: the timings are not measured. Ports are `<port>`; `not-the-real-token` is named, never masked.

## Not measured here

Any timing (no qualifying try at this lane's load); a virtual-thread count DURING the start; the six ITs (no container is needed by this unit).

## Reproduce

`bash c11-unit01/receipts.sh` (bash 3.2 or 5; JDK 25; the seed `testing-spring-apps/_research/m2-seed-c11-s1`; no Docker). Captures:
tree `9d94ff0d673220d15873645189f24fa0` · core `c24f9579662ada1b575546ca9da66964` · exercise `9df12e11c13874c82c9b8fda5e263c09` · stale `808ae8956a28813d0a030171a8e91ea6`. `scan` and `chk` read this README, so their
md5s are in `receipts.md5` only.
