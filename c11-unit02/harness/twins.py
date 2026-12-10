"""twins.py - Course 11 unit 02: writes the LABELLED harness twins of FeedTest (U02's tree: no @AutoConfigureRestTestClient), one per row.
usage: python3 -I twins.py <out-dir>   Each file: the twin's class-level configuration = FeedTest's after step A, ONE ingredient changed.
The expectation of each row (extra contexts loaded against the baseline) is printed by twins02.sh BEFORE its run, from ROWS here."""
import os, sys

HEAD = """package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;

/** HARNESS (Course 11 unit 02) - a twin of FeedTest (its class-level configuration after step A), a test that adds nothing. ROW %s: %s */
"""
SBT = '@SpringBootTest(classes = %s, webEnvironment = WebEnvironment.%s,\n        properties = %s)\n'
TOK = '"tiffinbox.shutdown-token=not-the-real-token"'
BODY = """class %s {

    @Autowired CustomerFeed feed;
%s
    @Test
    void theTwinSeesTheFeed() {
        assertThat(feed).isNotNull();
    }
}
"""
# row: (file/class, label, expected extra contexts, classes, webEnv, properties, extra class-level line, extra member lines)
ROWS = [
 ("baseline", "FeedTwinTest", "none - the baseline (FeedTest's configuration, unchanged)", 0, "TiffinBoxApp.class", "RANDOM_PORT", TOK, "", ""),
 ("control-tag", "FeedTwinTest", "CONTROL: a class-level @Tag only - not a key ingredient", 0, "TiffinBoxApp.class", "RANDOM_PORT", TOK, '@org.junit.jupiter.api.Tag("control")\n', ""),
 ("p1-classes", "FeedTwinTest", "PLANT classes: one more configuration class", 1, "{TiffinBoxApp.class, harness02.ProbeExtra.class}", "RANDOM_PORT", TOK, "", ""),
 ("p2-props", "FeedTwinTest", "PLANT properties: one character different", 1, "TiffinBoxApp.class", "RANDOM_PORT", '"tiffinbox.shutdown-token=not-the-real-tokeN"', "", ""),
 ("p3-profiles", "FeedTwinTest", "PLANT @ActiveProfiles(\"probe\")", 1, "TiffinBoxApp.class", "RANDOM_PORT", TOK, '@org.springframework.test.context.ActiveProfiles("probe")\n', ""),
 ("p4-tps", "FeedTwinTest", "PLANT @TestPropertySource(properties = \"probe.extra=1\")", 1, "TiffinBoxApp.class", "RANDOM_PORT", TOK, '@org.springframework.test.context.TestPropertySource(properties = "probe.extra=1")\n', ""),
 ("p5-init", "FeedTwinTest", "PLANT an initializer that does nothing", 1, "TiffinBoxApp.class", "RANDOM_PORT", TOK, '@org.springframework.test.context.ContextConfiguration(initializers = harness02.ProbeInitializer.class)\n', ""),
 ("p6-dps", "FeedTwinTest", "PLANT a @DynamicPropertySource method (no container)", 1, "TiffinBoxApp.class", "RANDOM_PORT", TOK, "",
  '    @org.springframework.test.context.DynamicPropertySource\n    static void probe(org.springframework.test.context.DynamicPropertyRegistry r) { r.add("probe.dynamic", () -> "1"); }\n'),
 ("p7-import", "FeedTwinTest", "PLANT @Import of a harness configuration", 1, "TiffinBoxApp.class", "RANDOM_PORT", TOK, '@org.springframework.context.annotation.Import(harness02.ProbeExtra.class)\n', ""),
 ("p8-mockleader", "FeedTwinTest", "PLANT @MockitoBean on a type with no bean in this context (Leaderboard: CREATED)", 1, "TiffinBoxApp.class", "RANDOM_PORT", TOK, "",
  '    @org.springframework.test.context.bean.override.mockito.MockitoBean Leaderboard leaderboard;\n    @Autowired org.springframework.context.ApplicationContext ctx;\n    @Test void leaderboardBean() { System.out.println("PLANT8 leaderboard beans=" + ctx.getBeanNamesForType(Leaderboard.class).length + " mock=" + org.mockito.Mockito.mockingDetails(ctx.getBean(Leaderboard.class)).isMock()); }\n'),
 ("p9-webenv", "FeedTwinTest", "PLANT webEnvironment MOCK", 1, "TiffinBoxApp.class", "MOCK", TOK, "", ""),
 ("p10-hier", "FeedTwinTest", "PLANT @ContextHierarchy (said only as: a new key)", 1, "TiffinBoxApp.class", "RANDOM_PORT", TOK, '@org.springframework.test.context.ContextHierarchy(@org.springframework.test.context.ContextConfiguration(classes = harness02.ProbeExtra.class))\n', ""),
 ("m-dirty", "FeedTwinTest", "MECHANISM @DirtiesContext on the twin", 0, "TiffinBoxApp.class", "RANDOM_PORT", TOK, '@org.springframework.test.annotation.DirtiesContext\n', ""),
 ("pause-a", "FeedTwinTest", "MECHANISM pause: the twin + PauseProbe", 0, "TiffinBoxApp.class", "RANDOM_PORT", TOK, '@org.springframework.context.annotation.Import(harness02.PauseProbe.class)\n', ""),
 ("pause-z", "ZPauseTwinTest", "MECHANISM pause: a second user of the same key", 0, "TiffinBoxApp.class", "RANDOM_PORT", TOK, '@org.springframework.context.annotation.Import(harness02.PauseProbe.class)\n', ""),
 ("fail-a", "FeedTwinTest", "PLANT a failed load: tiffinbox.cooks=0", 0, "TiffinBoxApp.class", "RANDOM_PORT", '{' + TOK + ', "tiffinbox.cooks=0"}', "", ""),
 ("fail-b", "FeedTwin2Test", "PLANT a failed load, the same key again (the failure threshold)", 0, "TiffinBoxApp.class", "RANDOM_PORT", '{' + TOK + ', "tiffinbox.cooks=0"}', "", ""),
]

# rows that are not one twin (their expectation, written before the run)
EXPECT = [
 ("contaminated", "0 extra contexts, but the bean check FAILS: a harness @Configuration inside com.tiffinbox is scanned into both contexts (beans move off 707 / 50)"),
 ("natural", "FullStackTest REUSES FeedTest's context (no context of its own); FeedTest errors: the mocked repository saves nothing, no event arrives"),
 ("natural-off", "the same two classes without the plant: FullStackTest loads its own context (+1), FeedTest green"),
 ("m-dirty", "FeedTwinTest's context CLOSED after it (ContextClosedEvent); UsersTableTest loads a new one (lru-default reuses it)"),
 ("lru-default", "maxSize 32 (default): UsersTableTest reuses FeedTest's context - 2 contexts, none closed"),
 ("lru-max1", "maxSize 1: each new context closes the eldest (ContextClosedEvent); UsersTableTest loads FeedTest's key again - 3 contexts"),
 ("pause-default", "ON_CONTEXT_SWITCH (default): the twins' context PAUSED when TiffinBoxWebTest's runs, RESTARTED for ZPauseTwinTest; none closed"),
 ("pause-never", "NEVER: no pause, no restart; PauseProbe starts once, never stops before the JVM ends"),
 ("pause-always", "ALWAYS: paused after every class, restarted on reuse"),
 ("threshold", "alphabetical order: FeedTwin2Test's load fails (cooks=0); FeedTwinTest (the same key) is refused by the failure threshold (1) without a try; the witness: loaded no context, twice; FeedTest green"),
]

def write(out):
    os.makedirs(out, exist_ok=True)
    for name, cls, label, exp, classes, web, props, line, members in ROWS:
        src = HEAD % (name, label) + SBT % (classes, web, props) + line + BODY % (cls, members)
        open(os.path.join(out, name + "-" + cls + ".java"), "w").write(src)
    return len(ROWS)

if __name__ == "__main__":
    if sys.argv[1:2] == ["--expect"]:
        for r in ROWS:
            print(r[0], "+%d extra contexts against the baseline -" % r[3], r[2])
        for r, e in EXPECT:
            print(r, e)
    else:
        print("twins written:", write(sys.argv[1]))
