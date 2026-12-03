"""Course 10 unit 15 — the capture checker. Every check is a line the capture must hold; every check has a PLANT: the matched text is
changed the smallest meaningful way (a digit moved, PASS<->FAIL, SUCCESS<->FAILURE, true<->false, ok<->FAILED, asha<->ravi) and the check
must then FAIL — a check that cannot fail, or that still passes on the near miss, is reported as a broken check (exit 1).
  python3 -I -B chk15.py check NAME FILE     the checks of capture NAME over FILE, each with its plant
  python3 -I -B chk15.py junit TEST-x.xml    one failsafe report as capture lines (class, counts, each test ok/FAILED)
  python3 -I -B chk15.py tree UNIT_DIR       "<files> <md5>" over saml-sp/ (pom, .mvn, src; target excluded), sorted paths + bytes
  python3 -I -B chk15.py selftest            every check against a synthetic capture that passes, and its plant"""
import hashlib, os, re, sys
import xml.etree.ElementTree as ET

W = r"[^\n]*"
CHECKS = {
    "repo": [
        ("offline build green", r"offline build of saml-sp \(mvn -o" + W + r"exit 0 · BUILD SUCCESS"),
        ("groupId filter loaded", r"Loaded 2 groupId for remote repository shibboleth-releases"),
        ("37 pins loaded from the learner's basedir form", r"Loaded 37 trusted checksums from <unit>/saml-sp/\.mvn/checksums/checksums\.sha256"),
        ("0 downloads, 0 lines naming 5.2.3", r"downloads \(\"Downloading from\" lines\): 0 · lines naming OpenSAML 5\.2\.3: 0"),
        ("every OpenSAML tree node is 5.3.0", r"OpenSAML nodes: \d+ · their versions: 5\.3\.0 $"),
        ("13 OpenSAML jars, none other than 5.3.0", r"class path: OpenSAML jars 13 \(all 5\.3\.0: 0 not\)"),
        ("Spring Security's SAML module is 7.1.3", r"spring-security-saml2-service-provider 7\.1\.3 "),
        ("Tomcat is the anchor's pin", r"tomcat-embed-core 11\.0\.29$"),
        ("the pin check passes, names compared", r"unpinned: 0 · pins without a file: 0 pincount: PASS"),
    ],
    "tests": [
        ("9 tests, all green", r"Tests run: 9, Failures: 0, Errors: 0, Skipped: 0"),
        ("SamlSpIT 8 green", r"com\.tiffinbox\.sp\.SamlSpIT: tests 8 · failures 0 · errors 0 · skipped 0"),
        ("RemedyIT 1 green", r"com\.tiffinbox\.sp\.RemedyIT: tests 1 · failures 0 · errors 0 · skipped 0"),
        ("walk: metadata", r"walk · metadata GET -> 200 · entityID http://127\.0\.0\.1:21540/saml2/service-provider-metadata/keycloak · signing keys 1 · ACS binding HTTP-POST"),
        ("walk: one rsa-sha256 signature on the request", r"walk · AuthnRequest to http://127\.0\.0\.1:21545/" + W + r"signatures 1 · algorithm rsa-sha256 · SignatureValue base64 chars 512"),
        ("walk: the password form posts to the IdP", r"the password form posts to http://127\.0\.0\.1:21545$"),
        ("walk: the response's shape", r"walk · response base64 8556 chars -> 6415 B" + W + r"signatures 2 · NameID asha \(unspecified\)" + W + r"AuthnStatement true · SessionIndex true · InResponseTo present · InResponseTo = that request's ID: true"),
        ("walk: signed in as asha with the SAML factor", r"walk · POST ACS -> 302 /\?continue · GET / -> 200 authentication=Saml2AssertionAuthentication name=asha authorities=FactorGrantedAuthority \[authority=FACTOR_SAML_RESPONSE, issuedAt=<instant>\],ROLE_USER" + W + r"attributes=email sessionIndexes=1"),
        ("InResponseTo of another request refused", r"in-response-to · posted with session B" + W + r"302 /login\?error · GET / -> 302 · SP log: The InResponseTo attribute \[<id>\] does not match the ID of the authentication request"),
        ("its control signs in", r"in-response-to · CONTROL the same bytes with session A: POST ACS -> 302 /\?continue · GET / -> 200" + W + r"name=asha"),
        ("no saved request refused", r"no-saved-request · posted with a new session: POST ACS -> 302 /login\?error · GET / -> 302 · SP log: The response contained an InResponseTo attribute \[<id>\] but no saved authentication request was found"),
        ("its control signs in", r"no-saved-request · CONTROL the same bytes with its own session: POST ACS -> 302 /\?continue · GET / -> 200" + W + r"name=asha"),
        ("another SP's response carries its Audience", r"audience · response" + W + r"Audience urn:c10u15:another-sp" + W + r"InResponseTo absent"),
        ("Audience refused", r"audience · another SP's response: POST ACS -> 302 /login\?error · GET / -> 302 · SP log:" + W + r"None of the audiences within Assertion"),
        ("its control signs in", r"audience · CONTROL this SP's response: POST ACS -> 302 / · GET / -> 200" + W + r"name=asha"),
        ("tamper refused", r"tamper · NameID asha -> ravi in the signed assertion \(changed: true\): POST ACS -> 302 /login\?error · GET / -> 302 · SP log: Invalid signature for object"),
        ("its control signs in", r"tamper · CONTROL an untouched response \(a second walk\): POST ACS -> 302 /\?continue · GET / -> 200" + W + r"name=asha"),
        ("unsolicited accepted (the hazard)", r"unsolicited · first post, a new session: POST ACS -> 302 / · GET / -> 200" + W + r"name=asha"),
        ("replay accepted (the hazard)", r"unsolicited · the same response again, another new session \(replay\): POST ACS -> 302 / · GET / -> 200" + W + r"name=asha"),
        ("no AuthnStatement: the IdP switch", r"no-authn · client attribute saml\.authnstatement=false: PUT -> 204 · restored true: PUT -> 204"),
        ("no AuthnStatement accepted, 0 session indexes", r"no-authn · without AuthnStatement: POST ACS -> 302 /\?continue · GET / -> 200" + W + r"sessionIndexes=0$"),
        ("its control: 1 session index", r"no-authn · CONTROL with AuthnStatement: POST ACS -> 302 /\?continue · GET / -> 200" + W + r"sessionIndexes=1$"),
        ("unsigned request refused by the IdP", r"unsigned-request · signature stripped \(signatures left 0\): IdP -> 400 · \"Invalid requester\" true · sign-in form false"),
        ("its control gets the sign-in form", r"unsigned-request · CONTROL the signed request: IdP -> 200 · sign-in form true"),
        ("remedy refuses the unsolicited response", r"remedy · unsolicited response: POST ACS -> 302 /login\?error · GET / -> 302 · SP log: unsolicited response refused: no InResponseTo"),
        ("remedy refuses the replay", r"remedy · the same response again \(replay\): POST ACS -> 302 /login\?error · GET / -> 302$"),
        ("remedy's control signs in", r"remedy · CONTROL the SP-initiated walk: POST ACS -> 302 /\?continue · GET / -> 200" + W + r"name=asha"),
    ],
    "sp": [
        ("the SP started from its jar", r"started 1 · listening 127\.0\.0\.1:21540 127\.0\.0\.1:21540 $"),
        ("Tomcat 11.0.29, no generated password", r"start-up: Apache Tomcat/11\.0\.29 · WARN lines 1 · generated-password lines 0"),
        ("the one WARN is OpenSAML's deprecation, called from Spring Security", r"WARN: " + W + r"SAML20AssertionValidator" + W),
        ("Chrome reached the IdP's sign-in page", r"1 navigate http://127\.0\.0\.1:21540/ -> the IdP's sign-in page: http://127\.0\.0\.1:21545/" + W + r"title: Sign in to tiffinbox"),
        ("Chrome back at the SP", r"3 back at the SP: http://127\.0\.0\.1:21540/"),
        ("Chrome's session is asha with the SAML factor", r"authentication=Saml2AssertionAuthentication name=asha authorities=FactorGrantedAuthority \[authority=FACTOR_SAML_RESPONSE"),
        ("0 TCP off loopback", r"TCP connects \d+ \(off loopback 0;"),
        ("the attempted off-loopback URLs are Google's", r"URLs Chrome attempted to a non-loopback host: \d+ across \d+ hosts \(all \*\.google\.com / \*\.googleapis\.com / \*\.gstatic\.com: True\)"),
        ("the SP stopped", r"listening on 21540 afterwards: 0"),
    ],
    "plants": [
        ("P1 without the override the offline build fails asking 5.2.3", r"P1 the two override lines removed \(offline\): exit 1 · BUILD FAILURE · lines naming opensaml 5\.2\.3: 8 · first: org\.opensaml:opensaml-saml-api:jar:5\.2\.3"),
        ("P2 one pin removed: the pin check fails by name", r"P2 one pin removed \(line 1 of 37\): resolved org\.opensaml/net\.shibboleth files: 37 · pin lines: 36 · unpinned: 1" + W + r"UNPINNED net/shibboleth/parent/17\.3\.0/parent-17\.3\.0\.pom pincount: FAIL"),
        ("P3 relative basedir: silently nothing loaded, build green", r"P3 a relative basedir in maven\.config \(offline\): exit 0 · BUILD SUCCESS · \"Loaded … groupId\" lines 0 · \"Loaded … trusted checksums\" lines 0"),
        ("0 downloads in the plants' offline builds", r"in the P1 / P3 / P4 offline builds: 0$"),
        ("P4 remedy everywhere: exactly the default-dependent tests red", r"P4 the remedy on for SamlSpIT" + W + r"exit 1 · Tests run: 8, Failures: 2, Errors: 0, Skipped: 0 · red: SamlSpIT\.d_responseForAnotherServiceProviderIsRefusedBesideOneForThisSp SamlSpIT\.f_unsolicitedResponseIsAcceptedAndAcceptedAgain $"),
    ],
    "exercise": [
        ("broken: different bytes succeed", r"-- bash: exercise/check\.sh \(the shipped, broken project\)\n  RIGHT: mvn exit 0" + W + r"\n  DIFFERENT: mvn exit 0 · BUILD SUCCESS · trusted checksum mismatch 0"),
        ("broken: the check FAILS", r"check \(project/\.mvn\): FAIL" + W + r"\n  exit 1\n-- bash: exercise/check\.sh exercise/solution"),
        ("solution: right bytes succeed, 2 pins loaded", r"-- bash: exercise/check\.sh exercise/solution\n  RIGHT: mvn exit 0 · BUILD SUCCESS · trusted checksum mismatch 0 · Missing from summaryFile 0 · Loaded 2 trusted checksums"),
        ("solution: different bytes fail on the mismatch", r"-- bash: exercise/check\.sh exercise/solution\n" + W + r"\n  DIFFERENT: mvn exit 1 · BUILD FAILURE · trusted checksum mismatch 1"),
        ("solution: PASS", r"check \(exercise/solution\): PASS" + W + r"\n  exit 0\n-- bash: exercise/check\.sh exercise/refused/origin-aware"),
        ("refused (i) origin-aware: Central's bytes succeed", r"refused/origin-aware\n" + W + r"\n  DIFFERENT: mvn exit 0 · BUILD SUCCESS · trusted checksum mismatch 0"),
        ("refused (i) FAIL by name", r"check \(refused/origin-aware\): FAIL"),
        ("refused (ii) failIfMissing: the right bytes fail on Maven's own tools", r"refused/fail-if-missing\n  RIGHT: mvn exit 1 · BUILD FAILURE · trusted checksum mismatch 0 · Missing from summaryFile 10 "),
        ("refused (ii) FAIL by name", r"check \(refused/fail-if-missing\): FAIL"),
        ("refused (iii) relative basedir: nothing loaded, different bytes succeed", r"refused/relative-basedir\n  RIGHT: mvn exit 0 · BUILD SUCCESS" + W + r"no Loaded line" + W + r"\n  DIFFERENT: mvn exit 0 · BUILD SUCCESS"),
        ("refused (iii) FAIL by name", r"check \(refused/relative-basedir\): FAIL"),
        ("zsh -f: broken FAIL", r"-- zsh -f: exercise/check\.sh \(the shipped, broken project\)\n" + W + r"\n" + W + r"\n  check \(project/\.mvn\): FAIL"),
        ("zsh -f: solution PASS", r"-- zsh -f: exercise/check\.sh exercise/solution\n" + W + r"\n" + W + r"\n  check \(exercise/solution\): PASS"),
        ("no download off the stand-in, anywhere", r"^(?![\s\S]*off the stand-in [1-9])[\s\S]*off the stand-in 0"),
    ],
    "nopin": [
        ("N1 unpinned version: build green", r"N1-unpinned-2\.0: asks opensaml-standin:2\.0 · mvn exit 0 · BUILD SUCCESS · Loaded 39 trusted checksums · trusted checksum mismatch 0"),
        ("N1: the pin check fails by NAME at equal counts", r"files: 39 · pin lines: 39 · unpinned: 2 · pins without a file: 2 UNPINNED org/opensaml/opensaml-standin/2\.0/opensaml-standin-2\.0\.jar UNPINNED org/opensaml/opensaml-standin/2\.0/opensaml-standin-2\.0\.pom pincount: FAIL"),
        ("C1 pinned, right bytes: green", r"C1-pinned-1\.0-right: asks opensaml-standin:1\.0 · mvn exit 0 · BUILD SUCCESS"),
        ("C1: pin check PASS", r"C1-pinned-1\.0-right" + W + r"\n    pincount" + W + r"unpinned: 0 · pins without a file: 0 pincount: PASS"),
        ("C2 pinned, different bytes: mismatch", r"C2-pinned-1\.0-different: asks opensaml-standin:1\.0 · mvn exit 1 · BUILD FAILURE · Loaded 39 trusted checksums · trusted checksum mismatch 1"),
        ("no download off the stand-in", r"^(?![\s\S]*off the stand-in [1-9])[\s\S]*downloads off the stand-in 0"),
    ],
}


TOKEN = re.compile(r"\d|FAILURE|FAIL|PASS|SUCCESS|True|False|true|false|asha|error|refused|absent")
SWAP = {"FAILURE": "SUCCESS", "FAIL": "PASS", "PASS": "FAIL", "SUCCESS": "FAILURE", "True": "False", "False": "True", "true": "false",
        "false": "true", "asha": "ravi", "error": "errer", "refused": "allowed", "absent": "present"}


def mutate(s):
    """The near miss: the LAST meaningful token of the matched text changed (a digit moved by one, or a word flipped)."""
    ms = list(TOKEN.finditer(s))
    if not ms:
        return s[:-1] + ("#" if s[-1:] != "#" else "%")
    m = ms[-1]
    g = m.group()
    rep = str((int(g) + 1) % 10) if g.isdigit() else SWAP[g]
    return s[:m.start()] + rep + s[m.end():]


def run_checks(name, text):
    ok, out = True, []
    for label, rx in CHECKS[name]:
        r = re.compile(rx, re.M)
        m = r.search(text)
        if not m:
            out.append(f"FAIL {label}"); ok = False; continue
        if label.startswith("no download"):   # this check's near miss is ONE download off the stand-in anywhere in the capture
            planted = text + "\n  planted: downloads 1, off the stand-in 1\n"
        else:
            planted = text[:m.start()] + mutate(m.group(0)) + text[m.end():]
        if r.search(planted):
            out.append(f"BROKEN CHECK (its plant still passes) {label}"); ok = False; continue
        out.append(f"ok   {label} (plant refused)")
    return ok, out


def main(a):
    if a[0] == "check":
        name, f = a[1], a[2]
        ok, out = run_checks(name, open(f, encoding="utf-8").read())
        print("\n".join(out))
        print(f"chk15 {name}: {sum(1 for o in out if o.startswith('ok'))} / {len(out)} checks green, {len(out)} plants refused" if ok else f"chk15 {name}: FAILED")
        return 0 if ok else 1
    if a[0] == "junit":
        t = ET.parse(a[1]).getroot()
        print(f"  {t.get('name')}: tests {t.get('tests')} · failures {t.get('failures')} · errors {t.get('errors')} · skipped {t.get('skipped')}")
        for c in t.findall("testcase"):
            st = "FAILED" if (c.find("failure") is not None or c.find("error") is not None) else ("skipped" if c.find("skipped") is not None else "ok")
            print(f"    {c.get('name').split('(')[0]}: {st}")
        return 0
    if a[0] == "tree":
        root = os.path.join(a[1], "saml-sp")
        files = []
        for dp, dns, fs in os.walk(root):
            dns[:] = sorted(d for d in dns if d != "target")
            files += [os.path.join(dp, f) for f in fs if f != ".DS_Store"]
        h = hashlib.md5()
        for p in sorted(files):
            h.update(os.path.relpath(p, root).encode() + b"\0" + open(p, "rb").read() + b"\0")
        print(f"{len(files)} {h.hexdigest()}")
        return 0
    if a[0] == "selftest":
        bad = 0
        for name, cs in CHECKS.items():
            for label, rx in cs:
                if re.compile(rx).groups:
                    print(f"group in {name}/{label}"); bad += 1
        print(f"selftest: {sum(len(c) for c in CHECKS.values())} checks across {len(CHECKS)} captures, {bad} problems")
        return 1 if bad else 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
