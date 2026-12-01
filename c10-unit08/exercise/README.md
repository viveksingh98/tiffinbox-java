# Unit 08 · exercise

The table has no hashes and every sign-in fails. Give Asha a password without committing one.

As shipped it is broken: `TiffinBoxSecurity.java` here is unit 08's file without the `ApplicationRunner` (`passwordsFromConfigTree`).
V8 creates every row with `password_hash` NULL, so `TiffinBoxUsers` finds Asha's row and no hash, and every sign-in is refused — 401
(the receipts' `tests`, tree P3: the earlier tests that sign in go red). The solution (`solution/TiffinBoxSecurity.java`, unit 08's own
file) adds the runner back: at start, for each row with no hash, it reads `tiffinbox.users.<lower-case name>` — the config tree's
`secrets/tiffinbox/users/asha`, a file that is never committed — and stores `{bcrypt}` of it in the row.

Check it (from `c10-unit08/`, after `./receipts.sh` has built `.harness/x/after`, unit 08's tree):

    bash exercise/check.sh .harness/x/after 21478 .harness/run/ex exercise    # broken: FAIL, Asha 401
    bash exercise/check.sh .harness/x/after 21478 .harness/run/ex solution    # the solution: PASS, Asha 200
    bash exercise/check.sh .harness/x/after 21478 .harness/run/ex refused     # refused by name: a hash written into V8

`check.sh` first reads the migration folder TiffinBox will run: any stored password in it (a `{bcrypt}` or `{noop}` value, a `$2a$` /
`$2b$` / `$2y$` hash) FAILS the check before anything starts (S10.5). Then it compiles your `TiffinBoxSecurity.java` against the jar
(first on the class path: it shadows the jar's class, it is never in the jar), starts TiffinBox on 127.0.0.1:21478 with Asha's and
Ravi's passwords generated into the config tree (600 files, handed to curl on standard input), and asks `GET /revenue` as Asha. It
passes only when the folder holds no hash **and** javac exits 0 **and** Asha gets 200. The refused variant (`refused/`, S10.35's
plausible wrong solution) keeps the broken file and puts a `{bcrypt}` hash for Asha into V8 — it would sign her in, and it commits a
password. No hash can be shipped in this folder, so `refused/hash-into-V8.sh` makes that V8 at check time, under the run's `secrets/`,
from a password generated for the run (600, read by `htpasswd` on standard input, never printed); the check refuses it by name.
