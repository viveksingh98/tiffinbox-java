# Unit 18 · exercise

A copy set STATELESS and the browser cannot stay signed in. Give it back its session.

As shipped it is broken: `Exercise18.java` gives the labelled copy (`../copy/`, never TiffinBox's anchor) the setting
`sessionCreationPolicy(SessionCreationPolicy.STATELESS)` — Spring Security keeps no signed-in user between requests, so the sign-in answers
302 to `/` and every next request is sent back to `/login` (the receipts' `exercise` and `stateless` captures).

The solution (`solution/Exercise18.java`) gives the policy back: `SessionCreationPolicy.IF_REQUIRED`, Spring Security's default — a session
when one is needed (the sign-in). Asha's form session then holds, and CSRF stays exactly as the anchor has it.

Refused by name (`refused/Exercise18.java`): **`csrf(c -> c.disable())`** beside the policy given back. The session comes back, but the
dashboard's "Add a customer" form (`POST /customers`, a real write route) then takes a request that carries no CSRF token — the check's
CSRF half FAILS. The check's own plants (`plants/`) fail the same way: the other spelling, `csrf(AbstractHttpConfigurer::disable)`, and
`csrf(c -> c.ignoringRequestMatchers("/**"))`.

Check it (from `c10-unit18/`, after `./receipts.sh` has built `.harness/x/copy`):

    bash exercise/check.sh .harness/x/copy 21578 .harness/ex exercise             # FAIL (the session half)
    bash exercise/check.sh .harness/x/copy 21578 .harness/ex solution             # PASS
    bash exercise/check.sh .harness/x/copy 21578 .harness/ex refused              # FAIL (the CSRF half)
    bash exercise/check.sh .harness/x/copy 21578 .harness/ex plant-method-ref     # FAIL (the CSRF half)
    bash exercise/check.sh .harness/x/copy 21578 .harness/ex plant-ignoring-all   # FAIL (the CSRF half)

`./receipts.sh exercise` runs all five under bash and under `zsh -f`. The check is behavioural (RED #265): it compiles the folder's
`Exercise18.java` beside the copy, starts it on 127.0.0.1:21578, signs Asha in with the sign-in form, asks `/copy18/whoami` three times, then
sends `POST /customers` once without the form's `_csrf` field and once with it. It PASSES only when the three answers are
`200 principal=Asha` AND the write without the token answers 403 AND the write with it answers 302 to `/dashboard`.
