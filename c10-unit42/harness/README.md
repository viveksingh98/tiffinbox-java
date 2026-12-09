HARNESS — a copy TiffinBox does not ship: one chain line that asks only for a signed-in user on /actuator/env/**

This folder is NOT TiffinBox. `c10-tiffinbox` is unchanged by unit 42 (tree `46ea239e`). What lives here:

- `ProbeS7Env.java` — the S7 probe's file (2026-12-09), byte-equal. Two start-property switches, each OFF by default; with neither set, no bean
  of this file exists and the chain is TiffinBox's own:
  - `probe.s7.env=authenticated` — a filter chain ordered BEFORE TiffinBox's, for `/actuator/env/**` only, that asks for any signed-in user
    (the common mistake "the actuator needs a login") instead of TiffinBox's owner-with-two-factors rule. This is "the labelled copy".
  - `probe.s7.boom=on` — one route, `GET /probe42/boom`, that throws an exception whose message names a made-up internal detail. TiffinBox has
    no such route; rows J5-J7 are "TiffinBox's jar plus ONE probe route".
- `mktp42.py` — makes the copy `tp` from `ta` (= `c10-tiffinbox`): ONE added file, asserted byte-equal; nothing else.
- `lib42.sh` — the S7 probe's `lib6.sh` with the band moved to 21810-21819: each start under `env -i`, its own config tree (passwords, the
  shutdown token, the remember-me key, Asha's TOTP secret written per start into 600 files, never printed).
- `u42.sh` — rows J1-J7 and P, one JVM at a time (ports 21810-21817). `/actuator/env` answers are read as status, the property's source (scratch
  path masked as `<P>`) and the value's CLASS only — `"******"` or `<masked: equals this run's shutdown-token file: yes|no, N chars>` (S7.c).
- `t42.sh` — the login-form timing beat with its load gate inside (rule S7.d); a failed gate prints the loads and no ratio.
- `ex42.sh` — the exercise's one run (called by `../exercise/check.sh`).
- `scan42.sh` — generated values, token digests, the scratch path, shapes, and any `/actuator/env` document; two plants that must hit.
- `derive42.sh` — every number counted off a u42 capture (statuses, keys, trace lines, property sources, chain sizes); a plant that must move.
- `cmp3.sh` — the S7 probe's r1 = r2 = r3 compare (with its plant). `build.sh`, `guard.sh` — offline Maven; the §P guard.
- `chk42.py` — the unit's checks over `../.r-*.out` and the README, each red on its own plant.

The shutdown token's length (32 characters) is the length THIS harness's generator writes (`lib42.sh`: `openssl rand -hex 16`, 16 bytes as hex).
