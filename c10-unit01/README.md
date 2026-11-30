# c10-unit01 — *The Threat Model First*

Course 10 (*Spring Security — complete*), Section 1's unit `01`. **No anchor change** (S10.8): `before` and `after` are both links whose
text is `../c10-unit02/before` — the set-up tree, `c10-tiffinbox` at the set-up commit `5b6ea72`. `c10-tiffinbox` is not touched: the
`build` capture prints its git tree `0982141c18e363e7447089fdfbdea72cbd7acc49` = `HEAD:c10-unit02/after` with 0 status lines. Built
after unit 02 (EVIDENCE BATCHES 02 → 01), on unit 02's `before`.

The hook, as the brief gives it (its halves are the `census-h2` / `census-pg` and `replay` captures):

> Two terminals. Neither says who it is. The second one replays the first one's pause and gets its answer back.

Every number in this README is printed by `./receipts.sh` into the capture named beside it (`.r-<name>.out`, git-ignored, rebuilt by every
run; its md5 in `receipts.md5`). Nothing here is typed from the brief: where the brief's number and the run's agree, the README says the run's.

## Runs of record

Three runs, each ending `== every capture = published (14 lines)` (the set-up tree's hash + 13 captures), each log through
`~/.venvs/slides2video/bin/python ~/Desktop/PromptVidya-Automation/check_unit10.py --runlog LOG` → `RESULT (run logs): PASS`. The unit gate
(`check_unit10.py 01`) has no script to check yet (the script stage writes it); the secrets gate ran over every capture through
`harness/gate01.py` (the same `secrets10.py`, md5-pinned `32cb6364…`). Every build offline (`Downloading lines 0`).

<!-- runs: begin -->
| run | how | result | load at start | load at end |
|---|---|---|---|---|
| run1-bash32 | `/bin/bash ./receipts.sh publish` (macOS's bash 3.2.57; fresh `.harness`), wrote `receipts.md5` | exit 0, every capture = published (14) | `3.41 4.11 3.75` | `3.54 3.83 3.68` |
| run2-bash53 | `/opt/homebrew/bin/bash receipts.sh` (bash 5.3.9) | exit 0, every capture = published (14) | `3.54 3.83 3.68` | `3.70 3.74 3.67` |
| run3-sealed | a fresh `git clone` of the repository (HEAD `9391d7d`) with `c10-unit01/` copied in, in a path with a space (`sealed clone/`), no `.m2-demo` (re-cloned from the seed by the receipt), `./receipts.sh` | exit 0, every capture = published (14) | `3.70 3.74 3.67` | `3.38 3.67 3.66` |
<!-- runs: end -->

Not runs of record, said so: four development runs found a bean-name clash in the harness's rows filter (`probeRows` was both the class's
and the method's name: the JVM refused to start), a helper name left from unit 02 (`mask02`), a checker regex that read only H2's form of
the rows line, the replay check's wording, and two chk01 plants that could not fail (the PostgreSQL census's plant hit the line before the
first request; the exercise's segments ran into the next shell's) — each plant now refused (`plants`). A first set of runs of record was
superseded whole: its run 2 differed from run 1 on `census-h2` and `census-pg` alone — the md5 of `GET /actuator`'s and `GET /actuator/mappings`'
bodies (JSON whose member order moves per start; sizes `412` B and `22412` B equal). Those two md5s are now masked by `chk01.py vol`; the
mappings' content is read parsed and sorted in `routes`. A second set was superseded too: its sealed-clone run differed on `routes` alone —
the two `PATCH /api/v1/customers/{name}` rows tie on path and controller, so their printed order followed the JSON's; the sort now takes the
handler's name and the media type too.

## The captures — what each one shows

- **`build`** — the set-up tree `131` files `f51fc53f3631ceb9f515bcc8c4b9d7c7` = `git archive 5b6ea72 c10-tiffinbox`; `c10-tiffinbox` untouched
  (above); unit 02's `after/` = `../c10-tiffinbox` (`132 8b6e739e…`, the exercise's solution). Two builds, `mvn -o clean package -DskipTests`
  (no test is claimed here — unit 02's `tests` capture holds the set-up tree's 95 / 6): BOOT-INF/lib `167` (set-up, `0` Spring Security jars)
  · `172` (unit 02's).
- **`baselines`** — the four set-up surfaces, each in a fresh JVM (R.595), = unit 02's `before` numbers: the seven `466c20ed7e0d5439cb052f32ce09de1b`,
  the old surface `9ae1ea6dc871572f273d2e1cdcf5f877` (13 requests), the pages `839` B `87df349a…` / `1022` B `1073b51d…`, Course 9's API
  surface `92ee56fc4f9350e011b8731a9c61f067` (10 requests) on `21400` and on `21402`, EQUAL.
- **`routes`** — `/actuator/mappings`: `46` dispatcher-servlet mapping rows (`36` with a handler method + `10` resource rows; `TiffinBoxServer 7`,
  `DashboardPage 3`, `OperationHandler 4` …), the same `46` on the PostgreSQL run. **The write handlers, derived:** every row whose method is
  not `GET` → `8` (`POST /customers` ×2 — JSON and the form —, the import, `PATCH` merge and json-patch, the keyed pause, the billing run,
  `POST /shutdown`), each joined by name to its census request: **`7` answered an anonymous caller** (`201`, `302`, `200`, `200`, `200`,
  `201`, `202`, the handler ran each time) and **the eighth, `POST /shutdown`, `403` without the token** — on H2 and on PostgreSQL. Rows over
  the census: `customer 4 → 7`, `pause 2 → 3`, `idempotency_key 0 → 1`; on PostgreSQL psql and the harness route agree after every request.
- **`census-h2`**, **`census-pg`** — unit 02's 42-request census (the probe's `reqs.sh`) on the set-up tree, anonymously, the rows after each
  request: `26 × 200`, `3 × 201`, `1 × 202`, `2 × 302`, `1 × 304`, `1 × 400`, `1 × 403`, `4 × 404`, `1 × 410` (Course 9 U24's retired
  `GET /customers/{name}`), `1 × 413`, `1 × 500` (a direct `GET /error`); `0 × 401`. The second client's same key → `201` with the stored
  `{"id":3,"customer":"Meera","days":2}`, pause rows unchanged (`3 → 3`).
- **`replay`** — **the failure receipt**, on both stores: client A (`client-A`) stores a keyed pause → `201`
  `{"id":4,"customer":"Priya","days":3}` (the handler ran `1`); client B (`client-B`: no cookie, no `Authorization`, no token) sends the same
  request and key → `201`, the same body, the handler ran `0`, rows unchanged (`pause 4`, `idempotency_key 2` before and after B). "With no
  identity at all" — unit 35's is a principal reading another's.
- **`import`** — the limits off the harness's `MultipartConfigElement` bean (never Actuator, never `show-values`: `0` occurrences in
  `application*.yaml` and the JVMs' arguments): `maxFileSize=1048576` · `maxRequestSize=10485760`; two lines → `200`
  `{"file":"two.csv","added":1,"refused":{}}`, `customer 7 → 8`; `1260039` B → `413` `{"detail":"Maximum upload size exceeded",…}`, `+0`.
- **`feed`** — subscriber A (anonymous) first → `200 text/event-stream`; 1.5 s later client B (anonymous) adds Wasim → `201`; A's stream
  holds `event:customer-added` with Wasim (`1`).
- **`metrics`** — `GET /actuator/prometheus` anonymously → `200 text/plain` (the shipped exposure list `health,prometheus`; the census JVM adds
  `mappings` for the routes census, said in the capture): `38` `http_server_requests` series naming `32` route templates
  (`/api/v1/customers/{name}`, `/customers/import`, `/shutdown` …).
- **`stores`** — `compose.yaml`: services `4`, published ports `4`, on `127.0.0.1`: `4` (`18881` PostgreSQL, `18882` Redis, `18883` MongoDB,
  `18884` Elasticsearch), elsewhere `0` (R.454, C10-22); this run's own PostgreSQL `c10u01-pg` on `127.0.0.1:21401`.
- **`shutdown`** — on both: (1) no token → TiffinBox's own `403` problem "the shutdown token is missing or wrong", still running; (2) a wrong
  token (generated) → `403`, still running; (3) the token → `200 {"stopping":true}`, the JVM gone, Boot's `Commencing graceful shutdown` +
  `Graceful shutdown complete`. The token is the only key.
- **`exercise`**, **`plants`** — below.

The store: PostgreSQL `18.6` from `postgres:18-alpine` (present; `--pull never`), container `c10u01-pg`, its password generated per run;
removed with its volume at the end (volumes `315 → 315`, images `9 → 9`, `c10u01-*` left `0` — in the run logs).

## The exercise

> Your turn: an anonymous terminal subscribes to the feed while another adds a customer. Lock the feed so the subscriber gets no event.

`23` words (`exercise`). `exercise/check.sh JARDIR PORT RUNDIR [anon]`, under bash and `zsh -f`, on `127.0.0.1:21408`:
- **broken** (the set-up tree, as shipped): Wasim `201`, the subscriber `200` with the event → `FAIL: the anonymous subscriber got the event`, exit `1`;
- **the solution** (`exercise/solution/tree` → unit 02's `after`): Wasim `201` by a signed-in terminal (Boot's user + the session's CSRF token),
  the subscriber `302` → `http://127.0.0.1:<port>/login`, `0` events → `PASS`, exit `0`;
- **refused** (S10.35's plausible wrong proof — the writer locked out too): Wasim `401`, no event → `FAIL: terminal B's write did not land
  (401) - no event proves nothing`, exit `1`.

## Hygiene (S10.5, S10.6, S10.21, S10.25)

The shutdown token per JVM, a wrong token, and the PostgreSQL password — each generated (`openssl rand -hex 16`) into a 600 file under the
run's `secrets/` and handed over by file: the token as a config-tree file and a `-H @file` header; the password to the container by
`--env-file` and to TiffinBox as the config tree's `spring/datasource/password` (the JDBC URL names only the user). No value on a command
line. Every capture masked (gate v3's shapes + the run's own values) and scanned by `harness/gate01.py scan` before publishing; the gate's
five plants refused and its near miss passed (`plants`); chk01's `12` plants refused (`plants`). Secrets deleted at exit.

## The folders, the harness and the ports

`receipts.sh` (modes `all`, `publish`, `exercise`) · `harness/lib01.sh` (ported from `c10-unit02/harness/lib02.sh`: JVMs under `env -i`, the
census with a rows hook, the four surfaces) · `harness/chk01.py` (a check and a plant per capture; the routes / writes join; `vol` masks a
billing run's id, the bill link's `expires` / `sig`, `Retry-After`, the three per-start ETags, Prometheus's body, the md5 of `/actuator`'s and `/actuator/mappings`' bodies) · `harness/gate01.py` +
`secrets10.py` (gate v3, md5-pinned) · `harness/src/c10probe/ProbeBase.java` (the handler witness, the multipart bean — unit 02's copy) and
`ProbeRows.java` (the rows route: a servlet filter at `/probe/rows` counting `customer`, `pause`, `idempotency_key` through TiffinBox's own
`DataSource` — H2's second client, psql's cross-check; no mapping row added). Ports: `21400` the set-up tree (H2) · `21401` PostgreSQL ·
`21402` the second run (PostgreSQL by URL; the API surface's second start) · `21408` the exercise · `21409` never bound (the census's foreign
Origin). `.m2-demo/` (a `cp -c` clone of `m2-seed-c10-s1`) and `.harness/` are git-ignored.

## What differed from the brief

- H2's second client is the harness's rows route (a servlet filter over a `JdbcTemplate`), not a dispatcher route — so the routes census
  stays `46`; on PostgreSQL psql and the route are printed side by side.
- The census's `/actuator/mappings` needs `mappings` in the exposure list: the census JVMs run `health,mappings,prometheus` (the shipped list
  is `health,prometheus`, printed in `metrics`).
- The replay beat is shown twice: in the census (Meera's pause, the brief's `{"id":3,…}`) and as its own capture (Priya's, `{"id":4,…}`, after
  the census's rows) with the handler witness.
- No Chrome (port `21407` unused, as the brief says); no test run (unit 02 holds the tests).
- The exercise's solution is unit 02's tree by link; its refused variant is a writer mode of the check, not a third tree.

## For RED / BLUE S1-scripts — the values the video may say

`46` mapping rows · `8` write handlers, `7` answer an anonymous caller, `POST /shutdown` wants the token (`403` without) · customers `4 → 7`,
pauses `2 → 3` over the census, on H2 and PostgreSQL · the replay: `201`, the same `{"id":…}` body, the handler `0` times, rows unchanged ·
`1,260,039` B → `413` "Maximum upload size exceeded"; `1 MiB` per file, `10 MiB` per request, read off a bean · the feed: Wasim delivered
to an anonymous subscriber · Prometheus `200` to anyone, `32` route templates · compose's `4` stores on `127.0.0.1` · `0` responses were
`401` (the census: the set-up tree asks no one who they are). Never voiced: durations, `Started … in`, Flyway's timings.
