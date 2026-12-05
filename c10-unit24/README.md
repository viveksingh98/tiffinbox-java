# Course 10 · Unit 24 — JWT, Fully Decoded

**Harness unit, no anchor change** (⚑S4B-3). `before/` and `after/` point at `../c10-unit23/after` — the same tree as `../c10-tiffinbox`
(checked every run: `.r-sweep.out:5`). No TiffinBox JVM, no Maven build. What runs: **Keycloak 26.8.2** (`keycloak/keycloak@sha256:7e66a96e…`,
already on this Mac, `--pull never`, `127.0.0.1:21740` only, container `c10s4b-u24-kc`, removed with its volumes at the end of every run) with
a realm `tiffinbox` made by one admin POST that holds **one client, `tiffinbox-batch` (service account only), and no user** (`.r-kc.out:9`);
curl asks it for **client_credentials** tokens; and a **harness decoder**, `harness/Decode24.java` — Spring Security 7.1.3's
`NimbusJwtDecoder` over the seed's jars (`harness/cp24.py`: every version read off the pinned poms), started with java's source launcher.
**It is never TiffinBox's decoder** (R.696): TiffinBox gets a resource server only in unit 25.

```
./receipts.sh            # every capture, checked, compared with receipts.md5 (exit 0 only when all equal)
./receipts.sh publish    # the same, then receipts.md5 AND the slide's material (.r-24.show, 24-show.txt) from THIS run (first run of record only)
```

## What each file is
- `receipts.sh` — the runs of record (bash 3.2 and 5.3; interrupt-safe trap; the S10.10 guard — runners, foreign containers, the 20400-21999
  band, the 1-minute load < 8 — before Keycloak and before every JVM; images / volumes counted before = after).
- `harness/s4b_show.py` — **the rule `s4b-show` (⚑S4B-1 as decided by BLUE) by hand**, its five conditions + `selftest` (plants, knock-outs,
  near misses); `harness/scan24.py` — S4-a v2 (`s4a_v2.py`, `cmp`-equal to `c10-unit23/harness/s4a_v2.py`) + `s4b-show` over every file.
- `harness/lib24.sh` (Keycloak, realm, the batch client's flags read back, removal + "the issuer is gone"), `walk24.sh` (the walk; the wrong
  solution), `forge24.py` (the probe's `forge.py`: the variants), `jshape24.py` (shapes only), `Decode24.java` (the two decoders, whose words,
  the accepted algorithm set by reflection), `strings24.py` (the jar reads), `show24.py` (the slide's material), `chk24.py` (43 checks, each red
  on its own plant — `.r-plants.out`; `numbers`), `mask24.py`, `cp24.py`.
- `24-show.txt` + `.r-24.show` — **the ONLY token material in this repository** (see below). `exercise/` — broken / solution / refused by name.
- `.r-NAME.out` (masked, md5-equal across the three runs), `.r-NAME.run` (with the S10.65 header), `.r-scan.txt`, `receipts.md5`.

## The token on screen — why it is safe to publish (⚑S4B-1)
`24-show.txt` holds, from run of record 1 only: `tiffinbox-batch`'s access token (1-genuine) whole, its decoded header and payload (17 claims),
2-sig8 (8 signature characters marked), 4-none and 5-hs256 whole, and 3-payload / 6-other-iss as **decoded diffs only** (their encoded strings
are written nowhere). `.r-24.show` lists exactly the four md5s, the port 21740 and the two diff-only variants.
- The token was signed by a **throw-away Keycloak whose realm key existed only inside container `c10s4b-u24-kc`**; the container was removed
  with its volumes (`rm -fv`) in the same run, before `24-show.txt` was written (`.r-sweep.out:2-4`): afterwards the issuer's discovery URL
  answers **curl exit 7, connection refused** (MEASURED: "the issuer gone"). Its `exp` is iat + 300 s; at the slide file's writing it had not yet
  passed (`.r-show.run`, RUNONLY line: −290 s) — **the issuer being gone is the measured fact; `exp` passed afterwards** — re-read before this commit: `date +%s` past `exp`, and
  `127.0.0.1:21740` still connection refused (curl exit 7). Both hold for the published file.
- **No person**: a client_credentials token of a client with standard flow and direct access grants OFF (`.r-flags.out`), from a realm with
  0 users; `preferred_username` `service-account-tiffinbox-batch`; no `sid`, `nonce`, `email`, `session_state` (`.r-walk.out:6`, `person-claims=[]`).
- `sub` / `jti` are the deleted service account's random ids (named in `.r-24.show`, S10.21); `clientHost` / `clientAddress` = the container
  network's private gateway address (192.168.x — OrbStack's VM bridge, not a public address). No client secret, no refresh / ID token, no kid
  outside the genuine token's decoded header.
- The 5-hs256 forgery is an HMAC over the PUBLIC key's PEM bytes — no secret is involved.
- `scan24.py` allows those four strings **by md5**, never by a blanket skip, and the substring scan allows the genuine token's own values
  (`sub`, `jti`, kid, address claims) in `24-show.txt` only (`.r-scan.txt`).

## Notes for the script writer — every number with its capture line (each capture md5-equal across the three runs of record)
**Whose words** (S4B.b; the exception chain printed by `Decode24.java`, `.r-walk.out:28-52`, and the jar reads, `.r-algs.out:26-45`):
| variant (ONE thing changed from 1-genuine) | withJwkSetUri | fromIssuerLocation | exact words | whose |
|---|---|---|---|---|
| 1-genuine | ACCEPTED, 17 claims | ACCEPTED | — | — |
| 2-sig8 (8 signature chars) | REFUSED `BadJwtException` | same | "An error occurred while attempting to decode the Jwt: Signed JWT rejected: Invalid signature" | prefix Spring Security's (`NimbusJwtDecoder.class`); "Signed JWT rejected: Invalid signature" = the cause `com.nimbusds.jose.proc.BadJWSException`, Nimbus's (`DefaultJWTProcessor.class`) |
| 3-payload (`azp` → someone-else) | REFUSED | same | the same words | the same split |
| 4-none (alg none, empty signature) | REFUSED `BadJwtException` | same | **"Unsupported algorithm of none"** | **Spring Security's**: no cause in the chain; the string is in `NimbusJwtDecoder.class` (also, separately, in Nimbus's `JWK.class` — not on this path) |
| 5-hs256 (HS256 keyed with the public key) | REFUSED `BadJwtException` | same | "An error occurred while attempting to decode the Jwt: Signed JWT rejected: Another algorithm expected, or no matching key(s) found" | prefix Spring's; the rest the cause `com.nimbusds.jose.proc.BadJOSEException`, **Nimbus's** (`DefaultJWTProcessor.class`) |
| 6-other-iss (`localhost` iss, same key) | **ACCEPTED** | REFUSED `JwtValidationException` "…The iss claim is not valid" | | Spring Security's (no cause; " claim is not valid" in `JwtClaimValidator.class`) |
- Say "Spring Security's decoder" — and "a harness decoder built the way an app builds it", never "TiffinBox refuses" (no TiffinBox JVM here).
- **Why HS256 fails — now measured (BLOCK 3, `.r-algs.out:22-23`):** both decoders' key selector is a `JWSVerificationKeySelector` whose
  accepted JWS algorithm set, read by reflection after the decodes, is **[RS256]** — an HS256 header is not in it. Nimbus on the class path:
  **nimbus-jose-jwt-10.9.1.jar** (`:24`; the seed also holds 10.9 — not on this path; 10.9.1 = the version `spring-security-oauth2-jose-7.1.3.pom`
  declares, `:20`; the class path's 17 jars `:3-19`). Whether [RS256] came from Spring's default or from the key set's `alg` is NOT separated (UNMEASURED) — say "accepts only RS256".
- Numbers (`.r-numbers.out`, read off the captures): 3 parts **111 / 858 / 342**; **17 claim names**; header `alg RS256, kid <43>, typ JWT`;
  `aud` **["tiffinbox-api", "account"]** (two values); `exp − iat` 300 (a lifetime — U24's dur words are 0, do not voice); key set **2 keys**
  (`use sig` RS256 + `use enc` RSA-OAEP), private parts none; the header's kid matches the `sig` key; signature **256 bytes**; 2-sig8 changes
  **8** characters; 4-none **35 / 858 / 0**; 5-hs256 **106 / 858 / 43**; the public key PEM rebuilt from the key set: 451 bytes.
- **Moved against the brief (the probe's numbers were tiffinbox-web's):** 886 → **858**, 18 → **17** claims (no `allowed-origins`), `aud`
  `account` → **two values**; everything else as predicted. `scope` comes back "profile email" in one start and "email profile" in another —
  captures print it sorted.
- The exercise's wrong solution `setJwtValidator(JwtValidators.createDefault())` ACCEPTS 6-other-iss (`.r-wrong.out:3`) — re-taken ×3.
- The hook (AMENDMENT §U24): "Strip the signature, set the algorithm to none — and Spring Security's decoder refuses it: unsupported
  algorithm of none." — ×3 here with its control (1-genuine ACCEPTED in the same run).

## The rule `s4b-show` (BLOCK 1, `.r-s4bshow.out`)
27 plants refused: BLUE's P1-P6, the author's nine (A1-A9; A7 is refused by S4-a v2's `s4-oauth-param`, the rest by s4b-show), and this lane's
own M1-M9 + K4a / K4c / K4d (standard-base64 user token, a token split over table cells, a fourth part appended, a listed master-realm token,
a decoded block with an extra `nonce`, a look-alike path `c10-unit245/`, a YAML payload, zero-width spaces inside a token, another run's batch
token). 12 near misses pass (N1-N3, the decoded header, `Bearer <listed>` on unit 24, the author's, a marked 6-other-iss diff, package names, the
genuine payload as one JSON line). Knock-outs −1, −2, −3, −4a, −4b, −4c, −4d, −4e, −5: each lets its named plant through.
**Differs from BLUE's text:** "−3 → P6 passes" does not hold — P6 (3-payload, `azp` changed) is ALSO refused by 4a; −3 is shown with M9
(another run's token), and −3 with −4a lets P6 through (`.r-s4bshow.out:52`). The join (condition 1) keeps spaces inside a line (joined prose
otherwise reads as a dot-joined token) and removes zero-width characters (M8).

## UNMEASURED (named; not voiced from this unit)
- TiffinBox validating any token (unit 25). Chrome (none needed; curl asked for every token, S10.89).
- Whether the decoders' [RS256] is Spring's default or read from the key set; a decoder built with a secret from the public bytes (the
  vulnerable configuration — unbuilt, unvoiced).
- Nimbus JOSE+JWT 10.9.1 advisories (not a Spring project; no source read). 0 outbound from Keycloak (no seal).
