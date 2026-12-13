# Course 11, unit 14 - The Persistence Layer

An ANCHOR-CHANGE unit, test code only. `before` = `../c11-unit08/after` (units 10-13 are harness units and keep no `after/`); `after/` =
`before` + `harness/edit/apply14.sh` = `../c11-tiffinbox`: ONE new test class,
`tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerQueryCountTest.java` - the N+1 guard on the suite's SHARED full context
(`@TiffinBoxSpringTest` + `@Transactional`; a test class, not a `@Configuration` / `@Component`). No `src/main` line, no POM line.
Everything else in this unit is a LABELLED harness in a scratch copy (`harness/ev14h`, package `ev14h`; and `harness/web/Ev14hPortTxTest.java`,
the one harness class in `com.tiffinbox.web`, because it needs the package-private `SignedIn` / `TestUsers` - the run counts the `Ev14h*`
beans in the app's context: 0).

Run it: `bash c11-unit14/receipts.sh` (bash 3.2 or 5; JDK 25, the Course 11 seed, offline; Docker with `postgres:18-alpine` present locally
for E14-C only). Every capture's md5 is in `receipts.md5`; `harness/chk14.py` checks each claim below and is red on its own plant.

## What the guard asserts - and what it does NOT

The shipped guard asserts **one prepared statement** (`prepareStatementCount` 1, Hibernate's statistics, H2) for `findAllByOrderByNameAsc`,
**whatever the row count**. It seeds 36 customers with a pause each inside its own transaction (rolled back), but the shared full-context
database already holds other classes' committed rows when it runs, so the customer count it PRINTS depends on suite order: the captures mask it
(`customers <n> · pause days <d>`). Never voice the guard's customer count as a fixed number.

The numbers **40 customers / 77 pause days** and **41 statements** belong to E14-C's LABELLED harness (`ev14h.Ev14CounterTest` on H2,
`ev14h.Ev14PgTest` on PostgreSQL, the data slice: Flyway's 4 customers + 36), not to the shipped guard.

## P0 - the guard in the default execution (`.r-p0.out`)

    p0-before: default-test 51 classes · 192 tests · 0 failures · 0 errors · 0 skipped
    p0-before: census (ContextCacheReport): last line 'context cache: 15 contexts loaded'
    EVENTS p0-before (Testcontainers-labelled container events in the run's window, any session): lines 0 · image pull events 0
    p0-before: jar md5 46a656e2d029831b705688270d6c2858
    EXPECT p0-after: maven 0 · 52 classes · 193 tests · 0 F / 0 E · census 15 (16 = the +0 claim DEAD) · guard prepareStatementCount 1 · events 0 · jar md5 = p0-before's
    p0-after: default-test 52 classes · 193 tests · 0 failures · 0 errors · 0 skipped
    p0-after: census (ContextCacheReport): last line 'context cache: 15 contexts loaded'
    p0-after: U14 GUARD findAllByOrderByNameAsc · customers <n> · pause days <d> · prepareStatementCount 1 · queryExecutionCount 1 · statistics on before false
    EVENTS p0-after (Testcontainers-labelled container events in the run's window, any session): lines 0 · image pull events 0
    p0-after: jar md5 46a656e2d029831b705688270d6c2858
    p0-plant: default-test 52 classes · 193 tests · 1 failures · 0 errors · 0 skipped
    p0-plant: census (ContextCacheReport): last line 'context cache: 15 contexts loaded'
    p0-plant: U14 GUARD findAllByOrderByNameAsc · customers <n> · pause days <d> · prepareStatementCount <n+1> · queryExecutionCount 1 · statistics on before false
    p0-plant: FAILURE com.tiffinbox.web.CustomerQueryCountTest.everyCustomerAndHerPausesInOneStatement: org.opentest4j.AssertionFailedError: expected: 1L but was: <n+1>L
    EVENTS p0-plant (Testcontainers-labelled container events in the run's window, any session): lines 0 · image pull events 0
    p0-plant: the red's 'but was' = the same run's guard customers + 1 (one statement for the customers, one per customer for her pauses): yes · the red's prepareStatementCount = the same run's guard line's: yes
    p0-alone: default-test 1 classes · 1 tests · 0 failures · 0 errors · 0 skipped
    p0-alone: U14 GUARD findAllByOrderByNameAsc · customers <n> · pause days <d> · prepareStatementCount 1 · queryExecutionCount 1 · statistics on before false
    p0-restore: default-test 1 classes · 1 tests · 1 failures · 0 errors · 0 skipped
    p0-restore: U14 GUARD findAllByOrderByNameAsc · customers <n> · pause days <d> · prepareStatementCount 1 · queryExecutionCount 1 · statistics on before false
    p0-restore: FAILURE com.tiffinbox.web.CustomerQueryCountTest.everyCustomerAndHerPausesInOneStatement: org.opentest4j.AssertionFailedError: [Hibernate statistics put back as found] expected: false but was: true
    J1 — the jar (test sources never enter it): before / after built twice more each (clean package -DskipTests, Docker off)
    J1 before build 2: maven exit 0 · Downloading from 0 · jar md5 46a656e2d029831b705688270d6c2858
    J1 before build 3: maven exit 0 · Downloading from 0 · jar md5 46a656e2d029831b705688270d6c2858
    J1 after build 2: maven exit 0 · Downloading from 0 · jar md5 46a656e2d029831b705688270d6c2858
    J1 after build 3: maven exit 0 · Downloading from 0 · jar md5 46a656e2d029831b705688270d6c2858

The guard can fail: with the entity graph removed (src/main, scratch only) it is the only red, and its `but was` equals the same run's
customers + 1. The restore of Hibernate's statistics switch is asserted too, and that assertion is red on its own plant.

## E14 - the harness on H2 (`.r-harness.out`) and E14-C on PostgreSQL (`.r-pg.out`)

    EV14S s1ClassOnly inside: [Sql Class]
    EV14S s1ClassOnly after the rollback: []
    EV14S s2MethodOverride (default OVERRIDE) inside: [Sql Method]
    EV14S s2MethodOverride after the rollback: []
    EV14S s3MethodMerge (MERGE) inside: [Sql Class, Sql Method]
    EV14S s3MethodMerge after the rollback: []
    EV14 r0Database rows before the test's transaction: 4
    EV14 r0Database H2 2.5.250 (2026-08-29) · TestTransaction.isActive true · flaggedForRollback true
    EV14 r0Database rows after the test's rollback: 4
    EV14 r1RollbackRemovesTheRow rows before the test's transaction: 4
    EV14 r1RollbackRemovesTheRow rows inside the test after save: 5
    EV14 r1RollbackRemovesTheRow rows after the test's rollback: 4
    EV14 f1RenameToATakenNameNoFlush rows before the test's transaction: 4
    EV14 f1RenameToATakenNameNoFlush renamed Ravi to Meera, no flush · Meera rows in the database now 1
    EV14 f1RenameToATakenNameNoFlush rows after the test's rollback: 4
    EV14 f2RenameToATakenNameFlush rows before the test's transaction: 4
    EV14 f2RenameToATakenNameFlush RED org.hibernate.exception.ConstraintViolationException: could not execute statement [Unique index or primary key violation: "PUBLIC.CONSTRAINT_52 INDEX PUBLIC.CONSTRAINT_52_INDEX_A ON PUBLIC.CUSTOMER(NAME NULLS FIRST) VALUES ( /* 2 */ 'Meera' )"; SQL statement: | update customer set meal_type=?,meals_per_day=?,name=?,price_per_meal=?,updated_at=?,updated_by=?,versi
    EV14 f2RenameToATakenNameFlush rows after the test's rollback: 4
    EV14 f3InsertTwinNoFlush rows before the test's transaction: 4
    EV14 f3InsertTwinNoFlush RED at save(), no flush: org.springframework.dao.DataIntegrityViolationException: could not execute statement [Unique index or primary key violation: "PUBLIC.CONSTRAINT_52 INDEX PUBLIC.CONSTRAINT_52_INDEX_A ON PUBLIC.CUSTOMER(NAME NULLS FIRST) VALUES ( /* 2 */ 'Meera' )"; SQL statement: | insert into customer (created_at,created_by,meal_type,meals_per_day,name,price_per_me
    EV14 f3InsertTwinNoFlush rows after the test's rollback: 4
    EV14 n1RequiresNewSurvives rows before the test's transaction: 4
    EV14 n1RequiresNewSurvives rows inside the test after a REQUIRES_NEW insert: 5
    EV14 n1RequiresNewSurvives rows after the test's rollback: 5
    EV14 n1RequiresNewSurvives CLEANUP deleted 1 · rows after the cleanup: 4 · Survivor rows 0
    EV14 n2NextTestSeesNothingLeft rows before the test's transaction: 4
    EV14 n2NextTestSeesNothingLeft Survivor rows 0
    EV14 n2NextTestSeesNothingLeft rows after the test's rollback: 4
    EV14C c2 findAll + getPauses (no graph, the PLANT) · database H2 2.5.250 (2026-08-29) · customers 40 · pause days 77 · prepareStatementCount 41 · queryExecutionCount 1
    EV14C c1 findAllByOrderByNameAsc (entity graph) · database H2 2.5.250 (2026-08-29) · customers 40 · pause days 77 · prepareStatementCount 1 · queryExecutionCount 1
    EV14P before the test's transaction: Port Kavya rows 0
    EV14P started web server org.springframework.boot.tomcat.TomcatWebServer · port shape <port>
    EV14P beans whose class name starts with Ev14h in the app's context: 0
    EV14P POST /customers over the socket: 201 · Port Kavya rows seen inside the test's transaction 1
    EV14P after the test's rollback: Port Kavya rows 1
    EV14P CLEANUP deleted 1 · Port Kavya rows after the cleanup 0
    ROW com.tiffinbox.web.Ev14hPortTxTest.theServersWriteIsNotTheTestsTransaction green
    ROW ev14h.Ev14CounterTest.c2PlantedNPlusOneRed FAILURE org.opentest4j.AssertionFailedError: expected: 1L but was: 41L
    ROW ev14h.Ev14CounterTest.c1EntityGraphGreen green
    ROW ev14h.Ev14DataTest.r0Database green
    ROW ev14h.Ev14DataTest.r1RollbackRemovesTheRow green
    ROW ev14h.Ev14DataTest.f1RenameToATakenNameNoFlush green
    ROW ev14h.Ev14DataTest.f2RenameToATakenNameFlush ERROR org.hibernate.exception.ConstraintViolationException: could not execute statement [Unique index or primary key violation: "PUBLIC.CONSTRAINT_52 INDEX PUBLIC.CONSTRAINT_52_INDEX_A ON PUBLIC.CUSTOMER(NAME NULLS FIRST) VALUES ( /* 2 */ 'Meera' )"; SQL state
    ROW ev14h.Ev14DataTest.f3InsertTwinNoFlush ERROR org.springframework.dao.DataIntegrityViolationException: could not execute statement [Unique index or primary key violation: "PUBLIC.CONSTRAINT_52 INDEX PUBLIC.CONSTRAINT_52_INDEX_A ON PUBLIC.CUSTOMER(NAME NULLS FIRST) VALUES ( /* 2 */ 'Meera' )"; SQL state
    ROW ev14h.Ev14DataTest.n1RequiresNewSurvives green
    ROW ev14h.Ev14DataTest.n2NextTestSeesNothingLeft green
    ROW ev14h.Ev14SqlTest.s1ClassOnly green
    ROW ev14h.Ev14SqlTest.s2MethodOverride green
    ROW ev14h.Ev14SqlTest.s3MethodMerge green

    EVENTS pg session <sid> (shape uuid: 1): create 1 start 1 die 1 destroy 1 · image postgres@sha256:77f585114c32…
    pg: left by the session before removal: 0
    pg: docker ps -a by the session after: 0
    pg: image pull events in the window 0 · volumes at the end = at the start: yes
    EV14C p2 findAll + getPauses (no graph, the PLANT) · database PostgreSQL 18.6 · customers 40 · pause days 77 · prepareStatementCount 41 · queryExecutionCount 1
    EV14C p1 findAllByOrderByNameAsc (entity graph) · database PostgreSQL 18.6 · customers 40 · pause days 77 · prepareStatementCount 1 · queryExecutionCount 1
    ROW ev14h.Ev14CounterTest.c2PlantedNPlusOneRed FAILURE org.opentest4j.AssertionFailedError: expected: 1L but was: 41L
    ROW ev14h.Ev14CounterTest.c1EntityGraphGreen green
    ROW ev14h.Ev14DataTest.r0Database green
    ROW ev14h.Ev14DataTest.r1RollbackRemovesTheRow green
    ROW ev14h.Ev14DataTest.f1RenameToATakenNameNoFlush green
    ROW ev14h.Ev14DataTest.f2RenameToATakenNameFlush ERROR org.hibernate.exception.ConstraintViolationException: could not execute statement [Unique index or primary key violation: "PUBLIC.CONSTRAINT_52 INDEX PUBLIC.CONSTRAINT_52_INDEX_A ON PUBLIC.CUSTOMER(NAME NULLS FIRST) VALUES ( /* 2 */ 'Meera' )"; SQL state
    ROW ev14h.Ev14DataTest.f3InsertTwinNoFlush ERROR org.springframework.dao.DataIntegrityViolationException: could not execute statement [Unique index or primary key violation: "PUBLIC.CONSTRAINT_52 INDEX PUBLIC.CONSTRAINT_52_INDEX_A ON PUBLIC.CUSTOMER(NAME NULLS FIRST) VALUES ( /* 2 */ 'Meera' )"; SQL state
    ROW ev14h.Ev14DataTest.n1RequiresNewSurvives green
    ROW ev14h.Ev14DataTest.n2NextTestSeesNothingLeft green
    ROW ev14h.Ev14PgTest.p2PlantedNPlusOneRed FAILURE org.opentest4j.AssertionFailedError: expected: 1L but was: 41L
    ROW ev14h.Ev14PgTest.p1EntityGraphGreen green
    ROW ev14h.Ev14SqlTest.s1ClassOnly green
    ROW ev14h.Ev14SqlTest.s2MethodOverride green
    ROW ev14h.Ev14SqlTest.s3MethodMerge green

Every count carries its scope: the COUNTER (`prepareStatementCount` = statements Hibernate prepared; `queryExecutionCount` = queries it ran,
which leaves out the collection loads), the DATABASE (printed and asserted per line), the QUERY METHOD, and the row count. PostgreSQL's
`queryExecutionCount` is captured as 1 on both query paths, the same as H2's: a sentence about "one query" must name that counter and the
database. NOT measured, NOT shown (carried): the JDBC-side count (datasource-proxy needs a POM line and a fetch).

## The exercise (`.r-exercise.out`)

"This test renames Ravi to Meera and passes. Make it catch the taken name." (14 words)

    shipped (package ev14x.broken) · [taken: Meera] green · [free: Nobody] green -> NOT SOLVED: green on the free name: the check cannot fail;
    solution (package ev14x.solution) · [taken: Meera] green · [free: Nobody] red-by-assertion AssertionError -> SOLVED
    also-solved-save-and-flush (package ev14x.alsosolvedsaveandflush) · [taken: Meera] green · [free: Nobody] red-by-assertion AssertionError -> SOLVED
    near-miss-flush-outside (package ev14x.nearmissflushoutside) · [taken: Meera] red-by-error org.hibernate.exception.ConstraintViolationException · [free: Nobody] green -> NOT SOLVED: red by ERROR on the taken name (not asserted: red while the name is taken); green on the free name: the check cannot fail;
    near-miss-save-and-flush-hibernate-type (package ev14x.nearmisssaveandflushhibernatetype) · [taken: Meera] red-by-assertion AssertionError · [free: Nobody] red-by-assertion AssertionError -> NOT SOLVED: red on the taken name (AssertionError);
    near-miss-clear-in-the-assertion (package ev14x.nearmissclearintheassertion) · [taken: Meera] red-by-assertion AssertionError · [free: Nobody] red-by-assertion AssertionError -> NOT SOLVED: red on the taken name (AssertionError);
    near-miss-clear-no-flush (package ev14x.nearmissclearnoflush) · [taken: Meera] green · [free: Nobody] green -> NOT SOLVED: green on the free name: the check cannot fail;

Two accepted answers, said honestly: `em.flush()` inside `assertThatThrownBy(...)` with Hibernate's exception
(`PersistenceException`; the class measured is `org.hibernate.exception.ConstraintViolationException`), and `saveAndFlush` with Spring's
`DataIntegrityViolationException`. `em.flush()` outside any assertion turns the test red by an ERROR, not an assertion: the exception
escapes the test, red while the name is taken and green on a free one, where a solved test PASSES because the taken name is refused.

## S11.5's batch, full scope (`.r-b1.out`)

    record harness/b1full-record.txt md5 43c1f1875a7c7d63b3cd49947159834d · runs listed 30
    EXPECT b1full: 30 runs of 20 classes [ApiVersionTest,AuthorityNamesTest,BillingRunsTest,ConditionalGetTest,CustomerFieldsTest,CustomerQueryCountTest,DefaultLogoutTest,InputHardeningTest,KitchenHierarchyTest,MethodSecurityTest,OAuth2AccountLinkTest,OpenApiSpecTest,OrderPagesTest,OrderResourcesTest,OwnerRoutesTest,OwnershipTest,RetiredRouteTest,RouteCoverageTest,SecurityTestToolkitTest,TiffinBoxRestDocsTest] · each run maven 0 · every class 0 F 0 E · guard line prepareStatementCount 1 · census 1 context
    B1FULL tally: green 30 / red 0 of 30 · classes 20
    runs green with prepareStatementCount 1 and 1 context: 30

0 red of 30 bounds the failure rate of this batch below 9.5 % (95 %); it says nothing about other classes or other orders.

## Stale readers re-read (`.r-stale.out`, nothing edited)

    C7 U39 LIVE (C11-4, paid by title) data-jpa-hibernate/scripts-and-decks/39-capstone-tiffinbox-on-postgres.md:190 md5 db9e695f3f67… :: > "Course eleven, Testing Spring Apps, takes this up in the lesson called Testcontainers vs H two, Honestly. H2 accepted TiffinBox's old AUTO_INCREMENT line and kept a half-applied migration; PostgreSQL refused the first and rolled back the second. The first h
    C7's IT in the anchor (READ FIRST 1) _deliverables/tiffinbox-java/c11-tiffinbox/tiffinbox-web/src/test/java/com/tiffinbox/CustomerEntityRepositoryIT.java:111 md5 d502a6c0e3ec… ::         assertThat(stats.getPrepareStatementCount()).isEqualTo(1L);
    C7 U30 pinned (C11-5) _deliverables/tiffinbox-java/c7-unit30/pinned.txt:1 md5 01b5c7c0423d… :: Hibernate's statistics count every statement it prepares; the count of queries leaves out the collection loads.
    C7 U30 notes data-jpa-hibernate/scripts-and-decks/30-n-plus-1-measured.md:30 md5 4195bebaaf6c… ::   "Hibernate's statistics count every statement it prepares; the count of queries leaves out the collection loads." — beat 3a, after `get collection fetch count` 40. The session metrics (RE-MEASURE 12, MEASURED): the read-only read's block `preparing 41` ·
    C7 U30 spoken data-jpa-hibernate/scripts-and-decks/30-n-plus-1-measured.md:147 md5 47015ad78f87… :: > "So why does get query execution count stay at one? It counts the queries Hibernate ran, and the list is the only one. A customer's pauses are a collection load, and get collection fetch count says forty. Hibernate's statistics count every statement it prepa
    C8 U07 (call-back by title) spring-data-beyond-jpa/scripts-and-decks/07-testing-the-jdbc-layer.md:113 md5 4cef21a6a909… :: > "The fixture is At-S-Q-L on the class: one insert, Kavya, run before each test, inside that test's own transaction. Test one counts five customers, Kavya one. Test two counts five again, and Kavya is still one, not two."
    C8 U07 (call-back by title) spring-data-beyond-jpa/scripts-and-decks/07-testing-the-jdbc-layer.md:120 md5 a09877009966… :: > "Read after the class by the harness, with a JdbcTemplate of its own on the container: four customers, Kavya zero. Flyway's seed inserts four. So the rollback took Kavya out after each test."
    C11 U07 testing-spring-apps/scripts-and-decks/07-a-real-postgres-per-suite.md:102 md5 981d6345670a… :: > "On the labelled copy, in reverse class order, four classes ran before it started. In both orders both tests saw the same container, and both answered PostgreSQL. They share the database, not their data: each test rolls back."
    C11 U13 close (this lesson by title) testing-spring-apps/scripts-and-decks/13-mockmvctester-and-webtestclient.md:153 md5 99e55613473f… :: > "In the next lesson, The Persistence Layer. See you there."
    C7 U30 pinned sentence held byte for byte inside 30-n-plus-1-measured.md:30: 1
    C7 U30 pinned sentence held byte for byte inside 30-n-plus-1-measured.md:147: 1

## For the script

- The shipped guard asserts 1 statement (`prepareStatementCount`, H2) whatever the row count; its printed customer count is order-dependent.
- "40 customers / 77 days" and "41" are E14-C's labelled harness, on H2 2.5.250 and PostgreSQL 18.x each, the database printed per line.
- `queryExecutionCount` stays 1 on both databases (named counter, named database).
