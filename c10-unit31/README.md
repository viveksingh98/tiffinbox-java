# Course 10 · unit 31 — Method Security

Anchor change on unit 30's `after` (⚑S5A-2): `before/` = `../c10-unit30/after` (byte-equal tree), `after/` = `../c10-tiffinbox` after this unit.
The diff of record (`.r-build.out`, counted off `diff -ruN before after`): four files, nothing removed —

- `TiffinBoxSecurity.java`: `@EnableMethodSecurity` on the class (+ a Javadoc paragraph). The rule list is not touched.
- `CustomerDirectory.java` (NEW, `public class`, not final): ONE annotated method, `visibleCustomers()`, with
  `@PostFilter("filterObject.name() == authentication.name or hasAuthority('OWNER')")` over `new ArrayList<>(customers.findAll())` — a copy.
- `MethodSecurityTest.java` (NEW): Ravi gets his own row only; Asha gets every row; the repository's cached list keeps every row after Ravi's call.
- `README.md` (the anchor's dated note).

No controller is annotated: 12 of the web module's controllers are `final` (`.r-build.out`, counted by command), and an annotation on a final
class stops the start (`extra`'s H rows). No dependency added (BOOT-INF/lib names equal before / after).

## The BLOCK (the brief's AMENDMENT §U31 order) — filed under `spring-security-complete/_research/ev31-2026-12-07/`

1. **verify WITH the ITs ×3 + plants** (`captures/verify-v1..v3.txt` + logs, `captures/plants.txt` + `plant-*.log`): each `mvn -o -B clean verify`
   exit 0 on a `cp -c` copy, web 155 / ITs 15 / client 6 / issuer 2, `MethodSecurityTest` 3/0F0E, Downloading 0 (counts off each run's own log;
   `uptime` at each head; load gate as ev30-finish's rule — v1 and v2 opened at 1-min and 5-min < 8, v3 under the > 10-min override at 1-min
   < 12, said on its GATE line). A first run (`captures/v0-red/`) was RED: the test compared with a fixed count of four while other tests in the
   same context add customers; the test was fixed to compare with the repository's own list, then the three runs above. Plants, each ONE edit,
   only `MethodSecurityTest` run: the `@PostFilter` line removed → red `raviSeesOnlyHimself:50`; the `@EnableMethodSecurity` line removed → red
   `raviSeesOnlyHimself:50`; the method returning `customers.findAll()` itself (the hook's plant) → red
   the cached-list test (`MethodSecurityTest.java:66`); control (as shipped) green 3/3.
2. **G / G2 ×3, every row in ONE JVM life** (`captures/core-r1..r3.txt`, block GG; and every receipt run's `.r-core.out`): the probe's harness tree
   (`before/` + `harness/tw.diff`, `probe.s5a.ms=true`) — first G2 (the method returns a copy): Asha 4, Ravi `[Ravi]`, Asha 4, dashboard
   `"customers":4`; then @PostAuthorize's counter 0 → 403 → 1; then G (the cached list as returned): Asha 4, dashboard 4, Ravi `[Ravi]`, Asha
   `[Ravi]`, dashboard `{"customers":1,…,"names":["Ravi"]}`; void check "not void". One thing changed between G2 and G: the returned object.
   **The same pair through the SHIPPED bean** (blocks S / Sb, tree `after/` + `harness/ProbeS31.java`, one harness route over
   `CustomerDirectory.visibleCustomers()`): S (as shipped) Ravi `[Ravi]`, Asha 4, dashboard 4 after Ravi; Sb (one line: `return
   customers.findAll();`) Ravi `[Ravi]`, then Asha `[Ravi]` and dashboard `"customers":1`. `extra` ×3 (`captures/extra-r1..r3.txt`): the probe's
   filed `extra.sh` rows re-taken on `before/` (ports re-mapped into the band).
3. **B's WARN lines by TEXT** (`extra`, block B): B (probe class present, method security OFF; three annotated calls answer 200 — ignored) vs
   A0 (`before/`'s jar): 4 vs 4 lines, 0 differing, 0 from a logger under `org.springframework.security`. G0 (method security ON) vs A0: 0
   differing, 0 from Spring Security. The four are Netty's DNS fallback, Flyway's H2 version note and SpringDoc's two "enabled by default"
   lines. **The wrong solution, measured ×3 before the card** (block Sw): `@PreFilter` in place of `@PostFilter` on the no-argument method —
   the start does NOT stop; every call to the method answers 500 (Boot's body), the log's exception is
   `java.lang.IllegalStateException: Unable to determine the method argument for filtering. Specify the filter target.`, Asha's dashboard keeps 4.

**S10.2 by capture** (core, block S10.2): `before/`'s and `after/`'s web jars, no profile — 29 filters each, the chain's DEBUG line byte-equal,
WARN / ERROR lines 4 vs 4 by text with full logger names, 0 differing, 0 under `org.springframework.security`. `@EnableMethodSecurity` adds no filter.

## Whose words (each read off a capture line or a class in the jar)

| What the viewer sees | Whose | Where |
|---|---|---|
| `{"status":403,"error":"Forbidden","path":…}` for a refused method (`@PreAuthorize`, `@PostAuthorize`) | Spring Boot's error body | core GG, extra K |
| `Responding with 403 status code` (DEBUG) | Spring Security, `org.springframework.security.web.access.AccessDeniedHandlerImpl` | extra K (full.log, full logger name) |
| `Failed to authorize ReflectiveMethodInvocation: …` (DEBUG) | Spring Security, its before-method interceptor (the full logger name is printed in extra K) | extra K |
| `Could not generate CGLIB subclass of class com.tiffinbox.web.CustomerBills: Common causes of this problem include using a final class or a non-visible class` | Spring AOP (`AopConfigException`), root cause `IllegalArgumentException: Cannot subclass final class …` | extra H |
| `Unable to determine the method argument for filtering. Specify the filter target.` (500, Boot's body to the client) | Spring Security (`IllegalStateException`; the string is in `PreFilterAuthorizationMethodInterceptor`, read off the jar) | core Sw, build |
| `Can't configure dispatcherTypeMatchers after anyRequest` | Spring Security (`IllegalStateException`) | extra E |

## Notes for the script writer

- The hook (measured ×3 in one JVM life each, and again through the shipped bean): "Ravi asks for the customer list through a `@PostFilter` —
  and afterwards Asha's dashboard shows one customer: Ravi's filter cut the cached list they share down to him." Say "on the default run's
  in-memory cache" once (beat `postfilter`). Control: the method returns a copy → Asha keeps four. Never voice how long the cache entry lives.
- `off`: before this unit TiffinBox had no `@EnableMethodSecurity` and no annotation; without it, annotated methods answer 200 — ignored. The
  start prints the same four warnings as the anchor, none from Spring Security, so "silently" may be said for this case.
- `on`: one annotation on the configuration class; the chain keeps its 29 filters.
- `pre` / `post`: a refused method gives the same 403 body as a refused route (Boot's). `@PostAuthorize` runs the method first: its counter
  went from zero to one across Ravi's 403.
- `prefilter`: on a fixed list (`List.of`) `@PreFilter` filtered nothing and raised nothing (Ravi got three names); on a mutable list, `[Ravi]`.
  Behaviour only — the mechanism is not measured.
- `proxy`: an annotation on a `final` class stops the start (Spring AOP's words, above); self-invocation skipped the check (Ravi read Meera's
  bill through `selfCall`, 403 through the proxy). TiffinBox's annotated method lives on a service that is not final for this reason.
- `cache`: with `@Cacheable` and `@PreAuthorize` on one method, Asha warmed it, then Ravi was still refused — the check ran before the cache.
- The wrong solution: `@PreFilter` in place of `@PostFilter` — the app starts, and every call fails with Spring Security's words (quote them
  exactly). It does not filter anything and does not fix the dashboard.
- `never-input`: SpEL is the developer's constant, never request input. Say no CVE number (the advisory's own text is not on disk).
  `legacy`: `@Secured` and JSR-250 named only; AspectJ named only.

## Ports (§P, unit 31 = 21700-21709)

core: 21700 GG · 21701 S · 21702 Sb · 21703 Sw · 21704 Bx (before/'s jar) · 21705 Aa (after/'s jar). extra: 21700 A0 · 21701 B · 21702 G0 ·
21703 E (never starts) · 21704 H (never starts) · 21705 H2 · 21706 K. 21709 the exercise check. 21890-21899 the ITs during `verify` only.

## The exercise (≤ 25 words on the card)

"After Ravi lists customers, Asha's dashboard shows only Ravi. Fix the `@PostFilter` method." (13 words by `wc -w`) Files:
`exercise/CustomerDirectory.java` (broken: returns `customers.findAll()` itself), `exercise/solution/` (returns a copy = after/'s file),
`exercise/refused/` (`@PreFilter` in place of `@PostFilter` — REFUSED BY NAME after its behaviour: every call 500). A second correct solution
is the read-only wrap (`Collections.unmodifiableList`, the probe's `wrong-r1..r3`). `exercise/check.sh` APPLIES the file (with
`harness/ProbeS31.java`, built into after/'s web jar offline, started on 21709) and asks, in one JVM life: Ravi's list, Asha's list, Asha's
dashboard; PASS only on `[Ravi]`, all four, `"customers":4`. Run under bash AND `zsh -f` (`.r-exercise.out`). Depends on: JDK 25, mvn, the
seed, openssl, perl, curl.

## The receipts (`bash receipts.sh`)

Runs of record ×3 md5-equal (bash 3.2 · bash 5.x · bash 3.2 in a sealed sparse `git clone --shared` in a path with a space); `receipts.md5`
lists every capture cited here: build, core, exercise, scan, chk. `harness/chk31.py`: every check over the captures, each plant red on its own
check (`.r-chk.out`). Timing and load go to `.r-*.run`, never into a capture. Passwords and Basic headers are 600 files in the run's scratch
folder, never printed.

## UNMEASURED

- `@PostFilter` under profile "dev" (Redis through JSON: no shared object) — not run.
- The `@PreFilter`-on-`List.of` mechanism (no `javap -c` / debugger row taken) — behaviour only.
- Why `@PreFilter` with no argument fails only at call time, not at start — the start and the call are measured, not the reason.
- CVE-2026-59273's text (not fetched; number not voiced). AspectJ mode, `@Secured`, JSR-250 — named only.
- Every count of customers is the default run's seed (four); a database with other rows is not measured.
