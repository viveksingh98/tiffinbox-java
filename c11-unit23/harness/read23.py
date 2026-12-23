"""read23.py — the exercise check's READING (RED-C11-U23 #286, ruling 20; BLUE-23, RULING 112; BLUE2-23, RULING 113, RED #766-#778).
  read23.py FILE BARRIER              prints one line, 'reading: clean …' or 'reading: NOT CLEAN (reasons) …'
  read23.py --trace OrderQueue.java   edits the CHECK'S OWN COPY of the rail, so that a run says, at every count, whether close() had returned
Two sources, kept apart. (1) The WAITS are TEXT: this file refuses a wait by the clock, by name, wherever the test can reach it in FILE (a helper
method above or below @Test too), with comments and the contents of strings taken out: a sleep of any spelling; a call that is given a time (await,
join, wait, get, poll, tryAcquire, exchange, awaitTermination … TIMED below); LockSupport, onSpinWait, Awaitility, a timer or a scheduled task,
a process; a loop that polls the count, a clock or a thread's state, or that has nothing in it; a time limit whose failure is caught. A repeat
(@RepeatedTest) and a rerun are refused the same way. NOT a wait: join(), await(), get() with no time (they end when something has happened), and a
limit that fails the test (assertTimeout…, @Timeout, succeedsWithin). It is a LIST: a wait in a spelling that is not in it is not named here.
(2) The BARRIER is never text: BARRIER is what the runs showed (check.sh), so a wait that is not named here, with no barrier, is still refused."""
import re, sys
def once(s, a, b):
    if s.count(a) != 1: sys.exit(f"read23: {s.count(a)} places for {a!r}")
    return s.replace(a, b)
if sys.argv[1] == "--trace":   # traceMine: the test made this rail (the application has one of its own, and closes it while it starts). Nothing here waits, except in the check's extra
    s = open(sys.argv[2], encoding="utf-8").read()   # runs: -Dtrace23.late=N, a close starts N s late; -Dtrace23.orders=N, another thread than the test's stops N s before its first order and before the last of all. -Dtrace23.short = one order too few, before / after the close
    s = once(s, "    public int cooked() { return cooked.get(); }", '''    private static boolean traceTest() { return StackWalker.getInstance().walk(f -> f.anyMatch(x -> x.getClassName().startsWith("harness23."))); }
    private final boolean traceMine = traceTest();
    private volatile boolean traceClosed;
    private final ThreadLocal<Boolean> traceHere = ThreadLocal.withInitial(() -> false);
    private final ThreadLocal<Boolean> traceFirst = ThreadLocal.withInitial(() -> true);
    private final AtomicInteger tracePlaced = new AtomicInteger();
    private void tracePlace() throws InterruptedException {
        int p = tracePlaced.incrementAndGet(), s = Integer.getInteger("trace23.orders", 0);
        if (!traceMine || Thread.currentThread().getName().equals("main")) return;
        boolean first = traceFirst.get(); traceFirst.set(false);
        if (first) System.out.println("TRACE23 orders placed on another thread");
        if (s > 0 && first) Thread.sleep(1000L * s);
        if (s > 0 && p == Integer.getInteger("plant.k", 0)) Thread.sleep(1000L * s);
    }
    private int traceLast = -1, traceLines;
    private boolean traceState;
    private synchronized int traced(int n) {
        if (!traceMine) { if (traceTest()) System.out.println("TRACE23 count of " + n + " on a rail the test did not make"); return n; }
        boolean closed = traceClosed;
        if (closed != traceState) { traceState = closed; traceLines = 0; }   // the same count again and again (a poll loop) is said 50 times, and 50 times after the close
        if (n != traceLast || traceLines++ < 50) System.out.println("TRACE23 count of " + n + (!closed ? " before the rail was closed" : traceHere.get() && Thread.currentThread().getName().equals("main") ? " after the rail was closed" : " after the rail was closed on another thread"));
        traceLast = n;
        return System.getProperty("trace23.short", "").equals(closed ? "after" : "before") ? n - 1 : n;
    }

    public int cooked() { return traced(cooked.get()); }''')
    s = once(s, "    public int cookedValue() { return cookedValue.get(); }", "    public int cookedValue() { return traced(cookedValue.get()); }")
    s = once(s, "        rail.put(o);\n", "        tracePlace();\n        rail.put(o);\n")
    s = once(s, "    public void close() throws InterruptedException {\n", "    public void close() throws InterruptedException {\n        if (traceMine && !traceClosed && Integer.getInteger(\"trace23.late\", 0) > 0) Thread.sleep(1000L * Integer.getInteger(\"trace23.late\"));\n")
    s = once(s, "        executor.close();\n    }", "        executor.close();\n        traceHere.set(true);\n        traceClosed = true;\n    }")
    open(sys.argv[2], "w", encoding="utf-8").write(s); sys.exit()
def code(s):   # Java text with every comment and the contents of every text block, string and character literal taken out; line numbers kept
    s = re.sub(r"\\u+([0-9a-fA-F]{4})", lambda m: chr(int(m[1], 16)), s.replace("\r\n", "\n"))
    rx = r'//[^\n]*|/\*.*?(?:\*/|\Z)|"""(?:\\.|.)*?(?:"""|\Z)|"(?:\\.|[^"\\\n])*"?|\'(?:\\.|[^\'\\\n])*\'?'
    return re.sub(rx, lambda m: ('""' if m[0][0] in "\"'" else " ") + "\n" * m[0].count("\n"), s, flags=re.S)
def end(s, i):   # s[i] opens a bracket: the place after the one that closes it
    d = 0
    for j in range(i, len(s)):
        d += (s[j] in "([{") - (s[j] in ")]}")
        if d == 0: return j + 1
    return len(s)
def args(s, i):   # the arguments of the call whose '(' is s[i]
    a, d, b = [], 0, s[i + 1:end(s, i) - 1]; k = 0
    for j, c in enumerate(b):
        d += (c in "([{") - (c in ")]}")
        if c == "," and d == 0: a.append(b[k:j]); k = j + 1
    return [x for x in a + [b[k:]] if x.strip()]
def methods(s):   # the methods of the file's own classes: (name, header start, end, annotations)
    out = []; brace = paren = 0; h = 0
    for i, c in enumerate(s):
        if c in "([": paren += 1
        elif c in ")]": paren -= 1
        elif paren: continue
        elif c == "{":
            brace += 1; m = re.search(r"\b(\w+)\s*(\([^{}]*\))\s*(?:throws[\w\s.,]+)?$", s[h:i]) if brace == 2 else None
            if m and "=" not in re.sub(r"\(.*?\)", "", s[h:i], flags=re.S): out.append((m[1], h, end(s, i), re.findall(r"@\s*(?:\w+\s*\.\s*)*(\w+)", s[h:i])))
            h = i + 1
        elif c == "}": brace -= 1; h = i + 1
        elif c == ";": h = i + 1
    return out
def reach(s):   # methods of the class that nothing calls and JUnit runs not at all, or only after the test: blanked, line numbers kept
    if re.search(r"\b(implements|extends)\b", s): return s
    while True:
        for n, a, z, an in methods(s):
            if all(x.startswith("After") or x in ("Override", "SuppressWarnings", "Deprecated") for x in an) and not re.search(rf"\b{n}\b", s[:a] + s[z:]):
                s = s[:a] + re.sub(r"[^\n]", " ", s[a:z]) + s[z:]; break
        else: return s
TIMED = dict(await_=1, join=1, wait=1, get=2, poll=1, pollFirst=1, pollLast=1, offer=3, offerFirst=3, offerLast=3, tryAcquire=2, tryLock=2, tryTransfer=3, exchange=3, awaitTermination=1, awaitQuiescence=1,
             awaitAdvanceInterruptibly=3, awaitNanos=1, awaitUntil=1, invokeAll=3, invokeAny=3, orTimeout=2, completeOnTimeout=3, failsWithin=1, joinUntil=1, block=1, blockFirst=1, blockLast=1)
CLOCK = r"\b(?:nanoTime|currentTimeMillis|Instant|Clock|LocalTime|LocalDateTime|ZonedDateTime|OffsetDateTime|Stop[Ww]atch|getUptime)\b|\bnew\s+Date\s*\("
POLL = r"\.\s*cooked(?:Value)?\s*\(|::\s*cooked(?:Value)?\b|\b(?:isAlive|isDone|isTerminated|isShutdown|getState|getCount|HoldTheCooks)\b"
LIMIT = r"\b(?:assertTimeout(?:Preemptively)?|succeedsWithin)\b"
def waits(s):   # (name, place) of every listed wait
    w = []; add = lambda n, i: w.append((n, i)); own = {n for n, *_ in methods(s)}
    for n, rx in (("Thread.sleep", r"\bThread\s*(?:\.|::)\s*sleep\b"), ("TimeUnit sleep", r"\b(?:TimeUnit|SECONDS|MILLISECONDS|MICROSECONDS|NANOSECONDS|MINUTES)\b[\w.\s]*(?:\.|::)\s*sleep\b"), ("LockSupport park", r"\bLockSupport\s*(?:\.|::)\s*park|\bpark(?:Nanos|Until)\s*\("),
                  ("onSpinWait", r"\bonSpinWait\b"), ("Awaitility", r"\bAwaitility\b|\borg\s*\.\s*awaitility\b|\.\s*atMost\s*\("), ("a wait for a process", r"\bProcessBuilder\b|\bgetRuntime\s*\(\s*\)\s*\.\s*exec\b|\bwaitFor\s*\("),
                  ("a timer or a scheduled task", r"\bTimer(?:Task)?\b|\bScheduled\w*Executor\w*\b|\bnew\w*Scheduled\w*\b|\bschedule(?:AtFixedRate|WithFixedDelay)?\s*\(|\bdelayedExecutor\b|\bdelay(?:Element|Elements)?\s*\("), ("a call by reflection", r"\bget(?:Declared)?Methods?\s*\(|\bMethodHandles\b")):
        for m in re.finditer(rx, s):
            if not re.search(r"\bimport\s[^;]*$", s[:m.start()]): add(n, m.start())
    if "sleep" not in own and not any(n.endswith("sleep") for n, _ in w):
        for m in re.finditer(r"\bsleep\s*\(|::\s*sleep\b", s): add("a sleep call", m.start())
    for m in re.finditer(r"\b(\w+)\s*\(", s):
        k = "await_" if m[1] == "await" else m[1]; rcv = re.search(r"(\w+)\s*\.\s*$", s[:m.start()])
        if k in TIMED and m[1] not in own and TIMED[k] <= len(args(s, m.end() - 1)) <= 3 and not (rcv and rcv[1] in ("String", "Paths", "Path", "Array")): add(f"a timed {m[1]}", m.start())
    defs = [(m[1], s[m.end() - 1:end(s, m.end() - 1)], m.start()) for m in re.finditer(r"(?<!\bnew )\b(?!(?:if|for|while|switch|catch|synchronized|try)\b)(\w+)\s*\([^(){};=]*\)\s*(?:throws[\w\s.,]+)?\{", s)]
    defs += [(m[1], m[2], m.start()) for m in re.finditer(r"\b(\w+)\s*=\s*((?:\([^()]*\)|\w+)\s*->[^;]*);", s)]
    for what, rx in (("a loop on the clock", CLOCK), ("a poll loop", POLL)):   # the loops: while, do, for, a generated stream, a method that calls itself
        names = set()
        while True:   # helpers and lambdas that read the clock / the count, by name
            new = {n for n, b, _ in defs if re.search(rx, b) or any(re.search(rf"\b{x}\b", b) for x in names)}
            if new <= names: break
            names |= new
        hit = lambda t: re.search(rx, t) or any(re.search(rf"\b{x}\b", t) for x in names); seen = {i for n, i in w}; tail = set()
        for m in re.finditer(r"\b(do|while|for)\b", s):
            i = m.end()
            if m[1] == "do":
                j = end(s, s.find("{", i)) if s[i:].lstrip().startswith("{") else s.find(";", i) + 1; q = re.compile(r"\s*while\s*\(").match(s, j)
                if not q: continue
                p = q.end() - 1; tail.add(p); z = end(s, p); body = s[i:j]; head = s[p:z]
            else:
                p = s.find("(", i)
                if p in tail or p < 0: continue
                j = end(s, p); z = end(s, j + len(s[j:]) - len(s[j:].lstrip())) if s[j:].lstrip().startswith("{") else s.find(";", j) + 1; body = s[j:z]; head = s[p:j]
            t = s[m.start():z]; place = re.search(r"\.\s*place\s*\(", t)
            if place and not re.search(r"\b(?:break|return)\b", body): t = head   # a loop that places the orders may print the time; it waits only if its condition does
            if m.start() not in seen and (hit(t) or what == "a poll loop" and not place and (not body.strip(" \n\t{};") or re.search(r"\byield\b", t))): add(what, m.start())
        for m in re.finditer(r"\b(?:generate|iterate)\s*\(", s):
            if hit(s[m.start():s.find(";", m.start())]) and m.start() not in seen: add(what, m.start())
        for n, b, i in defs:
            if n in names and re.search(rf"\b{n}\s*\(", b) and i not in seen: add(what, i)
    for m in re.finditer(r"\btry\b", s):
        i = m.end(); i = end(s, s.find("(", i)) if s[i:].lstrip().startswith("(") else i; b = s.find("{", i); z = end(s, b)
        c = re.compile(r"(?:\s*catch\s*\(([^)]*)\)\s*\{[^{}]*\})*").match(s, z)[0]
        if b > 0 and re.search(LIMIT, s[b:z]) and re.search(r"catch\s*\([^)]*\b(?:AssertionError|AssertionFailedError|Error|Throwable)\b", c + s[z:z + 200].split("}")[0]): add("a time limit that is caught", b + re.search(LIMIT, s[b:z]).start())
    for m in re.finditer(r"\b(?:assertThrows\w*|assertThatThrownBy|assertThatCode|catchThrowable\w*|isThrownBy)\s*\(", s):
        if re.search(LIMIT, s[m.end() - 1:end(s, m.end() - 1)]): add("a time limit that is caught", m.start())
    return w
src = code(open(sys.argv[1], encoding="utf-8", newline="").read()); bar = sys.argv[2]; s = reach(src)
test = [(a, z) for _, a, z, an in methods(s) if "Test" in an or "RepeatedTest" in an]; why = []
for n, i in sorted(waits(s), key=lambda x: x[1]):   # a wait outside the test method says where it stands
    n += "" if any(a <= i < z for a, z in test) else f" in line {s.count(chr(10), 0, i) + 1}"
    if n not in why: why.append(n)
W = bool(why)
if re.search(r"@\s*(?:\w+\s*\.\s*)*RepeatedTest\b", src): why.append("a repeat")
if re.search(r"rerunFailingTestsCount|RetryingTest", src, re.I): why.append("a rerun")
it = "the wait" if W else "it"; L = "reading: NOT CLEAN ("; none = "reading: no listed wait, repeat or rerun; "
BAD = {"no": ("no barrier before the count", "still a bet on the cooks"), "early": ("the result hangs on a count taken before the rail was closed", "still a bet on the cooks"),
       "late": ("the test does not wait for the thread that closes the rail", "still a bet on the cooks"),
       "orders": ("the test does not wait for the thread that places the orders", "still a bet on the cooks"), "zero": ("the count found no order cooked", "place the orders first, then close the rail, then count"),
       "app": ("the test counts on a rail it did not make", "count on the test's own rail"), "none": ("the test reached no count", "nothing shows that it waits for the cooks")}
NOT = {"maybe": "whether the count waits for the close was not asked", "many": "the barrier is not judged: more than one test ran", "unknown": "the barrier is not judged, the test did not run to its end"}
if bar == "unknown" and not re.search(r"@\s*(?:\w+\s*\.\s*)*(?:Repeated|Parameterized)?Test\b", src): why.append("no @Test method")
if bar in BAD: print(L + "; ".join(why + [BAD[bar][0]]) + ") — " + BAD[bar][1])
elif bar == "yes": print(L + "; ".join(why) + f") — the rail is closed before the count: remove {it}" if why else "reading: clean (the test method closes the rail before it counts; no listed wait, repeat or rerun)")
else: print(L + "; ".join(why) + ") — " + (f"remove {it}; " if W or bar != "unknown" else "") + NOT[bar] if why else none + NOT[bar])
