# Course 10 · unit 23 — OIDC: Identity on Top of OAuth2 (`23-oidc-identity-on-top-of-oauth2`)

**Anchor change (⚑S4-5): the provider logout.** On U22's `after` (`before/`), TiffinBox's chain gets ONE handler, only where registrations
exist (the profile `oauth2`; the default run is unchanged):

```java
var oidcLogout = new OidcClientInitiatedLogoutSuccessHandler(registrations.getIfAvailable());
oidcLogout.setPostLogoutRedirectUri("{baseUrl}/login?logout");
http.logout(l -> l.logoutSuccessHandler(oidcLogout));
```

plus two tests: `OidcLogoutTest` (a signed-in OIDC user's `POST /logout` → 302 to the registration's `end_session_endpoint` carrying
`id_token_hint` and `post_logout_redirect_uri`) and `DefaultLogoutTest` (no registration → 302 `/login?logout`). `after/` = `c10-tiffinbox`
byte for byte; the diff of record is counted off `before/` → `after/` by `receipts.sh` (`.r-build.out`), never copied from the probe's
`t23b-logout-vs-t21.diff` (which was against U21's tree).

**Why the test builds its own registration.** With `issuer-uri` Boot reads the provider's discovery document AT START (unit 21's
finding), so a test with the profile's yaml would dial a provider. `OidcLogoutTest` binds its own `ClientRegistration` (explicit
addresses on port 9 = discard, `end_session_endpoint` in the provider metadata) through `@TestBean` — no provider dialled, the form of
U22's `OAuth2AccountLinkTest`.

## What was measured (ev23, 2026-12-05) — the lane's filing is `spring-security-complete/_research/ev23-2026-12-05/`
- **verify ×3** (`mvn -o -B verify` WITH the ITs, a `cp -c` copy, guard first, load printed before each): exit 0 ×3, web **134** (U22's 132
  + the two new tests) / ITs **15** / client **6**, 0 downloads, `ElasticsearchIT` 2/0F/0E each run. Plants ×3, each red by its own line
  (`captures/block-verify-plants.txt`): **H** (handler removed) → `OidcLogoutTest:59` "Expecting actual: "/login?logout" to start with …
  /openid-connect/logout?"; **P** (`setPostLogoutRedirectUri` removed) → `:61` the Location lacks `post_logout_redirect_uri=`; **W** (the wrong
  solution) → `:59` as H. Control green; `DefaultLogoutTest` green in every plant.
- **The default logout answers 204 to a client that does not ask for a page.** HTTP Basic is on, so Spring Security's default logout gives a
  non-page request a status, not a redirect: `POST /logout` with no `Accept` → **204**; with `Accept: text/html` → **302 `/login?logout`**
  (`.r-default.out`; `DefaultLogoutTest` therefore sends `Accept: text/html`). With this unit's handler (profile `oauth2`) the handler is
  the ONLY success handler, so every logout answers the redirect (by construction of `logoutSuccessHandler`; the no-Accept case on the
  profile was NOT captured — UNMEASURED).
- **The ID token as Spring holds it, on THIS anchor** (`.r-idtoken.out`, harness whoami): `principal=DefaultOidcUser`, `name=asha`,
  authorities `[OIDC_USER, OWNER, SCOPE_email, SCOPE_openid, SCOPE_profile]` — **OWNER is new against the probe** (U22's mapping adds
  TiffinBox's own authority); `idToken.claims(19)`, `userInfo(7)` (= the probe's 19 / 7), `iss` = the local issuer, `aud=[tiffinbox-web]`,
  `nonce=present`. As Keycloak issued it to curl (no nonce sent): 18 claim names — the same list without `nonce` (`.r-userinfo.out`).
- **#450 (U22 script): her name stays as Keycloak sends it** — whoami `name=asha` (realm user created as `Asha`; Keycloak stores `asha`).
- **The nonce check, crafted (A-2):** this jar's authorize URL with another jar's nonce → callback 302 `/login?error`, TRACE
  `[invalid_nonce]` **0 → 1** in each run of record (`.r-nonce.out`); whoami after 302.
- **The probe's r1 0 → 0, the cause (from the probe's own filed captures):** `u23-r1.txt` section 6 counts ALL six error codes as 0, has no
  6b failure lines at all, and counts 0 userinfo calls although its sign-in 1 printed `userInfo=[7 names]`; r2 and r3 (same steps) count
  `invalid_nonce` 1, `authorization_request_not_found` 2 and print the 6b lines. So r1's log carried no TRACE failure lines of any kind —
  the counter read a log without the TRACE output, not a nonce that passed (its callback still answered `/login?error`). Which r1 script
  line lacked the TRACE flags cannot be read (only the final `u23.sh` is filed) — that part is UNMEASURED. This harness prints
  "TRACE live: yes" before any count and reads each count until it moves or 3 s pass.
- **A replayed callback is its own row:** the same callback again in the signed-in jar → `/login?error`, TRACE
  `[authorization_request_not_found]` 0 → 1, `[invalid_nonce]` 1 → 1 unchanged, and she stays signed in (whoami 200). Never voice it as the
  nonce check.
- **Without `openid`** (harness registration `keycloak-plain`, scope `profile email` — a HARNESS variant on the command line, NOT part of
  the anchor): callback → `/login?error`, TRACE `[invalid_user_info_response]` 0 → 1, Spring's line "… UserInfo Resource: 403 Forbidden …".
- **Keycloak's own userinfo answer (S10.103, curl only):** a `scope=profile email` token → **403**, `WWW-Authenticate: Bearer realm=…,
  error="insufficient_scope", error_description="Missing openid scope"`; an `openid` token → **200** with 7 claim names. The words are
  Keycloak's ("insufficient_scope" / "Missing openid scope"); "403 Forbidden on GET request" is Spring's log line about that answer.
- **#433 (U21 script, note for U21's README / a later D commit):** token A at userinfo BEFORE its code is replayed → **200**; the code's
  second use → 400 `invalid_grant` "Code not valid"; A AFTER → **401** `invalid_token` "user_session_not_found". U21's files not edited.
- **What a person SEES (S10.98):** `/login?error` after the crafted nonce, after the replay and after the no-`openid` sign-in shows
  **'Invalid credentials' in 3 alert elements** (the login page carries three sign-in forms, each with the alert) — the same text for all
  three; the genuine `/login` shows no alert. The reason is only in the TRACE line.
- **The hook's pair** (`.r-logout.out`, fresh JVM each round, Keycloak's event list cleared first): `before/`'s jar — logout 302
  `/login?logout`, then "Sign in with" → Keycloak 302 with a code, password form 0, TiffinBox signed in again (`/customers/new` 200),
  Keycloak's list: 0 LOGOUT. This unit's jar — logout 302 to Keycloak's `…/openid-connect/logout` with `id_token_hint=<len>` and
  `post_logout_redirect_uri=<35>` (lengths only) → Keycloak 302 `/login?logout` → "Sign in with" → **200 with the password form**; Keycloak's
  list: **1 LOGOUT by `tiffinbox-web`**.
- **The wrong solution measured** (`.r-wrong.out`, variant jar w23): `deleteCookies("JSESSIONID")` + `invalidateHttpSession(true)` —
  logout 302 `/login?logout`, signed out of TiffinBox (`/customers/new` 302), but "Sign in with" again → Keycloak 302 with a code, no
  password form, TiffinBox 200 again; Keycloak's list 0 LOGOUT. Refused BY NAME by `exercise/check.sh`. Its logout answer carries a
  `JSESSIONID` Set-Cookie beside `remember-me` (the default and this unit's answers carry `remember-me` only) — the cookie is touched,
  Keycloak's session is not.
- **Runs of record:** ×3 md5-equal bodies — bash 3.2 (`/bin/bash`, publish), bash 5.3, bash 3.2 in a sealed copy under a path with a space.

## Notes for the script writer
- "whoami" in the hook pair and the wrong solution is `GET /customers/new` (any signed-in user) on the running jars; the harness's
  `/harness/whoami` exists only in the o23 variant. Say "curl", never "the browser".
- Voice behaviour as Keycloak's / this provider's (S10.101). The 403 without `openid` may now be voiced as Keycloak's answer
  (`insufficient_scope`, "Missing openid scope") — read on Keycloak.
- The ID token's values are never shown: names, `iss`, `aud`, lengths only. Counts: 19 / 7 (Spring) and 18 (Keycloak to curl, no nonce).
- The page says "Invalid credentials" for all three refusals — do not voice a reason off the page.

## UNMEASURED (named, not voiced)
Chrome (curl plays the browser); Keycloak's outbound traffic; a provider that answers userinfo without `openid` (GitHub's preset is read
off the jar, never called — S10.5, ⚑S4-4); the profile's logout for a non-page client; which line of the probe's r1 script lacked TRACE.

## Files
`receipts.sh` (captures `build · default · kc · idtoken · nonce · userinfo · logout · wrong · sweep · exercise · plants`, each checked by
`harness/chk23.py` with a plant per check; S4-a v2 by `harness/scan23.py` + BLUE's `s4a_v2.py`, `cmp`-equal) · `harness/lib23.sh`
(Keycloak by digest on 127.0.0.1:21622, TiffinBox on 21620) · `harness/WhoAmI23.java` (harness only) · `harness/block23.sh`,
`verify23.sh`, `plants23.sh` (the lane's BLOCK; `guard.sh` is in the filing) · `exercise/` · `receipts.md5`.
Run: `C23_M2=<a cp -c clone of m2-seed-c10-s4> ./receipts.sh` (exit 0 only when every capture equals `receipts.md5`).
