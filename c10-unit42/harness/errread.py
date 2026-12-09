# errread.py — ev42: the Python reader that harness/u42.sh called inline (moved to a file: bash 3.2 cannot parse a
# here-document holding a quote inside $( ) - ev42 receipts run 1, 22:21).
import sys, json, re
raw = open(sys.argv[1], 'rb').read().decode('utf-8', 'replace')
try:
    d = json.loads(raw); out = ["keys " + ",".join(sorted(d))]
    for k in ('error', 'title', 'status', 'path', 'instance', 'detail'):
        if k in d: out.append(f"{k}={d[k]}")
    if 'message' in d: out.append("message=" + str(d['message'])[:90])
    if 'exception' in d: out.append("exception=" + str(d['exception']))
    if 'trace' in d:
        t = str(d['trace']).splitlines(); out.append(f"trace: {len(t)} lines, {sum(1 for x in t if 'at com.tiffinbox' in x)} 'at com.tiffinbox' lines, first: {t[0][:100]}")
    print(" · ".join(out))
except Exception:
    m = re.search(r'<title>(.*?)</title>', raw, re.S); h1 = re.search(r'<h1>(.*?)</h1>', raw, re.S)
    print(f"{len(raw)} bytes · title {m.group(1).strip() if m else None!r} · h1 {h1.group(1).strip() if h1 else None!r} · 'at com.tiffinbox' {raw.count('at com.tiffinbox')} · 'internal detail' {raw.count('internal detail')}")
