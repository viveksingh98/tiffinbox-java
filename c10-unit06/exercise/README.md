# Unit 06 · exercise

Your turn: an @Async task loses the principal. Wrap the executor so the task sees Asha, three times out of three.

As shipped it is broken: `ExerciseAsync.java` here declares its own executor (`exerciseExecutor`, a `SimpleAsyncTaskExecutor` on virtual
threads) and an `@Async("exerciseExecutor")` task that asks the `SecurityContextHolder` who it works for. The task runs on a new thread,
and the security context is the request thread's (a `ThreadLocal`): it answers `<none>`. The solution (`solution/ExerciseAsync.java`)
changes one line — the bean returns `new DelegatingSecurityContextAsyncTaskExecutor(e)`, Spring Security's decorator, which hands the
caller's context to each task and clears it afterwards.

Check it (from `c10-unit06/`, after `./receipts.sh` has built `.harness/x/after`, unit 06's tree):

    bash exercise/check.sh .harness/x/after 21458 .harness/run/ex exercise/ExerciseAsync.java              # broken: FAIL, <none> 3 of 3
    bash exercise/check.sh .harness/x/after 21458 .harness/run/ex exercise/solution/ExerciseAsync.java     # the solution: PASS
    bash exercise/check.sh .harness/x/after 21458 .harness/run/ex exercise/refused/ExerciseAsync.java      # refused: the inheritable mode

`check.sh` compiles your `ExerciseAsync.java` against the jar, starts TiffinBox on 127.0.0.1:21458 with it (`--spring.main.sources`;
your class is never in the jar), Asha's and Ravi's passwords generated into the config tree (600 files, handed to curl on standard
input), and asks `GET /exercise/who` as Asha three times. It passes only when javac exits 0 **and** the task answers Asha 3 of 3 **and**
the strategy printed is `ThreadLocalSecurityContextHolderStrategy`, Spring Security's default and the one TiffinBox ships. The refused
variant (`refused/`, S10.35's plausible wrong solution) is the broken file unchanged, started with `refused/jvm.flags` —
`-Dspring.security.strategy=MODE_INHERITABLETHREADLOCAL`: the task answers Asha 3 of 3 too, but the strategy printed is
`InheritableThreadLocalSecurityContextHolderStrategy`, which copies the context into every new thread — a pooled thread keeps the
first caller's (the receipts' `inheritable` capture: Ravi's tasks answer Asha). The check refuses it by name.
