# Course 10 · Unit 36 — CSRF: The Attack, Then the Defence (ANCHOR CHANGE on unit 35's after + the labelled attack copy)

**What this folder is.** Unit 36 forges the form post Course 6 promised, in a sealed headless Chrome and by curl, and shows what stops it.
`c10-tiffinbox` is edited (one key, one Javadoc line, one new test); `before/` is unit 35's `after/` (tree `12ac714d`) and `after/` is the
edited anchor, both real trees (`after/` = `c10-tiffinbox` byte for byte, .r-build.out:4). `attack/` is the labelled attack copy — **CSRF OFF, never
run as TiffinBox** (its README's first line) — `before/` + `attack/ProbeS6.java` + one hook line, ONE start switch `--probe.s6.csrf=off`
(made by `harness/mktp36.py`, never shipped as TiffinBox; .r-build.out:15). It is NOT `after/`.

Run the receipts: `bash c10-unit36/receipts.sh` (JDK 25 with `jwebserver`, Maven offline over the seed `m2-seed-c10-s5b`, openssl, perl,
node, Google Chrome). It builds `after/`, `before/` and the attack copy, counts the diff of record, runs the curl rows (`harness/u36.sh`,
`u36c.sh`, `u36x.sh`, `u36e.sh`), the Chrome rows (`harness/u36b.sh` + `cdp36.mjs` + `netlog6.py`), the exercise under bash and `zsh -f`, a
scan and `harness/chk36.py`, and writes `receipts.md5`. Ports 127.0.0.1:21750-21759 only (three Chrome rows run at once, each its own
TiffinBox / attacker / DevTools port).

## The edit set (the diff of record, counted by command in `.r-build.out`)
- `application.yaml` — ONE key under `server.servlet.session`: `cookie.same-site: lax` (+ a comment block saying what it does and does not
  do) (.r-build.out:11).
- `DashboardPage` — the class Javadoc's false line "The form carries no CSRF token: Course 10's subject." replaced by what the page carries
  (a hidden `_csrf` in the `th:action` form, a new masked value per load); 0 code lines (.r-build.out:12).
- `CsrfSameSiteTest` — new, 2 tests (RANDOM_PORT, the form sign-in): the sign-in's `Set-Cookie` carries `SameSite=Lax`; a form post with
  Asha's cookie and NO `_csrf` → 403 and no row, the same post with the page's `_csrf` → 302 `/dashboard` and the row (.r-build.out:13).
- The anchor README's dated note. `TiffinBoxSecurity` untouched (CSRF was already on), no migration (.r-build.out:14). 4 files (.r-build.out:6).

## The BLOCK — filed under `spring-security-complete/_research/ev36-2026-12-08/` (the first lane's WIP, then this finish)
1. DECLARED first (`DECLARED.txt`). `mvn -o -B clean verify` WITH the ITs ×3 (`captures/verify-v1..v3.txt`), exit 0 each, Downloading 0:
   web 175 / ITs 15 / client 6 / issuer 2; both Flyway history pins at 9 rows. Plants (`captures/plants.txt`): the key removed → red
   `CsrfSameSiteTest.sessionCookieIsSameSiteLax:85`; `csrf.disable()` planted → red `forgedFormPostIsRefused:94`; control green. ONE fresh
   verify on the committed tree: `f/verify-f1.txt`: exit 0, web 175 / ITs 15 / client 6 / issuer 2, `CsrfSameSiteTest` 2/0, both Flyway pins 9 rows, Downloading 0.
8. Units 09 / 13 / 21 (RED #881; the orchestrator's ruling, FACTORY-NEXT 2026-12-08 20:10): **no behaviour change measured in units 09 / 13 /
   21's Chrome rows (`r8/` capture names: `r8/u09-compare.txt`, `r8/u13-compare.txt`, `r8/u21-compare.txt`, how in `r8/README-r8.txt`); their
   whole receipts were NOT run green on the new anchor.** Their checks pin texts the key changes (listed under "Stale by the new anchor"), and
   unit 21's shipped receipts already read `after/ = c10-tiffinbox: no` at `afd28d0` (`r8/first-try/u21-receipts.txt`). Those units ship their
   own `after/` trees, which this commit does not touch.
2. u36 A / B and u36c on the new anchor ×3 (`meas/u36-r1..r3`, `meas/u36c-r1..r3`, r1 = r2 = r3) — re-read in every receipts run (`.r-core.out`).
3. Chrome ×3 on the new anchor, the attack copy and the defended no-switch copy (`meas/u36b-r1..r3-anchor|attack|tp-noswitch`), each with the
   event-type `netlog6.py`: TCP connects OFF loopback 0 in every run — re-read in every receipts run (`.r-chrome.out` c1-c3).
4. The wrong solution (the attack copy + `same-site=lax`) ×3, the same-site step FIRST, the order printed (`meas/u36b-r1..r3-attack-lax-same-first`;
   `.r-chrome.out` c4) — before the card was written.
5. The remember-me cookie under the key: `remember-me=<masked>; Expires=<date>; Max-Age=1209600; Path=/; HttpOnly` — no SameSite (.r-core.out:44).
   **Decided: left as is, named** (the key reaches the session cookie only; setting it needs code beyond one key and its own Chrome rows).
9. MEASURED ×3 (`meas/u36b-r1..r3-anchor-cross-then-get`; `.r-chrome.out` c5): after the blocked cross-site post, an authenticated GET
   `/dashboard` in the same Chrome → 302 → `/login` 200 (.r-chrome.out:147).
10. CsrfFilter at DEBUG, its `Invalid CSRF token` lines counted per request: 1 for every 403 credited to the token (.r-core.out:11, .r-core.out:14,
   .r-chrome.out:13), 0 for every 302 (the line after .r-core.out:16).
Earlier units on the new anchor, once each per receipts run: unit 35's hook row — Ravi's own price → 403 "only the owner sets a price"
(.r-core.out:53), stored 120 (.r-core.out:54); unit 32's rename → 200, Ravindra 200, Ravi 404 (.r-core.out:56, .r-core.out:57).

## The rows (`.r-core.out` by curl — "a request shaped like …"; `.r-chrome.out` in Chrome — Chrome's own verdict word per request)
| row | answer | capture |
|---|---|---|
| A: the new anchor's chain | 29 filters | .r-core.out:3 |
| A: Asha's form sign-in, `Set-Cookie` | `JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax` | .r-core.out:5 |
| A: the add-customer page | hidden `_csrf`, 96 characters; two loads, two values; no CSRF cookie | .r-core.out:6 · .r-core.out:7 · .r-core.out:8 |
| A1: a request shaped like another site's form post (Asha's cookie, the four fields, `Origin` of another site, NO `_csrf`) | 403 `text/html` 275 bytes, 1 CsrfFilter line, Mallory 404 | .r-core.out:10 · .r-core.out:11 · .r-core.out:12 |
| A1: the same for a JSON client | 403 `{"status":403,"error":"Forbidden","path":"/customers"}` | .r-core.out:14 |
| A2: the same post WITH the page's `_csrf` | 302 `/dashboard`, Malini 200 | .r-core.out:16 · .r-core.out:18 |
| A3: the FIRST page's `_csrf`, after a second page was served | 302, Manoj 200 (masking, not rotation) | .r-core.out:20 · .r-core.out:22 |
| B: the attack copy, switch on | 28 filters; cookie WITHOUT SameSite (it is `before/`'s); the same request 302, Mallory 200 | .r-core.out:25 · .r-core.out:27 · .r-core.out:29 · .r-core.out:31 |
| C: the attack copy WITHOUT its switch (the one-switch control) | 29 filters, 403, Mallory 404 | .r-core.out:34 · .r-core.out:38 · .r-core.out:40 |
| Chrome c1, the new anchor: cross-site page, cookie fresh | 403 · `JSESSIONID BLOCKED SchemefulSameSiteLax` | .r-chrome.out:11 |
| Chrome c1: same-site page (localhost, another port) | 403 · `JSESSIONID ATTACHED` | .r-chrome.out:16 |
| Chrome c1: cross-site page, cookie older than the wait | 403 · BLOCKED SchemefulSameSiteLax; Xavier / Yusuf / Zoya 404 | .r-chrome.out:22 · .r-chrome.out:29 |
| Chrome c2, the attack copy: `/login` | 500 — the copy signs Asha in with a form the harness writes (same origin) | .r-chrome.out:39 · .r-chrome.out:40 |
| Chrome c2: cross fresh · same site · cross older | 302 ATTACHED · 302 ATTACHED · 302 BLOCKED SchemefulSameSiteUnspecifiedTreatedAsLax | .r-chrome.out:43 · .r-chrome.out:50 · .r-chrome.out:58 |
| Chrome c2: witnesses | Xavier 200 · Yusuf 200 · Zoya 404 | .r-chrome.out:67 · .r-chrome.out:68 · .r-chrome.out:69 |
| Chrome c3, the copy WITHOUT its switch: cross fresh · same · older | 403 ATTACHED · 403 ATTACHED · 403 BLOCKED …UnspecifiedTreatedAsLax; Xavier, Yusuf 404 | .r-chrome.out:81 · .r-chrome.out:86 · .r-chrome.out:92 · .r-chrome.out:99 · .r-chrome.out:100 |
| Chrome c4, the copy + `same-site=lax`, same-site FIRST | order `same cross`; same 302 ATTACHED → Yusuf 200; cross 302 BLOCKED SchemefulSameSiteLax → Xavier 404 | .r-chrome.out:104 · .r-chrome.out:113 · .r-chrome.out:130 · .r-chrome.out:120 · .r-chrome.out:129 |
| Chrome c5, the new anchor: cross post, then GET /dashboard | 403 BLOCKED; then 302 → `/login` 200; Xavier 404 | .r-chrome.out:143 · .r-chrome.out:147 · .r-chrome.out:151 |
| NetLog (every Chrome row) | TCP connects OFF loopback 0 | .r-chrome.out:27 · .r-chrome.out:65 · .r-chrome.out:97 |

## Whose words
| answer | whose | read off |
|---|---|---|
| the tokenless post's 403 (`text/html`, 275 bytes) | `CsrfFilter`'s refusal (its DEBUG line `Invalid CSRF token found for <host>/customers`, 1 per request); the HTML body's maker NOT read | .r-core.out:13 |
| `{"status":403,"error":"Forbidden","path":"/customers"}` | Spring Boot's error-body shape, on `CsrfFilter`'s refusal (1 line for that request) | .r-core.out:14 |
| `{"detail":"only the owner sets a price",…}` 403 | TiffinBox's (`CustomerPatches`, unit 35) | .r-core.out:53 |
| 302 `/dashboard` after an add | TiffinBox's add-customer handler (read off the Location only) | .r-core.out:16 |
| 302 → `/login` (c5) | the form sign-in's redirect for a request without a session (inferred from the Location; Spring Security's entry point not traced) | .r-chrome.out:147 |
| `/login` 500 on the attack copy | Spring Security's default sign-in page with CSRF off on this pin — the filed WebAuthn NPE frame only (`_research/s6-probe-2026-12-08/captures/u36d-r1.txt:10`) | .r-chrome.out:39 |
| witness 404 `{"detail":"no customer named …"}` | TiffinBox's not-found problem detail | .r-core.out:12 |
| BLOCKED / ATTACHED and their reasons | Chrome's own words (DevTools `Network.requestWillBeSentExtraInfo`) | .r-chrome.out:11 |

## Notes for the script writer
- **Hook — the browser hook may be offered** (BLOCK (3) is green ×3 on both halves): "In Chrome, the attacker's page posts the form: on the
  defended TiffinBox four oh three; on the labelled copy, Xavier is a customer." — defended (the copy without its switch, cookie fresh):
  403 · ATTACHED (.r-chrome.out:81), Xavier 404 (.r-chrome.out:99); labelled copy: 302 · ATTACHED (.r-chrome.out:43), Xavier 200 (.r-chrome.out:67). Said with
  the cookie's age named ("soon after she signs in"), no number. On the NEW anchor the same page's post never carries her cookie (BLOCKED
  SchemefulSameSiteLax, .r-chrome.out:11) and the 403 is still `CsrfFilter`'s (.r-chrome.out:13).
- **The curl hook beside it**: "Asha is signed in. A request shaped like another site's form post — her cookie, the four fields, no token:
  four oh three, and no Mallory. Switch the token check off on a labelled copy: the same request, and Mallory is a customer." (.r-core.out:10,
  .r-core.out:12 vs .r-core.out:29, .r-core.out:31; the one-switch control .r-core.out:38).
- Beats, each with its line in the receipts as shipped:
  `promise` — Course 6 U22's line (the script lane's; not a capture here). `forge` — the attacker page: four hidden fields, `onload`
  submit, served by `jwebserver` as `text/html` (`harness/u36b.sh` `page()`; Chrome's request .r-chrome.out:43). `cookie` — Chrome attaches
  what it holds: on the copy (no SameSite) ATTACHED cross-site with the cookie fresh (.r-chrome.out:43), BLOCKED …UnspecifiedTreatedAsLax once
  the cookie is older than the wait (.r-chrome.out:58); the same-site page always ATTACHED (.r-chrome.out:50). `token` — the hidden `_csrf`, 96
  characters, a new value per load (.r-core.out:6, .r-core.out:7), an older page's value still good (.r-core.out:20) — masking, not rotation.
  `refused` — 403, `CsrfFilter`'s words, no Mallory (.r-core.out:10, .r-core.out:13, .r-core.out:12). `copy` — the course's only CSRF-off tree; it
  breaks the sign-in page (.r-chrome.out:39), so the copy signs Asha in WITHOUT Spring Security's `/login` page (on-screen line: "the copy signs
  Asha in with a form of its own — its /login page fails with CSRF off") (.r-chrome.out:40). `samesite` — one key; on the copy WITH the key
  the cross-site post is BLOCKED even with the cookie fresh → no Xavier (.r-chrome.out:120, .r-chrome.out:129), **the same-site post still
  ATTACHED → Yusuf 200** (.r-chrome.out:113, .r-chrome.out:130): SameSite narrows WHO can forge, the token stops it. `pays` — the anchor: cookie
  `…; SameSite=Lax` (.r-core.out:5), token on, three Chrome pages refused (.r-chrome.out:11, .r-chrome.out:16, .r-chrome.out:22).
- **What SameSite does NOT stop, exactly:** (a) a page on the SAME site — `localhost` on another port — still sends the cookie and, with the
  token off, still writes (Yusuf 200, .r-chrome.out:130); (b) it is not checked by TiffinBox at all: on the new anchor every refused post is
  `CsrfFilter`'s, with or without the cookie (.r-chrome.out:11 BLOCKED and .r-chrome.out:16 ATTACHED both 403); (c) the **remember-me cookie is left
  WITHOUT SameSite** under the key (.r-core.out:44) — named, not set (BLOCK (5)).
- **(9), worded as that row:** "after the blocked post, Asha's next page in the same browser asks her to sign in again" (.r-chrome.out:143 then
  .r-chrome.out:147) — the attacker page cost her the session; it added nothing (Xavier 404, .r-chrome.out:151). No wider sign-out claim.
- Numbers, each derived by a shipped command: 29 → 28 filters (`lib36.sh` `chain()`: .r-core.out:3, .r-core.out:25); 96-character token (`wc -c`
  of the page's value: .r-core.out:6); 275 bytes (`wc -c` of the 403 body: .r-core.out:10); 0 CSRF cookies (.r-core.out:8); 1 CsrfFilter line per
  refused request (.r-core.out:11); 4 form fields (`u36b.sh` `page()`, the attacker-pages line in `.r-chrome.out`); statuses 403 / 302 / 404 /
  500 / 200 as cited. The wait's value is the harness's (`u36b.sh` `AGED`, the brief's Numbers line), never spoken; "fresh" / "older" only with
  the cookie's age as the subject; no name for Chrome's treatment of a cookie without SameSite beyond its own reason word.
- Harness-only / copy-only facts, labelled on screen: the attack copy (`attack/`, CSRF OFF), its `/login` 500, the attacker pages and
  `jwebserver`, the harness's own sign-in form, the DevTools verdict words.
- Exercise card (24 words): "On the labelled copy, attacker pages on another site and on the same site both add customers. Make both fail
  without touching the forms."

## The exercise (≤ 25 words on the card)
Card: "On the labelled copy, attacker pages on another site and on the same site both add customers. Make both fail without touching
the forms." The learner's file is the copy's start line: `exercise/args` (broken: `--probe.s6.csrf=off`, the token check off);
`exercise/solution/args` (the switch removed — empty); `exercise/refused/args` (the switch kept + `same-site=lax`). `check.sh` is the
Chrome PAIR: the same-site page FIRST (Yusuf), then the page on another site (Xavier), both soon after the sign-in; PASS only on Yusuf 404
AND Xavier 404 with both posts seen by Chrome (behaviour first). Broken FAIL (.r-exercise.out:2, .r-exercise.out:5); solution PASS (.r-exercise.out:3,
.r-exercise.out:6); SameSite alone REFUSED BY NAME — "SameSite is not CSRF protection: the same-site page still posts" (.r-exercise.out:4,
.r-exercise.out:7). bash AND `zsh -f`.

## The receipts (`bash receipts.sh`)
Three runs of record, md5-equal: bash 3.2 (publish), bash 5.x, bash 3.2 in a sealed sparse `git clone --shared` in a path with a space
(`spring-security-complete/_research/ev36-2026-12-08/f/`). `receipts.md5` lists build, core, chrome, exercise, scan, chk. The NetLog's
other counts (URL requests by host class, loopback connects) and the favicon fetches vary run to run: they are kept in `.r-chrome.run`,
not in the capture; the claim is TCP connects OFF loopback 0.

## Stale by the new anchor (listed, not edited; each line printed)
- READMEs quoting the session cookie without SameSite: `c10-unit09/README.md:64`, `:68`, `:91`; `c10-unit16/README.md:35`;
  `c10-unit17/README.md:48`, `:67`, `:91`.
- Checks that pin it (BLOCK (8)'s pins — the reason those receipts are NOT green on the new anchor, with no behaviour change):
  `c10-unit09/harness/chk09.py:68`, `:101` ("SameSite (none set)" in Chrome's store), `:102`; `c10-unit16/harness/chk16.py:68`, `:70`;
  `c10-unit17/harness/chk17.py:72`, `:143`, `:146`; and each of units 09 / 13 / 21's checks that pin the tree identity / edit-set counts.
- `c10-tiffinbox/README.md:3040` ("The form carries no CSRF token: Course 10's subject.") and `:3132` (no `SameSite`) — Course 6's dated
  sections, history of their tree.
- BLUE #881's "unit 21's `after/` = `c10-tiffinbox`" — stale since unit 22.

## UNMEASURED
- The edge of Chrome's window for a cookie without SameSite, and its name (exemption reason empty) — never a number.
- The 403 HTML body's maker (275 bytes, not read).
- Strict vs Lax on the `oauth2` provider's return on TODAY's anchor (measured only on unit 21's tree + the key, `r8/u21-compare.txt`).
- The remember-me cookie under a SameSite setting (not set).
- Units 09 / 13 / 21: whole receipts, exercises and plants on the key (stopped or environment-broken; see BLOCK (8)).

S10.23: the dated advisory read of 2026-12-08 stands until 12-16 (`_research/advisory-2026-12-08/advisory/advisory-read-2026-12-08.txt`).
