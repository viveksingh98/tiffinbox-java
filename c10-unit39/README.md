# Course 10 · Unit 39 — Security Headers (`39-security-headers`) (ANCHOR CHANGE on unit 36's after + the labelled harness page)

**An ANCHOR CHANGE (⚑S6B-1).** `c10-tiffinbox` gains ONE `headers(...)` call in `TiffinBoxSecurity`: two header lines on every answer,
`Content-Security-Policy: frame-ancestors 'none'` and `Referrer-Policy: same-origin`. `before/` = unit 36's `after` (tree `a5f505e7`, =
`../c10-unit36/after` byte for byte) and `after/` = the edited `c10-tiffinbox` byte for byte (.r-build.out:3). Both are real trees.
Each header's attack is shown FIRST, on a **LABELLED HARNESS COPY** (`harness/README.md`'s first line: "HARNESS — a page TiffinBox never
serves", .r-build.out:16): `harness/mktp39.py` makes `tp` = `before/` + `harness/ProbeS6B.java` + ONE hook line, and `tpx` = `after/` + the same
two (.r-build.out:13, .r-build.out:14). A copy started with a switch is never called TiffinBox. TiffinBox is named only for `before/`'s chain (row A,
TiffinBox BEFORE this unit) and `after/`'s chain (row X, TiffinBox AFTER). Both copies build offline over `m2-seed-c10-s5b`, Downloading 0 (.r-build.out:1).

| row | tree + start properties (always `--probe.s6.page=on`: the harness's labelled page) | what it is |
|---|---|---|
| A | `tp`, no switch | TiffinBox BEFORE this unit: the pin's defaults (`X-Frame-Options: DENY`, `nosniff`, no CSP, no Referrer-Policy) |
| B | `tp` + `--probe.s6.frame=off` | LABELLED HARNESS COPY: X-Frame-Options switched off (A's one-switch twin: the framing attack) |
| F | `tp` + `frame=off` + `csp=frame-ancestors 'none'` | LABELLED HARNESS COPY: B plus the policy alone (B's one-switch twin; the exercise's solution) |
| X | `tpx`, no switch | TiffinBox AFTER this unit: `after/`'s chain, the two new lines (read whole, not a pair) |
| SO | `tp` + `--probe.s6.frame=sameorigin` | LABELLED HARNESS COPY: `frameOptions(f -> f.sameOrigin())` — the exercise's wrong answer (BLOCK (6)) |
| PP | `tp` + `permissions=camera=(), microphone=(), geolocation=()` | LABELLED HARNESS COPY: a Permissions-Policy list WITHOUT `publickey-credentials-get` (BLOCK (8)) |

## The edit set (the diff of record, counted by command in `.r-build.out`)
- 3 files, +67 / -0 (.r-build.out:5): `TiffinBoxSecurity.java` +11 (three code lines — `.headers(h -> h .contentSecurityPolicy(c ->
  c.policyDirectives("frame-ancestors 'none'")) .referrerPolicy(r -> r.policy(ReferrerPolicy.SAME_ORIGIN)))` —
  the rest a Javadoc paragraph and a comment, .r-build.out:9), `SecurityHeadersTest.java` (new, 2 `@Test`, .r-build.out:11), the anchor README's
  dated note. The `HeadersConfigurer` methods were read off `spring-security-config-7.1.3.jar` first (`javap`: `contentSecurityPolicy(Customizer)`,
  `ContentSecurityPolicyConfig.policyDirectives(String)`, `referrerPolicy(Customizer)`, `ReferrerPolicyConfig.policy(ReferrerPolicy)`,
  `FrameOptionsConfig.sameOrigin()`; `_research/ev39-2026-12-09/jar-read.txt`). No migration; `application.yaml` unchanged (.r-build.out:12).
- Kept: the pin's `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `X-XSS-Protection: 0`, the no-store cache trio (every answer's
  header list before / after, .r-core.out:22 and the lines after it).
- NOT added (argued from the S6B probe's captures, `_research/s6b-probe-2026-12-09/`): `default-src` / `script-src` (Spring Security's sign-in
  page carries an inline script — the passkey button's; with `default-src 'self'` the button made 0 requests vs 1, and the hash Chrome asks for
  changed per load — probe `u39c-r1-D:54,61,67`, `derive.txt:12-14`); HSTS (unit 40); `Permissions-Policy` (scope, not taught here — row PP).
- `mvn -o -B clean verify` WITH the ITs ×3 on a `cp -c` copy of this tree, exit 0 each, Downloading 0: web 177 / ITs 15 / client 6 / issuer 2,
  `SecurityHeadersTest` 2/0F0E, the ITs' Flyway history 9 rows each (`_research/ev39-2026-12-09/verify-v1.txt`, `verify23.txt`). Plants (`harness/plants39.sh`,
  `_research/ev39-2026-12-09/plants.txt`), each red on its own assertion line, control green: the CSP line removed → red on the two
  Content-Security-Policy assertions (`SecurityHeadersTest.java:45`, `:55`); the Referrer line removed → red on the two Referrer-Policy
  assertions (`:46`, `:56`); control green (2 / 0 failures).

## The rows (`.r-core.out` by curl; `.r-chrome.out` in sealed headless Chrome — Chrome's own words)
- **Every answer before / after (curl, `harness/u39h.sh`):** six answers — `/login`, `/dashboard` (Asha), `/api/v1/customers/Ravi` and its
  `If-None-Match: "v0"` 304, the stylesheet and its `If-Modified-Since` 304 — each: status lines equal, body bytes equal, lines only before 0,
  only after 2, and the two read `Content-Security-Policy: frame-ancestors 'none'` and `Referrer-Policy: same-origin` (.r-core.out:18,
  .r-core.out:33, .r-core.out:48, .r-core.out:51, .r-core.out:73, .r-core.out:76).
- **A — TiffinBox BEFORE (the hook's tree):** a page on the SAME site (the harness's `frame.html` on `http://localhost:<attacker>`) frames
  `/dashboard` → `net::ERR_BLOCKED_BY_RESPONSE` and Chrome's words "Refused to display 'http://localhost:<port>/' in a frame because it set
  'X-Frame-Options' to 'deny'." (.r-chrome.out:20); from ANOTHER site (`127.0.0.1`) the frame gets `/dashboard` → 302 (.r-chrome.out:25) and the refused
  frame is the sign-in page (.r-chrome.out:27) — "the dashboard from the same site; the sign-in page from another". The run's assertions
  (.r-chrome.out:70 and the four lines after it). The labelled page's `text/plain` script refused under `nosniff` (.r-chrome.out:33). Passkey button 1
  request (.r-chrome.out:57). Leaving `/dashboard` for another site, Chrome sent `Referer: http://localhost:<port>/` (.r-chrome.out:44).
- **B — LABELLED HARNESS COPY, X-Frame-Options off:** the same-site frame gets `/dashboard` 200 (.r-chrome.out:94) and the frame's own title read
  inside it: `Dashboard · TiffinBox` (.r-chrome.out:99) — Asha's signed-in dashboard inside another page. From another site the frame holds the
  sign-in page, not her data (.r-chrome.out:103).
- **F — LABELLED HARNESS COPY, B + `frame-ancestors 'none'`:** refused in the policy's words "Framing 'http://localhost:<port>/' violates the
  following Content Security Policy directive: "frame-ancestors 'none'". The request has been blocked." (.r-chrome.out:173), Chrome's issue
  `kURLViolation directive=frame-ancestors` (.r-chrome.out:175).
- **X — TiffinBox AFTER (the new anchor, `after/`'s chain):** header list `X-Frame-Options: DENY` + `Content-Security-Policy: frame-ancestors
  'none'` + `Referrer-Policy: same-origin` (.r-chrome.out:238); the same-site framer refused in CSP's words (.r-chrome.out:252, .r-chrome.out:254), NO
  "'X-Frame-Options' to 'deny'" line (.r-chrome.out:304); passkey button 1 request (.r-chrome.out:293); no Referer (.r-chrome.out:280); asserted per run (.r-chrome.out:306
  and the four lines after it). C10-17 in the browser on the new anchor: two `fetch` calls of `/api/v1/customers/Ravi` from her page, both
  from the network, `If-None-Match` not sent, 200, ETag `"v0"`, `no-store` (.r-chrome.out:279 and the line before it).
- **SO — LABELLED HARNESS COPY, `frameOptions sameOrigin` (BLOCK (6), the exercise's wrong answer):** curl's header list carries
  `X-Frame-Options: SAMEORIGIN` (.r-chrome.out:317); Chrome's words for the same-site framer (another port is another ORIGIN): "Refused to display
  'http://localhost:<port>/' in a frame because it set 'X-Frame-Options' to 'sameorigin'." (.r-chrome.out:331) — no `kURLViolation` line (.r-chrome.out:379).
  The check FAILS it on BOTH named rows: (ii) the X-Frame-Options line, and (i) no frame-ancestors refusal.
- **PP — LABELLED HARNESS COPY, a list without `publickey-credentials-get` (BLOCK (8), optional, run):** header `Permissions-Policy: camera=(),
  microphone=(), geolocation=()` (.r-chrome.out:391); the passkey button's requests to `/webauthn/`: 1, as on A (.r-chrome.out:442).
- NetLog (`netlog6.py`, by event type): TCP connects OFF loopback 0 in every Chrome of every row — counted by `chk39.py` (.r-chk.out:63).
- **C10-17 by curl on the new anchor:** Course 9's ETag answer under the chain's `no-store` (.r-core.out:37); `If-None-Match: "v0"` → 304
  (.r-core.out:51); the stylesheet keeps Course 6's own cache line `Cache-Control: max-age=31536000` (a value) (.r-core.out:62) and its
  `If-Modified-Since` → 304 (.r-core.out:76).

## Whose words
| what | whose | where |
|---|---|---|
| "Refused to display … 'X-Frame-Options' to 'deny'." | Chrome's (its log, source `other`) — the header is Spring Security's default writer's | .r-chrome.out:20 |
| "Framing … violates the following Content Security Policy directive: "frame-ancestors 'none'"…" + `kURLViolation directive=frame-ancestors` | Chrome's (its log, source `security`, + an Audits issue) — the header is TiffinBox's `headers(...)` call (X) or the harness switch (F) | .r-chrome.out:252, .r-chrome.out:173 |
| "Refused to display … 'X-Frame-Options' to 'sameorigin'." | Chrome's — the header is the harness copy's switch, never TiffinBox's | .r-chrome.out:331 |
| "Refused to execute script from '…/probe39/typed' because its MIME type ('text/plain') is not executable…" | Chrome's — the page and the script are the harness's | .r-chrome.out:33 |
| `frame.html`, `r.html` | the harness's (written per run, served by the JDK's `jwebserver`) | `harness/u39.sh` |
| `/probe39/page`, `/probe39/typed` | the harness's (`ProbeS6B.java`), never TiffinBox's | `harness/ProbeS6B.java` |
| the sign-in page and its passkey button | Spring Security's own (`/login`, `/login/webauthn.js`) | .r-chrome.out:57 |
| `X-Frame-Options: DENY`, `nosniff`, `X-XSS-Protection: 0`, the no-store trio | Spring Security's defaults on this pin | .r-core.out:22 |

## Notes for the script writer
Every number below is printed by a shipped command (each cite is the line that prints it), or is named as the S6B probe's filed capture. Chrome's verdicts are Chrome's words.
- **Hook (BEFORE tree, A; the one-switch control B):** "Another page on the same site puts Asha's dashboard in a frame. With one header switched
  off on a labelled copy, her dashboard loads inside the attacker's page. With Spring Security's default, Chrome refuses: X-Frame-Options,
  deny." — B: .r-chrome.out:94, .r-chrome.out:99; A: .r-chrome.out:20. "Same site" is voiced because the cross-site frame shows the sign-in page, not the
  dashboard (.r-chrome.out:103); never "any site can frame her dashboard".
- **The after beat (AFTER tree, X):** "On the TiffinBox this unit ships, Chrome refuses in the policy's words: frame-ancestors none." — .r-chrome.out:252,
  .r-chrome.out:254; no X-Frame-Options refusal line in that run (.r-chrome.out:304), though `X-Frame-Options: DENY` is still sent (.r-chrome.out:238).
- `promise`: each header's attack first, on a labelled harness page — the page, the framer and the scripts are the harness's, never TiffinBox's.
- `frame` (B): Asha's dashboard inside another page, read inside the frame (.r-chrome.out:99).
- `deny` (A): Chrome's "Refused to display… 'deny'" (.r-chrome.out:20) — "the dashboard from the same site; the sign-in page from another" (.r-chrome.out:25, .r-chrome.out:27).
- `ancestors` (F): `frame-ancestors 'none'` refuses alone, with X-Frame-Options off (.r-chrome.out:173).
- `shipped` (X): the refusal now in CSP's words; `X-Frame-Options: DENY` still sent (.r-chrome.out:238).
- `sniff`: on A the labelled page's `text/plain` script is refused (.r-chrome.out:33); the "run as a script without nosniff" half is the S6B probe's
  row C (probe `u39c-r1-C:34`, ×3), not re-taken here — cite it as the probe's.
- `inline` / `login`: the probe's rows D (`u39c-r1-D:33,54,61`) — the page's OWN inline script refused under `default-src 'self'`, never voiced as
  an attacker's script; on Spring Security's sign-in page the passkey button then makes 0 requests vs 1, and the hash changes per load (the
  script carries the CSRF token — that this is WHY is inferred). **Guard, spoken:** "the policy TiffinBox ships stops framing only; it is not what
  blocks an injected inline script — and a nonce was not tried." Never "CSP cannot work with Spring's page". On the new anchor the passkey
  button still makes 1 request (.r-chrome.out:293).
- `referrer` (A vs X): origin vs none (.r-chrome.out:44 vs .r-chrome.out:280).
- `cache` (C10-17): "under the chain's `no-store`, two `fetch` calls from her page sent no `If-None-Match`" (.r-chrome.out:279) — never "Chrome never
  sends it". Course 9 U20's reload-and-304 is called back as Course 9's tree, never contradicted ("Course 9's reload got its 304; under Spring
  Security's `no-store`, two `fetch` calls from her page sent no tag"). curl's 304 for a client that sends the tag (.r-core.out:51). The stylesheet
  keeps its own cache line (`max-age=31536000`, a value — .r-core.out:62) and its 304 (.r-core.out:76). `private, no-cache` is a decision NOT taken
  (UNMEASURED): a stored copy of a signed-in user's rows outlives her sign-out, for one small JSON body saved per request.
- Permissions-Policy is SCOPE, not taught: TiffinBox sends none. Two rows exist, each named for what it is: a policy that blocks
  `publickey-credentials-get` breaks the passkey button (probe PP, `u39c-r1-PP:57-62`); a list WITHOUT that feature left the button's request
  count at 1, as on A (.r-chrome.out:442; a harness copy). Neither row makes TiffinBox send a Permissions-Policy.
- Every value (`max-age=31536000`, `Expires: 0`, `max-age=0`) is a header VALUE, never a span of time. No duration word.
- On screen: ports masked; every copy labelled; "TiffinBox" only for rows A (before) and X (after).
- **The exercise card (19 words):** "On the labelled copy, another page frames Asha's dashboard. Make Chrome refuse the frame without turning X-Frame-Options back on."

## The exercise (≤ 25 words on the card)
`exercise/check.sh DIR` starts the labelled copy `tp` with `DIR/args`, signs Asha in in sealed Chrome and opens the same-site framer. PASS only
if BOTH (i) Chrome's `kURLViolation directive=frame-ancestors` for that framer AND (ii) curl's header list on `/dashboard` has NO
`X-Frame-Options` line. Broken = `exercise/args` (B: `frame=off`) FAILS (.r-exercise.out:2); solution = `exercise/solution/args` (F) PASSES
(.r-exercise.out:3); wrong answers REFUSED BY NAME: `default-src 'self'` alone — "with default-src 'self' alone, Chrome still framed her
dashboard" (.r-exercise.out:4); `frameOptions sameOrigin` — "X-Frame-Options is back on: the task forbids it" (.r-exercise.out:5). The same four under
`zsh -f` (.r-exercise.out:6, .r-exercise.out:7, .r-exercise.out:8, .r-exercise.out:9). The broken start line is the planted broken route: the check is red on it.

## The receipts (`bash receipts.sh`)
`build`, `core`, `chrome`, `exercise`, `scan`, `chk` — md5 in `receipts.md5`; three runs md5-equal (bash 3.2, bash 5.3.9, bash 3.2 in a sealed
sparse `git clone --shared` in a path with a space — `_research/ev39-2026-12-09/f/`). `chk39.py`: every check green, each red on its own plant
(.r-chk.out:64). Scan: every shape count 0, the generated-value scan CLEAN (.r-scan.out:7). Ports 127.0.0.1:21780-21789 only.

## BLOCK ev39 — what was done (filed under `spring-security-complete/_research/ev39-2026-12-09/`)
1. Edit set + tests + plants + `verify` ×3 — above.
2. X on the new anchor ×3 and A / B / F ×3 on the harness: the three receipts runs (md5-equal `chrome` capture), each run asserting its EXPECT.
3. S10.23: the dated read `_research/advisory-2026-12-08/advisory/advisory-read-2026-12-08.txt` (fetched 2026-12-07T23:28:42Z) stands until
   2026-12-16; this run is before 2026-12-14, so no new read. This unit adds no dependency (the web jar's lib names equal, .r-build.out:17).
4. Units 09 / 13 / 21: RED #970's `git grep` re-run over D's `c10-unit*` (trees aside) at `5bc2ec7` (`_research/ev39-2026-12-09/grep970.txt`):
   3 lines — `c10-unit02/README.md:112-113` (prose naming the pin's header lines) and `c10-unit02/harness/chk02.py:137` (a count, ≥ 6, of the
   pin's six header names in unit 02's moved lines — the new lines are not among the six names, and unit 02's capture is of unit 02's own
   trees). No receipt of units 09 / 13 / 21 names a header line. The per-answer header-line comparison on TiffinBox's own answers (above:
   exactly the two new lines, every other line and every body byte count equal) and the passkey button on the new anchor (1 request, .r-chrome.out:293)
   were measured here. **Units 09 / 13 / 21's own filed Chrome captures were NOT re-taken on the new tree** — owed (below).
5. CSP's value and the stylesheet's `max-age` only as values — above.
6. `SAMEORIGIN` on B ×3 (row SO, three receipts runs) — FAILS the check on the named rows; Chrome's words printed (.r-chrome.out:331).
7. OPTIONAL Chrome RELOAD of the Course 9 ETag route on Course 10's tree — NOT RUN; no reload sentence is offered.
8. OPTIONAL Permissions-Policy list without `publickey-credentials-get` ×3 — row PP: the passkey button made 1 request, as on A (.r-chrome.out:442).
   The decision follows the row: TiffinBox still ships no Permissions-Policy (scope, not taught; a list buys nothing measured here).
9. The scan: the S6B probe's FIXED `scan.sh` with a value planted WITHOUT a final newline — HIT before CLEAN was trusted
   (`_research/ev39-2026-12-09/scanplant.txt`); the secrets v4 gate with a failing plant over the shipped captures + README (`f/gate39.txt`).

## Stale / owed elsewhere (NOT edited here)
- Earlier notes that list `c10-tiffinbox`'s response headers without the two new lines describe the tree before this unit (the anchor README's
  dated note says so). `c10-unit02/README.md:112-113` names the pin's header set (unit 02's trees — not stale for its own trees).
- Units 09 / 13 / 21: their filed Chrome captures re-taken on the new tree and diffed per response — owed (BLOCK (4) as RED #970 restated it).
- Carried from unit 38's README "stale / owed": unit 36's README :96 (#895), its sign-in form is the harness's (#896),
  `c10-unit36/exercise/check.sh:25` (#904); Course 6 U19 recap `:194` / card `:191` — FOR VIVEK (#874), a wording call on a published
  video. None touched by this unit.

## UNMEASURED
- A nonce-based or hash-based `script-src` (not tried); the no-fallback rule of `default-src` for `frame-ancestors` (only the row "Chrome still
  framed her dashboard" is measured, probe W).
- Chrome's RELOAD (a navigation, then a reload) of a Course 9 ETag route on Course 10's tree (optional row (7) not run).
- `private, no-cache` on the per-user API (a decision not taken; no capture).
- Why the sign-in page's inline-script hash changes per load (the CSRF token inferred).
- Units 09 / 13 / 21's own Chrome captures on the new tree (owed).
