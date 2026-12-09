HARNESS — a page TiffinBox never serves

# c10-unit39/harness/ — the labelled harness of Course 10 unit 39 (Security Headers)

Nothing in this folder is TiffinBox. It holds what the unit's runs need to SHOW each header's attack first:

- `ProbeS6B.java` — the S6B probe's harness class (2026-12-09) cut to unit 39's switches, plus one value (`probe.s6.frame=sameorigin`, the
  exercise's wrong answer). Every switch is a start property; with none set the chain is the tree's own. It also serves the LABELLED page
  `/probe39/page` (one inline script, one `<script src>` whose answer is `text/plain`) when started with `--probe.s6.page=on`.
- `mktp39.py` — makes a LABELLED HARNESS COPY from a tree: `ProbeS6B.java` copied in, ONE hook line after the `webAuthn(...)` call. Two copies:
  `tp` (from `../before/`, the pin's defaults) and `tpx` (from `../after/`, the new anchor). A copy started with a switch is never called TiffinBox.
- `u39.sh` + `cdp39.mjs` + `netlog6.py` — sealed headless Chrome (fresh profile per run, every host but loopback unreachable, NetLog read for
  TCP connects off loopback). The attacker's page `frame.html` (one `<iframe>` of TiffinBox's `/dashboard`) is the harness's, written per run
  and served by the JDK's `jwebserver` on the band's second port, opened as `http://localhost:<attacker>` (the same site, another origin) and as
  `http://127.0.0.1:<attacker>` (another site). Chrome's verdicts are Chrome's own words (`Log.entryAdded`, `Audits.issueAdded`).
- `u39h.sh` — by curl: the header lines and body bytes of six answers on `tp` vs `tpx` (no switch), and C10-17's two round trips.
- `lib39.sh`, `build.sh`, `verify39.sh`, `plants39.sh`, `gate.sh`, `guard.sh` — the start, the offline build, `mvn verify` with the ITs, the
  plants on the edit set, the load gate, the port guard (band 21780-21789).
- `scan.sh` — the S6B probe's FIXED generated-value scan (one `echo` after each value, so a value stored without a final newline is seen).
- `chk39.py` — the unit's checker: every check reads a shipped capture; each is red on its own plant.
