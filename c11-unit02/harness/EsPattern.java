import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;

/** HARNESS (Course 11 unit 02): ElasticsearchIT's new assertion, verbatim, run on four published-port lists - the good one passes, the three
 *  refusals (every interface, IPv6 any, a second published port) must fail. Run with AssertJ (the seed's) on the class path. */
public class EsPattern {
    public static void main(String[] args) {
        List<List<String>> cases = List.of(List.of("127.0.0.1:32801->9200/tcp"), List.of("0.0.0.0:32801->9200/tcp"),
                List.of(":::32801->9200/tcp"), List.of("127.0.0.1:32801->9200/tcp", "127.0.0.1:32802->9200/tcp"));
        String[] label = {"127.0.0.1, one port", "0.0.0.0 (every interface)", ":: (IPv6 any)", "a second published port"};
        for (int i = 0; i < cases.size(); i++) {
            List<String> ports = cases.get(i);
            String got;
            try {
                assertThat(ports).singleElement().asString().matches("127\\.0\\.0\\.1:[0-9]+->9200/tcp");
                got = "passes";
            } catch (AssertionError e) {
                got = "FAILS";
            }
            System.out.println("  ES assertion on [" + label[i] + "]: " + got);
        }
    }
}
