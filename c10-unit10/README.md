# c10-unit10 — *HTTP Basic, and When It Is Acceptable*

Course 10 (*Spring Security — complete*), Section 2's unit `10`. **No anchor change** (S10.8): `before` and `after` are both links whose
text is `../c10-unit09/after` — unit 09's tree, `c10-tiffinbox` at `4ee14db`. `c10-tiffinbox` is not touched: the `build` capture prints
its git tree `8194d46214e2e742001aa253d30b7c45f7cf5941` = `HEAD:c10-unit09/after` with 0 status lines, and unit 09's `after/` =
`../c10-tiffinbox` file for file (`143 bda1b123…`, the first line of `receipts.md5`).

The hook, as the brief gives it — and the only credential this unit ever shows is the course's demo value:

> One base64 decode, and the password is on the screen.

Every number in this README is printed by `./receipts.sh` into the capture named beside it (`.r-<name>.out`, git-ignored, rebuilt by every
run; its md5 in `receipts.md5`). Nothing here is typed from the brief: where the brief's number and the run's differ, the README says so.

## Runs of record

Three runs, each ending `== every capture = published (11 lines)` (unit 09's tree hash + 10 captures), each log through
`~/.venvs/slides2video/bin/python ~/Desktop/PromptVidya-Automation/check_unit10.py 10 --runlog LOG`. The build is offline
(`Downloading lines 0`), `-DskipTests`: no source changed, the tests are unit 09's receipt.

<!-- runs: begin -->
| run | how | result | load at start |
|---|---|---|---|
| run1-bash32 | `/bin/bash ./receipts.sh publish` (macOS's bash 3.2.57; fresh `.harness`), wrote `receipts.md5` | exit 0, every capture = published (11), → 16:22:17 | `3.45 3.67 3.48` |
| run2-bash53 | `/opt/homebrew/bin/bash ./receipts.sh` (bash 5.3; fresh `.harness`) | exit 0, every capture = published (11), → 16:23:19 | `3.86 3.72 3.51` |
| run3-sealed | a fresh `git clone` of the repository (HEAD `4ee14db`) with `c10-unit10/` copied in (no `.harness`, `.m2-demo`, `.r-*`), in a path with a space (`sealed clone/`), the seed by `C10_SEED`, the gate by `C10_BUILDERS`, `/bin/bash ./receipts.sh` | exit 0, every capture = published (11), its `receipts.now` = `receipts.md5`, → 16:24:30 | `4.54 3.98 3.62` |
<!-- runs: end -->

`check_unit10.py 10 --runlog` over the three logs: `RESULT (run logs): PASS` (the unit gate has no `10` script to check yet — the
script stage writes it). Not runs of record, said so: development runs before them found (and the runs of record carry the fixes) the
relay's byte file read as a source of run values (the demo value then refused as a "run value" — byte files are now searched, never
sources), H2's shell needing the empty user name TiffinBox's database was created with, a `zsh -f` glob error in the exercise check, and
H2's `(Update count: 1, N ms)` duration — now masked `<ms>` (S10.49: no duration in a capture).

## Ports and processes (§P, unit 10 = 21490-21499; everything on 127.0.0.1)

| port | what | capture |
|---|---|---|
| 21490 | TiffinBox, the anchor's jar (unit 09's tree), default store; later the two `disabled` starts | all |
| 21491 | `harness/relay10.py` — the plain relay, 21491 → 21490 | `wire` |
| 21492 | `harness/tls10.py` — **a TLS listener on this Mac**, a Python stand-in (never TiffinBox) | `tls` |
| 21493 | `harness/relay10.py` — the relay in front of it, 21493 → 21492 | `tls` |
| 21498 | the exercise's TiffinBox | `exercise` |
| 21499 | never bound | — |

## The demo value — the only credential shown (S10.37)

From the course's fixture `spring-security-complete/_builders/c10-demo-values.txt` (md5 `d4484540…`, pinned in gate v4 and in
`harness/gate10.py`), as the `wire` capture read them off the relay's bytes:

    Authorization: Basic ZGVtbzpkZW1vLVBqQ2Yxa1NTUFVDRDdoVTRvdGtEMXc= (demo value, never valid)
    demo:demo-PjCf1kSSPUCD7hU4otkD1w (demo value, never valid)

The running TiffinBox refuses it (`wire`): **the demo header → 401; Asha with the demo password → 401**; the controls, this run's real
credentials (generated per run, 600 files, handed to curl on standard input, never printed) — **Asha `GET /revenue` → 200, Ravi
`GET /api/v1/customers/Ravi` → 200** (`/revenue` is the owner's; Ravi's control asks his own customer record).

**Only the demo header ever passes through a relay or reaches the TLS listener.** The real-credential requests go to 21490 directly.
`gate10.py wire` / `tls` compute this run's credentials in memory from the secrets files (Asha's and Ravi's, `Name:password` and its
base64, both name spellings: 8 forms, never written anywhere) and count them in every relay and listener byte: **0**; the control — the
same search with Asha's real header added in memory — finds **1**.

## The beats

| beat | capture | measured |
|---|---|---|
| `challenge` | `challenge` | `GET /revenue`, no credential → **401** `application/json`, exactly 1 `WWW-Authenticate: Basic realm="Realm", charset="UTF-8"`, Boot's JSON body; (the anonymous 401 also sets a session cookie — unit 02's finding, masked `<session>`); the same with `Accept: text/html` → 302 to `/login` (formLogin's entry point for a browser) |
| `wire` | `wire` | plain HTTP through the relay on loopback, the demo header → 401; the relay's file (600): **1 `Authorization: Basic` line, the value 44 base64 characters, ONE decode = the fixture's `demo:` pair** (the name `demo`, a password of 27 characters); this run's credentials in the bytes **0** of 8 forms (control 1) |
| `tls` | `tls` | the same header through a relay to **a TLS listener on this Mac** (self-signed certificate and key generated for the run — `openssl req -x509`, RSA 2048, CN=localhost, 1 day — 600, git-ignored, never printed, deleted after the beat): the relay's bytes start **0x16** (a TLS handshake record) and hold **0** `Authorization`, **0** copies of the demo value, 0 `Basic`; the listener, after decryption: **1** `Authorization: Basic` line, **1** copy of the value, = the fixture's header; this run's credentials: 0 in the relay's bytes, 0 at the listener. **TLS bytes differ per handshake**: the capture prints counts and the first byte only (no byte total, no bytes) — that is what is masked, and the control that a real difference still shows is the plain relay beside it (1 line, 44 characters). TiffinBox's own TLS is unit 40's (S10.16's keytool rule binds there) — nothing is claimed for TiffinBox here |
| `every` | `every` | Asha `GET /revenue` twice (direct): 200, 200; **1 `app_user` statement per request — 2 of 2 requests** (`select … from app_user … where username=?`, Hibernate's SQL log); **0 `Set-Cookie`** on each — **0 of 2** requests set a cookie: Basic keeps no session, the password goes with every request |
| `wrong` | `wrong` | Asha with a wrong password → **401**; the log: `BadCredentialsException`, "password does not match stored value" |
| `disabled` | `disabled` | Ravi's row switched off between two starts on an H2 **file** database (`--tiffinbox.jdbc-url`, a run flag — the anchor's code and its default store unchanged; H2's own `org.h2.tools.Shell` from the anchor's `lib/`: `(Update count: 1)`; rows: Ravi `FALSE`, the other four `TRUE`): start 1 Ravi 200 · Asha 200; start 2 (same file, same stored hashes) **Ravi → 401** · Asha → 200; the log: `DisabledException`, "User is disabled" |
| `csrf` | `csrf` | a Basic write — `POST /customers` (JSON) as Asha — **without a CSRF token → 403** (`Invalid CSRF token found for …/customers`, `Responding with 403`); the CSRF client (S10.22): `GET /login` with a fresh 600 jar → 1 `_csrf` field, 96 url-safe characters; with the jar's session and its token → **201**, and `GET /api/v1/customers/Kiran` → 200; the client with no token file refuses to send (exit 1) |

**Numbers:** 44 base64 characters (the demo header); 1 statement per request (the anchor — the probe's harness counted 2 on
`JdbcUserDetailsManager`; that 2 is never voiced); 0 cookies; relay plain 1 vs TLS 0 (after decryption 1).

## The exercise

> A Basic POST answers 403. Make it pass without weakening anything. (11 words — `wc -w`)

`exercise/README.md` has the commands. Broken (`exercise/post.sh`): **403**, Kiran 404 → FAIL, exit 1. Solution (`exercise/solution/post.sh`,
the CSRF client's token): **201**, Kiran 200 → PASS, exit 0. Refused by name (S10.35; `exercise/refused/`, a `TiffinBoxSecurity.java` with
`.csrf(c -> c.disable())`): the check's S10.34 grep finds 1 line → FAIL before anything starts, exit 1. All three under bash AND `zsh -f`
(`exercise` capture: exits 1 0 1, twice).

## Deviations from the brief (each measured)

- **`csrf` with the token answers 201, not 200**: the brief's 200 was the probe's harness route (`/write`); on the anchor the Basic write
  is `POST /customers`, which answers `201 Created` (and Kiran is then stored, 200). The exercise checks 201.
- **`disabled` needed a second store shape**: no seeded row is disabled on the anchor; the beat switches Ravi off between two starts on an
  H2 file database (a run flag). The anchor's in-memory default store runs every other beat.
- Ravi's positive control asks `GET /api/v1/customers/Ravi` (`/revenue` is the owner's, 403 for a customer).
- The TLS relay's byte total is not printed (per-handshake); BLUE's `u10.sh` printed one (570) — only counts and the first byte here.

## Hygiene

`harness/gate10.py` (gate v4, unit 10): masks (the demo literals held; any other Basic value → `<base64>`; the run's own values → `<secret>`;
v4's masks) and scans every capture before it is published, with the run's values still on disk; its `plants` capture: 9 plants refused
(a run's real header and decode labelled as demo values, the demo header unlabelled / one character off / on unit 07, the demo decode on
unit 09, a private key line, the run's own value, an environment value), a near miss passed (unit 10's two labelled demo lines and its
masked shapes), a mask control held. `harness/chk10.py`: a fact list per capture, each fact planted (58 plants, 0 passed; 53 facts, every one planted), plus HYG (no
credential but the labelled demo values on `wire`, no PEM block, fingerprint, 64-hex run or session id). The run's secrets, the relay and
listener bytes, the certificate, the key and the H2 file are deleted by the exit trap.
