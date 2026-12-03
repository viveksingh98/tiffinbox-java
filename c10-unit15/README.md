# Course 10 · Unit 15 — SAML 2.0 Service Provider

Asha signs in with her company's identity provider — the app never sees her password, only a signed statement it checks.

**What this unit is.** `saml-sp/` is **a small separate app that stands in for TiffinBox's SAML side**: a Spring Boot 4.1.3 service
provider using Spring Security 7.1.3's SAML module. **TiffinBox's own code does not change in this unit** — `../c10-tiffinbox` is
byte-identical to unit 14's `after/` (the receipts print both tree hashes and `git grep -i 'opensaml|saml2' -- c10-tiffinbox` = 0 lines).
The identity provider is **Keycloak 26.8.2 in a container, by digest, on 127.0.0.1 only** — a local test IdP; a company runs its own.

**Keys.** The SP's RSA key pair is **generated at start by the harness** (`openssl`, 3072 bit, into `.harness/run/secrets/sp/`, mode 600)
and **never committed**; Keycloak's admin and Asha's passwords are generated per run the same way. Everything under `.harness/` is
git-ignored and deleted when `receipts.sh` exits. No capture holds a key, a certificate body, a signature value, a password, a cookie
or a raw SAML message — every capture is statuses, counts and names (`harness/scan15.py` scans for this run's values before anything
is published, 7 plants).

## Run it

```
./receipts.sh            # every capture, each checked by harness/chk15.py, compared with receipts.md5
./receipts.sh exercise   # the exercise alone
```
Needs: JDK 25, Maven, Docker (OrbStack's socket), Google Chrome, the course's seed repository
(`spring-security-complete/_research/m2-seed-c10-s2b`, or `C10_SEED=…`). Ports: 21540 the SP · 21545 Keycloak · 21547 Chrome's
DevTools · 21548 the loopback stand-ins · 21549 never bound (sealed Chrome's proxy).

To try the SP by hand: start Keycloak with `U15_SECRETS=<a 700 folder holding sp/sp-key.pem + sp/sp-cert.pem> DOCKER_HOST=… harness/kc15.sh start`,
then `SP_SECRETS=<that folder>/sp java -jar saml-sp/target/saml-sp-1.jar` and open http://127.0.0.1:21540/.
**The tests** (`saml-sp/src/test/java/…/SamlSpIT.java`, `RemedyIT.java`) are `*IT` tests run by `mvn verify` — they need Keycloak up and
`U15_SECRETS` / `SP_SECRETS` set; `mvn package` does not run them.

## Where OpenSAML comes from — and the override

`saml-sp/pom.xml` names **the publisher's repository** (`https://build.shibboleth.net/maven/releases/`) — OpenSAML is not on Maven
Central. `saml-sp/.mvn/maven.config` turns on Resolver's **groupId filter** (that repository may serve only `org.opensaml` and
`net.shibboleth`) and **trusted checksums** (`originAware=false`; the 37 SHA-256 pins in `.mvn/checksums/checksums.sha256`), with the
basedirs written **`${session.rootDirectory}/.mvn/…`** — the form measured to load them (capture `repo`: "Loaded 37 trusted checksums
from <unit>/saml-sp/.mvn/checksums/checksums.sha256"). A **relative** basedir (`.mvn/checksums`) loads nothing and the build still
succeeds — capture `plants`, P3.

**The override.** Spring Security 7.1.3's SAML module declares OpenSAML **5.2.3**; the two `dependencyManagement` lines in the pom move
it to **5.3.0**. Why: OpenSAML 5.2.3's published files are signed with SHA-1 by a key that no verified release tag vouches for — this
course does not install them; OpenSAML 5.3.0's 37 files verify (SHA-512 signatures by a key that signed an OpenSAML release tag on
Codeberg — `spring-security-complete/_research/shibboleth-act2-2026-12-03/verify.txt`, a one-time act of 2026-12-03 whose `.asc`
files could not be filed and are never re-fetched). Capture `repo`: every OpenSAML node of the dependency tree is 5.3.0, 13 OpenSAML
jars on the class path, 0 downloads, the pin check (`harness/pincount.sh`, names compared, not only counts) PASS. Capture `plants`, P1:
without the two lines the offline build fails asking for `org.opensaml:opensaml-saml-api:jar:5.2.3`. Capture `sp`: on 5.3.0 the app
starts with **one** warning — `DEPRECATED: Java class method 'SAML20AssertionValidator constructor'` — and Spring Security 7.1.3's own
classes are what call that constructor (javap, BLUE U15). 5.2.3 was never run here, so "new in 5.3.0" is not claimed.

**Online, a version with no pin is NOT stopped by the checksum file** (`failIfMissing` is off): capture `nopin`, on loopback stand-ins
— N1 asks an unpinned version → BUILD SUCCESS; `pincount.sh` FAILs naming the 2 unpinned files while the counts are equal (39 = 39);
C1 pinned, right bytes → SUCCESS / PASS; C2 pinned, different bytes → "trusted checksum mismatch". The pin check is a manual step you
run yourself, not part of `mvn`.

**Tomcat** is pinned **11.0.29** like the anchor (`<tomcat.version>`; Boot 4.1.3 alone manages 11.0.27) — capture `repo` / `sp`.

## The flow, and what the SP checks (capture `tests` = the harness's tests' own lines; capture `sp` = sealed Chrome)

- **metadata**: `GET /saml2/service-provider-metadata/keycloak` → 200, one signing key, the ACS bound to HTTP-POST.
- **request**: the SP answers `/` with an auto-submit form carrying an AuthnRequest with **one enveloped rsa-sha256 signature**
  (SignatureValue 512 base64 characters). **The IdP requires that signature:** stripped → Keycloak answers **400 "Invalid requester"**;
  the signed request gets the sign-in form (test `h_…`).
- **login** (sealed Chrome, fresh profile, every host but 127.0.0.1 unresolvable, proxy on the never-bound 21549): `/` → the IdP's page
  "Sign in to tiffinbox" → the form posts the password **to the IdP, 127.0.0.1:21545** → back at the SP signed in. NetLog: **0 TCP
  connections off loopback**; Chrome **attempted 7 URLs on 6 Google hosts** (sign-in leak check, autofill …) — sent nowhere only because
  of the seal; an unsealed browser would have sent them.
- **assertion** (read to shape): issuer the IdP, **2 signatures**, NameID `asha` (format unspecified), Audience = this SP,
  AuthnStatement with a SessionIndex, **InResponseTo = the request's ID**; 8,556 base64 characters → 6,415 bytes.
- **principal**: `Saml2AssertionAuthentication`, authorities `FACTOR_SAML_RESPONSE` + `ROLE_USER`, attribute `email`,
  `sessionIndexes=1`, `relyingParty=null` (the registration id is not carried on this principal).
- **checks — each test puts the case beside its control; every response is Keycloak's own, signed by Keycloak, nothing forged:**
  - a response to **another request** (session A's), posted with session B → `/login?error`, "The InResponseTo attribute [<id>] does not
    match the ID of the authentication request"; the same bytes with session A → signed in (`b_…`);
  - a solicited response posted in a session that **saved no request** → `/login?error`, "… but no saved authentication request was
    found"; in its own session → signed in (`c_…`);
  - Keycloak's response for **another service provider** (its second SAML client, Audience `urn:c10u15:another-sp`) → `/login?error`,
    "None of the audiences within Assertion … matched"; the response for this SP → signed in (`d_…`);
  - **tamper**: NameID `asha` → `ravi` inside the signed assertion → `/login?error`, "Invalid signature for object [<id>]"; an untouched
    response → signed in (`e_…`).
- **The hazards — what the defaults accept (measured, said as hazards):**
  - an **unsolicited** (IdP-initiated) response, no InResponseTo → **accepted**, and **the same response posted again with a new session
    → accepted again** — nothing binds it to a request, nothing remembers it (`f_…`);
  - a response **without an AuthnStatement** (switched off at the IdP) → still signed in, `sessionIndexes=0` (`g_…`, control 1). The
    course does not show a fix for this one.
  - **The remedy, measured** (`sp.require-in-response-to=true`, off by default — `SpApplication.java`, a response validator on top of
    the defaults): the unsolicited response and its replay → `/login?error`, "unsolicited response refused: no InResponseTo"; the
    SP-initiated walk still signs in (`RemedyIT`).
- **plants** (capture `plants`): P1 no override → the offline build fails asking 5.2.3 · P2 one pin removed → `pincount.sh` FAIL naming
  it · P3 a relative basedir → nothing loaded, BUILD SUCCESS · P4 the remedy forced on for `SamlSpIT` → exactly the two tests that
  rest on the default go red (`d_…` whose control is an unsolicited response, and `f_…`).

## The exercise (`exercise/`, capture `exercise`)
> The build takes OpenSAML from whichever repository answers. Make it stop when OpenSAML's bytes differ from the pinned checksum.

Shipped broken (the groupId filter alone: different bytes from "Central" → BUILD SUCCESS → the check FAILs); `solution/` (filter +
trusted checksums, `originAware=false`, OpenSAML pins) → PASS; refused by name: origin-aware pins (Central's bytes → SUCCESS),
`failIfMissing` with only OpenSAML's pins (the right bytes FAIL on Maven's own tool POMs), a relative basedir (nothing loaded). Run in
bash and under `zsh -f`. The check asserts "Loaded 2 trusted checksums" — the exercise project's own two pin lines.

## The captures and the runs of record

Six captures, each `.r-NAME.out` (masked body; md5 in `receipts.md5`) beside `.r-NAME.run` (the same body under its run header:
`date -u`, the shell, and the sha256 prefix of that run's SP certificate — a per-run value's hash, never the value). The three runs of
record (bash 3.2 `publish`, bash 5.3, a sealed copy in a path with a space) have **md5-equal bodies** — a stated result: every line is a
status, count or name, and the run headers differ.

| capture | what it shows |
|---|---|
| `repo` | the offline build: filter + 37 pins loaded, 0 downloads, tree all 5.3.0, 13 OpenSAML jars, Tomcat 11.0.29, pin check PASS |
| `tests` | 9 tests green (SamlSpIT 8, RemedyIT 1) and each test's shape lines |
| `sp` | the SP from its jar (Tomcat 11.0.29, the one deprecation warning), sealed Chrome's walk, NetLog counts |
| `plants` | P1-P4 |
| `exercise` | broken / solution / three refused, bash + zsh -f |
| `nopin` | N1 / C1 / C2 on loopback stand-ins |

Not re-measured here (filed, ×1): Keycloak's own outbound sockets (0 TCP / 0 UDP with two counted plants) and its memory — the re-probe's
`spring-security-complete/_research/u15-reprobe-2026-12-03/idp/`. Not measured anywhere (carried): replay of a solicited response inside
its own session after use; a remedy that requires an AuthnStatement; Chrome with the leak-check / autofill features disabled; where
Resolver looks for a relative basedir.

## Notes for the script writer
- **The aloud sentence (AMENDMENT 7) stands as written** against this unit's captures: built 2026-12-03 (the files signed 2026-12-02,
  the day before — `verify.txt`); `sp` shows exactly ONE warning at start-up and it is the deprecation; Spring Security 7.1.3's module
  names 5.2.3. The dated check of 2026-12-03 (`spring-security-complete/_research/ev15-2026-12-03/reads/`): the newest Spring Security,
  **7.2.0** (Central, 2026-11-19), also names OpenSAML **5.2.3** — no release names a verifying OpenSAML, so the override stays. If the
  script says "the newest Spring Security still asks for 5.2.3", that is the capture.
- The tests exist now (9, written and owned by this unit's evidence lane); "tests" may be said of `SamlSpIT` / `RemedyIT` only.
- The tamper refusal's reason, as the provider logs it, is "Invalid signature for object [<id>]" (the brief quoted "Verification
  failed for URI #<id>", a lower-level line of the re-probe's log; both say the signature no longer verifies — show the one in `tests`).
- The exercise's check says "Loaded 2 trusted checksums" (its project has two pins), not 37 — 37 is the SP's own count (`repo`).
- Keycloak's 0-outbound / memory figures are the re-probe's ×1 window, not re-measured here.
