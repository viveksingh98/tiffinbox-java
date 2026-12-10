# realm43.py — S7B probe 2026-12-10: the realm document for u43.sh (S7 u43b.sh's here-document moved to a file, + user zoe = the plant user with
# NO app_user row in TiffinBox). Reads the generated values from the 600 files in S; writes S/realm.json (600); prints nothing.
import json, sys, os
S, TP = sys.argv[1], sys.argv[2]; os.umask(0o077)
def u(name, first, pwfile):
    return {"username": name, "enabled": True, "email": name + "@tiffinbox.test", "emailVerified": True, "firstName": first, "lastName": "Probe",
            "credentials": [{"type": "password", "value": open(S + '/' + pwfile).read().strip(), "temporary": False}]}
realm = {"realm": "tiffinbox", "enabled": True, "clients": [{"clientId": "tiffinbox-web", "protocol": "openid-connect", "enabled": True,
  "publicClient": False, "secret": open(S + '/client-secret').read().strip(), "clientAuthenticatorType": "client-secret", "standardFlowEnabled": True,
  "directAccessGrantsEnabled": False, "redirectUris": [f"http://127.0.0.1:{TP}/login/oauth2/code/keycloak"]}],
  "users": [u("asha", "Asha", "asha-pw"), u("zoe", "Zoe", "zoe-pw")]}
json.dump(realm, open(S + '/realm.json', 'w'))
