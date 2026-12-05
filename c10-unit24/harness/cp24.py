"""c10-unit24/harness/cp24.py — the harness decoder's class path, every version READ off the pinned poms in the seed (never typed):
  Spring Security / Framework / commons-logging / micrometer / Jackson 3 = spring-boot-dependencies-4.1.3's properties;
  Nimbus JOSE+JWT = the version spring-security-oauth2-jose-<security>.pom declares (the seed holds 10.9 AND 10.9.1 — RED #487);
  jackson-annotations = jackson-bom-<jackson>'s jackson.version.annotations.
Prints one jar path per line (stdout); exits 2 when a jar is missing (a missing artifact = STOP, never a download).
Usage: python3 -I -B cp24.py M2 [BOOT_VERSION]"""
import os, re, sys

m2 = sys.argv[1]; boot = sys.argv[2] if len(sys.argv) > 2 else "4.1.3"
def pom(g, a, v): return os.path.join(m2, g.replace(".", "/"), a, v, f"{a}-{v}.pom")
def jar(g, a, v): return os.path.join(m2, g.replace(".", "/"), a, v, f"{a}-{v}.jar")
bom = open(pom("org.springframework.boot", "spring-boot-dependencies", boot)).read()
prop = dict(re.findall(r"<([A-Za-z0-9.\-]+)>([^<]+)</\1>", bom))
sec, fw = prop["spring-security.version"], prop["spring-framework.version"]
jose = open(pom("org.springframework.security", "spring-security-oauth2-jose", sec)).read()
nim = re.search(r"<artifactId>nimbus-jose-jwt</artifactId>\s*<version>([^<]+)</version>", jose).group(1)
jk = prop["jackson-bom.version"]
jann = re.search(r"<jackson.version.annotations>([^<]+)<", open(pom("tools.jackson", "jackson-bom", jk)).read()).group(1)
want = [("org.springframework.security", a, sec) for a in ("spring-security-oauth2-jose", "spring-security-oauth2-core", "spring-security-core", "spring-security-crypto")]
want += [("org.springframework", a, fw) for a in ("spring-core", "spring-beans", "spring-context", "spring-aop", "spring-expression", "spring-web")]
want += [("com.nimbusds", "nimbus-jose-jwt", nim), ("commons-logging", "commons-logging", prop["commons-logging.version"]),
         ("io.micrometer", "micrometer-observation", prop["micrometer.version"]), ("io.micrometer", "micrometer-commons", prop["micrometer.version"]),
         ("tools.jackson.core", "jackson-core", jk), ("tools.jackson.core", "jackson-databind", jk), ("com.fasterxml.jackson.core", "jackson-annotations", jann)]
bad = 0
for g, a, v in want:
    p = jar(g, a, v)
    if os.path.isfile(p): print(p)
    else: print(f"MISSING {g}:{a}:{v}", file=sys.stderr); bad = 1
sys.exit(2 if bad else 0)
