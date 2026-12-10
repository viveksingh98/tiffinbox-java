HARNESS — receipt scripts and LABELLED copies; nothing here is TiffinBox.

- `r43.sh` (the receipt's body, run by `../receipts.sh`), `lib43.sh` (the start / request helpers), `realm43.py` (the realm document: client
  `tiffinbox-web`, users `asha` and `zoe` — zoe is an account the receipt creates; TiffinBox has no row for her; passwords are generated at run
  time into 600 files, never committed), `client43.sh` + `ProbeS7BClientTest.java` (LABELLED: the S7B probe's client test, copied into a scratch
  copy `tp43` only — never into `after/` or `c10-tiffinbox`), `build.sh` (offline Maven over the seed), `guard43.sh`.
- `plants/` — each LABELLED copy is `after/` with ONE file replaced: `ln43` (the account link's `@Component` removed), `ph43` (the
  `.headers(…)` customizer removed), `pms` (`@EnableMethodSecurity` removed), `p41` (H2's MockMvc built without `springSecurity()`), `tp1` (the
  one token removed from the owner-only GET line).
- `ex43x.sh` — the exercise's run (for `../exercise/check.sh`). `count43.sh`, `rep43.sh` — counts from source / from reports.
  `verify43.sh` — `mvn -o clean verify` with the ITs on a copy (lane use). `stale43.sh` — the stale-reader hunt (lane use).
- `scan.sh` + `scanplant.sh` — the secrets gate with its NAMED allow-lines and its plants. `chk43.py` — the unit's checks, each with a plant.
  `readme43.py` + `README.tmpl` — the unit README, its capture:line cites generated from the captures.
