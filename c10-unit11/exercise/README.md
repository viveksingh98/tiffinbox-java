# Unit 11 · exercise

Your provider signs in a disabled user. Refuse her, and keep password sign-in working.

As shipped it is broken: `TiffinBoxCodes.java` here is unit 11's file without the line `status.check(user);` in
`TiffinBoxCodeProvider.authenticate` (the receipts' `tests`, tree P1 — `OneTimeCodeTest.aDisabledUsersCodeIsRefused` red);
`TiffinBoxSecurity.java` here is unit 11's own. The disabled user is Gita (`app_user.enabled` FALSE): with the broken provider her
one-time code signs her in. The solution (`solution/`, unit 11's own two files) checks the account's status after loading the user:
`AccountStatusUserDetailsChecker` — disabled, locked or expired accounts are refused, as password sign-in already refuses them.

Check it (from `c10-unit11/`, after `./receipts.sh` has built `.harness/x/after`, unit 11's tree):

    bash exercise/check.sh .harness/x/after 21508 .harness/run/ex exercise    # broken: FAIL, Gita's code signs her in
    bash exercise/check.sh .harness/x/after 21508 .harness/run/ex solution    # the solution: PASS
    bash exercise/check.sh .harness/x/after 21508 .harness/run/ex refused     # refused by name: the provider as a @Bean

`check.sh` compiles your two files (and the receipts' receipt-only route, never in the jar) against the jar, starts TiffinBox on
127.0.0.1:21508 on an H2 file database with every password and key generated into the config tree (600 files), adds Gita through
H2's own shell with `enabled` FALSE, starts it again, signs Asha in with her password through the form, asks for a code for Gita,
reads it as the OWNER through the receipt-only route into a 600 file and submits it. It passes only when javac exits 0 **and**
Asha's password sign-in lands on `/` **and** Gita's code is refused (`/login?error`). A code is never printed — only its shape.

The refused variant (`refused/`, S10.35's plausible wrong solution) registers the provider as a `@Bean` and hands that bean to the
DSL. Gita is refused (the provider still checks her status), but Spring Security then logs "Global AuthenticationManager configured
with an AuthenticationProvider bean. UserDetailsService beans will not be used …": no password provider is left, Asha's form
sign-in fails, and the anchor's tests go red (the receipts' `tests`, tree P2, says how many on this tree). Wire a provider through
the DSL — `oneTimeTokenLogin(o -> o.authenticationProvider(...))` — never as a bean beside the user store (S10.39).
