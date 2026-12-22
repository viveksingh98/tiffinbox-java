# c11-unit21 — Course 11, unit 21: Architecture Tests with ArchUnit (an anchor change: one test class and its POM lines)

`before` points at `../c11-unit19/before`; `after/` is that tree plus three files. Both are pinned in `tree.pin` (`harness/pin.sh`). The same three files change in `../c11-tiffinbox`, whose README also gains one sentence. `receipts.sh` builds only on copies of these two trees and never reads the live anchor, which later lessons change. Run it: `bash c11-unit21/receipts.sh` (offline, on the seed `m2-seed-c11-s4`; Docker for its one `verify`; every Maven run inside `harness/loopback-only.sb`).

## The edit set (`harness/edit/u21-edit-set.diff`: 3 files, no `src/main` file)
- root `pom.xml`: `archunit.version` 1.5.1 and one comment line (ArchUnit is not in Boot's BOM).
- `tiffinbox-web/pom.xml`: `com.tngtech.archunit:archunit-junit6`, test scope.
- `tiffinbox-web/src/test/java/com/tiffinbox/web/ArchitectureTest.java`: one class, one rule, run by ArchUnit's own JUnit engine.

## The rule
No class in `com.tiffinbox.web` or below may access a method that is named `(save|delete|flush).*` and belongs to `CustomerEntityRepository` or to a type above it. Its reason: `CustomerRepository` carries the `@CacheEvict`; a write around it leaves the cached list as it was. Reading is allowed: `Pauses` calls `findByName`.
- **The names are derived, not typed.** `harness/reads21.py` reads Spring Data's own `SimpleJpaRepository`: the class is `@Transactional(readOnly = true)`, and a method that writes has a `@Transactional` of its own. Twelve names; the pattern takes exactly those twelve and no read. `save.*|delete.*` would miss `flush`. [`.r-liveA.out`]
- **`assignableFrom`, not `assignableTo`.** `customers::save` is compiled as `CrudRepository.save`, and so is a save through a variable of type `CrudRepository`. With `assignableTo` the rule sees neither. [`.r-liveC.out`, `.r-exercise.out`]
- **The dependency form is red on the code as it is.** "No web class may depend on `CustomerEntityRepository`" blames `Pauses`, which only reads through this repository (it stores its pauses by the EntityManager): its field, its constructor and its one call. [`.r-liveC.out`]

## What was measured
- `mvn verify` on `after/`: 221 tests, 206 of them in the default-test execution that `mvn package` runs and 15 in container-tests; `before/` has 220 (unit 19's step 0). One class more, one test more. Contexts 16 and 6, as before: `ArchitectureTest` starts none. In its JVM the class every Spring application context extends is never initialised; in the control's, `StaleListTest`, it is, once. [`.r-liveA.out`, `.r-liveC.out`]
- The executable jar differs from `before/`'s in one entry, its copy of the web POM; the 192 library jars are the same list, and none names ArchUnit. Runtime and compile dependency trees are equal in all four modules. [`.r-liveA.out`, `.r-liveB.out`]
- ArchUnit imports 110 classes, 24 of `tiffinbox-core` and 86 of `tiffinbox-web`: the number of main class files on disk. They are class-file version 69 (JDK 25). [`.r-liveA.out`, `.r-liveC.out`]
- THE PLANTED SAVE. A web class that calls `customers.save`: `mvn clean package` fails, `ArchitectureTest` is the one red class of 56, its message names the method, the call and the line, and the web module's jar is not built. The same class through `CustomerRepository.add` is green. [`.r-liveB.out`]
- OTHER WRITES THROUGH THE REPOSITORY, each red alone: the method reference, the wider-typed variable, `deleteAllInBatch`, `flush`, and a save inside `Pauses`. [`.r-liveB.out`]
- WHAT THE RULE DOES NOT SEE, each planted (its call is read back from the built class) and green alone: a JdbcTemplate INSERT, `EntityManager.persist`, and an entity read by `findByName` and changed inside a transaction, where no write method is called. [`.r-liveB.out`] Over HTTP these three leave the same old list as the save the rule forbids (the INSERT there by `JdbcClient`). [`.r-liveC.out`]
- WHAT IT BLAMES TOO MUCH: `dishes::save` in a web class, a save of dishes, is red as well: in the class file it is `CrudRepository.save` too. No class of the application does this today. [`.r-liveB.out`]
- THE OLD LIST, over a real socket and TiffinBox's own security chain. The cache is Caffeine's `customers`, one per context; the path that skips its eviction is `CustomerEntityRepository.save`. After it the table has 5 rows and `GET /api/v1/customers` still lists 4: the owner sees an old list. Through `CustomerRepository.add` the list has 5. That route is the owner's: Asha 200, Ravi 403, nobody 401. [`.r-liveC.out`]
- A RULE FOR S11.39, in the harness only: no test configuration in `com.tiffinbox` beyond these three, `ResourceServerProfileYamlTest.Bind`, `OAuth2ProfileYamlTest.Bind` and `OpaqueProfileYamlTest.Bind`. Green; red on a planted `HarnessConfig`. It needs a class of its own, because it must import the test classes and `ArchitectureTest` must not (with the tests imported, three test classes that write rows of their own are blamed). It reads the web module only: the client module's nested configuration is out of its sight. [`.r-liveC.out`]
- THE WEB PACKAGE MISSPELT, in a harness form of the rule without the name filter: red, "failed to check any classes", because no class matches. The shipped rule was not misspelt, and a misspelt import package, class or name pattern was not run. [`.r-liveC.out`]
- S11.5's BATCH, recorded once and re-read: 30 runs, 0 red, 0 contexts; that bounds a failure rate below 9.5 %, one-sided 95 %, and says no more. [`.r-batch.out`]

## For the script — MAY say (each rests on the capture named)
- One test class, one rule; no application context starts for it, and no application code changed. [.r-tree.out, .r-liveA.out, .r-liveC.out]
- ArchUnit read a hundred and ten classes, twenty-four in core and eighty-six in web. [.r-liveC.out]
- Twelve write names, read off Spring Data's own class; three words cover them: save, delete, flush. [.r-liveA.out]
- One web class touches the entity repository, Pauses, and it only reads through it. [.r-liveA.out]
- The first idea, no web class may depend on it, is red on Pauses. [.r-liveC.out]
- A web class that saves around CustomerRepository fails the package build, and the message names the class, the call and the line. [.r-liveB.out]
- A method reference is compiled as CrudRepository's save; one word in the rule, assignableFrom, catches it. [.r-liveB.out, .r-liveC.out]
- Three writes stay green under the rule: a JDBC insert, the EntityManager, an entity changed in a transaction. [.r-liveB.out]
- After each of those three the list is old too. [.r-liveC.out]
- The rule also blames a web class that saves dishes by method reference. [.r-liveB.out]
- The table has five customers, the owner's list shows four. [.r-liveC.out]
- The library list and the dependency trees that ship did not change; the test count went up by one, the contexts by none. [.r-liveA.out, .r-liveB.out]
- When we misspelt the web package, the rule went red, not green. (A harness form without the name filter.) [.r-liveC.out]
- The rule is now in the course's application. [harness/edit/u21-edit-set.diff]

## MAY NOT say
- The rule prevents stale lists, or keeps the cache correct. (Three writes it does not see leave the same old list.)
- A customer, or a user, sees the old list. (The route is the owner's; Ravi gets 403.)
- No web class touches CustomerEntityRepository. (Pauses reads it.)
- ArchUnit runs the application, or checks behaviour. (It reads class files.)
- Every write is caught. (Only a call or a method reference to the twelve names on this repository's types, in com.tiffinbox.web; writes in tiffinbox-core, by reflection, or from a lambda's body were not measured.)
- The rule is exact. (It also blames `dishes::save`.)
- The jar did not change. (One entry did: its copy of the web POM.)
- The test is not flaky, or is fast. (30 runs give a bound; no time was measured.)
- The scan-reach rule is in the application. (It is in the harness.)
- Any number that is only in `harness/record/batches21.txt`, the day's record.

## Exercise (`exercise/`)
`QUESTION.txt`: This rule is red on Pauses, which only reads through the entity repository. Make it refuse the writes instead, and let Pauses read. The shipped `ArchitectureTest.java` is the dependency form.

From this folder, `bash exercise/check.sh exercise/ArchitectureTest.java` runs your rule twice: on the code as it is (it must be green) and on a copy with six planted writes in six web classes, `Pauses` among them (it must be red and name all six). It needs a Mac, JDK 25, Maven and this course's offline Maven seed, which is not in the repository; without the seed, or without a file it can read, it refuses and gives no verdict. Measured in every receipt (`.r-exercise.out`): QUESTION NOT SOLVED; SOLUTION SOLVED; four near misses NOT SOLVED, each refused by name:
- `NEAR-withoutPauses`: the dependency form with `Pauses` left out by name. Green on the code; a save inside `Pauses` is not seen.
- `NEAR-saveOnly`: the names `save.*` only. `deleteAllInBatch` and `flush` are not seen.
- `NEAR-withTests`: `DoNotIncludeTests` left out. Red on the code as it is, on three test classes: `CustomerAddedEventsTest`, `CustomerFieldsTest` and `CustomerQueryCountTest`.
- `NEAR-assignableTo`: `customers::save` and the save through a `CrudRepository` variable are not seen.

## What this receipt does NOT run
Plain ArchUnit in a Jupiter test and the build on an older seed (the day's record only); any other ArchUnit rule or its freeze store; a write from a lambda's body or by reflection; the effect of a scanned `HarnessConfig` on a context; the batch (recorded once); the advisories of ArchUnit's closure (NOT CHECKED). Module rules are Course 15's, *Spring Modulith & Architecture*.
