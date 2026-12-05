# Unit 24 exercise

A decoder built with `withJwkSetUri` accepts a token whose `iss` is another address. Make it refuse.

- `IssuerDecoder.java` — the broken file: `NimbusJwtDecoder.withJwkSetUri(jwkSetUri).build()`. The other-address token (the same client asked by
  `localhost`, signed by the same key) is ACCEPTED.
- `solution/IssuerDecoder.java` — `JwtDecoders.fromIssuerLocation(issuer)`: the other-address token is REFUSED, Spring Security's words
  "The iss claim is not valid".
- `refused/IssuerDecoder.java` — **refused by name: `setJwtValidator(JwtValidators.createDefault())`** — its validators are
  `JwtTypeValidator`, `JwtTimestampValidator`, `X509CertificateThumbprintValidator` (no issuer validator), and the other-address token is still
  ACCEPTED (`.r-wrong.out`). The check fails on behaviour AND names it.
- `check.sh` — behavioural: your `IssuerDecoder.java` beside `ExCheck.java`, run against two fresh tokens from the run's Keycloak; PASS only when
  the genuine token is accepted and the other-address token refused on `iss`. Runs under bash and `zsh -f` inside `../receipts.sh` (it needs
  that run's Keycloak).
