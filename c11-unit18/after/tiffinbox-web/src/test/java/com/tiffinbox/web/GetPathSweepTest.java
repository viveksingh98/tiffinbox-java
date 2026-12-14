package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import java.util.Map;
import java.util.Set;
import java.util.SortedSet;
import java.util.TreeMap;
import java.util.TreeSet;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.bind.annotation.RequestMethod;
import org.springframework.web.context.WebApplicationContext;
import org.springframework.web.servlet.mvc.method.RequestMappingInfo;
import org.springframework.web.servlet.mvc.method.annotation.RequestMappingHandlerMapping;

/**
 * Course 11, unit 18 (2026-12-14): every GET path, asked by a stranger, answers 401 - unless the allow-list names it. The paths are
 * DERIVED from the application's own handler mappings (a mapping with GET or with no method condition; each of its patterns; one entry
 * per distinct path), never typed, so a GET route added tomorrow is asked the day it is added. A path variable is filled with "x":
 * Spring Security's chain answers 401 before any handler runs, so the value is never read. Why a reviewer keeps it: one permitAll() too
 * many in TiffinBoxSecurity turns this red and names the path. GET only - POST, PUT, PATCH and DELETE routes are not asked here. The
 * allow-list ships empty (every derived GET path answered 401 when this was written); an entry must name a derived path that does NOT
 * answer 401, or the test is red - a stale entry is a hole nobody is watching. Course 11, unit 18 (2026-12-14): every request
 * sends Accept: application/json, an API client's request, which the chain answers 401; a browser's Accept (text/html) is answered 302 to
 * /login instead, and this test does not ask that.
 */
@TiffinBoxSpringTest
class GetPathSweepTest {

    /** GET paths a stranger may read, each with its reason. Empty: no GET path of TiffinBox's is open to a stranger. */
    static final Map<String, String> ALLOWED = Map.of();

    @Autowired
    WebApplicationContext ctx;

    @Autowired
    @Qualifier("requestMappingHandlerMapping")
    RequestMappingHandlerMapping mappings;

    @Test
    void everyGetPathAnswersAStranger401() throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        int pairs = 0;
        SortedSet<String> paths = new TreeSet<>();
        for (RequestMappingInfo info : mappings.getHandlerMethods().keySet()) {
            Set<RequestMethod> methods = info.getMethodsCondition().getMethods();
            if (!methods.isEmpty() && !methods.contains(RequestMethod.GET)) {
                continue;
            }
            for (String pattern : info.getPatternValues()) {
                pairs++;
                paths.add(pattern);
            }
        }
        Map<String, Integer> answers = new TreeMap<>();
        for (String path : paths) {
            answers.put(path, mvc.perform(get(path.replaceAll("\\{[^}]+}", "x")).accept(MediaType.APPLICATION_JSON))
                    .andReturn().getResponse().getStatus());
        }
        Map<String, Integer> other = new TreeMap<>();
        answers.forEach((path, status) -> { if (status != 401) other.put(path, status); });
        Map<String, Integer> notAllowed = new TreeMap<>(other);
        notAllowed.keySet().removeAll(ALLOWED.keySet());
        SortedSet<String> stale = new TreeSet<>(ALLOWED.keySet());
        stale.removeAll(other.keySet());
        System.out.println("U18 SWEEP GET or no-method-condition mapping x pattern pairs " + pairs + " · distinct paths " + paths.size()
                + " · asked anonymously " + answers.size() + " · 401 x" + (answers.size() - other.size()) + " · other " + other
                + " · allow-list " + ALLOWED);
        System.out.println("U18 SWEEP paths asked " + paths);
        assertThat(paths).as("GET paths derived from the handler mappings").isNotEmpty();
        assertThat(notAllowed).as("GET paths that answer a stranger with something other than 401").isEmpty();
        assertThat(stale).as("allow-list entries that are not a derived GET path answering something other than 401").isEmpty();
    }
}
