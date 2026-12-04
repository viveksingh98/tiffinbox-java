# Unit 19 · exercise

Ravi's end-all answers 409 on the Redis profile. Make it find his sessions.

As shipped it is broken: `exercise19.yaml`, read on top of the profile `redis-session`, sets `spring.session.data.redis.repository-type:
default` — the repository Spring Session builds then cannot look sessions up by principal name, so TiffinBox's `POST /account/sessions/end-all`
answers 409 with its own problem type (`tag:tiffinbox.example,2026:session-store-not-indexed`), and both of Ravi's sessions stay signed in.

The solution (`solution/exercise19.yaml`) sets `repository-type: indexed` — the line `c10-tiffinbox`'s `application-redis-session.yaml` carries:
the end-all answers 200 `ended 2`, and both of Ravi's old cookies are refused (401).

Refused by name (`refused/`): **`POST /logout` alone** (`refused/act`), the 409 side-stepped with the logout every page has. It ends the session it
is sent with — ravi1 — and no other: the check asks ravi2's old cookie and FAILS on its 200.

Check it (from `c10-unit19/`, after `./receipts.sh` has built `.harness/x/after`; a Redis on 127.0.0.1:21582, empty):

    bash exercise/check.sh .harness/x/after 21588 .harness/ex exercise 21582    # FAIL (409)
    bash exercise/check.sh .harness/x/after 21588 .harness/ex solution 21582    # PASS
    bash exercise/check.sh .harness/x/after 21588 .harness/ex refused 21582     # FAIL (ravi2 still 200)

`./receipts.sh exercise` starts `c10u19-redis`, runs all three under bash and under `zsh -f` (Redis emptied before each), and removes it. The
check starts TiffinBox on 127.0.0.1:21588 with the profile `redis-session` and the folder's `exercise19.yaml` as an additional config location,
signs Ravi in twice (two cookie jars), sends the folder's `act` from the first with its CSRF token, and PASSES only when the act answers 200 and
both old cookies are refused (401).
