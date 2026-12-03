#!/bin/bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@25
export PATH="$JAVA_HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export DOCKER_HOST="unix://$HOME/.orbstack/run/docker.sock"
# Course 10 (Spring Security — complete), unit 15 "SAML 2.0 Service Provider" — the receipts. NOT an anchor change: saml-sp/ is a small
# separate SAML 2.0 service provider that stands in for TiffinBox's SAML side (Spring Boot 4.1.3, Spring Security 7.1.3's SAML module,
# OpenSAML moved 5.2.3 → 5.3.0 by two dependencyManagement lines, Tomcat pinned 11.0.29 like the anchor); TiffinBox's own code
# (../c10-tiffinbox) does not change. The identity provider is Keycloak in a container BY DIGEST (--pull never) — a local test IdP; a company
# runs its own.
#   ./receipts.sh            every capture, each checked by harness/chk15.py, compared with receipts.md5 (exit 0 only when all equal)
#   ./receipts.sh publish    the same, then receipts.md5 written from this run (the first run of record only)
#   ./receipts.sh exercise   the exercise alone (broken, solution, the three refused) under bash, broken + solution under zsh -f
# Ports (unit 15): 21540 the SP · 21545 Keycloak, published on 127.0.0.1 only · 21547 Chrome's DevTools · 21548 the loopback stand-ins
# (exercise, no-pin runs) · 21549 never bound (sealed Chrome's proxy points there). Containers c10u15-* (removed with rm -fv).
# Maven: every build of saml-sp is OFFLINE (-o, empty settings) against .m2-demo, a `cp -c` clone of
# spring-security-complete/_research/m2-seed-c10-s2b (git-ignored); "Loaded 37 trusted checksums" and 0 downloads are asserted. The
# stand-in runs (exercise, no-pin) resolve ONLY a made-up coordinate from 127.0.0.1:21548, Maven's mirror for everything else pointing at a
# loopback path that answers 404; build.shibboleth.net and shibboleth.net are never contacted.
# Run values: the SP's RSA key pair (openssl, per run), Keycloak's admin and Asha's passwords (per run), every SAML message, cookie and
# token — under .harness/run/secrets/ (600), never printed; every capture is shapes and counts; scanned (harness/scan15.py: gate v4 + this
# run's values + base64 shapes, 7 plants) before it is published; secrets deleted at exit.
set -u
cd "$(dirname "$0")" || exit 1
U=$(pwd); H="$U/.harness"; MODE=${1:-all}
dk() { docker -H "$DOCKER_HOST" "$@"; }
C10=${C10_HOME:-"$U/../../../spring-security-complete"}
SEED=${C10_SEED:-"$C10/_research/m2-seed-c10-s2b"}; M2="$U/.m2-demo"
BUILDERS=${C10_BUILDERS:-"$C10/_builders"}
G=/usr/bin/grep
SPPID=""; CHPID=""
die() { echo "*** $*" >&2; exit 1; }
cleanup() { [ -n "$SPPID" ] && kill $SPPID 2>/dev/null; [ -n "$CHPID" ] && kill $CHPID 2>/dev/null; sleep 1
  [ -n "$SPPID" ] && kill -9 $SPPID 2>/dev/null; [ -n "$CHPID" ] && kill -9 $CHPID 2>/dev/null
  [ -n "$(dk ps -aq --filter name=c10u15- 2>/dev/null)" ] && dk rm -fv $(dk ps -aq --filter name=c10u15-) > /dev/null 2>&1
  rm -rf "$H/run" "$H/ex" "$H/nopin" "$H/p1" "$H/p3" 2>/dev/null; }
trap 'echo "*** interrupted - cleaned up (JVMs, Chrome, the container, secrets)" >&2; cleanup; exit 130' INT TERM
trap cleanup EXIT
. harness/lib15.sh || die "harness/lib15.sh"

echo "== c10-unit15 receipts ($MODE) — $(date '+%Y-%m-%d') · $(/bin/bash -c 'echo bash $BASH_VERSION' 2>/dev/null | head -1) as /bin/bash; this shell: ${BASH_VERSION:-?}"
java -version 2>&1 | head -1
echo "  uptime: $(uptime | sed 's/.*load/load/')"
guard || die "guard"
mkdir -p "$H"
if [ ! -d "$M2" ]; then [ -d "$SEED" ] || die "the seed $SEED is absent"; cp -c -R "$SEED" "$M2" || die "cp -c of the seed"; fi
echo "  local repository: $(find "$M2" -type f | wc -l | tr -d ' ') files (a cp -c clone of m2-seed-c10-s2b)"

if [ "$MODE" = exercise ]; then capture_exercise; cat "$H/out/exercise"; exit 0; fi

anchor_check
secrets_up
capture_repo_and_tests
capture_sp
capture_plants
capture_exercise
capture_nopin
dk rm -fv c10u15-keycloak > /dev/null 2>&1 && echo "  keycloak removed (rm -fv); c10u15-* left: $(dk ps -aq --filter name=c10u15- | wc -l | tr -d ' ')"
scan_all || die "the secrets scan"
finish "$MODE"
