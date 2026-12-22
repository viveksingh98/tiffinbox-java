"""compare25.py FILED LABEL=RAN... - Course 11 unit 25: what three comparisons see. FILED and RAN are count25.py --write lists. For each RAN: the total alone, the
class list alone (names per module and execution id), and the count of every class."""
import sys
def rd(f): return {tuple(l.split()[:3]): int(l.split()[3]) for l in open(f, encoding="utf-8") if l.strip()}
a = rd(sys.argv[1])
for x in sys.argv[2:]:
    n, f = x.split("=", 1); b = rd(f); d = sorted(k[2].rsplit(".", 1)[-1] for k in set(a) | set(b) if a.get(k) != b.get(k))
    print(f"{n}: the total alone: {sum(a.values())} and {sum(b.values())}, {'equal' if sum(a.values()) == sum(b.values()) else 'differs'} · the class list alone: {'equal' if set(a) == set(b) else 'differs'} · every class's count: {len(d)} differ{'s' if len(d) == 1 else ''}{' (' + ', '.join(d) + ')' if d else ''}")
