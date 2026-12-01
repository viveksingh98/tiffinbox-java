# Unit 09 · exercise

Tick remember-me and nothing is remembered. Make the cookie alone sign Asha in.

As shipped it is broken: `TiffinBoxSecurity.java` here is unit 09's file without the `.rememberMe(...)` line (the receipts' `tests`,
tree P1). Spring Security's default sign-in page draws the remember-me checkbox only when remember-me is configured, so it has none,
and a form POST with `remember-me=on` sets no remember-me cookie (unit 08's tree, the receipts' `flow`: `[before]`). The solution (`solution/TiffinBoxSecurity.java`,
unit 09's own file) adds the line back: `.rememberMe(r -> r.key(rememberMeKey.strip()).userDetailsService(users))`, the key read from
`${tiffinbox.remember-me-key}` — the config tree's `secrets/tiffinbox/remember-me-key`, a file generated for the run, never committed.

Check it (from `c10-unit09/`, after `./receipts.sh` has built `.harness/x/after`, unit 09's tree):

    bash exercise/check.sh .harness/x/after 21488 .harness/run/ex exercise    # broken: FAIL, no remember-me cookie
    bash exercise/check.sh .harness/x/after 21488 .harness/run/ex solution    # the solution: PASS, the cookie alone -> 200
    bash exercise/check.sh .harness/x/after 21488 .harness/run/ex refused     # refused by name: a literal key in the source

`check.sh` first reads your file: a literal key (`.key("...")`) FAILS the check by name before anything starts (S10.5) — a key in the
source is a key in git, and anyone holding it can sign a cookie for any name. Then it compiles your `TiffinBoxSecurity.java` against
the jar (first on the class path: it shadows the jar's class, it is never in the jar), starts TiffinBox on 127.0.0.1:21488 with the
shutdown token, Asha's and Ravi's passwords and the remember-me key generated into the config tree (600 files), signs Asha in through
the form with remember-me ticked, and asks `GET /revenue` with ONLY the remember-me cookie. It passes only when there is no literal key
**and** javac exits 0 **and** the sign-in set a remember-me cookie **and** that cookie alone gets 200. The refused variant
(`refused/`, S10.35's plausible wrong solution) is the solution with `key("tiffinbox")`: it would work, and it commits the key.
