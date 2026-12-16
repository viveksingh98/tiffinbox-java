"""cls24.py TREE QT — S11.55 (BLUE-24, RED #316): the CLASS LIST of each execution of tiffinbox-web on a live tree (the report files' names,
sorted), its md5 (first 8), compared with before/'s, recorded as arm B0 in harness/record/qT.tsv. One line."""
import sys, os, glob, hashlib, re
tree, qt = sys.argv[1], sys.argv[2]
def md(d):
    fs = sorted(re.sub(r"^TEST-|\.xml$", "", os.path.basename(f)) for f in glob.glob(os.path.join(tree, "tiffinbox-web", "target", d, "TEST-*.xml")))
    return hashlib.md5(("\n".join(fs) + "\n").encode()).hexdigest()[:8], len(fs)
b0 = next(l for l in open(qt, encoding="utf-8") if l.startswith("B0\t"))
rb = dict(re.findall(r"web (surefire-reports(?:-it)?) \d+/\d+ failures \d+ errors \d+ classes-md5 ([0-9a-f]{8})", b0))
(a1, n1), (a2, n2) = md("surefire-reports"), md("surefire-reports-it")
print(f"class lists (tiffinbox-web): default-test {n1} classes md5 {a1} · container-tests {n2} classes md5 {a2} · "
      f"equal to before/'s (recorded B0): {'yes' if (a1, a2) == (rb.get('surefire-reports'), rb.get('surefire-reports-it')) else 'no'}")
