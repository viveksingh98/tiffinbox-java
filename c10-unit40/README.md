# Course 10 · Unit 40 — TLS and Transport (`40-tls-and-transport`) (ANCHOR CHANGE on unit 39's after; Section 6's last unit)

**An ANCHOR CHANGE (⚑S6B-2).** `c10-tiffinbox` gains ONE profile file, `tiffinbox-web/src/main/resources/application-tls.yaml` (an SSL
bundle named `tiffinbox`: PKCS12 at `file:./tls/tiffinbox.p12`, alias `tiffinbox`; `server.ssl.bundle: tiffinbox`; `server.http2.enabled:
true`), a `tls/` line in `.gitignore`, a dated README note (the `keytool` line and the password file's path) and two test files. No Java main
line, no migration, `application.yaml` unchanged (`.r-build.out:11`). `before/` = unit 39's `after` (= `../c10-unit39/after` byte for byte) and
`after/` = the edited `c10-tiffinbox` byte for byte (`.r-build.out:3`); both real trees, both built offline over `m2-seed-c10-s5b`, Downloading 0
(`.r-build.out:1`, `.r-build.out:2`). The diff of record: `.r-build.out:5`. The profile's keys, read off the file: `.r-build.out:12`. **No
`server.servlet.session.cookie.secure` key** (`.r-build.out:13`): BLOCK (2b) below decided it. No keystore, key, certificate or password file in
the commit (`.r-build.out:16`; the commit's own `git show --stat` assert is in the lane's research folder). The web jar's libraries are unchanged; the
only class-path entry added is the profile file (`.r-build.out:17`).

Everything below is TiffinBox's own tree: `after/` (the new anchor) or `before/` (for the chain line). No harness copy is started in this
unit. The keystore, its private key and its password are made per run by `keytool` (PKCS12, CN=localhost, SAN `localhost`, `tiffin.test`,
`127.0.0.1`) in 600 files under the run's scratch folder; they are never printed, never in a capture, never committed. curl is macOS
`/usr/bin/curl` 8.7.1 (LibreSSL 3.3.6). One Chrome (158; its version string is masked in the captures).

## Runs of record — `receipts.sh` (×3, md5-equal)

`bash receipts.sh` writes six captures (`.r-build.out`, `.r-core.out`, `.r-exercise.out`, `.r-files.out`, `.r-scan.out`, `.r-chk.out`) and
`receipts.md5`. Taken three times — bash 3.2, bash 5.x, bash 3.2 in a sealed sparse `git clone --shared` in a path with a space — with
equal md5s (the lane's research folder `_research/ev40-2026-12-09/f/`). A per-run keystore makes certificate bytes differ: no capture
prints them (the keystore line prints its kind, never its size or hash; the SPKI hash Chrome is given is masked as `<this run's key hash>`).
So every row below is ×3 by those three runs. The lane's own ×3 rows (`u40-r1..r3`, the same script) are in the research folder too.

| port | what |
|---|---|
| 21790 | T0 / T0B / T0S (plain http) |
| 21792 | T1 / T1C (the start that stops) |
| 21793 | T2 (the `tls` profile, https) |
| 21797, 21798 | Chrome DevTools (FWD / untrusted, REV) |
| 21799 | the exercise check's JVM |

## BLOCK ev40 — what each item measured

- **(1) the edit set + tests + plants + `verify` WITH the ITs ×3.** The edit set was declared (`DECLARED.txt`) AFTER the (2b) row decided the
  `secure` key and BEFORE any `verify`. `verify` ×3: v1 exit 0 (web 180 · ITs 15 · client: 6 · issuer: 2; TlsProfileTest:2/0F0E DefaultRunPlainTest:1/0F0E; Downloading 0); v2 exit 0 (web 180 · ITs 15 · client: 6 · issuer: 2; TlsProfileTest:2/0F0E DefaultRunPlainTest:1/0F0E; Downloading 0); v3 exit 0 (web 180 · ITs 15 · client: 6 · issuer: 2; TlsProfileTest:2/0F0E DefaultRunPlainTest:1/0F0E; Downloading 0) (research `verify-v1.txt`, `verify-v2.txt`, `verify-v3.txt`). Tests: `TlsProfileTest` (2: https over
  HTTP/2; the sign-in's session cookie carries `Secure`) and `DefaultRunPlainTest` (1: no profile, plain http, the cookie without `Secure`)
  (`.r-build.out:15`). The three plants the brief lists, each red on its own line, control green (`plants40.sh`, research `plants2.txt`): the config-tree password file removed -> TlsProfileTest red, 2 errors: its context does not start (1 of 1) · `secure: true` added to application.yaml -> DefaultRunPlainTest red at :52 "the same Set-Cookie carries no Secure" (1 line) · the test's tls profile removed -> TlsProfileTest red at :101 and :109 "Unrecognized SSL message, plaintext connection?" (2 lines) · control: 3 tests, 0 failures, 0 errors (1 of 1).
  "The profile's `secure` key removed" is NOT a plant: the shipped profile has no such key.
- **(2) T0 / T1 / T2 / T1C on the new anchor.** T0 (no profile, `./tls/tiffinbox.p12` AND the password file present): `.r-core.out:5` · plain
  http 200 over HTTP/1.1 (`.r-core.out:6`) · `https://` to that port → curl exit 35 (`.r-core.out:7`) · Asha's cookie without `Secure` (`.r-core.out:8`).
  T1 (the profile, no password file): no Started line, the JVM gone (`.r-core.out:19`). T1C (the password at the classic key's path): the same
  stop (`.r-core.out:30`). T2 (the profile + the password file): Tomcat over https, profile `tls` (`.r-core.out:42`) · no trust flag → exit 60, self
  signed (`.r-core.out:45`) · `--cacert` → 200, `http_version=2` (`.r-core.out:46`) · `-k` → 200 (`.r-core.out:47`) · `--http1.1` → 1.1, no flag → 2 (`.r-core.out:48`) ·
  `strict-transport-security: max-age=31536000 ; includeSubDomains` on `https://localhost` (`.r-core.out:49`) and on `https://127.0.0.1`
  (`.r-core.out:50`) — on both hosts read · the JDK client: default trust store → `SSLHandshakeException (certificate_unknown) PKIX path building
  failed` (`.r-core.out:53`); trusting only this run's certificate → 200 HTTP_2 (`.r-core.out:54`) · plain http to the TLS port → 400, Tomcat's words
  "This combination of host and port requires TLS." (`.r-core.out:55`).
- **(2b) REQUIRED (#961) — DECIDED: the key is DROPPED.** The `tls` profile WITHOUT `server.servlet.session.cookie.secure` (the tree, the
  profile and the start name it 0 times, `.r-core.out:40`), over https: Asha's sign-in `Set-Cookie` = `JSESSIONID=<masked>; Path=/; Secure;
  HttpOnly; SameSite=Lax` (`.r-core.out:51`), ×3 by the receipts and ×3 in the lane's `u40-r1..r3` (plus the decision run `d1`, 14:38, research `captures/u40-d1-T2.txt`, before the edit
  set was frozen). `Secure` present → the key is not shipped, and C10-4 reads **"Secure decided: automatic on a secure request (measured)"**.
  The key on a PLAIN start (T0S, one key) marks the cookie `Secure` over plain http too (`.r-core.out:16`) — a measured hazard, not a reason to ship it.
- **(2c) REQUIRED (#971) — the cause lines in the log's own order.** `u40.sh`'s `order` prints the start's exception / "Caused by" lines with NO
  sort, NO uniq (`.r-core.out:20`): `ApplicationContextException: Failed to start bean 'webServerStartStop'` → `WebServerException: Unable to start
  embedded Tomcat server` → `IllegalArgumentException: Connector [...] failed to start` → `LifecycleException: Protocol handler start failed` →
  `IllegalArgumentException: Error creating SSLContext` → `UnrecoverableKeyException: Get Key failed: Given final block not properly padded…`
  → `BadPaddingException: …`. **The three orders are EQUAL**: the T1 block (7 lines) has ONE md5 in the lane's u40-r1, r2, r3 (research `orders.txt`: "the orders are EQUAL across 3 captures") and the three receipts runs print the same `.r-core.out` md5. That is the order the JVM's stack trace printed them (outermost
  first, each "Caused by" the cause of the line above), not a timeline of events. T1C prints the same seven lines in the same order (`.r-core.out:31`).
  **A finding vs the probe:** the probe's set (`u40c-r5:6-12`, sorted) has six lines; the log's own order adds the first line
  (`ApplicationContextException … 'webServerStartStop'`, which the probe's reader did not match) — seven.
- **(2d) T0's chain line, after/ vs before/:** byte-equal, 0 differing lines, 29 filters (`.r-core.out:13`). So "the default chain is byte-for-byte
  the old one" holds by this diff.
- **(3) Chrome, forward order** (localhost, then 127.0.0.1, then tiffin.test; a fresh profile; BOTH launch flags printed, `.r-core.out:59`):
  `http://localhost` after the https visit → 400, no upgrade (`.r-core.out:73`); `http://127.0.0.1` after → 400 (`.r-core.out:82`); `http://tiffin.test`
  before → 400 (`.r-core.out:85`), after → `307 · Non-Authoritative-Reason: HSTS`, then `https://tiffin.test/login` 200 (`.r-core.out:94`); the profile's
  TransportSecurity file: 1 entry, `tiffin.test` (`.r-core.out:99`); NetLog TCP connects OFF loopback 0 (`.r-core.out:100`).
- **(3b) REQUIRED (#972) — the order REVERSED** (tiffin.test, then 127.0.0.1, then localhost; a fresh profile; both flags printed,
  `.r-core.out:102`, order `.r-core.out:104`): `tiffin.test` after → `307 · Non-Authoritative-Reason: HSTS` (`.r-core.out:116`); `http://127.0.0.1` after → 400
  (`.r-core.out:128`); `http://localhost` after → 400 (`.r-core.out:140`); TransportSecurity: 1 entry, `tiffin.test` (`.r-core.out:142`); NetLog OFF loopback 0
  (`.r-core.out:143`). **Both orders give the same result**: Chrome recorded the policy for `tiffin.test` and not for `localhost` or `127.0.0.1`.
  The reader `harness/ts40.py` prints "no file" and "reader failed (<class>)" as different words, plant-tested on both (`.r-files.out:7`,
  `.r-files.out:8`). Untrusted (no trust flag): `net::ERR_CERT_AUTHORITY_INVALID` (`.r-core.out:150`), TransportSecurity "no file" (`.r-core.out:152`).
- **(4) units 09 / 13 / 21 — a captures comparison:** **NOT RUN — OWED** (cut last of the non-optional items, as the prompt allows; named here and in the lane's report). The re-takes need each of units 09 / 13 / 21's own receipts on a scratch copy pointed at the new tree, with listeners in those units' own port bands (which this lane's guard counts as a HIT for its own verify runs), and the machine's load from other lanes' renders held this lane's load gate twice. What stands instead, measured: the default run's chain line is byte-equal to before/'s (2d), and the web jar's libraries are equal with `application-tls.yaml` its only added class-path entry (the jar line of the build capture, cited at the top). Expected when run: 0 differing lines vs before/ (the default run reads no profile file) — a prediction, not a measurement. RED #970's `git grep` was re-run (research `grep970.txt`).
- **(5) S10.23 and the carried Tomcat entry.** The dated advisory read of 2026-12-08 (`_research/advisory-2026-12-08/advisory/advisory-read-2026-12-08.txt`,
  fetched 2026-12-07T23:28:42Z) stands until 2026-12-16; this run (2026-12-09) is before 12-14, so no new read. `tom40.sh` re-read the carried
  entry OFFLINE by artifact: the page is the standing read's (`.r-files.out:11`); Tomcat 11.0.29 → 1 range, CVE-2026-133325 (`.r-files.out:16`); control
  11.0.27 → 10 (`.r-files.out:17`); a PLANT page → 2 (`.r-files.out:21`): the reader can fail. The entry is a cluster feature ("Cluster TLS-PSK configured to use
  TLS 1.3 does not validate peer"); the web jar holds 0 cluster entries (`.r-files.out:27`). **CVE-2026-133325 is CARRIED and named — never "no known
  vulnerabilities".**
- **(6) the `tls/` line in `.gitignore`, with its plant** (`gi40.sh`, scratch repositories, never D): with the line, 0 status lines under
  `tls/` or `secrets/` in the repository (`.r-files.out:2`) and with the folder as its own repository (`.r-files.out:4`); the PLANT (before/'s
  `.gitignore`, no `tls/` line, the folder alone) shows `tls/cert.pem` and `tls/tiffinbox.p12` (`.r-files.out:5`). **A finding:** in THIS
  repository the root `.gitignore` already ignores `c10-*/**/*.p12` (and `.pem`, `.key`, `.jks`, `.der`), so the plant inside the repository
  shows nothing either way; the folder's own line is what protects a reader who copies `c10-tiffinbox` out.
- **(7) the scan.** The fixed `scan.sh` (= `../_research/s6b-probe-2026-12-09/scripts/scan.sh`, cmp-equal) found a planted value WITHOUT a
  final newline (HIT, exit 1) before its CLEAN was trusted (research `scanplant.txt`); over the shipped captures + this README: `.r-scan.out:7`.
  The secrets-v4 shape gate with S4-a v2 and the hand rules over the captures + README: research `gate40.txt` (its plant FAILS it).
- **OPTIONAL T3 / R2: not run.** The script says only what the probe's captures say, cited as the probe's (`u40b-r1:89-98`, `u40c-r8..r9`).

## Notes for the script writer

- **Hook (curl, on the profile; control = ONE flag, `--cacert`):** "The same jar with the profile tls: curl without the certificate stops —
  exit sixty, self-signed. Give curl this run's certificate: two hundred, over HTTP/2." (`.r-core.out:45`, `.r-core.out:46`.) The default run stays plain
  (T0: `.r-core.out:6`, `.r-core.out:7`). **Browser alternative** — (3b) held in both orders, so it may be offered, with BOTH launch flags named on
  screen (one trusts this key; one maps the name `tiffin.test` to this machine): "In this run, Chrome — told to trust this key — upgraded the
  named host by itself: three-oh-seven, HSTS. For localhost, it recorded nothing." (`.r-core.out:94` vs `.r-core.out:73`; reversed: `.r-core.out:116`, `.r-core.out:140`.)
- `promise` — C6 U30's LIVE line (C10-6): **PAID** — HTTP/2 over TLS on TiffinBox's own profile, curl's `%{http_version}` = 2 (`.r-core.out:46`),
  the JDK client 200 HTTP_2 (`.r-core.out:54`), ×3.
- `keystore` — `keytool` PKCS12 per machine, never committed (`.gitignore` `tls/`, `.r-build.out:14`); the password a config-tree file
  `secrets/spring/ssl/bundle/jks/tiffinbox/keystore/password`. `-validity` is a `keytool` argument: a VALUE, never spoken.
- `plain` — T0: the default run never asks (R.158 kept): no profile → http, 200 HTTP/1.1; https to it → exit 35 (`.r-core.out:7`).
- `stops` — T1: the profile without the file stops. Boot's and Tomcat's words, in the log's own order ×3 (`.r-core.out:20`); an arrow or "then"
  may show that order AS THE STACK TRACE PRINTED IT (outermost first) — not as "first this happened, then that". Failure receipt: `Error
  creating SSLContext` · `Unable to start embedded Tomcat server`.
- `trust` — exit 60 / `--cacert` 200 / `-k` 200; the JDK's PKIX failure and the one-certificate trust (`.r-core.out:53`, `.r-core.out:54`).
- `h2` — no flag → 2; `--http1.1` → 1.1 (`.r-core.out:48`).
- `secure` — over https Tomcat marks the session cookie `Secure` by itself (`.r-core.out:51`, no key anywhere); T0S shows the key on a PLAIN start
  marks it over http too (`.r-core.out:16`). **No line says the `secure` key is what makes the cookie Secure; TiffinBox ships no such key.**
- `hsts` — the server writes `strict-transport-security` on both hosts read (`.r-core.out:49`, `.r-core.out:50`); "in this run, with these two flags,
  Chrome recorded it for the named host `tiffin.test` and not for localhost or 127.0.0.1" — in BOTH visiting orders (`.r-core.out:99`, `.r-core.out:142`).
  Never "never". `max-age=31536000` is a VALUE (S6.e): never spoken, never on a panel as a duration.
- `redirect` — `redirectToHttps` needs another connector (Java) + a port map, or it answers 500: TiffinBox ships neither (the probe's R2,
  `u40b-r1:94-97`; the 500 is S6§9's).
- `pinning` — discussed, not built.
- `cve` — CVE-2026-133325 named: a cluster TLS-PSK entry; TiffinBox configures no cluster, its jar holds 0 cluster entries (`.r-files.out:27`).
- `pays` — C10-6 PAID; C10-4 "Secure decided: automatic on a secure request (measured)"; C6 S6 carried (R.158 re-measured: T1 / T0).
- **Numbers (each printed by a shipped command):** 200 / HTTP/1.1, exit 35, exit 60, 200 / `http_version=2`, 1.1, 400, 307, 29 filters
  (`.r-core.out:13`), 7 cause lines (`.r-core.out:20`), 1 TransportSecurity entry, NetLog OFF loopback 0 in 3 of 3 Chrome blocks, Tomcat 1 / 10 / 2.
- **Whose words:** `This combination of host and port requires TLS.` — Tomcat's (its 400 body); `Error creating SSLContext` — Tomcat's
  (`IllegalArgumentException` in the cause chain); `Unable to start embedded Tomcat server` — Spring Boot's `WebServerException`; `Failed to
  start bean 'webServerStartStop'` — Spring Framework's `ApplicationContextException`; `self signed certificate` — curl's (LibreSSL); `PKIX path
  building failed` — the JDK's; `Non-Authoritative-Reason: HSTS` and `net::ERR_CERT_AUTHORITY_INVALID` — Chrome's.
- **Labels and masks:** TiffinBox = `after/` (default run and `tls` profile) or `before/`; every cookie value, session id, key hash,
  certificate fingerprint and serial masked by shape; ports masked; the keystore password never appears.
- **Exercise card (24 words, `wc -w`):** "Started with the profile tls, TiffinBox stops with Error creating SSLContext. Make it start over HTTPS
  without writing the password into any YAML file." `exercise/check.sh` (bash AND `zsh -f`): broken (nothing placed) FAIL (`.r-exercise.out:2`);
  solution (the config-tree file) PASS — https, `--cacert` 200 h2, the value in no resources file nor the README, no password argument, `env -i`
  (`.r-exercise.out:3`); wrong answer (a) the classic key's path → REFUSED BY NAME "the bundle reads its own key" (`.r-exercise.out:4`); wrong answer (b)
  the password in `application.yaml` → REFUSED BY NAME "the password is in a YAML file", no JVM needed (`.r-exercise.out:5`); a planted broken route
  (the right path, a wrong value) → FAIL (`.r-exercise.out:6`). zsh -f: the same five (`.r-exercise.out:7`).
- **Things the script writer must NOT say:** that the `secure` key makes the cookie Secure (or that TiffinBox sets it); that Chrome "never"
  records HSTS for localhost, or why (Chrome's source is unread); anything about Chrome's own trust store (the macOS keychain — UNMEASURED);
  `max-age` or `-validity` as a span of time; that `redirectToHttps` is shipped; that pinning is built; "no known vulnerabilities"; the cause
  lines as a sequence of events in time.

## UNMEASURED (the brief's unit 40 bullet, minus what this lane measured)

Chrome under its own trust store (the macOS keychain — an install, not an agent's act) · why Chrome keeps no HSTS for `localhost` /
`127.0.0.1` (no Chrome source read; RFC 6797 §8.1.1 not read) · the protocol Chrome negotiated (curl and the JDK measured h2) · the `tls`
profile together with `dev` / `oauth2` / `ldap` · T3 (classic keys) and R2 (`redirectToHttps`) on today's tree (the probe's only) · the
`secure` key behind a TLS-terminating proxy (no proxy run) · units 09 / 13 / 21's Chrome captures on the new tree (BLOCK (4), OWED)

## Stale / owed elsewhere

ev39's list (its README's "stale / owed elsewhere", carried) · #982 (`u40c-r1:92`'s note "retaken as u40c-r4"; the notes say r5..r7; the
captures stay as filed) · RED #970's pins, re-run by `git grep` (research `grep970.txt`): header names in checks: `c10-unit02/harness/chk02.py:137` (a ≥ 6 count of moved lines), `c10-unit03/harness/chk03.py:219` (the API's header line), and cookie / header lines in units 09 / 14 / 36 / 37 / 39's own checks - each reads its own after/, which this commit does not touch; 82 receipts / harness files compare their unit's after/ with `../c10-tiffinbox` byte for byte (each reads "no" on the new anchor: the class RED #970 named, not a behaviour change); no check pins a "(http)" Tomcat line or an `http_version`; `application-tls` / `tls/` named nowhere before this unit · BLOCK (4): units 09 / 13 / 21's Chrome captures re-taken on the new tree (also owed from ev39)
