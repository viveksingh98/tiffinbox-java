# c10-unit13 — *Passkeys and WebAuthn*

Course 10, Section 2's fifth anchor change: TiffinBox accepts **passkeys**. Asha registers one after a password sign-in, then signs in
with it and types no password. **Whose half is whose:** everything passkey-shaped is Spring Security 7.1.3's `webAuthn()` — the
registration page (`/webauthn/register`), the options endpoints, the sign-in button and its script, the verification (on webauthn4j)
and the credential store; TiffinBox gives it three things: a relying-party **name**, a display name and the allowed origin. The walk
runs in a sealed headless Chrome against DevTools' **virtual authenticator — a TEST DEVICE**, never a phone or a security key.
`before/` is a frozen copy of `../c10-unit12/after` (unit 12's tree, 148 files `47866d91…`); `after/` is `../c10-tiffinbox` after this
unit (149 files `a6f64ae9…`). Every number below is printed by `./receipts.sh` into a `.r-*.out` capture (git-ignored, re-made by every
run; `receipts.md5` pins their md5s; the evidence run filed copies under `spring-security-complete/_research/ev13-2026-12-02/logs/`);
the capture's name is in brackets. **No credential id, user handle, public key or challenge appears anywhere** — a credential id is
`<credential>` with its length; nor does a cookie, session id, CSRF value, password, code or key.

## The anchor change [`tests`]

BLUE C10-S2's three-file edit set (`spring-security-complete/_research/s2-blue-2026-12-01/trees/u13-vs-u11b.diff`) was measured on
unit 11's tree; on unit 12's both `TiffinBoxSecurity` hunks fail (the chain's parameter list now ends with `Environment env`, and unit
12's lines sit between `anyRequest()` and `formLogin`). They were placed by hand — the passkey origin's parameter after `env`, the
`.webAuthn(...)` call after `.oneTimeTokenLogin(...)` — and nothing else changed; the result is filed as
`_research/ev13-2026-12-02/trees/u13-vs-u12after.diff` (3 files, +44 / −2, BLUE's count). Re-measured before anything else, offline:
web **119** / client **6** three times, the plant 1 red, unit 12's tree 117 / 6, 0 downloads (`_research/ev13-2026-12-02/remeasure/`).

| file | | lines |
|---|---|---|
| `tiffinbox-web/pom.xml` | changed | +6: `org.springframework.security:spring-security-webauthn`, no `<version>` (Boot manages it) |
| `TiffinBoxSecurity.java` | changed | +5 / −2: `@Value("${tiffinbox.webauthn.origin:http://localhost:8080}") String passkeyOrigin`; `.webAuthn(w -> w.rpName("TiffinBox").rpId("localhost").allowedOrigins(passkeyOrigin))` |
| `PasskeyOptionsTest.java` | new | +33 (6 blank): a signed-in Asha's registration options name `"rp":{"id":"localhost","name":"TiffinBox"}`; anonymous gets none |

**Tests** (`mvn -o clean package`, failures recorded): `before/` 117 / 0 + 6 / 0 · `after/` **119 / 0 + 6 / 0** · **pIP** (BLUE's plant,
`rpId("127.0.0.1")` — the exercise's broken state) **1 red**: `PasskeyOptionsTest.ashasRegistrationOptionsNameTheRelyingPartyLocalhost`,
the rp id read off the options, no browser needed · **pW** (the exercise's refused answer: the IP rpId kept and its origin allowed) 1 red,
the same test. `verify` on `after/`: **119 · 14 ITs · 6**, the ITs on 127.0.0.1:21890-21894, volumes 315 → 315, images 10 → 10. The
committed OpenAPI document is byte-equal and its drift guard green on all four trees: the new routes are filters, not controllers. R.605's
grep: 0 test lines disable or ignore CSRF. No migration (Flyway's last V stays 8); no hash committed.

**The boot jar's `BOOT-INF/lib`: 172 → 175.** Joined: `spring-security-webauthn-7.1.3.jar`, `webauthn4j-core-0.31.10.RELEASE.jar`,
`jackson-dataformat-cbor-3.1.8.jar`; none left; 0 BouncyCastle. **Jackson stays the pin's:** webauthn4j-core's own POM asks for
jackson-databind / jackson-dataformat-cbor **3.2.1**, but Boot 4.1.3 manages `jackson-bom.version` 3.1.8 (and `jackson-2-bom.version`
2.21.8), so the jar carries 3.1.8 — the one new Jackson jar is the CBOR format at 3.1.8.

**Store.** No repository bean and no JDBC store in `src/main`: the credentials live in Spring Security's **in-memory** default — a
restart forgets every passkey (the `store` beat shows it). Spring Security ships the JDBC repositories' DDL in `spring-security-web-7.1.3.jar`
(`user-credentials-schema.sql` + its PostgreSQL twin: `user_credentials`, 14 columns; `user-entities-schema.sql`: `user_entities`, 3
columns) — the **named loser** here: not wired, not measured as a store, no Flyway V9.

## The options and the chain [`options`] — 127.0.0.1:21520, origin `http://localhost:21520`

Spring Security's chain gains five filters (its own DEBUG line): `WebAuthnAuthenticationFilter`, `PublicKeyCredentialCreationOptionsFilter`,
`PublicKeyCredentialRequestOptionsFilter`, `WebAuthnRegistrationFilter`, `DefaultWebAuthnRegistrationPageGeneratingFilter`. A
password-signed-in Asha's `POST /webauthn/register/options` → 200: `rp {"id":"localhost","name":"TiffinBox"}`, user Asha with an id of
43 base64url characters (masked), a challenge of 43 (masked), algorithms −8 / −7 / −257, `residentKey: required`,
`userVerification: preferred`, `attestation: none`, 0 excluded credentials. Anonymous registration options → **400**; anonymous sign-in
options → 200 (`rpId: localhost`, 0 allowed credentials — the passkey is discoverable). `/login/webauthn.js` is Spring Security's own
file (md5-equal to the one in `spring-security-web-7.1.3.jar`). `/actuator/mappings` (opened with the password AND unit 12's code) has
**0** dispatcher rows naming `webauthn` or `/login`: they are filters.

## The browser [`browser`] — sealed Chrome, the virtual authenticator

Chrome headless, a profile of its own, Course 6 U23's flags (dead proxy 127.0.0.1:9, resolver `MAP * ~NOTFOUND`) plus S10.43's
`EXCLUDE localhost` and `--proxy-bypass-list=localhost;127.0.0.1` — WebAuthn needs the NAME `localhost`. The authenticator: DevTools'
WebAuthn domain, ctap2, internal transport, resident keys, user verification simulated.

- **register** — the sign-in page now has a passkey button and loads `/login/webauthn.js`. Asha's password typed → `/`;
  `/probe/whoami` `[FACTOR_PASSWORD,OWNER]`. On `/webauthn/register` a label typed, Register clicked → `?success`, one row, its signature
  count **1**. The authenticator holds **1 credential: resident, rpId `localhost`, signCount 1**, id `<credential>` (44 base64
  characters), user handle 44.
- **signin** — signed out; on the sign-in page the password field stays empty; "Sign in with a passkey" → `POST
  /webauthn/authenticate/options` → `POST /login/webauthn` → the saved request. `/probe/whoami`: **`WebAuthnAuthentication`,
  `[FACTOR_WEBAUTHN,OWNER]`**. **The counter went from one to two** — the device's signCount 2 AND the server's own record (the register
  page's Signature Count) 2. `/revenue` → 200.
- **actuator (RED #168)** — the passkey session's `GET /actuator/prometheus` → 302 to
  **`http://localhost:<port>/login?factor.type=password&factor.type=totp&factor.reason=missing&factor.reason=missing`**: a passkey is
  not the password factor unit 12's rule names, so the Actuator sends her to the sign-in page with BOTH factors missing. To get in: the
  password on that page → the code page → unit 12's code (`scripts/TotpCode.java`) → the Actuator 200, `[FACTOR_PASSWORD,FACTOR_TOTP,OWNER]`
  — the passkey's `FACTOR_WEBAUTHN` is gone from the new authentication.
- **seal** — all **48** requests the page made in this walk (CDP's count, favicon included) went to `localhost:<port>`; Chrome's NetLog: **0 TCP
  connects off loopback** (127.0.0.1 and `[::1]`; port 9 is the dead proxy). Chrome's own requests to vendor hosts die at the dead proxy
  and are counted only in the run's scratch, never voiced (R.611).
- **store** — TiffinBox restarted (a new JVM, the same origin): the device still holds its passkey; "Sign in with a passkey" →
  `/login?error`. The server forgot it.
- **ip** — pIP's jar (rpId `127.0.0.1`), origin and page at `http://127.0.0.1:<port>`: Register → "Registration failed. Call to
  navigator.credentials.create failed: **This is an invalid domain.**", 0 credentials, NetLog 0 off loopback.

## Baselines [`surfaces`] — against `before/`, signed in as Asha with the PASSWORD ONLY

The seven, the old surface (13 requests), the two pages (`92d92b94…` / `1073b51d…`), Course 9's API surface (`b68ff1b3…` on 21526, 21520,
21522) and the Actuator rows: **0 moved**. **The sign-in page moved by exactly 23 added lines and 1 changed** in the capture's rendering (one line per `>`; one of the 23 is the
masked token's tail) (1751 → 2290 bytes): the
`/login/webauthn.js` script tag, the inline `setupLogin(...)` call with the CSRF header (masked `<csrf>`), the "Login with Passkeys"
block with its button, and the password field's `autocomplete="password webauthn"`.

## The exercise [`exercise`]

"Registration fails with 'invalid domain'. Fix the relying party so Asha can register." (13 words) — see `exercise/README.md`. Under
bash and `zsh -f`: **broken** (rpId `127.0.0.1`) → "This is an invalid domain" at 127.0.0.1 (and at localhost "The relying party ID is
not a registrable domain suffix of, nor equal to the current domain"), 0 credentials → FAIL · **solution** (`localhost`) → 1 credential,
rpId localhost → PASS · **refused by name** (the IP rpId kept, its origin added to `allowedOrigins`) → the same "invalid domain", 0
credentials → FAIL: the server's allow-list cannot make an address a relying party.

## The gates [`plants`]

`harness/chk13.py` checks every capture, and each check is shown refusing a planted copy. `harness/gate13.py` = secrets gate v4 (unit 13:
no demo value) + **this unit's own WebAuthn shapes** — v4 knows a credential id only after `credentialId=` / `rawId`; a bare one, a
challenge or a user handle in JSON are refused by `gate13.py`'s patterns, each planted once (a v4 revision item). The walk writes the
credential id and user handle to 600 files under the run's `secrets/` so the gate also refuses them as run values; deleted at exit.

## Measured, and where it differs from the brief

- web **119** (BLUE: 110 on unit 11's tree — +2 on every base; the total on unit 12's tree is measured here, not added up).
- Requests in the walk: **48**, all to localhost — this walk's own (register, sign-in, the Actuator, the code step); the brief's "33" was the probe's shorter walk.
- RED #168's Location names BOTH missing factors (`factor.type=password&factor.type=totp`), not the password alone.
- Anonymous registration options with a CSRF token → 400 (the test's tokenless call → 401/403).
- `BOOT-INF/lib` 172 → 175 (+ `jackson-dataformat-cbor-3.1.8`, the brief named webauthn4j only).

## Run it

    ./receipts.sh            # every capture, compared with receipts.md5
    ./receipts.sh exercise   # the exercise alone (needs .harness/x/after from a full run)

Needs JDK 25 (`/opt/homebrew/opt/openjdk@25`), Maven, Google Chrome, node, OrbStack for `verify`; Maven offline against a `cp -c` clone
of `spring-security-complete/_research/m2-seed-c10-s2` (`.m2-demo/`, git-ignored). Ports 21520-21529 and 21890-21894.
