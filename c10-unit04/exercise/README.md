# Unit 04 · exercise

Your turn: this chain uses authorizeRequests and will not compile on the pin. Rewrite it with authorizeHttpRequests.

As shipped it is broken: `ExerciseChain.java` declares the chain in the old style, `http.authorizeRequests(a -> a.anyRequest().authenticated())`
— the method is gone from Spring Security 7, and javac stops (exit 1, "cannot find symbol … method authorizeRequests"). The solution
(`solution/ExerciseChain.java`) keeps the rule and changes the method: `authorizeHttpRequests(a -> a.anyRequest().authenticated())`.

Check it (from `c10-unit04/`, after `./receipts.sh` has built `.harness/x/before`, unit 02's tree — it declares no chain of its own):

    bash exercise/check.sh .harness/x/before 21438 .harness/run/ex exercise/ExerciseChain.java            # broken: FAIL, javac exit 1
    bash exercise/check.sh .harness/x/before 21438 .harness/run/ex exercise/solution/ExerciseChain.java   # the solution: PASS
    bash exercise/check.sh .harness/x/before 21438 .harness/run/ex exercise/refused/ExerciseChain.java    # refused: anonymous 200

`check.sh` compiles the chain against the jar, starts TiffinBox on 127.0.0.1:21438 with the chain beside it, and asks `GET /customers`
twice — anonymously and signed in as Boot's user (its generated password read off Boot's own log line into a 600 file, handed to curl on
standard input). It passes only when javac exits 0 **and** the rule decides: anonymous 401, signed in 200. Compiling is not enough: the
refused variant (`refused/ExerciseChain.java`, S10.35's plausible wrong solution) is `anyRequest().permitAll()` — it compiles (exit 0) and
answers the anonymous request 200, and the check refuses it by name ("the chain lets everyone in (permitAll)").
