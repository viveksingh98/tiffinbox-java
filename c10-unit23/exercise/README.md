# Unit 23 exercise

After logout, "Sign in with" signs Asha straight back in. Make logout reach the provider.

- `TiffinBoxSecurity.java` — the broken file: the default logout (U22's). TiffinBox's session ends, Keycloak's does not; `OidcLogoutTest`
  fails on the Location (`/login?logout`, not the provider's logout endpoint).
- `solution/TiffinBoxSecurity.java` — the unit's own code: `OidcClientInitiatedLogoutSuccessHandler` with `postLogoutRedirectUri`
  `{baseUrl}/login?logout`, set only where registrations exist.
- `refused/TiffinBoxSecurity.java` — **refused by name: `deleteCookies("JSESSIONID")` / `invalidateHttpSession(true)`** — TiffinBox's own
  session already ends on the default logout; the provider's does not, so "Sign in with" still comes back with a code and no password
  (measured on the jar: `.r-wrong.out`). The check fails on the Location and names the wrong solution.
- `check.sh` — behavioural: your file in a copy of `after/`, `OidcLogoutTest` run offline; PASS only when it runs and passes.
  Runs under bash and `zsh -f`: `EX_TREE=../after EX_M2=<seed clone> EX_WORK=<scratch> bash check.sh solution/TiffinBoxSecurity.java`.
