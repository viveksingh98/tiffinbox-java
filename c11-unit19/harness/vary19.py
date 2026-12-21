"""vary19.py TREE VARIANT... — Course 11 unit 19 (EV19b 2026-12-21): turns a COPY of after/ (never after/ itself) into one of the lesson's
variants. Each edit asserts its anchor text occurs exactly once in the copy and prints one line naming what it changed.
  raw      the verifier starter WITHOUT its two exclusions (the hazard: a test-scope line changes the shipped jar)
  snake    the web POM's argLine + -Dspring.jackson.property-naming-strategy=SNAKE_CASE (the caller passes the same -DargLine, S11.20)
  consumer the client module as first declared: Stub Runner's starter (test scope) + harness/consumer/ContractStubTest.java and
           harness/consumer/StubRunnerSlice.java (package slice, outside com.tiffinbox) — no Jetty import: the arm as written
  cfield   the contract changes one field: mealType -> mealKind
  nobase   ContractBase without the principal (no signed-in request)
  rename   PLANT: the producer writes mealType as mealKind (a Boot mix-in, main code of the COPY only)
  scanplant PLANT for S11.39: a @TestConfiguration class left in com.tiffinbox.web's test tree"""
import sys, os, shutil
T = sys.argv[1]; H = os.path.dirname(os.path.abspath(__file__))
web = os.path.join(T, "tiffinbox-web"); cli = os.path.join(T, "tiffinbox-client")
def sub1(rel, old, new):
    p = os.path.join(T, rel); t = open(p, encoding="utf-8").read(); n = t.count(old)
    if n != 1: sys.exit(f"vary19: anchor count {n} in {rel}")
    open(p, "w", encoding="utf-8").write(t.replace(old, new))
def put(rel, text):
    p = os.path.join(T, rel); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, "w", encoding="utf-8").write(text)
EXCL = """
      <exclusions>
        <exclusion>
          <groupId>org.ow2.asm</groupId>
          <artifactId>asm</artifactId>
        </exclusion>
        <exclusion>
          <groupId>jakarta.inject</groupId>
          <artifactId>jakarta.inject-api</artifactId>
        </exclusion>
      </exclusions>"""
for v in sys.argv[2:]:
    if v == "raw":
        sub1("tiffinbox-web/pom.xml", EXCL, ""); print("raw: the verifier starter's two exclusions removed (web POM)")
    elif v == "snake":
        sub1("tiffinbox-web/pom.xml", "<argLine>-Duser.language=en -Duser.country=US</argLine>",
             "<argLine>-Duser.language=en -Duser.country=US -Dspring.jackson.property-naming-strategy=SNAKE_CASE</argLine>")
        print("snake: the web POM's argLine + -Dspring.jackson.property-naming-strategy=SNAKE_CASE")
    elif v == "consumer":
        sub1("tiffinbox-client/pom.xml", "      <artifactId>spring-boot-restclient-test</artifactId>\n      <scope>test</scope>\n    </dependency>\n  </dependencies>",
             "      <artifactId>spring-boot-restclient-test</artifactId>\n      <scope>test</scope>\n    </dependency>\n"
             "    <dependency>\n      <groupId>sh.stubborn</groupId>\n      <artifactId>stubborn-contract-starter-stub-runner</artifactId>\n"
             "      <version>${stubborn-contract.version}</version>\n      <scope>test</scope>\n    </dependency>\n  </dependencies>")
        shutil.copy(os.path.join(H, "consumer", "ContractStubTest.java"), os.path.join(cli, "src/test/java/com/tiffinbox/client/ContractStubTest.java"))
        os.makedirs(os.path.join(cli, "src/test/java/slice"), exist_ok=True)
        shutil.copy(os.path.join(H, "consumer", "StubRunnerSlice.java"), os.path.join(cli, "src/test/java/slice/StubRunnerSlice.java"))
        print("consumer: client POM + Stub Runner's starter (test); ContractStubTest + slice.StubRunnerSlice (no Jetty import)")
    elif v == "cfield":
        sub1("tiffinbox-web/src/test/resources/contracts/ravi_reads_his_record.yml", "    mealType: VEG\n", "    mealKind: VEG\n")
        print("cfield: the contract's response field mealType renamed mealKind")
    elif v == "nobase":
        sub1("tiffinbox-web/src/test/java/com/tiffinbox/web/ContractBase.java", "\n                .defaultRequest(get(\"/\").with(httpBasic(\"Ravi\", TestUsers.RAVI)))", "")
        print("nobase: ContractBase without the signed-in request")
    elif v == "rename":
        put("tiffinbox-web/src/main/java/com/tiffinbox/web/PlantRenamedField.java",
            "package com.tiffinbox.web;\n\nimport com.fasterxml.jackson.annotation.JsonProperty;\nimport org.springframework.boot.jackson.JacksonMixin;\n\n"
            "/** Unit 19 PLANT (a scratch copy only): Customer's mealType written as mealKind. */\n@JacksonMixin(com.tiffinbox.Customer.class)\n"
            "abstract class PlantRenamedField {\n    @JsonProperty(\"mealKind\")\n    abstract String mealType();\n}\n")
        print("rename: PLANT mix-in, mealType written as mealKind (main code of the copy)")
    elif v == "scanplant":
        put("tiffinbox-web/src/test/java/com/tiffinbox/web/PlantedTestConfig.java",
            "package com.tiffinbox.web;\n\nimport org.springframework.boot.test.context.TestConfiguration;\n\n@TestConfiguration\nclass PlantedTestConfig {\n}\n")
        print("scanplant: PLANT @TestConfiguration in com.tiffinbox.web")
    else:
        sys.exit("vary19: unknown variant " + v)
