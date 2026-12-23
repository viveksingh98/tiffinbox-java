"""read23.py — the exercise check's READING (RED-C11-U23 #286, ruling 20; BLUE-23, RULING 112, RED #735-#737).
  read23.py FILE BARRIER          prints one line, 'reading: clean …' or 'reading: NOT CLEAN (reasons) …'
  read23.py --trace OrderQueue.java   edits the CHECK'S OWN COPY of the rail, so that a run says whether close() had returned before each count
Two sources, kept apart. (1) The BARRIER is never read from the text: BARRIER is what the held runs showed ('yes': every count came after the
rail's close() had returned; 'no': a count came before; 'none': the running test counted nothing; 'unknown': the test never ran). A comment, a
String, dead code or a method nobody calls is not a barrier, and any spelling that does close the rail first is one. (A close on ANOTHER thread is
made slower by a fixed bound in the copy: a test that waits for that thread still counts after it; a test that only bets on it counts before.) (2) The BETS are a TEXT
check with a listed refusal set, on the @Test method with comments and string contents taken out: a wait of a listed spelling (Thread.sleep /
TimeUnit…sleep / LockSupport.park… / Object.wait / join / a while-poll loop / onSpinWait / an Awaitility await), a repeat (@RepeatedTest) and
a rerun (rerunFailingTestsCount / RetryingTest). A wait that is not in the list is not named; without a barrier it is refused by (1)."""
import re, sys
def once(s, a, b):
    if s.count(a) != 1: sys.exit(f"read23: {s.count(a)} places for {a!r}")
    return s.replace(a, b)
if sys.argv[1] == "--trace":
    s = open(sys.argv[2], encoding="utf-8").read()
    s = once(s, "    public int cooked() { return cooked.get(); }", '''    private volatile boolean traceClosed;
    private volatile Thread tracePlacer;
    private int traced(int n) {
        System.out.println("TRACE23 count of " + n + (traceClosed ? " after" : " before") + " the rail was closed");
        return n - Integer.getInteger("trace23.short", 0);
    }

    public int cooked() { return traced(cooked.get()); }''')
    s = once(s, "    public int cookedValue() { return cookedValue.get(); }", "    public int cookedValue() { return traced(cookedValue.get()); }")
    s = once(s, "        rail.put(o);\n", "        tracePlacer = Thread.currentThread();\n        rail.put(o);\n")
    s = once(s, "    public void close() throws InterruptedException {\n", "    public void close() throws InterruptedException {\n        if (tracePlacer != null && tracePlacer != Thread.currentThread()) Thread.sleep(15_000);\n")
    s = once(s, "        executor.close();\n    }", "        executor.close();\n        traceClosed = true;\n    }")
    open(sys.argv[2], "w", encoding="utf-8").write(s); sys.exit()
def code(s):   # Java text with every comment and the contents of every text block, string and character literal taken out; line numbers kept
    rx = r'//[^\n]*|/\*.*?(?:\*/|\Z)|"""(?:\\.|.)*?(?:"""|\Z)|"(?:\\.|[^"\\\n])*"?|\'(?:\\.|[^\'\\\n])*\'?'
    return re.sub(rx, lambda m: ('""' if m[0][0] in "\"'" else " ") + "\n" * m[0].count("\n"), s, flags=re.S)
src = code(open(sys.argv[1], encoding="utf-8").read()).split("\n"); bar = sys.argv[2]
t = next((i for i, l in enumerate(src) if re.match(r"\s*@Test\b", l)), None)
why = []
if t is None:
    if bar == "unknown": why.append("no @Test method")
    body = src
else:
    end = next((i for i in range(t + 1, len(src)) if re.match(r"\s*@(AfterEach|BeforeEach|AfterAll|BeforeAll|Test|RepeatedTest)\b", src[i])), len(src))
    body = src[t + 1:end]
WAITS = [("Thread.sleep", r"\bThread\s*\.\s*sleep\s*\("), ("TimeUnit sleep", r"\bTimeUnit\b[\w.\s]*\.\s*sleep\s*\("), ("LockSupport park", r"\bLockSupport\s*\.\s*park\w*\s*\("),
         ("a sleep call", r"\bsleep\s*\("), ("Object.wait", r"(?<![\w.])wait\s*\(|\.\s*wait\s*\("), ("a join", r"\.\s*join\s*\("), ("a poll loop", r"\bwhile\s*\("),
         ("onSpinWait", r"\bonSpinWait\b"), ("an Awaitility await", r"\bawait\s*\(|\bAwaitility\b|\batMost\s*\(")]
for name, rx in WAITS:
    if any(re.search(rx, l) for l in body) and not (name == "a sleep call" and any(n_ in why for n_ in ("Thread.sleep", "TimeUnit sleep"))):
        why.append(name)
full = "\n".join(src)
if re.search(r"@RepeatedTest\b", full): why.append("a repeat")
if re.search(r"rerunFailingTestsCount|RetryingTest", full, re.I): why.append("a rerun")
if bar == "none" or (bar == "unknown" and not any(re.search(r"\.\s*cooked\s*\(\s*\)", l) for l in body)): why.append("no count in the test method")
elif bar == "no": why.append("no barrier before the count")
if why: print("reading: NOT CLEAN (" + "; ".join(why) + ") — still a bet on the cooks")
elif bar == "yes": print("reading: clean (the test method closes the rail before it counts; no listed wait, repeat or rerun)")
else: print("reading: no listed wait, repeat or rerun; the barrier is not judged, the test did not run to its end")
