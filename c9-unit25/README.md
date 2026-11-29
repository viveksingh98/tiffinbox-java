# Course 9 · Unit 25 — Capstone: The TiffinBox Public API

Section 5's first unit and Course 9's twentieth change to the anchor. Every feature the course built is run on one tree, twice:
"the default run" (H2 in memory, Caffeine, the buckets in the JVM, no container) and "dev" (PostgreSQL, Redis, MongoDB and
Elasticsearch by digest). Then the one thing the capstone finds missing: the generated client cannot make the course's keyed write,
because the contract never named the header. The anchor moves in three ways, and no line of the compared requests moves (the compat capture): the parent pins OpenTelemetry
`1.68.0` (the advisory `GHSA-ccrj-gw8r-854m`), the contract names the pause route's `Idempotency-Key` header and documents three statuses
with explicit content (`201`, `304`, `412`), and two route tests are added. Every number below was printed by this folder's
`receipts.sh`, three runs of record; the probe's and BLUE's rows (`61fa6ee`, U24's tree) are named as theirs where they are quoted,
never as this unit's.

## Runs of record

Three runs, each launched below load1 `20` with the load printed on its first line, each ending `every capture = published (26)`, and
`check_unit9.py 25 --runlog` read on each run log (its unit gate exits `2` until this unit's script exists, as expected; the run-log
line is the one read):

- run 1: bash `3.2.57`, `RUNNO=1 ./receipts.sh` in this folder (`mvn verify` with the five ITs on the middle tree and on `after`, and
  the exercise's two further refused variants, run here only).
- run 2: bash `5.3.9`, `RUNNO=2 bash receipts.sh` in this folder.
- run 3: bash `3.2.57`, `RUNNO=3 ./receipts.sh` in a sealed clone of the repository in a folder whose path holds a space (R.129),
  cloned from the local repository at `61fa6ee` with this unit's files and the changed anchor laid over it, and the clone's own
  `c9-tiffinbox` folder moved aside for the whole run: the static check's run there is the third, with no anchor beside it; its output
  hash is the first run's.

The pins in `receipts.md5` were taken from a development run (`NOPIN=1`) of this same script before run 1; the three runs then had to
print the same hashes. All three ran on `2026-11-29`, the evidence's start day (`USTART`, read off `.harness/ustart`, never typed into
the script). Each run's date and load are its log's first two lines.

## RE-MEASURE (settled first, each by its capture)

- `advisory` — the S9.36 read was made on `2026-11-29`, the evidence's start day, as this evidence's first act (C1 (a), bound
  by the orchestrator): `_research/docs-2026-11-29/advisories-u25/`, every line of its `MD5SUMS.txt` verified by the receipt. Tomcat's
  page is the earlier reads byte for byte (`a1a756d9…`); Spring's index holds `25` ids, all of one date, the newest on the
  page (its window rotating among that date's rows). OSV was queried over the FULL `dependency:list` of both trees (all modules, all scopes,
  offline from the seed, TiffinBox's own coordinates left out), each list filed beside the read: `before` `260` lines, `260` queries,
  `260` results, `1` hit - `opentelemetry-api` `1.62.0`, `GHSA-ccrj-gw8r-854m`, MODERATE, fixed in `1.67.0`; the middle tree `260`
  lines, `260` queries, `0` hits. The two lists differ in exactly the three OpenTelemetry lines. Central, read the same hour: Spring
  Boot's newest release `4.2.0` (no `4.1.4`), Tomcat's `11.0.29`, `opentelemetry-api`'s `1.68.0` (no `1.62.x` patch). The seed's Boot
  BOMs, read by the receipt: `4.1.0`-`4.1.3` manage `1.62.0`, `4.2.0` manages `1.68.0` - the lowest a released Boot manages at or above
  the fix, equal to the property. `RFC 9651` was filed with the read (`3.3.3` Strings in its text); `RFC 9110` and `RFC 9457` are the
  `2026-11-23` reads.
- `before` — a link, `../c9-unit24/after`, one hop: the tree `129` files `1d24c249…` = U24's after-tree line. Re-derived on it
  (R.527), each equal to U24's value: `BOOT-INF/lib` `167`, the committed spec `35,935` B `3cfb7b8f…` (`21` operations, `19` paths),
  the census `17/11/1/5`, the web module's tests `93` and the client's `5`, `5` IT classes; Boot `4.1.3`, Tomcat `11.0.29`,
  `opentelemetry-api` `1.62.0`, as the jars hold them.
- `repin` — THE MIDDLE TREE, measured first (the HOLD rule's second branch): `before` + `harness/mirror/repin.diff`, the two
  lines the parent pom gains and nothing else (asserted equal to the anchor's own pom change). Built offline with its tests: four
  `SUCCESS`, web `93`, client `5`, every class's count equal to `before`'s, `0` refusals, `0` downloads. `BOOT-INF/lib` `167` = `167`:
  exactly three jars renamed (`opentelemetry-api`, `-common`, `-context`, `1.62.0` to `1.68.0`), none added, none removed. The one
  OpenTelemetry path runs through `spring-boot-starter-data-elasticsearch` to `elasticsearch-java`. The seven and the old surface by
  count, each on its own JVM of the middle tree (`21147`), equal `before`'s - not a witness for a re-pin of a transitive jar (R.511).
  `mvn verify` on a copy of the middle tree (run 1): `14` ITs, `0` failures, `ElasticsearchIT` - the one whose client carries
  OpenTelemetry - green, five `IT BINDINGS` lines on `127.0.0.1`, nothing pulled, no container left. The middle tree's three moved
  coordinates show `0` vulnerabilities in the read. Only then was any anchor path written.
- `statuses` — the status census (R.574, C8 (a)): `harness/answers.tsv` names each answer the committed spec of unit 24 leaves
  out, with its provenance; the receipt verifies every row on the tree (a "src" or "filter" row's file must still hold its token at its
  line; a "run" row is provoked by the receipt on a fresh JVM of each tree), and COMPUTES the census from the table and each spec. On
  `before`'s spec: `28` undocumented status pairs over the `12` `/api/v1/` operations. On `after`'s: `25`. The three U25 documents are
  the pause route's `201`, the customer read's `304` and the merge patch's `412`. The `25` left, named: `304` on six reads (the shallow
  tag's: one provoked on `GET /api/v1/orders`, five by the filter's scope at `ConditionalGets.java:41`); `429` on all twelve (the
  limiter's scope at `RateLimiting.java:83`, provoked once by the burst; U19's decision kept); the merge patch's `400`, `409`, `415` and
  `422` (each provoked: a body that is not JSON, a failing `test`, a `text/plain` body, an unknown member); the key filter's `413`
  (two lines) and its two server-error refusals on the pause route (named in source at `IdempotencyKeyFilter.java:150`, `:155`, `:202`,
  `:209`; not provoked by this receipt). The documented side never answered: `before`'s pause route documents `200`; a keyed write answers `201`.
  Spring MVC's own `405`, `406` and `500` are outside the census. What this unit may say: every route, member and parameter is
  documented; these statuses are not.
- `key` — the failure receipt, on `before` (`21146`, harness-free): the SHIPPED client's `ApiApi.add1(name, days)` answers `400`
  `idempotency-key-missing` - the route requires the key (`IdempotencyKeyFilter`'s table, read off the source) and the generated method
  has no way to send it. Through "the harness's interceptor" (a `RestClient` interceptor reading a `ThreadLocal`, labelled on every
  line): the key unquoted answers `400` `idempotency-key-malformed`; quoted, `201` with a `Location`; the same request again, `201`
  with the same body and `Location` (the server's `KEY REPLAY`); the same key with `days=2`, `422` `idempotency-key-reused`. Every
  client line names `ApiApi`, the factory `JdkClientHttpRequestFactory` and `httpclient5 false` (R.575).
- `compat` — THE COMPAT GUARD, run first as a development step on a scratch copy of the final change
  (`harness/mirror/compat0.diff`) before any anchor path was written, then in every run on `after`'s jar: `before` (`21146`) against
  `after` (`21140`), a fresh JVM for each class. The seven: equal, the expected md5 - not a witness for a documentation change. The old
  surface by count (`13` requests): equal, U24's after value. The `/api/v1/` census (`11` reads): identical. THE REACH - the capstone's
  own requests to the four changed routes (`16`: the tag and its `304`; the merge patch and the JSON Patch with a stale `If-Match`, `412`
  each, then with the current tag, `200`; the pause route bare, `400`; quoted, `201`, replayed `201`; the key with `days=2`, `422`; the
  key unquoted, `400`; the new pause read back; a pause nobody has, `404`; `/kitchen`): `0` moved lines. The layers (the harness's capacity
  of five, `cap=5`): the same `429` on both, `Retry-After` present, the old route `410` not `429`. `0` moved lines in every class; the
  `412`'s body read off the wire is the same on both trees. The one artifact that moves by design is the served document
  `/v3/api-docs` (`spec`), in none of the compared requests.
- `capstone` — run A, "the default run": ONE JVM of `after` on `21140`, its start line read back (`rate limit: capacity 1000 per
  refill period …, the buckets in this JVM`, no active profile, the logging flag of `tiffinbox.idempotency` on), every line naming its
  run. versioned: `GET /api/v1/customers/Ravi` `200`; `/api/v2/…`, `/api/1.0/…`, `/api/v1.1/…` `404` problems; the old `GET /customers`
  `200`. documented: `GET /v3/api-docs` equals `after`'s committed file after the recipe, `19` paths, `21` operations, no
  `securitySchemes`, no `security`; Swagger UI `200`. paged: two items and a `next`, then the next two; the same cursor under
  `sort=oldest` `400` `cursor-mismatch`. etag: `ETag "v0"`, `If-None-Match` `304` with no body, a stale `If-Match` `412`, the current
  one `200`, the old tag again `412`. retired: `GET /customers/Ravi` `410` with `Link </api/v1/customers/Ravi>;
  rel="successor-version"`, type `route-retired`. observed: the scrape's `http_server_requests_seconds_count` rows outside `/actuator/`
  equal the access log's count per method, template and status (`_count` rows only; no `_sum`, `_max` or bucket value).
- `client` — the generated client on run A's JVM, from the client module's own test class path (`61` jars, no `httpclient5`):
  `one(Ravi)` `200` with its tag; with `If-None-Match` a `304` as a status and no body; `customerFields` the list; `orderPage` two
  pages; `CustomersApi.customer(Ravi)` the `410` as `Gone`. The coverage table (D2) prints the spec's `21` operations by method: the
  capstone's caller called `5` of them; `POST /shutdown` is never called (it stops the process); the others are not calls the
  capstone's legs need. The generated client's paths: `19`, `11` under `/api/v1/` (the version in the path); `ApiVersionInserter` `0`
  in the anchor's sources and `0` in the generated sources, a planted control line counted `1` (R.566) - the inserters of *API Versioning
  in Framework 7*. The regenerated `add1` reads `add1(String name, Integer days, @RequestHeader(value = "Idempotency-Key", required = true)
  String idempotencyKey)`; the shipped one `add1(name, days)`.
- `keyed` — on run A's JVM, the regenerated `add1(name, days, key)` with the QUOTED key as the parameter: `201`; the same call
  again `201` replayed (the same body and `Location`); the key with `days=2` `422` reused; `null` as the key an
  `IllegalArgumentException` before any request (`0` sent). The key unquoted is a `curl` line filed as the refusal, `400`
  `idempotency-key-malformed` - never a call a sentence endorses (R.577). The retry: Framework 7's core `@Retryable(maxRetries = 2)`
  on a bean (its proxy), around a method that POSTs the pause and then makes another call that fails (`one("Nobody")`, `404` - "the
  harness's lost reply"): one key minted outside the retried method - `3` attempts, one key, one pause id, `201` for each attempt; the
  control, a key minted inside per attempt - `3` attempts, `3` keys, `3` pause ids. The run's start line carries the logging flag; the
  server's log names the claims and the replays.
- `limited` — the burst, LAST on run A's JVM (C12): `GET /api/v1/customers/Ravi` until the first `429`. Computed from the access
  log: the start line's capacity `1000`; `/api/v1/` lines up to and including the first `429` `1001`, so `1000` before the refusal =
  the capacity read back. The receipt's own earlier `/api/v1/` requests on that JVM: `41`; so the burst's own count up to its
  first `429` is capacity minus earlier plus one, `960`, which the sender's own line prints too. `Retry-After` present (its value
  masked). The refusal falls inside one refill period (computed `ok`).
- `document` — the change in the unit's order. (0) The need-measure: `after`'s main sources with `before`'s tests and spec - the
  drift guard alone red, `OpenApiSpecTest.theServedDocumentIsTheCommittedOne`. (1) Step (a) alone (the middle tree + `after`'s
  `CustomerPauses.java`): the drift guard red; the spec regenerated by the recipe: ONE operation moved (`POST
  /api/v1/customers/{name}/pauses`, `add_1`), ONE parameter added (`Idempotency-Key`, `header`), the `201` where the `200` was, `20` of
  `21` operations byte-equal. (2) The final: the customer read's `304` with no content, the merge operation's `412` as
  `application/problem+json` with `ProblemDetail` and one example equal to the answer read off the wire; `before` to `after`: three
  operations moved (`add_1`, `one`, `merge`), `18` of `21` byte-equal, the `operationId`s equal, components and `info` equal. The spec
  holds ONE `PATCH` operation for the path: `jsonPatch`'s annotations do not reach the document. (3) R.583's plant: the bare copy (the
  `304` and the `412` with no `content` member) serves `*/*` for both - refused. (4) The client on both specs: `KeyedWriteTest` does
  not compile against the shipped `add1` (the build exits non-zero - the test is the witness that the contract names the header); on
  `after`'s spec only `ApiApi.java` moves among the generated sources (its `@Generated` date lines left out): the new parameter, its
  description line, `@return Created (status code 201)`, and the `304` and `412` lines.
- `routes` — a test for every route, by a deliberate break with a control (R.588): `after`'s web suite `95` (`RouteCoverageTest`
  `2`, `0` skipped). The break (`harness/mirror/break.diff`: `CustomerPauses.one` and `TiffinBoxServer.kitchen` throw; the control,
  `BillingRuns.billingRun`, throws): `5` red in `2` classes, `RouteCoverageTest` (both methods) and the control's `BillingRunsTest`. The
  same break without the new class: `3` red, the control's class alone - no earlier test names the two routes. Restored: green.
- `dev` — run B, "dev": PostgreSQL `18.6`, Redis `8.10.3`, MongoDB `8` and Elasticsearch `9.4.8` by digest, `--pull never`,
  published on `127.0.0.1` only (`21141`-`21144`), the PostgreSQL password in an env file and the JDBC URL in a config-tree file (`0600`),
  never on a command line. JVM A on `21140`, the profile "dev": its start line names `The following 1 profile is active: "dev"` and
  `the buckets in Redis (tiffinbox:api-rate:*, through RedisClient of LettuceConnectionFactory)`. Each line names its witness, or says
  "the same answer": versioned and retired, the same answers as the default run (HTTP shows behaviour, not which store served it);
  documented, "dev"'s `/v3/api-docs` is not the committed file - `24` paths, `26` operations, two `operationId`s renamed (`add`
  to `add_1`, `add_1` to `add_2`), so "documented" is said of the default run's document only (R.573); the client, the same calls;
  keyed and retry, PostgreSQL's rows read back by `psql` in the container - one new pause row for the one-key retry, three for the
  control; limited, the Redis key `tiffinbox:api-rate:127.0.0.1` read back (its type and length; a positive `PTTL`, never its value),
  and the burst on dev's JVM computed the same way: `1000` lines before the first `429` = the capacity read back. The two-JVM leg
  (capacity five by flag), JVM A on `21140` and JVM B on `21145`, one Redis bucket: A, A, A, B, B allowed, B's next refused, A's next
  refused - one key, `tiffinbox:api-rate:127.0.0.1`. The stores' footprint is read at two moments (before TiffinBox, the stores idle;
  after the capstone) with `docker stats --no-stream`: two readings, masked in the hash, never summed (R.578). The images' sizes are as
  Docker's inspect reports them. Teardown: the JVMs by their pids, the four containers removed (`rm -fv`), volumes and images as at the
  start.
- `tests` — `after`'s whole build offline: four `SUCCESS`; web `95` (every class of `before` equal, `RouteCoverageTest` `2` new),
  client `6` (`KeyedWriteTest` `1` new; the client's tests are 5 + j with j = `1`); `0` skipped; `0` refusals outside
  `RateLimitFilterTest`; no existing test method edited (`107` methods before, `110` after, `0` edited). The new classes: no disabling
  annotation, no port, socket, sleep or 4-5 digit literal; `KeyedWriteTest` writes the header's name once as a literal (the client
  module has no constant for it). `mvn verify` on a copy of `after` (run 1): `14` ITs green, five `IT BINDINGS` on `127.0.0.1`.
- `spec` — the served document by the recipe equals `after`'s committed file byte for byte: `37,341` B `4fd953f4…` (before's
  `35,935` B). Spec against wire (R.528): the pause route's `201` documented, the `200` gone, the wire `201` `application/json` with a
  `Location`; the customer read's `304` with no content, the wire `0` B; the `412`'s example equals the answer read off the wire. The
  `201` is documented with the untyped content `springdoc` gives a 2xx it cannot type (`*/*`), while the wire answers
  `application/json` with a `Location`: a named gap (C5 (a)), one of `11` untyped 2xx operations in the spec.
- `census`, `api`, `seven`, `surface`, `moved`, `keys` — the controllers `17/11/1/5` on `before`, the middle tree and `after`; the
  `/api/v1/` census `11` identical; the seven and the old surface equal on the three trees (their hashes in the captures) - neither is a
  witness for the documentation change, the reach is (R.511). The jars: the web jar's entries moved for the three annotated classes
  (with the nested `CustomerPatches$Refused`, by its line numbers, and the two index files), its `BOOT-INF/lib` the three renamed OpenTelemetry jars; the core jar `0` moved; the client jar's
  `ApiApi.class`. `keys`: the exact list of requests that carried an `Idempotency-Key` to a TiffinBox JVM in the run, by JVM, each key a
  mask.
- `exercise` — measured before written (`21148`): the broken copy (a copy of `../before`) answers `400`
  `idempotency-key-missing` through the generated `add1`, FAIL; the solved copy (the one annotation, the contract regenerated) answers
  `201` with one quoted key, PASS, under bash and `zsh -f`. The refused variants each FAIL: the annotation without the regeneration,
  the contract edited by hand, the key sent bare, the header under another name, the header optional and sent bare (three every run,
  all five in run 1).
- `title` — `Spring Boot REST API Capstone: OpenAPI Client, ETags, 429`, `57` characters by `len()`; not edited.

## The change, file by file, and every README/Javadoc sentence it rewrote or noted (R.250/R.453)

Derived by the receipt (`after/` against `before/`): `8` paths, `6` moved and `2` added; one pom; no `application*.yaml`, no
`tiffinbox-core` source, no `tiffinbox-client` main source.

- `pom.xml` (the parent): `<opentelemetry.version>1.68.0</opentelemetry.version>` after `<tomcat.version>`, with one comment line
  naming the advisory, the affected and the fixed versions and Boot `4.2.0`'s managed one.
- `CustomerPauses.java`: on `add`, ONE `@Parameter(in = ParameterIn.HEADER, name = IdempotencyKeyFilter.HEADER, required = true, …)`
  (C3 (a): the filter's own constant names the header; C4 (a): the description in the filter's own words, `schema` `string`, a quoted
  example), and `@ApiResponse(responseCode = "201", description = "Created")` where the
  `200` was (C5 (a)); two imports; a dated comment beside unit 09's "the header itself is not named". The method's body, mapping and
  name are unchanged.
- `CustomerReads.java`: `@ApiResponse(responseCode = "304", …, content = @Content())` on `one`, with a dated comment.
- `CustomerPatches.java`: the `412` on `merge` and on `jsonPatch` as `application/problem+json`, `ProblemDetail`, one example (the answer
  read off the wire on the development step before it was written), with a dated comment each.
- `tiffinbox.json`: regenerated; three operations move.
- New: `RouteCoverageTest` (web, two methods) and `KeyedWriteTest` (client, one method).
- `c9-tiffinbox/README.md`: the unit 25 card; a dated *Course 9, unit 25* note under unit 24's; a dated note after unit 20's "documents
  none of the new answers"; a dated sentence after unit 21's "`ApiApi.add1` still has no key parameter". The older cards' sentences
  measured their own trees and are left; the dated note at the top says so (`stale`).

## Which tree, which profile

`before` is U24's frozen tree; the middle tree is `before` with the property alone; `after/` is the changed anchor, frozen. Spring Boot
`4.1.3`, Spring Framework `7.0.11`, Tomcat `11.0.29`, `springdoc` `3.2.1`, the `OpenAPI` generator `7.27.0`, OpenTelemetry `1.62.0` on
`before` and `1.68.0` on the middle tree and `after`, as the jars and the parent pom hold them. Run A: H2 in memory. Run B: the four
stores named above with their digests, read off the daemon. The ITs' Testcontainers run in `mvn verify` (run 1), never beside a dev
store.

## Unit 25's section

The hook, as the brief has it (never edited; the coverage table prints what the capstone's caller called - D2):

```
The generated client calls every route but one. That one answers four hundred: the contract never names its header.
```

No gloss (the brief: "capstone" is every earlier course's word). The exercise's line is in `exercise/README.md`, byte for byte. The title
for search is above. Callbacks, by title only: *Idempotency, Safety and Retries* (the key filter), *OpenAPI: The Contract*,
*springdoc-openapi and Swagger UI* and *Documenting Errors, Examples and Security* (the document), *Code Generation From the Contract*
(the client), *Versioning Strategies* and Course 6's *API Versioning in Framework 7*, *Pagination, Filtering and Sorting as an API
Concern*, *ETags and Conditional GET*, *Rate Limiting*, *Observability for APIs*,
*Retiring an Endpoint Without Breaking Anyone*. A program that is not TiffinBox calls its routes (Course 8's close, C9-10e): the
generated client's requests, printed on both runs.

## The captures — what each one shows

`advisory` the start day's read · `before` the counters on `before` · `repin` the middle tree · `statuses` the census on both specs ·
`key` the shipped `add1`'s `400` · `compat` the guard · `capstone` run A · `client` the generated client and the coverage table · `keyed`
the regenerated `add1` and the retry · `limited` the burst and its derivation · `document` the chain · `routes` the break and the
control · `dev` run B · `tests` the suite, `verify` · `spec` the document against the file and the wire · `census`, `api`, `seven`,
`surface`, `moved`, `keys` · `change` the derived paths and diffs · `stale` the sentences and their dispositions · `frozen` the older
receipts' lines, printed · `exercise` · `title`. Each is hashed in `receipts.md5`; lines that start `  ~` (the run's date, `verify`'s
lines, the dev stores' footprint readings, the refused variants beyond three) are left out of the hash.

## Measured, not shipped

The middle tree (`harness/mirror/repin.diff`, `21147`), step (a) and the need-measure (scratch copies of the document chain), the bare
copy (R.583's plant), the route break (`harness/mirror/break.diff`), the compat guard's development copy (`harness/mirror/compat0.diff`)
and the exercise's copies (`21148`). A status or a header seen on any of them is never said of the shipped tree.

## Refused, named

- The hook's line about the routes (D2): kept as the brief has it; the capstone's caller called `5` of the
  spec's `21` operations, and `POST /shutdown` is never called.
- "Never a bare `@ApiResponse`" (D3): the `201` is the bare form the brief bound (C5 (a)); its `*/*` is named as a gap, not fixed.
- The probe's capstone numbers (D4): the burst's own count, the caller's request count and the store's rows are this receipt's,
  computed from its own logs; the probe's order is not this harness's.
- The standards text of D5 (`rfc9651.txt`) was filed with the read on the start day; the parameter's description and the filter's
  comment name it. This README quotes no requirement from a standards text.
- The status census by a grep alone, or by one run alone (D10): every pair carries its provenance; the source rows are names, not
  answers a client was shown to receive.
- A sentence that calls all of the API's answers documented: refused; the census names what is not.
- A claim about retrying a server whose replay is not witnessed: refused; the replay is witnessed here, on TiffinBox.
- F-31 (carried, flag 31's class): this unit moves the parent pom, so the stat summaries of U13's and U15's frozen lines move while their
  printed line counts hold - BLUE's B5 numbers (`3` / `36` lines; `26` to `28` insertions, `5,868` to `5,870`), quoted, not re-measured
  here: a receipt of this unit would name the live anchor to do so (R.582). The orchestrator's fix, before any receipts re-run, must
  account for the summaries moving. U24's receipt's equality against `_builders/s924.py` (D9) is the same class; not re-run, not edited.
- The frozen folders' sentences that this change makes false are named, never edited: `../c9-unit10/README.md` and
  `../c9-unit21/README.md` say the generated `add1` has no key parameter, on their own trees; `Payments.java` in the client's tests
  says the same (an existing test file, not edited: no existing test moves).

## The repository, and the network

One commit for `c9-unit25/` and the anchor's changed paths. The network was used twice: the advisory read at the start (this evidence's
first act, filed under `_research/docs-2026-11-29/advisories-u25/`: Spring's index, Tomcat's page, OSV's `querybatch` over the two
lists and the advisory's record, Central's metadata for `spring-boot`, `tomcat-embed-core` and `opentelemetry-api`, and `RFC 9651`)
and the final `git push`. Every build ran offline (`mvn -o`, Maven's default settings, a copy of the seed `m2-seed-c9-s4`, which
already held OpenTelemetry `1.68.0`), with no `Downloading from` line; no image was pulled.

## The folders, the harness and the ports

`harness/`: `chk25.py` (the checks and the receipt's instruments), `s925.py` (the prose gate: U24's evidence `s924.py` with
`XU25C9`), `tree25.py`, `dur9.py`, `ops9s3.py`, `norm.py` and `scrape.py` (U24's, byte for byte), `answers.tsv` (the census's table),
`Gen25.java` (the generated client's caller, run by the JDK's source launcher, never in a jar), and `mirror/` (`repin.diff`,
`break.diff`, `compat0.diff`). `exercise/`: `README.md`, `SOLUTION.md`, `break.sh`, `apply.sh`, `check.sh`. Ports: `21140` `after`
(run A, dev's JVM A, the scratch copies' regeneration), `21141`-`21144` the four stores, `21145` dev's JVM B, `21146` `before`, `21147`
the middle tree, `21148` the exercise; `21149` never bound; `21280`-`21284` the ITs in `verify`.

## Masks, filters and hygiene

One log mask, self-tested: times, ports, folders, uuids and minted keys (a key shows only as `<key>`), HTTP dates, the `Retry-After`
value and the refill period on the start line. The scrape reader prints `_count` rows only; no `_sum`, `_max` or bucket value is
printed, hashed or said. The access log's key column is the header's value, read only to count and masked. Every JVM is stopped by its
own token or its recorded pid; every container by its name with `rm -fv`. At the end no JVM, no listener on the band, the images and
volumes as at the start.

## Interrupted

Four SIGINT points, each by a driver that starts `bash receipts.sh` under `perl` with SIGINT at its default, holds until its
condition and signals the receipt's own pid (never a name); each ended with exit `130`, no java of this unit left, `21140`-`21149` and
`21280`-`21284` free, no `c9u25-*` container, the volumes as at the start, no `.r-lock`, no `.r-*.new`, no `exercise/.work`, only
`open-webui` running (`2026-11-29`, before the runs of record):

- mid-build: the scratch jar of step (a) being built.
- mid-compat: `before`'s compat JVM (`21146`) listening.
- mid-dev: the four `c9u25-*` stores up and dev's JVM A (`21140`) listening - the point this unit adds.
- mid-exercise: the exercise's JVM (`21148`) listening.

Mid-`verify` was not run (the receipt runs `verify` in run 1 only; the time went to the runs of record): not captured, not said.

## Planted faults — each caught

The plants run at the end of every run on copies of that run's captures (`harness/chk25.py plants`), each ending with its own FAIL line,
exit `1`, no traceback: the read dated before the start, a run date outside the two allowed dates, a query list missing one coordinate,
a new advisory against the middle tree, the property at `1.67.0`, `BOOT-INF/lib` typed `166`, the web count typed `92`, a fourth moved
jar (the HOLD line fires), the seven one byte off on the middle tree (HOLD), the census's count moved, an empty table accepted, the
shipped `add1` answering `201`, a moved reach line (HOLD), the reach's count moved (HOLD), the surface one byte off, the `304`'s body
present, a run label missing, `httpclient5 true`, the inserter grep's control not counted, the inside-mint control with one key, the
retry's log without the logging flag, `970` typed for the capacity, a burst across two refill periods, a bare `304` not refused, a
fourth moved operation, the `412`'s example altered, a break leaving the control alone, a dev line with no witness, a container left, a
typed web count, a skipped test, an existing test method edited, the old spec restored, a jar added, a probe word on a shipped line, the
unit 20 card's sentence left, the pom's change one line longer, the solution failing, the broken copy passing, a title over `60`, a
per-JVM request count above the cap, a refusal line at the default capacity, four unparseable listings, the hook one word changed, the
exercise's word count, a gloss line added, a typed `USTART`, a typed `28`. Static plants: a read of the live anchor and the same path
from two pieces (exit `1`), a GNU-only `sed` line and a container start without `--pull never`, each counted by the receipt's own grep.

## What differed from the brief

Picked by the orchestrator: C1-C15 as RECOMMENDED (a), every D1-D22 bound as written.

- **D1, the client's count:** `6` = 5 + j, j = `1` (`KeyedWriteTest`). The web count is the brief's `95`.
- **D4, the burst's numbers:** this receipt's own order: `41` earlier `/api/v1/` requests on run A's JVM, the burst's own count
  `960` (the probe's `31` and its burst's count are its own order's); `1000` before the refusal holds on both runs; on dev's JVM the
  earlier requests are `23` and the burst's own count `978`. On run A the caller's client leg sent `7` requests and its keyed leg `15`
  (the probe's `23` is its one program's).
- **D6:** both lists `260` lines, queried `260` each; the expectation was `260`.
- **The census (D10):** `28` and `25` as the brief has them, computed here; provenance: on `after`, `5` table rows provoked, `4` named
  in source (the two `413` lines are one pair), `17` by a filter's scope.
- **The spec's bytes:** `37,341` B `4fd953f4…` (BLUE's `37,167` B and `eb7c7a1b…` carry BLUE's annotation text; this unit's
  description and example are its own).
- **The coverage (D2):** `5` of `21` operations called by the capstone's caller.
- **The two-JVM leg and the rows:** the sequence and the rows are this receipt's.
- **D8:** the old surface's expectation is U24's after value, read off U24's values block; "both readers" ran as one (C11 (a)); the
  timed reader is the probe's one run, not run here.
- **D9:** this receipt holds no equality against any `_builders/` file but `dur9.py` and `dur9_allow.py` (`ALLOW = {}`, read by `ast`).
- **D14 (time):** FINISH mode was not needed; every capture ran 3/3 but `verify` (run 1, C2 (a)); SIGINT's mid-`verify` point was dropped ("Interrupted").
- **D16, D21:** every line number this README cites was read on `2026-11-29`.
- **Development:** the receipt's first development runs found and fixed its own defects (a pattern that read `|` as alternation and
  dropped the caller's lines; a field set on the retry bean's proxy that never reached its target; Tomcat's `-` for an empty query in
  the access log); the runs of record ran on the fixed files.
- **Runs re-run:** a first run 1 stopped at the `repin` check: the line that printed the ITs' count picked the wrong summary line of
  the build log (a class's line, not the ITs'), so the check refused it although `verify` was green; the count is now read from the
  ITs' own XML reports. A second run 1 stopped at `statuses`: its capture differed from the pin in one request's printed header, the
  shallow tag sent back as `If-None-Match`, which moves with every start (the orders page's body carries a per-start cursor); the
  sender now prints such a tag as `<shallow tag>`, as it already printed the answer's. `chk25.py`'s pin and the `statuses` hash moved
  with it (both shown above in `receipts.md5`); all three runs of record then ran on the fixed files.

## For RED

- The hook's line about the routes (D2): the capstone's caller called `5` of the `21` operations.
- The `201`'s `*/*` against the wire's `application/json` and `Location` (D3, C5 (a)): one of `11` untyped 2xx operations.
- The description of the `@Parameter` names `RFC 9651` (D5, C4 (a)): the read filed it on the start day.
- D4: the burst runs last on its JVM, after every other leg.
- The census's provenance (D10): `4` pairs of the `25` are source names only, never provoked.
- F-31's moved summaries (D13) and U24's `_builders/s924.py` equality (D9), both the orchestrator's.
- `Payments.java`'s "no key parameter" sentence in the client's tests is left (no existing test file edited).

## The ledger rows this unit pays

C9-6 (the capstone's versioned API with a generated client; the inserters of *API Versioning in Framework 7* by one measured line), C9-10e (a program that is not
TiffinBox calls its routes), C9-11 (every anchor change: the seven, the old surface, the spec's old operations, the tests per runner,
the census - all above). No new row; no ledger edit; no new rule number.

## The values the video may say

Each value below was printed 3/3 across the runs of record; "the default run" is H2, "dev" names its stores. The dates are not values
the video says.

<!-- values: begin -->
```
advisory: read=2026-11-29 queries=260/260 osv_hits_before=1 osv_hits_middle=0 rfcs=rfc9651,rfc9110,rfc9457
before: web=93 client=5 it_classes=5 lib=167 spec=35935 census=17/11/1/5
repin: lib=167=167 moved=3 web=93 client=5 seven=equal surface=equal
statuses: before=28 after=25 documented=3 named=25
key: add1_shipped=400 missing interceptor_quoted=201 replay=201 reused=422
compat: moved=0 seven=equal surface=equal api=identical reach=equal hold=no
capstone: versioned=200/404x3/200 documented=19/21 paged=2+2 etag=304/412/200 retired=410 observed=equal
client: coverage called=5 of 21 inserters=0 api_paths_v1=11 of 19 gen_requests=7
keyed: quoted=201 replay=201 reused=422 unquoted=400 null=IAE/0 one_key_x3=1 inside_mint=3
limited: capacity=1000 before_refusal=1000 earlier=41 burst_own=960
document: drift_red=1 spec=37341 ops_moved=3 add1_header=yes bare_plant=refused
routes: web=93->95 break_red=BillingRunsTest+RouteCoverageTest control=BillingRunsTest before_tests_red_routes=0
dev: stores=4 docs=24/26 renamed=2 one_key_rows=1 control_rows=3 two_jvm=A200A200A200B200B200B429A429
tests: web=93->95 client=5->6 its=14 refusals=0
spec: bytes=35935->37341 ops=21 moved=3(add_1,one,merge) gap_201=named untyped_2xx=11
census: census=17/11/1/5
api: api=11 identical
seven: seven=466c20ed
surface: surface=9ae1ea6d three_trees=equal
moved: web_moved=6 client_moved=1 lib=167=167 renamed=3
keys: keyed=43
change: paths=8 added=2 poms=1
stale: hits=8 undisposed=0
frozen: re_run=0 poms=1(+2) spec_moved=yes
exercise: broken=400(FAIL 1) solved=201 shells=bash,zsh variants=3
title: title_len=57
plants: plants=51
build: seed_files=11323 seed_bytes=889446136 central_only=0
```
<!-- values: end -->
