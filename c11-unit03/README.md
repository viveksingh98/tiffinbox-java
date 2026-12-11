# c11-unit03 — Every Slice, Compared (Course 11, Testing Spring Apps · unit 03)

A harness unit: **no anchor change**. `before/` = `after/` = `../c11-unit02/after` (Course 11's frozen-tree scheme for a no-change unit,
S11.8; no copy is kept here), and `c11-tiffinbox` is not edited. The probe classes live only in a scratch copy's `src/test`, in package
`probe03`, outside `com.tiffinbox` (S11.21). Every number below is printed by `receipts.sh` into a `.r-*.out` capture and filled into this
README by `harness/readme03.py` (never typed); `receipts.md5` holds the captures' md5s.

**A slice** — a test annotation that loads one part of the application.

## The trees (`.r-tree.out`)

`../c11-unit02/after` and `../c11-tiffinbox`: content hash (md5 of the sorted per-file md5 list) `535555ea52eed5192bd8c3984f241874` for both, byte for byte
equal: yes; git tree id at HEAD `13cf27c9cad47826b7284031766974ca0c15634c` for both. Harness files in either tree: 0.

## Block 1 — "the bare slice annotation on this class path" (`.r-core.out`, no container)

ONE census definition for every row of this block and the next — census definition (harness/census/Census.java, one for every row): beans = getBeanDefinitionNames().length · TiffinBox's = bean definitions whose type is in com.tiffinbox (a JDK proxy of a com.tiffinbox interface printed apart, not counted) · imports in its key = the classes the ImportsContextCustomizer of the context's MergedContextConfiguration lists · conditions = ConditionEvaluationReport positive / negative / unconditional / exclusions · a cell = getBeanNamesForType(T, true, false).length, n/a = T not on the class path · web server = the context's getWebServer(). Two LABELLED runs on fresh copies of `../c11-unit02/after`
+ the census: tiffinbox-web (offline, `clean`, en-US; the fork's JVM arguments contain the POM's `argLine` as one run: yes) and
tiffinbox-client. One harness class per slice, no extra `@Import`, no container; each probe's class annotations are printed in the capture.

| row | beans | TiffinBox's | imports in its key | conditions + / − | DataSource | CacheManager | web server | headline bean(s) |
|---|---|---|---|---|---|---|---|---|
| `@SpringBootTest` MOCK — reference (harness probe `ProbeEnvMockTest`) | 702 | 50 | 0 | 324 / 201 | 1 | 1 | none | — |
| `@SpringBootTest` RANDOM_PORT — reference (the tree's own `FeedTest`) | 707 | 50 | 0 | 327 / 200 | 1 | 1 | TomcatWebServer | — |
| `@WebMvcTest` BARE from `WebSlice` (`ProbeWebMvcBareTest`) | refused: `org.springframework.beans.factory.NoSuchBeanDefinitionException: No qualifying bean of type 'com.tiffinbox.CustomerRepository' available` |||||||
| `@WebMvcTest` — **the tree's own** `TiffinBoxWebTest` (five `@MockitoBean`s, `@WithMockUser`) | 250 | 21 | 23 | 78 / 35 | 0 | 0 | none | MockMvc 1, SecurityFilterChain 1 |
| `@DataJpaTest` from `DataSlice` | 104 | 4 | 13 | 35 / 21 | 1 | 0 | none | EntityManagerFactory 1 |
| `@DataJdbcTest` from `JdbcSlice` | 87 | 3 | 11 | 35 / 19 | 1 | 0 | none | JdbcClient 1 |
| `@JsonTest` from `WebSlice` | 41 | 1 | 3 | 12 / 1 | 0 | 0 | none | JsonMapper 1 |
| `@RestClientTest` (tiffinbox-client, ApiApi) | 50 | 0 (+1 proxy of a TiffinBox interface, not counted) | 5 | 20 / 9 | 0 | 0 | none | MockRestServiceServer 1 |
| `@DataRedisTest` from `RedisSlice`, NO Redis | 39 | 0 | 5 | 15 / 4 | 0 | 0 | none | StringRedisTemplate 1 |
| `@DataMongoTest` BARE from `MongoSlice`, no container | refused: `org.springframework.beans.factory.NoSuchBeanDefinitionException: No qualifying bean of type 'org.springframework.data.mongodb.core.MongoTemplate' available` |||||||
| `@DataElasticsearchTest` BARE from `ElasticsearchSlice`, no container | refused: `org.springframework.beans.factory.NoSuchBeanDefinitionException: No bean named 'elasticsearchTemplate' available` |||||||

- The reference rows equal unit 01's: the S11.21 bean check against `_builders/s1checks11.py` `U02_CENSUS` reads `FeedTest · (707, 50) · (707, 50) · PASS`; the MOCK
  probe is unit 01's class (unit 01's capture: 702 / 50, no web server).
- `@WebMvcTest` bare cannot load on this tree — its refusal IS the row; the 250 is the tree's own `TiffinBoxWebTest` (class annotations :51 @WebMvcTest :52 @ContextConfiguration :53 @WithMockUser · @MockitoBean fields 5 at :68 :69 :70 :72 :74), with
  its five mocks in place of the beans the bare slice could not find.
- `@DataRedisTest` with no Redis: listeners on the stand-in port 22129 before the call (lsof): 0; the context started, and
  the first call threw `org.springframework.data.redis.RedisConnectionFailureException: Unable to connect to Redis` — the failure receipt.
- `@JsonTest`, the `Customer` round trip both ways: read `{"name":"Ravi","mealsPerDay":2,"pricePerMeal":120,"mealType":"VEG"} -> Customer[name=Ravi, mealsPerDay=2, pricePerMeal=120, mealType=VEG]`; wrote `Customer[name=Ravi, mealsPerDay=2, pricePerMeal=120, mealType=VEG] -> {"name":"Ravi","mealsPerDay":2,"pricePerMeal":120,"mealType":"VEG"}`; written equals read text yes · read equals new Customer(Ravi, 2, 120, VEG) yes.
- `@RestClientTest`: one("Ravi") through MockRestServiceServer -> 200 Ravi · server.verify() passed.
- `@DataMongoTest` / `@DataElasticsearchTest` bare: refused — the refusals name `MongoTemplate` and `elasticsearchTemplate`, beans of the
  auto-configurations the main `application.yaml` (read by every slice) excludes: spring.autoconfigure.exclude entries 11 (from :95) · of them MongoDB's: 3 (DataMongoAutoConfiguration :97) · Elasticsearch's: 7 (DataElasticsearchAutoConfiguration :102) · Spring Session Redis's: 1. The tree's own ITs carry the profile
  "dev", whose file clears the list (:22 exclude: "").

**The `.imports` reads (BLOCK item 3).** Per `@AutoConfigure…` annotation a slice carries, the capture lists each jar that holds its
`META-INF/spring/<annotation>.imports` (from the fork's own class loader) and the file's entry count by `unzip -p` on that jar in the seed —
one annotation's file sits in several jars (e.g. the tree's own web row: AutoConfigureMockMvc: spring-boot-security-test-4.1.3.jar 5; spring-boot-webmvc-test-4.1.3.jar 3), so a per-file count is not the slice's total. The
union of the files against what the KEY lists, for the tree's own web row: 23 · the key's auto-configurations 23 · the same set: yes (the other rows: `.r-core.out`).

## Block 2 — "the tree's own slice tests" (`.r-b2.out`, CONTAINERS ON) — MEASURED (containers on, labelled)

Each IT with its own `@Import` / `@ServiceConnection` / profile — a different definition of the row from Block 1's bare slice: never
compared as one slice's two numbers. An `@Import`ed TiffinBox class is in the key's imports and is counted apart below.

| row | beans | TiffinBox's | imports in its key | conditions + / − | DataSource | CacheManager | web server | headline bean(s) |
|---|---|---|---|---|---|---|---|---|
| `RedisDatastoreIT` (`@DataRedisTest` + its `@Import`s, profile dev, Redis container) | 56 | 4 | 8 (5 auto-configurations + 3 TiffinBox classes @Imported) | 14 / 5 | 0 | 0 | none | StringRedisTemplate 1 |
| `MongoDatastoreIT` (`@DataMongoTest` + `@Import(Menus.class)`, profile dev, MongoDB container) | 53 | 3 | 11 (10 auto-configurations + 1 TiffinBox classes @Imported) | 16 / 12 | 0 | 0 | none | MongoTemplate 1 |
| `ElasticsearchIT` (`@DataElasticsearchTest`, profile dev, Elasticsearch container) | 54 | 1 | 7 | 19 / 6 | 0 | 0 | none | ElasticsearchOperations 1 |

Containers: Testcontainers sessions seen 1 · container starts by those sessions 3 · left after the run 0 (removed by session id) · volumes unchanged: yes · images unchanged: yes · containers with Ports 3 · one published port each, on loopback only: 3 · other: 0.

## What moved against the S1 brief's pre-boundary figures (`.r-stale.out`)

- @WebMvcTest beans (TiffinBox's) - the tree's own TiffinBoxWebTest: brief '250 (21)' (found in the brief) · this capture '250 (21)' · EQUAL
- @WebMvcTest imports in its key - the tree's own: brief '23' (found in the brief) · this capture '23' · EQUAL
- @WebMvcTest conditions - the tree's own: brief '78/35' (found in the brief) · this capture '78/35' · EQUAL
- @DataJpaTest beans: brief '104 (4)' (found in the brief) · this capture '104 (4)' · EQUAL
- @DataJpaTest imports: brief '13' (found in the brief) · this capture '13' · EQUAL
- @DataJpaTest conditions: brief '35/21' (found in the brief) · this capture '35/21' · EQUAL
- @DataJdbcTest beans: brief '87 (3)' (found in the brief) · this capture '87 (3)' · EQUAL
- @DataJdbcTest imports: brief '11' (found in the brief) · this capture '11' · EQUAL
- @DataJdbcTest conditions: brief '35/19' (found in the brief) · this capture '35/19' · EQUAL
- @JsonTest beans: brief '41 (1)' (found in the brief) · this capture '41 (1)' · EQUAL
- @JsonTest imports: brief '3' (found in the brief) · this capture '3' · EQUAL
- @JsonTest conditions: brief '12/1' (found in the brief) · this capture '12/1' · EQUAL
- @RestClientTest beans: brief '50 (1)' (found in the brief) · this capture '50 (0)' · MOVED
- @DataRedisTest beans: brief '39 (0)' (found in the brief) · this capture '39 (0)' · EQUAL
- @DataRedisTest imports: brief '5' (found in the brief) · this capture '5' · EQUAL
- @DataRedisTest conditions: brief '15/4' (found in the brief) · this capture '15/4' · EQUAL
- @RestClientTest CacheManager cell: brief 'not measured' (found in the brief) · this capture '0' · MOVED
- @DataMongoTest bare: brief 'not measured' (found in the brief) · this capture 'FAILED to load' · MOVED
- @DataElasticsearchTest bare: brief 'not measured' (found in the brief) · this capture 'FAILED to load' · MOVED
- @WebMvcTest BARE (no row in the brief: BLUE read, not run): brief 'not measured' (found in the brief) · this capture 'FAILED to load' · MOVED
- the Redis stand-in port: brief '22599' (found in the brief) · this capture '22129' · MOVED

## The exercise (`exercise/`)

"Make this @JsonTest load." — `exercise/CustomerJsonTest.java` is shipped BROKEN (`@JsonTest` from `WebSlice`, no token property).
`exercise/check.sh` reads Surefire's XML AND both round-trip lines, byte for byte — never the exit alone (`.r-exercise.out`):
broken → FAIL: the context did not load: Field error in object 'tiffinbox' on field 'shutdownToken': rejected value [null]; default message [must not be blank]; `solution/` → **PASS: loaded; round trip both ways: read {"name":"Ravi","mealsPerDay":2,"pricePerMeal":120,"mealType":"VEG"} -> Customer[name=Ravi, mealsPerDay=2, pricePerMeal=120, mealType=VEG] · wrote Customer[name=Ravi, mealsPerDay=2, pricePerMeal=120, mealType=VEG] -> {"name":"Ravi","mealsPerDay":2,"pricePerMeal":120,"mealType":"VEG"}**; `near-miss-short-token/` → FAIL: the context did not load: Field error in object 'tiffinbox' on field 'shutdownTokenLongEnough': rejected value [false]; default message [tiffinbox.shutdown-token must be 16 characters or more]; `near-miss-no-round-trip/` → FAIL: REFUSED: no round trip - exit 0 and a green report, but the round-trip lines read 0 and 0 (both must be 1): a pass is the round trip, never the exit alone.
The solution in one sentence (13 words): "Give the slice the token its settings record asks for: @JsonTest(properties = "tiffinbox.shutdown-token=not-the-real-token")."

## Notes for the script writer

- Gloss once: "a slice: a test annotation that loads one part of the application".
- Say the census definition on the table (one per block). A cell is measured or says "not measured"; never "every slice".
- The `@WebMvcTest` row: bare it is refused on this tree (read the refusal); the 250 beans are the tree's own TiffinBoxWebTest's, with five
  mocks — label it "the tree's own", never "bare".
- `@DataMongoTest` / `@DataElasticsearchTest` bare are refused here: the missing beans belong to auto-configurations this tree's
  `application.yaml` excludes — this tree's refusals, read with their exception text, not Boot's generic behaviour.
- `@RestClientTest`'s TiffinBox count under this definition excludes the generated ApiApi's JDK proxy (printed apart in the capture).
- Block 2's rows carry their own imports and containers — never set beside Block 1's as the same slice's two numbers.
- Course 6 unit 28's live line is Course 6's tree (Boot 4.1.1, no security), said only as Course 6's: "the slice holds a hundred and thirty beans, seven of them TiffinBox's, on Boot four point one, here".
- No duration word and no word that rates a run (no timing measured). Ports are `<port>` / the stand-in 22129; `not-the-real-token` is
  named, never masked.

## Not measured here

Any timing. `@WebFluxTest`, `@GraphQlTest`, `@DataLdapTest` (not on this tree / not run).

## Reproduce

`bash c11-unit03/receipts.sh` (bash 3.2 or 5; JDK 25; the seed `testing-spring-apps/_research/m2-seed-c11-s1`; Docker only for the b2
part; `B2=0` leaves it out). Captures: tree `b4a57b976554ccfb69a14ddaa5718e8d` · core `1179f3721ab04443fdaee772c390f009` · b2 `52baf9da92265bf0d5da06970ba90b35` · exercise `976392404b878e5785084959a687bdf5` · stale
`89aa72d0efa7b5ec5c4362ad0c22f98c`. `scan` and `chk` read this README, so their md5s are in `receipts.md5` only.
