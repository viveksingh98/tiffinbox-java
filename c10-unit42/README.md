# Course 10 · Unit 42 — Information Leaks (`42-information-leaks`) — HARNESS unit, anchor unchanged

**HARNESS (⚑S7-2).** `c10-tiffinbox` is NOT edited by this unit (tree `46ea239e`, printed at `.r-build.out:3`). There is no
`before/` / `after/` pair. The leaks are shown on `harness/`'s LABELLED COPY — TiffinBox plus `harness/ProbeS7Env.java`, ONE added file
(`.r-build.out:4`), two start-property switches each off by default (`.r-build.out:5`) — and by run-time keys
on TiffinBox's own jar. Read `harness/README.md` first: its first line says what the copy is.

Evidence lane EV42, 2026-12-09 (by `date`), D base `9177afc`, seed `m2-seed-c10-s5b` offline (`Downloading 0`, `.r-build.out:2`),
ports 21810-21819, one JVM at a time. Brief: `spring-security-complete/_briefs/UNIT-BRIEFS-S7-PROVING.md` (md5 `674d09c7…`), `## Unit 42` +
the AMENDMENT (BLUE C10-S7A). Lane files: `spring-security-complete/_research/ev42-2026-12-09/`.

## Whose row each one is
| row | tree | what was asked | answer |
|---|---|---|---|
| J1 | TiffinBox as shipped | a 404 (JSON and a browser `Accept`); `/actuator/env/<token key>` as Ravi / anonymous | problem details, 4 keys, both `Accept`s; 403 / 401 |
| J2 | TiffinBox with a run-time key (`env` exposed, `show-values=when-authorized`) | the token key as Ravi, Asha one factor, Asha two factors | 403 · 302 to the TOTP step · 200, value = the run's token file |
| J3 | THE LABELLED COPY (`probe.s7.env=authenticated`, same keys, `roles` empty) | the token key and a control key as Ravi | 200, value = the copy's run-time token; control in clear |
| J4 | THE LABELLED COPY + `management.endpoint.env.roles=OWNER` | Ravi and Asha, token key and control key | Ravi `"******"` for both; Asha clear |
| J5 | TiffinBox's jar + ONE probe route `/probe42/boom` (`probe.s7.boom=on`) | the route's exception, JSON and page | Boot's 4 keys; TiffinBox's own error page |
| J6 | J5 + `server.error.include-message/-stacktrace=always` (Boot 3's names) | the same | the answer unchanged |
| J7 | J5 + `spring.web.error.include-message/-stacktrace=always` (the pin's names) | the same | `message` and `trace` in the JSON; the page unchanged |
| P | TiffinBox as shipped + `ProviderManager` at TRACE | Ravi signs in on the FORM (`POST /login`) | the provider that handled it |

## BLOCK ev42 — results
- **(1) J1-J7 ×3:** the three runs of record are the three receipts' `.r-core.out` (bash 3.2 · bash 5 · sealed clone), md5-equal
  (`receipts.md5`), and `cmp3.sh` (the S7 probe's compare) prints "u42-r*: r1 = r2 = r3" on them (lane `captures/cmp3-42.txt`, with its PLANT
  line DIFFER). The compare against the probe's `u42-r1.txt`: equal on all 24 request lines of J1-J7 (ports and run tags normalised; `vsprobe42.sh`, whose PLANT prints DIFFER — lane `captures/vsprobe42.txt`): no FINDING. Numbers by `harness/derive42.sh` (lane `captures/derive42.txt`):
  the J7 trace is **203 lines** (counted off today's capture, `.r-core.out:41`; the derive's PLANT moves it), Boot's error answer **4 keys**
  (J5 / J6), J7 **6 keys**, problem details **4 keys**, **11 property sources** listed, the copy's added chain **12** filters / TiffinBox's **29**.
  J5's route `/probe42/boom` is the harness's (`ProbeS7Env.java`), not TiffinBox's (`.r-build.out:5`: the anchor's main source holds it in 0 files).
- **(2) The timing beat — DROPPED: timing is not measured here.** The load gate inside `harness/t42.sh` (1-min load < 8 at the head AND the tail, rule S7.d) never held at both ends: three reads at 22:19:34 failed at the head (1-min 24.05 each — three reads of one instant), and one later run held at the head (1-min 7.73, 22:27:06; the JVM started and the form attempts ran) but failed at the tail (1-min 21.39, 22:29:10) — that run printed no number and its timings were deleted with the scratch folder. No ratio exists (lane `captures/t42-gate.txt`). Provider: printed FIRST, as BLOCK (2) asks: on TiffinBox as shipped (default run, one run-time logging key), Ravi's FORM sign-in `POST /login` → 302, and `ProviderManager` at TRACE names the provider it used: `DaoAuthenticationProvider (1/1)` — `.r-core.out:47` (sign-in line `.r-core.out:45`). That is the provider `dao42.txt` names; only the load gate stopped the timing.
- **(3) Advisories:** id / severity / artifact / fixed version only, off the S7 probe's `cve42.txt` (the page data of the dated read of 2026-12-08,
  valid to 2026-12-16; no description text read, no web act): CVE-2026-22746 LOW `spring-security-core` (fixes 7.0.5, 6.5.10 — oss);
  CVE-2026-59329 LOW `spring-security-core` (fixes 7.1.3 oss, 7.1.2.1 enterprise); CVE-2026-59331 HIGH `spring-security-rsocket` (fixes 7.1.3 oss,
  7.1.2.1 enterprise). Ids are said from the capture's own line, never typed on a slide (⚑S7-4).
- **(4) The log:** J6's full log (console `jvm.log` and the pattern file `full.log`; start plus the two requests) grepped with `grep -F 'server.error'` and `grep -E 'server\.error|deprecat'`: 0 and 0 on each `.r-core.out:36` `.r-core.out:37`; the same log plus ONE planted `server.error` line: 1 and 1 `.r-core.out:38` (the grep can hit). This run's log names neither old key and prints no deprecation line.
- **(5) Scan + S7.c:** `harness/scan42.sh` over every capture and both READMEs: `.r-scan.out:5` — no generated value, no token digest
  (md5 / sha1 / sha256, with and without a newline, base64), no scratch path, no `/actuator/env` document (its propertySources or activeProfiles keys quoted as JSON,
  or a value field that is not Boot's six-star mask); both plants hit (a 32-hex secret written WITHOUT a final newline; a JSON value field
  holding a non-mask value). The secrets gate v4 (+ S4-a v2 + hand rules, with its failing plant) over the shipped files: lane `gate42.txt`.

## Notes for the script writer
Every line names whose row it is: **TiffinBox as shipped**, **TiffinBox with a run-time key**, or **the labelled copy**.
- **Hook (TiffinBox with a run-time key, J2):** "Ravi is a customer. He asks TiffinBox for its shutdown token. TiffinBox says no." — `.r-core.out:10` (`env` exposed at run time; the URL rule refuses him: 403).
  THEN, **on the labelled copy (J3):** "Now a copy with one chain line that asks only for a signed-in user. On the copy, Ravi reads the copy's
  token." — `.r-core.out:19`; on screen the value stays masked: "equals this run's token file: yes, 32 chars"
  (the copy's run-time file; 32 = what this harness's generator writes, `harness/lib42.sh`: `openssl rand -hex 16` — the generator
  `harness/README.md` names). Control, **on the copy + one key (J4)**, `roles=OWNER`: Ravi gets `"******"` — `.r-core.out:24`; Asha reads it clear — `.r-core.out:26`.
- **`errors` (TiffinBox as shipped, J1; and TiffinBox's jar + one probe route, J5):** a 404 answers Course 6's problem details,
  `application/problem+json`, 4 keys, for JSON `.r-core.out:4` AND for a browser `Accept` `.r-core.out:5` (not a page).
  A route's exception — on the probe route `/probe42/boom`, which only the harness has — answers Boot's 4 keys `.r-core.out:30` and,
  to a browser, TiffinBox's own error page "Something broke · TiffinBox" `.r-core.out:31`.
- **`oldkeys` (the probe route, J6):** `server.error.include-message` / `-stacktrace` set to `always` — the pin's metadata marks them deprecated at
  level "error" since 4.0.0, replacement `spring.web.error.include-*` (S7 probe `meta42.txt`) — and they do nothing to the ANSWER: still 4 keys
  `.r-core.out:34`. On the log (BLOCK (4), filed): this run's log names neither old key and prints no deprecation line (`grep -F 'server.error'` 0, `grep -E 'server\.error|deprecat'` 0, a planted line hits) `.r-core.out:36` — say it as what this run's log shows, not as a rule.
- **`newkeys` (the probe route, J7):** the pin's keys `spring.web.error.include-message` / `-stacktrace` → the made-up detail as `message` and a
  203-line `trace` in the JSON, 6 keys `.r-core.out:41`; the page stays TiffinBox's `.r-core.out:42`.
- **`anchor` (TiffinBox as shipped, then with a run-time key):** not exposed as shipped (`application.yaml`: health, prometheus — `.r-build.out:7`);
  even with `env` exposed at run time the URL rule comes first — Ravi 403, Asha with one factor sent to the TOTP step
  `.r-core.out:11`, Asha with two factors reads it (she is the owner) `.r-core.out:13`.
- **`leak` (THE LABELLED COPY, J3 — say "the copy" on screen):** the copy's extra chain, 12 filters, sits before TiffinBox's 29 `.r-core.out:17`;
  on the copy Ravi reads the copy's token `.r-core.out:19` and his control key `tiffinbox.port` in clear `.r-core.out:20`.
- **`roles` (THE LABELLED COPY + `roles=OWNER`, J4):** Boot's own sentence for `roles`: "When empty, all authenticated users are authorized." (the pin's
  metadata, S7 probe `meta42.txt`). TiffinBox's bare `OWNER` authority works as the role (no `ROLE_` prefix): Ravi masked, Asha clear (lines above).
- **`perUser` (THE LABELLED COPY, J4):** the mask follows the USER, not the key — Ravi's harmless control key is `"******"` too `.r-core.out:25`.
- **`timing`:** one sentence — "timing is not measured here" — and the hand-on by name (*Ship It & Observe*). The defence may be NAMED as Spring
  Security's provider's (`DaoAuthenticationProvider` carries `mitigateAgainstTimingAttack`, S7 probe `dao42.txt:2-5`); that TiffinBox's FORM sign-in runs through it is now PRINTED on TiffinBox as shipped: `ProviderManager` names `DaoAuthenticationProvider (1/1)` `.r-core.out:47`. No ratio, no
  comparison word, no "TiffinBox does / does not leak". TiffinBox's own `MessageDigest.isEqual` calls may be called back (S7 probe `dao42.txt`, three files).
- **`advisories`:** the three ids by artifact with severity and fixed version (BLOCK (3) above), nothing more.
- **`handoff`:** production exposure → *Ship It & Observe*, by name.

**Exercise card (25 words, `wc -w`):** "On this copy of TiffinBox, Ravi, a customer, reads the shutdown token from the actuator. Make it answer him with stars, and Asha in clear."
- broken = `exercise/args`: the labelled copy, `roles` empty — on the copy Ravi reads the copy's token → the check FAILS `.r-exercise.out:2`.
- solution = `exercise/solution/args`: `+ --management.endpoint.env.roles=OWNER` → Ravi `"******"`, Asha clear: PASS `.r-exercise.out:3` (zsh -f: `.r-exercise.out:8`).
- REFUSED BY NAME: the old `server.error.include-*` names `.r-exercise.out:4`; deleting `env` from the exposure `.r-exercise.out:5`.
- planted near-miss (`roles=OWNERS`, misspelled) → red `.r-exercise.out:6`. The check asks as Ravi AND as Asha, reads the value's class only; bash and `zsh -f`
  (the zsh pass re-reads the bash pass's answers for the same start line: one JVM per start line).

## UNMEASURED
- The login-form timing (rule S7.d): no gate read held at both the head and the tail (lane `captures/t42-gate.txt`); no ratio, no comparison. Handed on by name to *Ship It & Observe*.
- What the start log says about the old keys beyond the grep of BLOCK (4) above (no other log reading was filed).
- The advisories' descriptions (no advisory text read by artifact; ⚑S7-4). Whether any advisory touches TiffinBox's code paths.
- `show-values=never` (no row; removed from the exercise by BLUE).
- `/actuator/env` on a real machine's property-source paths (the harness masks its own scratch path as `<P>`).
- Production exposure (handed to *Ship It & Observe*).

## Stale / owed elsewhere (not this unit's)
- Carried from ev41: its README's "stale / owed elsewhere" list stands as written there.
- BLOCK (4) of ev39: units 09 / 13 / 21 Chrome captures — OWED, not this lane's.
- The brief names the anchor `626998ee…` (unit 40's); unit 41 (tests only) moved it to `46ea239e`; the web jar this unit starts has the probe's
  md5 prefixes (`20bbee38780c` TiffinBox, `3c664d1e07e0` the copy — lane `captures/u42-r0.txt`), i.e. the main code the probe measured.

## Receipts
`bash c10-unit42/receipts.sh` → `.r-build.out .r-core.out .r-exercise.out .r-scan.out .r-chk.out`, md5 in `receipts.md5`; run ×3 (bash 3.2 ·
bash 5 · sealed sparse clone in a path with a space), md5-equal (lane `receipts-3.txt`). The timing beat (`harness/t42.sh`) is not in the receipts.
