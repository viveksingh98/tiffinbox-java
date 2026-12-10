# c11-unit02/harness — LABELLED harness (never part of the anchor)

- `guard02.sh` (S11.12) · `build02.sh` (offline Maven against the run's seed clone, JDK 25, en-US, Ryuk off, Docker only when asked).
- `core02.sh` — BLOCK items 1-5: the three packages, per-class counts (`perclass02.py`), the witness's lines, the jar md5s; `rows02.sh` →
  `row02.sh` per row (a fresh copy of the twin tree; the twin files written by `twins.py`, expectations printed BEFORE each run, summary by
  `sum02.py`); the census over the whole web suite (`census/Census.java`, package `census`) with the S11.19 / S11.20 checks and the listener
  match (`listen02.py`, made on raw ports before masking).
- `harness02/` — the twins' configuration classes, OUTSIDE `com.tiffinbox` (S11.21). `plants/` — the contaminating `@Configuration`
  (INSIDE `com.tiffinbox`, on purpose) and the natural-mock FeedTest (same line numbers as after/'s FeedTest).
- `verify02.sh` — step B's `clean verify` WITH the ITs (load gate, Ports poller, cleanup by session id); `EsPattern.java` — the ES
  assertion run alone on four port lists; `seven02.sh` — the determinism check (22110 / 22111); `stale02.sh` — the stale-reader hunt.
- `scan.sh` + `scanplant.sh` — the secrets scan (named allow-lines) and its plants; `chk02.py` — every check, each red on its own plant;
  `readme02.py` + `README.tmpl` — the unit README, every value read off a capture.
