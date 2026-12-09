#!/bin/bash
# ev41: copied from the S7 probe's scripts/grep41.sh; changed only where an "ev41:" comment says so.
# grep41.sh — S7 probe 2026-12-09: what the anchor's test tree carries, counted by grep per module (files / lines) for each security-test idiom.
# usage: bash grep41.sh TREE   (TREE = a copy of c10-tiffinbox). A PLANT: PLANT=1 adds one '@WithMockUser' line to a temp copy of one test
# file list -> the @WithMockUser count and the jwt USE count must each rise by 1 (the counter can fail). ev41: the plant also carries
# 'SignedIn.user();' (the false-hit hazard, brief Hazards): the bare 'user(' line count must rise by 1 and the USE .with(user( count must NOT.
set -u; t=$1
for m in tiffinbox-core tiffinbox-web tiffinbox-client tiffinbox-issuer; do
  [ -d "$t/$m/src/test" ] || { echo "$m: no src/test"; continue; }
  fl=$(find "$t/$m/src/test" -name '*.java' | sort)
  [ "${PLANT:-0}" = 1 ] && [ $m = tiffinbox-web ] && { pt=$(mktemp -d); printf '@WithMockUser // PLANT\nx.with(jwt());\nSignedIn.user(); // PLANT: the false-hit hazard\n' > "$pt/Plant.java"; fl="$fl
$pt/Plant.java"; }
  nt=$(echo "$fl" | grep -c .); echo "== $m: $nt test-tree .java files · @Test lines $(echo "$fl" | xargs grep -h '^\s*@Test\b' | wc -l | tr -d ' ') · @ParameterizedTest $(echo "$fl" | xargs grep -h '@ParameterizedTest' | wc -l | tr -d ' ') · *IT.java $(echo "$fl" | grep -c 'IT\.java$')"
  for k in '@WithMockUser' '@WithUserDetails' '@WithAnonymousUser' 'user(' 'httpBasic(' 'csrf()' 'csrf().asHeader' 'jwt()' 'jwt(' 'opaqueToken(' 'oidcLogin(' 'oauth2Login(' 'oauth2Client(' 'anonymous()' 'SecurityMockMvcRequestPostProcessors' 'SecurityMockMvcConfigurers' 'springSecurity(' '@AutoConfigureMockMvc' 'MockMvc' 'MockMvcTester' 'TestRestTemplate' 'RestTestClient' 'RestClient' 'HttpClient' '@SpringBootTest' 'webEnvironment' 'RANDOM_PORT' 'DEFINED_PORT' '@WebMvcTest'; do
    f=$(echo "$fl" | xargs grep -lF -- "$k" 2>/dev/null | wc -l | tr -d ' '); l=$(echo "$fl" | xargs grep -hF -- "$k" 2>/dev/null | wc -l | tr -d ' ')
    [ "$f" != 0 ] && printf '  %-38s files %3s · lines %4s\n' "$k" "$f" "$l"
  done
  # S7 (measured, then changed 18:33): the bare 'user(' counts SignedIn.user() and its callers (3 false lines) - the post-processors are
  # counted again as USES: '.with(NAME(' and the static imports of SecurityMockMvcRequestPostProcessors.NAME, per NAME.
  for n in user httpBasic csrf jwt opaqueToken oidcLogin oauth2Login oauth2Client authentication anonymous securityContext x509 testSecurityContext; do
    u=$(echo "$fl" | xargs grep -ohE "\.with\($n\(" 2>/dev/null | wc -l | tr -d ' '); i=$(echo "$fl" | xargs grep -lE "SecurityMockMvcRequestPostProcessors\.$n;" 2>/dev/null | wc -l | tr -d ' ')
    [ "$u$i" != 00 ] && printf '  USE .with(%s(...))%*s uses %3s · files importing it %s\n' "$n" $((22-${#n})) '' "$u" "$i"
  done
  [ -n "${pt:-}" ] && rm -rf "$pt"; pt=
done
