# c10-unit07 — *Passwords: Hashing and PasswordEncoder*

Course 10 (*Spring Security — complete*), Section 2's unit `07`. **No anchor change** (S10.8): `before` and `after` are both links whose
text is `../c10-unit06/after` — unit 06's tree, `c10-tiffinbox` at `22b3e33`. `c10-tiffinbox` is not touched: the `build` capture prints
its git tree `9754f107ae8076ab6ebe1a2cb0bfa443c6084825` = `HEAD:c10-unit06/after` with 0 status lines, and unit 06's `after/` =
`../c10-tiffinbox` file for file (`138 ecf743a8…`, the first line of `receipts.md5`).

The hook, as the brief gives it (both shapes are the `upgrade` capture's — a harness user, not a TiffinBox row):

> A password stored at cost four. One sign-in later, the same stored hash says cost ten.

Every number in this README is printed by `./receipts.sh` into the capture named beside it (`.r-<name>.out`, git-ignored, rebuilt by every
run; its md5 in `receipts.md5`). Nothing here is typed from the brief: where the brief's number and the run's differ, the README says so.

## First: BouncyCastle 1.87's advisory status (RED #90)

One dated read of GitHub's advisory database for `org.bouncycastle:bcprov-jdk18on` (2026-12-01 13:52 CET; filed with its reader, a control
and a plant in `spring-security-complete/_research/ev07-2026-12-01/advisory-bc/`): 12 advisories, 18 ranges for the package, **0 contain
1.87 — not affected**; the control 1.84 → 2 ranges (affected), the planted range `>= 1.86, < 1.88` → affected. So the brief's fallback does
not bind: the Argon2 / SCrypt encodes are shipped, with `bcprov-jdk18on` 1.87 on the **harness** class path only (the anchor has no
BouncyCastle jar: `build`, 0 of 172 in `BOOT-INF/lib`). A project that wants Argon2 adds it as its own pinned dependency; the anchor is not
edited here.

## Runs of record

Three runs, each ending `== every capture = published (12 lines)` (unit 06's tree hash + 11 captures), each log through
`~/.venvs/slides2video/bin/python ~/Desktop/PromptVidya-Automation/check_unit10.py 07 --runlog LOG` → `RESULT (run logs): PASS` (the unit
gate has no `07` script to check yet — the script stage writes it). The build is offline (`Downloading lines 0`), `-DskipTests`: no source
changed, the tests are unit 06's receipt.

<!-- runs: begin -->
| run | how | result | load at start |
|---|---|---|---|
| run1-bash32 | `/bin/bash ./receipts.sh publish` (macOS's bash 3.2.57; fresh `.harness`), wrote `receipts.md5` | exit 0, every capture = published (12), → 14:01:18 | `2.43 2.38 2.63` |
| run2-bash53 | `/opt/homebrew/bin/bash ./receipts.sh` (bash 5.3.9; fresh `.harness`) | exit 0, every capture = published (12), → 14:01:57 | `2.47 2.41 2.62` |
| run3-sealed | a fresh `git clone` of the repository (HEAD `22b3e33`) with `c10-unit07/` copied in (no `.harness`, `.m2-demo`, `.r-*`), in a path with a space (`sealed clone/`), the seed by `C10_SEED`, the gate by `C10_BUILDERS`, `./receipts.sh` | exit 0, every capture = published (12), its `receipts.now` = `receipts.md5`, → 14:02:40 | `2.39 2.41 2.62` |
<!-- runs: end -->

Not runs of record, said so: one development run (just before the runs of record) found the clock grep counting this harness's own javadoc sentence ("no
nanoTime") — now it counts calls only (`nanoTime(`, `currentTimeMillis(`, `Instant.now(`, `Clock.`: **0**); and `chk07`'s hygiene rule
reading a git tree id and two class names as run values (narrowed, each still planted). Its eleven captures had the same md5s as the runs
of record except `plants`.

## The harness — labelled, never TiffinBox's

`harness/src/c10u07/Enc07.java`, compiled against the anchor jar's own `lib/` (Spring Security **7.1.3**: `spring-security-crypto-7.1.3.jar`,
`build`) into `.harness/harness-classes/`, run once per capture with a password generated for the run (a 600 file, never printed). TiffinBox's
own encoder is the delegating one (`createDelegatingPasswordEncoder` in `TiffinBoxSecurity.java`: 1) and TiffinBox has no password service
(`UserDetailsPasswordService` in its main sources: 0 files, `build`) — unit 08's table adds one.

**Hashes are the lesson and the hazard (S10.37).** Every hash a run makes is a run value: the captures print its SHAPE (`{bcrypt}$2a$10$<53>`,
`$argon2id$v=19$m=16384,t=2,p=1$<salt>$<digest>`, `<hex 96>`), its length and its parameters, never its characters; "two encodes differ" is a
comparison the capture states. The one full hash this unit shows is the course's demo value (below).

## The beats

| beat | capture | measured |
|---|---|---|
| `default` | `default` | `createDelegatingPasswordEncoder().encode(…)` → prefix **`{bcrypt}`**, shape `{bcrypt}$2a$10$<53>`, length **68** (8 + 60); read off the string: version `2a`, **cost 10**, then 22 salt + 31 digest characters; right password `true`, wrong `false`; a hash with no `{id}` → `IllegalArgumentException` ("… each password must have a password encoding prefix …") |
| `salt` | `salt` | one password encoded twice: the two hashes differ **yes**, their 22-character salts differ **yes**, both match **yes**; the shapes are equal (the mask hides the salt) — and its control: a cost-12 hash's shape `{bcrypt}$2a$12$<53>` differs from the cost-10 shape **yes** (a real difference still shows) |
| `compare` | `compare` | the delegating encoder's 14 ids; read off the strings: `{argon2@SpringSecurity_v5_8}` **argon2id m=16384 KiB, t=2, p=1** (length 97) · `{scrypt@SpringSecurity_v5_8}` params `100801` → **log2N=16, r=8, p=1** (77) · `{pbkdf2@SpringSecurity_v5_8}` hex only — **its iteration count is not in the string** (96) · the legacy ids' weaker defaults beside them: `{argon2}` m=4096, t=3, p=1 (96) · `{scrypt}` `e0801` → log2N=14, r=8, p=1 (140) · `{pbkdf2}` hex (80); every encoder matches its own encode (7 of 7) |
| `bouncycastle` / `nobc` | `nobc` | the same harness, the anchor's jars only: the delegating encoder builds and encodes `{bcrypt}`; the Argon2 and SCrypt encoder objects build (`Argon2PasswordEncoder`, `SCryptPasswordEncoder`); their **first encode** → `java.lang.NoClassDefFoundError`, root `java.lang.ClassNotFoundException: org.bouncycastle.crypto.params.Argon2Parameters$Builder` / `… org.bouncycastle.crypto.generators.SCrypt`; with `bcprov-jdk18on-1.87.jar` added: both encode |
| `noop` | `noop` | `{noop}<the password itself>`: 38 characters = 6 + 32; what follows the prefix equals the password as typed `true`; the delegating encoder matches it `true`, a wrong one `false` |
| `upgrade` | `upgrade` | `upgradeEncoding`: `{bcrypt}` cost 10 **false** · cost 4 **true** · `{sha256}` **true** · `{noop}` **true**; `BCryptPasswordEncoder(12)` on a cost-10 hash `true`; both `JdbcUserDetailsManager` and `InMemoryUserDetailsManager` are `UserDetailsPasswordService`s; one sign-in through `DaoAuthenticationProvider` + the manager as its password service: **`{bcrypt}$2a$04$<53>` → `{bcrypt}$2a$10$<53>`**, `{noop}` → `{bcrypt}$2a$10$<53>`, `{sha256}<hex 80>` → `{bcrypt}$2a$10$<53>` (each re-stored), cost 10 stays (not re-stored) |
| `cost` | `cost` | two hashes of the run's password, cost read off each: **10** and **12**; bcrypt's work is 2^cost rounds: **2^12 / 2^10 = 4096 / 1024 = 4** — derived from the two numbers, no clock read anywhere (S10.49) |
| `shown` | `shown` | the demo value (below); the fixture's demo password matches it `true`, this run's password `false`; a running TiffinBox (unit 06's tree, port 21460), `GET /revenue`: **Asha with the demo password → 401**, the user `demo` with it → **401**, **Asha with this run's own password → 200** (neither password printed: both handed to curl on standard input from 600 files) |

### The one full hash shown

From the course's fixture `spring-security-complete/_builders/c10-demo-values.txt` (md5 `d4484540…`, pinned in gate v4 and in
`harness/gate07.py`); its password is accepted by no run (`shown`: 401, 401):

    U07 {bcrypt}$2a$10$BceMsNo27n0W.ELJbvEEK.pzDxO1NZwTY2O8J094/DXjcssxzKGva (demo value, never valid)

Read off it: `{bcrypt}` = the encoder id, `2a` = the version, `10` = the cost, then 22 characters of salt and 31 of digest.

## The exercise

> The harness's user is stored as {noop}. Make one sign-in store it as bcrypt, cost ten. (16 words — `wc -w`; the brief counted 17)

`exercise/Ex07Users.java` builds the harness's `DaoAuthenticationProvider` with the delegating encoder and NO password service.
`exercise/check.sh` compiles it with the fixed driver `ExCheck07.java`, stores the user `asha` as `{noop}<a generated password>`, signs in
ONCE and reads the stored form's shape. Measured (`exercise`, bash and `zsh -f`):

| variant | the sign-in | stored after | verdict |
|---|---|---|---|
| broken (no password service) | signed in | `{noop}<the password itself>` | FAIL, exit 1 |
| solution (`p.setUserDetailsPasswordService(users)`, 1 line) | signed in | **`{bcrypt}$2a$10$<53>`** | PASS, exit 0 |
| refused (a `NoOpPasswordEncoder`) | **REFUSED** `BadCredentialsException: Bad credentials` | `{noop}<the password itself>` | exit 1, refused by name |

The check passes only on the sign-in **and** the stored prefix; broken ≠ solved by content (the stored form), not by the exit alone. The
sign-in runs inside the check's own JVM: port 21468 is reserved for it and never bound.

## The checks and the gate

`harness/chk07.py` reads every fact of every capture (`check NAME FILE`; 45 facts over ten captures) and is planted at least once per fact, plus 4 hygiene plants:
**50 plants refused**, 0 passed, 10 real captures passed (`plants`), plus 3 plants of the `plants` check itself (`plantself`, in the run log). Every check also runs a hygiene
rule: no unmasked bcrypt body, no argon2 / scrypt salt or digest, no hex run of 40+, no base64-like run, no clock value — except the one
pinned demo hash on its labelled line in `shown`. `harness/gate07.py` loads gate v4 (`_builders/secrets10v4.py`, md5 `611b9e48…`) and its
fixture (md5 `d4484540…`) from the builders' folder (both pinned; the fixture is not copied here — it holds unit 10's demo lines), masks with
`mask4` + the run's own values while holding the pinned demo hash, and scans with `problems4(…, unit="07")`: its 6 plants refused (a run's
real hash labelled as a demo value, the demo hash unlabelled, one character off, on unit 10, a run value, an environment value), its near
miss passed, its mask control held (`plants`); every capture scanned CLEAN before it is published.

## Ports

21460 the one TiffinBox (`shown`) · 21468 the exercise, reserved, not bound · 21469 never bound. No store, no container.

## Reproduce

    ./receipts.sh            # every capture, checked, compared with receipts.md5 (exit 0 only when all equal)
    ./receipts.sh exercise   # the exercise alone, bash and zsh -f (after one full run has built .harness/x/u06after)

Needs `spring-security-complete/_research/m2-seed-c10-s2` (or `C10_SEED`) and `spring-security-complete/_builders` (or `C10_BUILDERS`).
