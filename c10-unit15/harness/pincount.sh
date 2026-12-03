#!/bin/bash
# pincount.sh LOCAL_REPO SUMMARY — ruling (i): failIfMissing stays off, so a missing pin would pass silently; this check fails (exit 1)
# unless the number of org.opensaml / net.shibboleth* FILES in the resolved repository (jar + pom, from _remote.repositories) equals the
# number of pin lines for those groups in the summary file, AND every such file has a pin line (names compared, not only counts).
Q=$1; S=$2
files=$(cd "$Q" && find org/opensaml net/shibboleth* -name _remote.repositories 2>/dev/null | while read r; do d=$(dirname "$r"); grep -v '^#' "$r" | cut -d'>' -f1 | sed "s#^#$d/#"; done | grep -E '\.(jar|pom)$' | sort -u)
pins=$(grep -E '  (org/opensaml|net/shibboleth)' "$S" | awk '{print $2}' | sort -u)
nf=$(echo "$files" | grep -c .); np=$(echo "$pins" | grep -c .)
miss=$(comm -23 <(echo "$files") <(echo "$pins")); extra=$(comm -13 <(echo "$files") <(echo "$pins"))
echo "resolved org.opensaml/net.shibboleth files: $nf · pin lines: $np · unpinned: $(echo "$miss" | grep -c .) · pins without a file: $(echo "$extra" | grep -c .)"
[ -n "$miss" ] && echo "$miss" | sed 's/^/  UNPINNED /'
[ "$nf" = "$np" ] && [ -z "$miss" ] && [ -z "$extra" ] && { echo "pincount: PASS"; exit 0; } || { echo "pincount: FAIL"; exit 1; }
