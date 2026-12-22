"""mktree21.py TREE VARIANT... - Course 11 unit 21 (EV21b+c 2026-12-22, RULING 98): turns a COPY of after/ (never after/ itself) into a labelled
harness tree. One line printed per variant; an edit asserts its anchor text occurs exactly once.
  <Plant>    copies harness/src/plants/<Plant>.java into the web module's main code (package com.tiffinbox.web): QuickAdd, ReferenceAdd,
             WiderTypeAdd, ClearOut, FlushNow (writes through the repository) · QuickAddThrough (the allowed way) · JdbcAdd, EntityManagerAdd,
             DirtyChange (writes with no write method of the repository) · DishReference (a save of dishes)
  PausesSaves  PLANT: Pauses itself gets one call of customers.save
  writes     the six planted writes together: QuickAdd ReferenceAdd WiderTypeAdd ClearOut FlushNow PausesSaves
  forms, stale, scan   copies harness21's RuleFormsTest, StaleListTest, ScanReachTest into the web module's tests
  scanplant  PLANT: harness/src/plants/HarnessConfig.java in com.tiffinbox.web's TEST code"""
import sys, os, re, shutil
T = sys.argv[1]; H = os.path.dirname(os.path.abspath(__file__)); W = os.path.join(T, "tiffinbox-web/src")
def put(src, root):
    pkg = re.search(r"^package ([\w.]+);", open(src, encoding="utf-8").read(), re.M).group(1)
    d = os.path.join(W, root, "java", pkg.replace(".", "/")); os.makedirs(d, exist_ok=True); o = os.path.join(d, os.path.basename(src))
    if os.path.exists(o): sys.exit("mktree21: exists " + o)
    shutil.copyfile(src, o)
def plant(n):
    if n == "PausesSaves":
        p = os.path.join(W, "main/java/com/tiffinbox/web/Pauses.java"); t = open(p, encoding="utf-8").read(); a = "        PauseEntity p = new PauseEntity(c.get(), days);\n"
        if t.count(a) != 1: sys.exit(f"mktree21: anchor count {t.count(a)} in Pauses.java")
        open(p, "w", encoding="utf-8").write(t.replace(a, "        customers.save(c.get());   // PLANT (unit 21, a scratch copy only)\n" + a))
    else: put(os.path.join(H, "src/plants", n + ".java"), "main")
WRITES = ["QuickAdd", "ReferenceAdd", "WiderTypeAdd", "ClearOut", "FlushNow", "PausesSaves"]
TESTS = {"forms": "RuleFormsTest", "stale": "StaleListTest", "scan": "ScanReachTest"}
for v in sys.argv[2:]:
    if v == "writes":
        for n in WRITES: plant(n)
        print("writes: PLANT " + " ".join(WRITES))
    elif v in TESTS: put(os.path.join(H, "src/harness21", TESTS[v] + ".java"), "test"); print(v + ": harness21." + TESTS[v])
    elif v == "scanplant": put(os.path.join(H, "src/plants/HarnessConfig.java"), "test"); print("scanplant: PLANT @TestConfiguration HarnessConfig in com.tiffinbox.web's test code")
    elif v == "PausesSaves" or os.path.isfile(os.path.join(H, "src/plants", v + ".java")): plant(v); print("PLANT " + v)
    else: sys.exit("mktree21: unknown variant " + v)
