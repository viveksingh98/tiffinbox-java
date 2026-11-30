# Unit 03 · exercise

Your turn: print the chain with CORS switched off and count the filters again.

As shipped it is broken: unit 02's tree declares no `SecurityFilterChain`, so the chain is the default one — `17` filters, `CorsFilter` 5th
(the TRACE run's order and its "Will secure" line). The solution (`solution/ExerciseChain.java`) declares the chain with the default's form
login and Basic and `http.cors(c -> c.disable())` — the line unit 04's probe chain carries: `16` filters, no `CorsFilter`, read from the
chain's own "Will secure any request with filters: …" line.

Check it (from `c10-unit03/`, after `./receipts.sh` has built `.harness/x/u02after`):

    bash exercise/check.sh .harness/x/u02after 21428 .harness/run/ex                                        # broken: FAIL, 17, CorsFilter 5th
    bash exercise/check.sh .harness/x/u02after 21428 .harness/run/ex exercise/solution/ExerciseChain.java   # the solution: PASS, 16
    bash exercise/check.sh .harness/x/u02after 21428 .harness/run/ex exercise/refused/ExerciseChain.java    # refused: 15, CsrfFilter gone

`check.sh` compiles the chain (if given) against the jar, starts TiffinBox on 127.0.0.1:21428 with `DefaultSecurityFilterChain` at DEBUG, reads
the "Will secure" line, asks `GET /customers` anonymously, and stops it by SIGTERM. It passes only when the line holds `16` filters, no
`CorsFilter`, and `CsrfFilter` is still there. The refused variant (`refused/ExerciseChain.java`) is the plausible wrong solution S10.35 asks
for: switch off the wrong filter. `csrf(c -> c.disable())` leaves `15` filters and no `CorsFilter` — but `CsrfFilter` is gone too;
the check refuses it by name ("CorsFilter is gone, but so is CsrfFilter - switch off CORS only").

Measured beside it (not shipped as a variant): the same declared chain with no `cors` line at all also prints `16`, no `CorsFilter` — the
chain you declare carries a `CorsFilter` only when it asks for one; the default chain (Boot's, unit 02's) is the one that has it.
