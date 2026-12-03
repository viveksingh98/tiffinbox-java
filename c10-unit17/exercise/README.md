# Unit 17 · exercise

Spring Session's starter is on the class path and nobody can sign in. Fix the default run without starting Redis.

As shipped it is broken: `exercise17.yaml` gives the default run (no profile) the exclusion list unit 14 left — ten names, Spring Session's
Redis auto-configuration not among them. TiffinBox's jar carries Spring Session's Redis starter (unit 17's `after/`), so its sessions go to
Redis, and there is no Redis: the start does not stop, health answers 200, and the sign-in answers 500 (the receipts' `exercise` capture).

The solution (`solution/exercise17.yaml`) adds the eleventh name, `SessionDataRedisAutoConfiguration` — the same line `c10-tiffinbox`'s
`application.yaml` carries: the sign-in answers 302 to `/`, the cookie is Tomcat's `JSESSIONID`, and the log names no Redis failure.

Refused by name (`refused/exercise17.yaml`): **`spring.session.store-type: none`**, the older Boot key. The pin (Boot 4.1.3) has no such key, so
it is ignored without a word: the sign-in still answers 500, and the check FAILS.

Check it (from `c10-unit17/`, after `./receipts.sh` has built `.harness/x/after`):

    bash exercise/check.sh .harness/x/after 21568 .harness/ex exercise    # FAIL (500)
    bash exercise/check.sh .harness/x/after 21568 .harness/ex solution    # PASS
    bash exercise/check.sh .harness/x/after 21568 .harness/ex refused     # FAIL (500)

`./receipts.sh exercise` runs all three under bash and under `zsh -f`. The check starts TiffinBox on 127.0.0.1:21568 with the folder's
`exercise17.yaml` as an additional config location (its list replaces TiffinBox's whole), no Redis anywhere, and PASSES only when the sign-in
answers 302 to `/` with a `JSESSIONID` cookie and the log names no `RedisConnectionFailureException`.
