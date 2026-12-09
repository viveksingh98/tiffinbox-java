# envread.py — ev42: the Python reader that harness/u42.sh called inline (moved to a file: bash 3.2 cannot parse a
# here-document holding a quote inside $( ) - ev42 receipts run 1, 22:21).
import sys, json
b, tokf, P = sys.argv[1:4]
try: d = json.load(open(b))
except Exception: print("body not JSON (" + str(len(open(b,'rb').read())) + " bytes)"); sys.exit()
if 'property' not in d: print("keys " + ",".join(sorted(d))); sys.exit()
tok = open(tokf).read().strip(); p = d['property']; v = str(p.get('value')); src = str(p.get('source')).replace(P, '<P>')
cls = '"******" (Boot\'s mask)' if v == '******' else ("<masked: equals this run's shutdown-token file: " + ("yes" if v == tok else "no") + f", {len(v)} chars>")
if b and v.isdigit(): cls = "value " + v
print(f"property.source {src} · value {cls} · propertySources listed {len(d.get('propertySources', []))}")
