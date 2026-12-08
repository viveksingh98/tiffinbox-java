#!/usr/bin/env python3
"""mk35.py — c10-unit35 (ev35 2026-12-08): the harness trees, as BLUE S5B's scripts/mk.py made them, from this unit's own trees. NEVER SHIPPED.
usage: python3 -I mk35.py P HARNESS_DIR      (P holds tbe = before/ (unit 34's after) and ta = after/ (the anchor change), unbuilt copies)
  hS = tbe + unit 32's statement counter Ev32Sql (its Ev32Ways dependency removed, as BLUE's mk.py)            S = the shipped tree before 35
  hC = ta  + the counter                                                                                        C = the chosen edit set
  hO = hC with ONE line changed: PATCH a customer -> hasAuthority("OWNER")   (the exercise's wrong solution)   O
  hN = hC with ONE line removed: the signed-in name out of the key's fingerprint                               N
Every substitution asserted to apply exactly once."""
import os, shutil, sys

P, h = sys.argv[1:3]
WJ = "tiffinbox-web/src/main/java/com/tiffinbox/web"


def sub(path, old, new):
    t = open(path).read()
    assert t.count(old) == 1, (path, old[:70], t.count(old))
    open(path, "w").write(t.replace(old, new))


def fresh(src, dst):
    d = os.path.join(P, dst)
    if os.path.exists(d):
        shutil.rmtree(d)
    shutil.copytree(os.path.join(P, src), d, symlinks=True, ignore=shutil.ignore_patterns("target"))
    return d


ev = open(os.path.join(h, "Ev32Sql.java")).read()
old = "        private final Ev32Ways.Dispatch dispatch;\n\n        Last(Ev32Ways.Dispatch dispatch) {\n            this.dispatch = dispatch;\n        }\n\n"
assert ev.count(old) == 1
ev = ev.replace(old, "")
old2 = 'return last + " · owns() calls so far " + dispatch.ownsCalls();'
assert ev.count(old2) == 1
ev = ev.replace(old2, "return last;")
for src, dst in (("tbe", "hS"), ("ta", "hC")):
    d = fresh(src, dst)
    open(os.path.join(d, WJ, "Ev32Sql.java"), "w").write(ev)
o = fresh("hC", "hO")
sub(os.path.join(o, WJ, "TiffinBoxSecurity.java"),
    '.requestMatchers(HttpMethod.PATCH, "/api/v1/customers/{name}").access(billOwner())',
    '.requestMatchers(HttpMethod.PATCH, "/api/v1/customers/{name}").hasAuthority("OWNER")')
n = fresh("hC", "hN")
sub(os.path.join(n, WJ, "IdempotencyKeyFilter.java"),
    '            sha.update(("principal " + (who == null ? "-" : who.getName()) + "\\n").getBytes(StandardCharsets.UTF_8));\n', "")
print("hS hC hO hN made")
