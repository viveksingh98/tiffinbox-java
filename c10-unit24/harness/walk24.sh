#!/bin/bash
# c10-unit24/harness/walk24.sh — unit 24's walk (the probe's u24.sh form, re-based on tiffinbox-batch's token: BLUE #475 / ⚑S4B-1 option (a)).
# ONE run = a fresh client_credentials token of tiffinbox-batch (a service account — no person; this realm has no user) from the unit's
# Keycloak, the key set, the variants (forge24.py: each ONE thing changed), and the HARNESS decoder (Decode24.java over the seed's Spring
# Security 7.1.3 jars — never TiffinBox's: no TiffinBox JVM runs in unit 24) over each. Shapes, names and statuses only; token files stay
# 600 under $SEC/walk. usage: HARNESS=... SEC=... PYV=... CP=... walk24.sh walk|wrong
set -u; MODE=$1
. "$HARNESS/lib24.sh"
O=$SEC/walk; mkdir -p "$O"; chmod 700 "$O"; umask 077
cc() { $CK -o "$O/$1.json" -w '%{http_code}' -d grant_type=client_credentials -d client_id=tiffinbox-batch --data-urlencode "client_secret@$SEC/kc/sec-batch" "$2/realms/tiffinbox/protocol/openid-connect/token"; }
tok() { "$PYV" -I -c "import json,sys; print(json.load(open(sys.argv[1]))['access_token'],end='')" "$O/$1.json" > "$O/$1.jwt"; }
case $MODE in
walk)
  echo "WALK — tiffinbox-batch's client_credentials token (a service account; no person) and its variants, each ONE thing changed; decoded by the"
  echo "HARNESS decoder harness/Decode24.java (Spring Security 7.1.3's NimbusJwtDecoder over the seed's jars — never TiffinBox's)"
  echo "1 token request (client_credentials, tiffinbox-batch, asked at 127.0.0.1:$KP): STATUS $(cc batch $K)"; "$PYV" -I -B "$HARNESS/jshape24.py" "$O/batch.json" "  batch"; tok batch
  echo "2 the same request asked at localhost:$KP (the same Keycloak, the same key, another host name): STATUS $(cc batchl $KL)"; "$PYV" -I -B "$HARNESS/jshape24.py" "$O/batchl.json" "  batchl"; tok batchl
  echo "3 key set (GET $K/realms/tiffinbox/protocol/openid-connect/certs):"; $CK -o "$O/jwks.json" $K/realms/tiffinbox/protocol/openid-connect/certs
  "$PYV" -I -B "$HARNESS/jshape24.py" --keys "$O/jwks.json" "$O/batch.jwt" "$O/pub.cert"
  openssl x509 -in "$O/pub.cert" -pubkey -noout > "$O/pub.pem"; echo "  public key PEM rebuilt from the key set's x5c (anyone can): $(head -1 "$O/pub.pem") ($(wc -c < "$O/pub.pem" | tr -d ' ') bytes)"
  echo "4 variants (harness/forge24.py; each ONE thing changed from 1-genuine = token 1):"; "$PYV" -I -B "$HARNESS/forge24.py" "$O/batch.jwt" "$O/pub.pem" "$O/v"
  cp "$O/batchl.jwt" "$O/v/6-other-iss"; echo "  6-other-iss = token 2 (signed by the same key; only iss differs: $("$PYV" -I -B "$HARNESS/jshape24.py" --diff "$O/batch.jwt" "$O/batchl.jwt"))"
  echo "  3-payload against 1-genuine: $("$PYV" -I -B "$HARNESS/jshape24.py" --diff "$O/batch.jwt" "$O/v/3-payload")"
  echo "5 the HARNESS decoder over each (Decode24.java walk: withJwkSetUri(certs).build() and JwtDecoders.fromIssuerLocation(issuer)):"
  jrun "$HARNESS/Decode24.java" walk $K/realms/tiffinbox/protocol/openid-connect/certs $K/realms/tiffinbox "$O/v" ;;
wrong)
  echo "WRONG — the exercise's wrong solution: withJwkSetUri(certs) + setJwtValidator(JwtValidators.createDefault()), over 1-genuine and 6-other-iss"
  mkdir -p "$O/w"; cp "$O/v/1-genuine" "$O/v/6-other-iss" "$O/w/"
  jrun "$HARNESS/Decode24.java" wrong $K/realms/tiffinbox/protocol/openid-connect/certs "$O/w" ;;
esac
