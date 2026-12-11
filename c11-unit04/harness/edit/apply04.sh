#!/bin/bash
# apply04.sh TREE — the unit 04 anchor change on a copy of c11-tiffinbox: TiffinBoxSpringTest.java added; on each of ctx#1's 19 MOCK
# classes (named below, read off the suite census) the plain @SpringBootTest line becomes @TiffinBoxSpringTest and the then-unused import goes.
set -eu; T="$1/tiffinbox-web/src/test/java/com/tiffinbox/web"; HERE=$(cd "$(dirname "$0")" && pwd)
LINE='@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")'
CTX1="ApiVersionTest AuthorityNamesTest BillingRunsTest ConditionalGetTest CustomerFieldsTest DefaultLogoutTest InputHardeningTest KitchenHierarchyTest MethodSecurityTest OAuth2AccountLinkTest OpenApiSpecTest OrderPagesTest OrderResourcesTest OwnerRoutesTest OwnershipTest RetiredRouteTest RouteCoverageTest SecurityTestToolkitTest TiffinBoxRestDocsTest"
cp "$HERE/TiffinBoxSpringTest.java" "$T/"
for c in $CTX1; do f="$T/$c.java"
  [ "$(/usr/bin/grep -cxF "$LINE" "$f")" = 1 ] || { echo "apply04: $c lacks the line"; exit 1; }
  LINE="$LINE" perl -pi -e 'BEGIN{$l=$ENV{LINE}} $_="\@TiffinBoxSpringTest\n" if $_ eq "$l\n"; $_="" if $_ eq "import org.springframework.boot.test.context.SpringBootTest;\n"' "$f"
  [ "$(/usr/bin/grep -c "SpringBootTest" "$f")" = 0 ] || { echo "apply04: $c still names SpringBootTest elsewhere"; exit 1; }
done
echo "apply04: 1 file added, $(echo $CTX1 | wc -w | tr -d ' ') classes moved to @TiffinBoxSpringTest"
