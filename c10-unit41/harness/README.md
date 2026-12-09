HARNESS — a test TiffinBox does not ship: MockMvc built WITHOUT the security chain

`Unit41HarnessTest.java` is the S7 probe's `ProbeS7SecurityTest` cut to unit 41's harness rows (its H1 / H2 rows, one line each), plus an
ASSERTING H1 test (BLOCK (5)) and a print of `jwt()`'s default Authentication (BLOCK (6)). It is never copied into `c10-tiffinbox`: the
receipts place it in a scratch copy of `after/` (`th` = `after/` + this one file) and run it alone.

| file | what it is |
|---|---|
| `Unit41HarnessTest.java` | the LABELLED harness class (4 tests: `h1_anonymousNoChain`, `h2_anonymousWithChain`, `h1Asserting`, `j0_jwtDefaultAuthentication`) |
| `run41.sh` | one surefire run of one class of a tree, offline; its report read per test case (`tc41.py`) and its `U41ROW` lines |
| `tc41.py` | a surefire report read: counts, then one line per test case (pass / RED + the failure's message) |
| `plants41.sh` | BLOCK (4): each of the anchor class's 11 plants (⚑S7-1), one edit each, the class run alone |
| `scope41.sh` | BLOCK (4): `SCOPE_` lines in the anchor class (0) and the plant (1) |
| `count41.sh` | the S7 probe's `derive44.sh` section (3) — classes / `@Test` lines per runner — on a tree's files, with a plant |
| `grep41.sh` | the S7 probe's idiom counter (`.with(NAME(` uses), with the `SignedIn.user()` false-hit plant added |
| `rep41.sh` | the S7 probe's report reader (surefire `default-test` reports, classes per idiom), run by `verify41.sh` on its copy |
| `verify41.sh` | BLOCK (2): `mvn -o -B clean verify` WITH the ITs on a copy (Docker), per-runner counts off the run's own log |
| `cmp3.sh` | the S7 probe's r1 = r2 = r3 comparer |
| `ex41.sh` | runs one exercise answer (its `CustomersChainTest.java` on a copy of `after/`) |
| `chk41.py` | the unit's checks over its captures and README; each check's plant must turn it red |
| `build.sh`, `guard.sh`, `scan.sh` | unit 40's (band 21800-21809), the fixed S6B `scan.sh` |

`h1Asserting` asserts 200 AND the first customer's `name` key (`$[0].name`, written by `TiffinBoxServer.customers()`), nobody signed in. With
the pom's own `argLine` it builds MockMvc WITHOUT `springSecurity()`; with `-Dunit41.chain=on` added to the `argLine` (the one thing changed)
it builds it WITH `.apply(springSecurity())`.
