#!/usr/bin/env python3
"""readme11.py UNITDIR — writes UNITDIR/README.md from the shipped captures (.r-*.out): every value is read off a capture line, never typed.
A value whose regex finds nothing stops the generator (exit 1, README not written). The hook is written only if T1's lines show it on BOTH
databases in all three runs with the no-date count; else the README says the hook is STRUCK. The three-flag finding is written only off the
two printed SQL lines. Prints the md5 it wrote."""
import hashlib, os, re, sys
u = sys.argv[1]
ks = ("tree", "pin", "tie", "sql", "s1", "exercise", "stale")
cap = {k: open(f"{u}/.r-{k}.out", encoding="utf-8").read() for k in ks if os.path.exists(f"{u}/.r-{k}.out")}
md5 = {k: hashlib.md5(open(f"{u}/.r-{k}.out", "rb").read()).hexdigest() for k in cap}
def need(k, rx, grp=1):
    m = re.search(rx, cap.get(k, ""), re.M)
    if not m: print(f"readme11: not found in .r-{k}.out: {rx[:70]}"); sys.exit(1)
    return m.group(grp).strip()
def sect(lab):
    m = re.search(rf"^TIE \[{lab}\] runs (\d+) · the masked bodies identical in all \d+: (yes|no)\n((?:  [^\n]*\n?)*)", cap["tie"], re.M)
    if not m: print(f"readme11: no TIE [{lab}] section"); sys.exit(1)
    return m.group(1), m.group(2), m.group(3)
def ev(body, tag):
    m = re.search(rf"^  EV11 {re.escape(tag)} ([^\n]*)$", body, re.M); return m.group(1) if m else "(no line)"
def db(line):
    m = re.search(r"the database: \[(\w+)\] asked (\S+) · answered \S+ · (.*)$", line); return (m.group(1), m.group(2), m.group(3)) if m else ("?", "?", "?")
tree = need("tree", r"HEAD:c11-unit08/after ([0-9a-f]{40})"); same = need("tree", r"byte for byte \(target/ excluded\): (\w+)$")
pinned = need("pin", r"^PINNED git show HEAD:c7-unit39/pinned\.txt line 1: (.*)$"); live = need("pin", r"^PINNED the LIVE Course 7 unit 39 script holds it byte-exact at lines: (.*)$")
migs = re.findall(r"^(MIG [^\n]+|OLDLINE [^\n]+|DERIVED [^\n]+)$", cap["pin"], re.M)
pins = re.findall(r"^  (EV11PIN \[[^\n]+)$", cap["pin"], re.M)
if len(pins) < 8: print("readme11: fewer than 8 EV11PIN lines"); sys.exit(1)
S = {lab: sect(lab) for lab in ("pg", "h2", "h2pg", "h2pgfull")}
def half(lab, folder):          # ruling (c): each half per label exactly as printed - outcome, SQLSTATE, history read back, phone column
    m = re.search(rf"^EV11PIN \[{lab}\] {folder} asked [^\n]*? -> (ACCEPTED|REFUSED)(?:[^\n]*?SQLSTATE (\w+))?[^\n]*? · history (\d+ \[[^\n]*?\]) · customer columns \[([^]]*)\]$", "\n".join(pins), re.M)
    if not m: print(f"readme11: no EV11PIN [{lab}] {folder} line"); sys.exit(1)
    return f"{m.group(1)}{' ' + m.group(2) if m.group(2) else ''} · history `{m.group(3)}` · phone column: {'yes' if 'phone' in m.group(4).split(',') else 'no'}"
def halfv(lab, folder):         # the same line's fields, for the generated per-label sentence
    m = re.search(rf"^EV11PIN \[{lab}\] {folder} asked [^\n]*? -> (ACCEPTED|REFUSED)(?:[^\n]*?SQLSTATE (\w+))?[^\n]*? · history (\d+) (\[[^\n]*?\]) · customer columns \[([^]]*)\]$", "\n".join(pins), re.M)
    return (m.group(1), m.group(2) or "", int(m.group(3)), m.group(4), "phone" in m.group(5).split(","))
HV = {(lab, f): halfv(lab, f) for lab in ("h2", "h2pg", "h2pgfull", "pg") for f in ("autoinc", "fail")}
def lastrow(lab, f):
    return HV[(lab, f)][3].split(", ")[-1].rstrip("]")
def perlab(lab):
    a, f = HV[(lab, "autoinc")], HV[(lab, "fail")]
    first = ("accepted the old line" if a[0] == "ACCEPTED" else f"refused the old line ({a[1]}, history {a[2]}{', last row `' + lastrow(lab, 'autoinc') + '`' if a[2] else ''})")
    second = (f"kept the second half-applied (history {f[2]}, last row `{lastrow(lab, 'fail')}`, `phone` column present)" if f[4] and lastrow(lab, "fail").endswith(":false")
              else f"rolled the second back (history {f[2]}, last row `{lastrow(lab, 'fail')}`, no `phone` column)" if not f[4] else f"second half: {f[0]} {f[1]}, history {f[2]}, phone {f[4]}")
    who = (" — the sentence's H2" if lab == "h2" and a[0] == "ACCEPTED" and f[4] else " — the sentence's PostgreSQL" if lab == "pg" and a[0] == "REFUSED" and a[2] == 0 and not f[4] else "")
    return f"`{lab}` {first}; {second}{who}."
readlab = "Read per label (generated from the EV11PIN lines below): " + " ".join(perlab(l) for l in ("h2", "h2pg", "h2pgfull", "pg"))
halves = "\n".join(f"| `{lab}` | {half(lab, 'autoinc')} | {half(lab, 'fail')} |" for lab in ("h2", "h2pg", "h2pgfull", "pg"))
nodate = "rows with no created_at 4 [Ravi, Meera, Sunil, Priya]"
t1pg, t1h2 = ev(S["pg"][2], "T1"), ev(S["h2"][2], "T1")
hook = (S["pg"][:2] == ("3", "yes") and S["h2"][:2] == ("3", "yes") and t1pg.startswith(nodate + " · newest, ties by id [Ravi,")
        and t1h2.startswith(nodate + " · newest, ties by id [Kavya,") and "theNewestCustomerTieBrokenById <<< FAILURE!" in S["pg"][2])
hooktxt = ('**Allowed, as captured** (T1, three runs on each database, the masked bodies identical, the no-date count printed in every run): '
           '"Same test, same file. H2 says Kavya. PostgreSQL says Ravi."') if hook else '**STRUCK** — T1 did not show it 6 of 6; say only "a seed row with no date".'
rows = []
for lab in ("h2", "h2pg", "h2pgfull", "pg"):
    n, sm, b = S[lab]; h = ev(b, "H"); first = re.search(r" · first (\w+) · ", h); hv = "red" if "theNewestCustomerIsTheOneJustAdded <<< FAILURE!" in b else "green"
    t1 = "red" if "theNewestCustomerTieBrokenById <<< FAILURE!" in b else "green"; nl = "red" if "theNewestCustomerWithNullsLast <<< FAILURE!" in b else "green"
    r = re.search(r"^  EV11 R unquoted history(?: rows (\d+)|: (\w+Exception: [^·\n]*?)) · ", b, re.M)
    rv = (f"{r.group(1)} rows" if r and r.group(1) else (f"`{r.group(2).strip()}`" if r else "(no line)"))
    rows.append(f"| `{lab}` | {n} · identical: {sm} | {db(h)[2]} | {first.group(1) if first else '?'} ({hv}) | {t1} | {nl} | {rv} |")
HF = {}
for lab in ("h2", "h2pg", "h2pgfull", "pg"):
    b = S[lab][2]; fm = re.search(r" · first (\w+) · ", ev(b, "H")); r = re.search(r"^  EV11 R unquoted history(?: rows (\d+)|: (\w+Exception))", b, re.M)
    HF[lab] = (fm.group(1) if fm else "?", (r.group(1) or r.group(2)) if r else "?")
def hfs(lab): return f"`{lab}` first {HF[lab][0]}, unquoted history {HF[lab][1]}"
modeline = ("`MODE=PostgreSQL` alone (`h2pg`, runs " + S["h2pg"][0] + ", `h2pgfull` runs " + S["h2pgfull"][0] + ") changes neither the order nor the unquoted history name here (generated: " + " · ".join(hfs(l) for l in ("h2", "h2pg", "h2pgfull", "pg")) + ")"
            + ("; the three flags (`h2pgfull`) change both." if HF["h2pgfull"][0] != HF["h2"][0] and HF["h2pgfull"][1] != HF["h2"][1] else "; the three flags (`h2pgfull`): STRUCK - they did not change both.")) \
           if HF["h2pg"] == HF["h2"] else "**STRUCK:** `MODE=PostgreSQL` alone changed the order or the history name here: " + " · ".join(hfs(l) for l in ("h2", "h2pg", "h2pgfull", "pg"))
lpg = re.search(r"ties by id \[([^]]*)\]", t1pg); lh2 = re.search(r"ties by id \[([^]]*)\]", t1h2); nd = "Ravi, Meera, Sunil, Priya"
whyravi = ("Why Ravi: four seed rows have no `created_at`; in T1's printed lists PostgreSQL put those rows first in a descending sort, H2 put them last, and the tie among them is broken by id."
           if lpg and lh2 and lpg.group(1).startswith(nd) and lh2.group(1).endswith(nd) else "Why Ravi: STRUCK - T1's printed lists do not show the no-date rows first on pg and last on h2.")
n1 = []
for k in ("collation findAllByOrderByNameAsc", "avg", "intdiv", "concatnull", "textequality"):
    a = re.search(rf"^  EV11 N1 {k} (.*)$", S["h2"][2], re.M); b = re.search(rf"^  EV11 N1 {k} (.*)$", S["pg"][2], re.M)
    n1.append(f"| `{k}` | `{a.group(1) if a else '-'}` | `{b.group(1) if b else '-'}` |")
sqlf = need("sql", r"^SQL \[h2pgfull\] the query Hibernate printed for 'order by c\.createdAt desc nulls last': (.*)$")
sqlp = need("sql", r"^SQL \[pg\] the query Hibernate printed for 'order by c\.createdAt desc nulls last': (.*)$")
finding = ("**Finding (the three-flag URL, `h2pgfull`):** the exercise's solution `desc nulls last` is red there (the `tie` and `sql` captures). "
           "The two printed SQL lines are the capture: on `h2pgfull` Hibernate printed `" + sqlf + "`; on `pg` it printed `" + sqlp + "`. "
           "So the printed SQL shows the clause is not sent to H2. No cause is claimed beyond the printed SQL.") if (sqlf.endswith("desc") and sqlp.endswith("nulls last")) else "**STRUCK:** the printed SQL did not show the clause left out on h2pgfull."
s1 = need("s1", r"^(EXPECT [^\n]+)$")
s1runs = re.findall(r"^(Tests run: [^\n]+ -- in com\.tiffinbox\.[^\n]+)$", cap["s1"], re.M)
s1red = re.findall(r"^(RED [^\n]+|FAILLINE [^\n]+)$", cap["s1"], re.M); s1db = re.findall(r"^(EV11DB [^\n]+)$", cap["s1"], re.M)
s1cause = need("s1", r"^S1 the PostgreSQL cause line\(s\): (.*)$")
exq = need("exercise", r"^EXERCISE — exercise/check\.sh: \"([^\"]+)\""); exqn = need("exercise", r"\((\d+) words by wc -w\)")
exs = need("exercise", r"^the solution, in one sentence: \"([^\"]+)\""); exsn = need("exercise", r"^the solution, in one sentence: \"[^\"]+\" \((\d+) words\)")
exl = re.findall(r"^([a-z0-9-]+: file [^\n]+)$", cap["exercise"], re.M)
stale = cap.get("stale", "").rstrip("\n")
s1form = ("The two red tests are written to H2's `merge … key (…)` form (the FAILLINE lines above); this unit edits no anchor line."
          if len([x for x in s1red if x.startswith("FAILLINE ") and "merge into app_user" in x and " key (username)" in x]) == 2 else "The two red tests: STRUCK - the FAILLINE lines do not both show H2's merge … key form.")
out = f"""# Course 11 · unit 11 — Testcontainers vs H2, Honestly

**A harness unit: no anchor change.** `before` = `after` = `../c11-unit08/after` (no copy kept here; unit 10 keeps none either). `HEAD:c11-tiffinbox` = `HEAD:c11-unit08/after` = `{tree}`; `../c11-tiffinbox` equals it byte for byte: {same}. The harness classes (`harness/ev11h/`, package `ev11h`, outside `com.tiffinbox`) and the exercise answers (`exercise/`, copied as package `ev11x.<answer>`) go into a scratch copy only.

Every value below is generated by `harness/readme11.py` from the captures `bash receipts.sh` writes (`.r-<part>.out`, md5 in `receipts.md5`: {" · ".join(f"{k} `{v}`" for k, v in md5.items())}). Run-varying values (load, volume totals, a body that differed) are in `.r-<part>.run`, never here. No capture carries a duration.

**One label per JDBC URL**, and every database-dependent test prints AND asserts the database that answered (the product, the URL asked for, and for H2 its own `MODE` setting read back): `h2` = `jdbc:h2:mem:…;DB_CLOSE_DELAY=-1` · `h2pg` = the same + `MODE=PostgreSQL` alone · `h2pgfull` = + `MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH` · `pg` = PostgreSQL in a Testcontainers container, the anchor's image by digest.

## T1 — the tie-break test (`order by c.createdAt desc, c.id`), three runs per database

- `pg`: runs {S["pg"][0]}, masked bodies identical: {S["pg"][1]} — `{t1pg}`
- `h2`: runs {S["h2"][0]}, masked bodies identical: {S["h2"][1]} — `{t1h2}`
- The hook: {hooktxt} {whyravi}

## H1-H4 and the reverse case, per label

| label | runs | the database that answered | `desc` (no second key): first | T1 (`desc, c.id`) | `desc nulls last` | `flyway_schema_history` unquoted |
|---|---|---|---|---|---|---|
{chr(10).join(rows)}

{modeline}

{finding}

## P1-P2 — the pinned sentence (C11-3), both halves on the four labels

The sentence, read by `git show HEAD:c7-unit39/pinned.txt` (line 1), byte-exact in the LIVE Course 7 unit 39 script at line {live}:

> {pinned}

The migration folders are taken by `git show` inside the receipt, never retyped. **The `autoinc` V1 is derived: unit 36's V1 with the old line put back** — TiffinBox's old line lived as Java text in Course 7 unit 03's `Database.java:31` (commit `155f5565aad1`), never in a `.sql` file; the `fail` folder is unit 36's V1, V2 and its harness V3 (commit `877936e8bf5e`). In the README's words: derived: unit 36's V1 with the old line put back.

```
{chr(10).join(migs)}
```

| label | first half: the old `AUTO_INCREMENT` line (`autoinc`) | second half: the half-applied migration (`fail`) |
|---|---|---|
{halves}

{readlab} The table above is generated from the same lines.

Each half per label, as printed (label, URL asked, H2's settings read back, the database, the outcome, Flyway's history read back, the customer table's columns):

```
{chr(10).join(pins)}
```

## N1 — what did not differ (`h2` vs `pg`, the same run as T1)

| comparison | h2 | pg |
|---|---|---|
{chr(10).join(n1)}

## S1 — the S11.18 census on PostgreSQL (the seven classes, the default test execution, a fresh container)

{s1}

```
{chr(10).join(s1db + s1runs + s1red)}
```

The PostgreSQL cause line: `{s1cause}`. {s1form}

## X1 — the exercise

"{exq}" ({exqn} words). **Both databases = plain H2 and PostgreSQL** — not H2 in `MODE=PostgreSQL`, not the three-flag URL. The shipped `exercise/NewestCustomerExerciseIT.java` is BROKEN (`desc`). The solution, in one sentence: "{exs}" ({exsn} words). `exercise/check.sh` reads the plain-H2 line AND the PostgreSQL line, each with its database line, the first name off the printed list, and the test's result — never one exit alone. Each near miss changes one thing.

```
{chr(10).join(exl)}
```

## The stale-reader hunt (listed, nothing edited)

```
{stale}
```
"""
open(f"{u}/README.md", "w", encoding="utf-8").write(out)
print("readme11: wrote README.md", hashlib.md5(out.encode()).hexdigest())
