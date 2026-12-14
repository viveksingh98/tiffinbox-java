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
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.bind.annotation.RequestMethod;
import org.springframework.web.context.WebApplicationContext;
import org.springframework.web.servlet.HandlerMapping;
import org.springframework.web.servlet.mvc.method.RequestMappingInfo;
import org.springframework.web.servlet.mvc.method.RequestMappingInfoHandlerMapping;

/**
 * Course 11, unit 18 (2026-12-14): the GET paths of every handler-method mapping in the application context - TiffinBox's controllers,
 * Boot's error page, springdoc's and Actuator's endpoints - asked by a stranger, answer 401 unless the allow-list names them. The paths are
 * DERIVED (a mapping with GET or with no method condition; each of its patterns; one entry per distinct path), never typed, so a GET path a
 * controller or an exposed Actuator endpoint adds is asked the day it is added (on the default profile). A path variable, or a wildcard, is
 * asked as "x": Spring Security's chain answers before any handler runs. Why a reviewer keeps it: one permitAll() too many on one of these
 * paths, as asked here, turns this red and names the path. Every request sends Accept: application/json, an API client's request; a
 * browser's Accept (text/html) is answered 302 to /login, and this test does not ask that. The allow-list holds the paths that are open on
 * purpose in TiffinBoxSecurity, each with its reason; an entry that answers 401, or that no mapping has, is red - a stale entry is a hole
 * nobody is watching.
 * What the GET-path sweep does not ask: paths no handler-method mapping holds (the sign-in and sign-out pages Spring Security's filters
 * serve, static resources, functional routes); a literal or a regex-narrowed value on a path with a variable; POST, PUT, PATCH, DELETE;
 * a browser's Accept; profiles other than the default.
 */
@TiffinBoxSpringTest
class GetPathSweepTest {

    /** GET paths a stranger may read, each with its reason (TiffinBoxSecurity's permitAll line names them). */
    static final Map<String, String> ALLOWED = Map.of(
            "/actuator/health", "open on purpose: TiffinBoxSecurity permits /actuator/health (the health check)",
            "/actuator/health/**", "open on purpose: TiffinBoxSecurity permits /actuator/health/** (the health groups)");

    @Autowired
    WebApplicationContext ctx;

    @Test
    void everyDerivedGetPathAnswersAStranger401() throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        int pairs = 0;
        SortedSet<String> paths = new TreeSet<>();
        Map<String, Integer> byMapping = new TreeMap<>();
        for (Map.Entry<String, HandlerMapping> m : ctx.getBeansOfType(HandlerMapping.class).entrySet()) {
            int found = 0;
            if (m.getValue() instanceof RequestMappingInfoHandlerMapping methods) {
                for (RequestMappingInfo info : methods.getHandlerMethods().keySet()) {
                    Set<RequestMethod> verbs = info.getMethodsCondition().getMethods();
                    if (!verbs.isEmpty() && !verbs.contains(RequestMethod.GET)) {
                        continue;
                    }
                    for (String pattern : info.getPatternValues()) {
                        pairs++;
                        found++;
                        paths.add(pattern);
                    }
                }
            }
            byMapping.put(m.getKey(), found);
        }
        Map<String, Integer> answers = new TreeMap<>();
        for (String path : paths) {
            String asked = path.replaceAll("\\{[^}]+}", "x").replace("**", "x").replace("*", "x");
            answers.put(path, mvc.perform(get(asked).accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus());
        }
        Map<String, Integer> other = new TreeMap<>();
        answers.forEach((path, status) -> { if (status != 401) other.put(path, status); });
        Map<String, Integer> notAllowed = new TreeMap<>(other);
        notAllowed.keySet().removeAll(ALLOWED.keySet());
        SortedSet<String> stale = new TreeSet<>(ALLOWED.keySet());
        stale.removeAll(other.keySet());
        System.out.println("U18 SWEEP handler mappings read, GET or no-method-condition pairs each contributed: " + byMapping);
        System.out.println("U18 SWEEP GET or no-method-condition mapping x pattern pairs " + pairs + " · distinct paths " + paths.size()
                + " · asked anonymously " + answers.size() + " · 401 x" + (answers.size() - other.size()) + " · other " + other
                + " · allow-list " + new TreeMap<>(ALLOWED));
        System.out.println("U18 SWEEP paths asked " + paths);
        assertThat(paths).as("GET paths derived from the handler-method mappings").isNotEmpty();
        assertThat(notAllowed).as("GET paths that answer a stranger with something other than 401").isEmpty();
        assertThat(stale).as("allow-list entries that are not a derived GET path answering something other than 401").isEmpty();
    }
}
