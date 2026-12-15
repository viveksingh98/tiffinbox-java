"""read23.py FILE — the exercise check's READING (RED-C11-U23 #286, ruling 20): a TEXT check with a listed refusal set, not a proof.
It reads the @Test method's body only (from the line after @Test to the next lifecycle annotation or the end of the class), and needs, by line
order, the barrier `rail.close()` BEFORE the line that counts (`.cooked()`); it refuses a wait of any listed spelling in that body
(Thread.sleep / TimeUnit…sleep / LockSupport.park… / Object.wait / join / a while-poll loop / onSpinWait / an Awaitility await), a repeat
(@RepeatedTest anywhere) and a rerun (rerunFailingTestsCount / RetryingTest anywhere). Prints one line: 'clean …' or 'NOT CLEAN (reasons)'."""
import re, sys
src = open(sys.argv[1], encoding="utf-8").read().split("\n")
t = next((i for i, l in enumerate(src) if re.match(r"\s*@Test\b", l)), None)
why = []
if t is None:
    why.append("no @Test method")
    body = []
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
cnt = next((i for i, l in enumerate(body) if re.search(r"\.\s*cooked\s*\(\s*\)", l)), None)
bar = next((i for i, l in enumerate(body) if re.search(r"\brail\s*\.\s*close\s*\(\s*\)", l)), None)
if cnt is None: why.append("no count in the test method")
elif bar is None or bar > cnt: why.append("no barrier before the count")
print("reading: clean (the test method closes the rail before it counts; no listed wait, repeat or rerun)" if not why else "reading: NOT CLEAN (" + "; ".join(why) + ") — still a bet on the cooks")
