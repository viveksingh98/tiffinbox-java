import sys, urllib.parse as u
# loc.py LOCFILE STATEFILE — prints the callback Location's shape: names, state equality, the code's length and dots (never its value)
loc = open(sys.argv[1]).read().strip(); st = open(sys.argv[2]).read()
p = u.urlsplit(loc); q = u.parse_qs(p.query)
code = q.get('code', [''])[0]
print(f"{p.scheme}://{p.netloc}{p.path} params={list(q)} state-equal={q.get('state', [''])[0] == st} "
      f"code=<{len(code)} chars, {code.count('.')} dots> iss={q.get('iss', [''])[0]}")
