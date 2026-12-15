"""cp23.py k N — exact (Clopper-Pearson) two-sided 95 % interval for k red of N, by bisection on the binomial tail (math.comb only);
for k = 0 also the one-sided 95 % upper bound 1 - 0.05**(1/N)."""
import sys, math
k, n = int(sys.argv[1]), int(sys.argv[2])
def tail_ge(p):  # P(X >= k)
    return sum(math.comb(n, i) * p**i * (1 - p)**(n - i) for i in range(k, n + 1))
def tail_le(p):  # P(X <= k)
    return sum(math.comb(n, i) * p**i * (1 - p)**(n - i) for i in range(0, k + 1))
def bis(f, target, increasing):
    lo, hi = 0.0, 1.0
    for _ in range(200):
        mid = (lo + hi) / 2
        if (f(mid) < target) == increasing: lo = mid
        else: hi = mid
    return (lo + hi) / 2
lower = 0.0 if k == 0 else bis(tail_ge, 0.025, True)
upper = 1.0 if k == n else bis(tail_le, 0.025, False)
line = f"CP95 k={k} N={n} interval {lower:.3f}-{upper:.3f}"
if k == 0: line += f" · one-sided 95 % upper {1 - 0.05 ** (1 / n):.4f}"
print(line)
