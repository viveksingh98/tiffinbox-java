#!/usr/bin/env python3
"""dur17.py comments|code|text FILE... - Course 11's duration-word gate (testing-spring-apps/_builders/dur11.py, loaded read-only; C11_BUILDERS moves
it) over Java sources split into COMMENT lines (Javadoc / // - student-facing prose: must be 0) and CODE lines (a harness literal such as atMost(…),
Duration.ofSeconds(…) or java.time.Instant: counted and listed as file:line, masked on any panel), or over every line of a TEXT file (README,
QUESTION, SOLUTION: must be 0). Prints the count, then the hits as 'file:line [words]' (never more of the line)."""
import os, re, sys, types
B = os.environ.get("C11_BUILDERS", "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders")
src = open(os.path.join(B, "dur11.py")).read()
m = types.ModuleType("dur11"); m.__dict__["__file__"] = os.path.join(B, "dur11.py")
if 'if __name__ == "__main__":' in src: src = src[:src.index('if __name__ == "__main__":')]
exec(src, m.__dict__)
mode, files = sys.argv[1], sys.argv[2:]
hits = []
for f in files:
    for i, l in enumerate(open(f, encoding="utf-8", errors="replace"), 1):
        com = re.match(r"\s*(/\*\*|\*|//)", l) is not None
        if (mode == "comments" and not com) or (mode == "code" and com): continue
        w = m.words(l)
        if w: hits.append(f"{os.path.basename(os.path.dirname(f))}/{os.path.basename(f)}:{i}" + ("" if mode == "code" else f" {w}"))
print(f"{len(hits)}" + (" :: " + " ; ".join(hits) if hits else ""))
