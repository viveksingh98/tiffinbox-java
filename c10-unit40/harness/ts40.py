"""ts40.py — ev40 2026-12-09: reads a Chrome profile's TransportSecurity file (the HSTS store) and names the entries it can recognise.
= the S6B probe u40c.sh's inline reader, made a file, with three DIFFERENT answers (RED #981: the probe's u40b fallback printed "ABSENT" on its own
failure): "no file" (no TransportSecurity file under the profile) · "reader failed (<the exception's class>)" (a file that could not be read as the
store) · "<n> sts entr(y|ies); hosts recognised: ..." (the file read). Chrome keys each entry by a hash of the host name, so the reader hashes the
three names this unit visits the way the file keys them and recognises those; any other entry is "another host".
usage: python3 -I ts40.py PROFILE_DIR"""
import base64, hashlib, json, os, sys

def h(host):
    w = b"".join(bytes([len(l)]) + l.encode() for l in host.split(".")) + b"\0"
    return base64.b64encode(hashlib.sha256(w).digest()).decode()

def main(profile):
    found = []
    for root, _dirs, files in os.walk(profile):
        if "TransportSecurity" in files:
            found.append(os.path.join(root, "TransportSecurity"))
    if not found:
        return "no file"
    try:
        d = json.load(open(found[0], encoding="utf-8"))
        sts = d["sts"] if isinstance(d, dict) and "sts" in d else []
        names = {h("localhost"): "localhost", h("127.0.0.1"): "127.0.0.1", h("tiffin.test"): "tiffin.test"}
        shown = [names.get(e.get("host", ""), "another host") + " (include_subdomains " + str(e.get("sts_include_subdomains")) + ")" for e in sts]
        return f"{len(sts)} sts entr{'y' if len(sts) == 1 else 'ies'}; hosts recognised: " + (", ".join(shown) or "none")
    except Exception as e:  # the file is there and could not be read: never the same words as "no file"
        return f"reader failed ({type(e).__name__})"

print(main(sys.argv[1]))
