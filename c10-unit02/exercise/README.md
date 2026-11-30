# Unit 02 · exercise

Your turn: stop the starter tree with the shutdown token alone; it keeps running. Stop it so Boot logs its graceful shutdown.

`stop.sh` is yours to change. As shipped it does what Course 9's receipts did: `POST /shutdown` with the `X-Shutdown-Token` header and
nothing else. On this tree that request is refused (`401`: the CSRF filter refuses the write on the REQUEST dispatch, the ERROR dispatch is
anonymous and Basic's entry point answers), and the JVM keeps running.

Check it (from `c10-unit02/`, after `./receipts.sh` has built `.harness/x/after`):

    bash exercise/check.sh .harness/x/after 21418 exercise/stop.sh .harness/run/ex

`check.sh` starts TiffinBox itself on 127.0.0.1:21418 (a generated token, Boot's generated password read into a 600 file), runs your
`stop.sh PORT PID TOKENFILE RUNDIR`, and passes only when the JVM is gone with exit status 143 AND its log holds both of Boot's lines
`Commencing graceful shutdown` and `Graceful shutdown complete`. A stop that kills the JVM without those lines is refused by name.
