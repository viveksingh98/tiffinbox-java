"""reads21.py BUILT_TREE SCRATCH ENGINE_JAR ARCHUNIT_JAR - Course 11 unit 21 (EV21b 2026-12-22). JDK tools only (javap, jdeps), on a built copy of after/:
(1) which methods of CustomerEntityRepository WRITE, derived and never typed: every method of its interface hierarchy (javap); it writes when
    Spring Data's own implementation, SimpleJpaRepository, gives that method a @Transactional of its own without readOnly (the class itself
    is readOnly), or when the interface's default body calls such a method. Then: does (save|delete|flush).* take exactly those names?
(2) who touches CustomerEntityRepository in the web module's main classes: jdeps, and every call site (javap -c -p), read or write.
(3) the class files' major version, ArchUnit's engine registration and id, and the newest version its class-file reader accepts.
Spring's jars are taken out of the built executable jar. Prints one block; read-only outside SCRATCH."""
import sys, os, re, subprocess, zipfile, glob
tree, tmp, ejar, ajar = sys.argv[1:5]; os.makedirs(tmp, exist_ok=True)
z = zipfile.ZipFile(tree + "/tiffinbox-web/target/tiffinbox-web-1.0.0.jar"); jars = []
for n in z.namelist():
    if re.match(r"BOOT-INF/lib/(spring-data-jpa|spring-data-commons|spring-tx|spring-core)-\d", n):
        o = os.path.join(tmp, os.path.basename(n)); open(o, "wb").write(z.read(n)); jars.append(o)
core, web = tree + "/tiffinbox-core/target/classes", tree + "/tiffinbox-web/target/classes"
cp = ":".join([core] + sorted(jars))
def jp(*a, c=cp): return subprocess.run(["javap", "-cp", c, *a], capture_output=True, text=True).stdout
def g(s):
    while re.search(r"<[^<>]*>", s): s = re.sub(r"<[^<>]*>", "", s)
    return s
seen, order, meth = set(), [], []
def walk(c):
    if c in seen: return
    seen.add(c); order.append(c); t = jp("-s", c); cur = None
    for l in t.splitlines():
        m = re.match(r"\s+public (?:abstract |default |static )*(.+)\((.*)\)", g(l))
        if m and ";" in l: cur = m.group(1).split()[-1]
        d = re.match(r"\s+descriptor: (\(.*\))", l)
        if d and cur: meth.append((c, cur, d.group(1))); cur = None
    e = re.search(r"extends (.*?)\s*\{", g(next(l for l in t.splitlines() if " interface " in l)))
    for x in (e.group(1).split(",") if e else []): walk(x.strip())
walk("com.tiffinbox.CustomerEntityRepository")
impl, cur, name = {}, None, None
for l in jp("-v", "-p", "org.springframework.data.jpa.repository.support.SimpleJpaRepository").splitlines():
    if re.match(r"^  [A-Za-z].*\(.*\).*;$", l): name = g(l).split("(")[0].split()[-1]
    d = re.match(r"^    descriptor: (\(.*\))", l)
    if d and name: cur = (name, d.group(1)); impl.setdefault(cur, "read")
    if re.match(r"^\s+org\.springframework\.transaction\.annotation\.Transactional(\(|$)", l): last = cur or "CLASS"; impl[last] = "write"
    if re.match(r"^\s+readOnly=true", l): impl[last] = "read"
    if l == "}": cur, name = "CLASS", None
w = [(c, n, d) for c, n, d in meth if impl.get((n, d)) == "write"]; names = {n for _, n, _ in w}
dflt = []
for c in order:
    cur = None
    for l in jp("-c", c).splitlines():
        m = re.match(r"  public default .*? (\w+)\(", g(l))
        if m: cur = m.group(1)
        elif re.match(r"  public ", l): cur = None
        k = re.search(r"InterfaceMethod (?:[\w/]+\.)?(\w+):", l)
        if cur and k and k.group(1) in names and cur not in names: dflt.append((cur, k.group(1)))
names |= {a for a, _ in dflt}
own = [n for c, n, _ in meth if c == order[0]]
print(f"CustomerEntityRepository extends {len(order) - 1} interfaces of Spring Data; SimpleJpaRepository itself is @Transactional(readOnly = true): {'yes' if impl.get('CLASS') == 'read' else 'no'}")
print(f"write methods, derived ({len(names)} names): {' '.join(sorted(names))}")
print("  through a default body: " + (" · ".join(f"{a} calls {b}" for a, b in dflt) or "none"))
print(f"  its own {len(own)} methods: {' '.join(sorted(own))} · @Modifying among them: {jp('-v', order[0]).count('Modifying')}")
every = {n for _, n, _ in meth}
for rx in ("(save|delete|flush).*", "save.*|delete.*", "save.*"):
    got = {n for n in every if re.fullmatch(rx, n)}
    print(f"names {rx} takes: {len(got)} · equal to the derived names: {'yes' if got == names else 'no'} · write names it misses: {' '.join(sorted(names - got)) or 'none'} · reads it takes: {' '.join(sorted(got - names)) or 'none'}")
cl = lambda r: sorted(glob.glob(r + "/**/*.class", recursive=True))
print(f"main .class files on disk: tiffinbox-core {len(cl(core))} · tiffinbox-web {len(cl(web))} · class-file major versions: {' '.join(str(v) for v in sorted({int.from_bytes(open(f, 'rb').read(8)[6:8], 'big') for f in cl(core) + cl(web)}))}")
dep = subprocess.run(["jdeps", "-verbose:class", "--multi-release", "base", "-cp", core, web], capture_output=True, text=True).stdout
cur = None; who = set()
for l in dep.splitlines():
    m = re.match(r"^   (\S+)\s+->", l) or re.match(r"^   (com\.\S+)", l)
    if m: cur = m.group(1)
    if re.search(r"-> com\.tiffinbox\.CustomerEntityRepository(\s|$)", l): who.add(cur)
sites = []
for f in cl(web):
    for l in jp("-c", "-p", f, c=core).splitlines():
        m = re.search(r"InterfaceMethod com/tiffinbox/CustomerEntityRepository\.(\w+):", l)
        if m: sites.append((os.path.basename(f)[:-6], m.group(1)))
print(f"web classes that depend on CustomerEntityRepository (jdeps): {len(who)}: {' '.join(sorted(who))} · its call sites in web (javap): {len(sites)}: {' '.join(a + ' calls ' + b for a, b in sites)} · of a write method: {sum(b in names for _, b in sites)}")
e = zipfile.ZipFile(ejar); svc = e.read("META-INF/services/org.junit.platform.engine.TestEngine").decode().strip()
uid = re.search(r'UNIQUE_ID = "([^"]+)"', jp("-p", "-constants", svc, c=ejar)); top = [int(x) for x in re.findall(r" V\d+ = (\d+);", jp("-constants", "com.tngtech.archunit.thirdparty.org.objectweb.asm.Opcodes", c=ajar))]
print(f"ArchUnit's JUnit engine: {svc.rsplit('.', 1)[-1]}, registered in its jar's META-INF/services · id {uid.group(1) if uid else '?'} · the newest class-file version its reader names: {max(v for v in top if v < 1000)}")
