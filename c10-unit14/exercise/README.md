# Unit 14 · exercise

Comparison sign-in answers 500. Make the directory check the password instead.

As shipped it is broken: `TiffinBoxDirectory.java` here is unit 14's file with the sign-in switched to **password comparison** —
`LdapPasswordComparisonAuthenticationManagerFactory` with Spring Security's delegating encoder (BLUE's plant; the receipts' `tests`, tree
pcompare — all four `DirectoryLoginTest` tests go red, each answering 500). TiffinBox reads Asha's `userPassword` out of the directory and
checks it itself; the directory stores it as it is, with no `{id}` prefix, and the delegating encoder refuses to guess:
`IllegalArgumentException: Given that there is no default password encoder configured, each password must have a password encoding
prefix` → 500. The solution (`solution/`, unit 14's own file) signs in by **bind**: `LdapBindAuthenticationManagerFactory` — TiffinBox
hands the name and password to the directory, and the directory checks them.

Check it (from `c10-unit14/`, after `./receipts.sh` has built `.harness/x/after` and `.harness/ldapsrv`; OrbStack running):

    bash exercise/check.sh .harness/x/after 21538 .harness/run/ex exercise              # broken: FAIL, 500
    bash exercise/check.sh .harness/x/after 21538 .harness/run/ex solution              # the solution: PASS
    bash exercise/check.sh .harness/x/after 21538 .harness/run/ex refused/noop-ldif     # refused by name

`check.sh` compiles your `TiffinBoxDirectory.java` against the jar (first on the class path, it shadows the jar's class; never in the
jar), generates the run's directory — Asha's and Ravi's directory passwords and the LDIF, 600 files under the run's `secrets/` —
starts UnboundID's in-memory directory in the `eclipse-temurin:25-jre` image by digest (a TEST directory in a container, on
127.0.0.1:21535 only), starts TiffinBox on 21538 with the `ldap` profile, sends Asha's `GET /revenue` with her directory password, and
reads the directory's own operations log. It passes only when the answer is 200 **and** the directory recorded a successful bind as
`uid=Asha` — the directory checked the password. A password is never printed; the container is removed (`rm -fv`).

The refused variant (S10.35, the plausible wrong solution): `refused/noop-ldif/` keeps the comparison file and writes the LDIF with
`{noop}` in front of every password. Asha now gets 200 — the delegating encoder reads `{noop}` and compares plain text — but the
directory never checked anything: TiffinBox read her password out of the directory, and the directory holds it in clear text under a
prefix that says so. The check refuses it by name: 200, but no bind as Asha.
