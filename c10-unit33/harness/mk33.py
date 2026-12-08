#!/usr/bin/env python3
"""mk33.py — c10-unit33 (ev33 2026-12-08): makes the harness tree `th` from a copy of after/ (= c10-unit32/after = c10-tiffinbox, unchanged).
NEVER SHIPPED: c10-tiffinbox is not edited by unit 33. usage: python3 -I mk33.py TREE HARNESS_DIR UNIT32_HARNESS_DIR
Changes (each asserted to apply exactly once):
  1 tiffinbox-web/pom.xml: + spring-security-acl (Boot-managed, no version; the seed m2-seed-c10-s5b holds 7.1.3) — as the S5B probe's mktp.py
  2 + ProbeS5B.java (the S5B probe's harness, copied unchanged: its Acl class = the ACL module's beans, the labelled route /probe/s5b/acl/{name})
    + Ev32Sql.java = unit 32's harness statement counter (a datasource proxy) with its Ev32Ways dependency removed exactly as mktp.py does
    + BlueShare.java (BLUE S5B's shares-table rule, copied unchanged) + Ev33Wrong.java (the exercise's wrong solution as a start switch)
  3 + db/probe-acl/V900__probe_acl.sql (the four ACL tables; read only when a start adds that Flyway location)
  4 TiffinBoxSecurity: the bill line's rule = unit 32's billOwner() unless --blue.share is set (BLUE's ts edit: + a JdbcTemplate parameter)
Not copied from mktp.py (unit 33 does not read them): the probe's unit 34 / 35 rule lines and its IdempotencyKeyFilter switch."""
import os, shutil, sys

tree, h, h32 = sys.argv[1:4]
W = os.path.join(tree, "tiffinbox-web")
J = os.path.join(W, "src/main/java/com/tiffinbox/web")


def sub(path, old, new):
    t = open(path).read()
    assert t.count(old) == 1, (path, old[:60], t.count(old))
    open(path, "w").write(t.replace(old, new))


pom = os.path.join(W, "pom.xml")
t = open(pom).read()
a = t.index("      <artifactId>spring-security-ldap</artifactId>")
j = t.index("</dependency>", a) + len("</dependency>")
open(pom, "w").write(t[:j] + "\n    <!-- C10 UNIT 33 HARNESS: the ACL module, Boot-managed -->\n    <dependency>\n      <groupId>org.springframework.security</groupId>\n"
                     "      <artifactId>spring-security-acl</artifactId>\n    </dependency>" + t[j:])

for f in ("ProbeS5B.java", "BlueShare.java", "Ev33Wrong.java"):
    shutil.copy(os.path.join(h, f), J)
ev = open(os.path.join(h32, "Ev32Sql.java")).read()
old = ("        private final Ev32Ways.Dispatch dispatch;\n\n        Last(Ev32Ways.Dispatch dispatch) {\n            this.dispatch = dispatch;\n        }\n\n")
assert ev.count(old) == 1
ev = ev.replace(old, "")
old2 = 'return last + " · owns() calls so far " + dispatch.ownsCalls();'
assert ev.count(old2) == 1
ev = ev.replace(old2, "return last;")
open(os.path.join(J, "Ev32Sql.java"), "w").write(ev)

d = os.path.join(W, "src/main/resources/db/probe-acl")
os.makedirs(d)
shutil.copy(os.path.join(h, "V900__probe_acl.sql"), d)

sec = os.path.join(J, "TiffinBoxSecurity.java")
sub(sec, "            org.springframework.core.env.Environment env,\n",
    "            org.springframework.core.env.Environment env,\n"
    "            org.springframework.jdbc.core.JdbcTemplate blueJdbc,   // C10 UNIT 33 HARNESS (BLUE S5B #791)\n")
sub(sec, '.requestMatchers("/api/v1/customers/{name}/bill", "/api/v1/customers/{name}/bill-link").access(billOwner())',
    '.requestMatchers("/api/v1/customers/{name}/bill", "/api/v1/customers/{name}/bill-link").access(env.getProperty("blue.share", "").isEmpty() ? billOwner() : BlueShare.billOwnerOrShared(blueJdbc))')
print("th made")
