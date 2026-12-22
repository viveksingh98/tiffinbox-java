"""plant25.py TREE VARIANT - Course 11 unit 25: one labelled edit on a COPY of the lesson's tree, never on the tree itself. Each edit asserts what it changes.
  removed   one test taken out of CustomerReadsTest                      swapped  the same, and one empty test put into FeedTest
  renamed   RedisDatastoreIT called RedisDatastoreTest (a container test whose name no longer ends in IT)
  unnamed   OpenApiSpecTest called OpenApiSpecCheck (a test class that no runner's name pattern takes)
  hang      the planted test that waits on a latch, and the nightly profile's own limit lowered on the copy, so that the control ends soon"""
import sys, os, re, shutil
T, v = sys.argv[1:3]; W = os.path.join(T, "tiffinbox-web/src/test/java/com/tiffinbox/web"); H = os.path.dirname(os.path.abspath(__file__))
def rd(n): return open(os.path.join(W, n), encoding="utf-8").read()
def wr(n, t): open(os.path.join(W, n), "w", encoding="utf-8").write(t)
def rename(a, b): t = rd(a + ".java"); wr(b + ".java", re.sub(rf"\b{a}\b", b, t)); os.remove(os.path.join(W, a + ".java")); print(f"{v}: {a} is now {b}")
def remove():
    t = rd("CustomerReadsTest.java"); m = re.findall(r"\n    @Test\n    void aNameNobodyHasIsTyped\(\)[^{]*\{\n.*?\n    \}\n", t, re.S)
    if len(m) != 1: sys.exit(f"plant25: the test to remove is there {len(m)} times")
    wr("CustomerReadsTest.java", t.replace(m[0], "\n")); print(f"{v}: CustomerReadsTest loses the test aNameNobodyHasIsTyped")
if v == "removed": remove()
elif v == "swapped":
    remove(); t = rd("FeedTest.java"); i = t.rstrip().rfind("}"); wr("FeedTest.java", t[:i] + "\n    @org.junit.jupiter.api.Test\n    void planted() {\n    }\n}\n"); print(f"{v}: FeedTest gains an empty test")
elif v == "renamed": rename("RedisDatastoreIT", "RedisDatastoreTest")
elif v == "unnamed": rename("OpenApiSpecTest", "OpenApiSpecCheck")
elif v == "hang":
    d = os.path.join(T, "tiffinbox-web/src/test/java/harness25"); os.makedirs(d); shutil.copy(os.path.join(H, "src/harness25/PlantedHangTest.java"), d)
    p = os.path.join(T, "tiffinbox-web/pom.xml"); t = open(p, encoding="utf-8").read(); rx = r"(<surefire\.timeout>)\d+(</surefire\.timeout>)"
    if len(re.findall(rx, t)) != 1: sys.exit("plant25: the profile's limit is not there once")
    open(p, "w", encoding="utf-8").write(re.sub(rx, r"\g<1>40\2", t)); print(f"{v}: PlantedHangTest added, the nightly profile's own limit lowered on this copy")
else: sys.exit("plant25: unknown variant " + v)
