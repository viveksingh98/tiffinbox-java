# Unit 13 · exercise

Registration fails with 'invalid domain'. Fix the relying party so Asha can register.

As shipped it is broken: `TiffinBoxSecurity.java` here is unit 13's file with the relying party set to an address,
`.rpId("127.0.0.1")` (BLUE's plant; the receipts' `tests`, tree pIP — `PasskeyOptionsTest` reads the rp id off the registration options and
goes red). In a browser, Spring Security's default page `/webauthn/register` answers "Registration failed. Call to
navigator.credentials.create failed: This is an invalid domain." — the server's options arrive, then the browser itself refuses to
make a credential for an IP-address relying party; nothing is sent back to register. The solution (`solution/`, unit 13's own file) names the relying party: `.rpId("localhost")`, and the
passkey is registered from `http://localhost:<port>` with the origin `tiffinbox.webauthn.origin=http://localhost:<port>`. A relying
party is a NAME (a registrable domain the page's host belongs to), never an address.

Check it (from `c10-unit13/`, after `./receipts.sh` has built `.harness/x/after`, unit 13's tree; Chrome and node needed):

    bash exercise/check.sh .harness/x/after 21528 .harness/run/ex exercise                      # broken: FAIL, 'invalid domain'
    bash exercise/check.sh .harness/x/after 21528 .harness/run/ex solution                      # the solution: PASS
    bash exercise/check.sh .harness/x/after 21528 .harness/run/ex refused/ip-allowed-origin     # refused by name

`check.sh` compiles your `TiffinBoxSecurity.java` against the jar (first on the class path, it shadows the jar's class; never in the
jar), starts TiffinBox on port 21528 with every password, key and token generated into the config tree (600 files) and the origin
`http://localhost:21528`, then a sealed headless Chrome — a profile of its own, a dead proxy, a resolver map that resolves nothing but
`127.0.0.1` and `localhost` — with DevTools' **virtual authenticator** (a TEST DEVICE: no phone, no security key) signs Asha in with her
password and tries to register a passkey, first at `http://127.0.0.1:21528`, then at `http://localhost:21528`. It passes only when javac
exits 0 **and** the authenticator ends up holding a credential whose relying party is `localhost`. A password, a credential id, a
challenge or a cookie is never printed.

The refused variant (S10.35, the plausible wrong solution): `refused/ip-allowed-origin/` keeps `.rpId("127.0.0.1")` and adds the IP
origin to `allowedOrigins(...)` — the server would now accept a response from `http://127.0.0.1:<port>`, but there is none: the browser
refuses the IP relying party with the same "invalid domain", and no credential is made. The server's allow-list cannot make an address a
relying party.
