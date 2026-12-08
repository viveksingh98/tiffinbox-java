"""mkw.py — EV32 harness: make the ways tree from a copy of after/ (never shipped). usage: mkw.py TREE HARNESS_DIR
Two one-line edits, each asserted to match once, plus two harness files copied in:
  CustomerBills.java     customer(name) asks Ev32Ways.Dispatch (the X-Ev32-Way header picks the way; none = the anchor's own line)
  TiffinBoxSecurity.java the shipped rule's manager wrapped: billOwner() applies only when X-Ev32-Way is 1 (else: signed in, as the catch-all)
  + Ev32Ways.java (the ways, the declared non-final service BillAccess) + Ev32Sql.java (a datasource proxy counting statements, GET /ev32/last)"""
import shutil, sys

tree, h = sys.argv[1:3]
web = f"{tree}/tiffinbox-web/src/main/java/com/tiffinbox/web"

def edit(name, old, new):
    f = f"{web}/{name}"; s = open(f).read(); assert s.count(old) == 1, (name, old); open(f, "w").write(s.replace(old, new))

edit("CustomerBills.java", "        return customers.findByName(name).orElseThrow(() -> new CustomerNotFound(name));\n    }\n",
     "        return ev32.customer(name); // EV32 HARNESS: the way is the request's X-Ev32-Way header (none = the anchor's own line)\n"
     "    }\n\n    @org.springframework.beans.factory.annotation.Autowired\n    private Ev32Ways.Dispatch ev32; // EV32 HARNESS, never shipped\n")
edit("TiffinBoxSecurity.java", ".access(billOwner())", ".access(Ev32Ways.rule(billOwner()))")
for f in ("Ev32Ways.java", "Ev32Sql.java"):
    shutil.copy(f"{h}/{f}", f"{web}/{f}")
print("mkw: 2 edits + 2 files")
