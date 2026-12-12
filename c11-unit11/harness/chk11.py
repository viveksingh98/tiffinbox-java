#!/usr/bin/env python3
"""chk11.py UNITDIR — Course 11 unit 11's checker (chk10's form). Each check reads the shipped captures (.r-*.out, README.md) and is run TWICE:
on the real text (must be green) and on its own PLANT - the same text with one thing changed the way a wrong run would change it (must be red).
A check that cannot fail, or cannot tell its plant from the real thing, fails this checker. Exit 0 only if every check is green on the real
text AND red on its plant. Reads values off the lines (lists, database lines, counts), never a verdict word alone (the exercise's SOLVED is
re-derived from the fields printed beside it)."""
import os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
REAL = {k: rd(f".r-{k}.out") for k in ("tree", "pin", "tie", "sql", "s1", "exercise", "stale", "scan")}
REAL["readme"] = rd("README.md")
PINNED = "H2 accepted TiffinBox's old AUTO_INCREMENT line and kept a half-applied migration; PostgreSQL refused the first and rolled back the second."
URL = {"h2": "jdbc:h2:mem:tiffinbox;DB_CLOSE_DELAY=-1", "h2pg": "jdbc:h2:mem:ev11;DB_CLOSE_DELAY=-1;MODE=PostgreSQL",
       "h2pgfull": "jdbc:h2:mem:ev11;DB_CLOSE_DELAY=-1;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH"}
PINFLAGS = {"h2": r";DB_CLOSE_DELAY=-1$", "h2pg": r";DB_CLOSE_DELAY=-1;MODE=PostgreSQL$",
            "h2pgfull": r";DB_CLOSE_DELAY=-1;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH$"}
NODATE = "rows with no created_at 4 [Ravi, Meera, Sunil, Priya]"
def g(rx, t, grp=1):
    m = re.search(rx, t, re.M); return m.group(1 if grp == 1 else grp) if m else None
def sub(T, k, a, b, n=1):
    assert a in T[k], f"plant anchor not found: {a[:60]}"
    T = dict(T); T[k] = T[k].replace(a, b, n); return T
def sect(t, lab):              # one label's section of .r-tie.out: 'TIE [lab] ...' up to the next TIE line
    m = re.search(rf"^TIE \[{lab}\] runs (\d+) · the masked bodies identical in all \d+: (yes|no)\n((?:  [^\n]*\n?)*)", t, re.M)
    return (int(m.group(1)), m.group(2), m.group(3)) if m else (0, "no", "")
def dbok(lab, line):           # the database printed on a line matches its label (product, URL asked, H2's MODE)
    if lab == "pg":
        return f"[pg] asked jdbc:postgresql://localhost:<port>/" in line and re.search(r"· PostgreSQL \d+\.\d+$", line) is not None
    return (f"[{lab}] asked {URL[lab]} · answered jdbc:h2:mem:" in line and re.search(r"· H2 2\.\d+\.\d+ \([0-9-]+\) · H2 MODE (\w+)$", line) is not None
            and g(r"· H2 MODE (\w+)$", line) == ("REGULAR" if lab == "h2" else "PostgreSQL"))
def ev(body, tag):
    return g(rf"^  EV11 {re.escape(tag)} ([^\n]*)$", body)
def basic(body):               # every run: maven ran, nothing downloaded, nothing pulled
    return re.search(r"^  maven exit \d+ · Downloading from 0 · image pulls 0$", body, re.M) is not None

def c_tree(T):
    t = T["tree"]
    return (re.search(r"^\.\./c11-tiffinbox = \.\./c11-unit08/after byte for byte \(target/ excluded\): yes$", t, re.M) is not None
            and (g(r"HEAD:c11-tiffinbox ([0-9a-f]{40})", t) or "").startswith("975f084b") and " · equal: yes" in t
            and g(r"DbAnswered\): (\d+)$", t) == "0" and "0 of before/ after/ present" in t and g(r"^a unit 09 folder named by this unit's files: (\d+)$", t) == "0")
def c_t1pg(T):                 # T1 on PostgreSQL ×3: the same body each run; the no-date count; the list; red on Ravi; the database asserted
    n, same, b = sect(T["tie"], "pg"); l = ev(b, "T1")
    return (n == 3 and same == "yes" and basic(b) and l is not None and l.startswith(NODATE + " · newest, ties by id [Ravi, Meera, Sunil, Priya, Kavya] · the database: ")
            and dbok("pg", l) and "RED ev11h.NewestCustomerIT.theNewestCustomerTieBrokenById <<< FAILURE!" in b
            and re.search(r"the same files as EV11a's runs: yes$", T["tie"], re.M) is not None)
def c_t1h2(T):
    n, same, b = sect(T["tie"], "h2"); l = ev(b, "T1")
    return (n == 3 and same == "yes" and basic(b) and l is not None and l.startswith(NODATE + " · newest, ties by id [Kavya, Ravi, Meera, Sunil, Priya] · the database: ")
            and dbok("h2", l) and "theNewestCustomerTieBrokenById <<<" not in b)
def c_labels(T):               # one label per URL, in every EV11 / EV11PIN line of every section
    for lab in ("pg", "h2", "h2pg", "h2pgfull"):
        n, same, b = sect(T["tie"], lab)
        ls = [x for x in b.splitlines() if x.startswith("  EV11 ") and "the database: [" in x]
        if n < 1 or not ls or not all(dbok(lab, re.sub(r"^.*?the database: ", "", x)) for x in ls): return False
    for lab in ("h2", "h2pg", "h2pgfull"):
        ls = re.findall(rf"^  EV11PIN \[{lab}\] \w+ asked (jdbc:h2:mem:pin\d+[^ ]*) · ", T["pin"], re.M)
        if len(ls) != 2 or not all(re.search(PINFLAGS[lab], x) for x in ls): return False
    return len(re.findall(r"^  EV11PIN \[pg\] \w+ asked jdbc:postgresql://localhost:<port>/", T["pin"], re.M)) == 2
def c_hx(T):                   # the ruling N_HX=3: h2pg and h2pgfull three runs each, the masked bodies identical
    return all(sect(T["tie"], lab)[:2] == (3, "yes") for lab in ("h2pg", "h2pgfull"))
def c_h(T):                    # H (no second key): green on h2 and h2pg, red on h2pgfull and pg; the no-date count in every H line
    want = {"h2": ("Kavya", False), "h2pg": ("Kavya", False), "h2pgfull": ("Ravi", True), "pg": ("Ravi", True)}
    for lab, (first, red) in want.items():
        n, same, b = sect(T["tie"], lab); l = ev(b, "H")
        if same != "yes" or l is None or not l.startswith(NODATE + " · ") or g(r" · first (\w+) · ", l) != first: return False
        if ("RED ev11h.NewestCustomerIT.theNewestCustomerIsTheOneJustAdded <<< FAILURE!" in b) != red: return False
    return True
def c_rev(T):                  # the reverse: the history unquoted - red on h2 and h2pg (not found), 10 rows on h2pgfull, 9 on pg
    out = {}
    for lab in ("h2", "h2pg", "h2pgfull", "pg"):
        n, same, b = sect(T["tie"], lab)
        out[lab] = g(r"^  EV11 R unquoted history rows (\d+) · ", b) or ("notfound" if re.search(r'^  EV11 R unquoted history: BadSqlGrammarException: Table "FLYWAY_SCHEMA_HISTORY" not found', b, re.M) else None)
    return out == {"h2": "notfound", "h2pg": "notfound", "h2pgfull": "10", "pg": "9"}
def c_n1(T):                   # what did not differ: each value equal on h2 and pg (avg compared as a double)
    a, b = sect(T["tie"], "h2")[2], sect(T["tie"], "pg")[2]
    for k in ("collation findAllByOrderByNameAsc", "intdiv", "concatnull", "textequality", "avg"):
        x = g(rf"^  EV11 N1 {k} (.*)$", a); y = g(rf"^  EV11 N1 {k} (.*)$", b)
        if x is None or y is None: return False
        if k == "avg": x, y = g(r"as double ([0-9.]+)\)", x), g(r"as double ([0-9.]+)\)", y)
        elif k != "collation findAllByOrderByNameAsc": x, y = x.split(" => ")[1], y.split(" => ")[1]
        if x is None or x != y: return False
    return True
def c_pinned(T):
    t = T["pin"]
    return g(r"^PINNED git show HEAD:c7-unit39/pinned\.txt line 1: (.*)$", t) == PINNED and g(r"^PINNED the LIVE Course 7 unit 39 script holds it byte-exact at lines: (.*)$", t) == "190"
def c_mig(T):                  # ruling (a): the files by git show; the old line's extract byte-equal to the derived file's line (re-read, not the 'yes')
    t = T["pin"]
    migs = re.findall(r"^MIG (fail/V[123]__\S+) = git show (877936e8bf5e):\S+ · exit 0 · blob [0-9a-f]{12} · md5 [0-9a-f]{8}… = the md5 EV11a measured with \(first 16 hex compared\): yes$", t, re.M)
    old = g(r"^OLDLINE git show 155f5565aad1:c7-unit03/after/tiffinbox-core/src/main/java/com/tiffinbox/Database\.java line 31 · blob [0-9a-f]{12} · leading spaces cut: (.*)$", t)
    der = g(r"^DERIVED line 3 \(leading spaces cut\): (.*) · byte-equal to OLDLINE \(leading spaces cut\): yes$", t)
    return (len(migs) == 3 and old == "id            BIGINT AUTO_INCREMENT PRIMARY KEY," and der == old
            and g(r"^OLDLINE the type cut from it: (.*)$", t) == "BIGINT AUTO_INCREMENT PRIMARY KEY"
            and re.search(r"^DERIVED autoinc/V1__customer_and_pause\.sql = [^\n]* · lines replaced 2 · md5 [0-9a-f]{8}… = the md5 EV11a measured with \(first 16 hex compared\): yes$", t, re.M) is not None)
def pinl(t, lab, folder):
    m = re.search(rf"^  EV11PIN \[{lab}\] {folder} asked [^\n]*$", t, re.M); return m.group(0) if m else None
def c_half1(T):                # the first half: the old AUTO_INCREMENT line
    t = T["pin"]; L = {lab: pinl(t, lab, "autoinc") for lab in ("h2", "h2pg", "h2pgfull", "pg")}
    if not all(L.values()) or not basic(t): return False
    return ("the database: H2 " in L["h2"] and "-> ACCEPTED migrationsExecuted=1 · history 2 " in L["h2"]
            and all("the database: H2 " in L[x] and "SQLSTATE 42001: " in L[x] and "[*]AUTO_INCREMENT" in L[x] and re.search(r" · history 2 \[[^]]*, 1:false\] · customer columns \[\]$", L[x]) for x in ("h2pg", "h2pgfull"))
            and "the database: PostgreSQL " in L["pg"] and 'SQLSTATE 42601: ERROR: syntax error at or near "AUTO_INCREMENT"' in L["pg"] and L["pg"].endswith(" · history 0 [] · customer columns []"))
def c_half2(T):                # the second half: half-applied on every H2 label, rolled back on PostgreSQL
    t = T["pin"]; L = {lab: pinl(t, lab, "fail") for lab in ("h2", "h2pg", "h2pgfull", "pg")}
    if not all(L.values()): return False
    return (all("the database: H2 " in L[x] and "SQLSTATE HY004: Unknown data type: \"EMAIL\"" in L[x] and re.search(r" · history 4 \[[^]]*, 1:true, 2:true, 3:false\] · customer columns \[[^]]*,phone\]$", L[x]) for x in ("h2", "h2pg", "h2pgfull"))
            and "the database: PostgreSQL " in L["pg"] and 'SQLSTATE 42601: ERROR: syntax error at or near "VARCHAR"' in L["pg"]
            and re.search(r" · history 2 \[1:true, 2:true\] · customer columns \[[^]]*\]$", L["pg"]) and "phone" not in L["pg"].split("customer columns")[1])
def c_sql(T):                  # ruling (b): the printed SQL - h2pgfull sent 'desc' (the clause not sent), pg sent 'desc nulls last'
    t = T["sql"]
    a = g(r"^SQL \[h2pgfull\] the query Hibernate printed for 'order by c\.createdAt desc nulls last': (.*)$", t)
    b = g(r"^SQL \[pg\] the query Hibernate printed for 'order by c\.createdAt desc nulls last': (.*)$", t)
    return (a == "select ce1_0.name from customer ce1_0 order by ce1_0.created_at desc" and b == "select ce1_0.name from customer ce1_0 order by ce1_0.created_at desc nulls last"
            and "RED ev11h.NewestCustomerIT.theNewestCustomerWithNullsLast <<< FAILURE!" in t.split("SQL [pg]")[0] and "RED " not in t.split("SQL [pg]")[1])
def c_s1(T):                   # the census: 41 tests, exactly the two named reds with their error line, every class on PostgreSQL, cleaned up
    t = T["s1"]
    runs = [int(x) for x in re.findall(r"^Tests run: (\d+), Failures: \d+, Errors: \d+, Skipped: \d+.* -- in com\.tiffinbox\.", t, re.M)]
    reds = sorted(re.findall(r"^RED (\S+) <<< (?:ERROR|FAILURE)!$", t, re.M))
    dbs = re.findall(r"^EV11DB (\w+) · the database: (\w+) ", t, re.M)
    return (sum(runs) == 41 and len(runs) == 7 and reds == ["com.tiffinbox.web.OneTimeCodeTest.aDisabledUsersCodeIsRefused", "com.tiffinbox.web.UsersTableTest.aRowWithNoHashCannotSignIn"]
            and len(re.findall(r"^FAILLINE (OneTimeCodeTest\.aDisabledUsersCodeIsRefused|UsersTableTest\.aRowWithNoHashCannotSignIn):\d+ » BadSqlGrammar [^\n]*merge into app_user [^\n]* key \(username\)", t, re.M)) == 2
            and len(dbs) == 7 and all(d == "PostgreSQL" for _, d in dbs) and 'S1 the PostgreSQL cause line(s): PSQLException: ERROR: syntax error at or near "("' in t
            and "census container removed by its own label: left 0" in t and re.search(r"over the part's start: \+0$", t, re.M) is not None
            and re.search(r"^maven exit \d+ · Downloading from 0 · image pulls 0$", t, re.M) is not None)
def c_ex(T):                   # the exercise: SOLVED re-derived from both database lines; 8 words; every near miss refused
    t = T["exercise"]
    rx = (r"\[h2\] the database: H2 [^·\n]+ · H2 MODE REGULAR · rows with no created_at 4 · newest first Kavya · test green"
          r" · \[pg\] the database: PostgreSQL [^·\n]+ · rows with no created_at 4 · newest first Kavya · test green")
    v = dict(re.findall(r"^([a-z0-9-]+): file [^\n]* -> (SOLVED|NOT SOLVED)", t, re.M))
    lines = dict(re.findall(r"^([a-z0-9-]+): (file [^\n]*)$", t, re.M))
    if v != {"broken": "NOT SOLVED", "solution": "SOLVED", "near-miss-nullsfirst": "NOT SOLVED", "near-miss-weakened": "NOT SOLVED",
             "near-miss-h2only": "NOT SOLVED", "near-miss-modealone": "NOT SOLVED"}: return False
    if any((re.search(rx, lines[a]) is not None) != (v[a] == "SOLVED") for a in v): return False
    return (g(r"^EXERCISE — exercise/check\.sh: \"Make the newest-customer test honest on both databases\.\" \((\d+) words by wc -w\)", t) == "8"
            and "both databases = plain H2" in t and len(re.findall(r"^exercise run \[(h2|pg|h2pg)\]: maven ran, Downloading from 0 · image pulls 0$", t, re.M)) == 3)
DUR = [r"Time elapsed", r"\b\d+(\.\d+)? ?(ms|s|sec|secs|seconds?|minutes?|min)\b", r"(?i)\b(faster|slower|quicker|duration|took)\b"]
def c_nodur(T):
    return not any(re.search(rx, T[k]) for rx in DUR for k in ("tree", "pin", "tie", "sql", "s1", "exercise", "stale"))
MASK_BAD = [r"(localhost|127\.0\.0\.1):\d", r"\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b", r"(?<!sha256:)\b[0-9a-f]{64}\b", r"SHAPE-FAIL", r"/tmp/c11u11\.", r"\bu11r[a-z0-9]{6}\b"]
def c_masks(T):
    return not any(re.search(rx, T[k]) for rx in MASK_BAD for k in ("pin", "tie", "sql", "s1", "exercise", "readme"))
def c_noDl(T):                 # every maven line in every capture: Downloading from 0, image pulls 0
    ls = re.findall(r"maven exit \d+ · Downloading from (\d+) · image pulls (\d+)", T["pin"] + T["tie"] + T["sql"] + T["s1"])
    return len(ls) >= 4 and all(a == "0" and b == "0" for a, b in ls)
def c_scan(T):
    t = T["scan"]; pl = re.findall(r"^plant(\d+) -> exit (\d)", t, re.M)
    return (re.search(r"^files scanned: \d+ · CLEAN \(0 generated values", t.split("-- the scan's plants")[0], re.M) is not None and len(pl) == 11 and all((e == "1") == (n != "0") for n, e in pl)
            and re.search(r"^-- the census password \(this run's; a fresh one of its shape under CONTAINERS=0\) planted into a copy of \.r-s1\.out \(must HIT, exit 1\): exit 1$", t, re.M) is not None
            and re.search(r"^secrets gate pg-password PLANT [^\n]*-> REFUSED · the masked form POSTGRES_PASSWORD=<pw>: lines hit 0 -> passes$", t, re.M) is not None
            and re.search(r"^  secrets11u exit 0$", t, re.M) is not None)
BADWORDS = [r"(?i)behaves like postgres", r"(?i)\brandom(ly)?\b", r"(?i)\balways\b", r"(?i)nulls last fixes"]
def c_readme(T):
    t = T["readme"]
    gen = re.search(r"^`MODE=PostgreSQL` alone \(`h2pg`, runs 3, `h2pgfull` runs 3\) changes neither the order nor the unquoted history name here \(generated: ", t, re.M) is not None
    return (gen and "Read per label (generated from the EV11PIN lines below): " in t and "derived: unit 36's V1 with the old line put back" in t and "155f5565aad1" in t and "877936e8bf5e" in t and PINNED in t
            and "the printed SQL shows the clause is not sent to H2" in t and not any(re.search(rx, t) for rx in BADWORDS))
CHECKS = [
 ("tree", c_tree, lambda T: sub(T, "tree", "byte for byte (target/ excluded): yes", "byte for byte (target/ excluded): no")),
 ("T1 pg ×3 (plant: the database line says H2 under the pg label)", c_t1pg, lambda T: dict(T, tie=re.sub(r"(TIE \[pg\][\s\S]*?  EV11 T1 [^\n]*?)· PostgreSQL 18\.\d+$", r"\1· H2 2.5.250 (2026-08-29) · H2 MODE REGULAR", T["tie"], count=1, flags=re.M))),
 ("T1 pg ×3 (plant: the no-date count missing)", c_t1pg, lambda T: dict(T, tie=re.sub(r"(TIE \[pg\][\s\S]*?  EV11 T1 )rows with no created_at 4 \[Ravi, Meera, Sunil, Priya\] · ", r"\1", T["tie"], count=1))),
 ("T1 pg ×3 (plant: the runs not identical)", c_t1pg, lambda T: sub(T, "tie", "TIE [pg] runs 3 · the masked bodies identical in all 3: yes", "TIE [pg] runs 3 · the masked bodies identical in all 3: no")),
 ("T1 h2 ×3 (plant: the ordered list in the wrong order)", c_t1h2, lambda T: dict(T, tie=re.sub(r"(TIE \[h2\][\s\S]*?  EV11 T1 [^\n]*?newest, ties by id )\[Kavya, Ravi, ", r"\1[Ravi, Kavya, ", T["tie"], count=1))),
 ("one label per URL (plant: h2pg on the three-flag URL)", c_labels, lambda T: sub(T, "tie", "[h2pg] asked " + URL["h2pg"] + " ·", "[h2pg] asked " + URL["h2pgfull"] + " ·")),
 ("one label per URL in P1-P2 (plant: h2pg on the three-flag URL)", c_labels, lambda T: dict(T, pin=re.sub(r"(EV11PIN \[h2pg\] autoinc asked jdbc:h2:mem:pin\d+;DB_CLOSE_DELAY=-1;MODE=PostgreSQL) ", r"\1;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH ", T["pin"], count=1))),
 ("h2pg / h2pgfull ×3 (plant: h2pgfull run once)", c_hx, lambda T: sub(T, "tie", "TIE [h2pgfull] runs 3 · the masked bodies identical in all 3: yes", "TIE [h2pgfull] runs 1 · the masked bodies identical in all 1: yes")),
 ("h2pg / h2pgfull ×3 (plant: h2pg bodies differ)", c_hx, lambda T: sub(T, "tie", "TIE [h2pg] runs 3 · the masked bodies identical in all 3: yes", "TIE [h2pg] runs 3 · the masked bodies identical in all 3: no")),
 ("H1-H4 per label (plant: h2pgfull H green)", c_h, lambda T: dict(T, tie=re.sub(r"(TIE \[h2pgfull\][\s\S]*?)  RED ev11h\.NewestCustomerIT\.theNewestCustomerIsTheOneJustAdded <<< FAILURE!\n", r"\1", T["tie"], count=1))),
 ("the reverse case (plant: pg 10 rows)", c_rev, lambda T: dict(T, tie=re.sub(r"(TIE \[pg\][\s\S]*?  EV11 R unquoted history rows )9 ", r"\g<1>10 ", T["tie"], count=1))),
 ("N1 what did not differ (plant: pg 7/2 = 3.5)", c_n1, lambda T: dict(T, tie=re.sub(r"(TIE \[pg\][\s\S]*?  EV11 N1 intdiv select 7 / 2 => )3", r"\g<1>3.5", T["tie"], count=1))),
 ("the pinned sentence byte-exact (plant: one byte off)", c_pinned, lambda T: sub(T, "pin", "and rolled back the second.", "and rolled back the second!")),
 ("the old line by git show (plant: an extract not byte-equal to the git-shown line)", c_mig, lambda T: sub(T, "pin", "leading spaces cut: id            BIGINT AUTO_INCREMENT PRIMARY KEY,", "leading spaces cut: id           BIGINT AUTO_INCREMENT PRIMARY KEY,")),
 ("the migration files by git show (plant: a file that is not the git-shown one)", c_mig, lambda T: sub(T, "pin", "= the md5 EV11a measured with (first 16 hex compared): yes", "= the md5 EV11a measured with (first 16 hex compared): no")),
 ("P1 the first half on four labels (plant: pg leaves a history row)", c_half1, lambda T: sub(T, "pin", " · history 0 [] · customer columns []", " · history 1 [1:false] · customer columns []")),
 ("P2 the second half on four labels (plant: pg keeps phone)", c_half2, lambda T: dict(T, pin=re.sub(r"(EV11PIN \[pg\] fail [^\n]*customer columns \[[^]]*)\]", r"\1,phone]", T["pin"], count=1))),
 ("the printed SQL (plant: the clause sent on h2pgfull)", c_sql, lambda T: dict(T, sql=re.sub(r"^(SQL \[h2pgfull\][^\n]*created_at desc)$", r"\1 nulls last", T["sql"], count=1, flags=re.M))),
 ("S1 census (plant: a third red)", c_s1, lambda T: dict(T, s1=T["s1"].replace("RED com.tiffinbox.web.OneTimeCodeTest", "RED com.tiffinbox.web.CustomerPatchesTest.aPatchKeepsTheName <<< ERROR!\nRED com.tiffinbox.web.OneTimeCodeTest", 1))),
 ("S1 census (plant: a class on H2)", c_s1, lambda T: dict(T, s1=re.sub(r"^(EV11DB \w+ · the database: )PostgreSQL ", r"\1H2 ", T["s1"], count=1, flags=re.M))),
 ("X1 exercise (plant: the weakened near miss read as SOLVED)", c_ex, lambda T: dict(T, exercise=re.sub(r"^(near-miss-weakened: file [^\n]*) -> NOT SOLVED:[^\n]*$", r"\1 -> SOLVED", T["exercise"], count=1, flags=re.M))),
 ("X1 exercise (plant: SOLVED on one database line)", c_ex, lambda T: dict(T, exercise=re.sub(r"^(near-miss-h2only: file [^\n]*) -> NOT SOLVED:[^\n]*$", r"\1 -> SOLVED", T["exercise"], count=1, flags=re.M))),
 ("no duration (plant: a duration word)", c_nodur, lambda T: dict(T, tie=T["tie"] + "  Tests run: 6 -- Time elapsed: 3.2 s\n")),
 ("masks (plant: a raw port)", c_masks, lambda T: dict(T, tie=T["tie"] + "  EV11 T1 jdbc:postgresql://localhost:55012/test\n")),
 ("offline (plant: a download)", c_noDl, lambda T: sub(T, "tie", "· Downloading from 0 ·", "· Downloading from 1 ·")),
 ("scan + secrets gates (plant: secrets exit 1)", c_scan, lambda T: sub(T, "scan", "  secrets11u exit 0", "  secrets11u exit 1")),
 ("scan (plant: the census password not refused)", c_scan, lambda T: dict(T, scan=re.sub(r"(must HIT, exit 1\)): exit 1$", r"\1: exit 0", T["scan"], count=1, flags=re.M))),
 ("README (plant: 'behaves like PostgreSQL')", c_readme, lambda T: dict(T, readme=T["readme"] + "\nH2's PostgreSQL mode behaves like PostgreSQL.\n")),
]
bad = 0
for name, fn, plant in CHECKS:
    try: r = fn(REAL)
    except Exception: r = False
    try: p = fn(plant(REAL))
    except Exception: p = True     # a plant that cannot be made cannot be told apart: the check fails
    good = r and not p; bad += not good
    print(f"{'OK  ' if good else 'FAIL'} {name}: real {'green' if r else 'RED'} · plant {'RED' if not p else 'green (cannot tell)'}")
print(f"chk11: {len(CHECKS) - bad}/{len(CHECKS)} checks green on the real text and red on their plant")
sys.exit(1 if bad else 0)
