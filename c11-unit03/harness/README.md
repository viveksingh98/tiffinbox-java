# c11-unit03/harness — LABELLED harness (never part of the anchor)

- `guard03.sh` (S11.12; unit 03's band 22120-22129) · `build03.sh` (offline Maven against the run's seed clone, JDK 25, en-US, Ryuk off,
  Docker only when the b2 part sets it).
- `census/Census.java` — ONE census definition for every row (beans, TiffinBox's, the imports the key lists, the condition report, the
  cells), compiling in tiffinbox-web's and tiffinbox-client's test class paths alike (types looked up by name; "n/a" when not on the path).
- `core03.sh` — BLOCK 1 "the bare slice annotation on this class path": two LABELLED runs on fresh copies of `../c11-unit02/after` +
  the census: WEB (the MOCK reference probe, FeedTest, one bare `probe03/` class per slice, the tree's own TiffinBoxWebTest labelled) and
  CLIENT (`client03/` (its one class, ProbeRestClientTest), `@RestClientTest` on the generated ApiApi). No container. `sum03.py` masks each run for the
  capture and does BLOCK item 3, the `.imports` reads (`unzip -p` on the jars the fork loaded each file from). Then the S11.21 bean check
  (`_builders/s1checks11.py`, `U02_CENSUS`) and the source lines the unit cites.
- `b2_03.sh` — BLOCK 2 "the tree's own slice tests": RedisDatastoreIT, MongoDatastoreIT, ElasticsearchIT by name, CONTAINERS ON
  (loopback, Docker-picked ports; each container's Ports shape asserted before masking; cleanup by the run's own Testcontainers session ids).
- `probe03/`, `client03/` — test classes in package `probe03`, OUTSIDE `com.tiffinbox` (S11.21); copied into a scratch tree only.
- `stale03.sh` — the stale-reader hunt (S11.21's bean table, the S1 brief's pre-boundary Unit 03 figures vs this capture, the units called
  back by title, the factory's tools).
- `scan.sh` + `scanplant.sh` — the secrets scan (named allow-lines) and its plants; `secrets03.py` — Course 11's gates v3 / v4 and a plant;
  `chk03.py` — every check, each red on its own plant; `readme03.py` + `README.tmpl` — the unit README, every value read off a capture.
