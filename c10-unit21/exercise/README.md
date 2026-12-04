# Unit 21 exercise

On the profile, `/oauth2/authorization/keycloak` answers 302 /login, not the provider. Fix the chain.

- `TiffinBoxSecurity.java` — the broken chain: no `oauth2Login()` (plant A). `OAuth2LoginTest` fails: "…/login" where "…:9/auth?" was expected.
- `solution/TiffinBoxSecurity.java` — `oauth2Login()` inside the registrations guard (the unit's own code): both tests green.
- `refused/TiffinBoxSecurity.java` — **refused by name: `oauth2Login()` unconditional** (plant B). The profile signs in, but the default run has no
  `ClientRegistrationRepository` and cannot start: `NoOAuth2ClientByDefaultTest` ERROR, `NoSuchBeanDefinitionException`.
- `check.sh` — behavioural: your file in a copy of `after/`, the two tests run offline; PASS only when both run and pass. Runs under bash and `zsh -f`:
  `EX_TREE=../after EX_M2=<seed clone> EX_WORK=<scratch> bash check.sh solution/TiffinBoxSecurity.java`
