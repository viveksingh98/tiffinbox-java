"""c10-unit26/exercise/apply.py — the exercise's realm step: tiffinbox-batch's protocol mappers REPLACED by the list in a JSON file
(admin REST on the run's Keycloak; a fresh admin token from the run's 600 admin-password file, the client's id from the run's files). Prints the mapper names now set.
usage: python3 -I apply.py K SECRETS_DIR MAPPERS.json"""
import json, sys, urllib.request
K, S, F = sys.argv[1], sys.argv[2], sys.argv[3]
import urllib.parse   # a fresh admin token each call (the master realm's admin token lives 60 s)
tok = json.loads(urllib.request.urlopen(urllib.request.Request(f"{K}/realms/master/protocol/openid-connect/token", data=urllib.parse.urlencode(
    {"client_id": "admin-cli", "username": "c10admin", "grant_type": "password", "password": open(S + "/kc/admin-pw").read().strip()}).encode())).read())["access_token"]
hdr = "Bearer " + tok; cid = open(S + "/kc/id-tiffinbox-batch").read().strip()
base = f"{K}/admin/realms/tiffinbox/clients/{cid}/protocol-mappers/models"
def call(m, url, body=None):
    r = urllib.request.Request(url, method=m, data=json.dumps(body).encode() if body is not None else None,
                               headers={"Authorization": hdr, "Content-Type": "application/json"})
    with urllib.request.urlopen(r) as x: return x.read()
for m in json.loads(call("GET", base)): call("DELETE", f"{base}/{m['id']}")
for m in json.load(open(F)): call("POST", base, m)
print("mappers now: " + " ".join(sorted(m["name"] for m in json.loads(call("GET", base)))))
