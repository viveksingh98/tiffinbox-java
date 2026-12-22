# c11-unit20 — Course 11, unit 20: Consumer-Driven Contracts with Pact (a HARNESS unit)

`before` and `after` both point at `../c11-unit19/before` — ONE frozen tree, pinned once in `tree.pin`. This lesson changes no file of the course's application: `../c11-tiffinbox` is untouched (RULING 93). Every build runs on a copy of that tree which `harness/mktree20.py` turns into the labelled harness tree, in package `harness20`. Run it: `bash c11-unit20/receipts.sh` (offline, on the seed `m2-seed-c11-s4`; Docker for its one `verify`; every Maven run inside `harness/loopback-only.sb`, which lets nothing leave this Mac, not even a name lookup).

## The two halves
- **The client writes the contract** — `harness/src/client/CustomerPactTest.java`, in `tiffinbox-client`. Its generated interface (Course 9, unit 10) calls Pact's mock server, a real socket on a free port, for `GET /api/v1/customers/Ravi`. When the test passes, Pact writes `target/pacts/tiffinbox-client-tiffinbox.json`: one interaction, the state "Ravi exists", four body fields — the name exact, the other three by type.
- **The API replays it** — `harness/src/web/CustomerPactVerificationTest.java`, in `tiffinbox-web`. The whole application on a real Tomcat and a random port, through TiffinBox's own security chain: the replayed request is signed in as Ravi, the customer the path names. The state method checks that the seed holds Ravi and adds nothing.

Both sides live in one repository here, so this is one team's contract with itself. "Pact's mock server" is not unit 16's "the mock server" (Spring's `MockRestServiceServer`, which opens no socket): name it in full.

## The edit set (`harness/edit/u20-edit-set.diff`: 5 files, no `src/main` file)
- root `pom.xml`: `pact.version` 4.7.7; `pact_do_not_track` = true for every module's test JVM; the module order, the client first.
- `tiffinbox-client/pom.xml`: `au.com.dius.pact.consumer:junit5` (test scope), no exclusion.
- `tiffinbox-web/pom.xml`: `au.com.dius.pact.provider:spring7` (test scope) with THREE exclusions.
  - `commons-lang3` and `reactor-core`: without them these two move under Pact in the web module's runtime tree (same versions, another path); with them the runtime and compile trees equal `before/`'s.
  - `guava`: two truths, both said. Pact's own broker client names guava, and this lesson has no broker. AND the course's offline seed does not hold that jar (guava 33.7.2-jre, only its POM): with guava left in, the build stops before any test. The verification ran green without it, and no log line names a missing class. What else in Pact's closure would want guava was not measured.

## What was measured
- `mvn verify` on the harness tree: 222 tests — client 7, issuer 2, web 198 and 15 in container-tests — against 220 on `before/` (step 0 of unit 19). Contexts 16 and 6, unchanged. The jar's lib list equals step 0's 192 jars, and no entry of the jar names Pact; the jar's md5 moves, because the jar carries a copy of the web POM. [`.r-liveA.out`]
- TWO BREAKS in the API, whole suite. One JVM property, SNAKE_CASE: web 33 of 198 red in 13 classes, the verification among them, with one line naming all three lost fields. One field renamed on the wire (a mix-in, `mealType` written as `mealKind`): 26 of 198 in 11 classes, the verification among them, naming `mealType`. Under both, `OpenApiSpecTest` and every client test stay green, `CustomerPactTest` included, and the pact file does not change. [`.r-liveB.out`]
- So the red is on the API's side, in the API's build. The client's half alone sees no change in the API.
- PLANTS. A customer the seed does not hold, with a state method that seeds nothing: "expected status of 200 but was 404". No sign-in: 401. No state method: "Did not find a test class method annotated with @State("Ravi exists")". An EMPTY state method stays green: the seed already holds Ravi, so Pact cannot tell. [`.r-liveC.out`]
- THE FILE BY HAND. A field renamed: red. The exact name changed: red. The example value of a type-matched field changed (`VEG` to `NON_VEG`): green, only its type is compared. The file deleted: red, "No Pact files were found to verify". [`.r-liveC.out`]
- THE MODULE ORDER. In `before/`'s order (web, then client) a clean copy is red with "No Pact files were found to verify" and the client is never built. With a pact file left from an earlier build the same order is green on the OLD file: it replayed the old interaction while the client's test had already renamed it. The harness tree lists the client first. [`.r-liveC.out`]
- TELEMETRY. Without `pact_do_not_track`, Pact prints "we are tracking events anonymously" and calls `www.google-analytics.com`; inside the sandbox the lookup fails and the exception is printed. With the property: no such line, no call. [`.r-liveB.out`]

## Beside unit 19 (`.r-beside.out`; unit 19's captures are filed copies, md5-checked against its own `receipts.md5`)
| | unit 19, Stubborn Contract | unit 20, Pact |
|---|---|---|
| who writes the contract | the API's side, a YAML file | the client's side, a test |
| by hand | 14 lines + a 29-line base class | 55 lines + 55 lines |
| written by the build | 1 test class (41 lines), 2 stub files | 1 pact file (80 lines) |
| red under SNAKE_CASE | the generated test, in the web module | the verification, in the web module |
| the client's tests under it | green | green |

Unit 19 measured the API's side only: its stub was not read by a client there.

## For the script — MAY say (each rests on the capture named)
- The client's test wrote the contract: one interaction, four fields. [.r-liveA.out]
- Three of the four fields are matched by type; the name is matched exactly. [.r-liveA.out]
- The API replayed that file against the running application, signed in as Ravi, and it matched. [.r-liveA.out]
- One property renamed the fields on the wire: the replay went red and named all three lost fields in one line. [.r-liveB.out]
- Under that same property OpenApiSpecTest and all seven client tests stayed green. [.r-liveB.out]
- The replay was one of thirteen red classes under that property, and its line names the fields the client asked for. [.r-liveB.out]
- An empty state method stayed green, because the seed already holds Ravi. [.r-liveC.out]
- With no pact file the verification is red: "No Pact files were found to verify". [.r-liveC.out]
- With the web module built first, the replay read the last build's file. [.r-liveC.out]
- Pact reports its use to Google Analytics unless one property is set; we saw the attempt fail in a sandbox. [.r-liveB.out]
- Two hundred and twenty-two tests, and the application contexts stayed the same. [.r-liveA.out]
- Three exclusions: two keep the dependency trees as they were; guava is asked for by Pact's broker client, and our offline copy does not hold that jar. [.r-liveB.out]
- Unit 19's contract was fourteen lines of YAML on the API's side; here it is a test on the client's side. [.r-beside.out]

## MAY NOT say
- Only the contract test caught the break. (Twelve other web classes went red under SNAKE_CASE, ten under the rename.)
- The client's test goes red when the API changes. (It stayed green under both breaks.)
- OpenApiSpecTest misses every rename. (The rename measured is wire-only, a mix-in; a rename of the Java field was not run.)
- Pact proves the state is right. (An empty state method stayed green.)
- Pact does not need guava. (Only this HTTP replay, with no broker, ran without it.)
- Unit 19's stub was tested against a client. (It was not.)
- Pact is better, faster or easier than Stubborn Contract. (Nothing of the kind was measured.)
- The course's application now ships this check. (It does not: this is a harness.)
- `@IgnoreNoPactsToVerify` alone turns the red replay green. (NOT MEASURED: the near miss that ran also reads another folder, one with no pact file in it.)
- Any number that is only in `harness/record/batches20.txt`, the day's record.

## Exercise (`exercise/`)
`QUESTION.txt`: The replay is red: the API writes meal_type, the client reads mealType. Make it green without editing either test. The shipped `application.yaml` is the tree's own with ONE line added under `jackson:`.

`SOLUTION.txt`: delete that line. `bash exercise/check.sh YAML [CLIENT_TEST] [API_TEST]` reads first (are both tests the shipped ones, byte for byte?), then runs both. SOLVED only with both tests unedited and green and the pact file equal to the filed one. Measured in every receipt (`.r-exercise.out`): QUESTION red, NOT SOLVED; SOLUTION SOLVED; two near misses run GREEN and are refused by name:
- `NEAR-cutdown`: the client's test names only `name` — the pact no longer says what the client reads;
- `NEAR-nopacts`: the verification is told to ignore a missing pact file (`@IgnoreNoPactsToVerify`) AND to read another folder, `pacts` in the web module, which does not exist and so holds no pact file — 0 interactions replayed. The annotation alone, with the client's folder still read, was never run.

## What this receipt does NOT run
A broker of any kind; Pact with guava on the class path; MockMvc as the replay's target; more than one interaction; the client's own plants and the merge without `clean` (the day's record only); unit 19's tools; the advisories of Pact's closure (NOT CHECKED).
