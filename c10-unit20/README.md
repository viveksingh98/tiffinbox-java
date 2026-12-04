# Course 10 · Unit 20 — OAuth2 in Plain English

**Harness unit, no anchor change** (⚑S4-1). `before/` and `after/` point at `../c10-unit19/after` — the same tree as `../c10-tiffinbox`
(checked every run: `.r-sweep.out:4`). No TiffinBox JVM, no Maven build, no Java: what runs is **Keycloak 26.8.2**
(`keycloak/keycloak@sha256:7e66a96e…`, already on this Mac, `--pull never`, `127.0.0.1:21692` only, container `c10s4-u20-kc`, removed with its
volumes at the end of every run) with a realm `tiffinbox` made by one admin POST, and **curl walking the OAuth2 authorization-code flow with
PKCE** against it — curl plays the browser AND the client (S10.89: the script says "curl", never "the browser"; Chrome is UNMEASURED here).
Keycloak is the local stand-in (S10.101): every behaviour below is *Keycloak's* / *this provider's*, never "OAuth2 says".

```
./receipts.sh            # every capture, checked, compared with receipts.md5 (exit 0 only when all equal)
./receipts.sh publish    # the same, then receipts.md5 written (first run of record only)
```

Ports: **21692** Keycloak · **21699** the callback (`pkce-cli`'s only registered redirect — never bound; the code is read off the `Location`
header) · **21698** the "unregistered redirect" target (never bound). Run values (the admin and Asha's passwords, every code, verifier,
challenge, state, nonce and token) live in a fresh 700 folder under `$TMPDIR`, deleted at exit; captures print names, statuses, lengths and
shapes only. S4-a v2 (`harness/scan20.py` over BLUE's `harness/s4a_v2.py`, plants first, plus this run's values as substrings) scans every
file of the unit and every capture before anything is published (`.r-scan.txt`).

## What each file is
- `harness/lib20.sh` — Keycloak by digest, the realm (public client `pkce-cli`, PKCE S256 required; user `asha`), stop and counts.
- `harness/flow20.sh` — the probe's FILED `flow.sh` (`_research/s4-probe-2026-12-04/scripts/flow.sh`) with: the port (21610 → 21692), the run's
  paths, S10.97's per-code line on every token request (`[code X, age=<s> s, before on this code: …]`), lists Keycloak returns in run-dependent
  order printed sorted, the probe's made-up 43-character `plain` challenge built at run time (S4-a v2 refuses it written out), the garbled
  header's changed-character count, and E's token asked again after the garbled one. `walk` = the walk; `age` = the 60 / 61 s pair.
- `harness/chk20.py` — one check per claim (47), each turned red by its own plant (`.r-plants.out`); `numbers` reads every number below off
  the masked captures. `harness/mask20.py` — per-run numbers masked by shape. `harness/loc.py` — the probe's callback reader.
- `exercise/` — see `exercise/README.md`.

## Notes for the script writer — every number with its capture line (each capture md5-equal across the three runs of record)
Captures are filed at `spring-security-complete/_research/ev20-2026-12-04/logs/` (`run1/`, `run2/`, `run3/`); the `.r-*.out` bodies are equal.

| Say / show | Value | Capture |
|---|---|---|
| the provider describes itself: discovery 200 | 56 keys in the document | `.r-flow.out:4` |
| its issuer (on screen) | `http://127.0.0.1:21692/realms/tiffinbox` | `.r-flow.out:5` |
| grant types the document lists (`flows` beat; authorization code is the one used) | 10 | `.r-flow.out:14` |
| its public keys | 2 keys, `private-parts=[]` on both | `.r-flow.out:19`-21 |
| front channel: a page | `GET /auth` 200, "Sign in to tiffinbox" | `.r-flow.out:23` |
| front channel: a redirect with four parameters | 302 → callback, `['state', 'session_state', 'iss', 'code']`, `state-equal=True` | `.r-flow.out:24` |
| the code's shape (not voiced unless RED wants it) | 98 characters, 2 dots | `.r-flow.out:24` |
| back channel: one POST, nine names (one is `id_token` — "the ID token — unit 23") | 200, 9 names | `.r-flow.out:26` |
| what a token IS: three parts, readable with no key | access token 3 parts; 18 claim names | `.r-flow.out:53`, `:55` |
| the ID token / refresh token claim names | 19 / 11 | `.r-flow.out:59`, `:63` |
| not TiffinBox's: `azp` = the client, `iss` = the provider; this realm's `pkce-cli` access token has no `aud` | `azp: pkce-cli` | `.r-flow.out:56` |
| the refresh token's header `alg` (said as the header only) | HS512 | `.r-flow.out:62` |
| lifetimes (ON SCREEN ONLY, ⚑S4-7 — never voiced) | 300 / 1800 | `.r-flow.out:56`, `:64`; realm `.r-kc.out:8` |
| **HOOK** — E's token at userinfo (the control) | 200 | `.r-flow.out:66` |
| **HOOK** — 8 signature characters overwritten → | 401 `invalid_token` "Token verification failed" | `.r-flow.out:70` |
| the sed writes 8 `A`s: changed characters are "up to eight" (1-8 per run, masked by shape; the run's count is in `.r-flow.run`) | ≤ 8 | `.r-flow.out:69` |
| E's unmodified token again, right after (control in the same breath) | 200 | `.r-flow.out:71` |
| without a token | 401 `WWW-Authenticate: Bearer realm="tiffinbox"` | `.r-flow.out:68` |
| a code is good once: replayed | 400 `invalid_grant` "Code not valid" | `.r-flow.out:27` |
| …and the replay ends the sign-in (U21's hook, Keycloak's) | A's token 401 `user_session_not_found` beside E's 200 | `.r-flow.out:67` |
| PKCE checked by the provider: no verifier | 400 "PKCE code verifier not specified" | `.r-flow.out:31` |
| a refused exchange burns the code (exercise, broken) | 400 "Code not valid" | `.r-flow.out:32` |
| wrong verifier / then the right one | "PKCE verification failed: Code mismatch" / "Code not valid" | `.r-flow.out:36`-37 |
| an unknown redirect: a 400 page, never a redirect | 400 "Invalid parameter: redirect_uri" | `.r-flow.out:47` |
| the realm's code lifespan | 60 s | `.r-kc.out:8` |
| a code exchanged at once (the control) | 200 | `.r-age.out:9` |
| **a code exchanged 61 s or more after its callback — its first request, right verifier** | 400 "Code not valid" | `.r-age.out:11`-12 |
| the exercise | broken FAIL / solution PASS / refused FAIL, bash and `zsh -f` | `.r-exercise.out:2`-7 |
| Keycloak by digest, `--pull never`; images / volumes equal after `rm -fv` | yes | `.r-kc.out:2`, `.r-sweep.out:3` |

**The hook is ×3 with its control in each run** (S10.105): every run of record's `.r-flow.out` (md5-equal) carries E 200 → garbled 401 →
E 200 again, and the 18-claim line. The probe's ×3 (`flow-r3..r5`) is a separate set on another port; it is not added to this count.

## Capture over brief — what moved
- **Ports**: the brief's 21592 / 21598 / 21599 → **21692 / 21698 / 21699** (the launch's machine rule: 21600-21699; the callback and unregistered
  ports are the probe's own).
- **The realm** has only `pkce-cli` and `asha` — the probe's confidential client `tiffinbox-web` is not created (no TiffinBox runs here; its
  secret would be one more run value). Nothing in unit 20's spine uses it.
- **Order**: Keycloak 26.8.2 returns `scopes_supported`, the key set and the `scope` strings in an order that changes from start to start
  (seen in this lane's trial runs); the walk prints them sorted. The discovery's counts are unchanged (56 / 10 / 2).
- **"Eight characters"**: the sed overwrites 8 signature characters with `A`; a character that already was `A` stays the same, so the run's
  changed count is 1-8 ("up to eight", RED #401). The status does not change: 401 in all three runs.
- **The 61 s code** (owed at ev20, BLUE #395): answers "Code not valid" on its FIRST request with the right verifier — the exercise's second cause
  is measured, ×3.
- No other brief number moved: 56 · 2 keys, 0 private parts · 4 callback names · 98 / 2 dots · 9 names · 3 parts · 18 / 19 / 11 · 300 / 1800 ·
  401 · 60.

## UNMEASURED (named; not voiced from this unit)
- **Chrome** — every claim is curl's (S10.15 / S10.89).
- **0 outbound from Keycloak** — no seal ran (H4.1 partly paid); unsaid.
- **Keycloak's memory beside TiffinBox + Redis + Chrome** — `.r-kc.run` carries Keycloak's own `docker stats` line per run (alone, masked in
  `.out`); the budget beside the others is not measured; unsaid unless RED wants Keycloak-alone.
- **Nimbus JOSE+JWT 10.9.1 / oauth2-oidc-sdk 11.38.2 advisories** — no source read (the Spring page's verdict this lane: 0 of 229 on the pin).
- **The signature check in depth** — U24 (*JWT, Fully Decoded*, S4B).
