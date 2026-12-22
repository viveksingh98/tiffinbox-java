"""plantsite21.py TREE PLANT... - Course 11 unit 21 (EV21-FIX 2026-12-22, RED #624): is the planted write in the classes ArchUnit reads? For each plant: is
its class in the BUILT main classes of the web module (target/classes), and does its bytecode hold the planted call (javap)? One line; an
unplanted tree prints "not in the built classes". --count prints only how many of the named plants are there with their call."""
import sys, os, re, subprocess
T = sys.argv[1]; names = [a for a in sys.argv[2:] if a != "--count"]; n = 0
CALL = {"QuickAdd": "CustomerEntityRepository.save", "ReferenceAdd": "CrudRepository.save", "WiderTypeAdd": "CrudRepository.save", "ClearOut": "CustomerEntityRepository.deleteAllInBatch",
        "FlushNow": "CustomerEntityRepository.flush", "PausesSaves": "CustomerEntityRepository.save", "QuickAddThrough": "CustomerRepository.add", "JdbcAdd": "JdbcTemplate.update",
        "EntityManagerAdd": "EntityManager.persist", "DirtyChange": "CustomerEntity.setMealsPerDay", "DishReference": "CrudRepository.save"}
for p in names:
    c = "Pauses" if p == "PausesSaves" else p; f = os.path.join(T, "tiffinbox-web/target/classes/com/tiffinbox/web", c + ".class"); hit = False
    if os.path.isfile(f):
        t = subprocess.run(["javap", "-v", "-p", f], capture_output=True, text=True).stdout
        hit = re.search(r"(invoke\w+ .*// (Interface)?Method |REF_invoke\w+ )\S*/" + re.escape(CALL[p]) + ":", t) is not None
    n += hit
    if "--count" not in sys.argv: print(f"  the plant: {c}.class " + (f"in the built classes, its bytecode {'holds' if hit else 'does NOT hold'} a call of {CALL[p]}" if os.path.isfile(f) else "not in the built classes"))
if "--count" in sys.argv: print(n)
