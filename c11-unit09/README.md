# Course 11, unit 09 — Containers for Redis, Mongo and Elasticsearch

A **harness unit**: no anchor change. `before` = `after` = `../c11-unit08/after`, pinned by this unit's own generated record `tree.pin` (`harness/pin.sh`, unit 24's form) — never by the live anchor `../c11-tiffinbox`, which later units change. Built under FACTORY-NEXT's **DECISION U09** (2026-12-16, the orchestrator's, reversible until the lesson is uploaded): the lesson is retitled and uses only the images and jars already on this Mac — no Kafka, no LocalStack, no Redis module; nothing fetched or pulled.

Run it: `bash c11-unit09/receipts.sh` (offline Maven against the Course 11 seed, Docker on OrbStack, the images present by digest). Every number below is read off a capture by `harness/readme09.py`; `receipts.md5` holds each capture's md5.

## The tree

- pin c11-unit08/after: re-derived equal: yes
- pin plant 1 (a file added to the live anchor): pins not equal 0 → stays green
- pin plant 2 (one byte appended to a file of the frozen tree c11-unit08/after): pins not equal 1 → RED
- harness files under ../c11-tiffinbox and ../c11-unit08/after (ev09h/, ev09x/, Ev09*, CacheNameExerciseIT): 0
- the local tag c11u09-cache:ev09: image id 7958cfbb9d15 · the digest's image id 7958cfbb9d15 · the same image: yes · its repository names redis: 0

## M1 — the census: each service's container class, where it comes from, and what it hands Spring

One run of the four shipped ITs of the three services, with a census listener (`harness/ev09h/Ev09Census.java`) added to a scratch copy only. Read off the running objects after each class. EVENTS create 4 · start 4 · destroy 4 · by image (create): elasticsearch 1; mongo 1; redis 2; .

| IT | container class | jar | image | waits for | ConnectionDetails beans | result |
|---|---|---|---|---|---|---|
| RedisDatastoreIT | `org.testcontainers.containers.GenericContainer` | core | `redis@sha256:…` | `HostPortWaitStrategy` (ports=null: the container's own ports) | 1: `redisContainerConnectionDetailsForTest` (RedisContainerConnectionDetails, DataRedisConnectionDetails) | 3 tests, green |
| SessionsEverywhereIT | `org.testcontainers.containers.GenericContainer` | core | `redis@sha256:…` | `HostPortWaitStrategy` (ports=null: the container's own ports) | 3: `flywayConnectionDetails` (PropertiesFlywayConnectionDetails, FlywayConnectionDetails), `jdbcConnectionDetails` (PropertiesJdbcConnectionDetails, JdbcConnectionDetails), `redisContainerConnectionDetailsForTest` (RedisContainerConnectionDetails, DataRedisConnectionDetails) | 1 test, green |
| MongoDatastoreIT | `org.testcontainers.mongodb.MongoDBContainer` | module | `mongo@sha256:…` | `HostPortWaitStrategy` (ports=null: the container's own ports) | 1: `mongoContainerConnectionDetailsForTest` (MongoContainerConnectionDetails, MongoConnectionDetails) | 4 tests, green |
| ElasticsearchIT | `org.testcontainers.elasticsearch.ElasticsearchContainer` | module | `docker.elastic.co/elasticsearch/elasticsearch@sha256:…` | `LogMessageWaitStrategy`: a log line matching `.*("message":\s?"started[\s?\|"].*\|] started\n$)`, 1 time(s) | 1: `elasticsearchContainerConnectionDetailsForTest` (ElasticsearchContainerConnectionDetails, ElasticsearchConnectionDetails) | 2 tests, green |

So on this tree MongoDB and Elasticsearch run on their Testcontainers module classes, and Redis runs on the core `GenericContainer` in both of its ITs (the Redis module is not on this Mac and was not fetched).

## Readiness — what each container waits for, and a plant

Read off each container's own `waitStrategy` field (by reflection, in the census above): the table's column. The plant pair, ×3 in the N1 runs below (each changes ONE thing):

- `R1NoExposedIT` — the shipped Redis form with `withExposedPorts(6379)` removed (the 127.0.0.1 binding kept): 1 test, green
- `R2NoPortIT` — R1 with the binding removed too: no port declared at all: 1 test, red (0 failures, 1 errors); cause `java.lang.IllegalArgumentException: Requested port (6379) is not mapped`

R1 is a run with NO wait (BLUE-09, ruling 56; read, not measured here): by Testcontainers' own code (`HostPortWaitStrategy` in testcontainers-2.0.5.jar, read with javap), an empty set of ports to check logs "Liveness check ports of {} is empty. Not waiting." and returns; R1's container has no exposed port and its binding lets Docker pick the host port, so it has nothing to check (this receipt does not print that log level). R1 was green because Redis answered in time, three runs of three; that is no readiness guarantee: keep the exposed port.

A wait strategy removed from a service that is slow to become ready (a WRONG answer, not a missing one) is **NOT MEASURED**: R1 had no wait and Redis still answered in time, R2 failed before any test on the unmapped port; no wrong answer was reproduced.

## N1 — the name, and the plant that fails

Seven harness classes (`harness/ev09h/`, package `ev09h`), one Maven run each time: NAMES runs 3 · the masked bodies identical in all 3: yes. The tag `c11u09-cache:ev09` is the same Redis image under a local name (see The tree).

| class | the ONE thing changed | result | what answered / the cause |
|---|---|---|---|
| N1ShippedIT | — (the ITs' form: `name = "redis"`, the image by digest as a substitute for `redis`) | 1 test, green | `redis@sha256:…` · redisContainerConnectionDetailsForTest=RedisContainerConnectionDetails · Redis 8.10.3 answered |
| N1NoNameIT | from N1Shipped: `name` removed | 1 test, green | `redis@sha256:…` · redisContainerConnectionDetailsForTest=RedisContainerConnectionDetails · Redis 8.10.3 answered |
| N1NoSubstituteIT | from N1NoName: `asCompatibleSubstituteFor("redis")` removed | 1 test, green | `redis@sha256:…` · redisContainerConnectionDetailsForTest=RedisContainerConnectionDetails · Redis 8.10.3 answered |
| N1TagNoNameIT | from N1NoName: the image name → the local tag (the substitute kept) | 1 test, red (0 failures, 1 errors) | `org.springframework.boot.autoconfigure.service.connection.ConnectionDetailsNotFoundException: No ConnectionDetails found for source '@ServiceConnection source for N1TagNoNameIT.redis'` |
| N1TagNamedIT | from N1TagNoName: `name = "redis"` put back (the near miss) | 1 test, green | `c11u09-cache:ev09` · redisContainerConnectionDetailsForTest=RedisContainerConnectionDetails · Redis 8.10.3 answered |

Read together: Spring found Redis from the **image's own name** (`redis@sha256:…` says redis; `c11u09-cache:ev09` does not), not from `asCompatibleSubstituteFor` — N1NoSubstitute stays green and N1TagNoName, with the substitute kept, is red. `name = "redis"` is redundant on TiffinBox's ITs only because their image is called redis.

## Exercise

- EXERCISE — exercise/check.sh: "This Redis container's image name does not say redis. Make Spring find its connection." (14 words by wc -w)
- the solution, in one sentence: "Add name = "redis" to @ServiceConnection; without it, Spring matches the connection by the image's name." (16 words)
- answer files (md5 first 8): shipped e7afe931… · lines differing from the shipped file: solution 2 alt-case 2 near-miss-image 2 near-miss-removed 1 
- exercise run: maven exit 1 · Downloading from 0 · image pulls 0 · EVENTS create 5 · start 5 · destroy 5 · by image (create): c11u09-cache:ev09 4; redis 1; 
- `broken: file e7afe931… · result red · image none · connectionDetails none · answered none -> NOT SOLVED: red: org.springframework.boot.autoconfigure.service.connection.ConnectionDetailsNotFoundException: No ConnectionDetails found for source '@Servic`
- `solution: file 5d4eda94… · result green · image c11u09-cache:ev09 · connectionDetails redisContainerConnectionDetailsForTest=RedisContainerConnectionDetails · answered Redis 8.10.3 · value Ravi -> SOLVED`
- `alt-case: file 5b4cf1e6… · result green · image c11u09-cache:ev09 · connectionDetails redisContainerConnectionDetailsForTest=RedisContainerConnectionDetails · answered Redis 8.10.3 · value Ravi -> SOLVED`
- `near-miss-image: file 61b21d5d… · result green · image redis@sha256:… · connectionDetails redisContainerConnectionDetailsForTest=RedisContainerConnectionDetails · answered Redis 8.10.3 · value Ravi -> NOT SOLVED: the image name now says redis (redis@sha256:…): the question's image is gone`
- `near-miss-removed: file ebffd09f… · result red · image none · connectionDetails none · answered none -> NOT SOLVED: red: io.lettuce.core.RedisConnectionException: Unable to connect to localhost/<unresolved>:6379`

The check reads the result, the image name, the connection bean and Redis's own answer — never the exit alone.

## Stale readers (listed, nothing edited)

- STALE (1) lines in the Course 11 briefs that tie the redundant name to asCompatibleSubstituteFor (file:line; N1NoSubstitute in .r-names.out is the measurement):
- _briefs/UNIT-BRIEFS-S2-TESTCONTAINERS.md: 236
- _briefs/S2-PROBE-NOTES-2026-12-11.md: 224
- STALE (2) shipped Course 11 unit READMEs that call Redis a module (case-insensitive 'redis module' / 'redis is a module' / 'redis container module'): end
- STALE (3) the anchor's ITs carrying @ServiceConnection(name = "redis") in c11-unit08/after: RedisDatastoreIT.java SessionsEverywhereIT.java (count 2)
- STALE (4) Course 8 call-backs by TITLE (java8_series.py TITLES): U14 "Redis Data Structures From Java"; U15 "Spring Data Redis Repositories"; U18 "MongoDB: Documents, Not Rows"; U20 "Mongo Transactions, Indexes and Schema Design"; U21 "Full-Text Search: The Analyzer Explained";
- STALE (5) this unit's Java files naming Kafka or LocalStack (harness/ev09h, exercise/): 0

## Notes for the script writer

MAY / MAY NOT (`harness/say09.tsv`; each MAY line is bound to the capture lines it rests on, each MAY NOT to the lines that refute it — chk09 re-reads them):

- **MAY** — In this lesson's census, Redis runs on Testcontainers' core GenericContainer, and MongoDB and Elasticsearch run on their own module classes. (`.r-census.out`)
- **MAY** — Each container hands Spring one connection-details bean of its own kind: Redis, MongoDB and Elasticsearch connection details. (`.r-census.out`)
- **MAY** — Take the name off @ServiceConnection on TiffinBox's Redis image and the test stays green, three runs out of three. (`.r-names.out`)
- **MAY** — Give the same image a local name that does not say redis, and the context does not load: No ConnectionDetails found. (`.r-names.out`)
- **MAY** — Put name equals redis back on that tagged image, and Redis answers again. (`.r-names.out`)
- **MAY** — Spring read the service off the image's own name: with asCompatibleSubstituteFor removed, the redis image still connected. (`.r-names.out`)
- **MAY** — Here, the Elasticsearch class waits for a log line that says started; the Redis and MongoDB containers wait for their port. (`.r-census.out`)
- **MAY** — With no port declared at all, the container started and the test failed: Requested port 6379 is not mapped. (`.r-names.out`)
- **MAY NOT** — Four databases, four modules, one annotation each. (`.r-census.out`)
- **MAY NOT** — Redis runs on a Testcontainers module in this lesson. (`.r-census.out`)
- **MAY NOT** — asCompatibleSubstituteFor is what lets Spring find Redis without the name. (`.r-names.out`)
- **MAY NOT** — You must always write name equals redis on a Redis container. (`.r-names.out`)
- **MAY NOT** — Without a wait strategy, the test talks to a half-started Redis. (`.r-names.out`)
- **MAY NOT** — The MongoDB module waits for a log line. (`.r-census.out`)
- **MAY NOT** — This lesson runs Kafka or LocalStack. (`.r-stale.out`)

- Hook candidate, bound to `.r-names.out` (N1TagNoName red, N1TagNamed green): "Same Redis, new name. Spring can't find it — until you tell it the name."
- Gloss (BLUE-09, ruling 60 / RED #347): "a Testcontainers module: a container class made for one service, which already knows its port and sometimes its ready signal." — said for MongoDB and Elasticsearch only; Mongo, as used here, keeps the default port wait (census), Elasticsearch waits for a log line.
- Call-backs by TITLE (read off `java8_series.py` in `.r-stale.out`): Course 8's Redis, MongoDB and Elasticsearch lessons.

## NOT MEASURED (named, nothing fetched or pulled)

- Kafka (`testcontainers-kafka` + its image) and LocalStack: not on this Mac; moved out of this lesson by DECISION U09.
- The Redis module (`com.redis:testcontainers-redis`): not on this Mac; what it adds over `GenericContainer` is not measured.
- A wait strategy removed from a service that is slow to become ready (a WRONG answer): not reproduced here.
- Ryuk ON (its image is absent), container reuse, any timing.

## Deviations

- `~/.testcontainers.properties` was PRESENT at this lane's start (written by Testcontainers at 03:09 CET by another run, one `docker.client.strategy` line). Not this unit's file and not removed: every Maven and test JVM here runs with `user.home` = the receipt's scratch home; the guard refuses a reuse key in it or a change to it during a run.

