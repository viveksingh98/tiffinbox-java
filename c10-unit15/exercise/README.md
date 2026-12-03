# Unit 15 exercise — make the build stop when OpenSAML's bytes differ

> The build takes OpenSAML from whichever repository answers. Make it stop when OpenSAML's bytes differ from the pinned checksum.

`project/` asks for one OpenSAML-named artifact from the publisher's repository. Here both repositories are **loopback stand-ins**
(`check.sh` starts them on 127.0.0.1:21548): `/shib/` plays the publisher's repository, `/central/` plays Central. The artifact,
`org.opensaml:opensaml-standin:1.0`, is made up and exists on no real host. The pins are in `project/.mvn/checksums/checksums.sha256`.

As shipped, `project/.mvn/maven.config` has the groupId filter only — so when "Central" serves the same coordinate with different bytes,
the build takes them and succeeds. Edit `project/.mvn/maven.config`, then:

```
M2_SEED=<the course's seed repository> ./check.sh            # your project/.mvn/maven.config
M2_SEED=... ./check.sh solution                               # the solution
M2_SEED=... ./check.sh refused/origin-aware                   # the three wrong answers, refused by name
```

**The check:** the RIGHT bytes must succeed with "Loaded 2 trusted checksums" (the two pin lines of this project) AND different bytes
must fail with "trusted checksum mismatch".

**Solution** (`solution/maven.config`): the filter + trusted checksums, `originAware=false`, the basedir written
`${session.rootDirectory}/.mvn/checksums`.

**Refused, by name** (each measured by `../receipts.sh`, capture `exercise`):
- `refused/origin-aware` — the pins filed per repository (`originAware=true`, `checksums-shibboleth-releases.sha256`): Central's
  different bytes are checked against Central's pin file, which does not exist — BUILD SUCCESS.
- `refused/fail-if-missing` — `failIfMissing=true` with only OpenSAML's pins: even the RIGHT bytes fail, on Maven's own tool POMs
  ("Missing from summaryFile").
- `refused/relative-basedir` — the basedirs written `.mvn/rrf` / `.mvn/checksums`: no "Loaded …" line at all, the different bytes
  succeed — the pins are silently not loaded.
