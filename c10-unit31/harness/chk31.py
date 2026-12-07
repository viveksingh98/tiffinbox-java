"""chk31.py — c10-unit31's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk31.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
Every check reads a line the capture printed, inside the BLOCK it names (from its "-- <head>" line to the next "-- " / "== " line);
no check is wider than its wording. (Twin of c10-unit30/harness/chk30.py.)"""
import re, sys

FOUR = r"\[Meera, Priya, Ravi, Sunil\]"
DASH4 = r"\{\"customers\":4,\"monthRevenue\":24300,\"pausedDays\":5,\"names\":\[\"Meera\",\"Priya\",\"Ravi\",\"Sunil\"\]\}"
DASH1 = r"\{\"customers\":1,\"monthRevenue\":24300,\"pausedDays\":5,\"names\":\[\"Ravi\"\]\}"
E500 = r"\{\"status\":500,\"error\":\"Internal Server Error\",\"path\":\"/probe/s31/visible\"\}"
NOARG = r"java\.lang\.IllegalStateException: Unable to determine the method argument for filtering\. Specify the filter target\."
WEB = r"tiffinbox-web/src/(?:main|test)/java/com/tiffinbox/web/"
# (label, block head or None for the whole capture, pattern)
CHECKS = {
  "build": [
    ("after/ builds offline, Downloading 0", None, r"^build after: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("before/ builds offline, Downloading 0", None, r"^build before: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the harness tree builds", None, r"^build harness: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the route tree with the shipped file builds", None, r"^build route-shipped: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the route tree with the hook's plant builds", None, r"^build route-plant: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the route tree with the wrong solution builds", None, r"^build route-wrong: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the edit set is four files, nothing removed", None, r"^before -> after \(diff -ruN\): files 4 · removed lines \(\^-\[\^-\]\): 0$"),
    ("the files: README, CustomerDirectory, MethodSecurityTest, TiffinBoxSecurity", None,
     r"^the files: README\.md tiffinbox-web/src/main/java/com/tiffinbox/web/CustomerDirectory\.java tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity\.java tiffinbox-web/src/test/java/com/tiffinbox/web/MethodSecurityTest\.java · added lines"),
    ("@EnableMethodSecurity once in after/ (TiffinBoxSecurity), none in before/", None, r"^@EnableMethodSecurity in after/'s main sources: TiffinBoxSecurity\.java:\d+ · in before/'s: 0$"),
    ("ONE method-security annotation in after/: the @PostFilter in CustomerDirectory; none in before/", None,
     r"^method-security annotations in after/'s main sources \(@PreAuthorize @PostAuthorize @PreFilter @PostFilter @Secured @RolesAllowed\): CustomerDirectory\.java:\d+ @PostFilter\(\"filterObject\.name\(\) == authentication\.name or hasAuthority\('OWNER'\)\"\) · in before/'s: 0$"),
    ("the annotated method's class is public, not final", None, r"^the annotated method's class declaration: :\d+ public class CustomerDirectory \{ · "),
    ("the annotated method returns a copy", None, r" · its return line: :\d+ return new ArrayList<>\(customers\.findAll\(\)\);$"),
    ("12 final controllers, none annotated", None, r"^final classes among the web module's controllers .*: 12 · annotated among them: 0$"),
    ("findAll() is @Cacheable(\"customers\")", None, r"^the shared cache: CustomerRepository\.findAll\(\) in after/: :\d+ +@Cacheable\(cacheNames = \"customers\", sync = true\) :\d+ public List<Customer> findAll\(\)"),
    ("the dependency set is unchanged (lib names equal)", None, r"^web jar md5 before/ = after/: no · BOOT-INF/lib entries before/ (\d+) after/ \1 · lib names equal: yes$"),
    ("read off the jar: PreFilterAuthorizationMethodInterceptor holds the no-argument refusal", None,
     r"^  read off the jar \(spring-security-core-7\.1\.3\.jar, org/springframework/security/authorization/method/PreFilterAuthorizationMethodInterceptor\.class\).*\n(?:    .*\n)*?    .?Unable to determine the method argument for filtering\. Specify the filter target\.$"),
  ],
  "core": [
    ("GG: 29 filters", "-- GG", r"^  chain \[any request\]: 29 filters$"),
    ("G2: Asha sees four through the copy", "-- GG", r"^ G2 control first.*\nGET /probe/s5a/all-copy as Asha -> 200 · all-copy " + FOUR + "$"),
    ("G2: Ravi sees himself through the copy", "-- GG", r"^GET /probe/s5a/all-copy as Ravi -> 200 · all-copy \[Ravi\]$"),
    ("G2: Asha still sees four after Ravi", "-- GG", r"^GET /probe/s5a/all-copy as Ravi -> 200 .*\nGET /probe/s5a/all-copy as Asha -> 200 · all-copy " + FOUR + "\nGET /dashboard as Asha -> 200 · " + DASH4 + "$"),
    ("@PostAuthorize: counter 0, then 403, then 1", "-- GG", r"^GET /probe/s5a/post-calls as Ravi -> 200 · post-calls 0\nGET /probe/s5a/post/Meera as Ravi -> 403 · \{\"status\":403,\"error\":\"Forbidden\",\"path\":\"/probe/s5a/post/Meera\"\}\nGET /probe/s5a/post-calls as Ravi -> 200 · post-calls 1$"),
    ("G: Asha's dashboard reads four before Ravi's call", "-- GG", r"^ G the plant.*\nGET /probe/s5a/all as Asha -> 200 · all " + FOUR + "\nGET /dashboard as Asha -> 200 · " + DASH4 + "$"),
    ("G: after Ravi's call Asha's list is [Ravi] and her dashboard reads one", "-- GG", r"^GET /probe/s5a/all as Ravi -> 200 · all \[Ravi\]\nGET /probe/s5a/all as Asha -> 200 · all \[Ravi\]\nGET /dashboard as Asha -> 200 · " + DASH1 + "$"),
    ("G: the run is not void", "-- GG", r"^  G void check \(Asha's rows after Ravi's call must read one customer\): not void$"),
    ("S (shipped): Ravi sees himself", "-- S tr", r"^GET /probe/s31/visible as Ravi -> 200 · visible \[Ravi\]$"),
    ("S (shipped): after Ravi, Asha sees four and her dashboard reads four", "-- S tr", r"^GET /probe/s31/visible as Ravi -> 200 .*\nGET /probe/s31/visible as Asha -> 200 · visible " + FOUR + "\nGET /dashboard as Asha -> 200 · " + DASH4 + "$"),
    ("Sb (the hook's plant): the file differs from after/'s by the return line only", "-- Sb tr", r"^  the file vs after/'s \(lines starting < or >\): < return new ArrayList<>\(customers\.findAll\(\)\); \| > return customers\.findAll\(\);$"),
    ("Sb: Asha's dashboard reads four before Ravi's call", "-- Sb tr", r"^GET /probe/s31/visible as Asha -> 200 · visible " + FOUR + "\nGET /dashboard as Asha -> 200 · " + DASH4 + "$"),
    ("Sb: after Ravi's call Asha's list is [Ravi] and her dashboard reads one", "-- Sb tr", r"^GET /probe/s31/visible as Ravi -> 200 · visible \[Ravi\]\nGET /probe/s31/visible as Asha -> 200 · visible \[Ravi\]\nGET /dashboard as Asha -> 200 · " + DASH1 + "$"),
    ("Sw (wrong solution): the start does not stop", "-- Sw tr", r"^  Sw up on 21703$"),
    ("Sw: every call to the method answers 500 with Boot's body", "-- Sw tr", r"^GET /probe/s31/visible as Asha -> 500 · " + E500 + "\nGET /dashboard as Asha -> 200 · " + DASH4 + "\nGET /probe/s31/visible as Ravi -> 500 · " + E500 + "\nGET /probe/s31/visible as Asha -> 500 · " + E500 + "$"),
    ("Sw: the exception is Spring Security's no-argument refusal", "-- Sw tr", r"^    " + NOARG + "$"),
    ("Sw: Asha's dashboard keeps four", "-- Sw tr", r"^GET /probe/s31/visible as Asha -> 500 .*\nGET /dashboard as Asha -> 200 · " + DASH4 + "\n  Sw's log"),
    ("S10.2: 29 filters before and after", "-- S10.2", None),
    ("S10.2: the chain line byte-equal before / after", "-- S10.2", r"^  chain line byte-equal before / after: yes$"),
    ("S10.2: warnings equal by text", "-- S10.2", r"^  Bx vs Aa WARN / ERROR lines by text \(full logger names\): lines (\d+) vs \1 · differing lines 0$"),
    ("S10.2: no warning from a Spring Security logger (after 0, before 0)", "-- S10.2", r"^  of them from a logger under org\.springframework\.security \(full name\): 0 \(Bx: 0\)$"),
  ],
  "exercise": [
    ("broken FAIL under bash (dashboard reads one)", None, r"^bash broken: rc 1 · FAIL \( Ravi's list \[Ravi\] \(200\) · Asha's list \[Ravi\] \(200\) · Asha's dashboard customers 1 \)$"),
    ("broken FAIL under zsh -f (dashboard reads one)", None, r"^zsh broken: rc 1 · FAIL \( Ravi's list \[Ravi\] \(200\) · Asha's list \[Ravi\] \(200\) · Asha's dashboard customers 1 \)$"),
    ("solution PASS under bash", None, r"^bash solution: rc 0 · PASS \( Ravi's list \[Ravi\] \(200\) · Asha's list " + FOUR + r" \(200\) · Asha's dashboard customers 4 \)$"),
    ("solution PASS under zsh -f", None, r"^zsh solution: rc 0 · PASS \( Ravi's list \[Ravi\] \(200\) · Asha's list " + FOUR + r" \(200\) · Asha's dashboard customers 4 \)$"),
    ("refused: fails by behaviour (500), then named, under bash", None, r"^bash refused: rc 1 · FAIL \( Ravi's list none \(500\) · Asha's list none \(500\) · Asha's dashboard customers 4 \) ; REFUSED BY NAME: @PreFilter - the call failed with: " + NOARG + "$"),
    ("refused: fails by behaviour (500), then named, under zsh -f", None, r"^zsh refused: rc 1 · FAIL \( Ravi's list none \(500\) · Asha's list none \(500\) · Asha's dashboard customers 4 \) ; REFUSED BY NAME: @PreFilter - the call failed with: " + NOARG + "$"),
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
            ok = len(re.findall(r"^  Bx up on 21704\n  chain \[[^]]*\]: 29 filters$", b, re.M)) == 1 and len(re.findall(r"^  Aa up on 21705\n  chain \[[^]]*\]: 29 filters$", b, re.M)) == 1
        elif label == "broken is NOT named as the wrong solution":
            ok = re.search(r"^(bash|zsh) broken: ", t, re.M) is not None and re.search(r"^(bash|zsh) broken: .*REFUSED BY NAME", t, re.M) is None
        elif label == "every scan count reads 0 for the four files":
            rows = re.findall(r"^  (\.r-build\.out|\.r-core\.out|\.r-exercise\.out|README\.md): (.*)$", t, re.M)
            ok = len(rows) == 4 and all(re.findall(r"\d+", r[1]) and set(re.findall(r" (\d+)(?: ·|$)", r[1])) == {"0"} for r in rows)
        else:
            ok = re.search(pat, b, re.M) is not None
        out.append((label, ok))
    return out

SPECIAL = {"S10.2: 29 filters before and after": ("  Bx up on 21704\n  chain", "  Bx up on 21704\n  chain28"),
           "broken is NOT named as the wrong solution": ("\nbash broken: rc 1 · FAIL", "\nbash broken: rc 1 · REFUSED BY NAME FAIL"),
           "every scan count reads 0 for the four files": ("  README.md: 40+ URL-safe run 0", "  README.md: 40+ URL-safe run 1")}

def plant(name, label, t):
    if label in SPECIAL:
        a, b = SPECIAL[label]; return t.replace(a, b, 1)
    pat = [p for l, h, p in CHECKS[name] if l == label][0]
    def f(m):
        s = m.group(0); i = len(s) - 1
        while i > 0 and not s[i].isalnum(): i -= 1   # change the last letter or digit of the match (every match)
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
    print(f"chk31: {n} checks · green {green} · plants red on their own check {red} of {plants}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
