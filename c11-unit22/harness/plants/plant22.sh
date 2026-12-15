#!/bin/bash
# plant22.sh KIND TREE — Course 11 unit 22: ONE labelled change on a SCRATCH copy TREE (a c11-tiffinbox folder); never on D. Each line it adds
# carries "ev22 PLANT" or "ev22 NEAR MISS". KIND: anil (a fifth seed row that sorts first, V2 only) · zara (a fifth seed row that sorts last
# + her login row in V8) · vegpriya (ruling 1's seed-edit plant: one seeded customer's meal type changed in V2, nothing else) ·
# dirties (@DirtiesContext on FeedTest) · order (JUnit @Order(1) on CustomerFieldsTest) · orderconf (order + JUnit Jupiter's class orderer switched
# on in the copy's test junit-platform.properties: ClassOrderer$OrderAnnotation; BLUE-22, RED #271) · filter (the shipped list tests filter the
# answer to the seed's four names) · witness (harness/witness/FixtureWitness.java, package harness22, registered in the copy's test
# spring.factories) · component (@Component on CustomerBuilder: S11.39's scan check must fail). Exit 3 = the anchor line it edits was not found.
K=$1; T=$2; H="$(cd "$(dirname "$0")/.." && pwd)"
V=tiffinbox-core/src/main/resources/db/migration; W=tiffinbox-web/src/test/java/com/tiffinbox/web
ed() { perl -0pi -e "$2" "$T/$1"; /usr/bin/grep -q "$3" "$T/$1" || { echo "plant22 $K: not applied to $1"; exit 3; }; }
case $K in
 anil) ed $V/V2__seed.sql "s/(VALUES \('Priya'[^\n]*\n)/\$1INSERT INTO customer (name, meals_per_day, price_per_meal, meal_type) VALUES ('Anil', 1, 110, 'VEG'); -- ev22 PLANT anil\n/" 'ev22 PLANT anil' ;;
 zara) ed $V/V2__seed.sql "s/(VALUES \('Priya'[^\n]*\n)/\$1INSERT INTO customer (name, meals_per_day, price_per_meal, meal_type) VALUES ('Zara', 1, 110, 'VEG'); -- ev22 PLANT zara\n/" 'ev22 PLANT zara'
       ed $V/V8__app_user.sql "s/'Sunil', 'Priya'\);/'Sunil', 'Priya', 'Zara') \/* ev22 PLANT zara *\/;/" 'ev22 PLANT zara' ;;
 vegpriya) ed $V/V2__seed.sql "s/VALUES \('Priya', 1, 120, 'VEGAN'\);/VALUES ('Priya', 1, 120, 'VEG'); -- ev22 PLANT vegpriya/" 'ev22 PLANT vegpriya' ;;
 dirties) ed $W/FeedTest.java "s/\n(\@SpringBootTest\(classes = TiffinBoxApp)/\n\@org.springframework.test.annotation.DirtiesContext \/\/ ev22 NEAR MISS dirties\n\$1/" 'ev22 NEAR MISS dirties' ;;
 order) ed $W/CustomerFieldsTest.java "s/\n(\@TiffinBoxSpringTest\nclass CustomerFieldsTest)/\n\@org.junit.jupiter.api.Order(1) \/\/ ev22 NEAR MISS order\n\$1/" 'ev22 NEAR MISS order' ;;
 filter) ed $W/CustomerFieldsTest.java 's/\n(\s*)assertThat\(text\(a\)\)\.startsWith\(seed\.substring\(0, seed\.length\(\) - 1\)\);/\n$1java.util.List<String> four = java.util.List.of("Meera", "Priya", "Ravi", "Sunil"); \/\/ ev22 NEAR MISS filter\n$1java.util.List<JsonNode> kept = new java.util.ArrayList<>();\n$1for (JsonNode o : JSON.readTree(text(a))) if (four.contains(o.get("name").asString())) kept.add(o);\n$1assertThat(JSON.writeValueAsString(kept)).isEqualTo(seed);/' 'ev22 NEAR MISS filter' ;;
 witness) mkdir -p "$T/tiffinbox-web/src/test/java/harness22"; cp "$H/witness/FixtureWitness.java" "$T/tiffinbox-web/src/test/java/harness22/"
       ed tiffinbox-web/src/test/resources/META-INF/spring.factories 's/(TestExecutionListener=com\.tiffinbox\.web\.ContextCacheReport)\n/$1,harness22.FixtureWitness\n/' 'harness22.FixtureWitness' ;;
 orderconf) bash "$0" order "$T" > /dev/null || exit 3
       printf '# ev22 NEAR MISS orderconf: JUnit Jupiter told to order test CLASSES by @Order (scratch copy only)\njunit.jupiter.testclass.order.default=org.junit.jupiter.api.ClassOrderer$OrderAnnotation\n' > "$T/tiffinbox-web/src/test/resources/junit-platform.properties"
       /usr/bin/grep -q 'ev22 NEAR MISS orderconf' "$T/tiffinbox-web/src/test/resources/junit-platform.properties" || { echo "plant22 $K: not applied"; exit 3; } ;;
 component) ed $W/CustomerBuilder.java 's/\nfinal class CustomerBuilder \{/\n\@org.springframework.stereotype.Component \/\/ ev22 PLANT component\nfinal class CustomerBuilder {/' 'ev22 PLANT component' ;;
 *) echo "plant22: unknown kind $K"; exit 2 ;;
esac
echo "plant22 $K applied"
