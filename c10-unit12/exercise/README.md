# Unit 12 · exercise

The owner's Actuator opens with the password alone. Make it ask for Asha's authenticator code, and send her to the code page.

As shipped it is broken: `TiffinBoxSecurity.java` here is unit 12's file with `/actuator/**` back on `hasAuthority("OWNER")` (the
receipts' `tests`, tree fA — five `MfaTest` tests red): Asha signs in with her password and `/actuator/prometheus` answers 200.
`TiffinBoxTotp` (the code check, the provider, the filter, the page) is in the jar and untouched. The solution (`solution/`, unit 12's
own file) puts the Actuator on `ownerWithTwoFactors()` — OWNER, the password factor AND `FACTOR_TOTP` — and keeps the entry point line,
`exceptionHandling(e -> e.defaultDeniedHandlerForMissingAuthority(new LoginUrlAuthenticationEntryPoint("/login/totp"), "FACTOR_TOTP"))`.

Check it (from `c10-unit12/`, after `./receipts.sh` has built `.harness/x/after`, unit 12's tree):

    bash exercise/check.sh .harness/x/after 21518 .harness/run/ex exercise                 # broken: FAIL, the Actuator answers 200
    bash exercise/check.sh .harness/x/after 21518 .harness/run/ex solution                 # the solution: PASS
    bash exercise/check.sh .harness/x/after 21518 .harness/run/ex refused/no-entry-point   # refused by name: 403, no page
    bash exercise/check.sh .harness/x/after 21518 .harness/run/ex refused/global           # refused by name: the global annotation

`check.sh` compiles your `TiffinBoxSecurity.java` against the jar (first on the class path, it shadows the jar's class; never in the
jar), starts TiffinBox on 127.0.0.1:21518 with every password, key and token generated into the config tree and Asha enrolled by the
anchor's `scripts/TotpCode.java --new` (600 files), signs Asha in with her password through the form, then asks two requests with that
one session. It passes only when javac exits 0 **and** `GET /actuator/prometheus` answers 302 with `factor.type=totp` in its `Location`
(200 and 403 fail) **and** `GET /revenue` answers 200. A password, a code or a cookie is never printed.

The two refused variants (S10.35 / S10.58, the plausible wrong solutions): `refused/no-entry-point/` asks for the factor but drops the
entry point line — Spring Security has no page for a factor it does not ship, so the signed-in owner gets **403** (tree fB);
`refused/global/` leaves the broken rule and adds `@EnableMultiFactorAuthentication(authorities = {PASSWORD, FACTOR_TOTP})` to the class
(tree fGx): the Actuator does send her to the code page — a check that read only that request would pass it — but so does `/revenue`
and every other page: the global annotation asks every signed-in request for both factors (the receipts' `tests`, tree fG, counts the
red tests on this tree). Name the scope per route group, never globally (S10.50).
