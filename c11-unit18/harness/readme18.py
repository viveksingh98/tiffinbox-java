#!/usr/bin/env python3
"""readme18.py UNITDIR - writes UNITDIR/README.md for Course 11 unit 18 from the shipped captures (.r-*.out): every number and quoted line is READ
from a capture here, never typed; a line the captures do not hold is written as MISSING (chk18 turns red on it)."""
import os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
C = {k: rd(f".r-{k}.out") for k in ("tree", "p0", "sweep", "plants", "limits", "census", "exercise", "stale", "b1")}
def line(k, rx, strip=r"^\[[a-z0-9-]+\] "):
    m = re.search(rx, C[k], re.M)
    return re.sub(strip, "", m.group(0)) if m else "MISSING"
def q(s): return "`" + s.replace("`", "'") + "`"
sw1 = lambda rx: line("sweep", r"^\[sw-1\] " + rx)
pl = lambda p, rx: line("plants", rf"^\[plant-{p}\] " + rx, strip=rf"^\[plant-{p}\] ")
L = []
A = L.append
A("# c11-unit18 — Security Tests in Depth")
A("")
A("An anchor change, test code only: one new test class in `c11-tiffinbox/tiffinbox-web/src/test/java/com/tiffinbox/web/`, "
  "`GetPathSweepTest` — **the GET-path sweep**. It derives the GET paths of every handler-method mapping in the application context "
  "(TiffinBox's controllers, Boot's error page, springdoc's and Actuator's endpoints — see *What the GET-path sweep does not ask*), asks each "
  "one as an API client (`Accept: application/json`) with nobody signed in, and asserts 401 for each one the allow-list does not name. The "
  "allow-list holds the two Actuator health paths that TiffinBoxSecurity opens on purpose, each with its reason. "
  "It is GET only: POST, PUT, PATCH and DELETE routes are not asked. No main source line and no POM line change; the jar is the same. "
  "Everything else in this folder is a LABELLED harness run on a scratch copy: `@WithUserDetails` on TiffinBox's own users, a custom "
  "`@WithSecurityContext` annotation, `addFilters = false` (top-level and on the nested test class), and the exercise.")
A("")
A("Run: `bash c11-unit18/receipts.sh` (offline, Docker only read, no container). `before` is `../c11-unit17/after`; `after/` is "
  "`before` + `harness/edit/apply18.sh` = `../c11-tiffinbox`.")
A("")
A("## The change")
A("- " + q(line("tree", r"^  files: .*$").strip()))
A("- " + q(line("tree", r"^  main code files in the diff .*$").strip()))
A("- " + q(line("tree", r"^  the GET-path sweep's allow-list as shipped: .*$").strip()))
A("- " + q(line("tree", r"^WAITS in this unit's shipped anchor file .*$")))
A("- " + q(line("p0", r"^CENSUS contexts before .*$")))
A("- " + q(line("p0", r"^p0-before: default-test .*$")) + " → " + q(line("p0", r"^p0-after: default-test .*$")))
jm = sorted(set(re.findall(r"jar md5 ([0-9a-f]{32})", C["p0"])))
A("- the executable jar's md5, before and after, six builds: " + (" ".join("`" + j + "`" for j in jm) if jm else "MISSING") + f" ({len(re.findall(r'jar md5 [0-9a-f]{32}', C['p0']))} builds, {len(jm)} distinct value)")
A("")
A("## The GET-path sweep (three runs, each line equal)")
A("- " + q(sw1(r"U18 SWEEP GET .*$")))
A("- " + q(sw1(r"U18 SWEEP paths asked .*$")))
A("- " + q(sw1(r"U18 SWEEP handler mappings read.*$")))
A("- Nothing is excluded by name. The two paths that do not answer 401 are the two the allow-list names, open on purpose (TiffinBoxSecurity's permitAll line).")
A("- " + q(line("sweep", r"^the three runs' U18 lines \(sorted\) equal: .*$")))
A("")
A("### Its scope: asked as an API client")
A("- " + q(sw1(r"U18 SCOPE the GET-path sweep's request.*$")))
A("- " + q(sw1(r"U18 SCOPE the same paths with Accept: text/html.*$")))
A("- So the 401 is the answer to an API client's request; a browser's request for the same paths is sent to the sign-in page (302). "
  "Course 10's *Request-Level Authorization* said the same for the revenue page: with no sign-in, 302.")
A("")
A("### Path templates")
A("- " + q(sw1(r"U18 TEMPLATES distinct GET paths .*$")))
A("- Each `{variable}` is asked as `x`; signed in, every one of those paths reaches its handler (404, 400 or 410 below), so the anonymous 401 "
  "comes from Spring Security's chain, not from the handler.")
for m in re.finditer(r"^\[sw-1\] (U18 TEMPLATES /.*)$", C["sweep"], re.M): A("  - " + q(m.group(1)))
A("")
A("## Which assert each plant reddens")
A("Each plant is ONE change in a scratch copy; the line is the shipped test's own output.")
rows = [("s1", "`.requestMatchers(\"/revenue\").permitAll()` in TiffinBoxSecurity (scratch)", "GET paths that answer a stranger with something other than 401"),
        ("s2", "the allow-list names `/revenue`, which answers 401 (a stale entry)", "allow-list entries that are not a derived GET path answering something other than 401"),
        ("s3", "nothing derived (the patterns replaced by an empty set)", "GET paths derived from the handler-method mappings"),
        ("s4", "the status compared with 403 instead of 401", "GET paths that answer a stranger with something other than 401"),
        ("s6", "the allow-list names `/revenu`, a path no mapping has", "allow-list entries that are not a derived GET path answering something other than 401"),
        ("s7", "`.requestMatchers(\"/actuator/**\").permitAll()` in TiffinBoxSecurity (scratch; RED's a1, green before Actuator's mapping was read)", "GET paths that answer a stranger with something other than 401"),
        ("s8", "an open path left off the allow-list (`/actuator/health/**` removed from it)", "GET paths that answer a stranger with something other than 401"),
        ("sa", "the GET-path sweep's request sent with a browser's `Accept: text/html`", "GET paths that answer a stranger with something other than 401")]
A("| plant | the change | the assert it reddens | the GET-path sweep's line under it |")
A("|---|---|---|---|")
for p, ch, a in rows:
    A(f"| {p} | {ch} | `{a}` | {q(pl(p, r'U18 SWEEP GET .*$'))} |")
A(f"| s5 (CONTROL) | s1 + the allow-list naming `/revenue` with a reason | none: GREEN | {q(pl('s5', r'U18 SWEEP GET .*$'))} |")
A("- s1's assertion, as the shipped test prints it: " + q(pl("s1", r"ASSERTION .*$")))
A("- The harness's own checks: sm (`@EnableMethodSecurity` removed, scratch) → " + q(pl("sm", r"U18 FILTERS addFilters = false: .*$"))
  + "; ss (a `@Component` inside TiffinBoxApp's scan) → " + q(pl("ss", r"U18 SCAN .*$")) + ".")
A("- " + q(line("tree", r"^WAITS the same count with a sleep put in .*$")))
A("")
A("## What the GET-path sweep does not ask")
A("Each line below is a plant (scratch) that opens a path to a stranger while the GET-path sweep stays GREEN — a measured limit, not a defect; or a part of the application the GET-path sweep never reads.")
for m in re.finditer(r"^(LIMIT .*)$", C["limits"], re.M): A("- " + q(m.group(1)))
A("")
A("## The labelled harness: three tools")
A("### `@WithUserDetails` on TiffinBox's users (the user loaded from the users table)")
for rx in (r"U18 WITHUSERDETAILS @WithUserDetails\(\"Asha\"\).*$", r"U18 WITHUSERDETAILS @WithUserDetails\(\"Ravi\"\).*$", r"U18 WITHUSERDETAILS UserDetailsService beans.*$",
           r"U18 TABLEPROOF @WithMockUser\(Nobody, OWNER\).*$", r"U18 TABLEPROOF @WithMockUser\(Asha, OWNER\).*$"):
    A("- " + q(sw1(rx)))
A("- Two facts per line: whether the users table holds the name, and whether the principal IS the table's user (same name, stored hash and authorities). A mock user with the same name is not.")
A("- A name the table does not hold — `\"asha\"` in lower case — and the test never starts: see the exercise.")
A("### A custom `@WithSecurityContext` annotation (`@WithTiffinBoxUser`, the custom annotation)")
for rx in (r"U18 CUSTOM @WithTiffinBoxUser\(Asha.*$", r"U18 CUSTOM @WithTiffinBoxUser\(Ravi.*$", r"U18 CUSTOM @WithTiffinBoxUser\(Nobody.*$"):
    A("- " + q(sw1(rx)))
A("- The one difference measured: the custom annotation needs no user row; `@WithUserDetails` needs one.")
A("### `addFilters = false`: MockMvc without the servlet filters — Spring Security's chain included")
for rx in (r"U18 FILTERS @AutoConfigureMockMvc \(the default\).*$", r"U18 FILTERS addFilters = false, a top-level class.*$",
           r"U18 FILTERS addFilters = false on the nested test class.*$", r"U18 FILTERS addFilters = false: CustomerDirectory.*$"):
    A("- " + q(sw1(rx)))
A("- " + q(line("sweep", r"^the nested test class's line, 401, in the three runs: .*$")) + " — on this tree, in these runs; not a rule of Spring.")
A("- Method security is not a servlet filter: with the filters off, the one `@PostFilter` call measured is still evaluated — and fails: with the filters off there is no caller in the context for its rule to read. An error, not a refusal.")
A("")
A("## Exercise")
A("- " + q(line("exercise", r"^EXERCISE — .*$")))
A("- " + q(line("exercise", r"^the solution, in one sentence: .*$")))
for m in re.finditer(r"^(shipped|solution|also-[a-z-]+|near-miss-[a-z-]+) \[result\].*$", C["exercise"], re.M): A("  - " + q(m.group(0)))
A("- " + q(line("exercise", r"^the three runs' verdict lines equal: .*$")))
A("")
A("## Census (lesson 28: every mention counted)")
for m in re.finditer(r"^(@WithUserDetails|@WithSecurityContext|addFilters|@AutoConfigureMockMvc|@WithMockUser|springSecurity\(\)): .*$", C["census"], re.M): A("- " + q(m.group(0)))
A("")
A("## B1 (S11.5)")
A("- " + q(line("b1", r"^B1FULL tally: .*$")))
A("- " + q(line("b1", r"^runs green with the GET-path sweep's line and 1 context: .*$")))
A("")
A("## Notes")
A("- The GET-path sweep's request sends `Accept: application/json` (its Javadoc says so, dated): an API client's request, which the chain answers 401. A browser's request for the same paths is answered 302 to `/login` (the scope pair above); the shipped test does not ask that.")
A("- B1's scripts as shipped (`harness/b1full_18.sh`, `harness/b1mvn18.sh`) read the scratch folder from `$S`; the recorded run had the folder typed in. The commands are the same.")
A("- `.r-stale.out` quotes LIVE lines cut at 220 characters; a colon right after the word password is printed as `<:>` so the secrets gates read no field. Each line's md5 is of the whole, unchanged line.")
A("")
A("## Not measured")
A("`jwt()` against a real token from `tiffinbox-issuer`; `opaqueToken()`; CSRF's invalid-token case; a `@MockitoBean JwtDecoder`'s context split; "
  "POST, PUT, PATCH and DELETE routes (the GET-path sweep is GET only); HEAD.")
open(os.path.join(u, "README.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")
print("README.md lines", len(L), "MISSING", sum(1 for x in L if "MISSING" in x))
