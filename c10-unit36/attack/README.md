CSRF OFF — an attack copy, never run as TiffinBox

# c10-unit36/attack/ — the labelled attack copy (Course 10 unit 36)

This folder is NOT TiffinBox and NOT `after/`. It is the course's only CSRF-off tree, kept for one purpose: to show the forged form post
writing a customer when the token check is off.

What the copy is, exactly (built by `harness/mktp36.py`, measured by `receipts.sh`):
- `before/` (unit 35's after, tree `12ac714d`) + `ProbeS6.java` from this folder + ONE line in `TiffinBoxSecurity` after the `webAuthn(...)`
  call: `ProbeS6.apply(http, env);`.
- ONE switch: the start property `--probe.s6.csrf=off` (`http.csrf(c -> c.disable())`). Nothing else differs.
- The identity control: the same copy started WITHOUT the switch answers as unit 35's after does — 29 filters, the forged post 403, no
  Mallory (`.r-core.out`, the u36c rows). With the switch: 28 filters, the forged post 302, Mallory 200 (the u36 B rows).

The sign-in on this copy: with the switch on, Spring Security's own `/login` page answers 500 on this pin (the filed WebAuthn NPE frame,
`spring-security-complete/_research/s6-probe-2026-12-08/captures/u36d-r1.txt:10`). So the copy signs Asha in WITHOUT that page: in Chrome, `harness/cdp36.mjs` writes a form into the
TiffinBox page (same origin: username, password, no `_csrf`) and submits it; by curl, `harness/u36.sh` posts the same form fields.

The attacker pages: `harness/u36b.sh` writes three static pages (`page()`), each one form posting the four fields to `/customers` with NO
`_csrf`, `onload` submit, served as `text/html` by the JDK's `jwebserver` on another loopback port. Chrome runs sealed (proxy to a dead port,
host resolver to NOTFOUND except loopback, a profile of its own, deleted at the end).

Never start this copy as TiffinBox, never on a shared port, never with real data.
