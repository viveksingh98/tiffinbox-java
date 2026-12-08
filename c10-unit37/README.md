# Course 10 · Unit 37 — CSRF with SPAs (HARNESS unit: labelled copies; `c10-tiffinbox` UNCHANGED)

**What this folder is.** Unit 37 shows where a single-page app's CSRF token lives and why a request shaped like a page script's gets four oh
three on a copy that keeps the token in a cookie. It is a HARNESS unit (the brief's ⚑S6-2): `c10-tiffinbox` is not edited; `before/` and
`after/` are links to `../c10-unit36/after` (= `c10-tiffinbox`, tree `a5f505e7`; byte for byte, .r-build.out:3). Every copy named K, KL, KP, SPA,
OFF, BR is a **LABELLED HARNESS COPY** — `after/` + `harness/ProbeS6.java` + one hook line, ONE start property `--probe.s6.csrf=…` (made by
`harness/mktp37.py`, .r-build.out:4, .r-build.out:5) — never TiffinBox. TiffinBox itself is named only for S (as shipped) and BR0.

Run the receipts: `bash c10-unit37/receipts.sh` (JDK 25, Maven offline over the seed `m2-seed-c10-s5b`, openssl, perl, git, zsh). It builds
`after/` and the labelled copy, runs the curl rows (`harness/u37.sh`), the exercise under bash and `zsh -f`, a scan and `harness/chk37.py`,
and writes `receipts.md5`. Ports 127.0.0.1:21760-21764 only (the core rows one JVM at a time on 21760; the four exercise start lines at
once on 21761-21764). No browser runs in this unit (see UNMEASURED).

## The BLOCK — filed under `spring-security-complete/_research/ev37-2026-12-08/`
1. **The harness copied, built over the seed, 0 downloads:** `after/` and the labelled copy, exit 0, Downloading 0 (.r-build.out:1, .r-build.out:2);
   the copy adds `ProbeS6.java` and one line, the web jar's libraries are the same set (.r-build.out:6). Every receipts run rebuilds both.
2. **S / K / KP / SPA / BR / BR0 (+ OFF) ×3 with the filed script** (`harness/u37.sh` = the probe's `u37.sh` with the changes its head
   names): the three receipts runs (`f/rec1-bash32.txt`, `f/rec2-bash5.txt`, `f/rec3-sealed.txt`; their `.r-core.out` copies
   `f/rec1/`, `f/rec2/`, `f/rec3/`) — r1 = r2 = r3 by `diff` and md5 (the jar-md5 lines are not in the captures). **The KP label is fixed
   (BLUE #878):** the page value is printed with its LENGTH and named by it — KP's page value is 36 characters = raw (.r-core.out:38), K's and
   SPA's 96 = masked (.r-core.out:24, .r-core.out:52).
7. **CSRF DEBUG on every start, CsrfFilter's `Invalid CSRF token` lines counted PER REQUEST** (BLUE #879): every 403 this unit credits to
   the token carries "CsrfFilter lines for THIS request: 1" on its own line — S (.r-core.out:11, .r-core.out:12), K (.r-core.out:22, .r-core.out:25, .r-core.out:26,
   .r-core.out:27), KP (.r-core.out:36, .r-core.out:40), SPA (.r-core.out:52, .r-core.out:54, .r-core.out:55), BR's Basic write (.r-core.out:81) and **BR0's**
   (.r-core.out:88, with CsrfFilter's own line .r-core.out:90); every 200 carries 0.
3. **The wrong solution KP (the plain handler alone), the first write after sign-in, ×3:** the jar holds 0 after sign-in (.r-core.out:35) and
   the first write answers 403 with one CsrfFilter line (.r-core.out:36); the same in the exercise's `wrong-plain` run (.r-exercise.out:5).
6. **`--probe.s6.csrf=off`, the first PATCH with NO token, ×3 — the `csrf.disable()` wrong answer, measured before the card** (BLUE
   #872): 28 filters (.r-core.out:68); the tokenless write → 200 and the stored price moves (.r-core.out:74); in the exercise's `wrong-off`
   run the tokenless write answers 200 (.r-exercise.out:4). On this copy Spring Security's own `GET /login` answers 500 (.r-core.out:69, unit 36's
   finding; the 500's cause is not read here) and the form fields posted by curl sign Asha in (.r-core.out:71).
5. **`XSRF-TOKEN`'s `Expires`** is quoted only as the header's VALUE: `Expires=Thu, 01 Jan 1970 00:00:10 GMT` on the sign-in's
   clearing `Set-Cookie` (.r-core.out:19). No duration word is spoken for it anywhere.
4. **OPTIONAL — a real page script in sealed Chrome: NOT RUN.** The lane spent its time on (1)-(3), (5)-(7), the exercise and the receipts;
   (4) is UNMEASURED, so the notes offer ONLY the curl hook ("a request shaped like a page script's"). No sentence below says "the
   browser", "Chrome" or "a page script" did anything.

## Today's anchor against the probe's rows (the base moved: `afd28d0` → `a5f505e7`)
The probe took `u37-r1` on the anchor at `afd28d0` (no SameSite key). Every row here is re-taken on today's anchor (`a5f505e7`, which carries
`server.servlet.session.cookie.same-site: lax`). Compared row by row with the probe's `u37-r1` (`_research/ev37-2026-12-08/f/probe-vs-today.txt`,
printed by `diff` after both are cut to the same labels):
```
facts: probe 39 · today 39
1,2c1,2
< S GET /login Set-Cookie: JSESSIONID=<masked>; Path=/; HttpOnly|
< S POST /login Set-Cookie: JSESSIONID=<masked>; Path=/; HttpOnly|
---
> S GET /login Set-Cookie: JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax|
> S POST /login Set-Cookie: JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax|
9c9
< K POST /login Set-Cookie: XSRF-TOKEN=(empty); Expires=Thu, 01 Jan 1970 00:00:10 GMT; Path=/|JSESSIONID=<masked>; Path=/; HttpOnly|
---
> K POST /login Set-Cookie: XSRF-TOKEN=(empty); Expires=Thu, 01 Jan 1970 00:00:10 GMT; Path=/|JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax|
18c18
< KP POST /login Set-Cookie: XSRF-TOKEN=(empty); Expires=Thu, 01 Jan 1970 00:00:10 GMT; Path=/|JSESSIONID=<masked>; Path=/; HttpOnly|
---
> KP POST /login Set-Cookie: XSRF-TOKEN=(empty); Expires=Thu, 01 Jan 1970 00:00:10 GMT; Path=/|JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax|
27c27
< SPA POST /login Set-Cookie: XSRF-TOKEN=(empty); Expires=Thu, 01 Jan 1970 00:00:10 GMT; Path=/|XSRF-TOKEN=<masked>; Path=/|JSESSIONID=<masked>; Path=/; HttpOnly|
---
> SPA POST /login Set-Cookie: XSRF-TOKEN=(empty); Expires=Thu, 01 Jan 1970 00:00:10 GMT; Path=/|XSRF-TOKEN=<masked>; Path=/|JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax|

diff exit 1 · lines differing: probe-only 5 · today-only 5
```

**Does the `XSRF-TOKEN` cookie carry SameSite under the key?** No: its bytes are `XSRF-TOKEN=<masked>; Path=/` with no `SameSite` and no
`HttpOnly` (.r-core.out:17, .r-core.out:18); the key reaches `JSESSIONID` only (`…; HttpOnly; SameSite=Lax`, .r-core.out:19). The key names the session
cookie (`server.servlet.session.cookie`); `CookieCsrfTokenRepository` writes its own cookie.

## The rows (`.r-core.out`, by curl — every write is "a request shaped like a page script's", never "a page" or "the browser")
| row | what is started | what it shows | capture |
|---|---|---|---|
| S | TiffinBox as shipped (29 filters) | no `XSRF-TOKEN` on any answer, jar 0; the page value (96, masked) in `X-CSRF-TOKEN` → 200, stored 101; the same value in `X-XSRF-TOKEN` → 403; none → 403 | .r-core.out:4, .r-core.out:5, .r-core.out:9, .r-core.out:10, .r-core.out:11, .r-core.out:12 |
| K | copy, `cookie` (`CookieCsrfTokenRepository.withHttpOnlyFalse()`, default handler) | `GET /login` sets `XSRF-TOKEN` (no HttpOnly); the sign-in CLEARS it; the first JSON GET sets none; jar 0 → the first write 403 (empty header), and that 403 answer sets a new `XSRF-TOKEN`; after a page load: masked 96 → 200, raw 36 → 403, `X-CSRF-TOKEN` → 403, none → 403 | .r-core.out:17, .r-core.out:19, .r-core.out:20, .r-core.out:21, .r-core.out:22, .r-core.out:24, .r-core.out:25, .r-core.out:26, .r-core.out:27 |
| KL | copy, `cookie` again | the sign-in's `Location` `/` followed before any write: 404, no `_csrf`, nothing set, jar 0; the first write 403 | .r-core.out:60, .r-core.out:63, .r-core.out:64, .r-core.out:65 |
| KP | copy, `cookieplain` (same repository, plain handler) | jar 0 → the first write 403; the page value is 36 = raw → 200; raw cookie 36 → 200; `X-CSRF-TOKEN` → 403 | .r-core.out:35, .r-core.out:36, .r-core.out:38, .r-core.out:39, .r-core.out:40 |
| SPA | copy, `spa` (`csrf.spa()`) | the sign-in clears AND re-sets `XSRF-TOKEN`; jar 1 → the first write with the raw cookie value (36) → 200, stored 111; masked 96 in the header → 403; `X-CSRF-TOKEN` → 403; none → 403 | .r-core.out:47, .r-core.out:49, .r-core.out:50, .r-core.out:52, .r-core.out:54, .r-core.out:55 |
| OFF | copy, `off` (`csrf.disable()`) | 28 filters; the tokenless first write → 200, stored 116 | .r-core.out:68, .r-core.out:74 |
| BR | copy, no switch + a per-run RSA public key (resource server on, 31 filters) | bearer token for Ravi, no CSRF token → 200, mealsPerDay 3 read back; Basic as Ravi, no token → 403; malformed bearer → 401 `Bearer error="invalid_token"` | .r-core.out:77, .r-core.out:79, .r-core.out:80, .r-core.out:81, .r-core.out:83 |
| BR0 | TiffinBox, no key (no resource server) | the same bearer token, no CSRF token → 403, one CsrfFilter line | .r-core.out:87, .r-core.out:88, .r-core.out:90 |

## Whose words
- Every 403 credited to the token here: **CsrfFilter's** (Spring Security), by its own line `CsrfFilter : Invalid CSRF token found for
  <host>/api/v1/customers/Ravi` (.r-core.out:23) and the per-request count of 1 beside each. The 403's JSON body
  `{"status":403,"error":"Forbidden","path":…}` is the shape of Spring Boot's error answer; which class wrote it is NOT read here.
- Every 200 is TiffinBox's handler (the stored price read back by Asha by Basic is the witness, S6.b); 0 CsrfFilter lines beside each.
- The 401 for the malformed bearer: its `WWW-Authenticate: Bearer error="invalid_token", error_description="An error occurred while
  attempting to decode the Jwt: Malformed token"` comes from the resource-server chain (Spring Security's OAuth2 resource server, on only
  in BR); which class writes it is not read here (.r-core.out:83).
- The 500 on the OFF copy's `GET /login`: Spring Security's own sign-in page on a copy with CSRF off (unit 36's finding); its cause is not
  re-read here.
- The sign-in form Asha uses in every row is **Spring Security's own** `/login` page (curl reads its hidden `_csrf` and posts the fields;
  on OFF that page answers 500, so curl posts the fields without it);
  the page value used in the header rows is the hidden `_csrf` of **Spring Security's own** `GET /logout` page. No page here is the copy's
  or the harness's own.

## Notes for the script writer
- **Hook (curl, measured ×3 by the receipts, on the LABELLED HARNESS COPY K / SPA — not TiffinBox):** "On a copy that keeps the token in a
  cookie, a request shaped like a page script's echoes the cookie into a header: four oh three. The cookie holds the raw token; the
  default handler wants the masked one — and right after sign-in there is no cookie at all. One line, csrf dot spa: two hundred."
  (K: jar 0 .r-core.out:21, first write 403 .r-core.out:22, raw 36 → 403 .r-core.out:25 vs masked 96 → 200 .r-core.out:24; SPA: jar 1 .r-core.out:49, raw 36 →
  200 .r-core.out:50; one start property changed.) The browser wording ("a page script copies the cookie") is NOT offered: BLOCK (4) did not run.
  Alternative: "A bearer token needs no CSRF token: two hundred. The same request by Basic: four oh three." (.r-core.out:79, .r-core.out:81).
- **`confusion`** — TiffinBox keeps its token in the session: no `XSRF-TOKEN` on any answer (.r-core.out:5, .r-core.out:7, .r-core.out:9); its
  header is `X-CSRF-TOKEN` (200, .r-core.out:10); `X-XSRF-TOKEN` → 403 (.r-core.out:11). Every cookie variant moves the header to `X-XSRF-TOKEN` and
  refuses `X-CSRF-TOKEN` (.r-core.out:26, .r-core.out:40, .r-core.out:54).
- **`raw`** — the cookie holds the raw token (36 characters, .r-core.out:25); the default (Xor) handler wants the masked one (96 characters,
  .r-core.out:24) and refuses the raw (403, .r-core.out:25); the plain handler takes the raw (.r-core.out:39) and its page value is itself raw (36,
  .r-core.out:38).
- **`deferred`** — the sign-in CLEARS the cookie (`XSRF-TOKEN=(empty); Expires=Thu, 01 Jan 1970 00:00:10 GMT; Path=/`, .r-core.out:19: the 1970
  date is the deletion VALUE, S6.e) and the first JSON GET after it sets none (.r-core.out:20): the jar holds 0 (.r-core.out:21). Following the
  sign-in's `Location` (`/`) sets none either: it answers 404, no hidden `_csrf`, jar 0, and the first write after it is 403 (row KL:
  .r-core.out:60, .r-core.out:63, .r-core.out:64, .r-core.out:65 — curl, "a request shaped like a browser landing"; TiffinBox has no page at `/`).
  **Measured, new since the probe:** the first write's 403 answer itself carries a fresh `XSRF-TOKEN=<masked>; Path=/` (.r-core.out:22,
  .r-core.out:65) — the cookie arrives with the refusal, so a script's retry would have a value to echo; on K that raw value is still refused
  (.r-core.out:25), on KP the raw cookie value is accepted (.r-core.out:39). A retry right after the 403 was NOT run as its own row.
- **`spa`** — `csrf.spa()`: the sign-in clears AND re-sets it (.r-core.out:47), jar 1 (.r-core.out:49), the raw value in the header → 200
  (.r-core.out:50), the masked one in the header → 403 (.r-core.out:52), no header → 403 (.r-core.out:55).
- **`bearer`** — ARGUED, not a Chrome row: a bearer token is a credential a browser does not attach by itself, so the resource server's chain
  skips the CSRF check for bearer requests only — shown by curl: bearer, no token → 200 (.r-core.out:79, read back .r-core.out:80); Basic in the
  same JVM, no token → 403 (.r-core.out:81). On TiffinBox (no resource server) the same bearer token → 403 by CsrfFilter (.r-core.out:88,
  .r-core.out:90).
- **`rule`** — ARGUED, a decision rule, not a Chrome row: CSRF stays on wherever a browser attaches the credential by itself (session
  cookie, Basic, remember-me).
- **`receipts`** — the course's own clients send `X-CSRF-TOKEN` from the signed-in `GET /logout` page because TiffinBox's repository is the
  session's (.r-core.out:10); switching the anchor to a cookie variant would turn that header into 403 (.r-core.out:26). That is why unit 37 is a
  harness unit (⚑S6-2).
- **Numbers, each printed by a shipped command:** 36 / 96 characters (`u37.sh`: `${#v}` of the cookie value from the jar, `wc -c` of the
  page's hidden `_csrf`; .r-core.out:25, .r-core.out:24); 0 → 1 cookies after sign-in (`u37.sh`: `awk` over the jar's `XSRF-TOKEN` rows; K .r-core.out:21
  vs SPA .r-core.out:49); 29 / 31 filters (`lib37.sh` `chain()`: the names in the chain's DEBUG line counted; S .r-core.out:4, BR
  .r-core.out:77); 28 on the OFF copy (.r-core.out:68).
- **Harness-only facts (labelled):** K / KL / KP / SPA / OFF / BR exist only as the labelled copy's start properties; the per-run RSA key and the
  minted token (`harness/JwtMint.java`) are the harness's, in 600 files, never printed. TiffinBox ships none of them.
- **dur words:** 0. The 1970 date is a VALUE.
- **The exercise card (25 words):** "The copy's first script-shaped write after sign-in gets four oh three. Fix it on the server; a tokenless
  write must still get four oh three."

## The exercise (≤ 25 words on the card)
Broken = copy K (`exercise/args`: `--probe.s6.csrf=cookie`); solution = `csrf.spa()` (`exercise/solution/args`: `--probe.s6.csrf=spa`).
`exercise/check.sh` (behavioural, by curl; bash AND `zsh -f`) starts the copy, Asha signs in, the first write echoes the cookie into
`X-XSRF-TOKEN`, then a tokenless write. It REQUIRES all four: the first write 200 AND stored 211 AND the tokenless write 403 AND stored still
211 (ev36's lesson, RED #904: a check that names a status must require it). Broken FAILS (.r-exercise.out:2, .r-exercise.out:6); solution PASSES
(.r-exercise.out:3, .r-exercise.out:7). The wrong answers FAIL and are refused BY NAME from what the run measured: `csrf.disable()` — "CSRF off is
not a fix" (the tokenless write 200, .r-exercise.out:4, .r-exercise.out:8); the plain handler alone — "the handler is not the missing cookie" (jar 0, first
write 403, .r-exercise.out:5, .r-exercise.out:9). The two wrong answers are also the check's plants of a broken route: a route answering 200 to the
tokenless write (`wrong-off`) and a route answering 403 to the fixed write (`broken`, `wrong-plain`) are each red.

## The receipts (`bash receipts.sh`)
Three runs, md5-equal (`receipts.md5`; `f/rec1-bash32.txt` bash 3.2, `f/rec2-bash5.txt` bash 5, `f/rec3-sealed.txt` bash 3.2 in a sealed
sparse `git clone --shared` in a path with a space). `harness/chk37.py`: every check green, each red on its own plant (`.r-chk.out`). The
secrets gate (`_research/ev37-2026-12-08/scripts/secrets37.py`) over the shipped captures with a plant that fails it (`f/gate37.txt`).

## Stale / owed elsewhere (listed, not edited here)
- `c10-unit36/README.md` repeats RED #895: its notes (`:96`, "the same-site page always ATTACHED") say the same-site page carried her cookie on the new anchor, while
  `c10-unit36/.r-chrome.out:14` says the store's cookie was no longer the sign-in's ("still the sign-in's: false").
- `c10-unit36/README.md` RED #896: the attack copy's sign-in form is the harness's (a form `cdp36.mjs` writes), not the copy's own.
- `c10-unit36/exercise/check.sh:25` RED #904: the check does not require every status it names.

## UNMEASURED
- BLOCK (4): a real page script (a static page on the same origin reading `document.cookie`, calling `fetch`) in sealed Chrome — not run;
  "a page script copies the cookie" is not voiced.
- Whether the JSON 403 body is written by Spring Boot's error controller (its shape only is read).
- The cause of the OFF copy's `GET /login` 500 (unit 36's filed frame is not re-read).
- Whether the course's other clients (units' own receipts) would break under a cookie repository: argued from K / KP / SPA's `X-CSRF-TOKEN`
  403s, not run.
