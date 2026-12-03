# Course 10 · Unit 17 — Spring Session with Redis

**Anchor change** (⚑S3-3, the `redis-session` shape). `before/` is unit 14's `after` (the anchor until now, git tree `66b9e4a0…`);
`after/` is `../c10-tiffinbox` with the edit set, byte for byte (both checked by the `build` capture):

| file (in `tiffinbox-web/`) | the change |
|---|---|
| `pom.xml` | `spring-boot-starter-session-data-redis` (Boot-managed; Spring Session 4.1.2), with its comment |
| `src/main/resources/application.yaml` | `org.springframework.boot.session.data.redis.autoconfigure.SessionDataRedisAutoConfiguration` as the **eleventh** name of the default run's exclusion list (+ 2 comment lines): the default run keeps Tomcat's sessions and needs no Redis |
| `src/main/resources/application-redis-session.yaml` | NEW: the profile `redis-session` — the ten names again (a list is replaced whole, never merged), so Spring Session's auto-configuration runs; `management.health.redis.enabled: true`. Redis by URL: `--spring.data.redis.url=redis://127.0.0.1:<port>` |

`application-dev.yaml` is not edited (⚑S3-3, BLUE): its list stays `""`; the full application under `dev` is not run, not shown, not voiced.
Measured first (S10.88, RED #254): `mvn verify` WITH the ITs ×3 on the edit set — web 124 / ITs 14 / client 6, 0 failures, 0 downloads
(`_research/ev17-2026-12-03/logs/verify.txt`); the plant (the starter without the exclusion) — 40 of 124 web tests red.

| folder | what it is |
|---|---|
| `before/`, `after/` | the two trees (real copies; `after/` = `c10-tiffinbox`) |
| `exercise/` | the exercise (see its README): broken, solution, and the wrong solution refused by name |
| `harness/` | `lib17.sh` (start / stop / sign-in / whoami / redis-cli helpers; ids and cookies as md5 prefixes only), `Read17.java` (THE HARNESS'S READER `/read17/whoami`: principal, md5 of the session id, the session object's class, its `maxInactiveInterval` — compiled beside the jar on the run's class path only, never in `c10-tiffinbox`), `cdp17.mjs` (sealed headless Chrome over CDP, node's own WebSocket), `chk17.py` (a check per claim, each beside a plant that turns it red; `numbers` derives every number below), `body17.py` (the surface's body summaries), `mask17.py` (`check_unit10.mask_s3`, S10.78), `scan17.py` (gate v4 + S10.78 + this run's values, with plants) |

    ./receipts.sh            # every capture, checked, compared with receipts.md5
    ./receipts.sh exercise   # the exercise alone, under bash and zsh -f

Ports: 21560 JVM 1 · 21566 JVM 2 · 21562 Redis (container `c10u17-redis`, `-p 127.0.0.1:21562:6379`) · 21564 `before/`'s jar · 21567
Chrome's DevTools · 21568 the exercise · 21569 never bound — all on 127.0.0.1; 6379 is never bound on the Mac. Redis is
`redis@sha256:7958cfbb…` (redis:8-alpine, Redis 8.10.3), already on the Mac: `--pull never`, removed with `rm -fv`, volumes counted before and
after. Maven is offline (`-o`) against `.m2-demo`, a `cp -c` clone of `spring-security-complete/_research/m2-seed-c10-s3`; every build log
counts 0 downloads.

Run values (Asha's and Ravi's passwords, the remember-me key, the shutdown token) are generated for every start into `.harness/run/` (600
files, git-ignored); every session id, SESSION value and decoded id the harness reads is kept there too, so the scan knows them. The captures
carry md5 prefixes, masks (`<session>`, `<value>`) and counts only — never a raw id, a decoded id or a cookie value (S10.78). Each run writes
`.r-NAME.run` (S10.65: `date -u`, run number, shell, the JVMs' PIDs, the sha256 prefix of that capture's first remember-me key) and
`.r-NAME.out` (the body with the per-run md5 prefixes masked) — the `.out` bodies are md5-equal across the three runs of record
(`receipts.md5`).

## The captures

- `build` — both trees built offline; `after/`'s own suite green (web 124 / client 6); the edit set by `diff -ruN`: 3 files, +30 / −0;
  the exclusion list 10 → 11 names; the profile's 10 = the default run's first ten; `dev` untouched; no probe switch, no reader in `after/`;
  BOOT-INF/lib 177 → 181 jars (joined: `spring-boot-session-4.1.3`, `spring-boot-session-data-redis-4.1.3`, `spring-session-core-4.1.2`,
  `spring-session-data-redis-4.1.2`; none left).
- `plant` — `after/` with `before/`'s `application.yaml` (the starter, NO exclusion): **40 of 124 web tests red** (9 classes, counted from the
  surefire reports; `RedisConnectionFailureException` named in those 9 classes' reports); `after/`'s own suite green as the control.
- `nostore` — the plant's jar, the default run, no Redis anywhere: the start completes (readiness 200), **the sign-in answers 500**, health
  answers **200 UP**; the log names `RedisConnectionFailureException` (8 lines; "Unable to connect to Redis" 10).
- `exclude` — `after/`'s jar, the default run: sign-in 302 `/`, cookie `JSESSIONID` (`Path=/; HttpOnly`, no SameSite), the server's session
  Tomcat's `StandardSessionFacade`, `maxInactiveInterval=1800`, the client's cookie md5 = the server's md5 of its id (S10.80); 0 Redis
  failures, no `SessionRepositoryFilter` in the log (S10.85).
- `twojvms` — `--spring.profiles.active=redis-session --spring.data.redis.url=redis://127.0.0.1:21562` on BOTH JVMs (the shipped profile,
  S10.81): Asha signs in on JVM 1 (302 `/`, `Set-Cookie: SESSION=<value>; Path=/; HttpOnly; SameSite=Lax`); the same cookie jar's whoami at
  JVM 1 AND JVM 2 — `200 principal=Asha`, Spring Session's `HttpSessionWrapper`, the same session md5; the SESSION value is 48 characters,
  base64 of a 36-character id whose md5 = the server's, and the Redis key named by that id exists; the no-cookie control at JVM 2 → 302
  `/login`; logout on JVM 2 → the signed-in session's key gone → the old SESSION value at JVM 1 → 302 `/login`. Container loopback-only,
  removed, volumes 315 → 315, images 10.
- `bytes` — redis-cli inside the container, ids masked (S10.84): 1 key family `spring:session:sessions:<session>` (1 key); TYPE hash, TTL
  1800 s (PTTL rounded up), 6 fields (`creationTime`, `lastAccessedTime`, `maxInactiveInterval`, `sessionAttr:SPRING_SECURITY_CONTEXT`,
  `sessionAttr:SPRING_SECURITY_LAST_EXCEPTION`, the CSRF token's attribute); `maxInactiveInterval` stored Java-serialized (an Integer, 1800);
  `SPRING_SECURITY_CONTEXT` **1,567 bytes** of Java serialization (`aced0005`), its class names read off the class descriptors; inside it
  `{bcrypt}` 0, `$2a$` 0, `$2b$` 0, the run's password 0 — **no password hash** (the control: the same counts on a planted copy find 1 and
  1); `notify-keyspace-events` '' before and after the starts (the default, non-indexed repository).
- `browser` — **sealed headless Chrome** (S10.15; its own profile, DevTools on 127.0.0.1:21567, c10-unit09's flags) on the same two JVMs:
  Asha signs in on JVM 1's page (the browser's own form POST), Chrome's store holds ONE `SESSION` cookie (domain 127.0.0.1, HttpOnly,
  SameSite Lax, session-only, 48 characters); the same browser opens JVM 2's whoami — `principal=Asha`, the same session; a new browser
  context (no cookies) at JVM 2 lands on `/login`; Log Out on JVM 2's page, then JVM 1 lands on `/login`. 0 Chrome processes left.
- `cookie` — "one key each" with Spring Session as the writer (C10-4): without keys `JSESSIONID=<value>; Path=/; HttpOnly` (default run) vs
  `SESSION=<value>; Path=/; HttpOnly; SameSite=Lax` (`redis-session`); with `server.servlet.session.cookie.same-site=strict` +
  `.secure=true` BOTH become `…; Secure; HttpOnly; SameSite=Strict`. SESSION 48 characters; JSESSIONID 32 hex.
- `timeout` — `--server.servlet.session.timeout=90s` (a configured value and each server's own reading — never a measured wait): Tomcat's
  session reads `maxInactiveInterval=60`; Spring Session's reads `90`, Redis holds it for TTL 90 s, the stored interval 90.
- `surface` — S10.2 (RED #274): `before/` and `after/`, the default run, each in a fresh JVM, anonymous and signed in as Asha with the
  password only: every line equal (0 lines different) — the default run did not move.
- `exercise` — broken FAIL (500), solution PASS, refused FAIL (500), under bash and `zsh -f`.
- `numbers`, `plants` — every number derived by `chk17.py numbers`; every check's plant turned it red.

## Notes for the script writer

- **The hook's facts** (twojvms + browser): signed in on JVM 1, JVM 2 answers `200 principal=Asha` with the same session md5; neither JVM holds
  it — the session is a Redis hash, and logging out on JVM 2 ends it on JVM 1. Chrome shows the same with one cookie it sends to both ports
  (cookies are per host, not per port — 127.0.0.1:21560 and :21566 share it). The "live" walk is Chrome's (`browser`); every other line is
  curl's — say "curl" where a capture is curl's.
- **The failure receipt** (nostore): the starter alone, no Redis: the start completes, **health says UP**, the sign-in answers **500**.
  One exclusion name (exclude) gives Tomcat's sessions back. The plant: 40 of 124 web tests red.
- **"No password hash in Redis"** is the security context's bytes (`{bcrypt}` 0, `$2a$` 0, the run's password 0, with its planted control);
  class names readable (`UsernamePasswordAuthenticationToken`, `User`, `FactorGrantedAuthority` …). Never show the bytes themselves.
- **Ninety and sixty** (⚑S3-7, RED #283): the configured value `timeout=90s`, Tomcat's reading `maxInactiveInterval=60`, Spring Session's
  `maxInactiveInterval=90` (Redis TTL 90). Each dur row binds exactly ONE line of `.r-timeout.out` — the `default ·` line for "sixty", the
  `redis-session ·` line for "ninety" (the `Redis:` line also carries 90: bind by key). "Sixty" is the server's reading, not a wait.
- **Cookie names and attributes:** `SESSION` (48 characters = base64 of a 36-character id), `SameSite=Lax` by default; Tomcat's
  `JSESSIONID` (32 hex) has no SameSite by default; one key each reaches both writers.
- Show ids only as `<session>` / `<value>` and md5 prefixes (S10.78); the Redis key family as `spring:session:sessions:<session>`.
- **Capture over brief:**
  - the edit set is **+30 lines** (the brief: +26) — the course's comments (the POM's 4-line comment; the probe's "PROBE DRAFT" comments
    rewritten); 3 files as the brief says.
  - the no-store start's log: **8 lines** name `RedisConnectionFailureException` ("Unable to connect to Redis" 10) — the brief's "99 log lines"
    was the probe's whole-log count; say "the log names the Redis connection failure", not a line count, unless bound to this capture.
  - BOOT-INF/lib: 177 → 181 (4 jars joined, 2 Spring Session + 2 Boot session modules) — not in the brief.
  - `exclude`'s session class and the timeout readings come from the HARNESS'S reader (`/read17/whoami`), not from TiffinBox — call it "a
    reader the receipts add", never TiffinBox's page.
  - the brief's "sealed Chrome on JVM 1 then JVM 2" (owed) is MEASURED here (`browser`).
- **Unmeasured, never voiced:** the number of connects to 6379 in the no-store run (no check here can count them); the full application under
  `dev` with Spring Session; the `ldap` profile with Spring Session; a Redis-session IT (unit 19's `SessionsEverywhereIT`).
