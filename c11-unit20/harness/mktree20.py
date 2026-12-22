"""mktree20.py TREE [VARIANT...] - Course 11 unit 20 (EV20b+c 2026-12-22, RULING 93): turns a COPY of before/ (never before/ itself) into the
lesson's labelled harness tree: the edits of the three POMs below + harness/src/client and harness/src/web copied into package harness20
(outside com.tiffinbox). Then each VARIANT, one line printed per variant. Every edit asserts its anchor text occurs exactly once.
  guava      WITHOUT the guava exclusion (Pact's own closure as declared: the course's offline seed does not hold that jar)
  noexcl     WITHOUT the commons-lang3 and reactor-core exclusions (read with dependency:tree only)
  declared   the module order of before/ (the web module first)
  track      WITHOUT the do-not-track switch (run only inside harness/loopback-only.sb)
  snake      the web POM's argLine + the property SNAKE_CASE (the caller repeats it in -DargLine, S11.20)
  rename     PLANT: the API writes mealType as mealKind (a Boot mix-in, main code of the COPY only)
  unseeded   PLANT: the client asks for a customer the seed does not hold (Anu); the state method for her seeds nothing; the owner signs in
  noop       PLANT: the state method for Ravi with an empty body            nostate  PLANT: no state method at all
  noauth     PLANT: the replayed request without the sign-in line
  scanplant  PLANT for S11.39: a @TestConfiguration class left in com.tiffinbox.web's test tree"""
import sys, os, shutil
T = sys.argv[1]; H = os.path.dirname(os.path.abspath(__file__))
def sub1(rel, old, new):
    p = os.path.join(T, rel); t = open(p, encoding="utf-8").read(); n = t.count(old)
    if n != 1: sys.exit(f"mktree20: anchor count {n} in {rel}: {old[:60]!r}")
    open(p, "w", encoding="utf-8").write(t.replace(old, new))
def put(rel, text):
    p = os.path.join(T, rel); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, "w", encoding="utf-8").write(text)
CT = "tiffinbox-client/src/test/java/harness20/CustomerPactTest.java"
PT = "tiffinbox-web/src/test/java/harness20/CustomerPactVerificationTest.java"
PROP = "    <project.build.outputTimestamp>2026-09-15T00:00:00Z</project.build.outputTimestamp>\n"
MODS = "    <module>tiffinbox-web</module>\n    <module>tiffinbox-client</module>\n"
SWAP = "    <!-- Course 11, unit 20: the client first - its test writes the pact file the web module's test replays. -->\n    <module>tiffinbox-client</module>\n    <module>tiffinbox-web</module>\n"
EXEC = """          <artifactId>exec-maven-plugin</artifactId>
          <version>3.6.4</version>
        </plugin>
"""
TRACK = """        <!-- Course 11, unit 20: Pact JVM reports its use to Google Analytics unless this property is true. -->
        <plugin>
          <groupId>org.apache.maven.plugins</groupId>
          <artifactId>maven-surefire-plugin</artifactId>
          <configuration>
            <systemPropertyVariables>
              <pact_do_not_track>true</pact_do_not_track>
            </systemPropertyVariables>
          </configuration>
        </plugin>
"""
CDEP = """      <artifactId>spring-boot-restclient-test</artifactId>
      <scope>test</scope>
    </dependency>
"""
WDEP = """      <artifactId>testcontainers-junit-jupiter</artifactId>
      <scope>test</scope>
    </dependency>
"""
def ex(g, a): return f"        <exclusion>\n          <groupId>{g}</groupId>\n          <artifactId>{a}</artifactId>\n        </exclusion>\n"
LANG, REACT, GUAVA = ex("org.apache.commons", "commons-lang3"), ex("io.projectreactor", "reactor-core"), ex("com.google.guava", "guava")
sub1("pom.xml", PROP, PROP + "    <!-- Course 11, unit 20: Pact JVM, outside Boot's BOM - 4.7.7 measured on this tree's Boot 4.1.4 (c11-unit20/receipts.sh). -->\n    <pact.version>4.7.7</pact.version>\n")
sub1("pom.xml", MODS, SWAP)
sub1("pom.xml", EXEC, EXEC + TRACK)
sub1("tiffinbox-client/pom.xml", CDEP, CDEP + """    <dependency>
      <groupId>au.com.dius.pact.consumer</groupId>
      <artifactId>junit5</artifactId>
      <version>${pact.version}</version>
      <scope>test</scope>
    </dependency>
""")
sub1("tiffinbox-web/pom.xml", WDEP, WDEP + """    <!-- Course 11, unit 20: Pact's provider side. Three exclusions: commons-lang3 and reactor-core stay where the shipped jar's own path
         puts them; guava is asked for by Pact's broker client (no broker here), and the course's offline seed does not hold that jar. -->
    <dependency>
      <groupId>au.com.dius.pact.provider</groupId>
      <artifactId>spring7</artifactId>
      <version>${pact.version}</version>
      <scope>test</scope>
      <exclusions>
""" + LANG + REACT + GUAVA + """      </exclusions>
    </dependency>
""")
for m, rel in (("client", CT), ("web", PT)):
    put(rel, open(os.path.join(H, "src", m, os.path.basename(rel)), encoding="utf-8").read())
STATE = """    /** The state the client named. The seed (V2) already holds Ravi, so this checks him and adds nothing. */
    @State("Ravi exists")
    void raviExists() {
        assertThat(jdbc.sql("SELECT COUNT(*) FROM customer WHERE name = 'Ravi'").query(Integer.class).single()).isEqualTo(1);
    }
"""
SIGN = '        request.setHeader(HttpHeaders.AUTHORIZATION, "Basic " + HttpHeaders.encodeBasicAuth("Ravi", ravisPassword, null));\n'
for v in sys.argv[2:]:
    if v == "guava": sub1("tiffinbox-web/pom.xml", GUAVA, ""); print("guava: the provider line without its guava exclusion")
    elif v == "noexcl": sub1("tiffinbox-web/pom.xml", LANG + REACT, ""); print("noexcl: the provider line without the commons-lang3 and reactor-core exclusions")
    elif v == "declared": sub1("pom.xml", SWAP, MODS); print("declared: the module order of before/ (web, then client)")
    elif v == "track": sub1("pom.xml", TRACK, ""); print("track: the root POM without pact_do_not_track")
    elif v == "snake":
        sub1("tiffinbox-web/pom.xml", "<argLine>-Duser.language=en -Duser.country=US</argLine>", "<argLine>-Duser.language=en -Duser.country=US -Dspring.jackson.property-naming-strategy=SNAKE_CASE</argLine>")
        print("snake: the web POM's argLine + -Dspring.jackson.property-naming-strategy=SNAKE_CASE")
    elif v == "rename":
        put("tiffinbox-web/src/main/java/com/tiffinbox/web/PlantRenamedField.java",
            "package com.tiffinbox.web;\n\nimport com.fasterxml.jackson.annotation.JsonProperty;\nimport org.springframework.boot.jackson.JacksonMixin;\n\n"
            "/** Unit 20 PLANT (a scratch copy only; unit 19's): Customer's mealType written as mealKind. */\n@JacksonMixin(com.tiffinbox.Customer.class)\n"
            "abstract class PlantRenamedField {\n    @JsonProperty(\"mealKind\")\n    abstract String mealType();\n}\n")
        print("rename: PLANT mix-in, mealType written as mealKind (main code of the copy)")
    elif v == "unseeded":
        p = os.path.join(T, CT); t = open(p, encoding="utf-8").read()
        for a, b in (('"Ravi exists"', '"Anu exists"'), ("customers/Ravi", "customers/Anu"), ('"name", "Ravi"', '"name", "Anu"'), ('one("Ravi")', 'one("Anu")'), ('assertEquals("Ravi"', 'assertEquals("Anu"')):
            if t.count(a) != 1: sys.exit(f"mktree20: unseeded anchor {a!r} {t.count(a)}")
            t = t.replace(a, b)
        open(p, "w", encoding="utf-8").write(t)
        sub1(PT, STATE, '    @State("Anu exists")\n    void anuExists() {\n        // seeds nothing\n    }\n')
        sub1(PT, "${tiffinbox.users.ravi}", "${tiffinbox.users.asha}"); sub1(PT, 'encodeBasicAuth("Ravi"', 'encodeBasicAuth("Asha"')
        print("unseeded: PLANT the client asks for Anu; the state method for her seeds nothing; Asha, the owner, signs in")
    elif v == "noop": sub1(PT, STATE, '    @State("Ravi exists")\n    void raviExists() {\n    }\n'); print("noop: PLANT the state method for Ravi with an empty body")
    elif v == "nostate": sub1(PT, STATE, ""); print("nostate: PLANT no state method")
    elif v == "noauth": sub1(PT, SIGN, ""); print("noauth: PLANT the replayed request without the sign-in line")
    elif v == "scanplant":
        put("tiffinbox-web/src/test/java/com/tiffinbox/web/PlantedTestConfig.java",
            "package com.tiffinbox.web;\n\nimport org.springframework.boot.test.context.TestConfiguration;\n\n@TestConfiguration\nclass PlantedTestConfig {\n}\n")
        print("scanplant: PLANT @TestConfiguration in com.tiffinbox.web")
    else: sys.exit("mktree20: unknown variant " + v)
