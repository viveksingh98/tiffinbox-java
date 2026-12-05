"""c10-unit24/harness/s4b_show.py — the rule `s4b-show` (⚑S4B-1 as DECIDED by BLUE C10-S4B 2026-12-05, the AMENDMENT's five conditions) applied
BY HAND (the tools lane has not landed it; T is not edited). It runs AFTER S4-a v2: a JWT passes only when all five conditions hold.
  1 JOIN    each run of adjacent non-blank lines is also checked joined: each line's end whitespace and every zero-width / format character
            (Unicode Cf) removed, the lines concatenated (spaces inside a line kept — joined prose must not read as a token); every
            JWT part found there (eyJ + base64url >= 10, or three dot-joined base64url parts >= 10 each) must be a fragment of ONE whole listed
            token. (With 1 off, only whole three-part tokens on one physical line are looked for.)
  2 UNIT    the file belongs to unit 24: a path component exactly `c10-unit24`, or a basename starting `24-` — else every JWT is refused.
  3 LISTED  the whole token's md5 is in `.r-24.show` (written by the run of record: 4 md5s — 1-genuine, 2-sig8, 4-none, 5-hs256 — and its port).
  4 PAYLOAD of every listed token present: (a) azp = client_id = tiffinbox-batch; (b) preferred_username starts `service-account-`; (c) no sid,
            nonce, session_state, email, given_name; (d) typ Bearer; (e) iss = http://127.0.0.1:<P>/realms/tiffinbox, <P> = `.r-24.show`'s port.
  5 DECODED a block reading as a decoded payload (>= 3 of iss/sub/aud/exp/iat/azp/sid/jti as keys) passes only on unit 24 and only when every
            key's value equals the listed genuine payload's — or it is a block marked `diff-only <variant>` naming one of `.r-24.show`'s two
            diff-only variants with that variant's one claim and nothing else; sid / email / a preferred_username not starting
            `service-account-` → refused on every unit.
Module use: load_show(path) → Show; check(files, show, off=()) → list of (path, line, condition, why) refusals (never a value printed);
strip_listed(text, show) → the text with every whole listed token removed (S4-a v2 then runs on the rest — "allowed by md5, by name").
Selftest: python3 -I -B s4b_show.py selftest S4A_V2_PY — tokens generated in memory (os.urandom), never written; BLUE's P1-P6, the author's 9,
this lane's own new plants M1-M8, the knock-outs (each condition off in turn must let its named plant through; exit 1 if a knock-out lets
nothing through), the near misses N1-N3 + the author's 6 + this lane's. Prints NAMES and verdicts only. Exit 0 = every expectation held."""
import base64, hashlib, json, os, re, sys, unicodedata

B64 = r"[A-Za-z0-9_-]"
PART = re.compile(r"eyJ" + B64 + r"{10,}")
TRIPLE = re.compile(B64 + r"{10,}\." + B64 + r"{10,}\." + B64 + r"{10,}")
WHOLE = re.compile(r"eyJ" + B64 + r"{10,}\.eyJ" + B64 + r"{10,}\." + B64 + r"*")   # a whole token on one line (alg none: empty signature)
RUN = re.compile(r"[A-Za-z0-9_.\-]+")
KEYS5 = ("iss", "sub", "aud", "exp", "iat", "azp", "sid", "jti")
CONDS = ("1", "2", "3", "4a", "4b", "4c", "4d", "4e", "5")

def md5(s): return hashlib.md5(s.encode()).hexdigest()
def b64d(s): return base64.urlsafe_b64decode(s + "=" * (-len(s) % 4))

class Show:
    def __init__(self, md5s, port, diffs):
        self.md5s = dict(md5s)        # md5 -> variant name
        self.port = port
        self.diffs = dict(diffs)      # variant -> claim

def load_show(path):
    md5s, port, diffs = {}, None, {}
    for l in open(path).read().splitlines():
        f = l.split()
        if len(f) >= 3 and f[0] == "md5": md5s[f[1]] = f[2]
        elif len(f) >= 2 and f[0] == "port": port = f[1]
        elif len(f) >= 3 and f[0] == "diff-only": diffs[f[1]] = f[2]
    return Show(md5s, port, diffs)

def unit_ok(path):
    comps = path.replace("\\", "/").split("/")
    return "c10-unit24" in comps or os.path.basename(path).startswith("24-")

def payload(tok):
    try: return json.loads(b64d(tok.split(".")[1]))
    except Exception: return None

def cond4(tok, show, off):
    p = payload(tok); bad = []
    if p is None: return ["4a"]   # undecodable listed token: refused on the first payload condition
    if "4a" not in off and not (p.get("azp") == "tiffinbox-batch" and p.get("client_id") == "tiffinbox-batch"): bad.append("4a")
    if "4b" not in off and not str(p.get("preferred_username", "")).startswith("service-account-"): bad.append("4b")
    if "4c" not in off and any(k in p for k in ("sid", "nonce", "session_state", "email", "given_name")): bad.append("4c")
    if "4d" not in off and p.get("typ") != "Bearer": bad.append("4d")
    if "4e" not in off and p.get("iss") != f"http://127.0.0.1:{show.port}/realms/tiffinbox": bad.append("4e")
    return bad

def norm(s):   # cond 1's join, per line: the wrap whitespace at the line's ends and every Unicode format character (zero-width space,
    # joiners, soft hyphen) removed; the lines are then concatenated. Spaces INSIDE a line stay (joined prose must not read as a token).
    return "".join(c for c in s.strip() if unicodedata.category(c) != "Cf")

def blocks(text):
    cur, start = [], 0
    for i, l in enumerate(text.splitlines(), 1):
        if l.strip():
            if not cur: start = i
            cur.append(l)
        elif cur: yield start, cur; cur = []
    if cur: yield start, cur

KV = re.compile(r"""^[\s\-+|>*]*["']?([A-Za-z_][A-Za-z0-9_\-]*)["']?\s*[:=]\s*(.*?)\s*,?\s*$""")
def kvs(lines):
    out = {}
    for l in lines:
        # a block may hold one claim per line, or a JSON object on one line
        s = l.strip()
        if s.startswith("{") and s.endswith("}"):
            try:
                d = json.loads(s)
                if isinstance(d, dict):
                    for k, v in d.items(): out[k] = json.dumps(v, separators=(",", ":"))
                    continue
            except Exception: pass
        m = KV.match(l)
        if m: out[m.group(1)] = m.group(2)
    return out

def same(raw, v):
    raw = raw.strip().rstrip(",")
    try: return json.loads(raw) == v
    except Exception: return raw.strip("'\"") == str(v)

def check(files, show, off=()):
    off = set(off); refused = []
    listed = {}   # whole listed token strings found anywhere -> variant
    for path, text in files:
        for src in [text] + ["".join(norm(l) for l in b) for _, b in blocks(text)]:
            for m in RUN.finditer(src):
                for t in re.findall(r"eyJ" + B64 + r"{10,}\." + B64 + r"{10,}\." + B64 + r"*", m.group(0)):
                    if md5(t) in show.md5s or "3" in off: listed[t] = show.md5s.get(md5(t), "?")
    genuine = next((payload(t) for t, v in listed.items() if v == "1-genuine"), None)
    for path, text in files:
        u = unit_ok(path)
        cands = []   # (line, candidate)
        for i, l in enumerate(text.splitlines(), 1):
            for m in WHOLE.finditer(l): cands.append((i, m.group(0)))
        if "1" not in off:
            for start, b in blocks(text):
                j = "".join(norm(l) for l in b)
                for m in RUN.finditer(j):
                    r = m.group(0)
                    if not (PART.search(r) or TRIPLE.search(r)): continue
                    i0 = r.find("eyJ")
                    # a word glued on by the join ("Bearer" + token) is not token material: start at eyJ, unless what precedes is itself
                    # dot-joined base64url (a part of another shape) — then the whole run is checked too
                    if i0 > 0: cands.append((start, r[i0:]))
                    if i0 <= 0 or "." in r[:i0] or TRIPLE.search(r[:i0]): cands.append((start, r))
        for line, c in cands:
            if "2" not in off and not u: refused.append((path, line, "2", "a JWT outside unit 24")); continue
            whole = next((t for t in listed if c == t or c in t), None)
            if whole is None or (c != whole and "1" in off):
                if "3" not in off: refused.append((path, line, "3" if c.count(".") >= 2 else "1", "not (a fragment of) one whole listed token")); continue
                whole = c
            for k in cond4(whole, show, off): refused.append((path, line, k, "the listed token's payload fails " + k))
        if "5" not in off:
            for start, b in blocks(text):
                d = kvs(b)
                if sum(1 for k in KEYS5 if k in d) < 3: continue
                person = "sid" in d or "email" in d or ("preferred_username" in d and not d["preferred_username"].strip("'\" ,").startswith("service-account-"))
                if person: refused.append((path, start, "5", "a decoded payload with a person behind it")); continue
                if not u: refused.append((path, start, "5", "a decoded payload outside unit 24")); continue
                head = b[0]
                mk = re.search(r"diff-only\s+(\S+)", head)
                if mk and mk.group(1).rstrip(":") in show.diffs and set(d) <= {show.diffs[mk.group(1).rstrip(":")]}: continue
                if genuine is None or any(k not in genuine or not same(v, genuine[k]) for k, v in d.items()):
                    refused.append((path, start, "5", "a decoded payload whose values are not the listed genuine payload's"))
    return refused

def strip_listed(text, show):
    """every whole listed token (md5 in .r-24.show) removed — also when wrapped over a block's lines: a line's base64url run that is a
    fragment (>= 10 chars) of a listed token found whole in its block's joined text is replaced. Returns (text, replacements)."""
    lines = text.splitlines(); n = 0
    for start, b in blocks(text):
        j = "".join(norm(l) for l in b)
        here = [t for t in set(re.findall(r"eyJ" + B64 + r"{10,}\." + B64 + r"{10,}\." + B64 + r"*", j)) if md5(t) in show.md5s]
        if not here:
            for m in RUN.finditer(j):
                r = m.group(0); i0 = r.find("eyJ")
                if i0 < 0: continue
                for t in show_cache.get(id(show), []):
                    if r[i0:].startswith(t): here.append(t)
        if not here: continue
        for k in range(start - 1, start - 1 + len(b)):
            def rep(m):
                nonlocal n
                r = m.group(0); i0 = r.find("eyJ") if "eyJ" in r else 0
                for c in (r, r[i0:]):
                    if len(c) >= 10 and any(c in t for t in here):
                        n += 1; return r[:len(r) - len(c)] + "<listed>"
                return r
            lines[k] = RUN.sub(rep, lines[k])
    return "\n".join(lines), n

show_cache = {}
def remember(show, tokens): show_cache[id(show)] = [t for t in tokens if md5(t) in show.md5s]

# ---------------------------------------------------------------------------------------------------------------------- selftest
def selftest(s4a_path):
    import importlib.util, io, contextlib
    def b64e(b): return base64.urlsafe_b64encode(b).rstrip(b"=").decode()
    def uuid(): h = os.urandom(16).hex(); return f"{h[:8]}-{h[8:12]}-{h[12:16]}-{h[16:20]}-{h[20:]}"
    def tok(p, alg="RS256", sig=342, hdr=None):
        h = hdr or {"alg": alg, "kid": b64e(os.urandom(32)), "typ": "JWT"}
        return b64e(json.dumps(h, separators=(",", ":")).encode()) + "." + b64e(json.dumps(p, separators=(",", ":")).encode()) + "." + b64e(os.urandom(256))[:sig]
    P = "21740"; ISS = f"http://127.0.0.1:{P}/realms/tiffinbox"
    G = {"exp": 2000000300, "iat": 2000000000, "jti": "trrtcc:" + uuid(), "iss": ISS, "aud": ["tiffinbox-api", "account"], "sub": uuid(), "typ": "Bearer",
         "azp": "tiffinbox-batch", "acr": "1", "realm_access": {"roles": ["default-roles-tiffinbox"]}, "scope": "email profile", "email_verified": False,
         "clientHost": "10.0.0.1", "preferred_username": "service-account-tiffinbox-batch", "clientAddress": "10.0.0.1", "client_id": "tiffinbox-batch"}
    g = tok(G); h, pl, s = g.split(".")
    sig8 = h + "." + pl + "." + s[:171] + "".join("A" if c != "A" else "B" for c in s[171:179]) + s[179:]
    none = b64e(b'{"alg":"none","typ":"JWT"}') + "." + pl + "."
    hs = b64e(b'{"alg":"HS256","typ":"JWT"}') + "." + pl + "." + b64e(os.urandom(32))
    G3 = dict(G, azp="someone-else"); t3 = h + "." + b64e(json.dumps(G3, separators=(",", ":")).encode()) + "." + s
    U = {"exp": 2000000300, "iat": 2000000000, "jti": uuid(), "iss": ISS, "aud": "account", "sub": uuid(), "typ": "Bearer", "azp": "pkce-cli",
         "sid": uuid(), "email": "asha@tiffinbox.test", "preferred_username": "asha", "given_name": "Asha"}
    user = tok(U)
    def listed(*extra): return Show([(md5(g), "1-genuine"), (md5(sig8), "2-sig8"), (md5(none), "4-none"), (md5(hs), "5-hs256")] + [(md5(x), "planted") for x in extra],
                                    P, [("3-payload", "azp"), ("6-other-iss", "iss")])
    S0 = listed()
    def pj(d): return "\n".join(f'  "{k}": {json.dumps(v, separators=(",", ":"))},' for k, v in d.items())
    slide = "24-slide.txt"; U24 = "c10-unit24/24-show.txt"
    hdr_block = 'decoded header:\n{"alg":"RS256","kid":"' + json.loads(b64d(h))["kid"] + '","typ":"JWT"}'
    gen_block = "decoded payload (1-genuine):\n" + pj(G)
    base = [(U24, g + "\n\n" + gen_block + "\n")]          # the genuine token shown, so condition 5 has the listed genuine payload
    # tokens for the plants
    t_web = tok(dict(G, azp="tiffinbox-web", client_id="tiffinbox-web", preferred_username="service-account-tiffinbox-web"))
    t_p3 = tok({k: v for k, v in dict(G, preferred_username="asha").items()})
    t_p4 = tok(dict(G, iss="http://127.0.0.1:443/realms/tiffinbox"))
    t_sid = tok(dict(G, sid=uuid()))
    t_typ = tok(dict(G, typ="ID", nonce=b64e(os.urandom(32))))
    t_id2 = tok(dict(G, typ="ID"))
    t_ref = tok({"exp": 1, "iat": 0, "jti": uuid(), "iss": ISS, "aud": ISS, "sub": uuid(), "typ": "Refresh", "azp": "tiffinbox-batch", "sid": uuid()}, alg="HS512")
    t_goog = tok(dict(G, iss="https://accounts.google.com"))
    t_run2 = tok(dict(G, jti="trrtcc:" + uuid(), sub=uuid()))        # another run's batch token: same port, same shape, NOT listed
    t_master = tok(dict(G, iss=f"http://127.0.0.1:{P}/realms/master", azp="tiffinbox-batch", client_id="tiffinbox-batch", preferred_username="service-account-x"))
    code = b64e(os.urandom(18)) + "." + b64e(os.urandom(27)) + "." + b64e(os.urandom(27))
    up = user.split(".")
    std = base64.b64encode(json.dumps(U).encode()).decode()
    PLANTS = {   # name: (files, show, the conditions expected to refuse it — informative)
      "P1 user token's decoded payload on unit 24": ([*base, (U24, "decoded payload:\n" + pj(U))], S0),
      "P2 user token one part per physical line, unit 26": ([*base, ("c10-unit26/README.md", up[0] + ".\n" + up[1] + ".\n" + up[2])], S0),
      "P3 listed batch token with a person's preferred_username, no sid": ([*base, (U24, t_p3)], listed(t_p3)),
      "P4 listed token whose iss port is not .r-24.show's": ([*base, (U24, t_p4)], listed(t_p4)),
      "P5 genuine payload with one value changed as a full decoded payload": ([*base, (U24, "decoded payload:\n" + pj(dict(G, azp="someone-else")))], S0),
      "P6 3-payload's encoded string on unit 24": ([*base, (U24, t3)], S0),
      "A1 the listed token on unit 25": ([*base, ("c10-unit25/README.md", g)], S0),
      "A2 an unlisted token": ([*base, (U24, user)], S0),
      "A3 a listed user token": ([*base, (U24, user)], listed(user)),
      "A4 a listed refresh token": ([*base, (U24, t_ref)], listed(t_ref)),
      "A5 a listed ID token": ([*base, (U24, t_typ)], listed(t_typ)),
      "A6 a listed Google-iss token": ([*base, (U24, t_goog)], listed(t_goog)),
      "A7 the listed token beside a code=": ([*base, (U24, g + " code=" + code)], S0),
      "A8 Bearer + the listed token on unit 23": ([*base, ("c10-unit23/README.md", "Authorization: Bearer " + g)], S0),
      "A9 the listed token split over 3 lines on unit 26": ([*base, ("c10-unit26/x.txt", g[:300] + "\n" + g[300:700] + "\n" + g[700:])], S0),
      "M1 an unlisted user token in standard base64 (+/=) on unit 24": ([*base, (U24, "eyJ" + std[3:] + "." + up[1] + "." + up[2])], S0),
      "M2 a user token split over two table cells on one line, unit 24": ([*base, (U24, "| " + user[:400] + " | " + user[400:] + " |")], S0),
      "M3 the listed genuine token with a fourth part appended": ([*base, (U24, g + "." + b64e(os.urandom(40)))], S0),
      "M4 a listed token of the master realm on the right port": ([*base, (U24, t_master)], listed(t_master)),
      "M5 the genuine payload plus a nonce key as a decoded block": ([*base, (U24, "decoded payload:\n" + pj(dict(G, nonce="n" * 43)))], S0),
      "M6 the listed token under a look-alike path c10-unit245/": ([*base, ("c10-unit245/README.md", g)], S0),
      "M7 a user token's payload as YAML on unit 26": ([*base, ("c10-unit26/notes.md", "\n".join(f"{k}: {v}" for k, v in U.items()))], S0),
      "M8 a user token cut by zero-width spaces on unit 24": ([*base, (U24, "​".join(user[i:i + 20] for i in range(0, len(user), 20)))], S0),
      "M9 another run's batch token (same port, same shape) unlisted": ([*base, (U24, t_run2)], S0),
      "K4a a listed token with azp tiffinbox-web": ([*base, (U24, t_web)], listed(t_web)),
      "K4c a listed token carrying sid": ([*base, (U24, t_sid)], listed(t_sid)),
      "K4d a listed token with typ ID and no nonce": ([*base, (U24, t_id2)], listed(t_id2)),
    }
    NEAR = {
      "N1 listed 2-sig8 with its 8 characters marked": [*base, (U24, sig8 + "\n" + " " * 171 + "^" * 8)],
      "N2 3-payload as a marked decoded diff": [*base, (U24, 'diff-only 3-payload:\n  - "azp": "tiffinbox-batch"\n  + "azp": "someone-else"')],
      "N3 the listed genuine token wrapped mid-part over 3 slide lines": [*base, (U24, g[:150] + "\n" + g[150:620] + "\n" + g[620:])],
      "N4 the decoded header": [*base, (U24, hdr_block)],
      "N5 Bearer + the listed token on unit 24": [*base, (U24, "Authorization: Bearer " + g)],
      "A-n1 the listed token": [*base],
      "A-n2 its alg-none forgery": [*base, (U24, none)],
      "A-n3 its HS256 forgery": [*base, (U24, hs)],
      "A-n4 access_token=<listed>": [*base, (U24, "access_token=" + g)],
      "L-n1 6-other-iss as a marked decoded diff": [*base, (U24, 'diff-only 6-other-iss:\n  - "iss": "' + ISS + '"\n  + "iss": "http://localhost:' + P + '/realms/tiffinbox"')],
      "L-n2 package names and versions": [*base, (U24, "org.springframework.security.oauth2.jwt.NimbusJwtDecoder 7.1.3 · nimbus-jose-jwt-10.9.1.jar")],
      "L-n3 the genuine payload shown on one line as JSON": [*base, (U24, json.dumps(G, separators=(",", ":")))],
    }
    KNOCK = {"1": "P2 user token one part per physical line, unit 26", "2": "A1 the listed token on unit 25", "3": "M9 another run's batch token (same port, same shape) unlisted",
             "4a": "K4a a listed token with azp tiffinbox-web", "4b": "P3 listed batch token with a person's preferred_username, no sid",
             "4c": "K4c a listed token carrying sid", "4d": "K4d a listed token with typ ID and no nonce", "4e": "P4 listed token whose iss port is not .r-24.show's",
             "5": "P1 user token's decoded payload on unit 24"}
    spec = importlib.util.spec_from_file_location("s4a_v2", s4a_path); mod = importlib.util.module_from_spec(spec)
    with contextlib.redirect_stdout(io.StringIO()):
        try: spec.loader.exec_module(mod)
        except SystemExit: pass
    V2 = mod.V2
    def gate(files, show, off=()):
        r = [f"s4b-show:{c}" for _, _, c, _ in check(files, show, off)]
        whole = [x for _, text in files for x in re.findall(r"eyJ" + B64 + r"{10,}\." + B64 + r"{10,}\." + B64 + r"*", "".join(norm(l) for l in text.splitlines()) + "\n" + text)]
        remember(show, whole)
        for path, text in files:
            t, _ = strip_listed(text, show)
            r += [f"S4-a-v2:{k}" for k, rx in V2.items() if rx.search(t)]
        return sorted(set(r))
    ok = True
    print(f"s4b-show selftest — plants {len(PLANTS)}, near misses {len(NEAR)}, knock-outs {len(KNOCK)} (names only; tokens generated in memory, never written)")
    for n, (f, sh) in PLANTS.items():
        r = gate(f, sh); ok &= bool(r)
        print(f"  PLANT {n:68s} -> {'REFUSED ' + ','.join(r) if r else 'PASSES (missed)'}")
    for n, f in NEAR.items():
        r = gate(f, S0); ok &= not r
        print(f"  NEAR  {n:68s} -> {'passes' if not r else 'FLAGGED ' + ','.join(r)}")
    print("  knock-outs (one condition off; its named plant must then pass the s4b-show rule; S4-a v2 not applied here):")
    for c, n in KNOCK.items():
        f, sh = PLANTS[n]
        before = sorted(set(x[2] for x in check(f, sh)))
        after = sorted(set(x[2] for x in check(f, sh, off={c})))
        through = [p for p, (ff, ss) in PLANTS.items() if check(ff, ss) and not check(ff, ss, off={c})]
        good = not after
        ok &= good and bool(through)
        print(f"    -{c:3s} {n:66s} on: {','.join(before)} -> off: {'PASSES' if good else 'still refused ' + ','.join(after)} · plants through: {len(through)}")
    # BLUE's prediction "-3 -> P6 passes": P6 (azp changed) is also caught by 4a — shown, not hidden
    f, sh = PLANTS["P6 3-payload's encoded string on unit 24"]
    print(f"    BLUE's '-3 -> P6': -3 alone -> {','.join(sorted(set(x[2] for x in check(f, sh, off={'3'})))) or 'PASSES'} · -3 and -4a -> "
          f"{','.join(sorted(set(x[2] for x in check(f, sh, off={'3', '4a'})))) or 'PASSES'}")
    print(f"SELFTEST {'GREEN' if ok else 'RED'}")
    return 0 if ok else 1

if __name__ == "__main__":
    if sys.argv[1] == "selftest": sys.exit(selftest(sys.argv[2]))
    sh = load_show(sys.argv[2]); fs = []
    for p in open(sys.argv[3]).read().splitlines():
        if p.strip() and os.path.isfile(p): fs.append((p, open(p, errors="replace").read()))
    r = check(fs, sh)
    for p, l, c, why in r: print(f"  REFUSED {p}:{l}: condition {c} — {why}")
    print(f"s4b-show over {len(fs)} files: refusals {len(r)}")
    sys.exit(1 if r else 0)
