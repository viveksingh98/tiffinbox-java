"""fisher23.py (unit 22's fisher.py, print relabelled planted / fixed twin) — RB NB RA NA — Fisher's exact test on the 2x2 (red / green x before / after): two-sided (sum of tables no more likely than the
observed) and one-sided (before has at least RB reds). math.comb only."""
import sys, math
rb, nb, ra, na = map(int, sys.argv[1:5]); R = rb + ra; N = nb + na
def p(x): return math.comb(nb, x) * math.comb(na, R - x) / math.comb(N, R)
lo, hi = max(0, R - na), min(nb, R); obs = p(rb)
two = sum(p(x) for x in range(lo, hi + 1) if p(x) <= obs * (1 + 1e-9)); one = sum(p(x) for x in range(rb, hi + 1))
print(f"FISHER planted red {rb} of {nb} · fixed twin red {ra} of {na} · two-sided p {two:.3g} · one-sided (planted > fixed) p {one:.3g}")
