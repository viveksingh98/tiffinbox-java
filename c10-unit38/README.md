# c10-unit38 — CORS and Security Together (`38-cors-and-security-together`)

**A HARNESS unit (⚑S6-3).** `c10-tiffinbox` is NOT edited: `before/` and `after/` both link to `../c10-unit36/after`, which is
`c10-tiffinbox` byte for byte (`.r-build.out:3`). TiffinBox declares no CORS at all (`.r-build.out:8`: 0 lines naming cors in
`TiffinBoxSecurity`, 0 files naming `CorsConfigurationSource` / `addCorsMappings` / `@CrossOrigin`) and keeps it that way: it has no page on
another origin. Every CORS row below runs on a **LABELLED HARNESS COPY** (never called TiffinBox) made by `harness/mktp38.py`: after/ +
`harness/ProbeS6.java` + ONE line in `TiffinBoxSecurity` (`.r-build.out:4`), placed BEFORE the anchor's `authorizeHttpRequests(...)` call
(`.r-build.out:6`; unit 37 put its hook after `webAuthn(...)`: the wrong answer's OPTIONS rule must be registered before the anchor's
`anyRequest()`). With no start property set the copy's chain is the anchor's (29 filters). The copy reads four start properties
(`.r-build.out:5`); both trees build offline over `m2-seed-c10-s5b`, Downloading 0 (`.r-build.out:1`, `.r-build.out:2`); same 193-entry lib set (`.r-build.out:7`).

| label | tree + start properties | what changes |
|---|---|---|
| **C0** | TiffinBox as shipped (after/) | nothing — no CorsFilter, no CORS mapping |
| **C1** | copy, `--probe.s6.mvccors=O` | Spring MVC's CORS mapping: `/api/**` for O, GET POST PATCH, headers Content-Type X-CSRF-TOKEN Idempotency-Key |
| **C2** | copy, C1 + `--probe.s6.cors=chain` | + `http.cors(withDefaults())` — the ONE thing changed vs C1 |
| **C3** | copy, `--probe.s6.mvccors=* --probe.s6.cred=true --probe.s6.cors=chain` | `allowCredentials(true)` with the origin `*` |
| **W** | copy, C1 + `--probe.s6.optpermit=true` | `requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()` ahead of the anchor's rules, NO `http.cors` — the exercise's wrong answer |

O = `http://127.0.0.1:21778` (the page's origin), E = `http://localhost:21779` (another origin): **header values only** — nothing listens
there. Every row is **curl's** (S6.c): a preflight row is "a request shaped like a browser's preflight", never "the browser".

## Runs of record
`receipts.sh` (one JVM at a time for `core`, port 21770; the exercise's four starts at once per shell, 21771-21774). Captures `.r-build.out`,
`.r-core.out`, `.r-exercise.out`, `.r-scan.out`, `.r-chk.out`; md5 in `receipts.md5`; timing and load only in `.r-*.run`. Run ×3 with equal
md5 for all five captures: bash 3.2, bash 5, and a sealed sparse `git clone --shared` in a path with a space (bash 3.2) — so every row of
`.r-core.out` is r1 = r2 = r3 by md5, the mapped-write rows included in all three. CORS DEBUG (`org.springframework.web.cors`,
`org.springframework.web.filter.CorsFilter`) and the chain's DEBUG line on every start.

**Against the probe (anchor `afd28d0`, 2026-12-08; today's anchor `a5f505e7` carries `same-site: lax`):** `compare38.py` over the probe's
`u38-r2` and today's `.r-core.out` — every row both captures carry (chain count, each preflight's status + `Access-Control-*` /
`WWW-Authenticate` headers, each GET's status + allow-origin, each form write + witness, each mapped write + stored price) is the same:
```
same    C0 chain: probe 29 filters | today 29 filters
same    C0 preflight O: probe 401 WWW-Authenticate=Basic body {"status":401,"error":"Unautho | today 401 WWW-Authenticate=Basic body {"status":401,"error":"Unautho
same    C0 preflight E: probe 401 WWW-Authenticate=Basic body {"status":401,"error":"Unautho | today 401 WWW-Authenticate=Basic body {"status":401,"error":"Unautho
same    C0 GET O: probe 200  | today 200 
same    C0 GET E: probe 200  | today 200 
same    C0 form write O: probe 302 witness 200 | today 302 witness 200
same    C0 form write E: probe 302 witness 200 | today 302 witness 200
same    C0 mapped write O: probe 200 stored 131 | today 200 stored 131
same    C0 mapped write E: probe 200 stored 132 | today 200 stored 132
same    C1 chain: probe 29 filters | today 29 filters
same    C1 preflight O: probe 401 WWW-Authenticate=Basic body {"status":401,"error":"Unautho | today 401 WWW-Authenticate=Basic body {"status":401,"error":"Unautho
same    C1 preflight E: probe 401 WWW-Authenticate=Basic body {"status":401,"error":"Unautho | today 401 WWW-Authenticate=Basic body {"status":401,"error":"Unautho
same    C1 GET O: probe 200 Access-Control-Allow-Origin=O | today 200 Access-Control-Allow-Origin=O
same    C1 GET E: probe 403  | today 403 
same    C1 form write O: probe 302 witness 200 | today 302 witness 200
same    C1 form write E: probe 302 witness 200 | today 302 witness 200
same    C1 mapped write O: probe 200 stored 131 | today 200 stored 131
same    C1 mapped write E: probe 403 stored 131 | today 403 stored 131
same    C2 chain: probe 30 filters | today 30 filters
same    C2 preflight O: probe 200 Access-Control-Allow-Origin=O Access-Control-Allow-Methods=GET,POST,PATCH Access-Control-Allow-Headers=content-type, x-csrf-token Access-Control-Max-Age=1800 | today 200 Access-Control-Allow-Origin=O Access-Control-Allow-Methods=GET,POST,PATCH Access-Control-Allow-Headers=content-type, x-csrf-token Access-Control-Max-Age=1800
same    C2 preflight E: probe 403  body Invalid CORS request | today 403  body Invalid CORS request
same    C2 GET O: probe 200 Access-Control-Allow-Origin=O | today 200 Access-Control-Allow-Origin=O
same    C2 GET E: probe 403  | today 403 
same    C2 form write O: probe 302 witness 200 | today 302 witness 200
same    C2 form write E: probe 302 witness 200 | today 302 witness 200
same    C2 mapped write O: probe 200 stored 131 | today 200 stored 131
same    C2 mapped write E: probe 403 stored 131 | today 403 stored 131
same    C3 chain: probe 30 filters | today 30 filters
same    C3 preflight O: probe 200  | today 200 
same    C3 preflight E: probe 200  | today 200 
same    C3 GET O: probe 500  | today 500 
same    C3 GET E: probe 500  | today 500 
same    C3 form write O: probe 302 witness 500 | today 302 witness 500
same    C3 form write E: probe 302 witness 500 | today 302 witness 500
same    C3 mapped write O: probe 500 stored None | today 500 stored None
same    C3 mapped write E: probe 500 stored None | today 500 stored None
rows compared 36 · same 36 · differ 0 · rows only today: 9 (W)
```
**No row differed from the probe's.** Rows only today has: W (the wrong answer), the anonymous OPTIONS rows, the GET and the write with no
`Origin`, the per-request log attribution, the CorsFilter's place. The form write's `Location` is printed today (`/dashboard`), not in the probe.
**A finding of the receipts runs:** the `Allow` header's method ORDER differed between two starts of the same copy (W's anonymous
OPTIONS: `PATCH,GET,HEAD,OPTIONS` in one run, `GET,HEAD,PATCH,OPTIONS` in the next — `_research/ev38-2026-12-09/f/rec2a-*`), so `u38.sh` prints
every `Allow` list sorted (`Allow(sorted)=`); the set of methods, not their order, is the fact.

## Notes for the script writer

**Hook (measured ×3 by curl; BLOCK (4), Chrome's own preflight, was NOT run — so the curl wording stands, the browser wording is not offered):**
"Spring MVC allows the page's origin — and a request shaped like the browser's preflight still gets four oh one: it carries no credentials,
and the security chain answers first. One line, http dot cors: two hundred, with the allow headers."
- C1 preflight from O → 401, `WWW-Authenticate: Basic realm="Realm"` (`.r-core.out:31`), with C1's MVC mapping live — the GET from O carries
  `Access-Control-Allow-Origin: O` (`.r-core.out:38`).
- C2 (one line added) preflight from O → 200, `Access-Control-Allow-Origin: O`, `-Allow-Methods: GET,POST,PATCH`, `-Allow-Headers:
  content-type, x-csrf-token`, `-Max-Age: 1800` (`.r-core.out:56`).

**Beats, each with its row:**
- `callback` — Course 6 U19's LIVE line ("For a simple GET, CORS decides what the page may read, not whether the server runs") with its
  qualifier kept (C10-12). Unit 38 states which case each row shows (⚑S6-4 below).
- `notsecurity` — C0 (TiffinBox as shipped): the GET from either origin runs and answers 200 with **no** `Access-Control-Allow-Origin`
  (`.r-core.out:13`, `.r-core.out:14`): the server ran and wrote no allow-origin header. That a browser then keeps the answer from the page is
  Course 6 U19's Chrome row (`19-cors-and-preflight.md:133`, visit 4) — a call-back, not a row here (BLUE #873). The form write to
  `/customers` (Asha's session + the page's `_csrf`) lands from EITHER origin on C0 (`.r-core.out:18` → witness `.r-core.out:19`), on C1
  (`.r-core.out:43` → `.r-core.out:44`) and on C2 (`.r-core.out:68`): CORS governs only the mapped paths and what a page may read; stopping a
  forged write is the CSRF token's job (unit 36).
- **⚑S6-4, the narrower truth, BESIDE U19's line, never against it:** on a MAPPED path, Spring refuses an unlisted `Origin` server-side —
  the GET from E → 403 (`.r-core.out:39`), the PATCH from E → 403 `Invalid CORS request` (`.r-core.out:47`) and the stored price STAYS 131
  (`.r-core.out:48`; the same on C2: `.r-core.out:72`, `.r-core.out:73`); a request with NO `Origin` is never asked — the same PATCH with no
  `Origin` → 200, stored 133 (`.r-core.out:49`, `.r-core.out:50`). On C0 (no mapping) the PATCH from E → 200, stored 132 (`.r-core.out:22`,
  `.r-core.out:23`) — U19's no-rule case. Whether the handler ran on the refused GET is not visible from a GET; the mapped WRITE's
  witness decides it for the write. Nothing under Course 6 is edited; U19's recap / card wording is Vivek's call (FOR VIVEK, #874).
- `preflight` — a preflight carries no credentials, so the chain answers before Spring MVC's mapping is read: C1 → 401 from O AND from E
  (`.r-core.out:31`, `.r-core.out:33`), the same 401 as C0 with no mapping at all (`.r-core.out:6`, `.r-core.out:8`).
- `cors` — `http.cors(withDefaults())` puts a CorsFilter in the chain: **29 → 30 filters** (C1 `.r-core.out:29`, C2 `.r-core.out:54`), the
  CorsFilter at position 5 of 30, after HeaderWriterFilter, before CsrfFilter — read off the chain's own DEBUG line (`.r-core.out:55`). It
  reads Spring MVC's mapping (no `CorsConfigurationSource` bean in the copy). A plain OPTIONS with no `Origin` still meets the chain: 401
  (`.r-core.out:60`).
- `reject` — another origin on C2: the preflight from E → 403, body `Invalid CORS request`, one `DefaultCorsProcessor : Reject:
  'http://localhost:21779' origin is not allowed` line for that request (`.r-core.out:58`, `.r-core.out:59`); MVC's own reject on C1 (no
  CorsFilter) carries the same words (`.r-core.out:51`).
- `credentials` — C3, `*` with `allowCredentials(true)`: the start succeeds (`.r-core.out:78`, 30 filters `.r-core.out:79`) and **every request
  to the mapped API answers 500** — from O (`.r-core.out:88`), with no `Origin` (`.r-core.out:90`), the write with no `Origin` (`.r-core.out:99`),
  even the witness GETs (`.r-core.out:92`); each 500 has two `IllegalArgumentException` lines (one at the CorsFilter frame, one in the
  DispatcherServlet's `Servlet.service()` line). Spring Framework's words: "When allowCredentials is true, allowedOrigins cannot contain
  the special value "*" since that cannot be set on the "Access-Control-Allow-Origin" response header…", frame
  `CorsFilter.doFilterInternal(CorsFilter.java:91)` (`.r-core.out:101`). Its preflights → 200 with no `Access-Control-*` header (`.r-core.out:81`).
  Course 6's 500 again, now with the chain.
- `rule` — TiffinBox declares none: no allow-origin header is ever written (`.r-core.out:13`); that no page of another origin reads it is
  ARGUED from that, not a Chrome row.
- `pays` — C10-12 (Course 6 S4 CARRIED, the `*` 500, now under the chain; U19's thesis re-measured with its qualifier); unit 04's `cors`
  row ("dropped as unused (U38's)") — TiffinBox keeps none.

**Whose words, per status:**
- **401** (C0 / C1 preflight; C0-C3 anonymous OPTIONS) — the entry point's: `WWW-Authenticate: Basic realm="Realm"` on that answer
  (`.r-core.out:6`) and 0 CORS log lines for that request (`.r-core.out:7`). The JSON body's writer (`{"status":401,…}`) is **UNMEASURED**.
- **403 with `Invalid CORS request`** — Spring Framework's `DefaultCorsProcessor` (its `Reject:` DEBUG line, 1 per refused request: `.r-core.out:59`).
  On C2 the preflight's caller is the CorsFilter — INFERRED from the status: an anonymous preflight that reached Spring MVC would have met the
  chain's 401 first (C1 `.r-core.out:33`); no frame was read. On C1 / W the caller is Spring MVC (there is no CorsFilter: `.r-core.out:29`, `.r-core.out:104`).
- **403 on the GET from E** (C1 `.r-core.out:39`, C2 `.r-core.out:64`) — one `Reject:` line for that request; body not printed.
- **500** — Spring Framework's `IllegalArgumentException` (above); the JSON 500 body's writer is UNMEASURED.
- **200 with the allow headers** — Spring's CORS processing (C2 via the CorsFilter; W via Spring MVC, which also adds an `Allow` header: `.r-core.out:106`).
- **302** on the form write — TiffinBox's controller (Location `/dashboard`), witness = the stored row read back by Asha (S6.b).

**Numbers (each by a shipped command):** 29 → 30 filters (`chain`, `corspos` in `harness/u38.sh`); 401 / 200 / 403 / 500 (the rows
above); `Max-Age` **1800** — a header VALUE (S6.e), no duration word (`.r-core.out:56`); **2 origins** (O and E, the `Origin` header values).

**The exercise card (20 words):** "The page's origin is allowed in Spring MVC, but its preflight gets four oh one. Fix it in the chain."
- broken = C1 (`exercise/args`): FAIL, preflight 401 (`.r-exercise.out:2`; zsh `.r-exercise.out:6`).
- solution = `http.cors(withDefaults())` (C2, `exercise/solution/args`): PASS — 200 AND the allow headers naming O, PATCH, x-csrf-token
  AND another origin's 403 AND an anonymous OPTIONS still 401 (`.r-exercise.out:3`; zsh `.r-exercise.out:7`).
- **wrong solution refused BY NAME** — `requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()` (W, `exercise/wrong-options/args`),
  measured before this README's card was written (`meas/u38-m1` and the first receipts run, 2 of 2 equal), then in each of
  the three receipts runs: the preflight from O then reaches Spring MVC and gets 200 with the allow headers
  (`.r-core.out:106`), E gets MVC's 403 (`.r-core.out:108`) — but every OPTIONS is opened: an anonymous OPTIONS with no `Origin` → **200** on the
  API path (`.r-core.out:110`) and on `/dashboard` (`.r-core.out:111`), where C1 / C2 answer 401. The check fails it on that NAMED row and
  refuses it by name: "opening every OPTIONS is not CORS in the chain" (`.r-exercise.out:4`; zsh `.r-exercise.out:8`).
- a planted broken route (C3's credentials with `*`, `exercise/plant-star/args`) shows the check red on the allow headers (`.r-exercise.out:5`; zsh `.r-exercise.out:9`).
- `exercise/check.sh` requires every status it names; behaviour first; bash AND `zsh -f`.

**Harness-only facts (labelled as such on screen):** every CORS mapping, `http.cors`, the credentials copy and W live only in the labelled
copy; O / E are header values; the ports are masked on panels (`<port>`, `<host>`); session cookie and CSRF token values never printed
(600 files; the scan reads 0 for every shape: `.r-scan.out`).

**Duration words:** 0 (`Max-Age: 1800` is a header value — S6.e).

## UNMEASURED
- **Chrome's own preflight (BLOCK (4), optional) — NOT RUN.** No "the browser's preflight" line is offered; the hook stays "a request shaped
  like the browser's preflight". Any "the page cannot read it" line is U19's Chrome call-back (`:133`), not a row here (BLUE #873).
- The writer of the JSON 401 / 500 bodies.
- The CorsFilter as the caller of C2's 403 (inferred from the status, no frame read).
- Whether the handler ran on a refused GET (not visible on a GET; the mapped write's witness decides it for the write).
- Why C3's preflights answer 200 with no `Access-Control-*` header and no exception line (`.r-core.out:81`) — measured, cause unread.
- W's anonymous OPTIONS `/actuator/env` → 404 (`.r-core.out:112`, body "No static resource actuator/env.") — measured; the owner-only Actuator
  rule is not reached for OPTIONS on W, but which handler wrote the 404 is unread.

## Stale / owed elsewhere (NOT edited here)
- Unit 36's README `:96` (RED #895: its notes say the same-site page carried her cookie on the new anchor; `.r-chrome.out:14` says the
  store's cookie was no longer the sign-in's).
- Unit 36: its copy's sign-in form is the harness's (RED #896).
- `c10-unit36/exercise/check.sh:25` (RED #904).
- Course 6 U19 recap `:194` / card `:191` — FOR VIVEK (#874), a wording call on a published video; nothing edited.

## Files
`receipts.sh` · `receipts.md5` · `.r-*.out` · `harness/` (`ProbeS6.java`, `mktp38.py`, `build.sh`, `lib38.sh`, `u38.sh`, `ex38.sh`,
`chk38.py`, `guard.sh`, `gate.sh`) · `exercise/` (`check.sh`, `args`, `solution/`, `wrong-options/`, `plant-star/`). chk38: `.r-chk.out:55`, `.r-chk.out:56`.
