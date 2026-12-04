# Unit 22 exercise

The provider's Asha signs in but gets 403 on the dashboard. Give her TiffinBox's own authority.

- `TiffinBoxOAuth2Users.java` — the broken service: it returns the provider's user as it arrives (OIDC_USER and three SCOPE_ authorities, no
  OWNER). `OAuth2AccountLinkTest` fails on Asha: OWNER missing from her authorities.
- `solution/TiffinBoxOAuth2Users.java` — the unit's own code: the `app_user` row named by `preferred_username` (case ignored), its authority added.
- `refused/TiffinBoxSecurity.java` — **refused by name: `hasAnyAuthority("OWNER","OIDC_USER")` on `/dashboard`** — every account the provider signs
  in becomes an owner: the provider user with no row (kiran) gets 200 where 403 is expected.
- `check.sh` — behavioural: your file(s) in a copy of `after/`, `OAuth2AccountLinkTest` run offline; PASS only when its three methods pass.
  Runs under bash and `zsh -f`: `EX_TREE=../after EX_M2=<seed clone> EX_WORK=<scratch> bash check.sh solution/TiffinBoxOAuth2Users.java`
  (the wrong solution: `... bash check.sh TiffinBoxOAuth2Users.java refused/TiffinBoxSecurity.java`).
