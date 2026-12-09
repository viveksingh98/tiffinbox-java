# exread.py — ev42: the Python reader that harness/ex42.sh called inline (moved to a file: bash 3.2 cannot parse a
# here-document holding a quote inside $( ) - ev42 receipts run 1, 22:21).
import sys, json
try: d = json.load(open(sys.argv[1]))
except Exception: print("no JSON"); sys.exit()
if 'property' not in d: print("no property"); sys.exit()
v = str(d['property'].get('value')); tok = open(sys.argv[2]).read().strip()
print('"******" (Boot\'s mask)' if v == '******' else "<masked: equals this run's shutdown-token file: " + ("yes" if v == tok else "no") + f", {len(v)} chars>")
