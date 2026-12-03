# Unit 16 · exercise

On the copy, the attacker's id still signs in. Make the sign-in leave his id behind.

As shipped it is broken: `Exercise16.java` gives the labelled copy (`../copy/`, never TiffinBox's anchor) the session setting
`sessionFixation(f -> f.none())` — the sign-in keeps whatever session it finds. The copy runs with the attack's other three relaxings (the id
in the address only, URL rewriting on, the firewall's `;` rule relaxed), so the attacker's id — handed to him by a redirect — is signed in as
Asha (the receipts' `exercise` capture: `the attacker's whoami on his id: 200 principal=Asha`).

The solution (`solution/Exercise16.java`) removes `.none()`: Spring Security's default, `changeSessionId`, gives the sign-in a new id, and the
attacker's id answers 302 with no principal while Asha stays signed in.

Refused by name (`refused/Exercise16.java`): **`maximumSessions(1)` with `.none()` kept.** It limits how many sessions Asha may hold; it does not
move her sign-in off the attacker's id — the check's five requests still end in `principal=Asha` at his address, and it FAILS.

Check it (from `c10-unit16/`, after `./receipts.sh` has built `.harness/x/copy`):

    bash exercise/check.sh .harness/x/copy 21558 .harness/ex exercise    # FAIL (principal=Asha)
    bash exercise/check.sh .harness/x/copy 21558 .harness/ex solution    # PASS
    bash exercise/check.sh .harness/x/copy 21558 .harness/ex refused     # FAIL (principal=Asha)

`./receipts.sh exercise` runs all three under bash and under `zsh -f`. The check compiles the folder's `Exercise16.java` beside the copy,
starts it on 127.0.0.1:21558, and PASSES only when Asha's own whoami is `principal=Asha` AND the attacker's id answers anything else.
