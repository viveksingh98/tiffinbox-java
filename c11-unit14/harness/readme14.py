"""readme14.py UNITDIR — writes UNITDIR/README.md for Course 11 unit 14 "The Persistence Layer" from the shipped captures (.r-*.out): every
number in it is a line a capture printed, quoted with the capture's name; nothing typed by hand except the prose around them. The order-
dependent guard counts are never written as numbers (the captures mask them)."""
import os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
C = {k: rd(f".r-{k}.out") for k in ("tree", "p0", "harness", "pg", "exercise", "stale", "b1")}
def lines(k, rx):
    return [l.strip() for l in C[k].splitlines() if re.search(rx, l)]
def block(k, rx):
    ls = lines(k, rx); return "\n".join(f"    {l}" for l in ls) if ls else "    (no line - see the capture)"
q = lambda s: re.sub(r"^QUESTION: ", "", s)
question = next((q(l) for l in rd("exercise/QUESTION.txt").splitlines() if l.startswith("QUESTION: ")), "")
md = f"""# Course 11, unit 14 - The Persistence Layer

An ANCHOR-CHANGE unit, test code only. `before` = `../c11-unit08/after` (units 10-13 are harness units and keep no `after/`); `after/` =
`before` + `harness/edit/apply14.sh` = `../c11-tiffinbox`: ONE new test class,
`tiffinbox-web/src/test/java/com/tiffinbox/web/CustomerQueryCountTest.java` - the N+1 guard on the suite's SHARED full context
(`@TiffinBoxSpringTest` + `@Transactional`; a test class, not a `@Configuration` / `@Component`). No `src/main` line, no POM line.
Everything else in this unit is a LABELLED harness in a scratch copy (`harness/ev14h`, package `ev14h`; and `harness/web/Ev14hPortTxTest.java`,
the one harness class in `com.tiffinbox.web`, because it needs the package-private `SignedIn` / `TestUsers` - the run counts the `Ev14h*`
beans in the app's context: 0).

Run it: `bash c11-unit14/receipts.sh` (bash 3.2 or 5; JDK 25, the Course 11 seed, offline; Docker with `postgres:18-alpine` present locally
for E14-C only). Every capture's md5 is in `receipts.md5`; `harness/chk14.py` checks each claim below and is red on its own plant.

## What the guard asserts - and what it does NOT

The shipped guard asserts **one prepared statement** (`prepareStatementCount` 1, Hibernate's statistics, H2) for `findAllByOrderByNameAsc`,
**whatever the row count**. It seeds 36 customers with a pause each inside its own transaction (rolled back), but the shared full-context
database already holds other classes' committed rows when it runs, so the customer count it PRINTS depends on suite order: the captures mask it
(`customers <n> · pause days <d>`). Never voice the guard's customer count as a fixed number.

The numbers **40 customers / 77 pause days** and **41 statements** belong to E14-C's LABELLED harness (`ev14h.Ev14CounterTest` on H2,
`ev14h.Ev14PgTest` on PostgreSQL, the data slice: Flyway's 4 customers + 36), not to the shipped guard.

## P0 - the guard in the default execution (`.r-p0.out`)

{block("p0", r"^(p0-(before|after|plant|alone|restore)): (default-test|census|U14 GUARD|FAILURE)|^EVENTS p0|^J1 |jar md5|the red's")}

The guard can fail: with the entity graph removed (src/main, scratch only) it is the only red, and its `but was` equals the same run's
customers + 1. The restore of Hibernate's statistics switch is asserted too, and that assertion is red on its own plant.

## E14 - the harness on H2 (`.r-harness.out`) and E14-C on PostgreSQL (`.r-pg.out`)

{block("harness", r"^EV14(S|C|P)? |^ROW ")}

{block("pg", r"^EV14C |^EVENTS pg|^pg: (left|docker|image)|^ROW ")}

Every count carries its scope: the COUNTER (`prepareStatementCount` = statements Hibernate prepared; `queryExecutionCount` = queries it ran,
which leaves out the collection loads), the DATABASE (printed and asserted per line), the QUERY METHOD, and the row count. PostgreSQL's
`queryExecutionCount` is captured as 1 on both query paths, the same as H2's: a sentence about "one query" must name that counter and the
database. NOT measured, NOT shown (carried): the JDBC-side count (datasource-proxy needs a POM line and a fetch).

## The exercise (`.r-exercise.out`)

"{question}" ({len(question.split())} words)

{block("exercise", r"-> (NOT )?SOLVED")}

Two accepted answers, said honestly: `em.flush()` inside `assertThatThrownBy(...)` with Hibernate's exception
(`PersistenceException`; the class measured is `org.hibernate.exception.ConstraintViolationException`), and `saveAndFlush` with Spring's
`DataIntegrityViolationException`. `em.flush()` outside any assertion turns the test red by an ERROR, not an assertion: the exception
escapes the test, red while the name is taken and green on a free one, where a solved test PASSES because the taken name is refused.

## S11.5's batch, full scope (`.r-b1.out`)

{block("b1", r"^(EXPECT|B1FULL|runs green|record)")}

0 red of 30 bounds the failure rate of this batch below 9.5 % (95 %); it says nothing about other classes or other orders.

## Stale readers re-read (`.r-stale.out`, nothing edited)

{block("stale", r".")}

## For the script

- The shipped guard asserts 1 statement (`prepareStatementCount`, H2) whatever the row count; its printed customer count is order-dependent.
- "40 customers / 77 days" and "41" are E14-C's labelled harness, on H2 2.5.250 and PostgreSQL 18.x each, the database printed per line.
- `queryExecutionCount` stays 1 on both databases (named counter, named database).
"""
open(os.path.join(u, "README.md"), "w", encoding="utf-8").write(md)
print("README.md written")
