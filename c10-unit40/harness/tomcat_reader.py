#!/usr/bin/env python3
"""Tomcat 11 security page reader (boundary 2026-11-30): every "Affects:" range on https://tomcat.apache.org/security-11.html compared with
a Tomcat version. Usage: python3 -I tomcat_reader.py PAGE VERSION [VERSION ...]. Prints the newest "Fixed in" heading and each entry whose
range covers the version (with its CVE ids). Exit 0 always (a reader, not a gate); the verdict is printed."""
import html, re, sys


def vk(v):
    m = re.match(r"(\d+)\.(\d+)\.(\d+)(?:-M(\d+))?", v)
    a, b, c, mm = m.groups()
    return (int(a), int(b), int(c), int(mm) if mm else 10**6)


def main(page, versions):
    t = open(page, encoding="utf-8", errors="replace").read()
    heads = [(m.start(), html.unescape(re.sub("<[^>]+>", "", m.group(1))).strip())
             for m in re.finditer(r'<h3[^>]*id="Fixed_in_Apache_Tomcat_[^"]*"[^>]*>(.*?)</h3>', t, re.S)]
    print(f"page {page.rsplit('/', 1)[-1]}: {len(heads)} 'Fixed in' sections; newest: {heads[0][1] if heads else '?'}")
    affects = list(re.finditer(r"Affects:\s*([0-9][0-9.]*(?:-M\d+)?)\s*to\s*([0-9][0-9.]*(?:-M\d+)?)", html.unescape(re.sub("<[^>]+>", " ", t))))
    plain = html.unescape(re.sub("<[^>]+>", " ", t))
    print(f"'Affects: X to Y' ranges on the page: {len(affects)}")
    for v in versions:
        hits = []
        for m in affects:
            lo, hi = m.group(1), m.group(2)
            if vk(lo) <= vk(v) <= vk(hi):
                ctx = plain[max(0, m.start() - 900):m.start()]
                cves = re.findall(r"CVE-\d{4}-\d+", ctx)
                hits.append(f"{cves[-1] if cves else '?'} (affects {lo} to {hi})")
        print(f"Tomcat {v}: {len(hits)} range(s) cover it" + (": " + "; ".join(hits) if hits else ""))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
