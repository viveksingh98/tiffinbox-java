# Course 10 · Unit 16 — Session Fixation and Concurrency Control

**No anchor change** (⚑S3-2). `before/` and `after/` point at `../c10-unit14/after` — the same tree as `../c10-tiffinbox` (git tree
`66b9e4a0…`, checked by the `build` capture). TiffinBox already ships every fixation defence this unit shows. What runs here is a
**labelled copy** of the anchor, named as a copy everywhere:

| folder | what it is |
|---|---|
| `copy/` | THE LABELLED COPY: the anchor's `TiffinBoxSecurity.java` with ONE labelled block reading `copy16.*` switches (`copy16.fixation=none`, `copy16.url-rewriting=true`, `copy16.max-sessions=N`, `copy16.prevents-login=true`) and `Copy16.java` (`copy16.allow-semicolon=true` relaxes the firewall's `;` rule, `copy16.publisher=true` adds `HttpSessionEventPublisher`, and `/copy16/whoami` answers the principal and the **md5** of the session id — never the id). With no switch given the copy runs the anchor's chain. |
| `refused-edit/` | ⚑S3-2's anchor edit, refused: `maximumSessions(1)` + `HttpSessionEventPublisher` in `TiffinBoxSecurity.java`, and its test `ConcurrentSessionsTest` apart. Never applied to the anchor — the receipts run it on a scratch copy of `after/` inside `.harness/`. |
| `exercise/` | the exercise (see its README): broken, solution, and the wrong solution refused by name. |
| `harness/` | `lib16.sh` (start / stop / sign-in / whoami helpers; ids and cookies as md5 prefixes only), `chk16.py` (a check per capture, each beside a plant that turns it red; `numbers` derives every number below), `mask16.py` (`check_unit10.mask_s3`, S10.78), `scan16.py` (gate v4 + S10.78 + this run's values, with plants). |

    ./receipts.sh            # every capture, checked, compared with receipts.md5
    ./receipts.sh exercise   # the exercise alone, under bash and zsh -f

Ports: 21550 the anchor's jar · 21556 the labelled copy · 21558 the exercise · 21559 never bound — all on 127.0.0.1. Maven is offline
(`-o`) against `.m2-demo`, a `cp -c` clone of `spring-security-complete/_research/m2-seed-c10-s3`; every build log counts 0 downloads.
No container, no browser: **curl plays both people** (the attacker and Asha) — say it on screen.

Run values (Asha's and Ravi's passwords, the remember-me key, the shutdown token) are generated for every start into `.harness/run/`
(600 files, git-ignored), and every session id and cookie the harness reads is kept there too, so the scan knows them; the captures carry
md5 prefixes and masks only (`;jsessionid=<session>`, `JSESSIONID=<value>`). Each run writes `.r-NAME.run` (S10.65: `date -u`, run number,
shell, the JVMs' PIDs, the sha256 prefix of that capture's first remember-me key) and `.r-NAME.out` (the body with the per-run md5 prefixes
masked) — the `.out` bodies are md5-equal across the three runs of record (`receipts.md5`).

## The captures

- `build` — both builds offline (0 downloads), the anchor's suite green (web 124 / client 6), the anchor's tree unchanged, the copy's
  switches absent from `c10-tiffinbox` (0) and present in `copy/` (the control).
- `chain` — the anchor's jar prints ONE chain; its filters are counted from the printed list: **29**, `DisableEncodeUrlFilter` first. The copy
  with `maximumSessions(1)` prints 31 (`ConcurrentSessionFilter` and `SessionManagementFilter` added).
- `default` — the copy with every switch off (the anchor's chain): the id before sign-in ≠ the id after; the client's cookie md5 = the
  server's md5 of its session id (S10.80); Tomcat's `StandardSessionFacade`, `maxInactiveInterval=1800`; `Set-Cookie: JSESSIONID=<value>;
  Path=/; HttpOnly` (no SameSite).
- `fixation` — the attack, then each defence put back ALONE, the victim keeping her own cookie jar (RED #257). Each defence's command line is
  the attack's minus ONE flag — printed and diffed by the receipt (S10.79). The firewall's own words at DEBUG beside the attack row's 0.
- `concurrency` — `maximumSessions(1)` on the copy, Spring Security's in-JVM registry (the copy names no other — S10.82): C1/C2 the second
  sign-in expires the first; C3/C4 `maxSessionsPreventsLogin` with and without the publisher; C5 with remember-me.
- `basic` — the costs: B0 (the anchor's chain) vs B1 (`maximumSessions(1)` + the publisher = the refused edit's two settings).
- `refused` — the refused anchor edit's suite and the anchor's suite (the control), counted from the logs.
- `exercise` — bash and `zsh -f`, three variants each. `numbers` — derived. `plants` — every check's plant red.

## Notes for the script writer

Every number here is printed by `harness/chk16.py numbers` into `.r-numbers.out` — say what it prints, nothing wider.

- **Hook, as measured** (attack row): the redirect hands the attacker an id (`302 → /login;jsessionid=<session>`); Asha, with her own jar,
  signs in on it (`302 → /dashboard;jsessionid=<session>?continue`, "the id in her Location: the attacker's"); his address then answers
  `200 principal=Asha`. "He was handed a session id — and she signed in on it" holds. The four relaxings are the copy's: the id in the
  address only (`tracking-modes=url`), `sessionFixation().none()`, URL rewriting on, the firewall's `;` rule relaxed.
- **Four defences, each put back alone, each stops the attack** (4 of 4): D1 the firewall — the planted link answers **400**, and its own
  words: `RequestRejectedException: The request was rejected because the URL contained a potentially malicious String ";"` (the attack row: 0
  reject lines) · D2 `DisableEncodeUrlFilter` — the redirect writes no id anywhere (`302 → /login`, no cookie): the attacker has nothing to
  plant · D3 `changeSessionId` — her sign-in moves to "a NEW one"; his id answers 302 to the sign-in page · D4 `tracking-modes: cookie` —
  she signs in with her own jar (`200 principal=Asha`) and his id answers `302 → /login`, in the address and as a cookie.
- **The positive control, per defence (S10.79) — say it as measured:** she signs in *through the planted link* under D3 and D4 (2 of 4).
  Under D1 the link itself is refused (400) — nothing signs in on it. Under D2 the copy (id in the address only, no rewriting) cannot carry
  any session: her sign-in answers **403** both through the link and on a plain `/login` (the CSRF token's session is never found). Her
  plain sign-in also answers 403 under every address-only scenario (attack, D1, D2, D3) and works only under D4 (1 of 4): an address-only
  session needs URL rewriting to work at all. The anchor ships all four defences together.
- **Concurrency (the copy, in-JVM registry):** the expired session's answer is **200** with the text body "This session has been expired
  (possibly due to multiple concurrent logins being attempted as the same user)", then `302 → /login`. `maxSessionsPreventsLogin`: the
  second sign-in → `/login?error`; after the live session's logout the slot is free WITH the publisher (C3: `302 → /`) and NOT without it
  (C4: `/login?error`). Ravi is never touched.
- **Costs (B0 vs B1):** a Basic GET sets **0** cookies on the anchor's chain and **1** `JSESSIONID` under `maximumSessions(1)`; a Basic
  client then expires Asha's browser session (the expired body); and **a later Basic request with a WRONG password plus that cookie
  answers 200** — the same request without the cookie answers 401 (the same-request control), and on the anchor's chain both answer 401.
- **"19 of 125"** — ⚑S3-2's refused edit: 19 of 125 web tests red, ×3 (one per run of record); by class CustomerPatchesTest 11,
  IdempotencyKeyTest 4, DirectoryLoginTest 2, CustomerAuditByTest 1, CustomerReadsTest 1; its own `ConcurrentSessionsTest` green. "7 lines"
  is NOT what the diff shows: the config adds **8** lines, **5** of them code (the rest a blank line and comments) — say "a few lines of
  config", or "five lines of code", never "7 lines".
- **29 filters**, `DisableEncodeUrlFilter` first (RED #272: counted from the printed chain); **1,800** seconds (on screen only).
- **C10-13:** the attack's `;jsessionid=` request lines in Tomcat's access log, masked (`GET /login;jsessionid=<session>`).

### Capture over brief (differences the script must follow)
1. S10.79's positive control holds through the planted link for D3 and D4 only; D1 refuses the link; D2's copy cannot hold a session at all
   (403) — the brief's "the victim's own action succeeds" is true for D4 (B§ c) and D3, not for D1 / D2.
2. "7 lines" (the refused edit's config) → 8 lines added, 5 of code.
3. "six fixation scenarios" = the default + the attack + D1-D4 (this unit's `default` and `fixation` captures).
4. S10.86's literal check `grep 'ProbeS3\|probe\.' c10-tiffinbox` is NOT 0 on the anchor: 3 lines (bucket4j's `ConsumptionProbe` variable
   `probe.` in `RateLimitFilter.java`, and the README's harness name `probe.web.Who`) — no switch. The `build` capture's grep names the probe's
   switches (`probe.fixation` …) and `copy16` → 0, with its control.
5. B1 runs `maximumSessions(1)` WITH the publisher (the refused edit's shape); the probe's B1 had no publisher — the answers are the same
   (the probe's B2).

### Unmeasured — not voiced
- Chrome (S10.15): no browser claim is made; every claim is curl's.
- A store-backed registry (U17 / U19); `migrateSession` / `newSession`; `maximumSessions` with remember-me beyond C5's one row.
