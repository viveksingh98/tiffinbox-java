# c10-unit20 exercise — one code, one request

The walk's token request answers 'Code not valid'. Make the exchange succeed.

`exchange.sh` is the token step as handed out: a request without the `code_verifier` first, then the genuine one on the same code.
Keycloak 26.8.2 refuses the first (`invalid_grant` "PKCE code verifier not specified") and, having refused it, no longer accepts the code
at all — the genuine request answers `invalid_grant` "Code not valid".

- **Solution** (`solution/exchange.sh`): one request, the verifier on it, on a fresh code, inside the realm's code lifespan
  (`accessCodeLifespan` 60 s, read back at start — `.r-kc.out:8`).
- **Wrong solution, refused by name** (`refused/exchange.sh`): *retrying the same code with the right verifier* — the code was spent by
  the first request; every retry answers "Code not valid".
- **The second cause** of the same message (`.r-age.out`): a code exchanged 61 s or more after its callback, with the right verifier on
  its FIRST request, also answers "Code not valid", beside a code exchanged at once (200).

**The check** (`check.sh FILE`, behavioural; `../receipts.sh` runs it with the unit's Keycloak, under bash AND `zsh -f`): it signs Asha in
through the realm's public client `pkce-cli` (curl plays the browser), takes a fresh code off the callback, sources your file, calls
`exchange`, and passes only when the last answer is 200 with an access token of three parts. It prints the code's age at the exchange and
how many token requests your file sent on that code. Outcomes per run (`.r-exercise.out`): broken FAIL "Code not valid" (2 requests) ·
solution PASS (1) · refused FAIL "Code not valid" (3) — the same under both shells.
