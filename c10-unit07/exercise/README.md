# Unit 07's exercise

The harness's user is stored as {noop}. Make one sign-in store it as bcrypt, cost ten.

Edit `Ex07Users.java` (this folder) — the method that builds the harness's `DaoAuthenticationProvider` for an
`InMemoryUserDetailsManager` whose one user, `asha`, is stored as `{noop}<the password itself>`. `ExCheck07.java` (do not edit it) signs
`asha` in ONCE through your provider and prints the stored form's shape afterwards.

Check it (from `c10-unit07/`, after one `./receipts.sh` has built `.harness/x/u06after`):

    ./receipts.sh exercise                                    # broken, solution and the refused variant, under bash and zsh -f
    bash exercise/check.sh .harness/x/u06after/lib .harness/run/ex exercise/Ex07Users.java   # yours alone

`check.sh` passes only when BOTH hold: the sign-in succeeds AND the stored form afterwards is `{bcrypt}$2a$10$<53>` (the hash itself is
never printed). As shipped: the sign-in succeeds and `{noop}` stays — FAIL. One answer is in `solution/`.

Refused by name: a `NoOpPasswordEncoder` (`refused/`). It is not a way to "store" anything: it compares the typed password with the stored
string `{noop}…` itself, so the sign-in is REFUSED (`BadCredentialsException`) and `{noop}` stays — measured in `.r-exercise.out`.
