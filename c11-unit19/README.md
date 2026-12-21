# c11-unit19 — Course 11, unit 19 (first commit: the move to Spring Boot 4.1.4)

This folder is not a finished unit yet. Its first commit holds only the move the lesson starts from; the lesson's evidence follows in later commits.

- `before/` — the tree the lesson starts from: `c11-unit24/after` with two changes in the root `pom.xml`, the same two that move `c11-tiffinbox` in this commit:
  - the parent `spring-boot-starter-parent` goes from 4.1.3 to **4.1.4** (Spring Framework 7.0.12, Spring Security 7.1.4, Spring LDAP 4.1.4, Spring Data 2026.0.4);
  - the `<tomcat.version>11.0.29</tomcat.version>` override and its comment are removed: Boot 4.1.4 manages Tomcat **11.0.30** itself, above the override.
  - One dated comment line above the Course 9 comments says why; those comments stay as history.
- `tree.pin` — the content hash of `before/` (the definition of `c11-unit24/harness/pin.sh`: md5 of the sorted `<md5> <path>` lines, `target/` excluded).
- `step0/` — step 0, "the move", run offline on `before/` against the seed `m2-seed-c11-repin-414`: `mvn clean package` three times (205 tests: client 6, issuer 2, web 197; 16 application contexts), `mvn clean verify` once (220 tests: + 15 in the container-tests execution; 16 + 6 contexts), the web jar's md5 `aa0ca1779db614b013566bb8b779bf61` on all four builds, 192 jars in `BOOT-INF/lib`, the resolved versions, and the advisory reads. `step0/step0.md5` holds each file's md5.

Why the move (S10.23): the Spring security advisories published on 2026-12-17 affect the 4.1.3 pin. The advisory reader, on the page data of 2026-12-18, counts **22** affecting 4.1.3 and **0** affecting 4.1.4:

- Spring Boot (4): cve-2026-59463, cve-2026-59464, cve-2026-59465, cve-2026-59466
- Spring Framework (5): cve-2026-123889, cve-2026-123896, cve-2026-59451, cve-2026-59495, cve-2026-59496
- Spring LDAP (5): cve-2026-59455, cve-2026-59456, cve-2026-59469, cve-2026-59484, cve-2026-59485
- Spring Security (8): cve-2026-59402, cve-2026-59421, cve-2026-59423, cve-2026-59448, cve-2026-59458, cve-2026-59459, cve-2026-59467, cve-2026-59480

Tomcat's own security page lists **18** ranges covering 11.0.29 and **0** covering 11.0.30: CVE-2026-140028, CVE-2026-138046, CVE-2026-137918, CVE-2026-137599, CVE-2026-137115, CVE-2026-136989, CVE-2026-136824, CVE-2026-136767, CVE-2026-136450, CVE-2026-135902, CVE-2026-135329, CVE-2026-135281, CVE-2026-135103, CVE-2026-133868, CVE-2026-133325, CVE-2026-132614, CVE-2026-118580, CVE-2026-65637.

The lesson's evidence follows in later commits.

## The lesson's evidence (second commit, EV19c 2026-12-21): Contract Testing: Spring Cloud Contract Is Now Stubborn — a HARNESS unit

The sections above are the first commit's and stay as written. This commit adds `after/`, `harness/`, `exercise/`, `receipts.sh`, its captures (`.r-*.out`, `receipts.md5`) and the `after/` line of `tree.pin`. The live anchor `../c11-tiffinbox` is NOT changed by this lesson (RULING 88 (2)): every tree the receipt uses is its own, pinned in `tree.pin` (`before/`, and `after/` = `before/` + the edit set of `harness/edit/u19-edit-set.diff`). Run it: `bash c11-unit19/receipts.sh` (offline, on the seed `m2-seed-c11-s4`, which holds Stubborn Contract 0.2.5's closure; Docker for its one `verify`).

### The edit set (`after/` against `before/`: 4 files, no `src/main` file)
- root `pom.xml`: one property, `stubborn-contract.version` 0.2.5, and one comment line naming where the move to Stubborn.sh is read (the spring.io post, filed) and where these jars' Spring Cloud Contract names are read.
- `tiffinbox-web/pom.xml`: `sh.stubborn:stubborn-contract-starter-verifier` (test scope) with TWO exclusions (below), and the build tool `sh.stubborn:stubborn-contract-maven-…` with one execution, `contracts` (goals `generateTests`, `convert`, `generateStubs`), and `baseClassForTests` = `com.tiffinbox.web.ContractBase`.
- `tiffinbox-web/src/test/resources/contracts/ravi_reads_his_record.yml` (14 lines): `GET /api/v1/customers/Ravi` answers 200, `Content-Type: application/json`, and Ravi's four fields as V2's seed gives them.
- `tiffinbox-web/src/test/java/com/tiffinbox/web/ContractBase.java` (29 lines): the whole application on H2, MockMvc with TiffinBox's own security chain applied, every request signed in as Ravi over HTTP Basic — the customer the path names (TiffinBoxSecurity's rule for this route), his password the test JVM's generated one.

The build tool writes, at `generate-test-sources`, ONE test class — `com.tiffinbox.web.ContractVerifierTest`, 41 lines, one test — in `target/generated-test-sources/contracts` (never committed), and at `package` two stub files (a WireMock mapping and the contract) into `tiffinbox-web-1.0.0-stubs.jar`. That jar's md5 is NOT a record: its entries carry the build's wall-clock time and each mapping a fresh random id, so it changes every build; the runs of record never compare it.

### What was measured (`.r-liveA.out`, `.r-liveB.out`, `.r-liveC.out`; the day's batches: `harness/record/batches19.txt`)
- `mvn verify` on `after/`: 221 tests — client 6, issuer 2, web 198 in default-test (197 + the generated contract test) and 15 in container-tests, unchanged — against 220 on `before/` (step 0); application contexts 16 and 6, unchanged: the generated test runs in a context the suite already had. `mvn package`: 206 against 205.
- The executable jar's lib list is EQUAL to step 0's (192 jars), and so is the web module's runtime dependency tree.
- THE HAZARD (a test-scope line changes the shipped jar): without the two exclusions, the same build ships `asm-7.1.jar` in place of `asm-9.11.1.jar` — the verifier starter's cglib 3.3.0 asks for asm 7.1, nearer in the tree than the jar's own asm, and Maven widens it to compile scope (`harness/record/bootinf-raw.txt`, `deptree-web-full-raw.txt`). One exclusion (asm) brings the lib list back but not the runtime tree: `jakarta.inject-api` 2.0.1 then moves under the same starter (`deptree-web-runtime-excl1.txt`); the second exclusion brings both back (`bootinf-excl2.txt`, `deptree-web-runtime-excl2.txt`).
- THE SPINE: one JVM property in every test fork, `-Dspring.jackson.property-naming-strategy=SNAKE_CASE`, and the API writes `meal_type` for `mealType`. The generated contract test goes red ("Parsed JSON [{…"meals_per_day":2…}] doesn't match the JSON path [$[?(@.['mealsPerDay'] == 2)]]"); `OpenApiSpecTest` stays green; the client's `TiffinBoxClientTest` stays green. On `before/`, the same property turns 32 of web's 197 tests red, in 12 classes (the day's record); on `after/`, 33 of 198, in 13 classes: those 12 and the contract test.
- Plants (each red with its line): the producer renaming one field on the wire (a mix-in, in a copy's main code) — the contract test red, `OpenApiSpecTest` green; `ContractBase` without the signed-in request — "expected: 200 but was: 401"; the contract changed to `mealKind` — the producer's generated test red.

### The consumer's side: NOT in this lesson's tree (RULING 88 (3))
Stub Runner (`stubborn-contract-starter-stub-runner`, `StubsMode.LOCAL`) finds the `-stubs` jar in the run's own repository copy, offline, and then the client's test context does not start on this tree's Spring Boot 4.1.4: `java.lang.NoSuchMethodError: 'org.eclipse.jetty.util.component.Environment org.eclipse.jetty.util.component.Environment.ensure(java.lang.String)'` — WireMock's Jetty 12.0.30 modules beside Boot's Jetty 12.1.16 (`.r-liveC.out`, every run). A test-scope import of Jetty's own 12.0.30 BOM in the client made it run on the day (green three times, red on the changed field; `harness/record/batches19.txt`), but with Stub Runner's starter the client's compile and runtime dependency trees are no longer equal to `before/`'s, so the arm is dropped: on this pin, the stub was not consumed. The test as first written is kept in `harness/consumer/` (its empty configuration in package `slice`, outside `com.tiffinbox`), and the receipt runs it only to show that failure.

### For the script — MAY say (each rests on the capture named)
- One YAML contract, fourteen lines, became one generated test class with one test. [.r-liveA.out, .r-tree.out]
- The build also wrote two stub files into a separate stubs jar. [.r-liveA.out]
- The suite went from two hundred and twenty tests to two hundred and twenty-one, and the application contexts stayed the same. [.r-liveA.out]
- Without two exclusions, a test-scope line put an older asm jar into the jar we ship. [.r-liveB.out, harness/record/bootinf-raw.txt]
- With one property, the contract test went red while OpenApiSpecTest and the client's test stayed green. [.r-liveB.out]
- Without the contract test, that property turned thirty-two of a hundred and ninety-seven web tests red, in twelve classes. [harness/record/batches19.txt]
- On this Spring Boot, the stub runner's consumer test did not start: two Jetty versions met on one class path. [.r-liveC.out]
- Spring's blog post of the sixth of July hands Spring Cloud Contract's maintenance and ownership to Stubborn.sh, and takes it out of future Spring Cloud release trains. [_research/stubborn-source-2026-12-21/BLOG-READ-2026-12-21.md]
- These jars still carry Spring Cloud Contract's names: the old Contract class ships inside the new jar. [_research/ev19-2026-12-21/rec/e190.txt, e190b.txt]
- A contract cut down to the one field name, with three fields deleted, left the contract test green — and the exercise refuses it: it no longer says what the consumer reads. [.r-exercise.out]

### MAY NOT say
- Stubborn Contract's group id or version is on Spring's blog. (The post names none: BLOG-READ.)
- Spring Cloud Contract gets no more releases. (The post does not say whether or until when: BLOG-READ.)
- The consumer's stub worked on this Spring Boot. (It did not, as declared.)
- The stubs jar is the same every build. (It is not.)
- OpenApiSpecTest catches a renamed field. (It stayed green.)
- The contract test went red in thirty-two tests. (Thirty-two is the suite's count on `before/`, without the contract test.)
- A type match on the four fields is refused. (NOT MEASURED: the near miss that ran cuts the contract down to the one field name, three fields deleted.)
- Loosening the contract to a type match turns the test green. (NOT MEASURED, the same reason.)

### Exercise (`exercise/`)
`exercise/QUESTION.txt`: A config line broke the contract test while OpenApiSpecTest stayed green. Make the contract test green again without editing the contract. The shipped file `exercise/application.yaml` is `after/`'s with ONE line added under `jackson:` (`property-naming-strategy: SNAKE_CASE`).

`exercise/SOLUTION.txt`: delete that line. `bash exercise/check.sh YAML [CONTRACT]` READS first (is the contract the shipped one, byte for byte?), then runs the generated contract test and `OpenApiSpecTest` on a copy of `after/` with the answer, and prints their result lines. SOLVED only with the shipped contract, the contract test green and `OpenApiSpecTest` green. Measured in every receipt (`.r-exercise.out`): the QUESTION file is red and NOT SOLVED; the SOLUTION file is SOLVED; the near miss "a contract cut down to the one field name (three fields deleted)" (`exercise/answers/NEAR-cutdown.*`: the body keeps `name: Ravi` and deletes `mealsPerDay`, `pricePerMeal` and `mealType`; its one matcher checks `$.name` by type) runs GREEN and is NOT SOLVED, refused by name — the contract no longer says what the consumer reads. (EV19-FIX, RED #581: this near miss was first named "a type match" and its files `NEAR-typematch.*`; it deletes three fields, so it is renamed. A type match on the four fields was never run.)

### What this receipt does NOT run
The anchor (`../c11-tiffinbox` is never read); unit 20's contract test (ruled after EV20a); a fetch of any kind; the consumer with Jetty's 12.0.30 BOM (the day's record only); the advisories of Stubborn Contract's closure (NOT CHECKED).
