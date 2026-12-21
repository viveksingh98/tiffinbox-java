# c11-unit19 — Course 11, unit 19 (first commit: the move to Spring Boot 4.1.4)

This folder is not a finished unit yet. Its first commit holds only the move the lesson starts from; the lesson's evidence follows in later commits.

- `before/` — the tree the lesson starts from: `c11-unit24/after` with two changes in the root `pom.xml`, the same two that move `c11-tiffinbox` in this commit:
  - the parent `spring-boot-starter-parent` goes from 4.1.3 to **4.1.4** (Spring Framework 7.0.12, Spring Security 7.1.4, Spring LDAP 4.1.4, Spring Data 2026.0.4);
  - the `<tomcat.version>11.0.29</tomcat.version>` override and its comment are removed: Boot 4.1.4 manages Tomcat **11.0.30** itself, above the override.
  - One dated comment line above the Course 9 comments says why; those comments stay as history.
- `tree.pin` — the content hash of `before/` (the definition of `c11-unit24/harness/pin.sh`: md5 of the sorted `<md5> <path>` lines, `target/` excluded).
- `step0/` — step 0, "the move", run offline on `before/` against the seed `m2-seed-c11-repin-414`: `mvn clean package` three times (205 tests: client 6, issuer 2, web 197; 16 application contexts), `mvn clean verify` once (220 tests: + 15 in the container-tests execution; 16 + 6 contexts), the web jar's md5 `aa0ca1779db614b013566bb8b779bf61` on all four builds, 192 jars in `BOOT-INF/lib`, the resolved versions, and the advisory reads. `step0/step0.md5` holds each file's md5.

Why the move (S10.23): the Spring security advisories published on 2026-12-17 affect the 4.1.3 pin. The advisory reader, on the page data of 2026-12-18, counts **22** affecting 4.1.3 and **0** affecting 4.1.4:

- Spring Boot (4): cve-2026-59463, cve-2026-59464, cve-2026-59465, cve-2026-59466
- Spring Framework (5): cve-2026-123889, cve-2026-123896, cve-2026-59451, cve-2026-59495, cve-2026-59496
- Spring LDAP (5): cve-2026-59455, cve-2026-59456, cve-2026-59469, cve-2026-59484, cve-2026-59485
- Spring Security (8): cve-2026-59402, cve-2026-59421, cve-2026-59423, cve-2026-59448, cve-2026-59458, cve-2026-59459, cve-2026-59467, cve-2026-59480

Tomcat's own security page lists **18** ranges covering 11.0.29 and **0** covering 11.0.30: CVE-2026-140028, CVE-2026-138046, CVE-2026-137918, CVE-2026-137599, CVE-2026-137115, CVE-2026-136989, CVE-2026-136824, CVE-2026-136767, CVE-2026-136450, CVE-2026-135902, CVE-2026-135329, CVE-2026-135281, CVE-2026-135103, CVE-2026-133868, CVE-2026-133325, CVE-2026-132614, CVE-2026-118580, CVE-2026-65637.

The lesson's evidence follows in later commits.
