"""chk32.py — c10-unit32's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk32.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
Every check reads a line the capture printed, inside the BLOCK it names (from its "-- <head>" line to the next "-- " / "== " line);
no check is wider than its wording. (Twin of c10-unit31/harness/chk31.py; scan has its own check, unit 30's open row.)"""
import re, sys

B = "/api/v1/customers/"
FIRST = r"first line: day,customer,meals,price per meal,amount>"
M626 = r"200 · <626 bytes; " + FIRST
R595 = r"200 · <595 bytes; " + FIRST
def f403(p): return r"403 · \{\"status\":403,\"error\":\"Forbidden\",\"path\":\"" + re.escape(p) + r"\"\}"
def f404(n): return r"404 · \{\"detail\":\"no customer named " + n + r"\",\"status\":404,\"title\":\"Customer not found\",\"type\":\"tag:tiffinbox\.example,2026:customer-not-found\",\"name\":\"" + n + r"\"\}"
def g(path, who): return r"^GET " + re.escape(path) + " as " + who + " -> "
SIGNED = re.escape(B + "Meera/bill/signed?expires=<masked>&sig=<masked>")
ONE = r"\n   counted: statements 1 \| 1x select app_user · owns\(\) calls so far \d+"
TWO_Q = r"\n   counted: statements 2 \| 1x select app_user \| 1x select app_user\+customer · owns\(\) calls so far \d+"
CHECKS = {
  "build": [
    ("after/ builds offline, Downloading 0", None, r"^build after: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("before/ builds offline, Downloading 0", None, r"^build before: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the ways tree builds", None, r"^build ways: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the edit set is three files, nothing removed", None, r"^before -> after \(diff -ruN\): files 3 · removed lines \(\^-\[\^-\]\): 0$"),
    ("the files: README, TiffinBoxSecurity, OwnershipTest", None,
     r"^the files: README\.md tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity\.java tiffinbox-web/src/test/java/com/tiffinbox/web/OwnershipTest\.java · added lines"),
    ("the rule sits after the owner line and before the catch-all", None, r"^the rule line's place: :(\d+) revenue :(\d+) bill\" :(\d+) anyRequest$"),
    ("no rule names the signed download; CustomerBills stays final and unchanged", None, r"^rules naming the signed download in after/: 0 · CustomerBills in after/: :\d+ final class CustomerBills \{ · CustomerBills before/ = after/: yes$"),
    ("the signed route's purpose read in CustomerBills: a presigned URL", None, r"^the signed route's purpose, read in CustomerBills\.java: .* :60 '…this is the pattern a presigned URL follows"),
    ("the 404 is TiffinBoxErrors' (CustomerNotFound handler)", None, r"^the 404's writer: TiffinBoxErrors\.java :\d+ static final URI CUSTOMER_NOT_FOUND = .* \| :\d+ @ExceptionHandler\(CustomerNotFound\.class\) · CustomerNotFound\.java :\d+ super\(\"no customer named \" \+ name\);$"),
    ("12 final controllers, none annotated", None, r"^final classes among the web module's controllers .*: 12 · annotated among them: 0$"),
    ("the declared service is a non-final static class with the two annotations", None, r"^the ways tree's declared service: :\d+ static class BillAccess \{ \| :\d+ @PreAuthorize\(\"#name == authentication\.name or hasAuthority\('OWNER'\)\"\) \| :\d+ @PreAuthorize\(\"@ev32Owners\.owns\(authentication, #name\)\"\)$"),
    ("the dependency set is unchanged; no spring-security-data", None, r"^web jar BOOT-INF/lib entries before/ (\d+) after/ \1 · lib names equal: yes · spring-security-data in the web jar: 0$"),
  ],
  "core": [
    ("Bx: 29 filters", "-- Bx", r"^  chain \[any request\]: 29 filters$"),
    ("Bx hook: Ravi gets Meera's bill, 626 bytes, CSV first line", "-- Bx", g(B + "Meera/bill", "Ravi") + M626 + "$"),
    ("Bx: Ravi's own bill beside it, 595 bytes", "-- Bx", g(B + "Ravi/bill", "Ravi") + R595 + "$"),
    ("Bx: Ravi mints a link to Meera's bill (200, masked)", "-- Bx", g(B + "Meera/bill-link", "Ravi") + r"200 · \{\"href\":\"" + SIGNED + r"\"\}$"),
    ("Aa O: Ravi refused Meera's bill (Boot's 403 body)", "-- Aa", g(B + "Meera/bill", "Ravi") + f403(B + "Meera/bill") + "$"),
    ("Aa O: Ravi's own bill 200", "-- Aa", g(B + "Ravi/bill", "Ravi") + R595 + "$"),
    ("Aa O: Asha (owner) gets Meera's bill 200", "-- Aa", g(B + "Meera/bill", "Asha") + M626 + "$"),
    ("Aa O: Ravi refused Meera's bill-link", "-- Aa", g(B + "Meera/bill-link", "Ravi") + f403(B + "Meera/bill-link") + "$"),
    ("Aa: the link Asha minted for Meera opens for Ravi (not ruled per name)", "-- Aa", r"opened by Ravi \(the signed download is not ruled per name\):\n" + r"^GET " + SIGNED + " as Ravi -> " + M626 + "$"),
    ("Aa: a link with its name changed is refused in TiffinBox's words", "-- Aa", r"^GET " + SIGNED + r" as Ravi -> 403 · \{\"detail\":\"the signature does not match this link\",\"status\":403,\"title\":\"Link signature invalid\",\"type\":\"tag:tiffinbox\.example,2026:link-signature-invalid\"\}$"),
    ("Aa: way 1 answers 403 for a name nobody has (before the handler); Asha gets TiffinBox's 404", "-- Aa", g(B + "Zed/bill", "Ravi") + f403(B + "Zed/bill") + "\n" + g(B + "Zed/bill", "Asha") + f404("Zed") + "$"),
    ("Aa: no one signed in is sent to the sign-in page", "-- Aa", g(B + "Meera/bill", "-") + r"302 · Location: http://<host>/login · "),
    ("Aa: 3 refusals, each Spring Security's AccessDeniedHandlerImpl DEBUG line", "-- Aa", r"^    3 org\.springframework\.security\.web\.access\.AccessDeniedHandlerImpl : Responding with 403 status code$"),
    ("W: the counter is named (a datasource proxy)", "-- W", r"^  counter: a datasource proxy \(harness/Ev32Sql\.java"),
    ("W none: Ravi gets Meera's bill; the sign-in's one statement", "-- W", r"^ way none:\n" + g(B + "Meera/bill", "Ravi") + M626 + ONE + "$"),
    ("W 1: Ravi refused (403), one statement (the sign-in)", "-- W", r"^ way 1:\n" + g(B + "Meera/bill", "Ravi") + f403(B + "Meera/bill") + ONE + "$"),
    ("W 2a: Ravi refused (403), one statement", "-- W", r"^ way 2a:\n" + g(B + "Meera/bill", "Ravi") + f403(B + "Meera/bill") + ONE + "$"),
    ("W 2b: Ravi refused (403), two statements, owns() called", "-- W", r"^ way 2b:\n" + g(B + "Meera/bill", "Ravi") + f403(B + "Meera/bill") + r"\n   counted: statements 2 \| 1x select app_user \| 1x select app_user\+customer · owns\(\) calls so far 1$"),
    ("W 2b: Asha passes with one statement (owner branch, no query)", "-- W", r"owns\(\) calls so far 2\n" + g(B + "Meera/bill", "Asha") + M626 + r"\n   counted: statements 1 \| 1x select app_user · owns\(\) calls so far 3$"),
    ("W 3: Ravi gets TiffinBox's 404 for Meera, two statements", "-- W", r"^ way 3:\n" + g(B + "Meera/bill", "Ravi") + f404("Meera") + TWO_Q + "$"),
    ("W 3: Asha (owner branch) gets Meera's bill", "-- W", r"^ way 3:\n(?:.*\n){4}" + g(B + "Meera/bill", "Asha") + M626 + "$"),
    ("W 3w (wrong solution): Asha gets 404 for Meera", "-- W", r"^ way 3w:\n(?:.*\n){4}" + g(B + "Meera/bill", "Asha") + f404("Meera") + TWO_Q + "$"),
    ("W 3w: Ravi still gets his own bill", "-- W", r"^ way 3w:\n(?:.*\n){2}" + g(B + "Ravi/bill", "Ravi") + R595 + "$"),
    ("RN: the PATCH without the token is refused", "-- RN", r"^ the PATCH without the token \(the same session\):\nPATCH " + re.escape(B + "Ravi") + r" as jar -> " + f403(B + "Ravi") + "$"),
    ("RN: the PATCH with the session's token renames Ravi to Ravindra", "-- RN", r"^ the PATCH with the token in X-CSRF-TOKEN .*\nPATCH " + re.escape(B + "Ravi") + r" as jar -> 200 · \{\"name\":\"Ravindra\","),
    ("RN after: ways 1 / 2a refuse Ravi his renamed row", "-- RN", r"^ way 1: " + g(B + "Ravindra/bill", "Ravi")[1:] + f403(B + "Ravindra/bill") + "\n way 2a: " + g(B + "Ravindra/bill", "Ravi")[1:] + f403(B + "Ravindra/bill") + "$"),
    ("RN after: ways 2b / 3 follow the row to Ravindra", "-- RN", r"^ way 2b: " + g(B + "Ravindra/bill", "Ravi")[1:] + r"200 · <\d+ bytes; " + FIRST + "\n way 3: " + g(B + "Ravindra/bill", "Ravi")[1:] + r"200 · <\d+ bytes; " + FIRST + "$"),
    ("S10.2: 29 filters before and after", "-- Bx", None),
    ("S10.2: the chain line byte-equal before / after", "-- S10.2", r"^  chain line byte-equal before / after: yes$"),
    ("S10.2: warnings equal by text", "-- S10.2", r"^  Bx vs Aa WARN / ERROR lines by text \(full logger names\): lines (\d+) vs \1 · differing lines 0$"),
    ("S10.2: no warning from a Spring Security logger (after 0, before 0)", "-- S10.2", r"^  of them from a logger under org\.springframework\.security \(full name\): 0 \(Bx: 0\)$"),
  ],
  "exercise": [
    ("broken FAIL under bash (Ravi gets Meera's bill)", None, r"^bash broken: rc 1 · FAIL \( Ravi -> Meera 200 · Asha -> Meera 200, first line ok · Ravi -> Ravi 200, first line ok \)$"),
    ("broken FAIL under zsh -f", None, r"^zsh broken: rc 1 · FAIL \( Ravi -> Meera 200 · Asha -> Meera 200, first line ok · Ravi -> Ravi 200, first line ok \)$"),
    ("solution PASS under bash", None, r"^bash solution: rc 0 · PASS \( Ravi -> Meera 403 · Asha -> Meera 200, first line ok · Ravi -> Ravi 200, first line ok \)$"),
    ("solution PASS under zsh -f", None, r"^zsh solution: rc 0 · PASS \( Ravi -> Meera 403 · Asha -> Meera 200, first line ok · Ravi -> Ravi 200, first line ok \)$"),
    ("refused: fails by behaviour (Asha 404), then named, under bash", None, r"^bash refused: rc 1 · FAIL \( Ravi -> Meera 404 · Asha -> Meera 404, no customer named Meera · Ravi -> Ravi 200, first line ok \) ; REFUSED BY NAME: way 3's scoped query without an owner branch - Asha's answer: 404 no customer named Meera$"),
    ("refused: fails by behaviour (Asha 404), then named, under zsh -f", None, r"^zsh refused: rc 1 · FAIL \( Ravi -> Meera 404 · Asha -> Meera 404, no customer named Meera · Ravi -> Ravi 200, first line ok \) ; REFUSED BY NAME: way 3's scoped query without an owner branch - Asha's answer: 404 no customer named Meera$"),
    ("broken is NOT named as the wrong solution", None, None),
  ],
  "scan": [
    ("every scan count reads 0 for the four files", None, None),
  ],
}

def block(t, head):
    if head is None: return t
    m = re.search(r"^" + re.escape(head) + r".*\n((?:(?!-- |== ).*\n?)*)", t, re.M)
    return m.group(0) if m else ""

def run(name, t):
    out = []
    for label, head, pat in CHECKS[name]:
        b = block(t, head)
        if label == "S10.2: 29 filters before and after":
            ok = len(re.findall(r"^  Bx up on 21714\n  chain \[[^]]*\]: 29 filters$", t, re.M)) == 1 and len(re.findall(r"^  Aa up on 21715\n  chain \[[^]]*\]: 29 filters$", t, re.M)) == 1
        elif label == "broken is NOT named as the wrong solution":
            ok = re.search(r"^(bash|zsh) broken: ", t, re.M) is not None and re.search(r"^(bash|zsh) broken: .*REFUSED BY NAME", t, re.M) is None
        elif label == "every scan count reads 0 for the four files":
            rows = re.findall(r"^  (\.r-build\.out|\.r-core\.out|\.r-exercise\.out|README\.md): (.*)$", t, re.M)
            ok = len(rows) == 4 and all(re.findall(r"\d+", r[1]) and set(re.findall(r" (\d+)(?: ·|$)", r[1])) == {"0"} for r in rows)
        else:
            ok = re.search(pat, b, re.M) is not None
        out.append((label, ok))
    return out

SPECIAL = {"S10.2: 29 filters before and after": ("  Bx up on 21714\n  chain", "  Bx up on 21714\n  chain28"),
           "broken is NOT named as the wrong solution": ("\nbash broken: rc 1 · FAIL", "\nbash broken: rc 1 · REFUSED BY NAME FAIL"),
           "every scan count reads 0 for the four files": ("  README.md: 40+ URL-safe run 0", "  README.md: 40+ URL-safe run 1")}

def plant(name, label, t):
    if label in SPECIAL:
        a, b = SPECIAL[label]; return t.replace(a, b, 1)
    pat = [p for l, h, p in CHECKS[name] if l == label][0]
    def f(m):
        s = m.group(0); i = len(s) - 1
        while i > 0 and not s[i].isalpha(): i -= 1   # change the last LETTER of the match (every match; a digit can still match \d+)
        return s[:i] + ("7" if s[i] != "7" else "8") + s[i + 1:]
    return re.sub(pat, f, t, flags=re.M)

def main(d):
    bad = 0; n = 0; green = 0; red = 0; plants = 0
    for name in CHECKS:
        t = open(f"{d}/.r-{name}.out").read()
        for label, ok in run(name, t):
            n += 1; green += ok; print(f"{'ok ' if ok else 'RED'} {name}: {label}"); bad += not ok
        for label, _h, _p in CHECKS[name]:
            plants += 1
            if dict(run(name, plant(name, label, t)))[label]: print(f"PLANT MISSED {name}: {label}"); bad += 1
            else: red += 1
    print(f"chk32: {n} checks · green {green} · plants red on their own check {red} of {plants}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
