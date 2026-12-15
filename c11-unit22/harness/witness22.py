"""witness22.py LOG — Course 11 unit 22 (EV22a's witness.py + the fields test's own rows): reads the FIXTURE22 lines the labelled harness
harness22.FixtureWitness prints after each test class (in run order) and derives: classes witnessed, contexts, contexts on jdbc:h2:mem:tiffinbox,
WRITER CLASSES (the customer table's row count on the shared H2 is higher after the class than after the class before it), rows first -> last,
and at CustomerFieldsTest: the table's rows, how many of them are Kavya, the context's cached list (absent / its size, Kavya in it), and rows
named zf<hex>- (the fixed test's own) left behind. Prints what it reads. DOES NOT COUNT: a class that writes and deletes in the same class
(net 0: the fixed CustomerFieldsTest is one, after/ only), writes to any other database, tables other than customer, a class without a
FIXTURE22 line. usage: witness22.py LOG [SEED_ROWS] (a class with no Spring test context prints 'no context')."""
import sys, re, hashlib
L = [l.split('FIXTURE22 ', 1)[1].strip() for l in open(sys.argv[1], errors='replace') if 'FIXTURE22 ' in l]
BASE = int(sys.argv[2]) if len(sys.argv) > 2 else None   # the seed's customer rows (V2's INSERT lines, derived by the caller): the first class compares with it
ctx = {}; prev = BASE; writers = []; first = None; at = None; before_fields = None
for l in L:
    cls = l.split(' | ')[0]; c = re.search(r'ctx#(\d+)', l); urls = re.findall(r'(jdbc:[^ ]+)', l)
    if c: ctx.setdefault(c.group(1), set()).update(urls)
    m = re.search(r'jdbc:h2:mem:tiffinbox rows (\d+) (\[[^\]]*\])', l)
    if m:
        n = int(m.group(1)); first = n if first is None else first
        if cls == 'CustomerFieldsTest':
            names = m.group(2); cm = re.search(r'\| cache customers (absent|(\d+) (\[[^\]]*\]))', l)
            kc = 'yes' if cm and cm.group(3) and re.search(r'[\[ ]Kavya[,\]]', cm.group(3)) else 'no'
            cache = 'absent' if not cm or cm.group(1) == 'absent' else f"{cm.group(2)} names, Kavya in it: {kc}"
            kr = len(re.findall(r':Kavya[,\]]', names)); zr = len(re.findall(r':zf[0-9a-f]{6}-[ab][,\]]', names))
            at = (f"AT CustomerFieldsTest: table rows {n} (after the class before it: {prev}) · Kavya rows {kr} · "
                  f"its context's cached list: {cache} · rows named zf<hex>- left behind {zr}")
        if prev is not None and n > prev: writers.append(f"{cls}+{n - prev}")
        prev = n
shared = [k for k, v in ctx.items() if any(u.startswith('jdbc:h2:mem:tiffinbox') for u in v)]
print(f"classes witnessed {len(L)} · contexts {len(ctx)} · on jdbc:h2:mem:tiffinbox {len(shared)} · another DataSource {sum(1 for k, v in ctx.items() if v and k not in shared)} · no DataSource {sum(1 for v in ctx.values() if not v)}")
print(f"writer classes (net customer rows up on the shared H2 after the class) {len(writers)}: {' '.join(sorted(writers))}")
print(f"writer set md5 {hashlib.md5(' '.join(sorted(re.sub(r'[+].*', '', w) for w in writers)).encode()).hexdigest()[:8]} · rows: the seed {BASE} -> after the first class {first} -> after the last {prev}")
print(at or "AT CustomerFieldsTest: no line")
