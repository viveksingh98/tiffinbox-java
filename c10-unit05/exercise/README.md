# Unit 05 · exercise

Your turn: Ravi reads revenue too. Give the route to the owner only: Ravi gets four oh three, Asha two hundred.

As shipped it is broken: `TiffinBoxSecurity.java` here is unit 04's chain with `/revenue` moved out of the owner's rule into a rule of
its own, `.requestMatchers("/revenue").authenticated()` — anyone signed in reads it, so Ravi (CUSTOMER) gets 200. The solution
(`solution/TiffinBoxSecurity.java`) is unit 04's file as `c10-tiffinbox` ships it (one comment line added): `/revenue` back with the
owner's pages, `hasAuthority("OWNER")`.

Check it (from `c10-unit05/`, after `./receipts.sh` has built `.harness/x/u04after`, unit 04's tree):

    bash exercise/check.sh .harness/x/u04after 21448 .harness/run/ex exercise/TiffinBoxSecurity.java                # broken: FAIL, Ravi 200
    bash exercise/check.sh .harness/x/u04after 21448 .harness/run/ex exercise/solution/TiffinBoxSecurity.java       # the solution: PASS
    bash exercise/check.sh .harness/x/u04after 21448 .harness/run/ex exercise/refused/TiffinBoxSecurity.java        # refused: permitAll

`check.sh` compiles your `TiffinBoxSecurity.java` against the jar and puts the class FIRST on the class path, so it replaces the jar's
own; it starts TiffinBox on 127.0.0.1:21448 with Asha's and Ravi's passwords generated into the config tree (600 files, handed to curl on
standard input) and asks `GET /revenue` as Ravi and as Asha (and anonymously, for the refusal's name). It passes only when javac exits 0
**and** Ravi gets 403 **and** Asha gets 200 — refusing Ravi alone is not enough (a chain that refuses everyone would do that), letting
Asha in alone is not enough (the broken chain does that). The refused variant (`refused/TiffinBoxSecurity.java`, S10.35's plausible
wrong solution) is `.requestMatchers("/revenue").permitAll()`: Asha gets 200 — and so do Ravi and an anonymous caller; the check refuses
it by name ("the route is open to everyone (permitAll)").
