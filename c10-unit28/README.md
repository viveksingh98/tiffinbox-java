# Course 10 · unit 28 — Refresh, Rotation and Revocation

**Harness unit, no anchor change** (⚑S4B-3). `before/` and `after/` are links to `../c10-unit27/after` — unit 27's anchor, the same tree as
`../c10-tiffinbox` (`.r-build.out:2-5`: the links, `HEAD:c10-tiffinbox = HEAD:c10-unit27/after` tree `25afab7b`, `after/` = `c10-tiffinbox`
byte for byte, 0 changed files in `c10-tiffinbox`). **S10.2 is said by git, not by a JVM run:** nothing of TiffinBox changes in this unit.
Last unit of Section 4.

What runs (`receipts.sh`): `after/` built offline from a `cp -c` clone of the seed (`Downloading from: 0`, `.r-build.out:6`); **Keycloak
26.8.2** by digest (`keycloak/keycloak@sha256:7e66a96e…`, already on this Mac, `--pull never`, `127.0.0.1:21740` only, container
`c10s4b-u28-kc`, removed with its volumes at the end of every run; images / volumes before = after, `.r-sweep.out:2-3`) with a realm made by
ONE admin POST: a public PKCE client `pkce-cli`, an introspecting client `tiffinbox-rs` (no flow at all) and **one throw-away realm user** whose
password is generated per run (`.r-kc.out:8-10`); TiffinBox from `after/`'s web jar as **G** (unit 25's profile `resource-server`) and **H**
(unit 26's profile `opaque`); the issuer (Spring Authorization Server) from `after/`'s `tiffinbox-issuer` jar; curl as every client.

```
C28_M2=<a cp -c clone of m2-seed-c10-s4> ./receipts.sh            # every capture, checked by chk28, compared with receipts.md5
C28_M2=<a cp -c clone of m2-seed-c10-s4> ./receipts.sh publish    # the same, then receipts.md5 written
```

## What each file is
- `receipts.sh` — the runs of record (bash 3.2 and 5.3; interrupt-safe trap; the S10.10 guard — runners, foreign containers, the
  20400-21999 band outside this unit's 21700-21749, the 1-minute AND 5-minute load < 8 — before the receipts, the build, Keycloak, G / H and
  the issuer). JVMs are started in the receipt's own shell and stopped with a bounded poll: **no bare `wait` behind a JVM**.
- `harness/lib28.sh` (Keycloak, the realm, sign-in by curl, refresh, revoke, introspect, userinfo, sessions COUNTS, TiffinBox, the issuer),
  `harness/chk28.py` (66 checks, each red on its own plant — `.r-plants.out`), `harness/mask28.py`, `harness/scan28.py` + `harness/s4a_v2.py`
  (S4-a v2, `cmp`-equal to unit 24's / 27's copy), `harness/guard.sh`.
- `exercise/` — `realm-refresh.json` (broken), `solution/realm-refresh.json`, `refused/revoke-access-token.txt`, `check.sh` + `story.py`.
- `.r-NAME.out` (masked, md5-equal across the three runs of record), `.r-NAME.run` (the S10.65 header), `receipts.md5` (EVERY capture this
  README cites, `scan` included). The `.r-*` files are not committed (the repository's `.gitignore`); `receipts.md5` is.

**No token, refresh token, kid, jti, `sub` / `sid` value or secret is in any file of this unit.** A user's token is never printed: names,
statuses, counts and lengths only. Keycloak's refresh tokens (JWT-shaped, HS512) appear only as their shape and a length.

## Ports (all inside 21700-21749; the guard checks each before it is bound)
| port | what | bound by |
|---|---|---|
| 21740 | Keycloak (`-p 127.0.0.1:21740:8080`) | `kcstart` |
| 21724 | H — TiffinBox, profile `opaque` | `capture_refresh` 6 |
| 21722 | G — TiffinBox, profile `resource-server` (Keycloak) | `capture_refresh` 6 |
| 21720 | the issuer (SD default, then SF rotation) | `capture_spring` |
| 21708 | J — TiffinBox, profile `resource-server` (the issuer) | `capture_spring` 2 |
| 21749 | the redirect URI's port — **never bound** (curl reads the code off `Location`) | — |

## Notes for the script writer

- **The run's settings, not the shipped files (RED-U25 #518 / RED-U27 #555).** G's `issuer-uri` and H's `introspection-uri` are set ON THE
  COMMAND LINE to this run's realm (`receipts.sh` `PROF` / `OPQ`; the shipped yamls name `127.0.0.1:18885`); H's `client-id tiffinbox-rs` is
  the shipped yaml's, its secret in H's config tree. **The issuer's refresh-capable client is NOT in the shipped yaml**: the shipped
  `tiffinbox-issuer/application.yaml` registers one client, `tiffinbox-batch`, `client_credentials` only, and names neither refresh nor reuse
  (`.r-build.out:7`). This run passes ON THE COMMAND LINE a second registration (key `web`, client-id `tiffinbox-web`: `authorization_code` +
  `refresh_token`, PKCE required, consent off, `client_secret_basic`), Boot's user `asha` (password in the config tree), and for the rotation
  rows `spring.security.oauth2.authorizationserver.client.web.token.reuse-refresh-tokens=false` (`.r-spring.out:1,18`). Say "with a client that
  has the refresh grant, and the setting `reuse-refresh-tokens=false`", never "TiffinBox's issuer does this". **The lane does NOT put this in the
  issuer's yaml** (that would be a one-line anchor change; the brief leaves it to RED).
- **The refresh token (Keycloak):** a user sign-in (code flow + PKCE) returns 9 members incl. `refresh_token`, `expires_in` **300**,
  `refresh_expires_in` **1800** (`.r-refresh.out:4`). The access token: RS256, **19 claims**, `aud` `tiffinbox-rs` (the harness's audience
  mapper — unit 26's precondition), `exp − iat` **300** (`:5`). The refresh token: **3 parts, HS512, `typ` JWT, 12 claims** (`aud, aud_x, azp,
  exp, iat, iss, jti, prov, scope, sid, sub, typ`), `typ` `Refresh`, its `aud` = the realm's own URL, `exp − iat` **1800** (`:6`) — the brief's
  HS512 / 12 / 1800: confirmed. A refresh token introspects **`active: false`** (`:7`): it is not an API credential.
- **refresh → a NEW refresh token** (`:9`, "a different string from RT1: yes"). **Keycloak's default still accepts the OLD one** (`:14` RT1
  second use 200; RT2 200 too, `:15`) — the realm default read back `revokeRefreshToken False`, `refreshTokenMaxReuse 0` (`:2`).
- **Rotation enforced** (realm PUT `revokeRefreshToken: true`, `refreshTokenMaxReuse: 0`, read back, `:16`): the reuse → **400
  `invalid_grant` "Maximum allowed refresh token reuse exceeded"** (`:20`) **AND the sign-in is ended** — shown by three answers: the NEWER
  refresh token → **400 `invalid_grant` "Session doesn't have required client"** (`:21`); the access token from that refresh, 200 at userinfo
  BEFORE the reuse (`:19`), → **401 `error_description="user_session_not_found"`** after (`:22`) and introspects `active: false` (`:23`); and
  admin REST counts `pkce-cli`'s sessions **2 → 1** (the user's sessions stay 2: the CLIENT's session in that sign-in is what ends, `:17,24`).
  The control (rotation on, no reuse): RT1 200, RT2 200 (`:25`). The realm is PUT BACK and read back (`:26`) — and the container dies with the
  run anyway.
- **A revoked refresh token** (`POST …/revoke`, `token_type_hint refresh_token`, 200) → **400 `invalid_grant` "Session not active"** (`:29`);
  that sign-in's access token then: introspection false, userinfo 401 `user_session_not_found` (`:30`).
- **The hook, measured (revoking an ACCESS token, three APIs, `:39-44`):** revoke 200 → **Keycloak's userinfo 401 "Token verification
  failed"**, **H (asks Keycloak) 401 "Provided token isn't active"**, **G (signature only) 200**; the control, a FRESH sign-in: userinfo 200,
  H 200, G 200 (`:44`); before the revoke 200 / 200 / 200 (`:38`). Every L6 request was made before its `exp` (`:45`).
- **The wrong solution (Owed (2), `.r-wrong.out`):** revoking the ACCESS token leaves the sign-in alive — that sign-in's refresh token → **200
  with a full new token set** (access, refresh, id token; `:2-3`), the new access token works at userinfo / H / G (`:4`), and **G still answers
  200 for the revoked access token** (`:5`).
- **Spring's side (Owed (3), `.r-spring.out`):** the issuer's refresh token is **not a JWT — by a test**: 1 part, its first part does not
  decode as a JSON header, **length 128**, base64url characters only (`:7`, again `:21`). **Default** (`reuse-refresh-tokens` not set): the
  SAME refresh token comes back (`:8`) and **a reuse works** (`:9`); the one from the first use too (`:10`). **With
  `reuse-refresh-tokens=false`**: a new one each time (`:22`), the reused old one → **400 `invalid_grant`, no `error_description`** (`:23`),
  and **the NEW one still works** (`:24`, 200). Attribute each provider's behaviour to that provider: Keycloak with `revokeRefreshToken` ends
  the sign-in; the issuer, in THIS run, refuses only the reused token.
  Whose setting: `TokenSettings.isReuseRefreshTokens()` (builder default `true`) read by `OAuth2RefreshTokenAuthenticationProvider`, bound
  from Boot's `OAuth2AuthorizationServerProperties$Token.reuseRefreshTokens` (`.r-build.out:9-11`, javap off this run's issuer jar).
- **Unit 27's revoke rows, re-taken here** so "and Spring" is true on THIS unit's captures (`.r-spring.out:13-17`): batch token 200, J 200 →
  introspection `active: true` (11 members) → `POST /oauth2/revoke` 200, empty body → introspection `{"active": false}` → **J still 200**.
  **The search title "Refresh Token Rotation and Revocation: Keycloak and Spring" is true on this unit's captures** (Spring Authorization
  Server's refresh rotation and revoke rows, `.r-spring.out`; Spring Security's resource server's answers G / H / J).
- **U19's answer, as measured:** short access tokens (300) + refresh rotation that ends the sign-in on reuse (Keycloak) + introspection where
  revocation must be immediate (H refuses at once; G answers 200 until `exp`).

### Durations (⚑S4B-4) — for the tools lane's `dur10_allow.py` row (this lane does not edit T)
| number | what | capture line (printed by a shipped command) |
|---|---|---|
| 300 | `accessTokenLifespan` (realm, admin REST; Keycloak's default — this script sets none) | `.r-kc.out:12` |
| 1800 | `ssoSessionIdleTimeout` (realm, admin REST; default) | `.r-kc.out:12` |
| 300 / 1800 | `expires_in` / `refresh_expires_in` of the token response | `.r-refresh.out:4` |
| 300 | the access token's `exp − iat` | `.r-refresh.out:5` |
| 1800 | the refresh token's `exp − iat` | `.r-refresh.out:6` |
(`.r-kc.out:12` also prints `ssoSessionMaxLifespan 36000` — not voiced, no exemption asked. The issuer's `expires_in` is masked, 299 / 300 by
the millisecond.)

### Whose words (each resting on a capture IN THIS UNIT)
| words | said by | where read |
|---|---|---|
| `invalid_grant` "Maximum allowed refresh token reuse exceeded" | Keycloak's token endpoint | `.r-refresh.out:20`; its event list `:48` |
| `invalid_grant` "Session doesn't have required client" | Keycloak's token endpoint | `:21`; event list `:47` |
| `invalid_grant` "Session not active" | Keycloak's token endpoint | `:29`; event list `:49` |
| 401 `error_description="user_session_not_found"` | Keycloak's userinfo | `:22`, `:30`; event list `:51` |
| 401 "Token verification failed" | Keycloak's userinfo (event list reason: a `TokenManager$TokenRevocationCheck` failed) | `:40`, `:50` |
| 401 "Provided token isn't active" | Spring Security's resource server (`SpringOpaqueTokenIntrospector` et al. in this web jar) | `:41`; `.r-build.out:12` |
| 400 `invalid_grant` (no description) on the reused refresh token | Spring Authorization Server (`OAuth2RefreshTokenAuthenticationProvider`, `ldc invalid_grant`) | `.r-spring.out:23`; `.r-build.out:9` |
| revoke 200 empty body; introspection `{"active": false}` | Spring Authorization Server | `.r-spring.out:15-16` |

## UNMEASURED (named; not to be voiced)
- Refresh tokens for a browser sign-in through TiffinBox's own login (unit 21's client) — not tried.
- Offline tokens — not tried.
- A JDBC store at the issuer (this run's store is unit 27's in-memory one) — not tried.
- How long G keeps answering 200 for a revoked access token: it is the token's own expiry, but this run shows no 401 after `exp` — say only
  "until it expires" as the token's `exp − iat` (300), not as a measured 401.
- Whether the issuer, on a reuse with `reuse-refresh-tokens=false`, ends anything beyond the reused token: this run shows only that the NEW
  refresh token still works.

## Exercise (`exercise/`, ≤ 25 words on the card)
"A stolen refresh token still works after Asha has used it. Make a reuse end the sign-in." `check.sh` (bash and `zsh -f`) APPLIES the file to
a FRESH realm `tiffinbox-ex` on the run's Keycloak (`story.py`: the run's realm representation renamed; the realm deleted after), then plays
the story: sign in, RT1 used, RT1 used AGAIN (the thief), RT2 (Asha). PASS only when the reuse is refused AND RT2 is refused.
- broken `realm-refresh.json` (the realm default `revokeRefreshToken: false`): FAIL — RT1 again 200, RT2 200 (`.r-exercise.out:2-3`)
- solution `revokeRefreshToken: true`, `refreshTokenMaxReuse: 0`: PASS — RT1 again 400 "Maximum allowed refresh token reuse exceeded", RT2 400
  "Session doesn't have required client" (`:4-5`)
- wrong solution `refused/revoke-access-token.txt` (revoke the ACCESS token, `token_type_hint=access_token`): FAIL, **REFUSED BY NAME** — RT1
  again 200, RT2 200 (`:6-7`)
Dependencies: `EX_H EX_SEC EX_K EX_PY` from `receipts.sh` (the run's Keycloak, its 600 admin / user password files and realm representation),
python3 (urllib only), `story.py` beside `check.sh`.

## Receipts
Runs of record ×3, md5-equal on every capture (`receipts.md5`: build, kc, refresh, wrong, exercise, spring, sweep, plants, scan): bash 3.2
(publish), bash 5.3, bash 3.2 in a sealed sparse `git clone --shared` in a path with a space. The script-side gates (`check_unit10`
`secrets_problems(28, need_captures=True)`, v3 + v4; S4-a v2) and by-hand shape greps were run over these captures and this README before
the commit (filed under `spring-security-complete/_research/ev28-2026-12-06/`).
