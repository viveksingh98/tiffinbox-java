# c10-unit14 — *Spring LDAP and Directory Authentication*

Course 10, Section 2's sixth anchor change: with the `ldap` profile, TiffinBox signs people in against a **directory** — the directory
is the user store, and its groups become authorities. **Whose half is whose:** the directory sign-in is Spring Security 7.1.3's LDAP
module (`spring-security-ldap` with `spring-ldap-core`): the context source, `LdapBindAuthenticationManagerFactory`, the group lookup
(`DefaultLdapAuthoritiesPopulator`); TiffinBox gives it the directory's URL (`tiffinbox.ldap.url`), the people's DN pattern
(`uid={0},ou=people`), where the groups are (`ou=groups`, `(member={0})`, no prefix, upper-cased) and one line in its chain. TiffinBox's
own users table is untouched, and the default run (no profile) has no directory at all.
On screen: **"an in-memory test directory in a container — UnboundID's, the library Boot uses for its embedded one; a company runs a real
directory."** The library's POM names its publisher, **Ping Identity Corporation**, and offers it under four licences (Apache License 2,
GPLv2, LGPLv2.1, the UnboundID LDAP SDK Free Use License); this course uses it under **Apache 2**, the one of the four it chooses.
`before/` is a frozen copy of `../c10-unit13/after` (unit 13's tree, 149 files `a6f64ae9…`); `after/` is `../c10-tiffinbox` after this
unit (152 files `d280af97…`). Every number below is printed by `./receipts.sh` into a `.r-*.out` capture (git-ignored, re-made by every
run; `receipts.md5` pins their md5s; the evidence run filed copies under `spring-security-complete/_research/ev14-2026-12-02/logs/`,
the receipts fix of 2026-12-03 — the checkbox counted whatever its quotes — under `…/_research/ev14-fix-2026-12-03/logs/`);
the capture's name is in brackets. **No directory password, no LDIF line with a password or a hash, no code, cookie, session id or CSRF
value appears anywhere** — the LDIF and the directory's passwords are generated per run into the run's `secrets/ldap/` (600) and deleted.

## The anchor change [`tests`]

BLUE C10-S2's five-file edit set (`spring-security-complete/_research/s2-blue-2026-12-01/trees/u14-vs-u11b.diff`) was measured on unit
11's tree; on unit 13's its one `TiffinBoxSecurity` hunk fails (the chain's parameter list now ends with unit 13's passkey origin). It was
placed by hand — the `directory` parameter after `passkeyOrigin`, its two lines before `http.authorizeHttpRequests` — and nothing else
changed; the result is filed as `_research/ev14-2026-12-02/trees/u14-vs-u13after.diff` (**5 files, +146 / −1**, BLUE's count).
Re-measured before anything else, offline: web **124** / client **6** three times, unit 13's tree 119 / 6, 0 downloads
(`_research/ev14-2026-12-02/remeasure/`).

| file | | lines |
|---|---|---|
| `tiffinbox-web/pom.xml` | changed | +12: `spring-security-ldap` (no `<version>`: Boot manages it) **without Boot's LDAP starter**; `unboundid-ldapsdk` `<scope>test</scope>` |
| `TiffinBoxDirectory.java` | new | +34: `@Profile("ldap")` — a `DefaultSpringSecurityContextSource` on `tiffinbox.ldap.url`, the `directorySignIn` bind manager, the groups |
| `TiffinBoxSecurity.java` | changed | +4 / −1: `ObjectProvider<AuthenticationManager> directory` (qualifier `directorySignIn`); `directory.ifAvailable(http::authenticationManager)` |
| `DirectoryLoginTest.java` | new | +75: an in-memory directory in the test JVM; Asha's directory password is her table password reversed, so a 200 proves the directory answered |
| `NoDirectoryByDefaultTest.java` | new | +21: the default run has no LDAP context source |

**Tests** (`mvn -o clean package`, failures recorded): `before/` 119 / 0 + 6 / 0 · `after/` **124 / 0 + 6 / 0** (DirectoryLoginTest 4,
NoDirectoryByDefaultTest 1) · **pcompare** (BLUE's plant: password comparison with the delegating encoder — the exercise's broken state)
**4 red**, every `DirectoryLoginTest` test answered 500 · **pstarter** (BLUE's plant: Boot's LDAP starter added) **1 red**:
`NoDirectoryByDefaultTest` finds `["ldapContextSource"]` in the default run · **pnowiring** (the `AuthenticationManager` bean alone, no
`http.authenticationManager(...)`) **2 red**: the table answered — Asha's table password 200, her directory password 401 (S10.41: a suite
that passes both ways is not evidence; the test that tells them apart is the one whose Asha has two different passwords). `verify` on
`after/`: **124 · 14 ITs · 6**, the ITs on 127.0.0.1:21890-21894, volumes 315 → 315, images 10 → 10. The committed OpenAPI document is
byte-equal and its drift guard green on all five trees. R.605's grep: 0 test lines disable or ignore CSRF. No migration (Flyway's last V
stays 8). No hash, `{noop}` value or LDIF `userPassword` value in `after/` or in this unit, and no LDIF file at all (the grep self-tested
with planted lines; the checkers, which carry planted shapes, left out of the unit's grep and gated by the secrets scan instead). S10.38:
an LDIF under a run's `secrets/` is git-ignored; the same name outside `secrets/` (`c10-tiffinbox/ldap/users.ldif`) is not — so the
receipts never write one there.

**The boot jar's `BOOT-INF/lib`: 175 → 177.** Joined: `spring-ldap-core-4.1.3.jar`, `spring-security-ldap-7.1.3.jar`; none left;
**unboundid is not in it** (test scope); 0 BouncyCastle. With Boot's starter (pstarter) it is 178: + `spring-boot-ldap-4.1.3.jar`, the
LDAP auto-configuration.

## The directory [`directory`] — UnboundID in `eclipse-temurin:25-jre`, 127.0.0.1:21535

- **server** — `harness/ldap/C10u14Ldap.java`: UnboundID's `InMemoryDirectoryServer` (unboundid-ldapsdk 7.0.6, Boot-managed, from the
  seed) run inside `eclipse-temurin@sha256:fcd7fd7b387f…` — an image already on this Mac, `--pull never` — as `c10u14-dclear` /
  `c10u14-dbcrypt`, published on **127.0.0.1:21535 only**, two read-only mounts (the server's class + the jar; the run's LDIF folder).
  "LDAP listening on 1389 · **entries 7** · base `dc=tiffinbox,dc=local` · **groups 2** · people 2" (people Asha, Ravi; groups
  `cn=owner` = Asha, `cn=customer` = Ravi). The server prints each operation by its kind — a bind's DN and result, a search's base and
  filter, a compare's attribute — never a password. Memory (one `docker stats` sample per container after its walk, a per-run figure,
  never a capture line): **79.9–152.8 MiB** across the three runs of record (six samples, one per container
  per run; either container measured near 80 MiB in one run and near 152 MiB in another). Removed with `rm -fv`: 0 `c10u14-*` left, volumes 315 → 315, images 10 → 10.
- **bind** — `after/`'s jar, `--spring.profiles.active=ldap`, the clear store, HTTP Basic: Asha (the directory's password) → `/probe/whoami`
  200 **`[FACTOR_PASSWORD,OWNER]`**, principal `LdapUserDetailsImpl`; `/revenue` 200 · Ravi → `/revenue` **403**, whoami 200
  `[CUSTOMER,FACTOR_PASSWORD]` · Asha with a wrong password → **401** · **Asha with her TABLE password → 401** (the directory answered,
  not the table). The directory's log for those six requests: Asha 2 binds `success` + 2 `invalid credentials`, Ravi 2 `success`, and a
  group search `(member=uid=…)` under `ou=groups` after each success.
- **groups** — `cn=owner` → `OWNER`, `cn=customer` → `CUSTOMER` (no prefix, upper-cased): the authority TiffinBox's rules already name.
- **actuator (RED #168)** — a FORM sign-in as Asha with the directory's password → 302 `/`; whoami `[FACTOR_PASSWORD,OWNER]`,
  `LdapUserDetailsImpl`. `GET /actuator/prometheus` → 302 to
  **`http://127.0.0.1:<port>/login/totp?factor.type=totp&factor.reason=missing`**: an LDAP sign-in carries `FACTOR_PASSWORD`, so only
  the code is missing; the code page answers 200; unit 12's code (`scripts/TotpCode.java`, from the config tree's secret for `asha` — the
  directory's Asha has the same name) → 302 back to the Actuator → **200**, `# TYPE` present; whoami
  `[FACTOR_PASSWORD,FACTOR_TOTP,OWNER]`, still `LdapUserDetailsImpl`.
- **offered** — what else the sign-in page offers under the profile, measured: the page is the default run's page byte for byte once
  the CSRF values are masked (2290 bytes), still with the remember-me checkbox (`<input type='checkbox' name='remember-me'/>`, single
  quotes), the one-time-code form and the passkey button. **Remember-me:** a sign-in
  with the field ticked DOES set a `remember-me` cookie, but a new client with only that cookie gets **401** — TiffinBox's log: "Remember-me
  cookie accepted", then `ProviderNotFoundException: No AuthenticationProvider found for RememberMeAuthenticationToken` and the cookie
  cancelled: the directory's `AuthenticationManager` has no remember-me provider. **The one-time code:** `POST /ott/generate` → 302
  `/login/ott`, and a code IS delivered (read by unit 11's receipt-only route, profile `receipt`, OWNER only — 36 characters, UUID shape,
  never printed); submitted by a new client → 302 **`/login?error`**, 401 — TiffinBox's log (the filter at TRACE):
  `OneTimeTokenAuthenticationFilter: Failed to process authentication request … ProviderNotFoundException: No AuthenticationProvider found
  for …OneTimeTokenAuthenticationToken`: the manager `http.authenticationManager(...)` sets is the
  directory's alone. So "remember-me and the one-time code are not offered" is true in effect, by the same cause — both still show a way in
  (the checkbox is on the page and the cookie is set; the form and the code are there), and both end at a manager that only knows the directory. **Passkeys:** the directory-signed-in Asha's `POST /webauthn/register/options` → 200; a passkey sign-in under the profile is not measured.
- **compare** — pcompare's jar on the same clear store: **500 ×5** — `java.lang.IllegalArgumentException: Given that there is no default
  password encoder configured, each password must have a password encoding prefix…` (the delegating encoder meets a `userPassword` with no
  `{id}`: TiffinBox's comparison config, not comparison as such). The directory's log: **no bind at all** — three reads of Asha's entry
  (every attribute, `userPassword` with it) and two of Ravi's. On the **`{bcrypt}` store** (the hash made by Spring Security's delegating
  encoder): **200 / 200 / 403 / 200 / 401**, still no bind; the wrong password falls through to one LDAP `COMPARE` on `userPassword`.
- **crossed** — `after/`'s jar (bind) on the `{bcrypt}` store: **401 ×5**; the directory refused all five binds (`invalid credentials`)
  — **this test server compares the bytes it holds**: it never hashes the password a bind sends. A real directory that stores `{SSHA}`
  hashes them and binds (not measured here).
- **seal (S10.60)** — `/proc/net/tcp`, `tcp6`, `udp` and `udp6` read inside each container every ~0.3 s from its start to its removal
  (45–62 samples per container in the runs of record — a per-run count, kept out of the captures): **0 outbound endpoints in
  either container** — TCP and UDP; the rows seen are the listener and the
  inbound connections to 1389. The plant: one TCP and one UDP connection from inside the container to `host.docker.internal:21534` (a
  listener on this Mac's 127.0.0.1 for a few seconds) — **counted, tcp 1 · udp 1**: the sampler can fail.

## Default [`default`] — no profile

`after/`'s jar, Asha with her table password: `/probe/directory` → **0 context sources**, Boot's LDAP auto-configuration **not on the
class path**, `spring-security-ldap` on it, unboundid not; 0 log lines name ldap; `/revenue` 200 (the table). **With Boot's starter**
(pstarter's jar, no directory running): `ldapContextSource:LdapContextSource` built at start — the default run now has a directory client
pointed at nothing; it starts anyway and the table still answers.

## Baselines [`surfaces`] — against `before/`, the DEFAULT run, signed in as Asha with the PASSWORD ONLY

The seven (`b9cdee10…`), the old surface (13 requests), the two pages (`92d92b94…` / `1073b51d…`), Course 9's API surface (`b68ff1b3…` on
21536, 21530, 21532), the Actuator rows and the sign-in page (2290 bytes): **0 moved** — the default run does not move at all.

## The exercise [`exercise`]

"Comparison sign-in answers 500. Make the directory check the password instead." (11 words) — see `exercise/README.md`. Under bash and
`zsh -f`: **broken** (comparison on the clear store) → 500, no bind → FAIL · **solution** (bind) → 200 and the directory's log shows a
successful bind as `uid=Asha` → PASS · **refused by name** (`{noop}` prefixes written into the LDIF, comparison kept) → **200, but no bind
as Asha**: TiffinBox read her password out of the directory and compared it itself → FAIL.

## The gates [`plants`]

`harness/chk14.py` checks every capture, and each check is shown refusing a planted copy. `harness/gate14.py` = secrets gate v4 (unit 14:
no demo value; v4's LDIF `userPassword:` shape) + this unit's two patterns (an LDIF `userPassword` line with any value but a masked one, a
whole bcrypt hash), each planted, plus the run's own directory passwords as run values.

## Measured, and where it differs from the brief

- web **124** (BLUE: 113 on unit 11's tree; the total on unit 13's tree is measured here, not added up).
- The groups are `cn=owner` / `cn=customer` → `OWNER` / `CUSTOMER` (BLUE's set; the brief's `cn=owners` → `OWNERS` was the probe's
  harness). Ravi's 403 is on `/revenue` (the anchor's owner page), not `/owner`.
- Memory **79.9–152.8 MiB** over six samples (the brief's 141.7 MiB was the probe's one sample).
- `BOOT-INF/lib` 175 → **177** (+ `spring-ldap-core`, `spring-security-ldap`; unboundid not in it).
- Under the profile, remember-me and the one-time code are "not offered" only in effect: the page still shows the remember-me
  checkbox, the one-time-code form and the passkey button; the remember-me cookie is set, then refused (no provider, 401); a delivered one-time code is refused the same
  way (`ProviderNotFoundException`, `/login?error`). The cause is one: the manager `http.authenticationManager(directory)` sets knows only the
  directory's provider.
- RED #168: as the brief expected — `FACTOR_PASSWORD` → the code page (exact `Location` above) → unit 12's code → 200.

## Run it

    ./receipts.sh            # every capture, compared with receipts.md5
    ./receipts.sh exercise   # the exercise alone (needs .harness/x/after and .harness/ldapsrv from a full run)

Needs JDK 25 (`/opt/homebrew/opt/openjdk@25`), Maven, OrbStack with `eclipse-temurin:25-jre` by digest already present (never pulled);
Maven offline against a `cp -c` clone of `spring-security-complete/_research/m2-seed-c10-s2` (`.m2-demo/`, git-ignored). Ports
21530-21539 and 21890-21894.
