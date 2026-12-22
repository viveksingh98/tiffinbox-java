"""prof25.py (unit 24's prof24.py, unchanged but for this name) ACT0 ACTP EFF0 EFFP TREE HOME — S11.57 in full (BLUE-24, RED #315): every profile Maven lists as active, with and without -P,
each help run's BUILD word, the effective POM's ACTIVE model (outside <profiles>) for a fork limit without and with -Pnightly, and the two
absence checks (no .mvn/maven.config in the tree, no settings.xml in the run's user home). Prints two lines; never a limit's value."""
import sys, re, os
def names(log):
    s = open(log, encoding="utf-8", errors="replace").read()
    m = re.search(r"profiles are active:(.*?)(?:\[INFO\] -{8,}|BUILD (?:SUCCESS|FAILURE))", s, re.S)
    got = re.findall(r"^(?:\[INFO\])?\s+-\s+(\S+) \(source:", m.group(1), re.M) if m else []
    b = re.findall(r"BUILD (SUCCESS|FAILURE)", s)
    return got, (b[-1] if b else "no BUILD line")
def limit(eff):
    s = open(eff, encoding="utf-8", errors="replace").read()
    act = re.sub(r"<profiles>.*?</profiles>", "", s, flags=re.S)
    return "set" if re.search(r"<(?:surefire\.timeout|forkedProcessTimeoutInSeconds)>\s*\d+\s*<", act) else "none"
n0, b0 = names(sys.argv[1]); nP, bP = names(sys.argv[2])
ok = sum(1 for b in (b0, bP) if b == "SUCCESS")
print(f"active profiles without -P: [{', '.join(n0)}] · with -Pnightly: [{', '.join(nP)}] · help runs BUILD SUCCESS {ok} of 2")
tree, home = sys.argv[5], sys.argv[6]
print(f"effective POM, active model: a fork limit without -P: {limit(sys.argv[3])} · with -Pnightly: {limit(sys.argv[4])} · "
      f".mvn/maven.config in the tree: {'present' if os.path.exists(os.path.join(tree, '.mvn', 'maven.config')) else 'absent'} · "
      f"settings.xml in the run's user home: {'present' if os.path.exists(os.path.join(home, '.m2', 'settings.xml')) else 'absent'}")
