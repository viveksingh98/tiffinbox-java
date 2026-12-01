# c10-unit05 — *Authentication vs Authorization vs Accounting*

Course 10 (*Spring Security — complete*), Section 1's unit `05`. **No anchor change** (S10.8): `before` and `after` are both links whose
text is `../c10-unit04/after` — unit 04's tree, `c10-tiffinbox` at `a1dcb60`. `c10-tiffinbox` is not touched: the `build` capture prints
its git tree `b25b66d53fff6bb0e9c8861d62157c10e478ea85` = `HEAD:c10-unit04/after` with 0 status lines, and unit 04's `after/` = `../c10-tiffinbox`
file for file (`135 e91f4d3f…`, the first line of `receipts.md5`).

The hook, as the brief gives it (its three statuses are the `three` capture's):

> Same route, three answers: four oh one, four oh three, two hundred. Each one leaves a different record.

Every number in this README is printed by `./receipts.sh` into the capture named beside it (`.r-<name>.out`, git-ignored, rebuilt by every
run; its md5 in `receipts.md5`). Nothing here is typed from the brief: where the brief's number and the run's differ, the README says so.

## Runs of record

Three runs, each ending `== every capture = published (8 lines)` (unit 04's tree hash + 7 captures), each log through
`~/.venvs/slides2video/bin/python ~/Desktop/PromptVidya-Automation/check_unit10.py 05 --runlog LOG` → `RESULT (run logs): PASS` (the unit
gate has no `05` script to check yet — the script stage writes it). The secrets gate ran over every capture through `harness/gate05.py`
(`secrets10.py`, md5-pinned `32cb6364…`, the builders' copy). The build is offline (`Downloading lines 0`); `-DskipTests`, as unit 03:
no source changed, the tests are unit 04's receipt (`c10-unit04/.r-tests.out`).

<!-- runs: begin -->
| run | how | result | load at start |
|---|---|---|---|
| run1-bash32 | `/bin/bash ./receipts.sh publish` (macOS's bash 3.2.57; fresh `.harness`), wrote `receipts.md5` | exit 0, every capture = published (8), 07:23:31 → 07:24:50 | `3.09 3.40 3.36` |
| run2-bash53 | `/opt/homebrew/bin/bash ./receipts.sh` (bash 5.3.9; fresh `.harness`) | exit 0, every capture = published (8), → 07:26:11 | `3.40 3.39 3.35` |
| run3-sealed | a fresh `git clone` of the repository (HEAD `a1dcb60`) with `c10-unit05/` copied in (no `.harness`, `.m2-demo`, `.r-*`), in a path with a space (`sealed clone/`), the seed by `C10_SEED`, `./receipts.sh` | exit 0, every capture = published (8), its `receipts.now` = `receipts.md5`, → 07:27:36 | `4.91 3.91 3.56` |
<!-- runs: end -->

Not runs of record, said so: five development runs found a source grep that counted TiffinBox's own unrelated listeners
(`ContextClosedEvent`, `ApplicationEventPublisher` — narrowed to Spring Security's event types), a duration check that read the header's
"S9.9" as a decimal (now sample lines only), the success count first written as 10 (the list gives 9) and the exercise's diff count
(5 lines: the comment line + the rule, not 3). A first set of three runs (07:18-07:22, the same eight hashes) is superseded whole: after it, one `chk05` plant that
carried a literal Basic header was changed to build its value at run time, and the three runs were repeated on the shipped files.

## The harness — labelled, never TiffinBox's

TiffinBox has no event listener, no publisher bean and no `@PreAuthorize` (the `build` capture greps its main sources: 0 files). Everything
that *receives* an event here is the course's harness, compiled against the jar into `.harness/harness-classes/` and put on the class path
beside it (`--spring.main.sources`), never into the jar:

- `harness/src/c10u05/U05Events.java` — two `@EventListener` methods (`AbstractAuthenticationEvent`, `AuthorizationEvent`). Each line
  prints the event's **class** and the principal's **name** — never `getCredentials()`, never `getDetails()` (the details carry the session
  id). Behind the harness flag `--c10u05.authz-events=true` it declares a `SpringAuthorizationEventPublisher` bean.
- `harness/src/c10u05/U05Method.java` — `@EnableMethodSecurity` and one handler, `GET /c10u05/owner-only`,
  `@PreAuthorize("hasAuthority('OWNER')")`. It exists for the `publisher` pair only; method security itself is unit 31's.

Ported from the Section 1 probe's `ProbeSec` and BLUE C10-S1's `ProbeMethod` / `u05m.sh` (`spring-security-complete/_research/`).

## The beats

**`three` — one JVM, three GETs of `/revenue`, three witnesses each** (status · Spring Security's DEBUG decision lines · the events the
listener received). GETs only: a 401 on a write may be CSRF (S10.27).

| request | status | the decision (DEBUG) | events |
|---|---|---|---|
| user `Asha`, a wrong password (generated per run, 600, never a literal) | **401** | `Failed to authenticate since password does not match stored value` · `BasicAuthenticationFilter: Failed to process authentication request` | `AuthenticationFailureBadCredentialsEvent` ×1 (`name=Asha` — the name tried) |
| Ravi (CUSTOMER) | **403** | `Authenticated user` · `AccessDeniedHandlerImpl: Responding with 403 status code` | `AuthenticationSuccessEvent` ×1 · `AuthorizationDeniedEvent granted=false` ×1 |
| Asha (OWNER) | **200** | `Authenticated user` · `Secured GET /revenue` | `AuthenticationSuccessEvent` ×1 |

**The Numbers** (`three`): failure **1** · success **2** · denied **1** · granted **0** — BLUE's 1 / 2 / 1, reproduced on the shipped tree.
The 401 and the 403 each run an ERROR dispatch (`Securing GET /error` 2×, `Secured`); no denial is published on them — unit 04's chain
permits the ERROR dispatch (the probe's u04b, without that rule, counted 2 denials).

**`events` — the harness pair** (`publisher`; labelled): a fresh JVM per mode, Ravi ×3 and Asha ×3 on the `@PreAuthorize` handler and on
TiffinBox's request rule `/revenue`:

| | `@PreAuthorize` handler, Ravi ×3 | request rule `/revenue`, Ravi ×3 | Asha ×3 (either route) |
|---|---|---|---|
| no publisher bean | 403 ×3 · **0** denied events | 403 ×3 · **3** denied | 200 ×3 · 0 granted |
| `SpringAuthorizationEventPublisher` bean | 403 ×3 · **3** denied | 403 ×3 · **3** denied (not doubled) | 200 ×3 · 0 granted |

The request rules publish their denials with no bean of yours (the brief's reading: the configurer makes its own publisher — the
receipt measures the counts, not the mechanism); a `@PreAuthorize` handler's
denials are published only once the bean exists. Grants: 0 either way. The handler ran for Asha (body `the handler ran`). BLUE's pair
(`u05m.txt`) reproduced: 3 / 3 and 0 / 3.

**`basic` — accounting per request** (the same JVM, after the three): Asha GET `/revenue` ×3 with no cookie jar → 3
`AuthenticationSuccessEvent`s; ×3 again with one 600 cookie jar kept across them → 3 again, and the server set **0** cookies in the jar.
HTTP Basic authenticates every request: one success event per request, a session or not.

**`meter`** (the same JVM, after the three and the six; Asha scrapes `/actuator/prometheus`): Spring Security's observation families —
**names and counts only, never a duration value** (S9.9: the `_sum` and `_max` samples are not printed; `chk05` refuses any decimal in a
sample line). `spring_security_authentications_seconds` (a summary) with the tag `authentication_failure_type`:
`BadCredentialsException` → count **1**, `n/a` → count **9**. The counts are deterministic by the receipt's own request list: 9 sign-ins
before the scrape (the wrong password, Ravi, Asha, six Basic GETs: 1 refused, 8 accepted) + the scrape's own sign-in = 9 accepted. The
capture lists all 48 `spring_security_*` families by name (`authentications`, `authorizations`, `filterchains`, `http_secured_requests`).

**Boot's audit events: not shown.** The probe's audit-events run was dropped; this unit does not measure them (the brief's RE-MEASURE
stays open — nothing about them is claimed here).

## The exercise (`exercise/`, shipped broken)

> Your turn: Ravi reads revenue too. Give the route to the owner only: Ravi gets four oh three, Asha two hundred. (21 words)

`exercise/TiffinBoxSecurity.java` = unit 04's chain with `/revenue` taken out of the owner's rule into `.requestMatchers("/revenue").authenticated()`.
`check.sh` compiles it and puts the class first on the class path (it replaces the jar's own), starts TiffinBox on 21448 with Asha's and
Ravi's passwords generated into the config tree, and asks `GET /revenue` as Ravi and as Asha. Measured (`exercise`, bash and `zsh -f`):

| variant | Ravi | Asha | anonymous | verdict |
|---|---|---|---|---|
| broken (`authenticated()`) | 200 | 200 | 401 | FAIL, exit 1 — "anyone signed in reads revenue (authenticated)" |
| solution (unit 04's file, one comment line added) | **403** | **200** | 401 | PASS, exit 0 |
| refused (`permitAll()`, S10.35) | 200 | 200 | 200 | FAIL, exit 1 — refused by name "(permitAll)" |

The check passes only on Ravi 403 **and** Asha 200; broken ≠ solved by content (Ravi's status), not by the exit alone.

## The checks and the gate

`harness/chk05.py` reads every fact of every capture (`check NAME FILE`) and is planted once per fact family: 21 plants over six captures
(`plants`: each `refused`), plus 2 plants of the `plants` check itself (`plantself`, in the run log). Each capture's masked text is
checked by shape for a session id, `HttpSession`, a Basic header, a credentials or password field: none. `harness/gate05.py` = gate v3's
masks + the run's own values (the generated passwords, the wrong password, the shutdown token) → `<secret>`; its 5 plants refused, its
near miss passed (`plants`); every capture scanned CLEAN before it is published.

## Ports

21440 every TiffinBox of the captures, one at a time (`three`, `pub-nobean`, `pub-bean`) · 21448 the exercise · 21449 never bound.
No store, no container.

## Reproduce

    ./receipts.sh            # every capture, checked, compared with receipts.md5 (exit 0 only when all equal)
    ./receipts.sh exercise   # the exercise alone, bash and zsh -f (after one full run has built .harness/x/u04after)
