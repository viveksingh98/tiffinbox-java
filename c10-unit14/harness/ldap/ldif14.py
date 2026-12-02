#!/usr/bin/env python3
"""c10-unit14/harness/ldap/ldif14.py — the course's harness. Writes the run's directory as an LDIF (mode 600, under a secrets/ folder
only - S10.38) from the run's password files; prints its SHAPE (entries, people, groups, how userPassword is stored), never a value.
  ldif14.py STORE PWDIR OUT     STORE: clear (userPassword = the run's password as is), bcrypt (userPassword = PWDIR/<name>.bcrypt,
                                the {bcrypt} form harness/src/c10u14/Hash14.java made with Spring Security's delegating encoder) or noop
                                ({noop} + the password - the exercise's refused answer). People: Asha (the directory's own password,
                                different from her table password), Ravi; groups cn=owner (Asha), cn=customer (Ravi)."""
import os, sys
store, pwdir, out = sys.argv[1:4]
assert "/secrets/" in os.path.abspath(out) + "/", "the LDIF goes under a secrets/ folder only (S10.38)"
def pw(name):
    if store == "bcrypt": return open(os.path.join(pwdir, name + ".bcrypt")).read().strip()
    v = open(os.path.join(pwdir, name)).read().strip()
    return "{noop}" + v if store == "noop" else v
B = "dc=tiffinbox,dc=local"
E = [[f"dn: {B}", "objectClass: top", "objectClass: domain", "dc: tiffinbox"],
     [f"dn: ou=people,{B}", "objectClass: organizationalUnit", "ou: people"],
     [f"dn: ou=groups,{B}", "objectClass: organizationalUnit", "ou: groups"]]
for n in ("Asha", "Ravi"):
    E.append([f"dn: uid={n},ou=people,{B}", "objectClass: inetOrgPerson", f"uid: {n}", f"cn: {n}", f"sn: {n}", "userPassword: " + pw(n.lower())])
E.append([f"dn: cn=owner,ou=groups,{B}", "objectClass: groupOfNames", "cn: owner", f"member: uid=Asha,ou=people,{B}"])
E.append([f"dn: cn=customer,ou=groups,{B}", "objectClass: groupOfNames", "cn: customer", f"member: uid=Ravi,ou=people,{B}"])
os.umask(0o077)
open(out, "w").write("\n\n".join("\n".join(e) for e in E) + "\n")
os.chmod(out, 0o600)
shape = {"clear": "the password as is (no {id} prefix)", "bcrypt": "{bcrypt}$2a$10$<53>", "noop": "{noop}<the password>"}[store]
print(f"LDIF ({store}): entries {len(E)} · people 2 (Asha, Ravi) · groups 2 (cn=owner: Asha, cn=customer: Ravi) · userPassword stored as {shape} · "
      f"mode {oct(os.stat(out).st_mode & 0o777)[2:]} · under secrets/: yes")
